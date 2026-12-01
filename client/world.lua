-- Local props: spawning, posing, and keeping every player's held cracker and paper crown attached.
-- Nothing here is networked. Each client builds what it sees from player state, so it works for late joiners too.
World = { hide = {} }

local deg, asin, atan = math.deg, math.asin, math.atan

function World.loadModel(model)
    local hash = joaat(model)
    if not IsModelInCdimage(hash) then
        Utils.warn('missing model ' .. model)
        return nil
    end
    RequestModel(hash)
    local stop = GetGameTimer() + 5000
    while not HasModelLoaded(hash) and GetGameTimer() < stop do Wait(0) end
    if HasModelLoaded(hash) then return hash end
    SetModelAsNoLongerNeeded(hash)          -- too slow: don't leave it asked for
end

-- Every object made here is remembered, so stopping the resource can't leave any behind.
local made = {}

-- solid: keeps the model's collision. Switching it off and on again can leave a frozen prop without any.
function World.spawn(model, pos, alpha, solid)
    local hash = World.loadModel(model)
    if not hash then return nil end
    local e = CreateObjectNoOffset(hash, pos.x, pos.y, pos.z, false, false, false)
    SetModelAsNoLongerNeeded(hash)
    if e == 0 then return nil end
    if not solid then SetEntityCollision(e, false, false) end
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

function World.alive(e) return e ~= nil and DoesEntityExist(e) end

-- What's between two points: where, the surface's normal and the entity. nil when there's nothing.
function World.probe(a, b, ped)
    local _, hit, at, normal, entity = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, 1 | 2 | 16, ped, 7))
    if hit == 1 then return at, normal, entity end
end

-- The same, along the way the camera looks, up to reach past the ped.
function World.aim(ped, reach)
    local c, r = GetGameplayCamCoord(), GetGameplayCamRot(2)
    local p, y = math.rad(r.x), math.rad(r.z)
    local f = vector3(-math.sin(y) * math.cos(p), math.cos(y) * math.cos(p), math.sin(p))
    return World.probe(c, c + f * (reach + #(c - GetEntityCoords(ped))), ped)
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

function World.stopAll(ped)
    for _, clip in ipairs(Props.clips) do World.stop(ped, clip) end
end

-- Keeps a set of controls off for this frame: the ones that would fight, aim or change weapon, and any others given.
local BLOCKED = { 24, 25, 37, 140, 141, 142, 257 }

function World.block(...)
    for _, c in ipairs(BLOCKED) do DisableControlAction(0, c, true) end
    for _, c in ipairs({ ... }) do DisableControlAction(0, c, true) end
end

-- The whole body, for a pose nothing else may touch: not the idle under it, not looking round, IK, fidgets or gestures.
function World.hold(ped, clip, on)
    SetPedCanHeadIk(ped, not on)
    SetPedCanArmIk(ped, not on)
    SetPedCanLegIk(ped, not on)
    SetPedCanTorsoIk(ped, not on)
    SetPedCanPlayAmbientAnims(ped, not on)
    SetPedCanPlayAmbientBaseAnims(ped, not on)
    SetPedCanPlayGestureAnims(ped, not on)
    SetPedCanPlayVisemeAnims(ped, not on, 0)
    if not on then return World.stop(ped, clip) end
    TaskClearLookAt(ped)
    local dict = Config.Animations.dict
    if World.loadDict(dict) then TaskPlayAnim(ped, dict, clip, 4.0, -4.0, -1, 1, 0.0, false, false, false) end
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

local function attach(e, ped, bone, o, rx, ry, rz)
    AttachEntityToEntity(e, ped, GetPedBoneIndex(ped, bone), o.x, o.y, o.z, rx, ry, rz, false, false, false, false, 2, true)
end

function World.toHand(e, ped) attach(e, ped, Props.hand, Props.handOffset, 0.0, 0.0, Props.handAngle) end
function World.toHead(e, ped) attach(e, ped, Config.CrownBone, Config.CrownOffset, 0.0, 0.0, 0.0) end

-- The calendar, as everyone else sees it.
function World.toChest(e, ped)
    local r = AdventProps.rot
    attach(e, ped, AdventProps.bone, AdventProps.offset, r.x, r.y, r.z)
end

-- Sitting in a chair, in an emote that owns the body, ... : don't walk or turn this ped.
function World.seated(ped)
    return IsEntityAttached(ped) or IsPedUsingAnyScenario(ped) or IsEntityPositionFrozen(ped)
end

-- ---------- held crackers and crowns ----------

local rigs = {}         -- [server id] = { hold = { model, entity, ped }, crown = { ... } }

local function part(rig, key, model, ped, fix)
    local p = rig[key]
    if p and (p.model ~= model or p.ped ~= ped or not DoesEntityExist(p.entity)) then
        World.delete(p.entity)
        p, rig[key] = nil, nil
    end
    if model and not p then
        local e = World.spawn(model, GetEntityCoords(ped))
        if e then
            fix(e, ped)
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

-- Player state as a table. Players can write their own, so nothing about it can be taken for granted.
local function stateOf(id, key)
    local v = Player(id).state[key]
    return type(v) == 'table' and v or {}
end

-- A key of a set, whatever it is asked with.
local function has(set, v) return type(v) == 'string' and set[v] end

function World.refresh(id, player)
    local ped = GetPlayerPed(player)
    local hold, crown, shown = stateOf(id, 'bccHold'), stateOf(id, 'bccCrown'), not World.hide[id]
    local model = shown and hold.m == 'hold' and has(Props.isDesign, hold.d) and Props.whole(hold.d) or nil
    local calendar = shown and hold.m == 'advent' and AdventProps.full or nil
    local hat = has(Props.isCrown, crown.c) and 'bcc_crown_' .. crown.c or nil
    if not rigs[id] and not model and not hat and not calendar then return end
    local rig = rigs[id] or {}
    rigs[id] = rig
    part(rig, 'hold', model, ped, World.toHand)
    part(rig, 'crown', hat, ped, World.toHead)
    part(rig, 'calendar', calendar, ped, World.toChest)
    if not next(rig) and rigs[id] == rig then rigs[id] = nil end
end

function World.refreshNow(id)
    local player = GetPlayerFromServerId(id)
    if player ~= -1 then World.refresh(id, player) end
end

-- Other players nearby holding a cracker out, refreshed a few times a second: { id, ped }
World.holders = {}

CreateThread(function()
    while true do
        local seen, holders = {}, {}
        local me = GetEntityCoords(PlayerPedId())
        for _, player in ipairs(GetActivePlayers()) do
            local id, ped = GetPlayerServerId(player), GetPlayerPed(player)
            if ped ~= 0 and #(GetEntityCoords(ped) - me) < Config.HeldDistance then
                seen[id] = true
                World.refresh(id, player)
                local hold = stateOf(id, 'bccHold')
                if hold.m == 'hold' and not hold.x and has(Props.isDesign, hold.d) and player ~= PlayerId() then holders[#holders + 1] = { id = id, ped = ped } end
            end
        end
        for id in pairs(rigs) do
            if not seen[id] then drop(id) end
        end
        World.holders = holders
        Wait(350)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for e in pairs(made) do World.delete(e) end
end)
