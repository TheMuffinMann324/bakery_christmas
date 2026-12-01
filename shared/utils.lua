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
    for i, v in ipairs(list) do
        if v.id == id then return v, i end
    end
end

function Utils.clamp(n, lo, hi) return math.max(lo, math.min(hi, n)) end

function Utils.finite(value, fallback)
    local n = tonumber(value)
    if n and n == n and n > -math.huge and n < math.huge then return n end
    return fallback
end

function Utils.round(n, p)
    local m = 10 ^ (p or 3)
    return math.floor(n * m + 0.5) / m
end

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

function Utils.debug(...)
    if Config.Debug then print('^5[bakery_christmascrackers]^7', ...) end
end
