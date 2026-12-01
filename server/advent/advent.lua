-- The advent calendar. Progress belongs to the character, not the item, so a second calendar gets nobody a second prize.
-- The server decides the date, what's open and what's inside; the client only shows it.
Advent = { sessions = {}, handlers = {}, debug = {}, admin = {} }

local T = Config.Text
local H, A = Advent.handlers, Advent.admin
local fail = Crackers.fail
local BONUS, GIVEN = 25, 100            -- rows in christmas_advent that aren't doors

-- ---------- the date ----------

-- day is 1-31 in December and 0 the rest of the year. left: seconds until the next one.
function Advent.today(src)
    local t = os.date('*t', os.time() + Data.adventSettings.hourOffset * 3600)
    local left = (23 - t.hour) * 3600 + (59 - t.min) * 60 + (60 - t.sec)
    local fake = Config.Debug and src and Advent.debug[src]
    return { year = t.year, day = fake or (t.month == 12 and t.day or 0), left = left }
end

-- 'opened', 'ready', 'locked' (not yet) or 'missed'
function Advent.state(day, today, opened)
    local s = Data.adventSettings
    if opened[day] then return 'opened' end
    if today.day < day then return 'locked' end
    if today.day == day then return 'ready' end
    if today.day > s.lastDay then return 'missed' end
    if s.catchUp == 'always' or (s.catchUp == 'days' and today.day - day <= s.catchUpDays) then return 'ready' end
    return 'missed'
end

local function openedDoors(rows)
    local set, n = {}, 0
    for day = 1, 24 do
        if rows[day] then
            set[day] = true
            n = n + 1
        end
    end
    return set, n
end

local function view(src, rows)
    local today = Advent.today(src)
    local opened, n = openedDoors(rows)
    local states = {}
    for day = 1, 24 do states[day] = Advent.state(day, today, opened) end
    return { day = today.day, left = today.left, states = states, opened = n, bonus = rows[BONUS] or false }
end

-- ---------- holding it up ----------

local lastUse = {}

-- Every door open and the bonus still owed: pays it, once. Also catches up after a crash between the two.
local function settleBonus(src, owner, year, rows)
    local _, n = openedDoors(rows)
    if n < 24 or rows[BONUS] then return nil end
    local prizes = Advent.roll(Data.adventDoors[BONUS])
    if not prizes or not DB.adventMark(owner, year, BONUS) then return nil end
    rows[BONUS] = true
    for _, p in ipairs(prizes) do Rewards.prize(src, nil, p) end
    if Data.adventSettings.announceBonus then Bridge.notify(-1, T.adventBonus:format(GetPlayerName(src) or '?'), 'success') end
    return prizes
end

local function close(src)
    if not Advent.sessions[src] then return end
    Advent.sessions[src] = nil
    if GetPlayerName(src) then Crackers.setState(src, nil) end
end

function Advent.use(src)
    local now = GetGameTimer()
    if lastUse[src] and now - lastUse[src] < 1000 then return end
    lastUse[src] = now
    if not Data.adventSettings.enabled then return Bridge.notify(src, T.adventOff, 'error') end
    if Advent.sessions[src] then return end
    local why = Crackers.busy(src)
    if why then return Bridge.notify(src, why, 'error') end
    local owner = Bridge.getIdentifier(src)
    if not owner or Bridge.getItemCount(src, Data.adventSettings.item) < 1 then return Bridge.notify(src, T.adventNone, 'error') end
    local year = Advent.today(src).year
    local rows = DB.advent(owner, year)
    settleBonus(src, owner, year, rows)
    -- the lookups can take a moment
    if Pulls.bySource[src] or Crackers.grabbed(src) or Advent.sessions[src] or not GetPlayerName(src) then return end
    Crackers.release(src)
    Advent.sessions[src] = { owner = owner }
    Crackers.setState(src, { m = 'advent' })
    TriggerClientEvent('bakery_christmas:client:advent', src, view(src, rows))
end

function H.adventClose(src)
    close(src)
    return { ok = true }
end

-- ---------- opening a door ----------

-- What a door (or the bonus, or a tree reward) gives: its own list, or draws from one of the pools (the calendar's
-- unless others are given). nil when its pool is gone.
function Advent.roll(door, pools)
    if door.type ~= 'pool' then return Utils.copy(door.prizes) end
    local pool = Utils.find(pools or Data.adventPools, door.pool)
    if not pool then
        print(('^3[bakery_christmas] %s uses a loot pool that doesn\'t exist^7'):format(door.day and 'advent door ' .. door.day or 'a tree reward'))
        return nil
    end
    local out = {}
    for i, e in ipairs(Rewards.draw(pool.rewards, door.draws)) do out[i] = { type = e.type, item = e.item, label = e.label, amount = Rewards.amount(e) } end
    return out
end

local function public(prizes)
    local out = {}
    for i, p in ipairs(prizes) do out[i] = Rewards.public(p) end
    return out
end

