-- The snowmen's settings, loot pools and what they can be dressed with.
local str, int, bool, id = Data.h.str, Data.h.int, Data.h.bool, Data.h.id

Data.register('snowSettings', function(v)
    if type(v) ~= 'table' then return nil end
    local d = Config.Defaults.snowSettings
    return {
        enabled = bool(v.enabled, d.enabled),
        snowOnly = bool(v.snowOnly, d.snowOnly),
        metres = int(v.metres, 10, 500, d.metres),
        maxEach = int(v.maxEach, 1, 20, d.maxEach),
        maxTotal = int(v.maxTotal, 1, 100, d.maxTotal),
        meltHours = int(v.meltHours, 0, 720, d.meltHours),
        dress = v.dress == 'anyone' and 'anyone' or 'builders',
        rewards = int(v.rewards, 0, 20, d.rewards),
        pool = str(v.pool, 32, ''),
    }
end)

Data.register('snowPools', function(v)
    if type(v) ~= 'table' then return nil end
    local out, taken = {}, {}
    for _, p in ipairs(v) do
        if type(p) == 'table' and #out < 40 then
            out[#out + 1] = { id = id(p.id, taken, 'pool'), label = str(p.label, 48, 'Pool'), rewards = Data.h.rewards(p.rewards) }
        end
    end
    return out
end)

-- Only what differs from "on and free": { { id = 'hat_top', off = bool, item = '' } }
Data.register('snowProps', function(v)
    if type(v) ~= 'table' then return nil end
    local out, seen = {}, {}
    for _, p in ipairs(v) do
        local key = type(p) == 'table' and type(p.id) == 'string' and SnowProps.known[p.id] and p.id
        if key and not seen[key] then
            seen[key] = true
            local item = str(p.item, 64, '')
            if p.off == true or item ~= '' then out[#out + 1] = { id = key, off = p.off == true, item = item } end
        end
    end
    return out
end)
