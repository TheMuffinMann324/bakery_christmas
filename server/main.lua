-- Boot, usable items, commands and the client -> server callback surface.
local RES = GetCurrentResourceName()
local T = Config.Text
local ready = false
local usable = {}

-- Per player throttle so nothing a client can trigger can be spammed.
local throttle = {}
local function allowed(src, key, ms)
    local t = GetGameTimer()
    throttle[src] = throttle[src] or {}
    local last = throttle[src][key]
    if last and t - last < ms then return false end
    throttle[src][key] = t
    return true
end

-- Using the crown you're wearing takes it off, using another colour swaps to it. The colour comes from the item's
-- metadata; one without any (spawned in, or an inventory without metadata) is the red one on the item's picture.
local function useCrown(src, meta)
    if not allowed(src, 'crown', 600) or Bridge.getItemCount(src, Data.settings.crownItem) < 1 then return end
    local colour = type(meta) == 'table' and Props.isCrown[meta.crown] and meta.crown or nil
    local on = Crackers.crowns[src]
    if on and (not colour or on.c == colour) then return Crackers.setCrown(src, nil) end
    Crackers.setCrown(src, colour or 'red')
end

local function useBox(src, box)
    if not allowed(src, 'box', 1000) or not Bridge.removeItem(src, box.item, 1) then return end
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
    if item == Data.adventSettings.item then return Advent.use(src) end
    if Data.treeSettings.baubleItem ~= '' and item == Data.treeSettings.baubleItem then
        if allowed(src, 'bauble', 1500) then Tree.useBauble(src, meta or Bridge.slotMeta(src, slot)) end
        return
    end
    Crackers.use(src, item)
end

-- Item names are edited in game, so this runs again after every save.
function RegisterItems()
    local names = { Data.settings.crownItem, Data.adventSettings.item, Data.treeSettings.baubleItem }
    for _, list in ipairs({ Data.crackers, Config.Boxes }) do
        for _, e in ipairs(list) do names[#names + 1] = e.item end
    end
    for _, item in ipairs(names) do
        if item ~= '' and not usable[item] then
            usable[item] = true
            Bridge.usable(item, function(src, data)
                data = type(data) == 'table' and data or {}
                useItem(src, item, data.slot, data.metadata or data.info)
            end)
        end
    end
end

-- ox_inventory: server = { export = 'bakery_christmas.use' }
exports('use', function(event, item, inventory, slot)
    if event ~= 'usingItem' then return end
    local src = type(inventory) == 'table' and inventory.id
    local name = type(item) == 'table' and item.name
    if type(src) == 'number' and src > 0 and name then CreateThread(function() useItem(src, name, slot) end) end
    return false            -- never consumed by the inventory, this script takes it when it snaps
end)

CreateThread(function()
    DB.init()
    Data.load()
    Crackers.load()
    Tree.load()
    Snow.load()
    RegisterItems()
    ready = true
    local n = 0
    for _ in pairs(Crackers.placed) do n = n + 1 end
    print(('^2[%s] ready - %d crackers, %d loot pools, %d placed^7'):format(RES, #Data.crackers, #Data.pools, n))
    for _, id in ipairs(GetPlayers()) do Crackers.sync(tonumber(id)) end
end)

local function command(name, fn)
    if name == '' then return end
    RegisterCommand(name, function(src)
        if src > 0 and ready and allowed(src, 'command:' .. name, 500) then fn(src) end
    end, false)
end

command(Config.Admin.Command, function(src)
    if not Bridge.isAdmin(src) then return Bridge.notify(src, T.noAccess, 'error') end
    TriggerClientEvent(RES .. ':client:openAdmin', src)
end)
command(Config.Commands.crown, function(src)
    if not Crackers.crowns[src] then return Bridge.notify(src, T.noCrown, 'info') end
    Crackers.setCrown(src, nil)
end)
command(Config.Commands.advent, Advent.command)
command(Config.Commands.claim, Rewards.claim)

-- ---------- callbacks ----------

local function guarded(name, src, fn, payload)
    local ok, res = pcall(fn, src, payload)
    if ok then return res end
    print(('^1[%s] %s failed: %s^7'):format(RES, name, res))
    return { ok = false, error = T.failed }
end

-- The client asks for everything once it's in the session.
RegisterNetEvent(RES .. ':server:ready', function()
    local src = source
    -- when it's still starting up, everyone is sent everything once it's done
    if ready and allowed(src, 'ready', 1500) then Crackers.sync(src) end
end)

-- Registers every handler of every table, under prefix .. name.
local function register(prefix, tables, fn)
    for _, handlers in ipairs(tables) do
        for name, handler in pairs(handlers) do
            lib.callback.register(('%s:%s%s'):format(RES, prefix, name), function(src, payload) return fn(src, name, handler, payload) end)
        end
    end
end

local acting = {}           -- one action at a time per player: inventories can yield half way through
register('', { Crackers.handlers, Advent.handlers, Tree.handlers, Snow.handlers }, function(src, name, handler, payload)
    if not ready or acting[src] or not allowed(src, name, 250) then return { ok = false } end
    acting[src] = true
    local res = guarded(name, src, handler, type(payload) == 'table' and payload or {})
    acting[src] = nil
    return res
end)

local writing = false
local writes = { save = true, reset = true, removePlaced = true, removeAll = true, treePlace = true, treeRemove = true, treeNew = true, treeAdd = true, treeStage = true, snowRemove = true, snowClear = true }
register('admin:', { Admin.handlers, Debug.handlers, Advent.admin, Tree.admin, Snow.admin }, function(src, name, handler, payload)
    if not Bridge.isAdmin(src) then return { ok = false, error = 'No access.' } end
    if not ready then return { ok = false, error = 'Starting up.' } end
    if not allowed(src, 'admin:' .. name, 200) then return { ok = false, error = 'Slow down.' } end
    if not writes[name] then return guarded('admin:' .. name, src, handler, payload) end
    if writing then return { ok = false, error = 'Another change is being saved. Try again.' } end
    writing = true
    local res = guarded('admin:' .. name, src, handler, payload)
    writing = false
    return res
end)

AddEventHandler('playerDropped', function()
    local src = source
    Pulls.forget(src)
    Crackers.forget(src)
    Debug.players[src] = nil
    Advent.forget(src)
    Tree.forget(src)
    Snow.forget(src)
    throttle[src], acting[src] = nil, nil
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    GlobalState.bctTree = nil
    for _, id in ipairs(GetPlayers()) do
        local state = Player(tonumber(id)).state
        state:set('bccHold', nil, true)
        state:set('bccCrown', nil, true)
        state:set('bcsRoll', nil, true)
    end
end)
