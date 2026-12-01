Config = {}

-- Every activity is set up in game: /christmas opens the admin panel.
-- This file holds what needs a restart, plus the factory defaults the panel's "Defaults" button restores.

-- ============================================================
-- Debug
-- ============================================================
-- Keep this off on a live server. While it's on, admins can test alone with an NPC as the other player, using free
-- crackers that hand out real prizes. Off, none of it exists: no command, no Debug tab, and Test in the panel pays nothing.
Config.Debug = false
Config.DebugCommand = 'crackerdebug'    -- admins only
--   /crackerdebug                      on / off, with a readout on screen
--   /crackerdebug hold [id]            a free cracker in your hand. Stand still and the NPC takes the other end,
--                                      or put it down and take an end
--   /crackerdebug offer [id]           the NPC holds one out to you
--   /crackerdebug win | lose | random  who wins
--   /crackerdebug easy | normal | hard how hard the NPC pulls
--   /crackerdebug jackpot              force a jackpot (toggle)
--   /crackerdebug pay                  real prizes, on by default (toggle)
Config.AdventDebugCommand = 'adventdebug'   -- admins only
--   /adventdebug <day>                 pretend it's that day of December, for you only. No day: back to the real date
--   /adventdebug reset                 shut all of your own doors
--   /adventdebug item                  a calendar
Config.TreeDebugCommand = 'treedebug'       -- admins only
--   /treedebug add <points>            adds points to the tree as if you gave them (they count for you)
--   /treedebug stage <n>               jumps the tree to goal n (0 = bare)
--   /treedebug bauble                  a bauble
--   /treedebug new                     a fresh tree: every point, bauble and reward claimed so far is left behind

-- ============================================================
-- Admins
-- ============================================================
-- Anyone with this ace, or a license listed below, can open the admin panel.
-- server.cfg:  add_ace group.admin bakery_christmas.admin allow
Config.Admin = {
    Ace = 'bakery_christmas.admin',
    Command = 'christmas',
    Licenses = {
        --'license:1234567890abcdef',
    },
}

-- ============================================================
-- Commands and keys
-- ============================================================
Config.SnowDebugCommand = 'snowdebug'       -- admins only: the snowball you're rolling is big enough straight away

Config.Commands = {
    snowman = 'snowman',            -- starts rolling a snowball
    advent = 'advent',              -- holds up your advent calendar, or hands you one if that's switched on ('' = no command)
    crown = 'crown',                -- takes your paper crown off ('' = no command)
    claim = 'crackerclaim',         -- collects prizes you had no room for ('' = no command)
}

-- Taking an end and picking crackers up are target options (bridge/client.lua).
-- Control ids: docs.fivem.net/docs/game-references/controls
Config.Keys = {
    use    = { id = 38, label = 'E' },      -- put a cracker down, pull
    place  = { id = 47, label = 'G' },      -- look for somewhere to put the cracker you're holding
    cancel = { id = 73, label = 'X' },      -- put it away / let go while waiting
}

-- Usable items that open into crackers.
Config.Boxes = {
    { item = 'cracker_box', gives = { { item = 'cracker_red', amount = 2 }, { item = 'cracker_green', amount = 2 }, { item = 'cracker_gold', amount = 2 } } },
}

-- ============================================================
-- World
-- ============================================================
Config.StreamDistance = 40.0        -- placed crackers are spawned (locally) this close
Config.SoundDistance = 28.0         -- the bang is heard this far
Config.Volume = 0.8
Config.CrownBone = 31086            -- SKEL_Head. Crowns are modelled in its space, so the offset is only for fine tuning
Config.CrownOffset = vector3(0.0, 0.0, 0.0)

Config.Confetti = {
    pieces = 90,                    -- paper bits per cracker (drawn, not entities). Jackpots use twice as many
    life = 4200,                    -- ms
    ptfx = true,                    -- also play the game's own confetti burst and sparks
}

