-- The calendar up close. The player holds it up, the camera glides over to it, the door to open glows, and the mouse
-- (driven by the UI, which covers the screen) points at doors on the real model. Clicking one tears it open.
AdventView = { open = nil }

local RES = GetCurrentResourceName()
local P = AdventProps
local sin, cos, rad, deg, tan, abs = math.sin, math.cos, math.rad, math.deg, math.tan, math.abs
local S             -- the calendar being held up

local ease = Utils.ease
local function dot(a, b) return a.x * b.x + a.y * b.y + a.z * b.z end

-- ---------- the board ----------

-- Board space to the world.
local function world(x, y, z)
    return S.pos + S.x * x + S.y * y + S.z * z
end

local function middle(day)
    local d = P.doors[day]
    return d[1] + d[3] / 2, d[2]
end

local function setDoor(day, angle)
    if S.angle[day] == angle then return end
    S.angle[day] = angle
    local d, e = P.doors[day], S.leaves[day]
    if not e then return end
    AttachEntityToEntity(e, S.board, 0, d[1] + 0.0004, 0.0, d[2], 0.0, 0.0, -angle, false, false, false, false, 2, true)
end

local function build()
    local ped = PlayerPedId()
    local h = GetEntityHeading(ped)
    local a, p = rad(h), rad(-P.tilt)
    S.pos = GetOffsetFromEntityInWorldCoords(ped, P.at.x, P.at.y, P.at.z)
    S.x = vector3(cos(a), sin(a), 0.0)
    S.y = vector3(-sin(a) * cos(p), cos(a) * cos(p), sin(p))
    S.z = vector3(sin(a) * sin(p), -cos(a) * sin(p), cos(p))
    S.board = World.spawn(P.board, S.pos)
    if not S.board then return false end
    SetEntityCoordsNoOffset(S.board, S.pos.x, S.pos.y, S.pos.z, false, false, false)
    SetEntityRotation(S.board, -P.tilt, 0.0, h, 2, true)
    for day = 1, 24 do
        if S.closing then return false end
        S.leaves[day] = World.spawn('bad_door_' .. day, S.pos)
        local opened = S.view.states[day] == 'opened'
        setDoor(day, opened and P.rest or 0.0)
        if not opened then
            local x, z = middle(day)
            local e = World.spawn('bad_choc_' .. ((day - 1) % 6 + 1), S.pos)
            if e then AttachEntityToEntity(e, S.board, 0, x, P.chocDepth, z, 0.0, 0.0, 0.0, false, false, false, false, 2, true) end
            S.chocs[day] = e
        end
    end
    return true
end

-- ---------- camera ----------

local function aim(from, to)
    local d = World.norm(to - from)
    return vector3(deg(math.asin(d.z)), 0.0, deg(math.atan(-d.x, d.y)))
end

-- Where the camera should be: over the calendar, leaning in on S.focus while a door opens.
local function shot()
    local x, z = 0.0, 0.0
    local k = S.leanK
    if S.focus then x, z = middle(S.focus) end
    local look = world(x * k, 0.0, z * k)
    local eye = S.eye + (world(x, 0.0, z) - S.eye) * (P.lean * k)
    return eye, aim(eye, look)
end

-- The ray under the cursor, from the camera as it is now.
local function cursorRay()
    local pos, rot = GetCamCoord(S.cam), GetCamRot(S.cam, 2)
    local p, y = rad(rot.x), rad(rot.z)
    local fwd = vector3(-sin(y) * cos(p), cos(y) * cos(p), sin(p))
    local right = vector3(cos(y), sin(y), 0.0)
    local up = vector3(sin(y) * sin(p), -cos(y) * sin(p), cos(p))
    local h = tan(rad(GetCamFov(S.cam)) / 2)
    return pos, fwd + right * ((S.mx * 2 - 1) * h * GetAspectRatio(false)) + up * ((1 - S.my * 2) * h)
end

local function doorUnderCursor()
    if not S.mx then return nil end
    local o, d = cursorRay()
    local along = dot(d, S.y)
    if abs(along) < 0.0001 then return nil end
    local t = dot(S.pos - o, S.y) / along
    if t <= 0 then return nil end
    local hit = o + d * t - S.pos
    return P.hit(dot(hit, S.x), dot(hit, S.z))
