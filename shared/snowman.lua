-- The snowman's models and measurements. These match props_src/build_snow.py and build_snow_anims.py: change one, change the other.
SnowProps = {
    sizes = 30,                             -- bcs_ball_0 .. bcs_ball_30: a ball of radius 20 + n cm
    foot = 'bcs_foot',
    dict = 'bcs_anims',
    clips = { 'push_0', 'push_1', 'push_2', 'push_3', 'lift_mid', 'lift_head', 'pat', 'dress' },
    crouchBelow = 15,                       -- balls smaller than this are pushed crouching
    crouch = 'move_ped_crouched',
    -- the three balls, bottom up: the size each needs and how high its middle is
    stages = { { k = 30, z = 0.46 }, { k = 17, z = 1.12 }, { k = 7, z = 1.65 } },
    -- where the ball is while it's lifted, from the ped's root: { seconds, forward, up }
    lift = {
        [2] = { clip = 'lift_mid', { 0.0, 0.62, -0.63 }, { 0.467, 0.58, -0.60 }, { 1.133, 0.50, 0.02 }, { 1.6, 0.58, 0.24 }, { 2.0, 0.66, 0.12 } },
        [3] = { clip = 'lift_head', { 0.0, 0.52, -0.73 }, { 0.467, 0.48, -0.70 }, { 1.133, 0.40, 0.12 }, { 1.6, 0.50, 0.72 }, { 2.0, 0.58, 0.65 } },
    },
    liftMs = 2400, setMs = 2000,
    slotNames = { 'hat', 'eyes', 'nose', 'mouth', 'beard', 'neck', 'body', 'arms', 'held', 'by' },
    slotLabels = { hat = 'Hat', eyes = 'Eyes', nose = 'Nose', mouth = 'Mouth', beard = 'Beard', neck = 'Neck', body = 'Body', arms = 'Arms', held = 'Holding', by = 'Beside it' },
    -- what can hold something
    reaching = { out = true, wave = true, redmitts = true, bluemitts = true, canes = true },
    catalogue = {
        hat = { { 'top', 'Top hat' }, { 'topgreen', 'Green top hat' }, { 'bowler', 'Bowler' }, { 'cowboy', 'Cowboy hat' }, { 'santa', 'Santa hat' }, { 'elf', 'Elf hat and ears' },
            { 'beanie', 'Red bobble hat' }, { 'beanieblue', 'Blue bobble hat' }, { 'rainbow', 'Rainbow bobble hat' }, { 'wool', 'Wool hat' }, { 'earmuffs', 'Earmuffs' }, { 'antlers', 'Antlers' },
            { 'crown', 'Crown' }, { 'bucket', 'Bucket' }, { 'cone', 'Traffic cone' }, { 'police', 'Police cap' }, { 'captain', 'Captain\'s cap' }, { 'chef', 'Chef\'s hat' }, { 'party', 'Party hat' },
            { 'pot', 'Flower pot' }, { 'straw', 'Straw hat' }, { 'wizard', 'Wizard hat' }, { 'halo', 'Halo' } },
        eyes = { { 'coal', 'Coal' }, { 'button', 'Buttons' }, { 'googly', 'Googly eyes' }, { 'sleepy', 'Sleepy' }, { 'heart', 'Hearts' }, { 'wink', 'Wink' }, { 'angry', 'Angry' }, { 'shades', 'Shades' },
            { 'round', 'Round glasses' }, { 'star', 'Star glasses' }, { 'goggles', 'Ski goggles' } },
        nose = { { 'carrot', 'Carrot' }, { 'stubby', 'Stubby carrot' }, { 'red', 'Red nose' }, { 'glow', 'Glowing nose' }, { 'coal', 'Coal' }, { 'button', 'Button' }, { 'pinecone', 'Pine cone' } },
        mouth = { { 'smile', 'Smile' }, { 'frown', 'Frown' }, { 'straight', 'Straight' }, { 'smirk', 'Smirk' }, { 'surprised', 'Surprised' }, { 'teeth', 'Teeth' }, { 'tongue', 'Tongue out' }, { 'pipe', 'Pipe' } },
        beard = { { 'tash', 'Moustache' }, { 'handlebar', 'Handlebar' }, { 'santa', 'Santa beard' }, { 'goatee', 'Goatee' } },
        neck = { { 'red', 'Red scarf' }, { 'green', 'Green scarf' }, { 'blue', 'Blue scarf' }, { 'candy', 'Candy scarf' }, { 'xmas', 'Christmas scarf' }, { 'winter', 'Winter scarf' }, { 'rainbow', 'Rainbow scarf' },
            { 'bow', 'Bow tie' }, { 'tie', 'Tie' }, { 'tinsel', 'Tinsel' }, { 'bells', 'Bells' }, { 'medal', 'Medal' } },
        body = { { 'coal', 'Coal buttons' }, { 'gold', 'Gold buttons' }, { 'red', 'Red buttons' }, { 'candy', 'Peppermints' }, { 'star', 'Stars' }, { 'belt', 'Belt' }, { 'vest', 'Waistcoat' }, { 'hivis', 'Hi-vis' },
            { 'lights', 'Fairy lights' }, { 'sash', 'Sash' }, { 'wreath', 'Wreath' } },
        arms = { { 'out', 'Sticks' }, { 'up', 'Hands up' }, { 'hip', 'Hands on hips' }, { 'wave', 'Waving' }, { 'redmitts', 'Red mittens' }, { 'bluemitts', 'Blue mittens' }, { 'canes', 'Candy canes' } },
        held = { { 'broom', 'Broom' }, { 'shovel', 'Shovel' }, { 'cane', 'Candy cane' }, { 'lantern', 'Lantern' }, { 'present', 'Present' }, { 'sign', 'Sign' }, { 'balloons', 'Balloons' }, { 'mug', 'Cocoa' },
            { 'flag', 'Flag' }, { 'sparkler', 'Sparkler' } },
        by = { { 'dog', 'Snow dog' }, { 'penguin', 'Penguin' }, { 'presents', 'Presents' }, { 'sled', 'Sledge' }, { 'lantern', 'Lamp post' } },
    },
}

SnowProps.known = {}
for slot, list in pairs(SnowProps.catalogue) do
    for _, p in ipairs(list) do SnowProps.known[slot .. '_' .. p[1]] = p[2] end
end

function SnowProps.radius(k) return 0.20 + 0.01 * k end
function SnowProps.ball(k) return 'bcs_ball_' .. k end
-- How far ahead of the ped the middle of a ball it's rolling is.
function SnowProps.ahead(k) return SnowProps.radius(k) + 0.30 - 0.10 * Utils.clamp(1.0 - k / 8, 0.0, 1.0) end
