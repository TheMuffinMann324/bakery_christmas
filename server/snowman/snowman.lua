-- Snowmen. A player rolls a ball, which grows with the distance the server sees them walk, then sets it down. Three
-- balls make a snowman, and then it can be dressed. Clients only ever ask: sizes, stages and rewards are decided here.
Snow = { handlers = {}, admin = {}, men = {}, rolls = {} }

local T = Config.Text
local H, A = Snow.handlers, Snow.admin
local fail = Crackers.fail
local STAGES = SnowProps.stages
local NEAR = 30.0                -- an unfinished snowman this close is the one a new ball is for
local loaded = false
local synced = {}                -- [src] = the bucket and character they were last sent the snowmen for

local function count(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local at = Utils.vec
local function settings() return Data.snowSettings end

-- A failed query must never undo what players already saw happen, or stop anything else.
local function try(fn, ...)
    local ok, err = pcall(fn, ...)
    if not ok then print('^1[bakery_christmas] snowmen: ' .. tostring(err) .. '^7') end
    return ok
end

-- ---------- what everyone sees ----------

local function view(m, src)
    local owner = synced[src] and synced[src].owner
    local mine = owner ~= nil and m.owner == owner
    return { id = m.id, x = m.x, y = m.y, z = m.z, h = m.h, s = m.stage, d = m.d, n = m.name, l = m.likes, mine = mine,
        may = settings().dress == 'anyone' or (owner ~= nil and m.by[owner] ~= nil),
        adm = settings().adminRemove and synced[src] ~= nil and synced[src].admin }
end

function Snow.broadcast(m, gone)
    for src, s in pairs(synced) do
        if s.bucket == m.bucket then TriggerClientEvent('bakery_christmas:client:snow', src, gone and m.id or view(m, src)) end
    end
end

-- Everything in the player's bucket, whenever they join, change character or change bucket.
function Snow.sync(src)
    if not loaded or not GetPlayerName(src) then return end
    local owner = Bridge.getIdentifier(src)
    if not GetPlayerName(src) then return end
    local bucket, out = GetPlayerRoutingBucket(src), {}
    synced[src] = { owner = owner, bucket = bucket, admin = Bridge.isAdmin(src) }
    for _, m in pairs(Snow.men) do
        if m.bucket == bucket then out[#out + 1] = view(m, src) end
    end
    TriggerClientEvent('bakery_christmas:client:snowAll', src, out, { on = settings().enabled, snowOnly = settings().snowOnly, crash = settings().crash and settings().crashSpeed or nil })
end

function Snow.changed()
    for src in pairs(synced) do Snow.sync(src) end
    if not settings().enabled then
        for src in pairs(Snow.rolls) do Snow.drop(src) end
    end
end

function Snow.load()
    for _, r in ipairs(DB.snowmen()) do
        local ok, m = pcall(json.decode, r.data)
        local s = ok and Data.spot(m)
        if s and STAGES[m.stage] and type(m.owner) == 'string' then
            local d, by = {}, {}
            for slot, p in pairs(type(m.d) == 'table' and m.d or {}) do
                if type(p) == 'string' and SnowProps.known[slot .. '_' .. p] then d[slot] = p end
            end
            for _, o in ipairs(type(m.by) == 'table' and m.by or {}) do by[o] = true end
            Snow.men[r.id] = { id = r.id, x = s.x, y = s.y, z = s.z, h = s.h, stage = m.stage, d = d, by = by, owner = m.owner,
                name = Utils.text(m.name, 48), bucket = Utils.finite(m.bucket, 0), at = Utils.finite(m.at, os.time()), likes = DB.snowLikes(r.id) }
        else
            DB.snowDelete(r.id)
        end
    end
    loaded = true
end

local function save(m)
    if Snow.men[m.id] ~= m then return end
    local by = {}
    for o in pairs(m.by) do by[#by + 1] = o end
    DB.snowSave(m.id, { x = m.x, y = m.y, z = m.z, h = m.h, stage = m.stage, d = m.d, by = by, owner = m.owner, name = m.name, bucket = m.bucket, at = m.at })
end

local function remove(m)
    if Snow.men[m.id] ~= m then return false end
    Snow.men[m.id] = nil
    DB.snowDelete(m.id)
    Snow.broadcast(m, true)
    return true
end

-- ---------- rolling ----------

function Snow.busy(src) return Snow.rolls[src] ~= nil end

local function show(src, r)
    local p = Player(src)
    if p then p.state:set('bcsRoll', r and { k = r.k } or nil, true) end
end

function Snow.drop(src)
    if not Snow.rolls[src] then return end
    Snow.rolls[src] = nil
    show(src, nil)
    TriggerClientEvent('bakery_christmas:client:snowDrop', src)
end

function Snow.forget(src)
    Snow.rolls[src], synced[src] = nil, nil
end

local function nearest(src, pos, reach, fn)
    local bucket, best, bd = GetPlayerRoutingBucket(src), nil, reach
    for _, m in pairs(Snow.men) do
        local d = m.bucket == bucket and #(at(m) - pos)
        if d and d <= bd and fn(m) then best, bd = m, d end
    end
    return best
end

local function unfinished(m) return m.stage < #STAGES end

local function limits(owner)
    local mine = 0
    for _, m in pairs(Snow.men) do
        if m.owner == owner then mine = mine + 1 end
    end
    if mine >= settings().maxEach then return T.snowMany end
    if count(Snow.men) >= settings().maxTotal then return T.snowFull end
end

function H.snowStart(src)
    if not loaded or not settings().enabled then return fail(T.snowOff) end
    local why = Crackers.busy(src)
    if why then return fail(why) end
    local owner = Bridge.getIdentifier(src)
    local pos = Crackers.pos(src)
    -- asking for the character can take a moment
    if not owner or not pos or Crackers.busy(src) then return fail() end
    local m = nearest(src, pos, NEAR, unfinished)
    local full = not m and limits(owner)
    if full then return fail(full) end
    Crackers.release(src)
    local stage = m and m.stage + 1 or 1
    local r = { k = 0, need = STAGES[stage].k, stage = stage, owner = owner, last = pos, walked = 0.0, bucket = GetPlayerRoutingBucket(src) }
    Snow.rolls[src] = r
    show(src, r)
    return { ok = true, stage = stage, need = r.need }
end

function H.snowCancel(src)
    Snow.drop(src)
    return { ok = true }
end

-- Moves each ball on by how far its player walked. Running, driving and teleporting don't count.
local function grow(src, r, dt)
    local pos = Crackers.pos(src)
    local ped = Crackers.ped(src)
    if not pos or GetEntityHealth(ped) <= 100 or GetVehiclePedIsIn(ped, false) ~= 0 or GetPlayerRoutingBucket(src) ~= r.bucket or not Bridge.canUse(src) then
        return Snow.drop(src)
    end
    local d = Utils.flatDist(pos, r.last)
    r.last = pos
    if d > 12.0 * dt + 3.0 then return Snow.drop(src) end
    r.walked = r.walked + math.min(d, 2.2 * dt)
    local k = math.min(r.need, math.floor(r.walked / settings().metres * SnowProps.sizes))
    if k ~= r.k then
        r.k = k
        show(src, r)
    end
end

CreateThread(function()
    local last = GetGameTimer()
    while true do
        Wait(250)
        local now = GetGameTimer()
        local dt = math.min(1.0, (now - last) / 1000)
        last = now
        local list = {}
        for src, r in pairs(Snow.rolls) do list[src] = r end
        for src, r in pairs(list) do
            if not try(grow, src, r, dt) then Snow.drop(src) end
        end
    end
end)

-- ---------- rewards ----------

local function online(owner)
    for src, s in pairs(synced) do
        if s.owner == owner and GetPlayerName(src) and Bridge.getIdentifier(src) == owner then return src end
    end
end

-- Everyone who placed a ball gets one draw, up to the daily limit. Offline players find it in /crackerclaim.
local function reward(m)
    local pool = Utils.find(Data.snowPools, settings().pool)
    if not pool then return end
    for owner in pairs(m.by) do
        local claimed = false
        for n = 1, settings().rewards do
            if DB.snowClaim(owner, Data.today(), n) then
                claimed = true
                break
            end
        end
        local e = claimed and Rewards.draw(pool.rewards, 1)[1]
        if e then
            local p = { type = e.type, item = e.item, label = e.label, amount = Rewards.amount(e) }
            local src = online(owner)
            if src then
                Rewards.prize(src, nil, p)
                Bridge.notify(src, T.snowReward:format(p.label), 'success')
            elseif p.type == 'item' or p.type == 'money' then
                DB.addOwed(owner, p.type, p.item, p.amount)
            end
        end
    end
end

-- ---------- setting a ball down ----------

local function spot(src, v)
    local pos, s = Crackers.pos(src), Data.spot(v)
    if not pos or not s then return nil, T.failed end
    if #(at(s) - pos) > 3.5 then return nil, T.tooFar end
    if nearest(src, at(s), 2.0, function() return true end) then return nil, T.snowClose end
    return s
end

function H.snowPlace(src, v)
    local r = Snow.rolls[src]
    if not r then return fail(T.notNow) end
    local pos = Crackers.pos(src)
    local name = Bridge.getName(src)
    if Bridge.getIdentifier(src) ~= r.owner or Snow.rolls[src] ~= r or not pos then return fail() end
    if r.stage == 1 then
        if r.k < STAGES[1].k then return fail(T.snowSmall) end
        local s, why = spot(src, v)
        if not s then return fail(why) end
        local full = limits(r.owner)
        if full then return fail(full) end
        local m = { id = Utils.uid('s'), x = s.x, y = s.y, z = s.z, h = s.h, stage = 1, d = {}, by = { [r.owner] = true }, owner = r.owner, name = name,
            bucket = r.bucket, at = os.time(), likes = 0 }
        Snow.men[m.id] = m
        Snow.rolls[src] = nil
        show(src, nil)
        try(save, m)
        Snow.broadcast(m)
        return { ok = true, stage = 1 }
    end
    local m = nearest(src, pos, 3.0, function(o) return unfinished(o) and r.k >= STAGES[o.stage + 1].k end)
    if not m then return fail(r.k < r.need and T.snowSmall or T.snowNear) end
    -- taken before anything waits, so two balls can't land in the same place
    Snow.rolls[src] = nil
    show(src, nil)
    m.stage = m.stage + 1
    m.by[r.owner] = true
    m.at = os.time()
    local stage = m.stage
    for id, s in pairs(synced) do
        if s.bucket == m.bucket then TriggerClientEvent('bakery_christmas:client:snowLift', id, m.id, stage, src) end
    end
    Snow.broadcast(m)
    try(save, m)
    if stage == #STAGES then
        -- AddEventHandler('bakery_christmas:snowman:built', function(player, id) end)
        TriggerEvent('bakery_christmas:snowman:built', src, m.id)
        SetTimeout(SnowProps.liftMs, function() try(reward, m) end)
    end
    return { ok = true, stage = stage, id = m.id }
end

-- ---------- dressing ----------

local function propOf(slot, prop)
    local key = type(slot) == 'string' and type(prop) == 'string' and slot .. '_' .. prop
    if not key or not SnowProps.catalogue[slot] or not SnowProps.known[key] then return nil end
    local o = Utils.find(Data.snowProps, key)
    return { off = o and o.off or false, item = o and o.item or '' }
end

local function reach(src, id, far)
    local m, pos = type(id) == 'string' and Snow.men[id], Crackers.pos(src)
    if not m or not pos or m.bucket ~= GetPlayerRoutingBucket(src) then return nil, T.gone end
    if #(at(m) - pos) > far then return nil, T.tooFar end
    return m
end

local function mayDress(src, m)
    if settings().dress == 'anyone' then return true end
    local owner = Bridge.getIdentifier(src)
    return owner ~= nil and m.by[owner] == true
end

local function ready(src, id)
    if not settings().enabled then return nil, T.snowOff end
    local m, why = reach(src, id, 5.0)
    if not m then return nil, why end
    why = Crackers.busy(src)
    if why then return nil, why end
    if m.stage < #STAGES then return nil, T.snowUnfinished end
    if not mayDress(src, m) then return nil, T.snowNotYours end
    return m
end

function H.snowWardrobe(src, v)
    local m, why = ready(src, v.id)
    if not m then return fail(why) end
    local slots = {}
    for _, slot in ipairs(SnowProps.slotNames) do
        local list = {}
        for _, p in ipairs(SnowProps.catalogue[slot]) do
            local o = propOf(slot, p[1])
            if not o.off then list[#list + 1] = { id = p[1], label = p[2], item = o.item ~= '' and o.item or nil, lit = SnowProps.lights[slot .. '_' .. p[1]] ~= nil or nil } end
        end
        slots[#slots + 1] = { id = slot, label = SnowProps.slotLabels[slot], props = list }
    end
    return { ok = true, view = { id = m.id, worn = m.d, slots = slots } }
end

function H.snowDress(src, v)
    local m, why = ready(src, v.id)
    if not m then return fail(why) end
    local slot = v.slot
    if type(slot) ~= 'string' or not SnowProps.catalogue[slot] then return fail() end
    local d = m.d
    if v.prop == '' then
        d[slot] = nil
        if slot == 'arms' then d.held = nil end
    else
        local p = propOf(slot, v.prop)
        if not p or p.off then return fail() end
        if d[slot] == v.prop then return { ok = true, worn = d } end
        -- something has to hold it
        local arms = slot == 'held' and not SnowProps.reaching[d.arms or ''] and propOf('arms', 'out')
        if arms and (arms.off or arms.item ~= '') then return fail(T.snowArms) end
        if p.item ~= '' then
            if not Bridge.removeItem(src, p.item, 1) then return fail(T.snowItem:format(p.item)) end
            if Snow.men[m.id] ~= m then                 -- gone while the inventory was busy
                Rewards.give(src, 'item', p.item, 1)
                return fail(T.gone)
            end
        end
        d[slot] = v.prop
        if slot == 'held' and not SnowProps.reaching[d.arms or ''] then d.arms = 'out' end
        if slot == 'arms' and not SnowProps.reaching[v.prop] then d.held = nil end
    end
    Snow.broadcast(m)
    try(save, m)
    return { ok = true, worn = d }
end

function H.snowLike(src, v)
    local m, why = reach(src, v.id, 5.0)
    if not m then return fail(why) end
    local owner = Bridge.getIdentifier(src)
    if not owner or Snow.men[m.id] ~= m or m.stage < #STAGES then return fail() end
    if m.by[owner] then return fail(T.snowOwn) end
    if not DB.snowLike(m.id, owner) then return fail(T.snowLiked) end
    m.likes = m.likes + 1
    Snow.broadcast(m)
    return { ok = true }
end

function H.snowKnock(src, v)
    local m, why = reach(src, v.id, 5.0)
    if not m then return fail(why) end
    if Bridge.getIdentifier(src) ~= m.owner then return fail(T.snowNotYours) end
    return remove(m) and { ok = true } or fail(T.gone)
end

-- An admin's target option. What the client was told about being one is only for show.
function H.snowRemove(src, v)
    if not settings().adminRemove or not Bridge.isAdmin(src) then return fail(T.noAccess) end
    local m, why = reach(src, v.id, 5.0)
    if not m then return fail(why) end
    return remove(m) and { ok = true } or fail(T.gone)
end

-- Somebody's car went into it. Whether they're really driving one, that fast and that close is checked here.
function H.snowCrash(src, v)
    local s = settings()
    if not s.enabled or not s.crash then return fail() end
    local m, ped = type(v.id) == 'string' and Snow.men[v.id], Crackers.ped(src)
    local veh = ped and GetVehiclePedIsIn(ped, false) or 0
    if not m or veh == 0 or m.bucket ~= GetPlayerRoutingBucket(src) or GetPedInVehicleSeat(veh, -1) ~= ped then return fail() end
    local speed = #GetEntityVelocity(veh)
    -- it has moved on since, by up to about half a second, and may have been slowed by hitting something
    if speed * 3.6 < s.crashSpeed * 0.6 or #(GetEntityCoords(veh) - at(m)) > 8.0 + speed * 0.5 then return fail() end
    if not remove(m) then return fail() end
    -- AddEventHandler('bakery_christmas:snowman:crashed', function(player, id) end)
    TriggerEvent('bakery_christmas:snowman:crashed', src, m.id)
    return { ok = true }
end

-- ---------- melting ----------

local function melt()
    local now, hours = os.time(), settings().meltHours
    local old = {}
    for _, m in pairs(Snow.men) do
        -- one nobody finishes goes after half an hour
        local life = unfinished(m) and 1800 or hours > 0 and hours * 3600 or nil
        if life and now - m.at > life then old[#old + 1] = m end
    end
    for _, m in ipairs(old) do remove(m) end
end

CreateThread(function()
    while true do
        Wait(60000)
        if loaded then try(melt) end
    end
end)

-- ---------- admin panel ----------

A.snowLive = function()
    local out = {}
    for _, m in pairs(Snow.men) do
        out[#out + 1] = { id = m.id, name = m.name, stage = m.stage, likes = m.likes, x = m.x, y = m.y, z = m.z, at = m.at, worn = count(m.d) }
    end
    table.sort(out, function(a, b) if a.likes ~= b.likes then return a.likes > b.likes end return a.at > b.at end)
    return { men = out, rolling = count(Snow.rolls), serverTime = os.time() }
end

A.snowRemove = function(_, v)
    local m = type(v) == 'table' and type(v.id) == 'string' and Snow.men[v.id]
    if not m then return fail(T.gone) end
    remove(m)
    return { ok = true, value = A.snowLive() }
end

A.snowClear = function()
    local all = {}
    for _, m in pairs(Snow.men) do all[#all + 1] = m end
    for _, m in ipairs(all) do remove(m) end
    return { ok = true, value = A.snowLive() }
end
