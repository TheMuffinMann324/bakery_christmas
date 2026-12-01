-- Snowmen: rolling a ball (yours and everyone else's), lifting it onto the others, and the dressing room. Nothing is
-- networked: each client draws what the server says is there.
SnowView = { rolling = false, dressing = false, lifting = false }

local RES = GetCurrentResourceName()
local K, T, C, P = Config.Keys, Config.Text, Config.Snow, SnowProps
local rad, sin, cos = math.rad, math.sin, math.cos
local up = vector3(0.0, 0.0, 1.0)
local men, built, rules = {}, {}, { on = false }
local lifts = {}                -- [snowman id] = { stage, ends }: a ball that's still in somebody's hands

local vec, keys, alive = Utils.vec, Utils.keys, World.alive

-- ---------- clips ----------

-- flag 49: looped, upper body, can walk. 48: once. 0: once, whole body.
local function play(ped, clip, flag, blend)
    if World.loadDict(P.dict) then TaskPlayAnim(ped, P.dict, clip, blend or 4.0, -4.0, -1, flag, 0.0, false, false, false) end
end

local function stop(ped)
    for _, c in ipairs(P.clips) do
        if IsEntityPlayingAnim(ped, P.dict, c, 3) then StopAnimTask(ped, P.dict, c, -4.0) end
    end
end

local crouched = false

local function crouch(ped, on)
    if crouched == on then return end
    crouched = on
    if not on then
        RemoveAnimSet(P.crouch)
        return Bridge.restoreWalk(ped)
    end
    RequestAnimSet(P.crouch)
    local untilT = GetGameTimer() + 1000
    while not HasAnimSetLoaded(P.crouch) and GetGameTimer() < untilT do Wait(0) end
    if HasAnimSetLoaded(P.crouch) and SnowView.rolling then SetPedMovementClipset(ped, P.crouch, 0.5) end
end

-- ---------- quaternions ----------

local function turnBy(q, axis, angle)
    local s = sin(angle / 2)
    local ax, ay, az, aw = axis.x * s, axis.y * s, axis.z * s, cos(angle / 2)
    local x = aw * q.x + ax * q.w + ay * q.z - az * q.y
    local y = aw * q.y - ax * q.z + ay * q.w + az * q.x
    local z = aw * q.z + ax * q.y - ay * q.x + az * q.w
    local w = aw * q.w - ax * q.x - ay * q.y - az * q.z
    local l = math.sqrt(x * x + y * y + z * z + w * w)
    return { x = x / l, y = y / l, z = z / l, w = w / l }
end

local function ground(p, from)
    local ok, z = GetGroundZFor_3dCoord(p.x, p.y, from + 0.8, false)
    return ok and math.abs(z - from) < 1.6 and z or from
end

-- ---------- balls being rolled ----------

local balls = {}                -- [server id] = { e, k, pos, q }

-- The size a ball grows to next is loaded ahead, and let go of as soon as it isn't next any more.
local function ahead(b, k)
    local hash = k and k < P.sizes and joaat(P.ball(k + 1)) or nil
    if b.next == hash then return end
    if b.next then SetModelAsNoLongerNeeded(b.next) end
    if hash then RequestModel(hash) end
    b.next = hash
end

local function dropBall(id)
    local b = balls[id]
    balls[id] = nil
    if not b then return end
    World.delete(b.e)
    ahead(b)
end

local function sizeOf(id)
    local v = Player(id).state.bcsRoll
    local k = type(v) == 'table' and Utils.finite(v.k)
    return k and math.floor(Utils.clamp(k, 0, P.sizes)) or nil
end

-- Puts the ball ahead of the ped, turned by however far it has rolled since the last frame.
local function rollBall(id, ped, k)
    local b = balls[id] or { q = { x = 0.0, y = 0.0, z = 0.0, w = 1.0 } }
    local r, at = P.radius(k), GetEntityCoords(ped)
    local a = rad(GetEntityHeading(ped))
    local d = P.ahead(k)
    local pos = vector3(at.x - sin(a) * d, at.y + cos(a) * d, 0.0)
    local z = ground(pos, at.z - 1.0)
    if b.z then z = b.z + (z - b.z) * 0.25 end
    b.z = z
    pos = vector3(pos.x, pos.y, z + r * 0.97)
    if b.pos then
        local move = Utils.flat(pos - b.pos)
        local l = #move
        if l > 0.0005 and l < 1.0 then b.q = turnBy(b.q, vector3(-move.y / l, move.x / l, 0.0), l / r) end
    end
    b.pos = pos
    if b.k ~= k or not alive(b.e) then
        -- the next size has the same lumps, so the old one only goes once it's in the same place
        local e = World.spawn(P.ball(k), pos)
        if e then
            local old = b.e
            SetEntityCoordsNoOffset(e, pos.x, pos.y, pos.z, false, false, false)
            SetEntityQuaternion(e, b.q.x, b.q.y, b.q.z, b.q.w)
            b.e, b.k = e, k
            World.delete(old)
        end
    end
    balls[id] = b
    if alive(b.e) then
        SetEntityCoordsNoOffset(b.e, pos.x, pos.y, pos.z, false, false, false)
        SetEntityQuaternion(b.e, b.q.x, b.q.y, b.q.z, b.q.w)
    end
    ahead(b, k)
end

CreateThread(function()
    while true do
        local me, any, seen = GetEntityCoords(PlayerPedId()), false, {}
        for _, player in ipairs(GetActivePlayers()) do
            local ped, id = GetPlayerPed(player), GetPlayerServerId(player)
            local k = ped ~= 0 and #(GetEntityCoords(ped) - me) < C.rollDistance and sizeOf(id)
            if k then
                any, seen[id] = true, true
                rollBall(id, ped, k)
            end
        end
        for _, id in ipairs(keys(balls)) do
            if not seen[id] then dropBall(id) end
        end
        Wait(any and 0 or 300)
    end
end)

-- ---------- snowmen ----------

local function wipe(b)
    World.delete(b.foot)
    for _, e in pairs(b.balls) do World.delete(e) end
    for _, p in pairs(b.props) do World.delete(p.e) end
    for _, z in ipairs(b.zones) do Bridge.removeZone(z) end
end

local function drop(id)
    local b = built[id]
    built[id] = nil
    if b then wipe(b) end
end

local function put(model, m, z, solid)
    local e = World.spawn(model, vector3(m.x, m.y, m.z + (z or 0.0)), nil, solid)
    if e then SetEntityHeading(e, m.h) end
    return e
end

local openWardrobe

local function act(name, id)
    local res = Nui.act(name, { id = id })
    if res and name == 'snowLike' then Bridge.notify(T.snowThanks, 'success') end
end

local function zones(id, b)
    local m = men[id]
    local function add(label, icon, can, fn)
        local z = Bridge.addZone({ coords = vector3(m.x, m.y, m.z + 1.0), heading = m.h, size = vector3(1.3, 1.3, 2.2), distance = 3.0, label = label, icon = icon,
            canInteract = function() return men[id] ~= nil and rules.on and Session.free() and can(men[id]) end, onSelect = fn })
        if z then b.zones[#b.zones + 1] = z end
    end
    add(T.snowDress, 'fas fa-hat-wizard', function(x) return x.s == #P.stages and x.may end, function() openWardrobe(id) end)
    add(T.snowLike, 'fas fa-heart', function(x) return x.s == #P.stages and not x.mine end, function() act('snowLike', id) end)
    add(T.snowKnock, 'fas fa-hammer', function(x) return x.mine end, function() act('snowKnock', id) end)
    add(T.snowRemove, 'fas fa-trash', function(x) return x.adm and not x.mine end, function() act('snowRemove', id) end)
end

local preview                   -- { id, slot, prop }: hovered in the wardrobe

local function worn(id, m)
    local d = {}
    for slot, p in pairs(type(m.d) == 'table' and m.d or {}) do
        if type(slot) == 'string' and type(p) == 'string' then d[slot] = p end
    end
    if preview and preview.id == id then
        d[preview.slot] = preview.prop ~= '' and preview.prop or nil
        if preview.slot == 'held' and not P.reaching[d.arms or ''] then d.arms = 'out' end
        if preview.slot == 'arms' and not P.reaching[preview.prop] then d.held = nil end
    end
    return d
end

local function build(id)
    local m = men[id]
    if not m then return drop(id) end
    local b = built[id]
    if not b then
        b = { balls = {}, props = {}, zones = {} }
        built[id] = b
        zones(id, b)
    end
    local lift = lifts[id]
    local want = m.s
    if lift and GetGameTimer() < lift.ends then want = math.min(want, lift.stage - 1) end
    if not alive(b.foot) then b.foot = put(P.foot, m, 0.0, true) end
    for i, s in ipairs(P.stages) do
        if i <= want and not alive(b.balls[i]) then
            b.balls[i] = put(P.ball(s.k), m, s.z)
            if b.balls[i] then SetEntityRotation(b.balls[i], (i * 47.0) % 360.0, (i * 83.0) % 360.0, m.h, 2, true) end
        elseif i > want and b.balls[i] then
            World.delete(b.balls[i])
            b.balls[i] = nil
        end
    end
    local d = want == #P.stages and worn(id, m) or {}
    for _, slot in ipairs(P.slotNames) do
        local p, now = d[slot], b.props[slot]
        if now and (now.p ~= p or not alive(now.e)) then
            World.delete(now.e)
            b.props[slot] = nil
        end
        if p and not b.props[slot] and P.known[slot .. '_' .. p] then
            local e = put(('bcs_%s_%s'):format(slot, p), m)
            if e then b.props[slot] = { e = e, p = p } end
        end
    end
    -- loading models waits: it may have been removed meanwhile
    if built[id] ~= b then wipe(b) elseif not men[id] then drop(id) end
end

-- ---------- light ----------

-- Everything on the nearest snowmen that glows, worked out now and then. Which way it goes is worked out every frame.
local lamps = {}

CreateThread(function()
    while true do
        local out, near = {}, {}
        local me = GetEntityCoords(PlayerPedId())
        for id, b in pairs(built) do
            local m = men[id]
            local d = m and #(vec(m) - me) or math.huge
            if d < C.lightDistance then near[#near + 1] = { d = d, m = m, b = b } end
        end
        table.sort(near, function(x, y) return x.d < y.d end)
        for _, n in ipairs(near) do
            for slot, p in pairs(n.b.props) do
                local l = P.lights[slot .. '_' .. p.p]
                if l and #out < C.maxLights then
                    out[#out + 1] = { l = l, at = TreeProps.world(n.m, l[4], l[5], l[6]), seed = #out * 1.7, range = (slot == 'by' or slot == 'body' or slot == 'held') and 3.6 or 2.4 }
                end
            end
        end
        lamps = out
        Wait(400)
    end
end)

-- The colours fairy lights go through.
local CYCLE = { { 255, 90, 70 }, { 255, 200, 70 }, { 90, 235, 110 }, { 90, 160, 255 }, { 235, 110, 220 } }

local function shine(lamp, t)
    local l = lamp.l
    local r, g, b, power, style = l[1], l[2], l[3], 1.6, l[7]
    if style == 'flicker' then
        power = 1.7 + 0.35 * sin(t * 11.0 + lamp.seed) * sin(t * 7.3 + lamp.seed * 2.0) + 0.2 * sin(t * 23.0 + lamp.seed)
    elseif style == 'pulse' then
        power = 1.6 + 0.5 * sin(t * 2.4 + lamp.seed)
    elseif style == 'cycle' then
        local k = t * 0.6 + lamp.seed
        local i, f = math.floor(k), Utils.ease(k % 1.0)
        local x, y = CYCLE[i % #CYCLE + 1], CYCLE[(i + 1) % #CYCLE + 1]
        r, g, b = x[1] + (y[1] - x[1]) * f, x[2] + (y[2] - x[2]) * f, x[3] + (y[3] - x[3]) * f
    end
    DrawLightWithRange(lamp.at.x, lamp.at.y, lamp.at.z, math.floor(r), math.floor(g), math.floor(b), lamp.range, power)
end

CreateThread(function()
    while true do
        local list = lamps
        local t = GetGameTimer() / 1000
        for i = 1, #list do shine(list[i], t) end
        Wait(#list > 0 and 0 or 400)
    end
end)

local function update()
    local me = GetEntityCoords(PlayerPedId())
    for _, id in ipairs(keys(built)) do
        local m = men[id]
        if not m or not rules.on or #(vec(m) - me) > C.distance + 10.0 then drop(id) end
    end
    for _, id in ipairs(keys(men)) do
        local m = men[id]
        if m and rules.on and (built[id] or #(vec(m) - me) < C.distance) then build(id) end
    end
end

-- One at a time: building waits for models, and two at once would make everything twice.
local dirty = true
CreateThread(function()
    local last = 0
    while true do
        if dirty or GetGameTimer() - last > 600 then
            dirty, last = false, GetGameTimer()
            local ok, err = pcall(update)
            if not ok then Utils.warn('snowmen: ' .. tostring(err)) end
        end
        Wait(50)
    end
end)

RegisterNetEvent(RES .. ':client:snowAll', function(list, r)
    if source ~= 65535 then return end
    men, rules = {}, r
    for _, m in ipairs(list) do men[m.id] = m end
    dirty = true
end)

RegisterNetEvent(RES .. ':client:snow', function(m)
    if source ~= 65535 then return end
    if type(m) == 'table' then
        local old = men[m.id]
        men[m.id] = m
        if not old then
            Effects.confetti(vec(m) + up * 0.5, 'snow', 40)
            Effects.sound('place', vec(m), 0.9)
        end
    elseif men[m] then
        Effects.confetti(vec(men[m]) + up * 1.0, 'snow', 110)
        Effects.sound('rustle', vec(men[m]), 1.0)
        men[m] = nil
    end
    dirty = true
end)

-- ---------- driving into one ----------

local LOOK = 0.16               -- seconds ahead: it has to stop being solid before the car gets to it
local WIDE = 0.45               -- how far a snowman reaches from its middle

-- Whether a point is in the way of a vehicle of these dimensions, or will be a moment from now. Works in its own space,
-- so it's right for anything from a bike to a lorry, going forwards, backwards or sideways.
local function inTheWay(veh, lo, hi, m)
    local p = GetOffsetFromEntityGivenWorldCoords(veh, m.x, m.y, m.z + 0.4)
    local v = GetEntitySpeedVector(veh, true)
    if p.z < lo.z - 1.2 or p.z > hi.z + 0.4 then return false end
    for i = 0, 4 do
        local t = LOOK * i / 4
        local x, y = p.x - v.x * t, p.y - v.y * t
        if x > lo.x - WIDE and x < hi.x + WIDE and y > lo.y - WIDE and y < hi.y + WIDE then return true end
    end
    return false
end

-- Asks the server about one at a time. If it says no, the snowman is built again, solid like before.
local hits = {}

CreateThread(function()
    while true do
        local id = next(hits)
        if id then
            if men[id] and not Nui.call('snowCrash', { id = id }).ok and men[id] then
                drop(id)
                dirty = true
            end
            hits[id] = nil
        end
        Wait(300)
    end
end)

CreateThread(function()
    while true do
        local ped, wait = PlayerPedId(), 500
        local veh = rules.on and rules.crash and GetVehiclePedIsIn(ped, false) or 0
        if veh ~= 0 and GetPedInVehicleSeat(veh, -1) == ped then
            wait = 150
            local at = GetEntityCoords(veh)
            local fast = GetEntitySpeed(veh) * 3.6 >= rules.crash
            local lo, hi
            for id, b in pairs(built) do
                local m = men[id]
                if m and not hits[id] and #(vec(m) - at) < 30.0 then
                    wait = 0
                    if fast and not lo then lo, hi = GetModelDimensions(GetEntityModel(veh)) end
                    if fast and inTheWay(veh, lo, hi, m) then
                        hits[id] = true
                        -- the car goes straight through, rather than stopping dead
                        if alive(b.foot) then SetEntityCollision(b.foot, false, false) end
                    end
                end
            end
        end
        Wait(wait)
    end
end)

-- ---------- lifting a ball into place ----------

local function along(path, t)
    for i = 1, #path - 1 do
        local a, b = path[i], path[i + 1]
        if t <= b[1] then
            local k = Utils.ease(Utils.clamp((t - a[1]) / (b[1] - a[1]), 0.0, 1.0))
            return a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k
        end
    end
    return path[#path][2], path[#path][3]
end

-- Everyone sees the ball go up in the player's hands; it becomes part of the snowman when it lands.
RegisterNetEvent(RES .. ':client:snowLift', function(id, stage, src)
    if source ~= 65535 then return end
    local path, m, s = P.lift[stage], men[id], P.stages[stage]
    if not path or not m then return end
    local player = GetPlayerFromServerId(src)
    local ped = player ~= -1 and GetPlayerPed(player) or 0
    local centre = vec(m) + up * s.z
    if ped == 0 or #(GetEntityCoords(ped) - vec(m)) > 8.0 or #(GetEntityCoords(PlayerPedId()) - vec(m)) > C.rollDistance then return end
    lifts[id] = { stage = stage, ends = GetGameTimer() + P.setMs }
    dirty = true
    local mine = ped == PlayerPedId()
    if mine then SnowView.lifting, SnowView.rolling = true, false end
    CreateThread(function()
        local ok, err = pcall(function()
            if mine then
                crouch(ped, false)
                stop(ped)
                -- arm's length from the snowman, facing it
                local out = World.norm(Utils.flat(GetEntityCoords(ped) - vec(m)))
                local at = vec(m) + out * 0.95
                SetEntityCoords(ped, at.x, at.y, GetEntityCoords(ped).z - 1.0, false, false, false, false)
                SetEntityHeading(ped, math.deg(math.atan(out.x, -out.y)))
                FreezeEntityPosition(ped, true)
                play(ped, path.clip, 0, 4.0)
            end
            local e = World.spawn(P.ball(s.k), GetEntityCoords(ped) - up * 0.6)
            local start = GetGameTimer()
            while GetGameTimer() - start < P.setMs and DoesEntityExist(ped) and men[id] do
                local t = (GetGameTimer() - start) / 1000
                local y, z = along(path, t)
                local pos = GetOffsetFromEntityInWorldCoords(ped, 0.0, y, z)
                -- out of the hands and into place
                local k = Utils.ease(Utils.clamp((t - 1.5) / 0.5, 0.0, 1.0))
                pos = pos + (centre - pos) * k
                if alive(e) then
                    SetEntityCoordsNoOffset(e, pos.x, pos.y, pos.z, false, false, false)
                    SetEntityRotation(e, (stage * 47.0) % 360.0, (stage * 83.0) % 360.0, m.h, 2, true)
                end
                Wait(0)
            end
            lifts[id] = nil
            dirty = true
            Effects.confetti(centre - up * (P.radius(s.k) * 0.8), 'snow', 45)
            Effects.sound('place', centre, 1.0)
            -- the snowman's own ball takes over before this one goes
            local till = GetGameTimer() + 1500
            while men[id] and built[id] and not alive(built[id].balls[stage]) and GetGameTimer() < till do Wait(0) end
            World.delete(e)
            if mine then
                Wait(P.liftMs - P.setMs)
                FreezeEntityPosition(ped, false)
                play(ped, 'pat', 48, 4.0)
                if stage == #P.stages then Effects.sound('win', centre, 0.7) end
            end
        end)
        lifts[id] = nil
        if mine then
            FreezeEntityPosition(ped, false)
            SnowView.lifting = false
        end
        if not ok then Utils.warn('lifting: ' .. tostring(err)) end
    end)
end)

-- ---------- rolling your own ----------

local XMAS = joaat('XMAS')

local function snowy()
    return not rules.snowOnly or GetPrevWeatherTypeHashName() == XMAS or GetNextWeatherTypeHashName() == XMAS
end

-- Where a ball of size k would stand, or why it can't.
local function site(ped, k)
    local at, a, d = GetEntityCoords(ped), rad(GetEntityHeading(ped)), P.ahead(k)
    local x, y = at.x - sin(a) * d, at.y + cos(a) * d
    local ok, z = GetGroundZFor_3dCoord(x, y, at.z + 0.5, false)
    if not ok or math.abs(z - (at.z - 1.0)) > 0.8 then return nil, T.snowLevel end
    for i = 0, 5 do
        local b = rad(i * 60.0)
        local good, q = GetGroundZFor_3dCoord(x + cos(b) * 0.5, y + sin(b) * 0.5, z + 0.8, false)
        if not good or math.abs(q - z) > 0.22 then return nil, T.snowLevel end
    end
    -- its face (-Y) looks back at whoever built it
    return { x = x, y = y, z = z, h = GetEntityHeading(ped) }
end

local names = { 'the bottom', 'the body', 'the head' }

local function finish(ped)
    SnowView.rolling = false
    Nui.bar()
    crouch(ped, false)
    if not SnowView.lifting then stop(ped) end        -- the lift is playing by now
end

local function roll(ped, start)
    local id, stage, need = GetPlayerServerId(PlayerId()), start.stage, start.need
    local clip, waiting, started, played, lastK = nil, false, GetGameTimer(), 0, 0
    while SnowView.rolling do
        World.block(21, 22, 23, 36, 44, 75, K.use.id, K.cancel.id)
        SetPedMaxMoveBlendRatio(ped, 1.0)
        local k = sizeOf(id)
        if not k and GetGameTimer() - started > 2000 and not waiting then break end
        -- it's been set down: the answer just isn't here yet
        k = k or lastK
        lastK = k
        local want = 'push_' .. math.floor(Utils.clamp((k + 5) / 10, 0, 3))
        crouch(ped, k < P.crouchBelow)
        -- it can take a moment to start, so not again every frame
        if clip ~= want or GetGameTimer() - played > 500 and not IsEntityPlayingAnim(ped, P.dict, want, 3) then
            play(ped, want, 49, 2.5)
            clip, played = want, GetGameTimer()
        end
        -- the hands only walk over the ball while it's moving
        local v = GetEntitySpeed(ped)
        SetEntityAnimSpeed(ped, P.dict, want, v > 0.15 and Utils.clamp(v / 1.4, 0.5, 1.5) or 0.0)
        local full, near = k >= need, nil
        if stage > 1 then
            local me = GetEntityCoords(ped)
            for _, m in pairs(men) do
                if m.s < #P.stages and k >= P.stages[m.s + 1].k and #(vec(m) - me) < 2.8 then near = m end
            end
        end
        local ready = stage == 1 and full or near ~= nil
        local title = ready and (stage == 1 and 'Big enough!' or 'Ready to lift')
            or full and 'Roll it back to the snowman'
            or ('Roll it around: %s is %d%% there'):format(names[stage], math.floor(k / need * 100))
        Nui.bar(title, ready and { { K.use.label, stage == 1 and 'Set it down' or T.snowPutOn }, { K.cancel.label, 'Leave it' } } or { { K.cancel.label, 'Leave it' } }, ready and 'ok' or 'warn')
        if ready and not waiting and IsDisabledControlJustPressed(0, K.use.id) then
            local spot, why = {}, nil
            if stage == 1 then spot, why = site(ped, k) end
            if not spot then
                Bridge.notify(why, 'error')
            else
                waiting = true
                CreateThread(function()
                    local res = Nui.act('snowPlace', spot)
                    waiting = false
                    if not res then return end
                    SnowView.rolling = false
                    if res.stage == 1 then
                        Wait(250)
                        play(ped, 'pat', 48, 4.0)
                    end
                end)
            end
        end
        if not waiting and (IsDisabledControlJustPressed(0, K.cancel.id) or IsEntityDead(ped) or IsPedRagdoll(ped) or IsPedSwimming(ped) or IsPedInAnyVehicle(ped, true)
            or Bridge.isBlocked() or PlayerPedId() ~= ped) then
            CreateThread(function() Nui.call('snowCancel') end)
            break
        end
        Wait(0)
    end
    finish(ped)
end

local starting = false

local function begin()
    local ped = PlayerPedId()
    if starting or not Session.free() then return end
    if not rules.on then return Bridge.notify(T.snowOff, 'error') end
    if not snowy() then return Bridge.notify(T.snowWeather, 'error') end
    if GetInteriorFromEntity(ped) ~= 0 or IsPedSwimming(ped) then return Bridge.notify(T.snowInside, 'error') end
    starting = true
    local ok, err = pcall(function()
        World.disarm(ped)
        -- scooping up the first handful
        local s = Config.Animations.place
        if World.loadDict(s.dict) then
            TaskPlayAnim(ped, s.dict, s.clip, 4.0, -4.0, s.ms, 0, 0.0, false, false, false)
            Wait(s.ms)
        end
        local res = Nui.act('snowStart')
        if not res then return end
        SnowView.rolling = true
        roll(ped, res)
    end)
    starting = false
    if not ok then
        Utils.warn('rolling: ' .. tostring(err))
        Nui.call('snowCancel')
        finish(ped)
    end
end

if Config.Commands.snowman ~= '' then
    RegisterCommand(Config.Commands.snowman, function() CreateThread(begin) end, false)
    TriggerEvent('chat:addSuggestion', '/' .. Config.Commands.snowman, 'Roll a snowball and build a snowman')
end

RegisterNetEvent(RES .. ':client:snowDrop', function()
    if source == 65535 then SnowView.rolling = false end
end)

-- ---------- the wardrobe ----------

local cam, orbit

local function aimCam(m)
    local a = rad(m.h + orbit)
    -- the panel covers the left of the screen, so the snowman stands right of the middle
    local side = vector3(cos(a), sin(a), 0.0)
    local pos = vec(m) + vector3(sin(a) * 3.6, -cos(a) * 3.6, 1.45)
    local look = vec(m) + up * 1.12 - side * 0.75
    SetCamCoord(cam, pos.x, pos.y, pos.z)
    PointCamAtCoord(cam, look.x, look.y, look.z)
end

local function closeWardrobe()
    if not SnowView.dressing then return end
    SnowView.dressing = false
    preview, dirty = nil, true
    Nui.send('snow', nil)
    SetNuiFocus(false, false)
    RenderScriptCams(false, true, 500, true, false)
    if cam then DestroyCam(cam, false) end
    cam = nil
    SetEntityLocallyVisible(PlayerPedId())
end

openWardrobe = function(id)
    local res = Nui.act('snowWardrobe', { id = id })
    local m = men[id]
    if not res or not m or not Session.free() then return end
    SnowView.dressing = true
    Nui.images()
    orbit = 0.0
    cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
    SetCamFov(cam, 45.0)
    aimCam(m)
    RenderScriptCams(true, true, 600, true, false)
    SetNuiFocus(true, true)
    Nui.send('snow', res.view)
    CreateThread(function()
        while SnowView.dressing do
            local ped = PlayerPedId()
            if not men[id] or IsEntityDead(ped) or Bridge.isBlocked() or #(GetEntityCoords(ped) - vec(m)) > 5.5 then closeWardrobe() break end
            -- whoever's dressing it would stand in front of the camera
            SetEntityLocallyInvisible(ped)
            Wait(0)
        end
    end)
end

RegisterNUICallback('snow:preview', function(d, cb)
    cb({ ok = true })
    if not SnowView.dressing or type(d) ~= 'table' or not men[d.id] then return end
    local slot = type(d.slot) == 'string' and P.catalogue[d.slot] and d.slot
    preview = slot and type(d.prop) == 'string' and { id = d.id, slot = slot, prop = d.prop } or nil
    dirty = true
end)

RegisterNUICallback('snow:turn', function(d, cb)
    cb({ ok = true })
    local by = type(d) == 'table' and Utils.finite(d.by)
    local m = by and SnowView.dressing and cam and men[d.id]
    if not m then return end
    orbit = (orbit + Utils.clamp(by, -90.0, 90.0)) % 360.0
    aimCam(m)
end)

RegisterNUICallback('snow:wear', function(d, cb)
    if not SnowView.dressing or type(d) ~= 'table' then return cb({ ok = false }) end
    local res = Nui.call('snowDress', { id = d.id, slot = d.slot, prop = d.prop })
    if res.ok then
        preview, dirty = nil, true
        play(PlayerPedId(), 'dress', 48, 4.0)
        Effects.sound('place', GetEntityCoords(PlayerPedId()), 0.5)
    end
    cb(res)
end)

RegisterNUICallback('snow:close', function(_, cb)
    closeWardrobe()
    cb({ ok = true })
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    closeWardrobe()
    local ped = PlayerPedId()
    if SnowView.lifting then FreezeEntityPosition(ped, false) end
    crouch(ped, false)
    stop(ped)
end)
