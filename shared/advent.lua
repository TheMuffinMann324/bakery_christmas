-- Where everything on the calendar is. These match the models in stream/ and the 'advent' clip: change one, change the other.
-- Board space: x right, y away from whoever holds it, z up, the origin in the middle of the front.
AdventProps = {
    board = 'bad_board', full = 'bad_full',
    tilt = 42.0,                                    -- leaning back, in degrees
    at = vector3(0.0, 0.46, 0.245),                 -- the board, from the ped
    eye = vector3(0.0, 0.045, 0.655),               -- the close-up camera, from the ped
    fov = 54.0, nearClip = 0.31,                    -- the near clip cuts the ped's own head out of the way
    glide = 900,                                    -- ms from the normal camera to the close-up
    lean = 0.22,                                    -- how far it leans in on a door being opened (0 = not at all)
    bone = 24818,                                   -- SKEL_Spine3: what other players see it attached to
    offset = vector3(-0.0261, 0.4797, 0.0), rot = vector3(0.0, 90.0, 38.29),
    chocDepth = 0.0115,
    swing = 128.0, rest = 78.0,                     -- a door opening, and where it stays
    peek = 9.0, today = 3.5,                        -- under the cursor, and the one waiting to be opened (degrees)

    -- [day] = { left edge, middle, width, height }
    doors = {
        { -0.097, 0.055, 0.060, 0.070 }, { 0.037, -0.022, 0.060, 0.070 }, { -0.030, 0.132, 0.060, 0.070 }, { -0.164, -0.099, 0.060, 0.070 },
        { 0.104, 0.055, 0.060, 0.070 }, { 0.037, -0.176, 0.060, 0.070 }, { -0.164, 0.132, 0.060, 0.070 }, { -0.030, -0.099, 0.060, 0.070 },
        { 0.037, 0.055, 0.060, 0.070 }, { 0.104, -0.099, 0.060, 0.070 }, { 0.037, 0.132, 0.060, 0.070 }, { -0.097, -0.022, 0.060, 0.070 },
        { 0.037, -0.099, 0.060, 0.070 }, { -0.164, 0.055, 0.060, 0.070 }, { 0.104, -0.176, 0.060, 0.070 }, { -0.030, -0.022, 0.060, 0.070 },
        { 0.104, -0.022, 0.060, 0.070 }, { -0.097, 0.132, 0.060, 0.070 }, { -0.164, -0.176, 0.060, 0.070 }, { -0.164, -0.022, 0.060, 0.070 },
        { 0.104, 0.132, 0.060, 0.070 }, { -0.030, 0.055, 0.060, 0.070 }, { -0.097, -0.099, 0.060, 0.070 }, { -0.097, -0.176, 0.127, 0.070 },
    },
}

-- The door at a point on the front, or nil.
function AdventProps.hit(x, z)
    for day, d in ipairs(AdventProps.doors) do
        if x >= d[1] and x <= d[1] + d[3] and math.abs(z - d[2]) <= d[4] / 2 then return day end
    end
end

-- The door to point a player at: today's, or the earliest they can still open.
function AdventProps.next(view)
    if view.states[view.day] == 'ready' then return view.day end
    for day = 1, 24 do
        if view.states[day] == 'ready' then return day end
    end
end
