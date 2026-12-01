-- A pull, from both players taking an end to the bang. The server owns the clock, the tug and the result;
-- clients only act it out. Everyone nearby gets the same start and snap events, so they see the same thing.
--
-- source a of a pull holds the end at the cracker's origin, b the other one. Source 0 is the NPC of an admin testing
-- alone (pull.test, see debug.lua): only that admin sees it, and only they are paid.
Pulls = { bySource = {}, recent = {}, stats = { total = 0, jackpots = 0 } }

local T = Config.Text
local APPROACH = 1500           -- ms to walk into place
local TICK = 150
local MAX_TAPS = 11             -- per second: more than this is a macro
local lastPull = {}

function Pulls.cooldown(src)
    local left = lastPull[src] and Data.settings.cooldown - (os.time() - lastPull[src]) or 0
    return math.max(0, left)
end

local function nearby(pos, bucket, range, fn)
    for _, id in ipairs(GetPlayers()) do
        local src = tonumber(id)
        local p = GetPlayerRoutingBucket(src) == bucket and Crackers.pos(src)
        if p and #(p - pos) < range then fn(src) end
    end
end

function Pulls.sound(pos, name, bucket)
    nearby(pos, bucket, Config.SoundDistance, function(src)
        TriggerClientEvent('bakery_christmas:client:sound', src, name, pos)
    end)
end

-- fn(src) for each real player in the pull. The test NPC is 0.
local function players(pull, fn)
    if pull.a > 0 then fn(pull.a) end
    if pull.b > 0 then fn(pull.b) end
end

-- Sends to both players, and to everyone close enough to see it. They get `seen` instead when there is one.
local function send(pull, name, data, seen)
    local event = 'bakery_christmas:client:' .. name
    players(pull, function(src) TriggerClientEvent(event, src, data) end)
    if pull.test then return end
    nearby(pull.pos, pull.bucket, 70.0, function(src)
        if src ~= pull.a and src ~= pull.b then TriggerClientEvent(event, src, seen or data) end
    end)
end

local function clear(pull)
    players(pull, function(src)
        if Pulls.bySource[src] == pull then Pulls.bySource[src] = nil end
        if GetPlayerName(src) then Crackers.setState(src, nil) end
    end)
    local p = pull.placed
    if p then
        p.pull = nil
        p.ends = {}
        if Crackers.placed[p.id] == p then Crackers.broadcast(p) end
    end
end

local function cancel(pull, message)
    if pull.done then return end
    pull.done = true
    Crackers.held[pull.a] = nil
    clear(pull)
    send(pull, 'cancel', { id = pull.id })
    players(pull, function(src)
        if GetPlayerName(src) then Bridge.notify(src, message or T.cancelled, 'info') end
    end)
end

local function standing(src)
    local ped = Crackers.ped(src)
    return ped and GetEntityHealth(ped) > 100 and GetVehiclePedIsIn(ped, false) == 0
end

local function valid(pull)
    if pull.placed and Crackers.placed[pull.placed.id] ~= pull.placed then return false end
    if pull.test then return standing(pull.me) end
    return standing(pull.a) and standing(pull.b) and GetPlayerRoutingBucket(pull.a) == GetPlayerRoutingBucket(pull.b)
        and #(Crackers.pos(pull.a) - Crackers.pos(pull.b)) <= 3.8
end

