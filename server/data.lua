-- In-game editable data. Activities register their sections; the crackers' ones are here. Everything starts from
-- Config.Defaults and is saved to crackers_data once an admin saves. Every save is cleaned up here before it is stored.
Data = {}

local function str(v, max, fallback)
    v = Utils.text(v, max)
    return v ~= '' and v or fallback
end

local function int(v, lo, hi, fallback)
    return math.floor(Utils.clamp(Utils.finite(v, fallback), lo, hi))
end

local function bool(v, fallback)
    if type(v) == 'boolean' then return v end
    return fallback
end

local function list(v) return type(v) == 'table' and v or {} end

local function id(v, taken, prefix)
    v = type(v) == 'string' and v:lower():gsub('[^%w_]', ''):sub(1, 32) or ''
    while v == '' or taken[v] do v = Utils.uid(prefix) end
    taken[v] = true
    return v
end

local clean = {}

function clean.settings(v)
    if type(v) ~= 'table' then return nil end
    local d = Config.Defaults.settings
    local min = int(v.pullMin, 1500, 20000, d.pullMin)
    return {
        enabled = bool(v.enabled, d.enabled),
        mode = v.mode == 'luck' and 'luck' or 'tug',
        tugWeight = int(v.tugWeight, 0, 100, d.tugWeight),
        pullMin = min,
        pullMax = math.max(min, int(v.pullMax, 1500, 20000, d.pullMax)),
        cooldown = int(v.cooldown, 0, 3600, d.cooldown),
        crownMinutes = int(v.crownMinutes, 0, 1440, d.crownMinutes),
        crownItem = str(v.crownItem, 64, ''),
        allowPlacing = bool(v.allowPlacing, d.allowPlacing),
        maxPlaced = int(v.maxPlaced, 1, 100, d.maxPlaced),
        maxPlacedTotal = int(v.maxPlacedTotal, 1, 1000, d.maxPlacedTotal),
        expireMinutes = int(v.expireMinutes, 0, 10080, d.expireMinutes),
        pickup = v.pickup == 'anyone' and 'anyone' or 'owner',
        reach = Utils.clamp(Utils.finite(v.reach, d.reach), 1.0, 3.0),
        announceJackpot = bool(v.announceJackpot, d.announceJackpot),
    }
end

function clean.crackers(v)
    if type(v) ~= 'table' then return nil end
    local out, taken, items = {}, {}, {}
    for _, c in ipairs(v) do
        local item = type(c) == 'table' and str(c.item, 64)
        if #out < 40 and item and not items[item] then
            items[item] = true
            out[#out + 1] = {
                id = id(c.id, taken, 'cracker'), item = item, label = str(c.label, 48, item),
                design = Props.isDesign[c.design] and c.design or 'red',
                pool = str(c.pool, 32, ''), enabled = bool(c.enabled, true),
            }
        end
    end
    return out
end

-- type, item and label of a prize, or nil when it can't be used.
local TYPES = { item = true, money = true, event = true, nothing = true }

local function prize(e)
    if type(e) ~= 'table' or not TYPES[e.type] then return nil end
    local item = str(e.item, 64, e.type == 'money' and 'cash' or '')
    if item == '' and e.type ~= 'nothing' then return nil end
    return { type = e.type, item = item, label = str(e.label, 48, item ~= '' and item or 'Nothing at all') }
end

local function reward(e)
    local out = prize(e)
    if not out then return nil end
    local lo = int(e.min, 1, 10000000, 1)
    local hi = int(e.max, 1, 10000000, lo)
    if hi < lo then lo, hi = hi, lo end
    out.min, out.max, out.weight = lo, hi, int(e.weight, 0, 10000, 10)
    out.to = (e.to == 'loser' or e.to == 'both') and e.to or 'winner'
    out.prop, out.jackpot = Props.isGift[e.prop] and e.prop or '', bool(e.jackpot, false)
    return out
end

