-- Local props: spawning, posing, and keeping every player's held cracker and paper crown attached.
-- Nothing here is networked. Each client builds what it sees from player state, so it works for late joiners too.
World = { hide = {}, reserved = {} }

local deg, asin, atan = math.deg, math.asin, math.atan

function World.loadModel(model)
    local hash = joaat(model)
    if not IsModelInCdimage(hash) then
        Utils.debug('missing model', model)
        return nil
    end
    RequestModel(hash)
    local stop = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < stop do Wait(0) end
    return HasModelLoaded(hash) and hash or nil
end

-- Every object made here is remembered, so stopping the resource can't leave any behind.
local made = {}

function World.spawn(model, pos, alpha)
    local hash = World.loadModel(model)
    if not hash then return nil end
    local e = CreateObjectNoOffset(hash, pos.x, pos.y, pos.z, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    if e == 0 then return nil end
    SetEntityCollision(e, false, false)
    FreezeEntityPosition(e, true)
    if alpha then SetEntityAlpha(e, alpha, false) end
    made[e] = true
    return e
end

function World.delete(e)
    if not e then return end
    made[e] = nil
    if DoesEntityExist(e) then
        SetEntityAsMissionEntity(e, true, true)
        DeleteEntity(e)
    end
end

function World.loadDict(dict)
    RequestAnimDict(dict)
    local stop = GetGameTimer() + 5000
    while not HasAnimDictLoaded(dict) and GetGameTimer() < stop do Wait(0) end
    return HasAnimDictLoaded(dict)
end

-- Upper body only, over whatever the legs are doing. loop / hold the last frame.
function World.play(ped, clip, loop, blend)
    local dict = Config.Animations.dict
    if not World.loadDict(dict) then return end
    TaskPlayAnim(ped, dict, clip, blend or 4.0, -4.0, -1, (loop and 1 or 2) + 16 + 32, 0.0, false, false, false)
end

-- Puts a weapon away the normal way and waits for it. Forcing the swap resets the ped's motion, which shows as a
-- T-pose for a frame when a clip starts on top of it.
function World.disarm(ped)
    if GetSelectedPedWeapon(ped) == `WEAPON_UNARMED` then return end
    SetCurrentPedWeapon(ped, `WEAPON_UNARMED`, false)
    local stop = GetGameTimer() + 1200
    while GetGameTimer() < stop and GetCurrentPedWeaponEntityIndex(ped) ~= 0 do Wait(0) end
end

-- Loaded up front and kept, so a clip never starts on the frame its dictionary arrives.
CreateThread(function() World.loadDict(Config.Animations.dict) end)

function World.stop(ped, clip)
    StopAnimTask(ped, Config.Animations.dict, clip, -4.0)
end

function World.playing(ped, clip)
    return IsEntityPlayingAnim(ped, Config.Animations.dict, clip, 3)
end

-- ---------- posing ----------

function World.norm(v)
    local l = #v
    return l > 0.0001 and v / l or vector3(1.0, 0.0, 0.0)
end

local function cross(a, b)
    return vector3(a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x)
end

-- Puts a cracker's origin at pos, pointing along dir, the right way up. Rotation order 2 (yaw, pitch, roll).
function World.point(e, pos, dir)
    local x = World.norm(dir)
    local y = cross(vector3(0.0, 0.0, 1.0), x)
    y = #y > 0.001 and World.norm(y) or vector3(0.0, 1.0, 0.0)
    local z = cross(x, y)
    SetEntityCoordsNoOffset(e, pos.x, pos.y, pos.z, false, false, false)
    SetEntityRotation(e, deg(asin(Utils.clamp(y.z, -1.0, 1.0))), deg(atan(-x.z, z.z)), deg(atan(-y.x, y.y)), 2, true)
end

-- A cracker lying on something: its centre and which way it points.
function World.lay(e, centre, h)
    local dir = Utils.along(h)
    World.point(e, centre - dir * (Props.grip / 2), dir)
end

-- The grip point of a ped's right hand.
function World.grip(ped, along)
    local o, a, d = Props.handOffset, math.rad(Props.handAngle), along or 0.0
    return GetPedBoneCoords(ped, Props.hand, o.x + math.cos(a) * d, o.y + math.sin(a) * d, o.z)
end

function World.toHand(e, ped)
    local o = Props.handOffset
    AttachEntityToEntity(e, ped, GetPedBoneIndex(ped, Props.hand), o.x, o.y, o.z, 0.0, 0.0, Props.handAngle, false, false, false, false, 2, true)
end

function World.toHead(e, ped)
    local o = Config.CrownOffset
    AttachEntityToEntity(e, ped, GetPedBoneIndex(ped, Config.CrownBone), o.x, o.y, o.z, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
end

-- Sitting in a chair, in an emote that owns the body, ... : don't walk or turn this ped.
function World.seated(ped)
    return IsEntityAttached(ped) or IsPedUsingAnyScenario(ped) or IsEntityPositionFrozen(ped)
end

-- ---------- held crackers and crowns ----------

local rigs = {}         -- [server id] = { hold = { model, entity, ped }, crown = { ... } }

local function part(rig, key, model, ped, attach)
    local p = rig[key]
    if p and (p.model ~= model or p.ped ~= ped or not DoesEntityExist(p.entity)) then
        World.delete(p.entity)
        p, rig[key] = nil, nil
    end
    if model and not p then
        local e = World.spawn(model, GetEntityCoords(ped))
        if e then
            attach(e, ped)
            rig[key] = { model = model, entity = e, ped = ped }
        end
    end
end

local function drop(id)
    local rig = rigs[id]
    if not rig then return end
    for _, p in pairs(rig) do World.delete(p.entity) end
    rigs[id] = nil
end

function World.refresh(id, player)
    local ped = GetPlayerPed(player)
    local state = Player(id).state
    local hold, crown = state.bccHold, state.bccCrown
    local model = hold and hold.m == 'hold' and Props.isDesign[hold.d] and not World.hide[id] and Props.whole(hold.d) or nil
    local hat = crown and Props.isCrown[crown.c] and 'bcc_crown_' .. crown.c or nil
    if not rigs[id] and not model and not hat then return end
    rigs[id] = rigs[id] or {}
    part(rigs[id], 'hold', model, ped, World.toHand)
    part(rigs[id], 'crown', hat, ped, World.toHead)
    if not next(rigs[id]) then rigs[id] = nil end
end

-- Players close enough to matter, refreshed a few times a second: { id, player, ped, design }
World.holders = {}

CreateThread(function()
    while true do
        local seen, holders = {}, {}
        local me = GetEntityCoords(PlayerPedId())
        for _, player in ipairs(GetActivePlayers()) do
            local id, ped = GetPlayerServerId(player), GetPlayerPed(player)
            if ped ~= 0 and #(GetEntityCoords(ped) - me) < 90.0 then
                seen[id] = true
                World.refresh(id, player)
                local hold = Player(id).state.bccHold
                if hold and hold.m == 'hold' and not hold.x and player ~= PlayerId() then holders[#holders + 1] = { id = id, ped = ped, design = hold.d } end
            end
        end
        for id in pairs(rigs) do
            if not seen[id] then drop(id) end
        end
        local npc = Debug and Debug.offering()
        if npc then holders[#holders + 1] = npc end
        World.holders = holders
        Wait(350)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for e in pairs(made) do
        if DoesEntityExist(e) then
            SetEntityAsMissionEntity(e, true, true)
            DeleteEntity(e)
        end
    end
end)
