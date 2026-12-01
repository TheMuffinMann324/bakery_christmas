-- Crackers in hands and crackers on tables. A held cracker stays in the inventory until it snaps or is put down,
-- so nothing is lost if its holder disconnects.
Crackers = { held = {}, placed = {}, handlers = {}, crowns = {} }

local T = Config.Text
local H = Crackers.handlers
local owners = {}           -- character each player was last told they are
local buckets = {}          -- routing bucket each player was last sent the placed crackers of

function Crackers.fail(message) return { ok = false, error = message or T.failed } end
local fail = Crackers.fail

function Crackers.ped(src)
    local ped = GetPlayerPed(src)
    return ped and ped ~= 0 and DoesEntityExist(ped) and ped or nil
end

function Crackers.pos(src)
    local ped = Crackers.ped(src)
    return ped and GetEntityCoords(ped)
end

-- Why a player can't start any activity right now, or nil.
function Crackers.busy(src)
    local ped = Crackers.ped(src)
    if not ped or GetEntityHealth(ped) <= 100 or not Bridge.canUse(src) then return T.notNow end
    if GetVehiclePedIsIn(ped, false) ~= 0 then return T.vehicle end
    if Pulls.bySource[src] or Advent.sessions[src] or Tree.busy(src) or Snow.busy(src) then return T.notNow end
end

-- Why a player can't use crackers right now, or nil.
function Crackers.blocked(src)
    if not Data.settings.enabled then return T.off end
    local why = Crackers.busy(src)
    if why then return why end
    local left = Pulls.cooldown(src)
    if left > 0 then return T.cooldown:format(left) end
end

-- ---------- what everyone can see ----------

-- Player state: { m = 'hold', d = design }, { m = 'advent' } or { m = 'grab', id = placed id, e = end }
function Crackers.setState(src, value)
    local p = Player(src)
    if p then p.state:set('bccHold', value, true) end
end

-- Clients can write their own player state, so it's only ever for show: Crackers.crowns is what the server goes by.
function Crackers.setCrown(src, colour)
    local p = Player(src)
    if not p then return end
    local minutes = Data.settings.crownMinutes
    Crackers.crowns[src] = colour and { c = colour, ends = minutes > 0 and os.time() + minutes * 60 or nil } or nil
    p.state:set('bccCrown', colour and { c = colour } or nil, true)
end

-- What src is told about a placed cracker. Never whose it is, only whether it's theirs: the owner can be a license.
local function view(p, src)
    return { id = p.id, d = p.cracker.design, x = p.x, y = p.y, z = p.z, h = p.h, mine = p.owner ~= nil and owners[src] == p.owner, e1 = p.ends[1], e2 = p.ends[2], b = p.pull ~= nil or nil }
end

function Crackers.broadcast(p, gone)
    for src, bucket in pairs(buckets) do
        if bucket == p.bucket and (not p.only or p.only == src) then TriggerClientEvent('bakery_christmas:client:placed', src, gone and p.id or view(p, src)) end
    end
end
local broadcast = Crackers.broadcast

