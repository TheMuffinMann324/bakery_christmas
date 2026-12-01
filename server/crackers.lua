-- Crackers in hands and crackers on tables. A held cracker stays in the inventory until it snaps or is put down,
-- so nothing is lost if its holder disconnects.
Crackers = { held = {}, placed = {}, handlers = {} }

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

-- Why a player can't use crackers right now, or nil.
function Crackers.blocked(src)
    local ped = Crackers.ped(src)
    if not Data.settings.enabled then return T.off end
    if not ped or GetEntityHealth(ped) <= 100 or not Bridge.canUse(src) then return T.notNow end
    if GetVehiclePedIsIn(ped, false) ~= 0 then return T.vehicle end
    if Pulls.bySource[src] then return T.notNow end
    local left = Pulls.cooldown(src)
    if left > 0 then return T.cooldown:format(left) end
end

-- ---------- what everyone can see ----------

-- Player state: { m = 'hold', d = design } or { m = 'grab', id = placed id, e = end }
function Crackers.setState(src, value)
    local p = Player(src)
    if p then p.state:set('bccHold', value, true) end
end

function Crackers.setCrown(src, colour)
    local p = Player(src)
    if not p then return end
    local minutes = Data.settings.crownMinutes
    p.state:set('bccCrown', colour and { c = colour, n = GetGameTimer(), t = minutes > 0 and os.time() + minutes * 60 or 0 } or nil, true)
end

local function view(p)
    return { id = p.id, d = p.cracker.design, x = p.x, y = p.y, z = p.z, h = p.h, o = p.owner, e1 = p.ends[1], e2 = p.ends[2], b = p.pull ~= nil or nil }
end

local function broadcast(p, gone)
    for src, bucket in pairs(buckets) do
        if bucket == p.bucket and (not p.only or p.only == src) then TriggerClientEvent('bakery_christmascrackers:client:placed', src, gone and p.id or view(p)) end
    end
end
Crackers.broadcast = broadcast

function Crackers.sync(src)
    local bucket, out = GetPlayerRoutingBucket(src), {}
    buckets[src] = bucket
    for _, p in pairs(Crackers.placed) do
        if p.bucket == bucket and (not p.only or p.only == src) then out[#out + 1] = view(p) end
    end
    owners[src] = Bridge.getIdentifier(src)
    TriggerClientEvent('bakery_christmascrackers:client:all', src, out, owners[src], Data.public())
end

function Crackers.load()
    for _, d in ipairs(DB.loadPlaced()) do
        if type(d.cracker) == 'table' and Props.isDesign[d.cracker.design] and d.x and d.y and d.z then
            d.ends = {}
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

-- Puts everything down: a held cracker goes back in the pocket, a taken end is let go.
function Crackers.release(src)
    if Crackers.held[src] then
        Crackers.held[src] = nil
        Crackers.setState(src, nil)
    end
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
    if not c.enabled then return Bridge.notify(src, T.off, 'error') end
    local old = Crackers.held[src]
    if old then Crackers.release(src) end
    if old and old.item == item then return end          -- using it again puts it away
    local why = Crackers.blocked(src)
    if why then return Bridge.notify(src, why, 'error') end
    if Crackers.grabbed(src) then return end
    if Bridge.getItemCount(src, item) < 1 then return Bridge.notify(src, T.noItem, 'error') end
    if Pulls.bySource[src] or Crackers.grabbed(src) then return end         -- counting items can take a moment
    Crackers.held[src] = Utils.copy(c)
    Crackers.setState(src, { m = 'hold', d = c.design })
    TriggerClientEvent('bakery_christmascrackers:client:hold', src, { design = c.design, label = c.label })
end

function H.release(src)
    if Pulls.bySource[src] then return { ok = Pulls.letGo(src) } end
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
    if not c or Pulls.bySource[src] then return fail(T.notNow) end
    local why = Crackers.blocked(src)
    if why then return fail(why) end
    if not Data.settings.allowPlacing then return fail(T.notNow) end
    local x, y, z, h = Utils.finite(v.x), Utils.finite(v.y), Utils.finite(v.z), Utils.finite(v.h)
    local pos = Crackers.pos(src)
    if not x or not y or not z or not h or not pos then return fail() end
    if #(pos - vector3(x, y, z)) > 3.5 then return fail(T.tooFar) end
    local owner = Bridge.getIdentifier(src)
    local mine, total = countPlaced(owner)
    if not owner or mine >= Data.settings.maxPlaced or total >= Data.settings.maxPlacedTotal then return fail(T.tooMany) end
    Crackers.held[src] = nil
    Crackers.setState(src, nil)
    if not c.debug and not Bridge.removeItem(src, c.item, 1) then return fail(T.noItem) end
    local p = {
        id = Utils.uid('c'), cracker = c, x = Utils.round(x), y = Utils.round(y), z = Utils.round(z), h = Utils.round(h % 360.0, 1),
        bucket = GetPlayerRoutingBucket(src), owner = owner, at = os.time(), ends = {},
        only = c.debug and src or nil,          -- debug crackers exist for that admin only and are never saved
    }
    local ok, err = true, nil
    if not c.debug then ok, err = pcall(DB.savePlaced, p) end
    if not ok then
        print('^1[bakery_christmascrackers] could not save a placed cracker: ' .. tostring(err) .. '^7')
        Rewards.give(src, 'item', c.item, 1)
        return fail()
    end
    Crackers.placed[p.id] = p
    broadcast(p)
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
    if p.pull or p.ends[1] or p.ends[2] then return fail(T.busy) end
    if Data.settings.pickup == 'owner' and p.owner ~= Bridge.getIdentifier(src) then return fail(T.notYours) end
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
    if other then Pulls.start(p.ends[1], p.ends[2], p.cracker, p) end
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
    Pulls.start(other, src, c, nil)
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
    TriggerClientEvent('bakery_christmascrackers:client:hold', src, { design = c.design, label = c.label, debug = true })
end

function Crackers.forget(src)
    Crackers.release(src)
    Debug.clear(src)
    buckets[src], owners[src], lastUse[src] = nil, nil, nil
end

CreateThread(function()
    local tick = 0
    while true do
        Wait(2000)
        tick = tick + 1
        for _, id in ipairs(GetPlayers()) do
            local src = tonumber(id)
            local switched = tick % 5 == 0 and buckets[src] and next(Crackers.placed) and owners[src] ~= Bridge.getIdentifier(src)
            if switched or (buckets[src] and buckets[src] ~= GetPlayerRoutingBucket(src)) then
                Crackers.release(src)
                Crackers.sync(src)
            end
            local p = Crackers.grabbed(src)
            local pos = p and not p.pull and Crackers.pos(src)
            if pos and #(pos - vector3(p.x, p.y, p.z)) > 3.5 then
                Crackers.release(src)
            end
            local crown = Player(src).state.bccCrown
            if crown and crown.t > 0 and os.time() >= crown.t then Crackers.setCrown(src, nil) end
        end
    end
end)

CreateThread(function()
    while true do
        Wait(60000)
        local minutes = Data.settings and Data.settings.expireMinutes or 0
        local old = {}
        for _, p in pairs(Crackers.placed) do
            if minutes > 0 and not p.only and not p.pull and not p.ends[1] and not p.ends[2] and os.time() - (p.at or 0) > minutes * 60 then old[#old + 1] = p end
        end
        for _, p in ipairs(old) do
            if Crackers.removePlaced(p) and p.owner and not p.only then DB.addOwed(p.owner, 'item', p.cracker.item, 1) end
        end
    end
end)
