-- Holding a cracker out, and finding somewhere to put it down.
Hold = {}

local RES = GetCurrentResourceName()
local K = Config.Keys
local sin, cos, rad, deg = math.sin, math.cos, math.rad, math.deg

local function letGo()
    if not Session.held then return end
    Session.held = nil
    World.stop(PlayerPedId(), 'offer')
    Nui.bar()
end

local function canHold(ped)
    return not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) and not IsPedRagdoll(ped) and not IsPedSwimming(ped) and not Bridge.isBlocked()
end

-- ---------- placing ----------

local function aim(ped)
    local c, r = GetGameplayCamCoord(), GetGameplayCamRot(2)
    local p, y = rad(r.x), rad(r.z)
    local f = vector3(-sin(y) * cos(p), cos(y) * cos(p), sin(p))
    local reach = #(c - GetEntityCoords(ped)) + 2.6
    local h = StartExpensiveSynchronousShapeTestLosProbe(c.x, c.y, c.z, c.x + f.x * reach, c.y + f.y * reach, c.z + f.z * reach, 1 | 2 | 16, ped, 7)
    local _, hit, at, normal, entity = GetShapeTestResult(h)
    if hit ~= 1 then return nil end
    return at, normal, entity
end

-- Room and something flat under the whole cracker, and nothing it would stick into.
local function fits(at, h, ped)
    local dir = Utils.along(h)
    for _, d in ipairs({ -0.17, 0.17 }) do
        local p = at + dir * d
        local t = StartExpensiveSynchronousShapeTestLosProbe(p.x, p.y, p.z + 0.12, p.x, p.y, p.z - 0.08, 1 | 2 | 16, ped, 7)
        local _, hit, under = GetShapeTestResult(t)
        if hit ~= 1 or math.abs(under.z - at.z) > 0.03 then return false end
    end
    local a, b = at - dir * 0.2 + vector3(0.0, 0.0, 0.05), at + dir * 0.2 + vector3(0.0, 0.0, 0.05)
    local t = StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, 1 | 2 | 16, ped, 7)
    local _, hit = GetShapeTestResult(t)
    return hit ~= 1
end

local function place(design)
    local ped = PlayerPedId()
    local ghost = World.spawn(Props.whole(design), GetEntityCoords(ped), 190)
    if not ghost then return end
    local turn, done = 0.0, nil
    -- the press that opened this is still 'just pressed' until the next frame, and the same key backs out
    Wait(0)
    while Session.held and not Session.pull and canHold(ped) and not Nui.admin do
        for _, c in ipairs({ 14, 15, 16, 17, 24, 25, 37, 140, 141, 142, 257, 81, 82, K.use.id, K.cancel.id, K.place.id }) do DisableControlAction(0, c, true) end
        if IsDisabledControlJustPressed(0, 14) then turn = turn - 7.5 end
        if IsDisabledControlJustPressed(0, 15) then turn = turn + 7.5 end
        local at, normal, entity = aim(ped)
        local why
        -- it starts lying across, so one end points at each side of the table from where you stand
        local h = (GetGameplayCamRot(2).z + 90.0 + turn) % 360.0
        if not at then why = 'Aim at a table or the floor'
        elseif #(at - GetEntityCoords(ped)) > 2.6 then why = 'Too far away'
        elseif normal.z < 0.96 then why = 'It would roll off'
        elseif entity ~= 0 and (IsEntityAPed(entity) or IsEntityAVehicle(entity)) then why = 'Not on that'
        elseif not fits(at, h, ped) then why = 'No room for it there' end
        if at then
            SetEntityVisible(ghost, true, false)
            World.lay(ghost, at + vector3(0.0, 0.0, Props.rest), h)
            SetEntityAlpha(ghost, why and 90 or 210, false)
        else
            SetEntityVisible(ghost, false, false)
        end
        Nui.bar(why or 'Good spot', { { K.use.label, 'Put it here' }, { 'Scroll', 'Turn' }, { K.cancel.label, 'Back' } }, why and 'bad' or 'ok')
        if IsDisabledControlJustPressed(0, K.cancel.id) or IsDisabledControlJustPressed(0, K.place.id) then break end
        if not why and IsDisabledControlJustPressed(0, K.use.id) then
            done = { x = at.x, y = at.y, z = at.z + Props.rest, h = h }
            break
        end
        Wait(0)
    end
    World.delete(ghost)
    if not done then return end
    local a = Config.Animations.place
    Nui.bar()
    World.stop(ped, 'offer')
    -- only bend down for things on the floor
    if done.z < GetEntityCoords(ped).z - 0.55 and World.loadDict(a.dict) then
        TaskPlayAnim(ped, a.dict, a.clip, 6.0, -6.0, a.ms, 0, 0.0, false, false, false)
        Wait(math.floor(a.ms * 0.6))
    else
        World.play(ped, 'table', false, 6.0)
        Wait(320)
    end
    if Nui.act('place', done) then
        Session.held = nil
    end
    World.stop(ped, 'table')
end

-- ---------- holding ----------

RegisterNetEvent(RES .. ':client:hold', function(d)
    if source ~= 65535 or Session.held then return end
    local held = { design = d.design, label = d.label, debug = d.debug }
    Session.held = held
    local keys = { { K.cancel.label, 'Put away' } }
    if Session.settings.allowPlacing then table.insert(keys, 1, { K.place.label, 'Put it down' }) end
    Effects.sound('rustle', GetEntityCoords(PlayerPedId()), 0.6)
    -- the state arrives a moment later than the event
    local since = GetGameTimer()
    while Session.held == held do
        local ped = PlayerPedId()
        local mine = LocalPlayer.state.bccHold
        if Session.pull then return end
        if GetGameTimer() - since > 1500 and (not mine or mine.m ~= 'hold') then break end
        if not canHold(ped) then
            CreateThread(function() Nui.call('release') end)
            break
        end
        if not Nui.admin and not IsPauseMenuActive() then
            Nui.bar('Hold it out for someone', keys)
            DisableControlAction(0, K.place.id, true)
            DisableControlAction(0, K.cancel.id, true)
            for _, c in ipairs({ 24, 25, 37, 140, 141, 142, 257 }) do DisableControlAction(0, c, true) end
            if not World.playing(ped, 'offer') and GetGameTimer() - (held.played or 0) > 800 then
                held.played = GetGameTimer()
                World.disarm(ped)
                if Session.held == held and not Session.pull then World.play(ped, 'offer', true, 4.0) end
            end
            if Session.settings.allowPlacing and IsDisabledControlJustPressed(0, K.place.id) then
                Hold.placing = true
                local ok, err = pcall(place, held.design)
                Hold.placing = nil
                if not ok then print('^1[bakery_christmascrackers] placing failed: ' .. tostring(err) .. '^7') end
                held.played = 0
            elseif IsDisabledControlJustPressed(0, K.cancel.id) then
                CreateThread(function() Nui.call('release') end)
                break
            end
        else
            Nui.bar()
        end
        Wait(0)
    end
    if Session.held == held then letGo() end
    if not Session.pull and not Session.grab then
        World.stop(PlayerPedId(), 'offer')
        Nui.bar()
    end
end)