local function rewards(v)
    local out = {}
    for _, e in ipairs(list(v)) do
        local c = #out < 60 and reward(e)
        if c then out[#out + 1] = c end
    end
    return out
end

function clean.pools(v)
    if type(v) ~= 'table' then return nil end
    local out, taken = {}, {}
    for _, p in ipairs(v) do
        if type(p) == 'table' and #out < 40 then
            local max = int(p.maxDraws, 0, 5, 1)
            out[#out + 1] = {
                id = id(p.id, taken, 'pool'), label = str(p.label, 48, 'Pool'),
                crownChance = int(p.crownChance, 0, 100, 100), crownFor = p.crownFor == 'both' and 'both' or 'winner',
                jokeChance = int(p.jokeChance, 0, 100, 100), confettiChance = int(p.confettiChance, 0, 100, 50),
                minDraws = math.min(max, int(p.minDraws, 0, 5, 1)), maxDraws = max, rewards = rewards(p.rewards),
            }
        end
    end
    return #out > 0 and out or nil      -- a cracker always needs a pool to fall back on
end

function clean.jokes(v)
    if type(v) ~= 'table' then return nil end
    local out = {}
    for _, j in ipairs(v) do
        local q = type(j) == 'table' and str(j.q, 160)
        if q and #out < 300 then out[#out + 1] = { q = q, a = str(j.a, 160, '') } end
    end
    return out
end

local SECTIONS = { 'settings', 'crackers', 'pools', 'jokes' }

-- For other activities: adds a section, cleaned by fn(value), with its defaults in Config.Defaults.
function Data.register(name, fn)
    clean[name] = fn
    SECTIONS[#SECTIONS + 1] = name
end

-- A loot pool of an activity that just draws from it. Every activity has its own list of them.
function Data.registerPools(name)
    Data.register(name, function(v)
        if type(v) ~= 'table' then return nil end
        local out, taken = {}, {}
        for _, p in ipairs(v) do
            if type(p) == 'table' and #out < 40 then
                out[#out + 1] = { id = id(p.id, taken, 'pool'), label = str(p.label, 48, 'Pool'), rewards = rewards(p.rewards) }
            end
        end
        return out
    end)
end

-- Up to eight prizes of a set amount.
local function prizes(v)
    local out = {}
    for _, p in ipairs(list(v)) do
        local c = #out < 8 and prize(p)
        if c then
            c.amount = int(p.amount, 1, 10000000, 1)
            out[#out + 1] = c
        end
    end
    return out
end

-- Somewhere in the world, or nil.
function Data.spot(v)
    if type(v) ~= 'table' then return nil end
    local x, y, z, h = Utils.finite(v.x), Utils.finite(v.y), Utils.finite(v.z), Utils.finite(v.h, 0.0)
    return x and y and z and { x = Utils.round(x), y = Utils.round(y), z = Utils.round(z), h = Utils.round(h % 360.0, 2) } or nil
end

function Data.today() return os.date('%Y-%m-%d') end

Data.h = { str = str, int = int, bool = bool, id = id, prizes = prizes }

function Data.load()
    for _, k in ipairs(SECTIONS) do
        Data[k] = clean[k](DB.loadData(k)) or clean[k](Utils.copy(Config.Defaults[k]))
    end
end

function Data.save(section, value)
    local fn = type(section) == 'string' and clean[section]
    local c = fn and fn(value)
    if not c then return nil end
    DB.saveData(section, c)
    Data[section] = c
    return c
end

function Data.reset(section)
    return type(section) == 'string' and Data.save(section, Utils.copy(Config.Defaults[section])) or nil
end

function Data.crackerByItem(item)
    for _, c in ipairs(Data.crackers) do
        if c.item == item then return c end
    end
end

function Data.pool(poolId)
    return Utils.find(Data.pools, poolId) or Data.pools[1]
end

-- What clients need to know.
function Data.public()
    local s = Data.settings
    return { reach = s.reach, allowPlacing = s.allowPlacing, pickup = s.pickup }
end
