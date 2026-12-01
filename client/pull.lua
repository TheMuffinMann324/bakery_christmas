-- Acts out a pull for both players and for everyone watching. The server sends three things: the start, the tension
-- (players only) and the bang. The cracker itself is placed between the two hands every frame, so it can't drift
-- apart from the animation no matter how the peds are synced.
Pull = { active = {} }

local RES = GetCurrentResourceName()
local DICT = Config.Animations.dict
local K = Config.Keys

local function pedOf(src)
    local player = GetPlayerFromServerId(src)
    if player == -1 then return nil end
    local ped = GetPlayerPed(player)
    return ped ~= 0 and DoesEntityExist(ped) and ped or nil
end

local function faceTo(from, to)
    return GetHeadingFromVector_2d(to.x - from.x, to.y - from.y)
end

local function flat(v) return vector3(v.x, v.y, 0.0) end

local function finish(p)
    if p.over then return end
    p.over = true
    Pull.active[p.id] = nil
    Effects.strain(p.id, nil)
    World.delete(p.prop)
    World.delete(p.halfA)
    World.delete(p.halfB)
    for _, id in ipairs({ p.a, p.b }) do
        if not p.freed or id ~= GetPlayerServerId(PlayerId()) then World.hide[id] = nil end
    end
    if p.at then Placed.hide(p.at.id, false) end
    if p.bot then Debug.finished() end
    -- once let go they may be doing something else already: leave them alone
    if p.me and not p.freed then
        local ped = PlayerPedId()
        for _, clip in ipairs({ 'tug_a', 'tug_b', 'tug_a_far', 'tug_b_far' }) do World.stop(ped, clip) end
        if Session.pull == p then Session.pull = nil end
        Nui.send('tug', nil)
        Nui.bar()
    end
end

-- ---------- getting into place ----------

