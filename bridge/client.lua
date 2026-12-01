-- ============================================================
-- CLIENT BRIDGE
-- Notifications go through kq_link, with ox_lib as the fallback. Edit to swap them.
-- ============================================================
Bridge = {}

local kq = exports.kq_link

-- kind: 'info' | 'success' | 'error' | 'warning'
function Bridge.notify(message, kind)
    if not message or message == '' then return end
    local ok = pcall(function() kq:Notify(message, kind or 'info') end)
    if not ok then
        lib.notify({ description = message, type = (not kind or kind == 'info') and 'inform' or kind })
    end
end

RegisterNetEvent('bakery_christmas:client:notify', function(message, kind)
    if source == 65535 then Bridge.notify(message, kind) end
end)

-- Return true to stop this player using crackers (cuffed, dead, ...).
function Bridge.isBlocked()
    local s = LocalPlayer.state
    return s.isCuffed or s.isDead or s.dead or false
end

-- A player who was crouching to roll a snowball stands up again. Set your own walking style here if you save one.
function Bridge.restoreWalk(ped)
    ResetPedMovementClipset(ped, 0.5)
end

-- ---------- targeting ----------
-- Options go through kq_link, so they use whatever target it's set up for. Zones rather than entities: ox_target ignores
-- options added to a player's ped, and small props have nothing for its raycast to hit.
--
-- zone = { coords, heading, size (x across, y along, z up), label, icon, distance, canInteract, onSelect }
-- Returns a handle for Bridge.removeZone, or nil.
local TARGET_EVENT = GetCurrentResourceName() .. ':target:'
local zones, nextZone = {}, 0

function Bridge.addZone(zone)
    nextZone = nextZone + 1
    local id, event = nextZone, TARGET_EVENT .. nextZone
    local function canInteract()
        if not zones[id] then return false end
        local ok, res = pcall(zone.canInteract)
        return ok and res == true
    end
    local function select()
        if canInteract() then zone.onSelect() end
    end
    local rotation = vector3(0.0, 0.0, zone.heading)
    -- kq_link takes the length (along) first
    local scale = vector3(zone.size.y, zone.size.x, zone.size.z)
    zones[id] = {}
    local ok, handle = pcall(function()
        return kq:AddZoneToTargeting(zone.coords, rotation, scale, zone.label, event, canInteract, nil, zone.distance, zone.icon)
    end)
    if ok and handle then
        -- one event per option: not every target hands its data back
        zones[id] = { target = handle, event = AddEventHandler(event, function() CreateThread(select) end) }
        return id
    end
    -- targeting is switched off in kq_link: its own prompt
    ok, handle = pcall(function()
        return kq:AddInteractionZone(zone.coords, rotation, scale, '[E] ' .. zone.label, zone.label, 38, function() CreateThread(select) end,
            canInteract, nil, zone.distance, zone.icon)
    end)
    if ok and handle then
        zones[id] = { prompt = handle }
        return id
    end
    zones[id] = nil
    Utils.warn('kq_link could not add a target zone: ' .. tostring(handle))
end

function Bridge.removeZone(id)
    local z = id and zones[id]
    if not z then return end
    zones[id] = nil
    if z.event then RemoveEventHandler(z.event) end
    pcall(function()
        if z.target then kq:RemoveTargetZone(z.target) end
        if z.prompt then z.prompt.Delete() end
    end)
end

-- They belong to kq_link as far as the target is concerned, so nobody else cleans them up.
AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for id in pairs(zones) do Bridge.removeZone(id) end
end)

-- ---------- item pictures ----------
-- { path, ext, items = { [name] = file or url } }. The folder and the items come from kq_link. items only lists the ones
-- whose picture isn't simply <name>.<ext>.
function Bridge.itemImages()
    local out = { path = '', ext = 'png', items = {} }
    pcall(function()
        local path, ext = kq:GetInventoryImagePath()
        out.path, out.ext = type(path) == 'string' and path or '', type(ext) == 'string' and ext or 'png'
    end)
    pcall(function()
        for name, item in pairs(kq:GetInventoryItems() or {}) do
            if type(item) == 'table' and type(item.image) == 'string' and item.image ~= '' then out.items[name] = item.image end
        end
    end)
    -- ox keeps a custom picture in client.image, which kq_link's list leaves out
    if GetResourceState('ox_inventory') == 'started' then
        pcall(function()
            for name, item in pairs(exports.ox_inventory:Items()) do
                local image = type(item) == 'table' and type(item.client) == 'table' and item.client.image
                if type(image) == 'string' and image ~= '' then out.items[name] = image end
            end
        end)
    end
    return out
end