end

-- ---------- highlight ----------

local function quad(x0, x1, z0, z1, y, r, g, b, a)
    local p, q, s, t = world(x0, y, z0), world(x1, y, z0), world(x1, y, z1), world(x0, y, z1)
    DrawPoly(p.x, p.y, p.z, q.x, q.y, q.z, s.x, s.y, s.z, r, g, b, a)
    DrawPoly(p.x, p.y, p.z, s.x, s.y, s.z, t.x, t.y, t.z, r, g, b, a)
end

-- A frame round a door, in front of everything on the board.
local function frame(day, w, r, g, b, a)
    local d = P.doors[day]
    local x0, x1, z0, z1, y = d[1], d[1] + d[3], d[2] - d[4] / 2, d[2] + d[4] / 2, -0.0035
    quad(x0 - w, x1 + w, z1, z1 + w, y, r, g, b, a)
    quad(x0 - w, x1 + w, z0 - w, z0, y, r, g, b, a)
    quad(x0 - w, x0, z0, z1, y, r, g, b, a)
    quad(x1, x1 + w, z0, z1, y, r, g, b, a)
end

local function highlight(now)
    local day = S.next
    if day and not S.busy then
        local k = 0.5 + 0.5 * sin(now * 0.0042)
        frame(day, 0.0022, 255, 214, 110, math.floor(150 + 105 * k))
        frame(day, 0.0050 + 0.0022 * k, 255, 190, 80, math.floor(40 + 60 * k))
        local x, z = middle(day)
        local l = world(x, -0.05, z)
        DrawLightWithRange(l.x, l.y, l.z, 255, 200, 110, 0.14, 1.5 + 2.5 * k)
    end
    if S.hover and S.hover ~= day and not S.busy and S.view.states[S.hover] ~= 'opened' then
        local ready = S.view.states[S.hover] == 'ready'
        frame(S.hover, 0.0016, ready and 255 or 190, ready and 255 or 190, ready and 255 or 200, ready and 220 or 90)
    end
end

-- ---------- opening a door ----------

local function popChocolate(day)
    local e = S.chocs[day]
    if not e then return end
    S.chocs[day] = nil
    local s = S
    CreateThread(function()
        local x, z = middle(day)
        local from, to = world(x, P.chocDepth, z), S.eye + (world(x, 0.0, z) - S.eye) * 0.42 - S.z * 0.03
        local h = GetEntityHeading(s.board)
        DetachEntity(e, false, false)
        local start = GetGameTimer()
        while S == s do
            local t = (GetGameTimer() - start) / 1150
            if t >= 1.0 then break end
            local k = ease(math.min(1.0, t * 1.25))
            local at = from + (to - from) * k
            SetEntityCoordsNoOffset(e, at.x, at.y, at.z + sin(k * math.pi) * 0.02, false, false, false)
            SetEntityRotation(e, -P.tilt, 0.0, h + 360.0 * ease(t), 2, true)
            if t > 0.75 then SetEntityAlpha(e, math.floor(255 * (1.0 - t) / 0.25), false) end
            Wait(0)
        end
        World.delete(e)
    end)
end

local function sound(name, gain)
    if S then Effects.sound(name, S.pos, gain) end
end

local function refreshView(view)
    S.view = view
    S.next = P.next(view)
    Nui.send('adventView', view)
end

-- Runs fn(0-1) every frame for ms. Stops when the calendar is put away.
local function animate(ms, fn)
    local s, start = S, GetGameTimer()
    while S == s and not s.closing do
        local t = math.min(1.0, (GetGameTimer() - start) / ms)
        fn(t)
        if t >= 1.0 then return true end
        Wait(0)
    end
    return false
end

