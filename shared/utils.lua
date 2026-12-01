-- Small helpers shared by the client and the server.
Utils = {}

local charset = 'abcdefghijklmnopqrstuvwxyz0123456789'

function Utils.uid(prefix)
    local s = {}
    for i = 1, 8 do
        local n = math.random(1, #charset)
        s[i] = charset:sub(n, n)
    end
    return prefix .. '_' .. table.concat(s)
end

function Utils.find(list, id)
    for _, v in ipairs(list) do
        if v.id == id then return v end
    end
end

function Utils.clamp(n, lo, hi) return math.max(lo, math.min(hi, n)) end

function Utils.finite(value, fallback)
    local n = tonumber(value)
    if n and n == n and n > -math.huge and n < math.huge then return n end
    return fallback
end

-- At most max characters of v, trimmed, without control characters, and never cut half way through a character.
function Utils.text(v, max)
    v = type(v) == 'string' and v:gsub('%c', ' '):match('^%s*(.-)%s*$') or ''
    if not utf8.len(v) then v = v:gsub('[\128-\255]', '') end
    local stop = utf8.offset(v, max + 1)
    return stop and v:sub(1, stop - 1) or v
end

function Utils.round(n, p)
    local m = 10 ^ (p or 3)
    return math.floor(n * m + 0.5) / m
end

-- Ignoring height.
function Utils.flat(v) return vector3(v.x, v.y, 0.0) end
function Utils.flatDist(a, b) return #(Utils.flat(a) - Utils.flat(b)) end

function Utils.vec(v) return vector3(v.x, v.y, v.z) end

-- A list of t's keys, for walking a table that something which waits may change meanwhile.
function Utils.keys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    return out
end

function Utils.ease(t) return t * t * (3 - 2 * t) end

function Utils.copy(t)
    if type(t) ~= 'table' then return t end
    local out = {}
    for k, v in pairs(t) do out[k] = Utils.copy(v) end
    return out
end

-- Unit vector a placed cracker lies along.
function Utils.along(h)
    return vector3(math.cos(math.rad(h)), math.sin(math.rad(h)), 0.0)
end

-- Something that shouldn't happen. Each one is only printed once, so nothing can flood the console.
local warned, warnings = {}, 0
function Utils.warn(message)
    if warned[message] or warnings >= 100 then return end
    warned[message], warnings = true, warnings + 1
    print('^3[bakery_christmas] ' .. message .. '^7')
end
