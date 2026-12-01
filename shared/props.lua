-- Model names and the measurements the scripts use. These match the models in stream/: change one, change the other.
Props = {
    designs = { 'red', 'green', 'blue', 'candy', 'gold', 'cream' },
    crowns = { 'red', 'green', 'blue', 'purple', 'orange', 'yellow' },
    gifts = { 'comb', 'top', 'dice', 'cards', 'yoyo', 'ring', 'whistle', 'gift' },

    grip = 0.34,                            -- a cracker's origin is one grip, the other is this far along +X
    rest = 0.044,                           -- height of the centre line above what it lies on
    hand = 28422,                           -- PH_R_Hand
    handOffset = vector3(0.0130, -0.0258, -0.0336),   -- origin of a held cracker in hand space
    handAngle = 56.0,                       -- it crosses the palm: turned this far from the fingers towards the thumb
    stand = 1.06,                           -- distance between two players pulling
    winMs = 2700, loseMs = 2250,            -- how long the winner and the loser react before they're let go
    -- every clip in stream/bcc_anims.ycd
    clips = { 'offer', 'table', 'tug_a', 'tug_b', 'tug_a_far', 'tug_b_far', 'win', 'lose', 'crown', 'advent' },
    tugMs = 2400,                           -- length of the tug loop
}

local function set(list)
    local out = {}
    for _, v in ipairs(list) do out[v] = true end
    return out
end
Props.isDesign, Props.isCrown, Props.isGift = set(Props.designs), set(Props.crowns), set(Props.gifts)

function Props.whole(design) return 'bcc_' .. design end
function Props.half(design, won) return ('bcc_%s_%s'):format(design, won and 'w' or 'l') end
