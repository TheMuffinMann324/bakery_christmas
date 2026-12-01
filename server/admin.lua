-- Admin panel endpoints. main.lua re-checks admin permission before every one of these.
Admin = { handlers = {} }

local H = Admin.handlers

local function live()
    local placed = {}
    for _, p in pairs(Crackers.placed) do
        placed[#placed + 1] = { id = p.id, label = p.cracker.label, design = p.cracker.design, x = p.x, y = p.y, z = p.z, at = p.at,
            busy = (p.pull or p.ends[1] or p.ends[2]) and true or false }
    end
    table.sort(placed, function(a, b) return (a.at or 0) > (b.at or 0) end)
    local active = {}
    for src, pull in pairs(Pulls.bySource) do
        if src == pull.me then active[#active + 1] = { id = pull.id, a = pull.nameA, b = pull.nameB, label = pull.cracker.label } end
    end
    local held = 0
    for _ in pairs(Crackers.held) do held = held + 1 end
    return { placed = placed, active = active, held = held, recent = Pulls.recent, stats = Pulls.stats, serverTime = os.time() }
end

H.getData = function(src)
    return { debugAllowed = Config.Debug == true, debug = Debug.view(src), settings = Data.settings, crackers = Data.crackers, pools = Data.pools, jokes = Data.jokes, live = live() }
end

H.live = live

local function changed(section, value)
    if value == nil then return { ok = false, error = 'Could not save that.' } end
    if section == 'settings' then TriggerClientEvent('bakery_christmascrackers:client:settings', -1, Data.public()) end
    if section == 'crackers' or section == 'settings' then RegisterItems() end
    return { ok = true, value = value }
end

H.save = function(_, p)
    if type(p) ~= 'table' then return { ok = false, error = 'Bad request.' } end
    return changed(p.section, Data.save(p.section, p.value))
end

H.reset = function(_, p)
    if type(p) ~= 'table' then return { ok = false, error = 'Bad request.' } end
    return changed(p.section, Data.reset(p.section))
end

-- A full pull against the test NPC, straight away. Nothing is used up, and it only pays out with Config.Debug on.
H.test = function(src, p)
    local c = type(p) == 'table' and Utils.find(Data.crackers, p.id)
    if not c then return { ok = false, error = 'Save that cracker first.' } end
    if Pulls.bySource[src] then return { ok = false, error = 'You\'re already pulling one.' } end
    local ped = Crackers.ped(src)
    if not ped or GetVehiclePedIsIn(ped, false) ~= 0 then return { ok = false, error = Config.Text.vehicle } end
    Crackers.release(src)
    Pulls.start(src, 0, Utils.copy(c), nil, Debug.options(src))
    return { ok = true }
end

H.give = function(src, p)
    local c = type(p) == 'table' and Utils.find(Data.crackers, p.id)
    if not c then return { ok = false, error = 'Save that cracker first.' } end
    if not Bridge.addItem(src, c.item, 5) then
        return { ok = false, error = ('Couldn\'t add %s. Is the item installed, and do you have room?'):format(c.item) }
    end
    return { ok = true }
end

-- Removed crackers are kept for their owner to /crackerclaim.
local function returnPlaced(p)
    if p.pull or not Crackers.removePlaced(p) then return end
    if p.owner and not p.only then DB.addOwed(p.owner, 'item', p.cracker.item, 1) end
end

H.removePlaced = function(_, p)
    local placed = type(p) == 'table' and type(p.id) == 'string' and Crackers.placed[p.id]
    if not placed then return { ok = false, error = 'It\'s already gone.' } end
    returnPlaced(placed)
    return { ok = true, value = live() }
end

H.removeAll = function()
    local list = {}
    for _, p in pairs(Crackers.placed) do list[#list + 1] = p end
    for _, p in ipairs(list) do returnPlaced(p) end
    return { ok = true, value = live() }
end
