-- Boot, usable items, commands and the client -> server callback surface.
local RES = GetCurrentResourceName()
local T = Config.Text
local ready = false
local usable = {}
local lastBox = {}

-- Using the crown you're wearing takes it off, using another colour swaps to it. The colour comes from the item's
-- metadata; one without any (spawned in, or an inventory without metadata) is the red one on the item's picture.
local function useCrown(src, meta)
    if Bridge.getItemCount(src, Data.settings.crownItem) < 1 then return end
    local colour = type(meta) == 'table' and Props.isCrown[meta.crown] and meta.crown or nil
    local on = Player(src).state.bccCrown
    if on and (not colour or on.c == colour) then return Crackers.setCrown(src, nil) end
    Crackers.setCrown(src, colour or 'red')
end

local function useBox(src, box)
    if lastBox[src] and GetGameTimer() - lastBox[src] < 1000 then return end
    lastBox[src] = GetGameTimer()
    if not Bridge.removeItem(src, box.item, 1) then return end
    for _, g in ipairs(box.gives) do Rewards.give(src, 'item', g.item, g.amount) end
    Bridge.notify(src, T.boxOpened, 'success')
end

-- Anything of ours used from an inventory ends up here.
local function useItem(src, item, slot, meta)
    if not ready then return end
    for _, box in ipairs(Config.Boxes) do
        if box.item == item then return useBox(src, box) end
    end
    if Data.settings.crownItem ~= '' and item == Data.settings.crownItem then return useCrown(src, meta or Bridge.slotMeta(src, slot)) end
    Crackers.use(src, item)
end

-- Item names are edited in game, so this runs again after every save.
function RegisterItems()
    local names = {}
    for _, c in ipairs(Data.crackers) do names[#names + 1] = c.item end
    for _, b in ipairs(Config.Boxes) do names[#names + 1] = b.item end
    if Data.settings.crownItem ~= '' then names[#names + 1] = Data.settings.crownItem end
    for _, item in ipairs(names) do
        if not usable[item] then
            usable[item] = true
            Bridge.usable(item, function(src, data)
                data = type(data) == 'table' and data or {}
                useItem(src, item, data.slot, data.metadata or data.info)
            end)
        end
    end
end

-- ox_inventory: server = { export = 'bakery_christmascrackers.use' }
exports('use', function(event, item, inventory, slot)
    if event ~= 'usingItem' then return end
    local src = type(inventory) == 'table' and inventory.id
    local name = type(item) == 'table' and item.name
    if src and name then CreateThread(function() useItem(src, name, slot) end) end
    return false            -- never consumed by the inventory, this script takes it when it snaps
end)

CreateThread(function()
    DB.init()
    Data.load()
    Crackers.load()
    RegisterItems()
    ready = true
    local n = 0
    for _ in pairs(Crackers.placed) do n = n + 1 end
    print(('^2[%s] ready - %d crackers, %d loot pools, %d placed^7'):format(RES, #Data.crackers, #Data.pools, n))
    for _, id in ipairs(GetPlayers()) do Crackers.sync(tonumber(id)) end
end)

RegisterCommand(Config.Admin.Command, function(src)
    if src <= 0 or not ready then return end
    if not Bridge.isAdmin(src) then return Bridge.notify(src, T.noAccess, 'error') end
    TriggerClientEvent(RES .. ':client:openAdmin', src)
end, false)

if Config.Commands.crown ~= '' then
    RegisterCommand(Config.Commands.crown, function(src)
        if src <= 0 or not ready then return end
        if not Player(src).state.bccCrown then return Bridge.notify(src, T.noCrown, 'info') end
        Crackers.setCrown(src, nil)
    end, false)
end

if Config.Commands.claim ~= '' then
    RegisterCommand(Config.Commands.claim, function(src)
        if src > 0 and ready then Rewards.claim(src) end
    end, false)
end

-- ---------- callbacks ----------

-- Per player throttle so the callbacks can't be spammed.
local throttle = {}
local function allowed(src, key, ms)
    local t = GetGameTimer()
    throttle[src] = throttle[src] or {}
    local last = throttle[src][key]
    if last and t - last < ms then return false end
    throttle[src][key] = t
    return true
end

local function guarded(name, src, fn, payload)
    local ok, res = pcall(fn, src, payload)
    if ok then return res end
    print(('^1[%s] %s failed: %s^7'):format(RES, name, res))
    return { ok = false, error = T.failed }
end

-- The client asks for everything once it's in the session.
RegisterNetEvent(RES .. ':server:ready', function()
    local src = source
    while not ready do Wait(100) end
    if GetPlayerName(src) and allowed(src, 'ready', 1500) then Crackers.sync(src) end
end)

local acting = {}           -- one action at a time per player: inventories can yield half way through
for name, fn in pairs(Crackers.handlers) do
    lib.callback.register(('%s:%s'):format(RES, name), function(src, payload)
        if not ready or acting[src] or not allowed(src, name, 250) then return { ok = false } end
        acting[src] = true
        local res = guarded(name, src, fn, type(payload) == 'table' and payload or {})
        acting[src] = nil
        return res
    end)
end

for name, fn in pairs(Debug.handlers) do Admin.handlers[name] = fn end

local writing = false
local writes = { save = true, reset = true, removePlaced = true, removeAll = true }
for name, fn in pairs(Admin.handlers) do
    lib.callback.register(('%s:admin:%s'):format(RES, name), function(src, payload)
        if not Bridge.isAdmin(src) then return { ok = false, error = 'No access.' } end
        if not ready then return { ok = false, error = 'Starting up.' } end
        if not allowed(src, 'admin:' .. name, 200) then return { ok = false, error = 'Slow down.' } end
        if writes[name] then
            if writing then return { ok = false, error = 'Another change is being saved. Try again.' } end
            writing = true
        end
        local res = guarded('admin:' .. name, src, fn, payload)
        if writes[name] then writing = false end
        return res
    end)
end

AddEventHandler('playerDropped', function()
    local src = source
    Pulls.forget(src)
    Crackers.forget(src)
    Debug.players[src] = nil
    throttle[src], acting[src], lastBox[src] = nil, nil, nil
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    for _, id in ipairs(GetPlayers()) do
        local state = Player(tonumber(id)).state
        state:set('bccHold', nil, true)
        state:set('bccCrown', nil, true)
    end
end)
