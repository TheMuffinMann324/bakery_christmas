-- Model names and the measurements the scripts use. These match the models in stream/: change one, change the other.
Props = {
    designs = { 'red', 'green', 'blue', 'candy', 'gold', 'cream' },
    crowns = { 'red', 'green', 'blue', 'purple', 'orange', 'yellow' },
    gifts = { 'comb', 'top', 'dice', 'cards', 'yoyo', 'ring', 'whistle', 'gift' },

    grip = 0.34,                            -- a cracker's origin is one grip, the other is this far along +X
    rest = 0.044,                           -- height of the centre line above what it lies on
    hand = 28422,                           -- PH_R_Hand
    handOffset = vector3(0.02, 0.0, -0.02), -- origin of a held cracker in hand space (it points along the fingers)
    stand = 1.18,                           -- distance between two players pulling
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
