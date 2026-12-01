-- NUI glue: messages to the UI, the admin panel and admin calls proxied to the server.
Nui = { admin = false }

-- What this client is up to. settings: what the server told it, held: the cracker in my hand, grab: the end I'm holding, pull: the pull I'm in.
Session = { settings = { reach = 1.7, allowPlacing = true, pickup = 'owner' } }

-- Nothing of ours is open or under way, and the player could start something.
function Session.free()
    local ped = PlayerPedId()
    return not (TreeView.open or SnowView.rolling or SnowView.dressing or SnowView.lifting or AdventView.open or Session.pull or Session.grab or Hold.placing or Nui.admin)
        and not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) and not Bridge.isBlocked()
end

local RES = GetCurrentResourceName()

function Nui.send(action, data)
    SendNUIMessage({ action = action, data = data })
end

local imagesAt

-- Sent before anything that shows items. Inventories can restart with new ones, so it's looked up again now and then.
function Nui.images()
    if imagesAt and GetGameTimer() - imagesAt < 300000 then return end
    imagesAt = GetGameTimer()
    -- on its own thread: some inventories have to ask the server, and nothing should wait for pictures
    CreateThread(function() Nui.send('images', Bridge.itemImages()) end)
end

-- Key bar along the bottom. keys = { { 'E', 'Put it here' }, ... }, nil hides it.
local lastBar
function Nui.bar(title, keys, level)
    local id = title and (title .. json.encode(keys) .. (level or '')) or nil
    if id == lastBar then return end
    lastBar = id
    Nui.send('bar', title and { title = title, keys = keys, level = level or 'ok' } or nil)
end

-- Server callback. Never throws: a timeout or an error comes back as a failed result.
function Nui.call(name, payload)
    local ok, res = pcall(lib.callback.await, ('%s:%s'):format(RES, name), false, payload)
    if ok and type(res) == 'table' then return res end
    Utils.warn(('%s: %s'):format(name, tostring(res)))
    return { ok = false, error = Config.Text.failed }
end

-- For actions: shows the error, returns the result when it worked.
function Nui.act(name, payload)
    local res = Nui.call(name, payload)
    if res.ok then return res end
    if res.error then Bridge.notify(res.error, 'error') end
end

RegisterNUICallback('call', function(data, cb)
    local name = type(data) == 'table' and data.name
    if not Nui.admin or type(name) ~= 'string' or not name:match('^admin:%w+$') then
        return cb({ ok = false, error = 'Not allowed.' })
    end
    cb(Nui.call(name, data.args))
end)

local function setAdmin(open)
    if Nui.admin == open then return end
    Nui.admin = open
    if open then Nui.images() end
    -- the calendar may have opened from the panel: the mouse is its now
    local mouse = open or AdventView.open ~= nil or SnowView.dressing
    SetNuiFocus(mouse, mouse)
    Nui.send('admin', { open = open })
end

-- Steps the panel aside without closing it (it keeps its page and tab), so the admin can aim at the world.
function Nui.hideAdmin(hidden)
    if not Nui.admin then return end
    SetNuiFocus(not hidden, not hidden)
    Nui.send('adminHide', { hidden = hidden })
end

RegisterNetEvent(RES .. ':client:openAdmin', function()
    if source == 65535 then setAdmin(true) end
end)

RegisterNUICallback('admin:close', function(_, cb)
    setAdmin(false)
    cb({ ok = true })
end)

RegisterNUICallback('admin:teleport', function(data, cb)
    data = type(data) == 'table' and data or {}
    local x, y, z = Utils.finite(data.x), Utils.finite(data.y), Utils.finite(data.z)
    if Nui.admin and x and y and z then SetEntityCoords(PlayerPedId(), x + 0.8, y, z, false, false, false, false) end
    cb({})
end)
