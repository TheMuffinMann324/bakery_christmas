-- ============================================================
-- SERVER BRIDGE
-- Framework / inventory / money go through kq_link, so changing kq_link's config changes this resource too.
-- Edit any function to hook a different system.
-- ============================================================
Bridge = {}

local kq = exports.kq_link

local function safe(fn)
    local ok, a = pcall(fn)
    if not ok then
        Utils.warn('kq_link call failed: ' .. tostring(a))
        return nil, false
    end
    return a, true
end

function Bridge.getIdentifier(src)
    local id = safe(function() return kq:GetPlayerCharacterId(src) end)
    if type(id) == 'number' or (type(id) == 'string' and id ~= '') then return tostring(id) end
    return GetPlayerIdentifierByType(src, 'license')
end

-- ---------- Items ----------

function Bridge.getItemCount(src, item)
    return tonumber((safe(function() return kq:GetPlayerItemCount(src, item) end))) or 0
end

-- Frameworks don't agree on what adding / removing returns (some return nothing), and some only count the first
-- stack. So: a plain true is trusted, anything else is settled by whether the count moved.
-- meta: item metadata, for inventories kq_link can pass it to (ox_inventory and others).
function Bridge.addItem(src, item, amount, meta)
    local before = Bridge.getItemCount(src, item)
    if safe(function() return kq:AddPlayerItem(src, item, amount, meta) end) == true then return true end
    local got = Bridge.getItemCount(src, item) - before
    if got >= amount then return true end
    if got > 0 then safe(function() return kq:RemovePlayerItem(src, item, got) end) end
    return false
end

function Bridge.removeItem(src, item, amount)
    local before = Bridge.getItemCount(src, item)
    if before < amount then return false end
    if safe(function() return kq:RemovePlayerItem(src, item, amount) end) == true then return true end
    local gone = before - Bridge.getItemCount(src, item)
    if gone >= amount then return true end
    if gone > 0 then safe(function() return kq:AddPlayerItem(src, item, gone) end) end
    return false
end

-- Metadata of what's in a slot, or nil.
function Bridge.slotMeta(src, slot)
    local item = slot and safe(function() return kq:GetItemBySlot(src, slot) end)
    if type(item) ~= 'table' then return nil end
    local meta = item.metadata or item.info or item.meta
    return type(meta) == 'table' and meta or nil
end

-- Makes an item usable on QBCore, Qbox, ESX, ... ox_inventory uses the export in install/ox_items.lua instead.
function Bridge.usable(item, fn)
    if GetResourceState('ox_inventory') == 'started' then return end
    safe(function() return kq:RegisterUsableItem(item, fn) end)
end

-- ---------- Money ----------

function Bridge.addMoney(src, amount, account)
    if amount <= 0 then return true end
    -- ESX returns nothing after crediting an account. An explicit false or an export error is a failure.
    local result, called = safe(function() return kq:AddPlayerMoney(src, amount, account) end)
    return called and result ~= false
end

-- Takes money from one account. Only a plain true counts: anything else and nothing may have been taken.
function Bridge.removeMoney(src, amount, account)
    if amount <= 0 then return false end
    local result = safe(function() return kq:RemovePlayerMoney(src, amount, account) end)
    return result == true
end

-- Whether the account holds at least amount. nil when the framework can't say.
function Bridge.canAfford(src, amount, account)
    local res, called = safe(function() return kq:CanPlayerAfford(src, amount, account) end)
    if not called or res == nil then return nil end
    return res == true
end

-- The character's name, for the tree's leaderboard.
function Bridge.getName(src)
    local name = Utils.text(safe(function() return kq:GetPlayerCharacterName(src) end), 48)
    return name ~= '' and name or Utils.text(GetPlayerName(src), 48)
end

-- ---------- Notifications / admin ----------

function Bridge.notify(src, message, kind)
    TriggerClientEvent('bakery_christmas:client:notify', src, message, kind or 'info')
end

function Bridge.isAdmin(src)
    if IsPlayerAceAllowed(src, Config.Admin.Ace) then return true end
    local license = GetPlayerIdentifierByType(src, 'license')
    for _, l in ipairs(Config.Admin.Licenses or {}) do
        if l == license then return true end
    end
    return false
end

-- Return false to stop a player using crackers (in jail, in an arena, ...).
function Bridge.canUse(src)
    return true
end