Config.Tree = {
    distance = 300.0,               -- the tree is spawned (locally) this close
    baubleDistance = 90.0,          -- and the baubles on it this close
    boardDistance = 30.0,           -- the leaderboard is drawn on the chalkboard this close
    reach = 6.0,                   -- how close to the trunk you have to be to give, hang a bauble or collect
    hang = { dict = 'mp_common', clip = 'givetake1_a', ms = 1300 },
}

Config.Snow = {
    distance = 80.0,                -- snowmen are spawned (locally) this close
    rollDistance = 60.0,            -- and snowballs other players are rolling this close
    lightDistance = 30.0,           -- what glows lights up the snow round it this close (0 = never)
    maxLights = 24,                 -- at most this many lights at once, the nearest snowmen's first
}

Config.Animations = {
    dict = 'bcc_anims',             -- stream/bcc_anims.ycd (made for both freemode skeletons)
    place = { dict = 'anim@mp_snowball', clip = 'pickup_snowball', ms = 900 },
}

-- ============================================================
-- Text
-- ============================================================
Config.Text = {
    pull = 'Pull the cracker', takeEnd = 'Take an end', pickup = 'Pick up',
    noAccess = 'You don\'t have access to that.', off = 'Crackers are switched off right now.', failed = 'Something went wrong.',
    notNow = 'You can\'t do that right now.', noItem = 'You don\'t have that cracker any more.', cooldown = 'Let your ears recover. Try again in %d s.',
    tooFar = 'Too far away.', busy = 'Someone is already using it.', otherSide = 'Stand on the other side of it.', gone = 'It\'s gone.',
    tooMany = 'You\'ve put down as many crackers as you can.', notYours = 'That isn\'t your cracker.', noRoom = 'You have no room for it.',
    owed = 'No room for your prize. Use /%s when you have space.', claimed = 'You collected %d prize(s).', nothingOwed = 'Nothing waiting for you.',
    cancelled = 'The pull was interrupted. The cracker is fine.', noCrown = 'You aren\'t wearing a crown.', boxOpened = 'You opened the box.',
    adventOff = 'The advent calendar is switched off.', adventNone = 'You need an advent calendar.', adventClosed = 'The doors open in December.',
    adventLocked = 'No peeking! That one opens on %d December.', adventMissed = 'That door\'s day has passed.', adventOpened = 'You\'ve already opened that one.',
    adventGiven = 'Here\'s your advent calendar. Use it to hold it up.', adventClaimed = 'You\'ve already had your free calendar this year.',
    adventBonus = '%s opened every door of their advent calendar!',
    jackpot = '%s just won %s from a Christmas cracker!', vehicle = 'Get out of the vehicle first.',
    treeGive = 'Give to the Christmas tree', treeCollect = 'Collect tree rewards', treeHang = 'Hang a bauble',
    treeOff = 'The Christmas tree is switched off.', treeNone = 'There\'s no Christmas tree up yet.', treeFar = 'Get closer to the Christmas tree.',
    treeDone = 'The tree is finished! Thank you for helping.', treeFull = 'There\'s no room left on the tree.', treeHung = 'You hung a bauble on the tree.',
    treeCap = 'You\'ve given as much as you can today.', treeNoMoney = 'You can\'t afford that.', treeNoItem = 'You don\'t have enough of that.',
    treeGave = 'Thank you! That\'s %d points for the tree.', treeNothing = 'Nothing for you to collect yet.', treeCollected = 'You collected %d tree reward(s).',
    snowDress = 'Dress the snowman', snowLike = 'Admire the snowman', snowKnock = 'Knock it down', snowPutOn = 'Put your snowball on',
    snowOff = 'Snowmen are switched off.', snowMany = 'You have as many snowmen as you can look after.', snowFull = 'There are enough snowmen around already.',
    snowSmall = 'It isn\'t big enough yet. Keep rolling!', snowNear = 'Take it to the snowman it\'s for.', snowClose = 'Too close to another snowman.',
    snowUnfinished = 'It isn\'t finished yet.', snowNotYours = 'That isn\'t your snowman.', snowArms = 'It needs arms to hold that.', snowItem = 'You need this for that: %s.',
    snowOwn = 'You built that one!', snowLiked = 'You\'ve already admired this one.', snowThanks = 'What a lovely snowman.', snowReward = 'Lovely snowman! You got: %s.',
    snowWeather = 'There\'s no snow to roll.', snowInside = 'You need to be outside.', snowLevel = 'The ground isn\'t level here.',
    treeStage = 'The Christmas tree reached %s!', treeStar = 'The Christmas tree is finished! Everyone who helped can collect a reward there.',
}

