-- Crackers on tables, and the target options on them and on players holding one out.
Placed = {}

local RES = GetCurrentResourceName()
local K, T = Config.Keys, Config.Text
local flatDist = Utils.flatDist
local list, props, hidden = {}, {}, {}       -- by id

local function despawn(id)
    World.delete(props[id])
    props[id] = nil
    Placed.removeZones(id)
end

-- Spawning and target options can wait, and either table can change meanwhile: never walk the live one.
local function keys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    return out
end

local function centre(p) return vector3(p.x, p.y, p.z) end

local function ends(p)
    local c, d = centre(p), Utils.along(p.h) * (Props.grip / 2)
    return c - d, c + d
end

function Placed.hide(id, on)
    hidden[id] = on or nil
    if on then despawn(id) end
end

RegisterNetEvent(RES .. ':client:all', function(all, settings)
    if source ~= 65535 then return end
    Session.settings = settings
    for _, id in ipairs(keys(props)) do despawn(id) end
    list = {}
    for _, p in ipairs(all) do list[p.id] = p end
end)

-- A cracker that changed, or the id of one that's gone.
RegisterNetEvent(RES .. ':client:placed', function(p)
    if source ~= 65535 then return end
    if type(p) == 'table' then
        list[p.id] = p
    else
        list[p] = nil
        hidden[p] = nil
        despawn(p)
    end
end)

RegisterNetEvent(RES .. ':client:settings', function(s)
    if source == 65535 then Session.settings = s end
end)

CreateThread(function()
    Wait(0)
    while true do
        local me = GetEntityCoords(PlayerPedId())
        for _, id in ipairs(keys(list)) do
            local p = list[id]
            local d = p and #(me - centre(p)) or math.huge
            if hidden[id] or d > Config.StreamDistance + 10.0 then
                if props[id] then despawn(id) end
            elseif d < Config.StreamDistance and not (props[id] and DoesEntityExist(props[id])) then
                local e = World.spawn(Props.whole(p.d), centre(p))
                if e and list[id] and not hidden[id] then
                    props[id] = e
                    World.lay(e, centre(list[id]), list[id].h)
                    Placed.addZones(id)
                else
                    World.delete(e)
                end
            end
        end
        Wait(500)
    end
end)

-- ---------- taking an end ----------

local function face(ped, pos)
    if World.seated(ped) then return end
    local at = GetEntityCoords(ped)
    TaskTurnPedToFaceCoord(ped, pos.x, pos.y, at.z, 500)
end

-- One hand on a placed cracker, waiting for somebody to take the other end.
local function waitAt(t)
    local ped = PlayerPedId()
    local grab = { id = t.id, e = t.e }
    Session.grab = grab
    local at = GetEntityCoords(ped)
    local low = t.c.z < at.z - 0.55
    Wait(350)
    local since = GetGameTimer()
    while Session.grab == grab and not Session.pull do
        local p = list[t.id]
        local mine = p and (p['e' .. t.e] == GetPlayerServerId(PlayerId()))
        if GetGameTimer() - since > 1200 and not mine then break end
        Nui.bar('Waiting for someone to take the other end', { { K.cancel.label, 'Let go' } }, 'warn')
        if not low and not World.playing(ped, 'table') and GetGameTimer() - (grab.played or 0) > 800 then
            grab.played = GetGameTimer()
            World.play(ped, 'table', true, 4.0)
        end
        World.block(K.cancel.id)
        if IsDisabledControlJustPressed(0, K.cancel.id) or #(GetEntityCoords(ped) - at) > 0.7 or IsEntityDead(ped) or Bridge.isBlocked() then
            CreateThread(function() Nui.call('release') end)
            break
        end
        Wait(0)
    end
    if Session.grab == grab then Session.grab = nil end
    if not Session.pull then
        World.stop(ped, 'table')
        Nui.bar()
    end
end

local busy = false

local function act(name, t)
    if busy then return end
    busy = true
    CreateThread(function()
        local ped = PlayerPedId()
        if name == 'join' then
            if t.id == 0 then Debug.join() else Nui.act('join', { target = t.id }) end
        elseif name == 'pickup' then
            face(ped, t.c)
            if Nui.act('pickup', { id = t.id }) then
                World.play(ped, 'table', false, 5.0)
                Wait(450)
                World.stop(ped, 'table')
            end
        else
            Session.held = nil
            face(ped, t.c)
            local res = Nui.act('grab', { id = t.id, e = t.e })
            busy = false
            if res and res.waiting and not Session.pull then
                if res.debug then Debug.grabbed(t.c) end
                waitAt(t)
            end
        end
        busy = false
    end)
