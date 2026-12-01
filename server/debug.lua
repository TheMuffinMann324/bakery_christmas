-- Debug mode: an admin tests alone, with a local NPC as the other player. Debug crackers need no item, only exist for
-- that admin, and hand over what comes out like a normal one unless "real prizes" is off. client/debug.lua runs the NPC.
Debug = { players = {}, handlers = {} }

local H = Debug.handlers
local STRENGTH = { easy = 0.5, normal = 1.1, hard = 1.7 }
local OUTCOME = { random = true, win = true, lose = true }

local function clean(v, old)
    v = type(v) == 'table' and v or {}
    old = old or {}
    local function flag(k, default)
        if v[k] == nil then
            if old[k] ~= nil then return old[k] end
            return default or false
        end
        return v[k] == true
    end
    return {
        on = v.on ~= false,
        outcome = OUTCOME[v.outcome] and v.outcome or old.outcome or 'random',
        npc = STRENGTH[v.npc] and v.npc or old.npc or 'normal',
        jackpot = flag('jackpot'), pay = flag('pay', true),
    }
end

function Debug.view(src)
    return Debug.players[src] or clean({ on = false })
end

-- What a test pull is started with.
function Debug.options(src)
    local d = Debug.view(src)
    return { outcome = d.outcome, jackpot = d.jackpot, pay = Config.Debug and d.pay, strength = STRENGTH[d.npc] }
end

-- Removes this admin's debug crackers from the world.
function Debug.clear(src)
    local mine = {}
    for _, p in pairs(Crackers.placed) do
        if p.only == src and not p.pull then mine[#mine + 1] = p end
    end
    for _, p in ipairs(mine) do Crackers.removePlaced(p) end
end

local function set(src, v)
    local d = clean(v, Debug.players[src])
    Debug.players[src] = d
    if not d.on then
        Crackers.release(src)
        Debug.clear(src)
    end
    TriggerClientEvent('bakery_christmascrackers:client:debug', src, d)
    return d
end

local OFF = 'Debug is off. Set Config.Debug = true and restart the script.'

H.debugSet = function(src, v)
    if not Config.Debug then return { ok = false, error = OFF } end
    return { ok = true, value = set(src, v) }
end

local function pick(id)
    return (type(id) == 'string' and Utils.find(Data.crackers, id)) or Data.crackers[1]
end

local function blocked(src)
    if not Config.Debug then return OFF end
    local d = Debug.players[src]
    local ped = Crackers.ped(src)
    if not d or not d.on then return 'Turn debug mode on first.' end
    if Pulls.bySource[src] then return Config.Text.notNow end
    if not ped or GetVehiclePedIsIn(ped, false) ~= 0 then return Config.Text.vehicle end
end

-- what: 'hold' puts a cracker in my hand (hold it out, or put it on a table), 'offer' has the NPC hold one out to me.
H.debugRun = function(src, v)
    if not Config.Debug then return { ok = false, error = OFF } end
    v = type(v) == 'table' and v or {}
    if not Debug.view(src).on then set(src, {}) end
    local why = blocked(src)
    if why then return { ok = false, error = why } end
    local c = pick(v.id)
    if not c then return { ok = false, error = 'There are no crackers set up.' } end
    if v.what == 'offer' then
        Crackers.release(src)
        TriggerClientEvent('bakery_christmascrackers:client:debugOffer', src, { design = c.design, id = c.id })
    else
        Crackers.debugHold(src, c)
    end
    return { ok = true }
end

-- The NPC takes the other end of the placed cracker I have hold of, or of the one I'm holding out.
H.debugTake = function(src)
    local why = blocked(src)
    if why then return { ok = false, error = why } end
    local p, e = Crackers.grabbed(src)
    if p then
        if p.only ~= src or p.pull then return { ok = false } end
        Pulls.start(e == 1 and src or 0, e == 1 and 0 or src, p.cracker, p, Debug.options(src))
        return { ok = true }
    end
    local c = Crackers.held[src]
    if not c or not c.debug then return { ok = false } end
    Pulls.start(src, 0, c, nil, Debug.options(src))
    return { ok = true }
end

-- I take the end of the cracker the NPC is holding out.
H.debugJoin = function(src, v)
    local why = blocked(src)
    if why then return { ok = false, error = why } end
    local c = pick(type(v) == 'table' and v.id)
    if not c then return { ok = false } end
    Crackers.release(src)
    Pulls.start(0, src, Utils.copy(c), nil, Debug.options(src))
    return { ok = true }
end

-- The commands are listed under Config.Debug.
if Config.Debug and Config.DebugCommand ~= '' then
    RegisterCommand(Config.DebugCommand, function(src, args)
        if src <= 0 or not Data.settings then return end
        if not Bridge.isAdmin(src) then return Bridge.notify(src, Config.Text.noAccess, 'error') end
        local a, d = args[1], Debug.view(src)
        if a == 'hold' or a == 'offer' then
            local res = H.debugRun(src, { what = a, id = args[2] })
            if not res.ok then Bridge.notify(src, res.error, 'error') end
        elseif OUTCOME[a] then set(src, { outcome = a })
        elseif a == 'jackpot' then set(src, { jackpot = not d.jackpot })
        elseif a == 'pay' then set(src, { pay = not d.pay })
        elseif STRENGTH[a] then set(src, { npc = a })
        else
            d = set(src, { on = not d.on })
            local name = Config.DebugCommand
            Bridge.notify(src, d.on and ('Cracker debug on. Try /%s hold or /%s offer'):format(name, name) or 'Cracker debug off.', 'info')
        end
    end, false)
end