-- The placed crackers fn says yes to, as a list that's safe to remove from.
function Crackers.where(fn)
    local out = {}
    for _, p in pairs(Crackers.placed) do
        if fn(p) then out[#out + 1] = p end
    end
    return out
end

function Crackers.idle(p) return not p.pull and not p.ends[1] and not p.ends[2] end

function Crackers.sync(src)
    local owner = Bridge.getIdentifier(src)
    if not GetPlayerName(src) then return end
    local bucket, out = GetPlayerRoutingBucket(src), {}
    owners[src], buckets[src] = owner, bucket
    for _, p in ipairs(Crackers.where(function(p) return p.bucket == bucket and (not p.only or p.only == src) end)) do out[#out + 1] = view(p, src) end
    TriggerClientEvent('bakery_christmas:client:all', src, out, Data.public())
    Snow.sync(src)
end

function Crackers.load()
    for _, d in ipairs(DB.loadPlaced()) do
        local c = type(d.cracker) == 'table' and d.cracker or {}
        d.x, d.y, d.z = Utils.finite(d.x), Utils.finite(d.y), Utils.finite(d.z)
        if Props.isDesign[c.design] and type(c.item) == 'string' and d.x and d.y and d.z then
            d.h, d.bucket, d.ends = Utils.finite(d.h, 0.0), Utils.finite(d.bucket, 0), {}
            Crackers.placed[d.id] = d
        else
            DB.deletePlaced(d.id)
        end
    end
end

-- Takes a placed cracker out of the world. True only for the caller that removed it.
function Crackers.removePlaced(p)
    if Crackers.placed[p.id] ~= p then return false end
    Crackers.placed[p.id] = nil
    if not p.only then DB.deletePlaced(p.id) end
    broadcast(p, true)
    for e = 1, 2 do
        if p.ends[e] then Crackers.setState(p.ends[e], nil) end
    end
    return true
end

-- ---------- letting go ----------

function Crackers.grabbed(src)
    for _, p in pairs(Crackers.placed) do
        for e = 1, 2 do
            if p.ends[e] == src then return p, e end
        end
    end
end

function Crackers.unhold(src)
    Crackers.held[src] = nil
    Crackers.setState(src, nil)
end

-- Puts everything down: a held cracker goes back in the pocket, a taken end is let go.
function Crackers.release(src)
    if Crackers.held[src] then Crackers.unhold(src) end
    local p, e = Crackers.grabbed(src)
    if p and not p.pull then
        p.ends[e] = nil
        Crackers.setState(src, nil)
        broadcast(p)
    end
end

-- ---------- holding ----------

local lastUse = {}

function Crackers.use(src, item)
    local now = GetGameTimer()
    if lastUse[src] and now - lastUse[src] < 600 then return end
    lastUse[src] = now
    local c = Data.crackerByItem(item)
    if not c then return end
    if Pulls.bySource[src] then return Bridge.notify(src, T.notNow, 'error') end
    if not c.enabled then return Bridge.notify(src, T.off, 'error') end
    local old = Crackers.held[src]
    if old then Crackers.release(src) end
    if old and old.item == item then return end          -- using it again puts it away
    local why = Crackers.blocked(src)
    if why then return Bridge.notify(src, why, 'error') end
    if Bridge.getItemCount(src, item) < 1 then return Bridge.notify(src, T.noItem, 'error') end
    -- counting items can take a moment: they may have started something else, or left
    if Pulls.bySource[src] or Crackers.grabbed(src) or Advent.sessions[src] or not GetPlayerName(src) then return end
    Crackers.held[src] = Utils.copy(c)
    Crackers.setState(src, { m = 'hold', d = c.design })
    TriggerClientEvent('bakery_christmas:client:hold', src, { design = c.design })
end

function H.release(src)
    if Pulls.bySource[src] then return fail(T.notNow) end           -- once it's being pulled there's no letting go
    Crackers.release(src)
    return { ok = true }
end

-- ---------- placing ----------

local function countPlaced(owner)
    local mine, total = 0, 0
    for _, p in pairs(Crackers.placed) do
        total = total + 1
        if p.owner == owner then mine = mine + 1 end
    end
    return mine, total
end

function H.place(src, v)
    local c = Crackers.held[src]
    if not c or not Data.settings.allowPlacing then return fail(T.notNow) end
    local why = Crackers.blocked(src)
    if why then return fail(why) end
    local x, y, z, h = Utils.finite(v.x), Utils.finite(v.y), Utils.finite(v.z), Utils.finite(v.h)
    local pos = Crackers.pos(src)
    if not x or not y or not z or not h or not pos then return fail() end
    if #(pos - vector3(x, y, z)) > 3.5 then return fail(T.tooFar) end
    local owner = Bridge.getIdentifier(src)
    local mine, total = countPlaced(owner)
    if not owner or mine >= Data.settings.maxPlaced or total >= Data.settings.maxPlacedTotal then return fail(T.tooMany) end
    -- somebody may have taken the other end meanwhile
    if Crackers.held[src] ~= c or Pulls.bySource[src] then return fail(T.notNow) end
    Crackers.unhold(src)
    if not c.debug and not Bridge.removeItem(src, c.item, 1) then return fail(T.noItem) end
    local p = {
        id = Utils.uid('c'), cracker = c, x = Utils.round(x), y = Utils.round(y), z = Utils.round(z), h = Utils.round(h % 360.0, 1),
        bucket = GetPlayerRoutingBucket(src), owner = owner, at = os.time(), ends = {},
        only = c.debug and src or nil,          -- debug crackers exist for that admin only and are never saved
    }
    local ok, err = true, nil
    if not c.debug then ok, err = pcall(DB.savePlaced, p) end
    if not ok then
        print('^1[bakery_christmas] could not save a placed cracker: ' .. tostring(err) .. '^7')
        Rewards.give(src, 'item', c.item, 1)
        return fail()
    end
    Crackers.placed[p.id] = p
    broadcast(p)
    if owners[src] ~= owner then Crackers.sync(src) end         -- picked a character since
    Pulls.sound(vector3(x, y, z), 'place', p.bucket)
    return { ok = true }
end

local function reachable(src, v)
    local p = type(v.id) == 'string' and Crackers.placed[v.id]
    local pos = Crackers.pos(src)
    if not p or not pos or GetPlayerRoutingBucket(src) ~= p.bucket or (p.only and p.only ~= src) then return nil, T.gone end
    if #(pos - vector3(p.x, p.y, p.z)) > Data.settings.reach + 1.5 then return nil, T.tooFar end
    return p, pos
end

function H.pickup(src, v)
    local p, why = reachable(src, v)
    if not p then return fail(why) end
    if Data.settings.pickup == 'owner' and p.owner ~= Bridge.getIdentifier(src) then return fail(T.notYours) end
    if not Crackers.idle(p) then return fail(T.busy) end
    if not Crackers.removePlaced(p) then return fail(T.gone) end
    if not p.only then Rewards.give(src, 'item', p.cracker.item, 1) end
    Pulls.sound(vector3(p.x, p.y, p.z), 'grab', p.bucket)
    return { ok = true }
end

-- ---------- taking an end ----------

-- A placed cracker: the first player waits with their hand on one end, the second one starts the pull.
function H.grab(src, v)
    local p, pos = reachable(src, v)
    if not p then return fail(pos) end
    local why = Crackers.blocked(src)
    if why then return fail(why) end
    local e = v.e == 2 and 2 or 1
    if p.pull or p.ends[e] or p.ends[3 - e] == src then return fail(T.busy) end
    if Crackers.held[src] then Crackers.release(src) end
    if Crackers.grabbed(src) then return fail(T.notNow) end
    local other = p.ends[3 - e]
    if other then
        local o = Crackers.pos(other)
        if not o or #(o - vector3(p.x, p.y, p.z)) > Data.settings.reach + 1.5 then
            Crackers.release(other)
            other = nil
        else
            -- the two have to be on opposite sides of it
            local ax, ay, bx, by = pos.x - p.x, pos.y - p.y, o.x - p.x, o.y - p.y
            if ax * bx + ay * by > 0 then return fail(T.otherSide) end
        end
    end
    p.ends[e] = src
    Crackers.setState(src, { m = 'grab', id = p.id, e = e })
    broadcast(p)
    Pulls.sound(vector3(p.x, p.y, p.z), 'grab', p.bucket)
    if other and not Pulls.start(p.ends[1], p.ends[2], p.cracker, p) then
        Crackers.release(src)
        return fail()
    end
    return { ok = true, waiting = not other, debug = p.only ~= nil }
end

-- A cracker held out by another player.
function H.join(src, v)
    local other = Utils.finite(v.target)
    local c = other and Crackers.held[other]
    if not c or c.debug or other == src or Pulls.bySource[other] then return fail(T.gone) end
    local why = Crackers.blocked(src) or (Crackers.blocked(other) and T.notNow)
    if why then return fail(why) end
    local a, b = Crackers.pos(other), Crackers.pos(src)
    if not a or not b or GetPlayerRoutingBucket(src) ~= GetPlayerRoutingBucket(other) or #(a - b) > Data.settings.reach + 1.5 then return fail(T.tooFar) end
    if Crackers.grabbed(src) then return fail(T.notNow) end
    if Bridge.getItemCount(other, c.item) < 1 then
        Crackers.release(other)
        return fail(T.gone)
    end
    if Crackers.held[src] then Crackers.release(src) end
    if Crackers.held[other] ~= c or Pulls.bySource[other] or Pulls.bySource[src] then return fail(T.busy) end
    Pulls.sound(a, 'grab', GetPlayerRoutingBucket(src))
    if not Pulls.start(other, src, c, nil) then return fail() end
    return { ok = true }
end

-- ---------- housekeeping ----------

-- A cracker that isn't in any inventory, for testing alone.
function Crackers.debugHold(src, c)
    Crackers.release(src)
    c = Utils.copy(c)
    c.debug = true
    Crackers.held[src] = c
    Crackers.setState(src, { m = 'hold', d = c.design, x = true })
    TriggerClientEvent('bakery_christmas:client:hold', src, { design = c.design, debug = true })
end

function Crackers.forget(src)
    Crackers.release(src)
    Debug.clear(src)
    buckets[src], owners[src], lastUse[src], Crackers.crowns[src] = nil, nil, nil, nil
end

-- Moved to another routing bucket or character, walked away from an end, or a crown that's had its time.
local function check(src, p, deep)
    if not buckets[src] then return end
    local switched = deep and next(Crackers.placed) and owners[src] ~= Bridge.getIdentifier(src)
    if switched or buckets[src] ~= GetPlayerRoutingBucket(src) then
        Crackers.release(src)
        Crackers.sync(src)
    end
    local pos = p and not p.pull and Crackers.pos(src)
    if pos and #(pos - vector3(p.x, p.y, p.z)) > 3.5 then Crackers.release(src) end
    local crown = Crackers.crowns[src]
    if crown and crown.ends and os.time() >= crown.ends then Crackers.setCrown(src, nil) end
end

local function expire()
    local minutes = Data.settings and Data.settings.expireMinutes or 0
    if minutes <= 0 then return end
    local old = Crackers.where(function(p) return not p.only and Crackers.idle(p) and os.time() - (p.at or 0) > minutes * 60 end)
    for _, p in ipairs(old) do Crackers.giveBack(p) end
end

-- Out of the world and into its owner's /crackerclaim.
function Crackers.giveBack(p)
    if not p.pull and Crackers.removePlaced(p) and p.owner and not p.only then DB.addOwed(p.owner, 'item', p.cracker.item, 1) end
end

-- One player's error, or one failed query, must never stop this for everybody else.
local function try(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then print('^1[bakery_christmas] ' .. tostring(err) .. '^7') end
end

CreateThread(function()
    local tick = 0
    while true do
        Wait(2000)
        tick = tick + 1
        local grabbed = {}
        for _, p in pairs(Crackers.placed) do
            for e = 1, 2 do
                if p.ends[e] then grabbed[p.ends[e]] = p end
            end
        end
        for _, id in ipairs(GetPlayers()) do
            local src = tonumber(id)
            try(check, src, grabbed[src], tick % 5 == 0)
        end
        if tick % 30 == 0 then try(expire) end
    end
end)