local function openDoor(day)
    local s = S
    s.busy = true
    local res = Nui.call('adventDoor', { day = day })
    if S ~= s or s.closing then return end
    if not res.ok then
        s.busy = false
        sound('doorlocked', 0.8)
        Nui.send('adventHint', { text = res.error or Config.Text.failed, bad = true })
        return
    end
    s.focus = day
    local from = s.angle[day] or 0.0
    sound('door', 1.0)
    if not animate(650, function(t)
        s.leanK = ease(math.min(1.0, t * 1.6))
        -- sticks a little, then swings
        setDoor(day, from + (P.swing - from) * (t < 0.25 and t * 0.35 or 0.0875 + 0.9125 * ease((t - 0.25) / 0.75)))
    end) then return end
    popChocolate(day)
    sound(res.bonus and 'jackpot' or 'doorprize', 0.8)
    local x, z = middle(day)
    if day == 24 or res.bonus then Effects.confetti(world(x, -0.08, z), 'red', res.bonus and 140 or 80) end
    Nui.send('adventPrize', { day = day, prizes = res.prizes, bonus = res.bonus, note = res.note })
    if not animate(900, function(t) setDoor(day, P.swing + (P.rest - P.swing) * ease(t)) end) then return end
    refreshView(res.view)
    if not animate(700, function(t) s.leanK = 1.0 - ease(t) end) then return end
    s.focus, s.busy = nil, false
end

local function click()
    if not S or S.busy or not S.ready then return end
    local day = doorUnderCursor()       -- where the cursor is now, not on the last frame
    if not day then return end
    local state = S.view.states[day]
    if state == 'ready' then
        CreateThread(function() openDoor(day) end)
    elseif state ~= 'opened' then
        sound('doorlocked', 0.8)
        -- it rattles
        S.shake = { day = day, at = GetGameTimer() }
    end
end

-- ---------- open and close ----------

local function put(s)
    if S ~= s then return end
    s.closing = true
    S, AdventView.open = nil, nil
    SetNuiFocus(false, false)
    Nui.send('advent', nil)
    if s.cam then
        RenderScriptCams(false, true, 600, true, false)
        DestroyCam(s.cam, false)
    end
    -- the ped that was posed: it may have changed since
    local ped = s.ped or PlayerPedId()
    World.hold(ped, 'advent', false)
    FreezeEntityPosition(ped, false)
    World.delete(s.board)
    for day = 1, 24 do
        World.delete(s.leaves[day])
        World.delete(s.chocs[day])
    end
    World.hide[GetPlayerServerId(PlayerId())] = nil
end

local function putAway()
    local s = S
    if not s or s.closing then return end
    put(s)
    -- refused while a door is still being handled: keep asking, or the server thinks it's still held up
    CreateThread(function()
        for _ = 1, 10 do
            if Nui.call('adventClose').ok then return end
            Wait(400)
        end
    end)
end

local function frameUpdate(now)
    local hover = not S.busy and doorUnderCursor() or nil
    if hover ~= S.hover then
        S.hover = hover
        if hover and S.view.states[hover] ~= 'opened' then sound('doorhover', 0.5) end
        Nui.send('adventHover', { day = hover, state = hover and S.view.states[hover] })
    end
    for day = 1, 24 do
        if day ~= S.focus then
            local state = S.view.states[day]
            local want = state == 'opened' and P.rest or 0.0
            if state == 'ready' and not S.busy then
                if day == hover then
                    want = P.peek
                elseif day == S.next then
                    want = P.today * (0.5 + 0.5 * sin(now * 0.0042))
                end
            end
            if S.shake and S.shake.day == day then
                local t = (now - S.shake.at) / 320
                if t >= 1.0 then S.shake = nil else want = abs(sin(t * math.pi * 4)) * 1.8 * (1.0 - t) end
            end
            local have = S.angle[day] or 0.0
            local step = (want - have) * math.min(1.0, GetFrameTime() * 14.0)
            setDoor(day, abs(want - have) < 0.05 and want or have + step)
        end
    end
end

