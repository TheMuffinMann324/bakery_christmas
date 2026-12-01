-- The community Christmas tree. One for the whole server: players give items and money for points, every goal the
-- total reaches lights it up another stage, and the last one finishes it. Rewards are collected at the tree.
-- Everything is decided here. Clients are sent the state in GlobalState.bctTree, which only the server can write.
Tree = { handlers = {}, admin = {}, round = 1, total = 0, stage = 0, ended = false, place = {}, baubles = {}, top = {}, recent = {} }

local T = Config.Text
local H, A = Tree.handlers, Tree.admin
local fail = Crackers.fail
local TOP = 100                 -- claims row of the top givers' bonus
local loaded = false
local hanging = {}

local function today() return os.date('%Y-%m-%d') end

-- ---------- what everyone sees ----------

local dirty, topDirty = false, false

-- Sent at most once a second, however much happens. top: the leaderboard changed too.
function Tree.publish(top)
    dirty = true
    topDirty = topDirty or top == true
end

local function public()
    local goals = {}
    for i, g in ipairs(Data.treeGoals) do goals[i] = { l = g.label, p = g.points, part = g.part } end
    local baubles = {}
    for slot, b in pairs(Tree.baubles) do baubles[#baubles + 1] = { slot, b.c } end
    local top = {}
    for i, r in ipairs(Tree.top) do top[i] = { n = r.name, p = tonumber(r.points) } end
    return { r = Tree.round, on = Data.treeSettings.enabled, t = Tree.total, s = math.min(Tree.stage, #goals), e = Tree.ended, g = goals,
        tree = Tree.place.tree, board = Tree.place.board, b = baubles, top = top }
end

CreateThread(function()
    while true do
        Wait(1000)
        if loaded and dirty then
            dirty = false
            if topDirty then
                topDirty = false
                local ok, top = pcall(DB.treeTop, Tree.round, 10)
                if ok then Tree.top = top end
            end
            GlobalState.bctTree = public()
        end
    end
end)

-- ---------- loading ----------

local function spot(v)
    if type(v) ~= 'table' then return nil end
    local x, y, z, h = Utils.finite(v.x), Utils.finite(v.y), Utils.finite(v.z), Utils.finite(v.h, 0.0)
    if not (x and y and z) then return nil end
    return { x = Utils.round(x, 3), y = Utils.round(y, 3), z = Utils.round(z, 3), h = Utils.round(h % 360.0, 2) }
end

function Tree.load()
    local t = DB.treeLatest()
    Tree.round, Tree.total, Tree.stage, Tree.ended = t.round, t.total, t.stage, t.ended
    local place = DB.loadData('treePlace') or {}
    Tree.place = { tree = spot(place.tree), board = spot(place.board) }
    Tree.baubles = {}
    for _, r in ipairs(DB.treeBaubles(Tree.round)) do
        local slot = tonumber(r.slot)
        if slot and TreeProps.slots[slot] and TreeProps.isBauble[r.colour] then Tree.baubles[slot] = { c = r.colour, n = r.name } end
    end
    loaded = true
    Tree.publish(true)
end

-- ---------- goals ----------

local function reached(total)
    local n = 0
    for i, g in ipairs(Data.treeGoals) do
        if total >= g.points then n = i end
    end
    return n
end

-- Moves the tree on when the total has reached the next goal(s). Exactly once: the stage changes before anything waits.
local function advance()
    local goals = Data.treeGoals
    local want = math.min(reached(Tree.total), #goals)
    if want <= Tree.stage or Tree.ended then return end
    local from, round = Tree.stage, Tree.round
    local final = want >= #goals
    Tree.stage, Tree.ended = want, final
    CreateThread(function() DB.treeStage(round, want, final) end)
    if Data.treeSettings.announce then
        for i = from + 1, want do
            Bridge.notify(-1, i == #goals and T.treeStar or T.treeStage:format(goals[i].label), 'success')
        end
    end
    TriggerClientEvent('bakery_christmas:client:treeStage', -1, want, final)
    -- AddEventHandler('bakery_christmas:tree:stage', function(stage, finished) end)
    TriggerEvent('bakery_christmas:tree:stage', want, final)
    Tree.publish(true)
end

-- The goals were edited: the tree may have reached (or not be finished by) them now.
function Tree.changed()
    if not loaded then return end
    Tree.ended = Tree.ended and Tree.stage >= #Data.treeGoals
    advance()
    Tree.publish(true)
end

-- ---------- players ----------

function Tree.near(src)
    local pl = Tree.place.tree
    local pos = pl and Crackers.pos(src)
    return pos ~= nil and Utils.flatDist(pos, vector3(pl.x, pl.y, pl.z)) <= Config.Tree.reach and math.abs(pos.z - pl.z) < 4.0
end

-- Why a player can't use the tree right now, or nil. giving: also not once it's finished.
local function blocked(src, giving)
    if not loaded or not Data.treeSettings.enabled then return T.treeOff end
    if not Tree.place.tree then return T.treeNone end
    local why = Crackers.busy(src)
    if why then return why end
    if not Tree.near(src) then return T.treeFar end
    if giving and Tree.ended then return T.treeDone end
end

local function hasReward(r)
    if type(r) ~= 'table' then return false end
    if r.type == 'pool' then return Utils.find(Data.treePools, r.pool) ~= nil end
    return #r.prizes > 0
end

-- The rewards owner hasn't collected yet: goal numbers, and TOP for the top givers' bonus.
local function waiting(owner, round, me)
    local s, goals = Data.treeSettings, Data.treeGoals
    local done, out = DB.treeClaims(owner, round), {}
    if me.points > 0 and me.points >= s.minPoints then
        for i = 1, math.min(Tree.stage, #goals) do
            if not done[i] and hasReward(goals[i].reward) then out[#out + 1] = i end
        end
    end
    if Tree.ended and s.topCount > 0 and not done[TOP] and hasReward(s.top) then
        for _, r in ipairs(DB.treeTop(round, s.topCount)) do
            if r.owner == owner then
                out[#out + 1] = TOP
                break
            end
        end
    end
    return out
end

-- How many units of a donation the player could give right now, up to its max.
local function owned(src, d)
    if d.type == 'item' then return math.min(d.max, math.floor(Bridge.getItemCount(src, d.item) / d.unit)) end
    -- money: the most units the account can cover, found by halving
    if Bridge.canAfford(src, d.unit * d.max, d.item) == nil then return d.max end
    local lo, hi = 0, d.max
    while lo < hi do
        local mid = (lo + hi + 1) // 2
        if Bridge.canAfford(src, d.unit * mid, d.item) then lo = mid else hi = mid - 1 end
    end
    return lo
end

-- Everything the giving window shows.
local function view(src, owner)
    local me = owner and DB.treeGiver(Tree.round, owner) or { today = 0 }
    local goals, donations = {}, {}
    for i, g in ipairs(Data.treeGoals) do goals[i] = { label = g.label, points = g.points } end
    -- only what the player has: max is the most units they could give in one go
    for _, d in ipairs(Data.treeDonations) do
        local n = owned(src, d)
        if n > 0 then
            donations[#donations + 1] = { id = d.id, type = d.type, item = d.type == 'item' and d.item or nil, label = d.label, unit = d.unit, points = d.points, max = n }
        end
    end
    return {
        total = Tree.total, stage = math.min(Tree.stage, #goals), ended = Tree.ended, goals = goals, donations = donations,
        mine = { today = me.day == today() and me.today or 0, cap = Data.treeSettings.dailyCap },
    }
end

function H.treeOpen(src)
    local why = blocked(src, false)
    if why then return fail(why) end
    local owner = Bridge.getIdentifier(src)
    if not owner then return fail() end
    return { ok = true, view = view(src, owner) }
end

function H.treeDonate(src, v)
    local why = blocked(src, true)
    if why then return fail(why) end
    local d = type(v.id) == 'string' and Utils.find(Data.treeDonations, v.id)
    local units = Utils.finite(v.units)
    if not d or not units or units ~= math.floor(units) or units < 1 then return fail() end
    units = math.min(units, d.max)
    local owner, round = Bridge.getIdentifier(src), Tree.round
    if not owner then return fail() end
    local cap = Data.treeSettings.dailyCap
    if cap > 0 then
        local me = DB.treeGiver(round, owner)
        local left = cap - (me.day == today() and me.today or 0)
        units = math.min(units, math.floor(left / d.points))
        if units < 1 then return fail(T.treeCap) end
    end
    -- the lookup took a moment
    if blocked(src, true) or Bridge.getIdentifier(src) ~= owner or Tree.round ~= round then return fail() end
    local amount = units * d.unit
    local taken
    if d.type == 'money' then taken = Bridge.removeMoney(src, amount, d.item) else taken = Bridge.removeItem(src, d.item, amount) end
    if not taken then return fail(d.type == 'money' and T.treeNoMoney or T.treeNoItem) end
    local points, name = units * d.points, Bridge.getName(src)
    local saved = false
    if Bridge.getIdentifier(src) == owner and Tree.round == round and not Tree.ended then
        local ok, res = pcall(DB.treeAdd, round, owner, name, points, today(), points)
        saved = ok and res == true
    end
    if not saved then
        Rewards.give(src, d.type, d.item, amount)       -- not counted: it goes back
        return fail()
    end
    Tree.total = Tree.total + points
    table.insert(Tree.recent, 1, { at = os.time(), name = name, what = ('%s x%d'):format(d.label, amount), points = points })
    Tree.recent[21] = nil
    advance()
    Tree.publish(true)
    -- AddEventHandler('bakery_christmas:tree:gave', function(player, donationId, amount, points) end)
    TriggerEvent('bakery_christmas:tree:gave', src, d.id, amount, points)
    return { ok = true, points = points, view = view(src, owner) }
end

function H.treeCollect(src)
    local why = blocked(src, false)
    if why then return fail(why) end
    local owner, round, s = Bridge.getIdentifier(src), Tree.round, Data.treeSettings
    if not owner then return fail() end
    local list = waiting(owner, round, DB.treeGiver(round, owner))
    local got, n = {}, 0
    for _, stage in ipairs(list) do
        -- each one can take a moment
        if Bridge.getIdentifier(src) ~= owner or Tree.round ~= round then break end
        local r = stage == TOP and s.top or (Data.treeGoals[stage] or {}).reward
        local prizes = r and Advent.roll(r, Data.treePools)
        if prizes and #prizes > 0 and DB.treeClaim(owner, round, stage) then
            for _, p in ipairs(prizes) do
                Rewards.prize(src, nil, p)
                got[#got + 1] = Rewards.public(p)
            end
            n = n + 1
        end
    end
    if n == 0 then return fail(T.treeNothing) end
    Bridge.notify(src, T.treeCollected:format(n), 'success')
    return { ok = true, prizes = got, view = view(src, owner) }
end

-- ---------- baubles ----------

-- Free slots, the nearest one the player can reach first.
local function freeSlots(pos)
    local pl, out = Tree.place.tree, {}
    for i, sl in ipairs(TreeProps.slots) do
        if not Tree.baubles[i] then
            local w = TreeProps.world(pl, sl[1], sl[2], sl[3])
            out[#out + 1] = { i = i, w = w, d = Utils.flatDist(w, pos) + (sl[3] > 2.3 and 8.0 or 0.0) + sl[3] * 0.1 }
        end
    end
    table.sort(out, function(a, b) return a.d < b.d end)
    return out
end

local function hang(src, meta)
    local s = Data.treeSettings
    local free = freeSlots(Crackers.pos(src))
    if #free == 0 then return Bridge.notify(src, T.treeFull, 'error') end
    local owner, round = Bridge.getIdentifier(src), Tree.round
    if not owner or not Bridge.removeItem(src, s.baubleItem, 1) then return Bridge.notify(src, T.treeNoItem, 'error') end
    local colour = type(meta) == 'table' and TreeProps.isBauble[meta.colour] and meta.colour or TreeProps.baubles[math.random(#TreeProps.baubles)]
    local name, got = Bridge.getName(src), nil
    -- somebody else may take the nearest slot meanwhile
    for k = 1, math.min(4, #free) do
        local f = free[k]
        if not Tree.baubles[f.i] and DB.treeHang(round, f.i, colour, owner, name) then
            got = f
            break
        end
    end
    if got and (Tree.round ~= round or Bridge.getIdentifier(src) ~= owner) then
        DB.treeUnhang(round, got.i)
        got = nil
    end
    if not got then
        Rewards.give(src, 'item', s.baubleItem, 1)
        return Bridge.notify(src, T.treeFull, 'error')
    end
    Tree.baubles[got.i] = { c = colour, n = name }
    TriggerClientEvent('bakery_christmas:client:treeHang', src, got.w)
    if s.baublePoints > 0 and not Tree.ended and DB.treeAdd(round, owner, name, s.baublePoints, today(), 0) then
        Tree.total = Tree.total + s.baublePoints
        advance()
    end
    Bridge.notify(src, T.treeHung, 'success')
    Tree.publish(true)
end

-- Using a bauble near the tree hangs it. meta.colour picks its colour, otherwise it's a surprise.
function Tree.useBauble(src, meta)
    if hanging[src] then return end
    -- checked before it counts as busy, or it would block itself
    local why = blocked(src, false)
    if why then return Bridge.notify(src, why, 'error') end
    hanging[src] = true
    local ok, err = pcall(hang, src, meta)
    hanging[src] = nil
    if not ok then print(('^1[bakery_christmas] hanging a bauble failed: %s^7'):format(err)) end
end

function Tree.busy(src) return hanging[src] == true end

function Tree.forget(src) hanging[src] = nil end

-- ---------- admin panel ----------

A.treeLive = function()
    local n = 0
    for _ in pairs(Tree.baubles) do n = n + 1 end
    local top = {}
    for i, r in ipairs(loaded and DB.treeTop(Tree.round, 10) or {}) do top[i] = { name = r.name, points = tonumber(r.points) } end
    return { round = Tree.round, total = Tree.total, stage = math.min(Tree.stage, #Data.treeGoals), ended = Tree.ended,
        givers = loaded and DB.treeGivers(Tree.round) or 0, baubles = n, slots = #TreeProps.slots, top = top, recent = Tree.recent,
        tree = Tree.place.tree or false, board = Tree.place.board or false, serverTime = os.time() }
end

local function placed() DB.saveData('treePlace', Tree.place) Tree.publish() return { ok = true, value = A.treeLive() } end

-- what: 'tree' or 'board'. The client works out the spot on the ground; it has to be by the admin.
A.treePlace = function(src, v)
    local what = type(v) == 'table' and (v.what == 'tree' or v.what == 'board') and v.what
    local at, me = spot(v), Crackers.pos(src)
    if not what or not at or not me or #(vector3(at.x, at.y, at.z) - me) > 30.0 then return fail('That spot is too far from you.') end
    Tree.place[what] = at
    return placed()
end

A.treeRemove = function(_, v)
    local what = type(v) == 'table' and (v.what == 'tree' or v.what == 'board') and v.what
    if not what then return fail() end
    Tree.place[what] = nil
    return placed()
end

-- A fresh tree. The old one's points, baubles and claims stay in the database under its round.
A.treeNew = function()
    local round = Tree.round + 1
    DB.treeNew(round)
    Tree.round, Tree.total, Tree.stage, Tree.ended, Tree.baubles, Tree.recent, Tree.top = round, 0, 0, false, {}, {}, {}
    Tree.publish(true)
    return { ok = true, value = A.treeLive() }
end

A.treeGive = function(src)
    local item = Data.treeSettings.baubleItem
    if item ~= '' and Bridge.addItem(src, item, 5) then return { ok = true } end
    return fail(('Couldn\'t add %s. Is the item installed, and do you have room?'):format(item ~= '' and item or 'a bauble'))
end

local OFF = 'Debug is off. Set Config.Debug = true and restart the script.'

-- Points as if this admin gave them.
A.treeAdd = function(src, v)
    if not Config.Debug then return fail(OFF) end
    local points = math.floor(Utils.clamp(Utils.finite(type(v) == 'table' and v.points, 0), 1, 100000000))
    local owner = Bridge.getIdentifier(src)
    if not owner or Tree.ended or not DB.treeAdd(Tree.round, owner, Bridge.getName(src), points, today(), 0) then return fail('The tree is finished or that couldn\'t be saved.') end
    Tree.total = Tree.total + points
    advance()
    Tree.publish(true)
    return { ok = true, value = A.treeLive() }
end

-- Jumps to a goal, backwards too. 0 is the bare tree.
A.treeStage = function(_, v)
    if not Config.Debug then return fail(OFF) end
    local goals = Data.treeGoals
    local stage = math.floor(Utils.clamp(Utils.finite(type(v) == 'table' and v.stage, 0), 0, #goals))
    Tree.total = stage > 0 and goals[stage].points or 0
    Tree.stage, Tree.ended = stage, stage >= #goals
    DB.treeTotal(Tree.round, Tree.total)
    DB.treeStage(Tree.round, stage, Tree.ended)
    if stage > 0 then TriggerClientEvent('bakery_christmas:client:treeStage', -1, stage, Tree.ended) end
    Tree.publish(true)
    return { ok = true, value = A.treeLive() }
end

if Config.Debug and Config.TreeDebugCommand ~= '' then
    RegisterCommand(Config.TreeDebugCommand, function(src, args)
        if src <= 0 or not loaded then return end
        if not Bridge.isAdmin(src) then return Bridge.notify(src, T.noAccess, 'error') end
        local res
        if args[1] == 'add' then res = A.treeAdd(src, { points = tonumber(args[2]) or 1000 })
        elseif args[1] == 'stage' then res = A.treeStage(src, { stage = tonumber(args[2]) or 0 })
        elseif args[1] == 'bauble' then res = A.treeGive(src)
        elseif args[1] == 'new' then res = A.treeNew(src)
        else return Bridge.notify(src, '/' .. Config.TreeDebugCommand .. ' add <points> | stage <n> | bauble | new', 'info') end
        Bridge.notify(src, res.ok and ('Tree: %d points, goal %d of %d.'):format(Tree.total, Tree.stage, #Data.treeGoals) or res.error, res.ok and 'success' or 'error')
    end, false)
end
