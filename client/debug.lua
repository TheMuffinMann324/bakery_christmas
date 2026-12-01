-- Debug mode's NPC: a local ped that plays the other player through the real flows, so one admin can test everything.
--   hold a debug cracker out        it walks up and takes the other end
--   take an end of a placed one     it walks round and takes the opposite end
--   "NPC offers"                    it holds one out, with the same target option a player's cracker has
Debug = Debug or {}
Debug.state = { on = false }

local RES = GetCurrentResourceName()
local MODELS = { 'mp_m_freemode_01', 'mp_f_freemode_01' }     -- the skeletons the clips were made for
local npc, offer, coming, leaveAt

local function outfit(ped, female)
    SetPedDefaultComponentVariation(ped)
    SetPedHeadBlendData(ped, female and 25 or 4, female and 25 or 4, 0, 4, 4, 0, 0.5, 0.5, 0.0, false)
    SetPedComponentVariation(ped, 2, 4, 0, 0)
    SetPedHairColor(ped, 3, 3)
end

local function remove()
    if offer then
        World.delete(offer.prop)
        offer = nil
    end
    if npc and DoesEntityExist(npc) then
        SetEntityAsMissionEntity(npc, true, true)
        DeleteEntity(npc)
    end
    npc, coming = nil, nil
end

local function make(pos, heading)
    if npc and DoesEntityExist(npc) then return npc end
    local female = math.random(2) == 2
    local hash = World.loadModel(MODELS[female and 2 or 1])
    if not hash then return nil end
    npc = CreatePed(26, hash, pos.x, pos.y, pos.z - 1.0, heading, false, false)
    SetModelAsNoLongerNeeded(hash)
    if npc == 0 then
        npc = nil
        return nil
    end
    SetEntityAsMissionEntity(npc, true, true)
    outfit(npc, female)
    SetBlockingOfNonTemporaryEvents(npc, true)
    SetEntityInvincible(npc, true)
    SetPedCanRagdoll(npc, false)
    return npc
end

local function near(ped, right, forward)
    local p = GetOffsetFromEntityInWorldCoords(ped, right, forward, 0.0)
    local ok, z = GetGroundZFor_3dCoord(p.x, p.y, p.z + 0.6, false)
    return vector3(p.x, p.y, ok and math.abs(z + 1.0 - p.z) < 1.5 and z + 1.0 or p.z)
end

-- The NPC for a pull that's starting. A quick test has none yet, so it appears in front of the player.
function Debug.partner()
    leaveAt = nil
    local me = PlayerPedId()
    if npc and DoesEntityExist(npc) and #(GetEntityCoords(npc) - GetEntityCoords(me)) < 4.0 then return npc end
    remove()
    return make(near(me, 0.0, 1.5), (GetEntityHeading(me) + 180.0) % 360.0)
end

function Debug.putDown()
    if offer then
        World.delete(offer.prop)
        offer = nil
    end
end

-- A pull ended: the NPC hangs around in case there's another one.
function Debug.finished()
    coming = nil
    if npc and DoesEntityExist(npc) then
        for _, clip in ipairs({ 'tug_a', 'tug_b', 'tug_a_far', 'tug_b_far', 'win', 'lose', 'crown' }) do World.stop(npc, clip) end
        leaveAt = GetGameTimer() + (Debug.state.on and 60000 or 2500)
    end
end

-- Walks the NPC somewhere. Returns true when it got there and `keep` still holds.
local function walk(goal, face, keep)
    local me = npc
    TaskGoStraightToCoord(me, goal.x, goal.y, goal.z, 1.0, 8000, 0.0, 0.1)
    local stop = GetGameTimer() + 8000
    local function left()
        local p = GetEntityCoords(me)
        return #(vector3(p.x, p.y, 0.0) - vector3(goal.x, goal.y, 0.0))
    end
    while GetGameTimer() < stop and left() > 0.3 do
        if npc ~= me or not DoesEntityExist(me) or not keep() then return false end
        Wait(50)
    end
    -- stuck behind furniture: put it there, this is only for testing
    if left() > 0.6 then SetEntityCoords(me, goal.x, goal.y, goal.z - 1.0, false, false, false, false) end
    TaskTurnPedToFaceCoord(me, face.x, face.y, face.z, 600)
    Wait(600)
    return npc == me and keep()
end

local function come(getGoal, getFace, keep, clip, delay)
    if coming or not Debug.state.on then return end
    coming = {}
    local mine = coming
    leaveAt = nil
    Debug.putDown()
    CreateThread(function()
        local me = PlayerPedId()
        Wait(delay)
        if keep() and make(near(me, 1.5, 3.5), (GetEntityHeading(me) + 180.0) % 360.0) and walk(getGoal(), getFace(), keep) then
            if clip then
                World.play(npc, clip, true, 4.0)
                Wait(700)
            end
            if keep() then
                local res = Nui.call('admin:debugTake')
                if not res.ok and res.error then Bridge.notify(res.error, 'error') end
            end
        end
        if npc and clip and not Session.pull then World.stop(npc, clip) end
        if coming == mine then coming = nil end
        if not Session.pull then leaveAt = GetGameTimer() + 60000 end
    end)