-- Where my ped should stand, or nil to stay put.
local function spot(p, mine, other, role)
    local a, b = GetEntityCoords(mine), GetEntityCoords(other)
    if World.seated(mine) then return nil end
    if p.at then
        -- at table height the table is in between: pull from where we are. On the floor, line up with it
        if p.at.z > a.z - 0.55 then return nil end
        local c = vector3(p.at.x, p.at.y, a.z)
        local away = flat(a - b)
        away = World.norm(#away > 0.05 and away or Utils.along(p.at.h))
        return c + away * (Props.stand / 2)
    end
    if role == 'a' then return nil end          -- whoever holds the cracker out waits, the other one steps up
    local away = World.norm(flat(a - b))
    return b + away * Props.stand
end

local function approach(p, ped, role)
    local other = role == 'a' and p.pedB() or p.pedA()
    if not other or World.seated(ped) then return end
    local goal = spot(p, ped, other, role)
    local stop = p.start + p.approach
    local from = GetEntityCoords(ped)
    local dir = goal and World.norm(flat(goal - from))
    local left = goal and #(flat(goal) - flat(from)) or 0.0
    -- Only walk when it's a walk. Short distances, and stepping back, are closed by keepApart once they face each other:
    -- walking would turn the ped round or carry it past the mark.
    if goal and left > 0.35 and #(flat(from) - flat(GetEntityCoords(other))) > Props.stand then
        TaskGoStraightToCoord(ped, goal.x, goal.y, from.z, 1.0, p.approach, faceTo(goal, GetEntityCoords(other)), 0.1)
        while GetGameTimer() < stop - 450 and not p.over do
            local to = flat(goal) - flat(GetEntityCoords(ped))
            -- stop a little early: the last step of a walk rolls on
            if to.x * dir.x + to.y * dir.y < 0.28 then break end
            Wait(0)
        end
        if p.over then return end
        SetPedDesiredMoveBlendRatio(ped, 0.0)
    end
    TaskTurnPedToFaceEntity(ped, other, math.max(300, stop - GetGameTimer() + 400))
end

-- ---------- the distance between them ----------

-- Holds the hands exactly one cracker apart by sliding the peds this client moves (mine, and the test NPC). It goes by
-- the measured gap, so it's right for any model, stance or clip. Uses velocity: teleporting resets the ped's motion.
local function keepApart(p, A, B, now, begun)
    if now - begun < 300 then return end            -- the arms are still coming up
    local need = Props.grip - p.gap                 -- more than 0: too close together
    p.need = p.need and p.need + (need - p.need) * 0.25 or need
    local fixedA, fixedB = World.seated(A), World.seated(B)
    p.push = p.push or 1.0
    if math.abs(p.need) < 0.008 then return end
    -- not getting there (friction, a slope): push harder
    if now - (p.checked or 0) > 400 then
        p.push = p.checked and math.abs(p.need) > math.abs(p.lastNeed) * 0.75 and math.min(4.0, p.push * 1.6) or 1.0
        p.checked, p.lastNeed = now, p.need
    end
    -- across a table nobody can step forward, only back
    if p.table and p.need < 0 then return end
    local line = World.norm(flat(GetEntityCoords(B)) - flat(GetEntityCoords(A)))
    for _, e in ipairs({ { A, 'a', fixedA, fixedB, -1.0 }, { B, 'b', fixedB, fixedA, 1.0 } }) do
        local ped, role, fixed, otherFixed, away = e[1], e[2], e[3], e[4], e[5]
        if (p.me == role or (p.bot and p.botRole == role)) and not fixed then
            -- each makes up half, or all of it when the other one is sitting down
            local speed = Utils.clamp(p.need * (otherFixed and 1.0 or 0.5) * 8.0 * p.push, -1.6, 1.6) * away
            local v = GetEntityVelocity(ped)
            SetEntityVelocity(ped, line.x * speed, line.y * speed, v.z)
        end
    end
end

-- ---------- the tug ----------

-- Keeps a ped's loop on the shared clock: everyone's A and B are exactly half a swing apart.
local function keepTime(ped, clip, phase)
    if ped and IsEntityPlayingAnim(ped, DICT, clip .. '_far', 3) then clip = clip .. '_far' end
    if not ped or not IsEntityPlayingAnim(ped, DICT, clip, 3) then return end
    local d = math.abs(GetEntityAnimCurrentTime(ped, DICT, clip) - phase)
    if d > 0.05 and d < 0.95 then SetEntityAnimCurrentTime(ped, DICT, clip, phase) end
end

local function disableControls()
    for _, c in ipairs({ 21, 22, 23, 24, 25, 30, 31, 36, 37, 44, 45, 75, 140, 141, 142, 257, 263, 264, K.use.id, K.cancel.id, K.place.id }) do
        DisableControlAction(0, c, true)
    end
end

local function input(p, now)
    disableControls()
    if not p.bar then
        p.bar = true
        Nui.bar('Pull!', p.mode == 'tug' and { { K.use.label, 'Tap to pull' }, { K.cancel.label, 'Let go' } } or { { K.cancel.label, 'Let go' } })
    end
    if p.mode == 'tug' and IsDisabledControlJustPressed(0, K.use.id) then
        p.taps = (p.taps or 0) + 1
        Nui.send('tap')
    end
    if p.taps and now - (p.sent or 0) >= 150 then
        TriggerServerEvent(RES .. ':server:taps', p.id, p.taps)
        p.taps, p.sent = nil, now
    end
    if IsDisabledControlJustPressed(0, K.cancel.id) and not p.letGo then
        p.letGo = true
        CreateThread(function()
            Nui.call('release')
            Wait(400)
            p.letGo = nil
        end)
    end
end

local function tug(p)
    local begun = GetGameTimer()
    local restDir = p.at and Utils.along(p.at.h)
    local restPos = p.at and vector3(p.at.x, p.at.y, p.at.z) - restDir * (Props.grip / 2)
    -- Across a table both lean in. They can step back from it but not forward, so anything wider than the normal
    -- distance uses the long reach and they step back until it fits. Sitting down, it's whichever is closer.
    local pa, pb = p.pedA(), p.pedB()
    local apart = pa and pb and #(flat(GetEntityCoords(pa)) - flat(GetEntityCoords(pb))) or Props.stand
    p.table = p.at and pa and p.at.z > GetEntityCoords(pa).z - 0.55
    local sitting = (pa and World.seated(pa)) or (pb and World.seated(pb))
    local suffix = p.table and apart > (sitting and 1.40 or Props.stand + 0.08) and '_far' or ''
    if p.me then World.play(PlayerPedId(), 'tug_' .. p.me .. suffix, true, 5.0) end
    if p.bot then World.play(p.bot, 'tug_' .. p.botRole .. suffix, true, 5.0) end
    p.prop = World.spawn(Props.whole(p.d), p.at and restPos or GetEntityCoords(p.pedA() or PlayerPedId()))
    if p.over then return World.delete(p.prop) end
    World.hide[p.a] = true
    World.refreshNow(p.a)
    if p.at then Placed.hide(p.at.id, true) end
    Effects.sound('rustle', GetEntityCoords(p.pedA() or p.pedB() or PlayerPedId()))
    local nextStrain = 0
    -- stop on its own if the bang never arrives (connection trouble)
    while not p.over and not p.snap and GetGameTimer() - begun < 30000 do
        local now = GetGameTimer()
        local A, B = p.pedA(), p.pedB()
        if A and B then
            local phase = ((now - begun) % Props.tugMs) / Props.tugMs
            keepTime(A, 'tug_a', phase)
            keepTime(B, 'tug_b', phase)
            local ha, hb = World.grip(A), World.grip(B)
            local dir = World.norm(hb - ha)
            local tension = p.tension or math.min(1.0, (now - begun) / 4500)
            local shake = 0.0035 * tension * math.sin(now * 0.09)
            p.gap = #(hb - ha)
            local pos = (ha + hb) * 0.5 - dir * (Props.grip / 2) + vector3(0.0, 0.0, shake)
            local k = math.min(1.0, (now - begun) / 420)
            k = k * k * (3 - 2 * k)
            if restPos and k < 1.0 then
                pos, dir = restPos + (pos - restPos) * k, World.norm(restDir + (dir - restDir) * k)
            end
            if p.prop then World.point(p.prop, pos, dir) end
            p.mid, p.dir = (ha + hb) * 0.5, dir
            if p.me then keepApart(p, A, B, now, begun) end
            if now > nextStrain then
                nextStrain = now + 200
                Effects.strain(p.id, p.mid, tension)
            end
        end
        if p.me then
            input(p, now)
            if not World.playing(PlayerPedId(), 'tug_' .. p.me .. suffix) and now - begun > 900 and now - (p.replay or 0) > 900 then
                p.replay = now
                World.play(PlayerPedId(), 'tug_' .. p.me .. suffix, true, 5.0)
            end
        end
        Wait(0)
    end
end

-- ---------- the bang ----------

local function testCrown(ped, colour)
    local e = colour and World.spawn('bcc_crown_' .. colour, GetEntityCoords(ped))
    if not e then return end
    World.toHead(e, ped)
    SetTimeout(6000, function() World.delete(e) end)
end

local function bang(p)
    local s = p.snap
    local A, B = p.pedA(), p.pedB()
    local pos = p.mid or (A and World.grip(A, 0.17)) or (B and World.grip(B, 0.17))
    if not pos then return finish(p) end
    local dir = p.dir or vector3(1.0, 0.0, 0.0)
    Effects.strain(p.id, nil)
    Effects.bang(pos, p.d, s)
    Effects.sound('tear', pos, 0.6)
    World.delete(p.prop)
    p.prop = nil

    local toward = s.aWins and -dir or dir
    for i, prize in ipairs(s.prizes) do
        SetTimeout(60 * i, function() Effects.toy(prize.prop, pos, prize.to == 'loser' and -toward or toward) end)
    end
    local function half(ped, won)
        if not ped then return nil end
        local e = World.spawn(Props.half(p.d, won), GetEntityCoords(ped))
        if e then World.toHand(e, ped) end
        return e
    end
    p.halfA, p.halfB = half(A, s.aWins), half(B, not s.aWins)

    local myWin = p.me and ((p.me == 'a') == s.aWins)
    if p.me then
        Nui.send('tug', nil)
        Nui.bar()
        ShakeGameplayCam('SMALL_EXPLOSION_SHAKE', 0.06)
        SetPadShake(0, 160, 220)
        Effects.sound(myWin and 'win' or 'joke', pos, myWin and 0.5 or 0.0)
        SetTimeout(850, function()
            Nui.send('result', { won = myWin, other = p.me == 'a' and s.names.b or s.names.a, winner = s.aWins and s.names.a or s.names.b,
                prizes = s.prizes, joke = s.joke, crown = s.crowns[myWin and 'winner' or 'loser'], jackpot = s.jackpot, design = p.d, test = s.test })
        end)
    end

    -- Each player reacts on their own and is let go as soon as they're done: the loser doesn't wait for the winner.
    local busy = 0
    local function react(role)
        local won = (role == 'a') == s.aWins
        local mine, bot = p.me == role, p.bot and p.botRole == role
        local ped = mine and PlayerPedId() or bot and p.bot or nil
        local clip = won and 'win' or 'lose'
        busy = busy + 1
        CreateThread(function()
            local ok, err = pcall(function()
                if ped then World.play(ped, clip, false, 12.0) end
                local stop = GetGameTimer() + (won and Props.winMs or Props.loseMs)
                while GetGameTimer() < stop and not p.over do
                    if mine then disableControls() end
                    Wait(0)
                end
                local key = role == 'a' and 'halfA' or 'halfB'
                World.delete(p[key])
                p[key] = nil
                if p.over or not ped then return end
                World.stop(ped, clip)
                -- free to move and to pull another one, even if the other player is still celebrating
                if mine then
                    p.freed = true
                    World.hide[GetPlayerServerId(PlayerId())] = nil
                    if Session.pull == p then Session.pull = nil end
                end
                local crown = s.crowns[won and 'winner' or 'loser']
                if not crown then return end
                World.play(ped, 'crown', false, 5.0)
                if mine then Effects.sound('crown', GetEntityCoords(ped), 0.7) end
                Wait(850)
                if s.test and (bot or not s.test.pay) then testCrown(ped, crown) end
                Wait(1300)
                World.stop(ped, 'crown')
            end)
            if not ok then print('^1[bakery_christmascrackers] reaction failed: ' .. tostring(err) .. '^7') end
            busy = busy - 1
        end)
    end
    react('a')
    react('b')
    while busy > 0 and not p.over do Wait(50) end
    finish(p)
end

-- ---------- events ----------

RegisterNetEvent(RES .. ':client:pull', function(d)
    if source ~= 65535 or Pull.active[d.id] then return end
    local me = GetPlayerServerId(PlayerId())
    local p = { id = d.id, a = d.a, b = d.b, d = d.d, at = d.at, approach = d.approach, mode = d.mode, start = GetGameTimer(),
        me = d.a == me and 'a' or d.b == me and 'b' or nil }
    -- peds can change (respawn, stream out), so look them up every time
    p.pedA = function() return p.a == 0 and p.bot or p.a ~= 0 and pedOf(p.a) or nil end
    p.pedB = function() return p.b == 0 and p.bot or p.b ~= 0 and pedOf(p.b) or nil end
    Pull.active[p.id] = p
    CreateThread(function()
        local ok, err = pcall(function()
            if p.me then
                Session.pull, Session.held, Session.grab = p, nil, nil
                if p.a == 0 or p.b == 0 then p.botRole, p.bot = p.a == 0 and 'a' or 'b', Debug.partner() end
                p.debug = p.bot ~= nil
                Nui.send('tug', { names = d.names, me = p.me, mode = p.mode, tension = 0, pos = 0 })
                CreateThread(function() approach(p, PlayerPedId(), p.me) end)
                if p.bot then CreateThread(function() approach(p, p.bot, p.botRole) end) end
            end
            World.loadDict(DICT)
            while GetGameTimer() < p.start + p.approach and not p.over and not p.snap do
                if p.me then disableControls() end
                Wait(0)
            end
            if p.over then return end
            if p.me and p.bot then Debug.putDown() end
            if not p.snap then tug(p) end
            if p.over then return end
            if p.snap then bang(p) else finish(p) end
        end)
        if not ok then
            print('^1[bakery_christmascrackers] pull failed: ' .. tostring(err) .. '^7')
            finish(p)
        end
    end)
end)

RegisterNetEvent(RES .. ':client:tension', function(id, tension, pos)
    local p = Pull.active[id]
    if source ~= 65535 or not p then return end
    p.tension, p.tugPos = tension, pos
    if p.me and not p.snap then Nui.send('tugUpdate', { tension = tension, pos = pos }) end
end)

RegisterNetEvent(RES .. ':client:snap', function(d)
    local p = source == 65535 and Pull.active[d.id]
    if p then p.snap = d end
end)

RegisterNetEvent(RES .. ':client:cancel', function(d)
    local p = source == 65535 and Pull.active[d.id]
    if not p then return end
    if p.me then
        World.stop(PlayerPedId(), 'offer')
        World.stop(PlayerPedId(), 'table')
    end
    finish(p)
end)

function World.refreshNow(id)
    local player = GetPlayerFromServerId(id)
    if player ~= -1 then World.refresh(id, player) end
end

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    for _, p in pairs(Pull.active) do
        if p.me then ClearPedSecondaryTask(PlayerPedId()) end
    end
end)
