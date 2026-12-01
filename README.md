# Bakery Christmas

Four Christmas activities for FiveM: **crackers**, an **advent calendar**, a **community Christmas tree** and **snowman building**. Everything is set up in game from one admin panel, and all models, animations and sounds are included.

---

## Christmas crackers

Hold a cracker out to another player, or leave it on a table for anyone to grab. Both players tap to win the tug of war, and the winner gets the prizes.

| Hold one out | Pull | Snap |
| :---: | :---: | :---: |
| ![A player holding a cracker out to another](docs/images/offer.jpg) | ![Two players pulling a cracker, with the tug of war bar](docs/images/tug.jpg) | ![The torn cracker, confetti and the prizes added to the inventory](docs/images/snap.jpg) |

**How to play**

1. Use a cracker to hold it out.
2. Another player targets you and picks **Pull the cracker**.
3. Both tap **E** until it snaps.

To share one at a table, press **G** while holding it. Scroll turns it and **E** puts it down. Two players then take an end each.

<p align="center"><img src="docs/images/result.jpg" alt="The result card with the prizes and the joke on a slip of paper" width="320"></p>

---

## Advent calendar

Every character gets their own calendar. Hold it up and open today's door on the model itself, with prizes behind every door and a bonus for opening all 24.

<p align="center"><img src="docs/images/calendar.jpg" alt="A player holding the advent calendar, with the first door open" width="600"></p>

**How to play**

1. Use the calendar, or type `/advent` to get one.
2. Click the glowing door.

A new door unlocks every midnight. **Esc** puts it away.

---

## Christmas tree

The whole server decorates one tree together. Players give money and items to reach shared goals that light it up: the lights, the tinsel, the presents and finally the star. Baubles hang where everyone can see them, and a chalkboard beside the tree shows the top givers.

| The tree | The leaderboard |
| :---: | :---: |
| <img src="docs/images/tree.jpg" alt="The community tree at night, with lights and baubles" width="420"> | <img src="docs/images/board.jpg" alt="The chalkboard showing the goals and the top givers" width="300"> |

**How to play**

1. Target the tree and pick **Give to the Christmas tree**.
2. Each goal reached lights up more of the tree for everyone.
3. Target it again and pick **Collect tree rewards**.

Use a **Tree bauble** near the tree to hang it. Baubles are won from crackers and the calendar.

---

## Snowmen

Roll a snowball and watch it grow as you walk. Three balls make a snowman, and friends can roll the other pieces. Then dress it up: there are 276 things to choose from, and 73 of them light up.

![Seven snowmen, each dressed differently](docs/images/snowmen.jpg)

*Rendered from the included models.*

<p align="center"><img src="docs/images/wardrobe.jpg" alt="The wardrobe, with hats to choose from and a filter for the ones that light up" width="300"></p>

**How to play**

1. Type `/snowman` and walk to roll the snowball bigger.
2. Press **E** to set down the bottom. Roll a body and a head the same way, and press **E** beside it to lift them on.
3. Target the finished snowman and pick **Dress the snowman**. Hover to try something on, click to keep it.

Everyone who placed a ball gets a reward, up to a daily limit. Other players can admire it, and it melts after a day. **X** leaves a snowball behind.

---

## Snowmen

Roll a snowball and watch it grow as you walk. Three balls make a snowman, and friends can roll the other pieces. Then dress it up: there are 276 things to choose from, and 73 of them light up.

<p align="center"><a href="https://youtu.be/M1ibK3F0cWk"><img src="docs/images/video-snowmen.jpg" alt="Video: building and dressing a snowman" width="480"></a><br><a href="https://youtu.be/M1ibK3F0cWk">Watch the video</a></p>

![Seven snowmen, each dressed differently](docs/images/snowmen.jpg)

*Rendered from the included models.*

<p align="center"><img src="docs/images/wardrobe.jpg" alt="The wardrobe, with hats to choose from and a filter for the ones that light up" width="300"></p>

**How to play**