end

-- Held out: comes over after a moment, unless I'm busy looking for somewhere to put it. Tries again if I move.
CreateThread(function()
    local standing, at = 0, nil
    while true do
        local held = Session.held
        if Debug.state.on and held and held.debug and not Session.pull and not Hold.placing and not coming then
            local pos = GetEntityCoords(PlayerPedId())
            if at and #(pos - at) < 0.15 then standing = standing + 1 else standing = 0 end
            at = pos
            if standing >= 5 then           -- stood still for 2.5 s
                standing = 0
                local function keep()
                    return Session.held == held and not Session.pull and not Hold.placing and #(GetEntityCoords(PlayerPedId()) - pos) < 0.8
                end
                come(function() return near(PlayerPedId(), 0.0, Props.stand + 0.15) end, function() return GetEntityCoords(PlayerPedId()) end, keep, nil, 0)
            end
        else
            standing, at = 0, nil
        end
        if leaveAt and GetGameTimer() > leaveAt and not Session.pull and not coming and not offer then
            leaveAt = nil
            remove()
        end
        Wait(500)
    end
end)

-- I took an end of a placed debug cracker: the NPC goes to the opposite side of it.
function Debug.grabbed(centre)
    local me = PlayerPedId()
    local grab = nil
    local function keep()
        grab = grab or Session.grab
        return Session.grab ~= nil and Session.grab == grab and not Session.pull
    end
    local function goal()
        local p = GetEntityCoords(me)
        local away = vector3(centre.x - p.x, centre.y - p.y, 0.0)
        local dir = World.norm(away)
        return vector3(centre.x, centre.y, p.z) + dir * math.max(#away, Props.stand / 2)
    end
    come(goal, function() return centre end, keep, centre.z > GetEntityCoords(me).z - 0.55 and 'table' or nil, 1200)
end

-- ---------- the NPC holds one out ----------

RegisterNetEvent(RES .. ':client:debugOffer', function(d)
    if source ~= 65535 or Session.pull then return end
    remove()
    leaveAt = nil
    local me = PlayerPedId()
    local ped = make(near(me, 0.0, 2.6), (GetEntityHeading(me) + 180.0) % 360.0)
    if not ped then return end
    local prop = World.spawn(Props.whole(d.design), GetEntityCoords(ped))
    if not prop then return remove() end
    World.toHand(prop, ped)
    World.play(ped, 'offer', true, 4.0)
    offer = { prop = prop, ped = ped, id = d.id, design = d.design }
end)

-- Listed with the real holders, so it goes through the same prompt.
function Debug.offering()
    if offer and DoesEntityExist(offer.ped) and not Session.pull then
        return { id = 0, ped = offer.ped, design = offer.design }
    end
end

function Debug.join()
    if not offer then return end
    local res = Nui.call('admin:debugJoin', { id = offer.id })
    if not res.ok and res.error then Bridge.notify(res.error, 'error') end
end

-- ---------- readout ----------

local function line(y, text)
    SetTextFont(4)
    SetTextScale(0.0, 0.34)
    SetTextColour(246, 246, 245, 230)
    SetTextOutline()
    BeginTextCommandDisplayText('STRING')
    AddTextComponentSubstringPlayerName(text)
    EndTextCommandDisplayText(0.016, y)
end

RegisterNetEvent(RES .. ':client:debug', function(d)
    if source ~= 65535 or type(d) ~= 'table' then return end
    local was = Debug.state.on
    Debug.state = d
    Nui.send('debug', d)
    if not d.on then
        Debug.putDown()
        if not Session.pull then remove() end
        return
    end
    if was then return end
    CreateThread(function()
        while Debug.state.on do
            local s, p = Debug.state, Session.pull
            line(0.30, ('CRACKER DEBUG   outcome: %s   npc: %s   jackpot: %s   real prizes: %s'):format(s.outcome, s.npc, s.jackpot and 'forced' or 'normal', s.pay and 'yes' or 'no'))
            local doing = p and (p.snap and 'bang' or p.gap and 'tug' or 'getting into place') or Session.grab and 'waiting on a table' or Session.held and 'holding' or 'idle'
            line(0.323, ('state: %s   npc: %s'):format(doing, offer and 'offering' or coming and 'coming over' or npc and 'standing by' or 'none'))
            if p and p.gap then
                line(0.346, ('you: %s   hands %.1f cm apart (cracker %.0f)   tension %d%%   tug %+.2f (- a, + b)'):format(
                    p.me, p.gap * 100, Props.grip * 100, math.floor((p.tension or 0) * 100), p.tugPos or 0.0))
            end
            Wait(0)
        end
    end)
end)

AddEventHandler('onResourceStop', function(name)
    if name == RES then remove() end
end)
