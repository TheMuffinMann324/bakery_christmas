-- The community tree's settings, goals, what can be given and its loot pools.
local str, int, bool, list, id = Data.h.str, Data.h.int, Data.h.bool, Data.h.list, Data.h.id

-- What a goal (or the top bonus) gives: a list of set prizes, or draws from one of the tree's pools.
local function reward(v)
    v = type(v) == 'table' and v or {}
    local prizes = {}
    for _, p in ipairs(list(v.prizes)) do
        local c = #prizes < 8 and Data.h.prize(p)
        if c then
            c.amount = int(p.amount, 1, 10000000, 1)
            prizes[#prizes + 1] = c
        end
    end
    return { type = v.type == 'pool' and 'pool' or 'prizes', pool = str(v.pool, 32, ''), draws = int(v.draws, 1, 5, 1), prizes = prizes }
end

Data.register('treeSettings', function(v)
    if type(v) ~= 'table' then return nil end
    local d = Config.Defaults.treeSettings
    return {
        enabled = bool(v.enabled, d.enabled),
        baubleItem = str(v.baubleItem, 64, ''),
        baublePoints = int(v.baublePoints, 0, 100000, d.baublePoints),
        dailyCap = int(v.dailyCap, 0, 100000000, d.dailyCap),
        minPoints = int(v.minPoints, 0, 100000000, d.minPoints),
        topCount = int(v.topCount, 0, 25, d.topCount),
        announce = bool(v.announce, d.announce),
        top = reward(v.top),
    }
end)

-- In the order they're reached. A goal never needs fewer points than the one before it.
Data.register('treeGoals', function(v)
    if type(v) ~= 'table' then return nil end
    local out, taken, last = {}, {}, 0
    for _, g in ipairs(v) do
        if type(g) == 'table' and #out < 10 then
            local points = int(g.points, last + 1, 1000000000, last + 1000)
            last = points
            out[#out + 1] = {
                id = id(g.id, taken, 'goal'), label = str(g.label, 48, 'Goal'), points = points,
                part = TreeProps.isPart[g.part] and g.part or '', reward = reward(g.reward),
            }
        end
    end
    return #out > 0 and out or nil         -- the tree always needs something to work towards
end)

Data.register('treeDonations', function(v)
    if type(v) ~= 'table' then return nil end
    local out, taken = {}, {}
    for _, d in ipairs(v) do
        local item = type(d) == 'table' and str(d.item, 64)
        if item and #out < 30 then
            local money = d.type == 'money'
            out[#out + 1] = {
                id = id(d.id, taken, 'give'), type = money and 'money' or 'item', item = item, label = str(d.label, 48, item),
                unit = int(d.unit, 1, 10000000, money and 100 or 1), points = int(d.points, 1, 1000000, 1), max = int(d.max, 1, 10000, 10),
            }
        end
    end
    return out
end)

Data.register('treePools', function(v)
    if type(v) ~= 'table' then return nil end
    local out, taken = {}, {}
    for _, p in ipairs(v) do
        if type(p) == 'table' and #out < 40 then
            out[#out + 1] = { id = id(p.id, taken, 'pool'), label = str(p.label, 48, 'Pool'), rewards = Data.h.rewards(p.rewards) }
        end
    end
    return out
end)
