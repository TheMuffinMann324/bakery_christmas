# Bakery Christmas

**Four Christmas activities for FiveM in one script.** Set everything up in game, with no files to edit. All the models, animations and sounds are included, and props are as low poly as possible to reduce lag.

| 🎉 [Crackers](#-christmas-crackers) | 📅 [Advent calendar](#-advent-calendar) | 🎄 [Christmas tree](#-christmas-tree) | ⛄ [Snowmen](#-snowmen) |
| :---: | :---: | :---: | :---: |
| Pull them with another player | A door to open every day | Decorated by the whole server | Roll, build and dress one |

**Works with** ESX, QBCore, Qbox and ox_inventory, through [kq_link](https://github.com/Kuzkay/kq_link/releases).

**Jump to:** [Admin panel](#-admin-panel) · [Installation](#-installation) · [Commands](#-commands) · [Configuration](#-configuration) · [Troubleshooting](#-troubleshooting)

---

## 🎉 Christmas crackers

Hold a cracker out to someone, both take an end, and tap to win the tug of war.

| Hold one out | Pull | Snap |
| :---: | :---: | :---: |
| ![A player holding a cracker out to another](docs/images/offer.jpg) | ![Two players pulling a cracker, with the tug of war bar](docs/images/tug.jpg) | ![The torn cracker, confetti and the prizes added to the inventory](docs/images/snap.jpg) |

**How to play**

1. **Use** a cracker to hold it out.
2. Another player targets you and picks **Pull the cracker**.
3. Both tap **E** until it snaps.

To leave one on a table, press **G** while holding it. Scroll turns it, **E** puts it down, and two players each take an end.

**Features**

- Six cracker designs, each with its own loot pool
- Paper crowns to wear, little toys, confetti and a joke in every cracker
- Tug of war that rewards tapping, or pure luck if you prefer
- Jackpots, with an announcement to the whole server

<p align="center"><img src="docs/images/result.jpg" alt="The result card with the prizes and the joke on a slip of paper" width="320"></p>

---

## 📅 Advent calendar

Every character has their own calendar. Hold it up and click today's door to tear it open.

<p align="center"><img src="docs/images/calendar.jpg" alt="A player holding the advent calendar, with the first door open" width="600"></p>

**How to play**

1. **Use** the calendar, or type `/advent` to get one.
2. Click the glowing door. **Esc** puts it away.

**Features**

- A new door every midnight, with set prizes or a loot pool behind each
- A bonus for opening all 24
- You choose whether missed doors can still be opened, and for how long
- Progress is saved to the character, so a second calendar never means a second prize

---

## 🎄 Christmas tree

One tree for the whole server. Everyone gives money and items to light it up, stage by stage.

| The tree | The leaderboard |
| :---: | :---: |
| <img src="docs/images/tree.jpg" alt="The community tree at night, with lights and baubles" width="420"> | <img src="docs/images/board.jpg" alt="The chalkboard showing the goals and the top givers" width="300"> |

**How to play**

1. Target the tree and pick **Give to the Christmas tree**.
2. Each goal you reach together lights up more of it: the lights, the tinsel, the presents and the star.
3. Target it again and pick **Collect tree rewards**.

**Features**

- Baubles to win from crackers and the calendar, then hang where everyone can see them
- A chalkboard showing the goals and the top givers
- Rewards for everyone who helped, and a bonus for the top givers
- You choose what can be given, what it's worth and the daily limit

---

## ⛄ Snowmen

Roll a snowball and watch it grow, stack three, then dress your snowman up.

<p align="center"><a href="https://youtu.be/M1ibK3F0cWk"><img src="docs/images/video-snowmen.jpg" alt="Video: building and dressing a snowman" width="560"></a><br><a href="https://youtu.be/M1ibK3F0cWk">▶ Watch the video</a></p>

**How to play**

1. Type `/snowman` and walk to roll the snowball bigger.
2. Press **E** to set it down. Roll a body and a head the same way, and press **E** beside it to lift them on.
3. Target it and pick **Dress the snowman**. Hover to try something on, click to keep it.

Changed your mind? **X** leaves a snowball behind.

**Features**

- **276 things to wear, hold or stand beside it**, and 73 of them light up the snow around them
- Friends can roll the other pieces, and everyone nearby sees it happen
- A reward for everyone who helped, up to a daily limit
- Other players can admire it, and it melts after a day
- Driving into one can destroy it, with a minimum speed you choose
- Admins can remove any snowman by targeting it
- Optionally only when there's snow on the ground

![Seven snowmen, each dressed differently](docs/images/snowmen.jpg)

<p align="center"><img src="docs/images/wardrobe.jpg" alt="The wardrobe, with hats to choose from and a filter for the ones that light up" width="280"></p>

---

## 🛠 Admin panel

Type `/christmas`. Pick an activity on the left, then a tab. Press save and it applies straight away, with no restart.

<p align="center"><a href="https://youtu.be/g8xkTNhKPEY"><img src="docs/images/video-admin.jpg" alt="Video: a look through the admin panel" width="560"></a><br><a href="https://youtu.be/g8xkTNhKPEY">▶ Watch the video</a></p>

| Activity | What you can change |
| --- | --- |
| 🎉 **Crackers** | Cracker types, loot pools, jokes, the tug of war and where crackers can be placed. See every pull live, and try one against an NPC |
| 📅 **Advent calendar** | What's behind each door, loot pools, missed doors and the free calendar. See who has opened what |
| 🎄 **Christmas tree** | Where it stands, goals, donations, rewards, baubles and limits. See the top givers |
| ⛄ **Snowmen** | What they can wear and whether it costs an item, loot pools, limits, melting, vehicle crashes and admin removal. See and remove any snowman |

Every activity has an on/off switch, and a **Defaults** button if you want to start again. To place the tree or its chalkboard, aim at the ground, scroll to turn it and press **E**.

---

## 📦 Installation

**You need:** OneSync, [ox_lib](https://github.com/overextended/ox_lib/releases), [oxmysql](https://github.com/overextended/oxmysql/releases) and [kq_link](https://github.com/Kuzkay/kq_link/releases).

**1. Add the resource.** Put the folder in `resources` and make sure it's named `bakery_christmas`.

**2. Add this to `server.cfg`**, after your framework and inventory:

```cfg
ensure ox_lib
ensure oxmysql
ensure kq_link
ensure bakery_christmas

add_ace group.admin bakery_christmas.admin allow
```

**3. Add the items.**

| You use | Do this |
| --- | --- |
| ox_inventory | Copy `install/ox_items.lua` into `ox_inventory/data/items.lua` |
| QBCore | Copy `install/qb_items.lua` into `qb-core/shared/items.lua` |
| ESX | Run `install/esx_items.sql` on your database |

Then copy the pictures in `install/images` into your inventory's image folder.

**4. Restart the server.** The database tables are made for you.

**5. In game, type `/christmas`** and place the tree. The other activities are ready to go.

---

## ⌨ Commands

| Command | Who | What it does |
| --- | --- | --- |
| `/snowman` | Everyone | Start rolling a snowball |
| `/advent` | Everyone | Hold up your advent calendar, or get one |
| `/crown` | Everyone | Take off your paper crown |
| `/crackerclaim` | Everyone | Collect prizes that didn't fit in your inventory |
| `/christmas` | Admins | Open the admin panel |

---

## ⚙ Configuration

Almost everything is in the admin panel. `config.lua` only has what needs a restart, and every option has a comment:

- Command names and keys
- Who is an admin
- All the text players see
- How close things are loaded

**Performance.** Props are kept as low poly as possible to reduce lag. They are only loaded while a player is near them, and let go of when they leave. These are the distances you can change:

| What | Loaded within | Setting |
| --- | --- | --- |
| Christmas tree | 150 m | `Config.Tree.distance` |
| Snowmen | 80 m | `Config.Snow.distance` |
| Snowballs being rolled | 60 m | `Config.Snow.rollDistance` |
| Chalkboard | 60 m | `Config.Tree.boardDistance` |
| Baubles | 60 m | `Config.Tree.baubleDistance` |
| Crackers, crowns and calendars players hold or wear | 60 m | `Config.HeldDistance` |
| Crackers on tables | 40 m | `Config.StreamDistance` |
| Light from snowmen | 30 m | `Config.Snow.lightDistance` |

---

## ❓ Troubleshooting

| Problem | Fix |
| --- | --- |
| Props are invisible, or you walk through them | Reconnect, so your game downloads the models |
| Using an item does nothing | Check the folder is named `bakery_christmas` |
| No target option | Check targeting is set up in kq_link |
| `/christmas` says you don't have access | Add the `add_ace` line from step 2 |
| The chalkboard is blank | Walk closer. It's only drawn within 30 m |
| Low frame rate near lots of lit snowmen | Lower `Config.Snow.maxLights`, or how many snowmen are allowed in the panel |

---

## Credits

- [TheMuffinMann324](https://github.com/TheMuffinMann324): author
- [Claude](https://claude.com/claude-code) (Anthropic): code, interface, props, animations and sounds

The 3D props, textures, animations and sounds were generated with AI by Claude, which wrote the scripts that build them. The line-up of snowmen is a render of the included models.

## License

Copyright (C) 2026 Bakery. Licensed under the [GNU General Public License v3.0](LICENSE).
