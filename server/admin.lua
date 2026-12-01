-- Admin panel endpoints. main.lua re-checks admin permission before every one of these.
Admin = { handlers = {} }

local H, fail = Admin.handlers, Crackers.fail

local function live()
    local placed = {}
    for _, p in pairs(Crackers.placed) do
        placed[#placed + 1] = { id = p.id, label = p.cracker.label, design = p.cracker.design, x = p.x, y = p.y, z = p.z, at = p.at or 0, busy = not Crackers.idle(p) }
    end
    table.sort(placed, function(a, b) return a.at > b.at end)
    local active = {}
    for src, pull in pairs(Pulls.bySource) do
        if src == pull.me then active[#active + 1] = { id = pull.id, a = pull.names.a, b = pull.names.b, label = pull.cracker.label } end
    end
    local held = 0
    for _ in pairs(Crackers.held) do held = held + 1 end
    return { placed = placed, active = active, held = held, recent = Pulls.recent, stats = Pulls.stats, serverTime = os.time() }
end

H.getData = function(src)
    return { debugAllowed = Config.Debug == true, debug = Debug.view(src), settings = Data.settings, crackers = Data.crackers, pools = Data.pools, jokes = Data.jokes,
        adventSettings = Data.adventSettings, adventDoors = Data.adventDoors, adventPools = Data.adventPools, live = live(), advent = Advent.admin.adventLive(src),
        treeSettings = Data.treeSettings, treeGoals = Data.treeGoals, treeDonations = Data.treeDonations, treePools = Data.treePools, tree = Tree.admin.treeLive(),
        snowSettings = Data.snowSettings, snowPools = Data.snowPools, snowProps = Data.snowProps, snow = Snow.admin.snowLive() }
end

H.live = live

local function changed(section, value)
    if value == nil then return fail('Could not save that.') end
    if section == 'settings' then TriggerClientEvent('bakery_christmas:client:settings', -1, Data.public()) end
    if section == 'crackers' or section == 'settings' or section == 'adventSettings' or section == 'treeSettings' then RegisterItems() end
    if section == 'treeGoals' or section == 'treeSettings' then Tree.changed() end
    if section == 'snowSettings' then Snow.changed() end
    return { ok = true, value = value }
end

-- An item can only do one thing when it's used. Which other name is this section trying to take?
local function clash(section, value)
    local names, used = {}, {}
    local function add(from, item)
        if type(item) ~= 'string' or item == '' then return end
        if from == section then names[#names + 1] = item else used[item] = true end
    end
    if type(value) ~= 'table' then return nil end
    local function get(s) if s == section then return value end return Data[s] end
    add('settings', get('settings').crownItem)
    add('adventSettings', get('adventSettings').item)
    add('treeSettings', get('treeSettings').baubleItem)
    for _, c in ipairs(get('crackers')) do add('crackers', type(c) == 'table' and c.item) end
    for _, b in ipairs(Config.Boxes) do used[b.item] = true end
    for _, item in ipairs(names) do
        item = Utils.text(item, 64)
        if used[item] then return item end
    end
end

-- Nothing the tree hands out can be given back to it for points.
local TREE = { treeSettings = true, treeGoals = true, treeDonations = true, treePools = true }
local function loop(section, value)
    if not TREE[section] or type(value) ~= 'table' then return nil end
    local function get(s) if s == section then return value end return Data[s] end
    local function rows(t) return type(t) == 'table' and t or {} end
    local given = {}
    for _, d in ipairs(rows(get('treeDonations'))) do
        if type(d) == 'table' and d.type ~= 'money' and type(d.item) == 'string' then given[Utils.text(d.item, 64)] = true end
    end
    local function check(list)
        for _, p in ipairs(rows(list)) do
            if type(p) == 'table' and p.type == 'item' and given[p.item] then return p.item end
        end
    end
    local settings = get('treeSettings')
    local found = check(type(settings) == 'table' and type(settings.top) == 'table' and settings.top.prizes)
    for _, g in ipairs(rows(get('treeGoals'))) do found = found or check(type(g) == 'table' and type(g.reward) == 'table' and g.reward.prizes) end
    for _, pool in ipairs(rows(get('treePools'))) do found = found or check(type(pool) == 'table' and pool.rewards) end
    return found
end

H.save = function(_, p)
    if type(p) ~= 'table' then return fail('Bad request.') end
    local taken = clash(p.section, p.value)
    if taken then return fail(('%s is already used for something else.'):format(taken)) end
    local back = loop(p.section, p.value)
    if back then return fail(('%s is a tree reward, so it can\'t be given to the tree too.'):format(back)) end
    return changed(p.section, Data.save(p.section, p.value))
end

H.reset = function(_, p)
    if type(p) ~= 'table' then return fail('Bad request.') end
    return changed(p.section, Data.reset(p.section))
end

-- A full pull against the test NPC, straight away. Nothing is used up, and it only pays out with Config.Debug on.
H.test = function(src, p)
    local c = type(p) == 'table' and Utils.find(Data.crackers, p.id)
    if not c then return fail('Save that cracker first.') end
    local why = Crackers.busy(src)
    if why then return fail(why) end
    Crackers.release(src)
    return Pulls.start(src, 0, Utils.copy(c), nil, Debug.options(src)) and { ok = true } or fail()
end

H.give = function(src, p)
    local c = type(p) == 'table' and Utils.find(Data.crackers, p.id)
    if not c then return fail('Save that cracker first.') end
    if not Bridge.addItem(src, c.item, 5) then
        return fail(('Couldn\'t add %s. Is the item installed, and do you have room?'):format(c.item))
    end
    return { ok = true }
end

-- Removed crackers are kept for their owner to /crackerclaim.
H.removePlaced = function(_, p)
    local placed = type(p) == 'table' and type(p.id) == 'string' and Crackers.placed[p.id]
    if not placed then return fail('It\'s already gone.') end
    Crackers.giveBack(placed)
    return { ok = true, value = live() }
end

H.removeAll = function()
    for _, p in ipairs(Crackers.where(function() return true end)) do Crackers.giveBack(p) end
    return { ok = true, value = live() }
end
