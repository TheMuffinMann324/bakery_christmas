-- What's inside a cracker: rolls a pool and hands the prizes out.
Rewards = {}

local function roll(chance) return math.random() * 100 < chance end

-- Draws n different entries by weight.
function Rewards.draw(list, n)
    local left, out = {}, {}
    for _, e in ipairs(list) do
        if e.weight > 0 then left[#left + 1] = e end
    end
    while #out < n and #left > 0 do
        local total = 0
        for _, e in ipairs(left) do total = total + e.weight end
        local r, pick = math.random() * total, #left
        for i, e in ipairs(left) do
            r = r - e.weight
            if r < 0 then pick = i break end
        end
        out[#out + 1] = table.remove(left, pick)
    end
    return out
end

local function counted(p) return p.type == 'item' or p.type == 'money' end

function Rewards.amount(e) return counted(e) and math.random(e.min, e.max) or 1 end

-- What a player is shown of a prize. The item is only for its picture; event names stay on the server.
function Rewards.public(p)
    return { type = p.type, item = counted(p) and p.item or nil, label = p.label, amount = p.amount, to = p.to, prop = p.prop, jackpot = p.jackpot }
end

-- Returns { crowns = { winner, loser }, joke, confetti, prizes = { entry + amount } }
function Rewards.roll(pool, forceJackpot)
    local res = { crowns = {}, prizes = {}, confetti = roll(pool.confettiChance), jackpot = false }
    if roll(pool.crownChance) then
        local i = math.random(#Props.crowns)
        res.crowns.winner = Props.crowns[i]
        -- the second crown is always a different colour
        if pool.crownFor == 'both' then res.crowns.loser = Props.crowns[(i - 1 + math.random(#Props.crowns - 1)) % #Props.crowns + 1] end
    end
    if #Data.jokes > 0 and roll(pool.jokeChance) then res.joke = Data.jokes[math.random(#Data.jokes)] end
    local list, n = pool.rewards, math.random(pool.minDraws, pool.maxDraws)
    if forceJackpot then
        local only = {}
        for _, e in ipairs(pool.rewards) do
            if e.jackpot and e.weight > 0 then only[#only + 1] = e end
        end
        if #only > 0 then list, n = only, 1 end
    end
    for _, e in ipairs(Rewards.draw(list, n)) do
        res.prizes[#res.prizes + 1] = { type = e.type, item = e.item, label = e.label, amount = Rewards.amount(e), to = e.to, prop = e.prop, jackpot = e.jackpot }
        if e.jackpot then res.jackpot, res.confetti = true, true end
    end
    return res
end

local function payOne(src, kind, name, amount, meta)
    if kind == 'money' then return Bridge.addMoney(src, amount, name) end
    return Bridge.addItem(src, name, amount, meta)
end

-- A crown item remembers its colour. label and description are what ox_inventory shows.
-- No image here, so every colour keeps the item's own picture (paper_crown.png).
function Rewards.crownMeta(colour)
    local name = colour:sub(1, 1):upper() .. colour:sub(2)
    return { crown = colour, label = name .. ' paper crown', description = 'One size fits nobody.' }
end

-- Gives something now, or remembers it for /crackerclaim when there's no room.
function Rewards.give(src, kind, name, amount, meta)
    if payOne(src, kind, name, amount, meta) then return true end
    local owner = Bridge.getIdentifier(src)
    if owner then
        DB.addOwed(owner, kind, name, amount, meta)
        Bridge.notify(src, Config.Text.owed:format(Config.Commands.claim), 'warning')
    end
    return false
end

-- Hands over one prize. A prize that fails never takes the ones after it down with it.
function Rewards.prize(src, other, p)
    local ok, err = pcall(function()
        if p.type == 'event' then
            -- AddEventHandler('bakery_christmas:reward:<name>', function(player, otherPlayer, prize) end)
            TriggerEvent('bakery_christmas:reward:' .. p.item, src, other, p)
        elseif counted(p) then
            Rewards.give(src, p.type, p.item, p.amount)
        end
    end)
    if not ok then print(('^1[bakery_christmas] could not give %s to player %s: %s^7'):format(p.label, src, err)) end
end

function Rewards.pay(res, winner, loser)
    for _, p in ipairs(res.prizes) do
        for role, src in pairs({ winner = winner, loser = loser }) do
            if (p.to == role or p.to == 'both') and src > 0 and GetPlayerName(src) then
                Rewards.prize(src, src == winner and loser or winner, p)
            end
        end
    end
end

local claiming = {}
function Rewards.claim(src)
    if claiming[src] then return end
    claiming[src] = true
    local ok, err = pcall(function()
        local owner = Bridge.getIdentifier(src)
        local rows, n = owner and DB.owed(owner) or {}, 0
        for _, r in ipairs(rows) do
            -- each of these can take a moment, and they may change character meanwhile
            if Bridge.getIdentifier(src) ~= owner then break end
            if DB.takeOwed(r.id) then
                local paid, got = false, nil
                if Bridge.getIdentifier(src) == owner then paid, got = pcall(payOne, src, r.kind, r.name, r.amount, r.meta) end
                if paid and got then n = n + 1 else DB.addOwed(owner, r.kind, r.name, r.amount, r.meta) end
            end
        end
        if #rows == 0 then return Bridge.notify(src, Config.Text.nothingOwed, 'info') end
        Bridge.notify(src, n > 0 and Config.Text.claimed:format(n) or Config.Text.noRoom, n > 0 and 'success' or 'error')
    end)
    claiming[src] = nil
    if not ok then print('^1[bakery_christmas] claim failed: ' .. tostring(err) .. '^7') end
end
