-- The calendar's settings, doors and loot pools. Its pools are its own: crackers have theirs.
local str, int, bool, list, id = Data.h.str, Data.h.int, Data.h.bool, Data.h.list, Data.h.id

Data.register('adventSettings', function(v)
    if type(v) ~= 'table' then return nil end
    local d = Config.Defaults.adventSettings
    return {
        enabled = bool(v.enabled, d.enabled),
        item = str(v.item, 64, d.item),
        catchUp = (v.catchUp == 'never' or v.catchUp == 'days') and v.catchUp or 'always',
        catchUpDays = int(v.catchUpDays, 1, 23, d.catchUpDays),
        lastDay = int(v.lastDay, 24, 31, d.lastDay),
        hourOffset = int(v.hourOffset, -23, 23, d.hourOffset),
        freeClaim = bool(v.freeClaim, d.freeClaim),
        announceBonus = bool(v.announceBonus, d.announceBonus),
    }
end)

local function prize(p)
    local out = Data.h.prize(p)
    if out then out.amount = int(p.amount, 1, 10000000, 1) end
    return out
end

local function door(v, day)
    v = type(v) == 'table' and v or {}
    local prizes = {}
    for _, p in ipairs(list(v.prizes)) do
        local c = #prizes < 8 and prize(p)
        if c then prizes[#prizes + 1] = c end
    end
    return { day = day, type = v.type == 'pool' and 'pool' or 'prizes', pool = str(v.pool, 32, ''), draws = int(v.draws, 1, 5, 1),
        prizes = prizes, note = str(v.note, 120, '') }
end

-- Always 25: doors 1-24, then the bonus for opening all of them.
Data.register('adventDoors', function(v)
    if type(v) ~= 'table' then return nil end
    local out, by = {}, {}
    for i, d in ipairs(v) do
        if type(d) == 'table' then by[math.floor(Utils.finite(d.day, i))] = d end
    end
    for day = 1, 25 do out[day] = door(by[day], day) end
    return out
end)

Data.register('adventPools', function(v)
    if type(v) ~= 'table' then return nil end
    local out, taken = {}, {}
    for _, p in ipairs(v) do
        if type(p) == 'table' and #out < 40 then
            out[#out + 1] = { id = id(p.id, taken, 'pool'), label = str(p.label, 48, 'Pool'), rewards = Data.h.rewards(p.rewards) }
        end
    end
    return out
end)