end

-- ---------- target options ----------

local function free()
    local ped = PlayerPedId()
    return not busy and not SnowView.rolling and not SnowView.dressing and not SnowView.lifting and not AdventView.open and not Session.pull and not Session.grab and not Hold.placing and not Nui.admin
        and not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) and not Bridge.isBlocked()
end

local function inReach(p, range)
    local me = GetEntityCoords(PlayerPedId())
    return math.abs(me.z - p.z) < 1.5 and flatDist(me, p) < range
end

local zones = {}            -- [placed id] = { handles }

function Placed.removeZones(id)
    for _, z in ipairs(zones[id] or {}) do Bridge.removeZone(z) end
    zones[id] = nil
end

-- The options look the cracker up every time, so they stay right while it changes.
function Placed.addZones(id)
    local p = list[id]
    if zones[id] or not p then return end
    local function live()
        local now = list[id]
        return now and not now.b and not hidden[id] and free() and now or nil
    end
    local size = vector3(0.30, 0.50, 0.36)
    zones[id] = {
        Bridge.addZone({
            coords = centre(p), heading = p.h - 90.0, size = size, distance = 2.5, label = T.takeEnd, icon = 'fas fa-hand-back-fist',
            canInteract = function()
                local now = live()
                return now ~= nil and not (now.e1 and now.e2) and inReach(now, math.min(Session.settings.reach, 1.0))
            end,
            onSelect = function()
                local now = live()
                if not now then return end
                -- the end on my side, or the other one when that's taken
                local me, a, b = GetEntityCoords(PlayerPedId()), ends(now)
                local e = flatDist(me, a) <= flatDist(me, b) and 1 or 2
                if now['e' .. e] then e = 3 - e end
                act('grab', { id = id, e = e, c = centre(now) })
            end,
        }),
        Bridge.addZone({
            coords = centre(p), heading = p.h - 90.0, size = size, distance = 2.5, label = T.pickup, icon = 'fas fa-hand-holding',
            canInteract = function()
                local now = live()
                return now ~= nil and not now.e1 and not now.e2 and not Session.held and inReach(now, Session.settings.reach)
                    and (Session.settings.pickup == 'anyone' or now.mine)
            end,
            onSelect = function()
                local now = live()
                if now then act('pickup', { id = id, c = centre(now) }) end
            end,
        }),
    }
end

-- ---------- crackers other players hold out ----------

-- Aim at the player: the zone covers them and the cracker in front of them, and follows when they move.
local holding = {}          -- [server id] = { zone, pos, h }

local function holder(id)
    for _, o in ipairs(World.holders) do
        if o.id == id and DoesEntityExist(o.ped) and not World.hide[id] then return o end
    end
end

local function dropHolder(id)
    Bridge.removeZone(holding[id].zone)
    holding[id] = nil
end

CreateThread(function()
    while true do
        local me, seen = GetEntityCoords(PlayerPedId()), {}
        for _, o in ipairs(World.holders) do
            local id = o.id
            local pos = holder(id) and GetEntityCoords(o.ped)
            if pos and #(pos - me) < 6.0 then
                seen[id] = true
                local old = holding[id]
                local h = GetEntityHeading(o.ped)
                local turned = old and math.abs((h - old.h + 540.0) % 360.0 - 180.0) or 0.0
                if old and (#(pos - old.pos) > 0.15 or turned > 20.0) then
                    dropHolder(id)
                    old = nil
                end
                if not old then
                    holding[id] = { pos = pos, h = h, zone = Bridge.addZone({
                        coords = GetOffsetFromEntityInWorldCoords(o.ped, 0.0, 0.3, 0.0), heading = h, size = vector3(0.9, 1.3, 2.0),
                        distance = Session.settings.reach + 1.0, label = T.pull, icon = 'fas fa-gift',
                        canInteract = function()
                            local now = holder(id)
                            return now ~= nil and free() and #(GetEntityCoords(PlayerPedId()) - World.grip(now.ped, Props.grip)) < Session.settings.reach
                        end,
                        onSelect = function() act('join', { id = id }) end,
                    }) }
                end
            end
        end
        for _, id in ipairs(keys(holding)) do
            if not seen[id] then dropHolder(id) end
        end
        Wait(350)
    end
end)
