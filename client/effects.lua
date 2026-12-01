-- The bang and everything that comes out with it: sounds, flash, sparks, paper confetti and the little toy.
Effects = {}

local sin, cos, random, pi = math.sin, math.cos, math.random, math.pi

local COLOURS = {
    red   = { { 200, 25, 40 }, { 224, 172, 58 }, { 240, 238, 230 } },
    green = { { 30, 130, 65 }, { 196, 17, 31 }, { 232, 194, 46 } },
    blue  = { { 40, 90, 190 }, { 225, 235, 245 }, { 200, 208, 220 } },
    candy = { { 205, 20, 35 }, { 245, 243, 238 }, { 230, 90, 110 } },
    gold  = { { 224, 172, 58 }, { 245, 222, 150 }, { 190, 135, 35 } },
    snow  = { { 250, 252, 255 }, { 228, 236, 246 }, { 240, 245, 252 } },
    cream = { { 240, 230, 210 }, { 30, 120, 60 }, { 196, 17, 31 } },
}

-- ---------- sound ----------

-- Played by the UI: quieter with distance, panned by where it is from the camera.
function Effects.sound(name, pos, gain)
    local cam = GetGameplayCamCoord()
    local d = #(cam - pos)
    if d > Config.SoundDistance then return end
    local v = (1.0 - d / Config.SoundDistance) ^ 2 * Config.Volume * (gain or 1.0)
    local yaw = math.rad(GetGameplayCamRot(2).z)
    local to = World.norm(pos - cam)
    Nui.send('sound', { name = name, volume = v, pan = Utils.clamp(to.x * cos(yaw) + to.y * sin(yaw), -1.0, 1.0) * 0.7 })
end

function Effects.strain(id, pos, tension)
    if not pos then return Nui.send('strain', { id = id, volume = 0 }) end
    local d = #(GetGameplayCamCoord() - pos)
    local v = d < 14.0 and (1.0 - d / 14.0) ^ 2 * Config.Volume * (0.25 + 0.75 * tension) or 0.001
    Nui.send('strain', { id = id, volume = v, rate = 0.9 + 0.45 * tension })
end

RegisterNetEvent(GetCurrentResourceName() .. ':client:sound', function(name, pos)
    if source == 65535 and (name == 'place' or name == 'grab') then Effects.sound(name, vector3(pos.x, pos.y, pos.z), 0.8) end
end)

-- ---------- particles ----------

local function ptfx(dict, name, pos, scale)
    RequestNamedPtfxAsset(dict)
    local stop = GetGameTimer() + 1500
    while not HasNamedPtfxAssetLoaded(dict) and GetGameTimer() < stop do Wait(0) end
    if not HasNamedPtfxAssetLoaded(dict) then return end
    UseParticleFxAsset(dict)
    StartParticleFxNonLoopedAtCoord(name, pos.x, pos.y, pos.z, 0.0, 0.0, 0.0, scale, false, false, false)
    RemoveNamedPtfxAsset(dict)
end
Effects.ptfx = ptfx

local function flash(pos)
    CreateThread(function()
        local stop = GetGameTimer() + 110
        while GetGameTimer() < stop do
            local k = (stop - GetGameTimer()) / 110
            DrawLightWithRange(pos.x, pos.y, pos.z, 255, 190, 110, 2.6, 5.0 * k)
            Wait(0)
        end
    end)
end

-- ---------- confetti ----------

-- What's under a point, so paper and toys land on the table instead of falling through it.
local function floorUnder(pos)
    local h = StartExpensiveSynchronousShapeTestLosProbe(pos.x, pos.y, pos.z, pos.x, pos.y, pos.z - 2.5, 1 | 16, 0, 7)
    local _, hit, at = GetShapeTestResult(h)
    return hit == 1 and at.z or pos.z - 1.1
end

local active = 0