local function remember(pull, winner, loser, res)
    local prizes = {}
    for _, p in ipairs(res.prizes) do prizes[#prizes + 1] = p.amount > 1 and ('%s x%d'):format(p.label, p.amount) or p.label end
    table.insert(Pulls.recent, 1, { at = os.time(), winner = GetPlayerName(winner) or '?', loser = GetPlayerName(loser) or '?',
        cracker = pull.cracker.label, design = pull.cracker.design, prizes = prizes, jackpot = res.jackpot })
    Pulls.recent[41] = nil
    Pulls.stats.total = Pulls.stats.total + 1
    if res.jackpot then Pulls.stats.jackpots = Pulls.stats.jackpots + 1 end
end

local function snap(pull)
    if pull.done then return end
    pull.done = true                    -- nothing can cancel it or run it twice from here
    -- the tug decides part of it, luck the rest. rope runs from -1 (a is winning) to 1 (b is winning)
    local w = Data.settings.mode == 'tug' and Data.settings.tugWeight / 100 or 0
    local aWins = math.random() < 0.5 - 0.5 * w * pull.rope
    local forced = pull.test and pull.test.outcome
    if forced == 'win' or forced == 'lose' then aWins = (pull.a == pull.me) == (forced == 'win') end
    local winner, loser = pull.a, pull.b
    if not aWins then winner, loser = pull.b, pull.a end

    -- use the cracker up. No cracker, no prize
    local used = true
    if pull.placed then
        used = Crackers.removePlaced(pull.placed)
    else
        Crackers.held[pull.a] = nil
        if not pull.test then used = Bridge.removeItem(pull.a, pull.cracker.item, 1) end
    end
    if not used then
        pull.done = false
        return cancel(pull, T.gone)
    end

    local res = Rewards.roll(pull.pool, pull.test and pull.test.jackpot)
    local prizes, toys = {}, {}
    for i, p in ipairs(res.prizes) do prizes[i], toys[i] = Rewards.public(p), { prop = p.prop, to = p.to } end
    -- no waiting while testing
    if not pull.test then lastPull[pull.a], lastPull[pull.b] = os.time(), os.time() end
    clear(pull)
    -- what everyone sees, then what only the two players are told
    local seen = { id = pull.id, aWins = aWins, confetti = res.confetti, jackpot = res.jackpot, prizes = toys, crowns = res.crowns, seed = math.random(1, 1000000),
        dud = #prizes == 0 and not res.joke and not res.crowns.winner }
    local told = Utils.copy(seen)
    told.prizes, told.joke, told.item, told.crownItem, told.names = prizes, res.joke, pull.cracker.item, Data.settings.crownItem, pull.names
    told.test = pull.test and { pay = pull.test.pay } or nil
    send(pull, 'snap', told, seen)
    if pull.test and not pull.test.pay then return end

    if not pull.test then remember(pull, winner, loser, res) end
    Rewards.pay(res, winner, loser)
    for who, src in pairs({ winner = winner, loser = loser }) do
        if res.crowns[who] and src > 0 then
            -- when the 'put it on' clip, which follows their reaction, has the crown on the head
            SetTimeout((who == 'winner' and Props.winMs or Props.loseMs) + 900, function()
                if GetPlayerName(src) then Crackers.setCrown(src, res.crowns[who]) end
            end)
            if Data.settings.crownItem ~= '' then Rewards.give(src, 'item', Data.settings.crownItem, 1, Rewards.crownMeta(res.crowns[who])) end
        end
    end
    if pull.test then return end
    if res.jackpot and Data.settings.announceJackpot then
        for _, p in ipairs(res.prizes) do
            if p.jackpot then
                Bridge.notify(-1, T.jackpot:format(GetPlayerName(p.to == 'loser' and loser or winner) or '?', p.label), 'success')
            end
        end
    end
    TriggerEvent('bakery_christmas:pulled', winner, loser, res, pull.cracker.id)
end

local function run(pull)
    local begins = GetGameTimer() + APPROACH
    local length = math.random(Data.settings.pullMin, Data.settings.pullMax)
    local ends = begins + length
    while not pull.done do
        Wait(TICK)
        if pull.done then return end
        if not valid(pull) then return cancel(pull) end
        local now = GetGameTimer()
        if now >= begins then
            if Data.settings.mode == 'tug' then
                local cap = MAX_TAPS * TICK / 1000
                local a, b = math.min(cap, pull.taps.a), math.min(cap, pull.taps.b)
                if pull.a == 0 then a = math.random() * pull.test.strength end
                if pull.b == 0 then b = math.random() * pull.test.strength end
                pull.taps.a, pull.taps.b = 0, 0
                pull.rope = Utils.clamp(pull.rope * 0.985 + (b - a) * 0.055, -1.0, 1.0)
            end
            local tension = Utils.clamp((now - begins) / length, 0.0, 1.0)
            players(pull, function(src) TriggerClientEvent('bakery_christmas:client:tension', src, pull.id, tension, pull.rope) end)
        end
        if now >= ends then return snap(pull) end
    end
end

local nextId = 0

-- The pull, or nil when a player isn't there to start it.
function Pulls.start(a, b, cracker, placed, test)
    local me = a > 0 and a or b
    local pos = Crackers.pos(me)
    if not pos or (b > 0 and not Crackers.ped(b)) then return nil end
    nextId = nextId + 1
    local function name(src) return src > 0 and GetPlayerName(src) or 'Test NPC' end
    local pull = { id = nextId, a = a, b = b, me = me, cracker = cracker, placed = placed, test = test, pool = Data.pool(cracker.pool),
        bucket = GetPlayerRoutingBucket(me), pos = pos, taps = { a = 0, b = 0 }, rope = 0.0, names = { a = name(a), b = name(b) } }
    players(pull, function(src) Pulls.bySource[src] = pull end)
    if placed then
        placed.pull = pull
        Crackers.broadcast(placed)
    end
    send(pull, 'pull', {
        id = pull.id, a = a, b = b, d = cracker.design, approach = APPROACH, mode = Data.settings.mode, names = pull.names,
        at = placed and { id = placed.id, x = placed.x, y = placed.y, z = placed.z, h = placed.h } or nil,
    })
    CreateThread(function()
        local ok, err = pcall(run, pull)
        if not ok then
            print('^1[bakery_christmas] pull failed: ' .. tostring(err) .. '^7')
            pull.done = false           -- also when it was the bang that failed: both still have to be let go
            cancel(pull, T.failed)
        end
    end)
    return pull
end

RegisterNetEvent('bakery_christmas:server:taps', function(id, n)
    local src = source
    local pull = Pulls.bySource[src]
    n = Utils.finite(n, -1)
    if not pull or pull.id ~= id or pull.done or n < 0 then return end
    local side = pull.a == src and 'a' or 'b'
    -- run() allows even fewer per tick
    pull.taps[side] = math.min(MAX_TAPS, pull.taps[side] + math.floor(math.min(MAX_TAPS, n)))
end)

function Pulls.forget(src)
    local pull = Pulls.bySource[src]
    if pull then cancel(pull) end
    lastPull[src] = nil
end