RegisterNetEvent(RES .. ':client:advent', function(view)
    if source ~= 65535 or S or type(view) ~= 'table' then return end
    local s = { view = view, leaves = {}, chocs = {}, angle = {}, leanK = 0.0, next = P.next(view) }
    S, AdventView.open = s, s
    local ok, err = pcall(function()
        local ped = PlayerPedId()
        Session.held = nil
        World.hide[GetPlayerServerId(PlayerId())] = true        -- I get the real one, everyone else the one on my state
        World.disarm(ped)
        if S ~= s then return end
        World.hold(ped, 'advent', true)
        s.ped = ped
        FreezeEntityPosition(ped, true)
        Effects.sound('rustle', GetEntityCoords(ped), 0.6)
        Wait(350)
        if S ~= s then return end
        if not build() then return putAway() end
        s.eye = GetOffsetFromEntityInWorldCoords(ped, P.eye.x, P.eye.y, P.eye.z)

        -- glide over from wherever the player was looking
        local fromPos, fromRot, fromFov = GetGameplayCamCoord(), GetGameplayCamRot(2), GetGameplayCamFov()
        local toPos, toRot = shot()
        local yaw = (toRot.z - fromRot.z + 540.0) % 360.0 - 180.0
        s.cam = CreateCam('DEFAULT_SCRIPTED_CAMERA', true)
        SetCamNearClip(s.cam, 0.05)
        SetCamCoord(s.cam, fromPos.x, fromPos.y, fromPos.z)
        SetCamRot(s.cam, fromRot.x, 0.0, fromRot.z, 2)
        SetCamFov(s.cam, fromFov)
        RenderScriptCams(true, false, 0, true, false)
        SetNuiFocus(true, true)
        Nui.bar()
        Nui.images()
        Nui.send('advent', view)

        local start = GetGameTimer()
        while S == s and not s.closing do
            local now = GetGameTimer()
            HideHudAndRadarThisFrame()
            DisableAllControlActions(0)
            local p = PlayerPedId()
            if IsEntityDead(p) or IsPedRagdoll(p) or IsPedInAnyVehicle(p, true) or Bridge.isBlocked() then return putAway() end
            -- something else took the body over (an emote, another script): take it back
            if not World.playing(p, 'advent') and now - (s.held or now) > 600 then
                s.held = now
                World.hold(p, 'advent', true)
                FreezeEntityPosition(p, true)
                s.ped = p
            end
            s.held = s.held or now
            local pos, rot = shot()
            local t = (now - start) / P.glide
            if t < 1.0 then
                local k = ease(t)
                SetCamCoord(s.cam, fromPos.x + (pos.x - fromPos.x) * k, fromPos.y + (pos.y - fromPos.y) * k, fromPos.z + (pos.z - fromPos.z) * k)
                SetCamRot(s.cam, fromRot.x + (rot.x - fromRot.x) * k, 0.0, fromRot.z + yaw * k, 2)
                SetCamFov(s.cam, fromFov + (P.fov - fromFov) * k)
                -- the head only needs cutting away once the camera is nearly where it is
                if t > 0.6 then SetCamNearClip(s.cam, P.nearClip) end
            else
                s.ready = true
                SetCamNearClip(s.cam, P.nearClip * (1.0 - P.lean * s.leanK))
                SetCamCoord(s.cam, pos.x, pos.y, pos.z)
                SetCamRot(s.cam, rot.x, 0.0, rot.z, 2)
                SetCamFov(s.cam, P.fov)
                frameUpdate(now)
                highlight(now)
            end
            -- so it can be read at night
            local l = world(0.0, -0.35, 0.22)
            DrawLightWithRange(l.x, l.y, l.z, 255, 236, 214, 0.9, 1.6)
            Wait(0)
        end
    end)
    if not ok then print('^1[bakery_christmas] advent calendar failed: ' .. tostring(err) .. '^7') end
    if S == s then putAway() end
end)

RegisterNetEvent(RES .. ':client:adventClose', function()
    if source == 65535 and S then put(S) end
end)

RegisterNUICallback('advent:cursor', function(d, cb)
    d = type(d) == 'table' and d or {}
    local x, y = Utils.finite(d.x), Utils.finite(d.y)
    if S then S.mx, S.my = x and y and x, y end
    cb({})
end)

RegisterNUICallback('advent:click', function(_, cb)
    click()
    cb({})
end)

RegisterNUICallback('advent:close', function(_, cb)
    putAway()
    cb({})
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= RES or not S then return end
    SetNuiFocus(false, false)
    RenderScriptCams(false, false, 0, true, false)
    World.hold(S.ped or PlayerPedId(), 'advent', false)
    FreezeEntityPosition(PlayerPedId(), false)
end)
