-- The community tree, built locally from GlobalState.bctTree (only the server can write it): the tree, the stages it
-- has reached, the baubles on it and the chalkboard, which shows the leaderboard through a DUI. Plus its target options,
-- the giving window and the celebrations when a goal is reached.
TreeView = { open = false }

local RES = GetCurrentResourceName()
local T, C = Config.Text, Config.Tree
local state = GlobalState.bctTree

AddStateBagChangeHandler('bctTree', 'global', function(_, _, value) state = value end)

local function spotOf(v)
    if type(v) ~= 'table' then return nil end
    local x, y, z, h = tonumber(v.x), tonumber(v.y), tonumber(v.z), tonumber(v.h)
    return x and y and z and h and { x = x, y = y, z = z, h = h } or nil
end

local function same(a, b) return a ~= nil and b ~= nil and a.x == b.x and a.y == b.y and a.z == b.z and a.h == b.h end
local function vec(a) return vector3(a.x, a.y, a.z) end
local function alive(e) return e ~= nil and DoesEntityExist(e) end

-- solid: something you bump into (the tree, its presents and the board); the rest is just looks
local function put(model, at, solid)
    local e = World.spawn(model, vec(at), nil, solid)
    if e then SetEntityHeading(e, at.h) end
    return e
end

-- ---------- the tree ----------

local tree = { parts = {}, baubles = {}, zones = {} }

local function keys(t)
    local out = {}
    for k in pairs(t) do out[#out + 1] = k end
    return out
end

local function clearZones()
    for _, z in ipairs(tree.zones) do Bridge.removeZone(z) end
    tree.zones = {}
end

local function clearTree()
    World.delete(tree.e)
    for _, p in ipairs(keys(tree.parts)) do World.delete(tree.parts[p]) end
    for _, slot in ipairs(keys(tree.baubles)) do World.delete(tree.baubles[slot].e) end
    clearZones()
    tree = { parts = {}, baubles = {}, zones = {} }
end

-- ---------- giving ----------

local function free()
    local ped = PlayerPedId()
    return not TreeView.open and not SnowView.rolling and not SnowView.dressing and not SnowView.lifting and not Nui.admin and not AdventView.open and not Session.pull and not Session.grab and not Hold.placing
        and not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) and not Bridge.isBlocked()
end

local function close()
    if not TreeView.open then return end
    TreeView.open = false
    SetNuiFocus(false, false)
    Nui.send('tree', nil)
end

local function open()
    local res = Nui.act('treeOpen')
    if not res or TreeView.open then return end
    TreeView.open = true
    Nui.images()
    SetNuiFocus(true, true)
    Nui.send('tree', res.view)
    -- walked away, died, ...
    CreateThread(function()
        while TreeView.open do
            local at = tree.at
            local ped = PlayerPedId()
            if not at or IsEntityDead(ped) or Utils.flatDist(GetEntityCoords(ped), vec(at)) > C.reach + 1.5 then close() end
            Wait(250)
        end
    end)
end

local function collect()
    local res = Nui.act('treeCollect')
    if res then Effects.sound('win', GetEntityCoords(PlayerPedId()), 0.7) end
end

RegisterNUICallback('tree:donate', function(d, cb)
    if not TreeView.open or type(d) ~= 'table' then return cb({ ok = false }) end
    local res = Nui.call('treeDonate', { id = d.id, units = d.units })
    if res.ok then Effects.sound('place', GetEntityCoords(PlayerPedId()), 0.6) end
    cb(res)
end)

RegisterNUICallback('tree:close', function(_, cb)
    close()
    cb({ ok = true })
end)

