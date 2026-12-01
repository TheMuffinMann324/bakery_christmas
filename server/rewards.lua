-- What's inside a cracker: rolls a pool and hands the prizes out.
Rewards = {}

local function roll(chance) return math.random() * 100 < chance end

-- Draws n different entries by weight.
local function draw(list, n)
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
    for _, e in ipairs(draw(list, n)) do
        local amount = (e.type == 'item' or e.type == 'money') and math.random(e.min, e.max) or 1
        res.prizes[#res.prizes + 1] = { type = e.type, item = e.item, label = e.label, amount = amount, to = e.to, prop = e.prop, jackpot = e.jackpot }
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

function Rewards.pay(res, winner, loser)
    for _, p in ipairs(res.prizes) do
        for _, who in ipairs({ { 'winner', winner, loser }, { 'loser', loser, winner } }) do
            if (p.to == who[1] or p.to == 'both') and who[2] > 0 and GetPlayerName(who[2]) then
                if p.type == 'event' then
                    -- AddEventHandler('bakery_christmascrackers:reward:<name>', function(player, otherPlayer, reward) end)
                    TriggerEvent('bakery_christmascrackers:reward:' .. p.item, who[2], who[3], p)
                elseif p.type ~= 'nothing' then
                    Rewards.give(who[2], p.type, p.item, p.amount)
                end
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
            if DB.takeOwed(r.id) then
                if payOne(src, r.kind, r.name, r.amount, r.meta) then
                    n = n + 1
                else
                    DB.addOwed(owner, r.kind, r.name, r.amount, r.meta)
                end
            end
        end
        if #rows == 0 then return Bridge.notify(src, Config.Text.nothingOwed, 'info') end
        Bridge.notify(src, n > 0 and Config.Text.claimed:format(n) or Config.Text.noRoom, n > 0 and 'success' or 'error')
    end)
    claiming[src] = nil
    if not ok then print('^1[bakery_christmascrackers] claim failed: ' .. tostring(err) .. '^7') end
end