-- ============================================================
-- Factory defaults (edited in-game, these are only the starting values)
-- ============================================================
Config.Defaults = {}

Config.Defaults.settings = {
    enabled = true,
    mode = 'tug',                   -- 'tug' tapping the key improves your odds, 'luck' is a straight coin flip
    tugWeight = 60,                 -- % of the outcome the tug decides, the rest is luck
    pullMin = 3500, pullMax = 6000, -- ms both players pull before it snaps (random in between)
    cooldown = 5,                   -- seconds between pulls, per player
    crownMinutes = 30,              -- how long paper crowns stay on (0 = until taken off)
    crownItem = '',                 -- also give this item with every crown, usable to put one back on
    allowPlacing = true,            -- crackers can be put on tables and the ground
    maxPlaced = 8,                  -- per player
    maxPlacedTotal = 250,
    expireMinutes = 120,            -- placed crackers go back to their owner after this long (0 = never)
    pickup = 'owner',               -- who can pick a placed cracker up: 'owner' or 'anyone'
    reach = 1.7,                    -- interaction distance
    announceJackpot = true,         -- tell everyone when a jackpot comes out
}

-- design: red, green, blue, candy, gold, cream (the model)
Config.Defaults.crackers = {
    { id = 'red',   label = 'Classic cracker',     item = 'cracker_red',   design = 'red',   pool = 'classic', enabled = true },
    { id = 'green', label = 'Tartan cracker',      item = 'cracker_green', design = 'green', pool = 'classic', enabled = true },
    { id = 'blue',  label = 'Snowflake cracker',   item = 'cracker_blue',  design = 'blue',  pool = 'classic', enabled = true },
    { id = 'candy', label = 'Candy cane cracker',  item = 'cracker_candy', design = 'candy', pool = 'party',   enabled = true },
    { id = 'cream', label = 'Holly cracker',       item = 'cracker_cream', design = 'cream', pool = 'party',   enabled = true },
    { id = 'gold',  label = 'Luxury cracker',      item = 'cracker_gold',  design = 'gold',  pool = 'luxury',  enabled = true },
}