function H.adventDoor(src, v)
    local session = Advent.sessions[src]
    local day = Utils.finite(v.day)
    if not session or not day or day ~= math.floor(day) or day < 1 or day > 24 then return fail() end
    day = math.floor(day)
    if not Data.adventSettings.enabled then return fail(T.adventOff) end
    if session.owner ~= Bridge.getIdentifier(src) then
        close(src)
        return fail()
    end
    if Bridge.getItemCount(src, Data.adventSettings.item) < 1 then return fail(T.adventNone) end
    local today = Advent.today(src)
    local state = Advent.state(day, today, (openedDoors(DB.advent(session.owner, today.year))))
    if state == 'opened' then return fail(T.adventOpened) end
    if state == 'locked' then return fail(today.day == 0 and T.adventClosed or T.adventLocked:format(day)) end
    if state == 'missed' then return fail(T.adventMissed) end
    -- a door that's set up wrong isn't used up
    local door = Data.adventDoors[day]
    local prizes = Advent.roll(door)
    if not prizes then return fail() end
    -- only the call that really wrote the row pays, whatever arrives at the same time
    if not DB.adventMark(session.owner, today.year, day) then return fail(T.adventOpened) end
    for _, p in ipairs(prizes) do Rewards.prize(src, nil, p) end
    local rows = DB.advent(session.owner, today.year)
    local bonus = settleBonus(src, session.owner, today.year, rows)
    TriggerEvent('bakery_christmas:advent:opened', src, day, prizes, bonus)
    return { ok = true, day = day, prizes = public(prizes), bonus = bonus and public(bonus) or nil, note = door.note, view = view(src, rows) }
end

-- ---------- getting one ----------

-- /advent opens the calendar you carry, or hands you one for free when that's switched on.
function Advent.command(src)
    local s = Data.adventSettings
    if not s.enabled then return Bridge.notify(src, T.adventOff, 'error') end
    if Bridge.getItemCount(src, s.item) > 0 then return Advent.use(src) end
    if not s.freeClaim then return Bridge.notify(src, T.adventNone, 'error') end
    local owner, year = Bridge.getIdentifier(src), Advent.today(src).year
    if not owner or not DB.adventMark(owner, year, GIVEN) then return Bridge.notify(src, T.adventClaimed, 'error') end
    if Bridge.addItem(src, s.item, 1) then return Bridge.notify(src, T.adventGiven, 'success') end
    DB.adventUnmark(owner, year, GIVEN)
    Bridge.notify(src, T.noRoom, 'error')
end

function Advent.forget(src)
    close(src)
    lastUse[src], Advent.debug[src] = nil, nil
end

-- Died, got in a car or changed character with it open.
CreateThread(function()
    while true do
        Wait(1500)
        local list = {}
        for src, s in pairs(Advent.sessions) do list[#list + 1] = { src, s } end
        for _, e in ipairs(list) do
            local src, ped = e[1], Crackers.ped(e[1])
            if not ped or GetEntityHealth(ped) <= 100 or GetVehiclePedIsIn(ped, false) ~= 0 or e[2].owner ~= Bridge.getIdentifier(src) then
                close(src)
                TriggerClientEvent('bakery_christmas:client:adventClose', src)
            end
        end
    end
end)

-- ---------- admin panel and debug ----------

A.adventLive = function(src)
    local today = Advent.today(src)
    local s = DB.adventStats(today.year, today.day)
    s.day, s.left, s.open, s.debugDay = today.day, today.left, 0, Advent.debug[src]
    for _ in pairs(Advent.sessions) do s.open = s.open + 1 end
    return s
end

A.adventGive = function(src)
    if Bridge.addItem(src, Data.adventSettings.item, 1) then return { ok = true } end
    return fail(('Couldn\'t add %s. Is the item installed, and do you have room?'):format(Data.adventSettings.item))
end

-- Opens the calendar from the panel, giving one first if needed.
A.adventTry = function(src)
    if Bridge.getItemCount(src, Data.adventSettings.item) < 1 then
        local res = A.adventGive(src)
        if not res.ok then return res end
    end
    Advent.use(src)
    if not Advent.sessions[src] then return fail('You can\'t hold it up right now.') end
    return { ok = true }
end

local OFF = 'Debug is off. Set Config.Debug = true and restart the script.'

-- Pretends it's this day of December, for this admin only. No day goes back to the real date.
A.adventDay = function(src, v)
    if not Config.Debug then return fail(OFF) end
    local day = type(v) == 'table' and Utils.finite(v.day) or nil
    Advent.debug[src] = day and math.floor(Utils.clamp(day, 0, 31)) or nil
    return { ok = true, value = A.adventLive(src) }
end

-- Shuts all of this admin's own doors again.
A.adventReset = function(src)
    if not Config.Debug then return fail(OFF) end
    local owner = Bridge.getIdentifier(src)
    if not owner then return fail(T.failed) end
    DB.adventClear(owner, Advent.today(src).year)
    return { ok = true, value = A.adventLive(src) }
end

if Config.Debug and Config.AdventDebugCommand ~= '' then
    RegisterCommand(Config.AdventDebugCommand, function(src, args)
        if src <= 0 or not Data.adventSettings then return end
        if not Bridge.isAdmin(src) then return Bridge.notify(src, T.noAccess, 'error') end
        if args[1] == 'reset' then
            A.adventReset(src)
            Bridge.notify(src, 'All your doors are shut again.', 'info')
        elseif args[1] == 'item' then
            A.adventGive(src)
        else
            A.adventDay(src, { day = tonumber(args[1]) })
            local day = Advent.debug[src]
            Bridge.notify(src, day and ('Pretending it\'s %d December.'):format(day) or 'Back to the real date.', 'info')
        end
    end, false)
end