local function addZones(at)
    clearZones()
    local base = { coords = vector3(at.x, at.y, at.z + 1.3), heading = at.h, size = vector3(6.0, 6.0, 3.0), distance = 4.0 }
    local function zone(label, icon, can, fn)
        local z = Bridge.addZone({ coords = base.coords, heading = base.heading, size = base.size, distance = base.distance, label = label, icon = icon,
            canInteract = function() return type(state) == 'table' and state.on and free() and can() end,
            onSelect = fn })
        if z then tree.zones[#tree.zones + 1] = z end
    end
    zone(T.treeGive, 'fas fa-gift', function() return not state.e end, open)
    zone(T.treeCollect, 'fas fa-star', function() return (state.s or 0) > 0 end, collect)
end

-- ---------- the chalkboard ----------

local board = {}
local dui = {}

local function boardData(s)
    local goals = {}
    for i, g in ipairs(type(s.g) == 'table' and s.g or {}) do goals[i] = { label = g.l, points = g.p } end
    return { total = s.t, stage = s.s, ended = s.e, goals = goals, top = type(s.top) == 'table' and s.top or {} }
end

-- The page renders the leaderboard; its texture replaces the board's screen. Made once, the first time it's needed.
local function makeDui()
    dui.h = CreateDui(('nui://%s/web/dist/board.html'):format(RES), 1024, 1024)
    local txd = CreateRuntimeTxd('bct_board_dui')
    CreateRuntimeTextureFromDuiHandle(txd, 'screen', GetDuiHandle(dui.h))
    AddReplaceTexture(TreeProps.boardTxd, TreeProps.boardTexture, 'bct_board_dui', 'screen')
end

local function updateBoard(s, me)
    local at = type(s) == 'table' and s.on and spotOf(s.board) or nil
    local d = at and #(me - vec(at)) or math.huge
    if board.at and (not same(board.at, at) or d > 140.0) then
        World.delete(board.e)
        board = {}
    end
    if not at or d > 120.0 then return end
    board.at = at
    if not alive(board.e) then board.e = put(TreeProps.board, at, true) end
    if d > C.boardDistance then return end
    if not dui.h then makeDui() end
    -- again every few seconds too: the page may still have been loading
    if dui.last ~= s or GetGameTimer() - (dui.sent or 0) > 3000 then
        dui.last, dui.sent = s, GetGameTimer()
        SendDuiMessage(dui.h, json.encode({ action = 'board', data = boardData(s) }))
    end
end

-- ---------- keeping it built ----------

local function updateTree(s, me)
    local at = type(s) == 'table' and s.on and spotOf(s.tree) or nil
    local d = at and #(me - vec(at)) or math.huge
    if tree.at and (not same(tree.at, at) or d > C.distance + 20.0) then clearTree() end
    if not at or d > C.distance then return end
    if not tree.at then
        tree.at = at
        addZones(at)
    end
    if not alive(tree.e) then tree.e = put(TreeProps.tree, at, true) end
    -- everything the goals reached so far light up
    local goals, want = type(s.g) == 'table' and s.g or {}, {}
    for i = 1, math.min(tonumber(s.s) or 0, #goals) do
        if TreeProps.parts[goals[i].part] then want[goals[i].part] = true end
    end
    for part, model in pairs(TreeProps.parts) do
        if want[part] and not alive(tree.parts[part]) then
            tree.parts[part] = put(model, at, part == 'presents')
        elseif not want[part] and tree.parts[part] then
            World.delete(tree.parts[part])
            tree.parts[part] = nil
        end
    end
    local hang = {}
    if d < C.baubleDistance then
        for _, b in ipairs(type(s.b) == 'table' and s.b or {}) do
            if type(b) == 'table' and TreeProps.slots[b[1]] and TreeProps.isBauble[b[2]] then hang[b[1]] = b[2] end
        end
    end
    for _, slot in ipairs(keys(tree.baubles)) do
        local b = tree.baubles[slot]
        if hang[slot] ~= b.c or not alive(b.e) then
            World.delete(b.e)
            tree.baubles[slot] = nil
        end
    end
    for slot, colour in pairs(hang) do
        if not tree.baubles[slot] and same(tree.at, at) then
            local sl = TreeProps.slots[slot]
            local e = World.spawn(TreeProps.bauble(colour), TreeProps.world(at, sl[1], sl[2], sl[3]))
            if e then
                SetEntityHeading(e, (slot * 47.0) % 360.0)
                tree.baubles[slot] = { e = e, c = colour }
            end
        end
    end
end

CreateThread(function()
    while true do
        local s, me = state, GetEntityCoords(PlayerPedId())
        if TreeView.placing ~= 'tree' then updateTree(s, me) end
        if TreeView.placing ~= 'board' then updateBoard(s, me) end
        Wait(500)
    end
end)

-- ---------- moments ----------

-- My bauble went on the tree: reach out to it.
RegisterNetEvent(RES .. ':client:treeHang', function(pos)
    if source ~= 65535 or type(pos) ~= 'vector3' and type(pos) ~= 'table' then return end
    local ped, h = PlayerPedId(), C.hang
    local at = GetEntityCoords(ped)
    if not World.seated(ped) then TaskTurnPedToFaceCoord(ped, pos.x, pos.y, at.z, 600) end
    Wait(450)
    RequestAnimDict(h.dict)
    local stop = GetGameTimer() + 1500
    while not HasAnimDictLoaded(h.dict) and GetGameTimer() < stop do Wait(0) end
    if HasAnimDictLoaded(h.dict) then TaskPlayAnim(ped, h.dict, h.clip, 4.0, -4.0, h.ms, 48, 0.0, false, false, false) end
    Effects.sound('grab', vector3(pos.x, pos.y, pos.z), 0.7)
end)

-- A goal was reached. The last one gets fireworks.
RegisterNetEvent(RES .. ':client:treeStage', function(stage, final)
    if source ~= 65535 or not tree.at then return end
    local at = tree.at
    local top = TreeProps.world(at, 0.0, 0.0, TreeProps.height)
    if #(GetEntityCoords(PlayerPedId()) - top) > 150.0 then return end
    Effects.sound(final and 'jackpot' or 'win', vec(at), 1.0)
    CreateThread(function()
        for i = 1, final and 10 or 3 do
            local a = math.rad(i * 77)
            local p = top + vector3(math.cos(a) * 2.5, math.sin(a) * 2.5, 1.5 + (i % 3))
            Effects.ptfx('scr_indep_fireworks', i % 2 == 0 and 'scr_indep_firework_starburst' or 'scr_indep_firework_shotburst', p, final and 1.6 or 0.9)
            Wait(final and 450 or 600)
        end
    end)
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES then return end
    close()
    clearTree()
    World.delete(board.e)
    if dui.h then
        RemoveReplaceTexture(TreeProps.boardTxd, TreeProps.boardTexture)
        DestroyDui(dui.h)
    end
end)

-- ---------- admin: placing it, the same way as putting a cracker down ----------

local K = Config.Keys
local sin, cos, rad = math.sin, math.cos, math.rad
local up = vector3(0.0, 0.0, 1.0)
local PLACE = {
    tree = { model = TreeProps.tree, reach = 25.0, ground = 1.4, tilt = 0.9, height = TreeProps.height, wall = 1.2, label = 'tree' },
    board = { model = TreeProps.board, reach = 12.0, ground = 0.5, tilt = 0.93, height = 1.9, wall = 0.55, label = 'board' },
}

local function probe(a, b, ped)
    local _, hit, at, normal, entity = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(a.x, a.y, a.z, b.x, b.y, b.z, 1 | 2 | 16, ped, 7))
    if hit == 1 then return at, normal, entity end
end

local function aim(ped, reach)
    local c, r = GetGameplayCamCoord(), GetGameplayCamRot(2)
    local p, y = rad(r.x), rad(r.z)
    local f = vector3(-sin(y) * cos(p), cos(y) * cos(p), sin(p))
    return probe(c, c + f * (reach + #(c - GetEntityCoords(ped)) + 5.0), ped)
end

-- Level ground all round it, nothing in the way and open sky above. nil when it fits, else why not.
local function room(p, at, ped)
    for i = 0, 7 do
        local a = rad(i * 45.0)
        local q = at + vector3(cos(a), sin(a), 0.0) * p.ground
        local under = probe(q + up * 0.6, q - up * 0.6, ped)
        if not under or math.abs(under.z - at.z) > 0.35 then return "The ground isn't level there" end
        if probe(at + up * 1.0, at + up * 1.0 + vector3(cos(a), sin(a), 0.0) * p.wall, ped) then return "Something's in the way" end
    end
    if probe(at + up * 0.3, at + up * p.height, ped) then return 'Not enough room above' end
end

-- The thing being moved goes while the admin aims, so it's not in its own way. The update loop leaves it alone
-- meanwhile (TreeView.placing) and builds it again afterwards.
local function moving(what)
    if what == 'board' then
        World.delete(board.e)
        board.e = nil
        return
    end
    World.delete(tree.e)
    tree.e = nil
    for _, part in ipairs(keys(tree.parts)) do World.delete(tree.parts[part]) tree.parts[part] = nil end
    for _, slot in ipairs(keys(tree.baubles)) do World.delete(tree.baubles[slot].e) tree.baubles[slot] = nil end
end

-- Aims like putting a cracker down: look at the spot, scroll to turn, E to put it there. nil when backed out of.
local function pick(what)
    local p, ped = PLACE[what], PlayerPedId()
    local ghost = World.spawn(p.model, GetEntityCoords(ped), 160)
    if not ghost then return nil end
    moving(what)
    local turn, done = 0.0, nil
    Wait(0)
    while Nui.admin and not IsEntityDead(ped) do
        World.block(14, 15, 16, 17, 81, 82, 200, K.use.id, K.cancel.id)
        if IsDisabledControlJustPressed(0, 14) or IsDisabledControlJustPressed(0, 16) then turn = turn - 7.5 end
        if IsDisabledControlJustPressed(0, 15) or IsDisabledControlJustPressed(0, 17) then turn = turn + 7.5 end
        local at, normal, entity = aim(ped, p.reach)
        -- the board's screen faces -Y: the camera's heading turns it to face you
        local h = (GetGameplayCamRot(2).z + turn) % 360.0
        local why
        if not at then why = 'Aim at the ground'
        elseif #(at - GetEntityCoords(ped)) > p.reach then why = 'Too far away'
        elseif normal.z < p.tilt then why = 'Too steep'
        elseif entity ~= 0 and (IsEntityAPed(entity) or IsEntityAVehicle(entity)) then why = 'Not on that'
        else why = room(p, at, ped) end
        if at then
            SetEntityVisible(ghost, true, false)
            SetEntityCoordsNoOffset(ghost, at.x, at.y, at.z, false, false, false)
            SetEntityHeading(ghost, h)
            SetEntityAlpha(ghost, why and 90 or 200, false)
        else
            SetEntityVisible(ghost, false, false)
        end
        Nui.bar(why or ('Good spot for the ' .. p.label), { { K.use.label, 'Put it here' }, { 'Scroll', 'Turn' }, { K.cancel.label, 'Back' } }, why and 'bad' or 'ok')
        if IsDisabledControlJustPressed(0, K.cancel.id) or IsDisabledControlJustPressed(0, 200) then break end
        if not why and IsDisabledControlJustPressed(0, K.use.id) then
            done = { x = at.x, y = at.y, z = at.z, h = h }
            break
        end
        Wait(0)
    end
    World.delete(ghost)
    Nui.bar()
    return done
end

TreeView.placing = false

RegisterNUICallback('admin:treePick', function(d, cb)
    if not Nui.admin or TreeView.placing or type(d) ~= 'table' or not PLACE[d.what] then return cb({ ok = false }) end
    cb({ ok = true })
    TreeView.placing = d.what
    Nui.hideAdmin(true)
    local ok, at = pcall(pick, d.what)
    if not ok then print('^1[bakery_christmas] placing failed: ' .. tostring(at) .. '^7') at = nil end
    local res = { ok = false }
    if at then
        at.what = d.what
        res = Nui.call('admin:treePlace', at)
    end
    res.what, res.cancelled = d.what, not at
    TreeView.placing = false
    Nui.hideAdmin(false)
    Nui.send('treePlaced', res)
end)