-- Every pull rolls the crown, the joke and the big confetti on their own chance, then draws minDraws-maxDraws different
-- prizes by weight. type: item, money, event (fires bakery_christmas:reward:<item> on the server) or nothing.
-- to: winner, loser or both. prop: the toy that pops out (comb, top, dice, cards, yoyo, ring, whistle, gift, '').
Config.Defaults.pools = {
    { id = 'classic', label = 'Classic', crownChance = 100, crownFor = 'winner', jokeChance = 100, confettiChance = 35, minDraws = 1, maxDraws = 1, rewards = {
        { type = 'item', item = 'cracker_comb',    label = 'Pocket comb',    min = 1, max = 1, weight = 20, to = 'winner', prop = 'comb',    jackpot = false },
        { type = 'item', item = 'cracker_top',     label = 'Spinning top',   min = 1, max = 1, weight = 20, to = 'winner', prop = 'top',     jackpot = false },
        { type = 'item', item = 'cracker_dice',    label = 'Pair of dice',   min = 1, max = 1, weight = 20, to = 'winner', prop = 'dice',    jackpot = false },
        { type = 'item', item = 'cracker_cards',   label = 'Mini cards',     min = 1, max = 1, weight = 15, to = 'winner', prop = 'cards',   jackpot = false },
        { type = 'item', item = 'cracker_whistle', label = 'Whistle',        min = 1, max = 1, weight = 15, to = 'winner', prop = 'whistle', jackpot = false },
        { type = 'money', item = 'cash',           label = 'A few dollars',  min = 5, max = 50, weight = 10, to = 'winner', prop = 'gift',   jackpot = false },
        { type = 'item', item = 'tree_bauble',     label = 'Tree bauble',    min = 1, max = 2, weight = 15, to = 'both',   prop = 'gift',    jackpot = false },
    } },
    { id = 'party', label = 'Party', crownChance = 100, crownFor = 'both', jokeChance = 100, confettiChance = 100, minDraws = 1, maxDraws = 1, rewards = {
        { type = 'item', item = 'cracker_yoyo',    label = 'Yo-yo',          min = 1, max = 1, weight = 30, to = 'winner', prop = 'yoyo',    jackpot = false },
        { type = 'item', item = 'cracker_whistle', label = 'Whistle',        min = 1, max = 1, weight = 30, to = 'both',   prop = 'whistle', jackpot = false },
        { type = 'money', item = 'cash',           label = 'Party money',    min = 20, max = 120, weight = 25, to = 'winner', prop = 'gift', jackpot = false },
        { type = 'nothing', item = '',             label = 'Nothing at all', min = 1, max = 1, weight = 15, to = 'winner', prop = '',        jackpot = false },
        { type = 'item', item = 'tree_bauble',     label = 'Tree bauble',    min = 1, max = 3, weight = 20, to = 'both',   prop = 'gift',    jackpot = false },
    } },
    { id = 'luxury', label = 'Luxury', crownChance = 100, crownFor = 'both', jokeChance = 60, confettiChance = 100, minDraws = 1, maxDraws = 2, rewards = {
        { type = 'money', item = 'cash',           label = 'Cash envelope',  min = 250, max = 1000, weight = 55, to = 'winner', prop = 'gift', jackpot = false },
        { type = 'item', item = 'cracker_gift',    label = 'Small present',  min = 1, max = 1, weight = 33, to = 'winner', prop = 'gift',    jackpot = false },
        { type = 'item', item = 'cracker_ring',    label = 'Ruby ring',      min = 1, max = 1, weight = 10, to = 'winner', prop = 'ring',    jackpot = true },
        { type = 'money', item = 'cash',           label = 'Golden ticket',  min = 10000, max = 10000, weight = 2, to = 'winner', prop = 'gift', jackpot = true },
    } },
}

Config.Defaults.jokes = {
    { q = 'What do you get if you cross Santa with a duck?', a = 'A Christmas quacker.' },
    { q = 'What do snowmen have for breakfast?', a = 'Snowflakes.' },
    { q = 'Why did Santa\'s helper see the doctor?', a = 'He had low elf-esteem.' },
    { q = 'What do you call a blind reindeer?', a = 'No eye deer.' },
    { q = 'Why was the snowman rummaging in the carrots?', a = 'He was picking his nose.' },
    { q = 'What does Santa do with out-of-shape elves?', a = 'Sends them to an elf farm.' },
    { q = 'Who hides in a bakery at Christmas?', a = 'A mince spy.' },
    { q = 'Why did the turkey join the band?', a = 'It had the drumsticks.' },
    { q = 'What\'s the best Christmas present in the world?', a = 'A broken drum. You can\'t beat it.' },
    { q = 'How did Scrooge win the football game?', a = 'The ghost of Christmas passed.' },
    { q = 'What do you call Santa when he stops moving?', a = 'Santa Pause.' },
    { q = 'Why are Christmas trees so bad at sewing?', a = 'They always drop their needles.' },
    { q = 'What goes "oh, oh, oh"?', a = 'Santa walking backwards.' },
    { q = 'What did Adam say the day before Christmas?', a = 'It\'s Christmas, Eve.' },
    { q = 'How much did Santa pay for his sleigh?', a = 'Nothing, it was on the house.' },
    { q = 'Why don\'t penguins fly?', a = 'They\'re not tall enough to be pilots.' },
}