1. Type `/snowman` and walk to roll the snowball bigger.
2. Press **E** to set down the bottom. Roll a body and a head the same way, and press **E** beside it to lift them on.
3. Target the finished snowman and pick **Dress the snowman**. Hover to try something on, click to keep it.

Everyone who placed a ball gets a reward, up to a daily limit. Other players can admire it, and it melts after a day. **X** leaves a snowball behind.

---

## Admin panel

Type `/christmas` to open it. Pick an activity on the left, then a tab. Changes save straight away, with no restart.

<p align="center"><a href="https://youtu.be/g8xkTNhKPEY"><img src="docs/images/video-admin.jpg" alt="Video: a look through the admin panel" width="480"></a><br><a href="https://youtu.be/g8xkTNhKPEY">Watch the video</a></p>

| Crackers | Advent calendar | Christmas tree | Snowmen |
| :---: | :---: | :---: | :---: |
| ![The crackers page of the admin panel](docs/images/admin-crackers.png) | ![The advent calendar page of the admin panel](docs/images/admin-advent.png) | ![The Christmas tree page of the admin panel](docs/images/admin-tree.png) | ![The snowmen page of the admin panel](docs/images/admin-snowmen.png) |
| Crackers, loot pools, jokes and a live view of every pull | What's behind each door, loot pools and who has opened what | Placing the tree, goals, donations and rewards | Every snowman, what they can wear, loot pools and limits |

To place the tree or its chalkboard, aim at the ground. Scroll turns it and **E** places it.

---

## Installation

**Requirements:** OneSync, [ox_lib](https://github.com/overextended/ox_lib/releases), [oxmysql](https://github.com/overextended/oxmysql/releases) and [kq_link](https://github.com/Kuzkay/kq_link/releases). kq_link connects your framework, inventory and target.

**1. Add the resource.** Put the folder in `resources` and name it `bakery_christmas`.

**2. Update `server.cfg`.** Add this after your framework and inventory:

```cfg
ensure ox_lib
ensure oxmysql
ensure kq_link
ensure bakery_christmas

add_ace group.admin bakery_christmas.admin allow
```

**3. Add the items.**

| Inventory | What to do |
| --- | --- |
| ox_inventory | Copy `install/ox_items.lua` into `ox_inventory/data/items.lua` |
| QBCore | Copy `install/qb_items.lua` into `qb-core/shared/items.lua` |
| ESX | Run `install/esx_items.sql` on your database |

Then copy `install/images` into your inventory's image folder.

**4. Restart the server.** The database tables are made for you.

---

## Commands

| Command | What it does |
| --- | --- |
| `/advent` | Hold up your advent calendar |
| `/snowman` | Start rolling a snowball |
| `/crown` | Take off your paper crown |
| `/crackerclaim` | Collect prizes that didn't fit in your inventory |
| `/christmas` | Open the admin panel (admins only) |

---

## Configuration

Almost everything is in the admin panel. `config.lua` only holds what needs a restart, like command names, keys and draw distances. Each option has a comment.

**Testing on your own:** set `Config.Debug = true` and restart. Admins can then pull crackers against an NPC, change the calendar's date, add points to the tree and finish a snowball straight away with `/snowdebug`. Keep it off on a live server, because the prizes are real.

---

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Props are invisible or you walk through them | Reconnect to the server |
| Using an item does nothing | Check the folder is named `bakery_christmas` |
| No target option | Check targeting is set up in kq_link |
| No access to `/christmas` | Add the `add_ace` line from step 2 |
| The frame rate drops near lots of lit snowmen | Lower `Config.Snow.maxLights` in `config.lua`, or the number of snowmen in the panel |
| The chalkboard is blank | Walk closer. It only draws within 30 m |

---

## Credits

- [TheMuffinMann324](https://github.com/TheMuffinMann324): author
- [Claude](https://claude.com/claude-code) (Anthropic): code, interface, props, animations and sounds

The 3D props, textures, animations and sounds were generated with AI by Claude, which wrote the scripts that build them.

---

## License

Copyright (C) 2026 Bakery. Licensed under the [GNU General Public License v3.0](LICENSE).