function Effects.confetti(pos, design, count)
    if active >= 4 or count <= 0 or #(GetGameplayCamCoord() - pos) > 35.0 then return end
    active = active + 1
    CreateThread(function()
        local colours, floor, bits = COLOURS[design] or COLOURS.red, floorUnder(pos) + 0.012, {}
        for i = 1, count do
            local a, up, speed = random() * 2 * pi, random(), 0.5 + random() * 2.4
            bits[i] = {
                x = pos.x, y = pos.y, z = pos.z, vx = cos(a) * speed * (1.0 - up * 0.6), vy = sin(a) * speed * (1.0 - up * 0.6), vz = 0.6 + up * 3.4,
                a = random() * 2 * pi, b = random() * 2 * pi, wa = (random() - 0.5) * 18, wb = (random() - 0.5) * 14,
                w = 0.006 + random() * 0.007, l = 0.010 + random() * 0.016, c = colours[random(#colours)], land = floor + random() * 0.004,
            }
        end
        local start, last = GetGameTimer(), GetGameTimer()
        while true do
            local now = GetGameTimer()
            local dt, age = math.min(0.05, (now - last) / 1000), now - start
            last = now
            if age > Config.Confetti.life then break end
            local alpha = math.floor(255 * math.min(1.0, (Config.Confetti.life - age) / 900))
            for i = 1, count do
                local p = bits[i]
                if p.z > p.land then
                    local drag = 1.0 - 2.6 * dt
                    p.vx, p.vy = p.vx * drag, p.vy * drag
                    p.vz = math.max(p.vz - 6.5 * dt, p.vz > 0 and -10.0 or -0.85)           -- paper floats down slowly
                    p.x = p.x + (p.vx + sin(p.a) * 0.18) * dt
                    p.y = p.y + (p.vy + cos(p.b) * 0.18) * dt
                    p.z = p.z + p.vz * dt
                    p.a, p.b = p.a + p.wa * dt, p.b + p.wb * dt
                    if p.z <= p.land then p.z, p.b, p.flat = p.land, 0.0, true end
                end
                local ca, sa = cos(p.a), sin(p.a)
                local cb, sb = cos(p.b), sin(p.b)
                local ux, uy = ca * p.l, sa * p.l
                local vx, vy, vz = -sa * cb * p.w, ca * cb * p.w, sb * p.w
                local x1, y1, z1 = p.x - ux - vx, p.y - uy - vy, p.z - vz
                local x2, y2, z2 = p.x + ux - vx, p.y + uy - vy, p.z - vz
                local x3, y3, z3 = p.x + ux + vx, p.y + uy + vy, p.z + vz
                local x4, y4, z4 = p.x - ux + vx, p.y - uy + vy, p.z + vz
                local r, g, b = p.c[1], p.c[2], p.c[3]
                DrawPoly(x1, y1, z1, x2, y2, z2, x3, y3, z3, r, g, b, alpha)
                DrawPoly(x1, y1, z1, x3, y3, z3, x4, y4, z4, r, g, b, alpha)
                if not p.flat then          -- the other side, darker. Pieces lying down only need their top
                    r, g, b = math.floor(r * 0.7), math.floor(g * 0.7), math.floor(b * 0.7)
                    DrawPoly(x3, y3, z3, x2, y2, z2, x1, y1, z1, r, g, b, alpha)
                    DrawPoly(x4, y4, z4, x3, y3, z3, x1, y1, z1, r, g, b, alpha)
                end
            end
            Wait(0)
        end
        active = active - 1
    end)
end

-- ---------- the toy ----------

-- Pops out of the cracker towards `dir`, bounces once and lies there for a while.
function Effects.toy(prop, pos, dir)
    if not Props.isGift[prop] or #(GetGameplayCamCoord() - pos) > 30.0 then return end
    CreateThread(function()
        local e = World.spawn('bcc_gift_' .. prop, pos)
        if not e then return end
        local floor = floorUnder(pos) + 0.002
        local p, v = pos, vector3(dir.x * 0.5 + (random() - 0.5) * 0.7, dir.y * 0.5 + (random() - 0.5) * 0.7, 2.4 + random() * 0.6)
        local yaw, tilt, bounced, start, last = random() * 360, 0.0, false, GetGameTimer(), GetGameTimer()
        while GetGameTimer() - start < 3500 do
            local now = GetGameTimer()
            local dt = math.min(0.05, (now - last) / 1000)
            last = now
            v = v - vector3(0.0, 0.0, 9.8 * dt)
            p = p + v * dt
            yaw, tilt = yaw + 260 * dt, tilt + 520 * dt
            if p.z <= floor then
                p = vector3(p.x, p.y, floor)
                if bounced then break end
                bounced = true
                v = vector3(v.x * 0.35, v.y * 0.35, 1.0)
            end
            SetEntityCoordsNoOffset(e, p.x, p.y, p.z, false, false, false)
            SetEntityRotation(e, tilt % 360, 0.0, yaw % 360, 2, true)
            Wait(0)
        end
        SetEntityRotation(e, 0.0, 0.0, yaw % 360, 2, true)
        Wait(9000)
        World.delete(e)
    end)
end

-- ---------- the bang ----------

function Effects.bang(pos, design, data)
    Effects.sound('snap' .. (data.seed % 3 + 1), pos)
    flash(pos)
    if data.dud then SetTimeout(350, function() Effects.sound('dud', pos) end) end
    Effects.confetti(pos, design, data.jackpot and Config.Confetti.pieces * 2 or data.confetti and Config.Confetti.pieces or math.floor(Config.Confetti.pieces * 0.2))
    if Config.Confetti.ptfx then
        CreateThread(function()
            ptfx('core', 'ent_dst_elec_fire_sp', pos, 0.35)
            if data.confetti then ptfx('scr_xs_celebration', 'scr_xs_confetti_burst', pos, data.jackpot and 0.55 or 0.25) end
        end)
    end
    if data.confetti then SetTimeout(700, function() Effects.sound('blower', pos, 0.7) end) end
    if data.jackpot then SetTimeout(450, function() Effects.sound('jackpot', pos) end) end
end