-- ---------- advent calendar ----------

Config.Defaults.adventSettings = {
    enabled = true,
    item = 'advent_calendar',
    catchUp = 'always',             -- doors whose day has passed: 'always' open until lastDay, 'days' for catchUpDays, or 'never'
    catchUpDays = 3,
    lastDay = 31,                   -- day of December catching up ends
    hourOffset = 0,                 -- hours to add to the server's clock, so doors open at your midnight
    freeClaim = true,               -- /advent gives everyone one calendar a year
    announceBonus = true,           -- tell everyone when somebody opens the last door
}

-- The calendar's own loot pools (crackers have theirs).
Config.Defaults.adventPools = {
    { id = 'small', label = 'Small surprises', rewards = {
        { type = 'item', item = 'cracker_red',    label = 'Classic cracker', min = 1, max = 2, weight = 30 },
        { type = 'item', item = 'cracker_candy',  label = 'Candy cane cracker', min = 1, max = 2, weight = 25 },
        { type = 'item', item = 'cracker_yoyo',   label = 'Yo-yo',           min = 1, max = 1, weight = 15 },
        { type = 'money', item = 'cash',          label = 'Pocket money',    min = 50, max = 200, weight = 30 },
        { type = 'item', item = 'tree_bauble',    label = 'Tree bauble',     min = 1, max = 3, weight = 25 },
    } },
    { id = 'big', label = 'Big surprises', rewards = {
        { type = 'item', item = 'cracker_gold',   label = 'Luxury cracker',  min = 1, max = 2, weight = 40 },
        { type = 'item', item = 'cracker_box',    label = 'Box of crackers', min = 1, max = 1, weight = 20 },
        { type = 'money', item = 'cash',          label = 'Christmas bonus', min = 500, max = 1500, weight = 40 },
    } },
}

-- Doors 1-24, then 25: the bonus for opening every door. type 'prizes' gives everything listed, 'pool' draws from a pool.
Config.Defaults.adventDoors = {}
for day = 1, 25 do
    Config.Defaults.adventDoors[day] = { day = day, type = 'pool', pool = day % 6 == 0 and 'big' or 'small', draws = 1, prizes = {}, note = '' }
end
Config.Defaults.adventDoors[1] = { day = 1, type = 'prizes', pool = '', draws = 1, note = 'It begins!', prizes = {
    { type = 'item', item = 'cracker_red', label = 'Classic cracker', amount = 2 },
} }
Config.Defaults.adventDoors[24] = { day = 24, type = 'prizes', pool = '', draws = 1, note = 'Merry Christmas!', prizes = {
    { type = 'money', item = 'cash', label = 'Christmas money', amount = 5000 },
    { type = 'item', item = 'cracker_box', label = 'Box of crackers', amount = 1 },
} }
Config.Defaults.adventDoors[25] = { day = 25, type = 'prizes', pool = '', draws = 1, note = 'You opened every single door.', prizes = {
    { type = 'money', item = 'cash', label = 'Every door bonus', amount = 10000 },
    { type = 'item', item = 'cracker_ring', label = 'Ruby ring', amount = 1 },
} }

-- ---------- community Christmas tree ----------
-- One tree for the whole server. Players give items and money for points; every goal reached lights the tree up a
-- stage, and the last one finishes it. Rewards are collected at the tree, so nobody misses out by being offline.

