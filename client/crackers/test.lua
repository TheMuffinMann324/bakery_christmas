-- The NPC an admin pulls against with Test in the panel. Only they see it.
TestPull = {}

local MODELS = { 'mp_m_freemode_01', 'mp_f_freemode_01' }     -- the skeletons the clips were made for
local npc

local function outfit(ped, female)
    SetPedDefaultComponentVariation(ped)
    SetPedHeadBlendData(ped, female and 25 or 4, female and 25 or 4, 0, 4, 4, 0, 0.5, 0.5, 0.0, false)
    SetPedComponentVariation(ped, 2, 4, 0, 0)
    SetPedHairColor(ped, 3, 3)
end

local function remove(ped)
    World.delete(ped)
    if npc == ped then npc = nil end
end

-- Appears in front of the player, facing them.
function TestPull.partner()
    remove(npc)
    local me, female = PlayerPedId(), math.random(2) == 2
    local hash = World.loadModel(MODELS[female and 2 or 1])
    if not hash then return nil end
    local p = GetOffsetFromEntityInWorldCoords(me, 0.0, 1.5, 0.0)
    local ok, z = GetGroundZFor_3dCoord(p.x, p.y, p.z + 0.6, false)
    local ped = CreatePed(26, hash, p.x, p.y, ok and math.abs(z + 1.0 - p.z) < 1.5 and z or p.z - 1.0, (GetEntityHeading(me) + 180.0) % 360.0, false, false)
    SetModelAsNoLongerNeeded(hash)
    if ped == 0 then return nil end
    npc = ped
    SetEntityAsMissionEntity(ped, true, true)
    outfit(ped, female)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    SetPedCanRagdoll(ped, false)
    return ped
end

function TestPull.finished()
    local ped = npc
    if not ped or not DoesEntityExist(ped) then return end
    World.stopAll(ped)
    SetTimeout(2500, function()
        if npc == ped then remove(ped) end
    end)
end

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() then remove(npc) end
end)