Config.Defaults.treeSettings = {
    enabled = true,
    baubleItem = 'tree_bauble',     -- usable near the tree to hang it ('' = no baubles)
    baublePoints = 25,              -- points for hanging one (these don't count towards the daily limit)
    dailyCap = 5000,                -- most points one character can give a day (0 = no limit)
    minPoints = 100,                -- points a character needs to collect the goals' rewards
    topCount = 3,                   -- this many top givers also get the top bonus once the tree is finished
    announce = true,                -- tell everyone when a goal is reached
    -- the top bonus. type 'prizes' gives everything listed, 'pool' draws from one of the tree's loot pools
    top = { type = 'prizes', pool = '', draws = 1, prizes = {
        { type = 'money', item = 'cash', label = 'Top giver bonus', amount = 25000 },
        { type = 'item', item = 'cracker_ring', label = 'Ruby ring', amount = 1 },
    } },
}

-- points: the tree's total that reaches this goal. part: what lights up (lights, tinsel, presents, star or '').
-- The last goal finishes the tree. reward: what everyone with minPoints collects for it.
Config.Defaults.treeGoals = {
    { id = 'lights',   label = 'The lights',   points = 5000,  part = 'lights',   reward = { type = 'pool', pool = 'thanks', draws = 1, prizes = {} } },
    { id = 'tinsel',   label = 'The tinsel',   points = 15000, part = 'tinsel',   reward = { type = 'pool', pool = 'thanks', draws = 1, prizes = {} } },
    { id = 'presents', label = 'The presents', points = 30000, part = 'presents', reward = { type = 'pool', pool = 'thanks', draws = 2, prizes = {} } },
    { id = 'star',     label = 'The star',     points = 50000, part = 'star',     reward = { type = 'prizes', pool = '', draws = 1, prizes = {
        { type = 'money', item = 'cash', label = 'Christmas spirit', amount = 2500 },
        { type = 'item', item = 'cracker_gold', label = 'Luxury cracker', amount = 2 },
    } } },
}

-- What players can give. type item or money (item = the account). Every `unit` given is worth `points`, and one gift
-- is at most `max` units. Nothing the tree rewards can be given back to it.
Config.Defaults.treeDonations = {
    { id = 'cash',  type = 'money', item = 'cash',          label = 'Cash',              unit = 100, points = 10, max = 100 },
    { id = 'bank',  type = 'money', item = 'bank',          label = 'Bank transfer',     unit = 100, points = 10, max = 250 },
    { id = 'red',   type = 'item',  item = 'cracker_red',   label = 'Classic cracker',   unit = 1,   points = 40, max = 20 },
    { id = 'green', type = 'item',  item = 'cracker_green', label = 'Tartan cracker',    unit = 1,   points = 40, max = 20 },
    { id = 'blue',  type = 'item',  item = 'cracker_blue',  label = 'Snowflake cracker', unit = 1,   points = 40, max = 20 },
}

-- The tree's own loot pools.
Config.Defaults.treePools = {
    { id = 'thanks', label = 'Thank you', rewards = {
        { type = 'money', item = 'cash',        label = 'Thank you money', min = 250, max = 1000, weight = 40 },
        { type = 'item', item = 'cracker_gold', label = 'Luxury cracker',  min = 1, max = 1, weight = 30 },
        { type = 'item', item = 'tree_bauble',  label = 'Tree bauble',     min = 1, max = 3, weight = 30 },
    } },
}

-- ---------- snowmen ----------

Config.Defaults.snowSettings = {
    enabled = true,
    snowOnly = false,               -- only while there's snow on the ground (XMAS weather)
    metres = 30,                    -- how far a snowball is rolled to be big enough for the bottom of a snowman
    maxEach = 2,                    -- snowmen one character can have standing
    maxTotal = 40,
    meltHours = 24,                 -- they melt after this long (0 = never)
    dress = 'builders',             -- who can dress one: 'builders' or 'anyone'
    rewards = 2,                    -- rewards a character can get a day, one for each snowman they helped finish
    pool = 'snow',
}

Config.Defaults.snowPools = {
    { id = 'snow', label = 'Snowman', rewards = {
        { type = 'money', item = 'cash',        label = 'Pocket money',    min = 50, max = 250, weight = 40 },
        { type = 'item', item = 'cracker_red',  label = 'Classic cracker', min = 1, max = 1, weight = 30 },
        { type = 'item', item = 'tree_bauble',  label = 'Tree bauble',     min = 1, max = 2, weight = 30 },
    } },
}

-- Everything to dress one with is free unless it's changed here or in the panel: { id = 'hat_top', off = false, item = 'top_hat' }
Config.Defaults.snowProps = {}
