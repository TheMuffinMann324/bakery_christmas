# Bakery Christmas

Christmas activities for FiveM, all run from one in-game admin panel.

- **Christmas crackers:** pull a cracker with another player, held out or left on a table.
- **Advent calendar:** a personal calendar with 24 doors that really open.
- **Christmas tree:** a community tree the whole server decorates together.

| Hold one out | Pull | Snap |
| --- | --- | --- |
| ![A player holding a cracker out to another](docs/images/offer.jpg) | ![Two players pulling a cracker, with the tug of war bar](docs/images/tug.jpg) | ![The torn cracker, confetti and the prizes added to the inventory](docs/images/snap.jpg) |

## Contents

- [Features](#features)
- [Requirements](#requirements)
- [Installation](#installation)
- [Christmas crackers](#christmas-crackers)
- [Advent calendar](#advent-calendar)
- [Christmas tree](#christmas-tree)
- [Admin panel](#admin-panel)
- [Configuration](#configuration)
- [Developers](#developers)
- [Troubleshooting](#troubleshooting)

## Features

- **Custom props and animations.** Six cracker designs that tear in two, paper crowns, small toys, an opening advent calendar and a fully decorated tree. Every model and animation is included.
- **Crackers for two.** Hold one out to another player, or put it down on a table for anyone to take an end. Tap to win the tug of war, or leave it to luck.
- **Server-side rewards.** Prizes, jokes, money, jackpots and custom events are rolled by the server from loot pools you control.
- **A calendar per character.** Players hold it up and open today's door on the model itself. Each door has its own prizes, with a bonus for opening all 24.
- **A tree for everyone.** Players give money and items to reach shared goals that light the tree up: lights, tinsel, presents and the star. Baubles hang where everyone can see them, and a chalkboard beside it shows the top givers.
- **One admin panel.** Every activity is set up and monitored in game, with no restarts.
- **Works with your stack.** Framework, inventory and target all go through kq_link.

## Requirements

| Dependency | Notes |
| --- | --- |
| FXServer | OneSync enabled |
| [ox_lib](https://github.com/overextended/ox_lib/releases) | |
| [oxmysql](https://github.com/overextended/oxmysql/releases) | Connected to your database |
| [kq_link](https://github.com/Kuzkay/kq_link/releases) | Set up for your framework, inventory and target |

## Installation

**1. Add the resource.** Place the folder in your `resources` directory and name it `bakery_christmas`. If you downloaded a ZIP, remove `-main` from the folder name.

**2. Update `server.cfg`.** Start it after your framework and inventory:

```cfg
ensure ox_lib
ensure oxmysql
ensure kq_link
ensure bakery_christmas

add_ace group.admin bakery_christmas.admin allow
```

**3. Add the items.**

| Inventory | File | Destination |
| --- | --- | --- |
| ox_inventory | `install/ox_items.lua` | `ox_inventory/data/items.lua` |
| QBCore | `install/qb_items.lua` | `qb-core/shared/items.lua` |
| ESX | `install/esx_items.sql` | Run on your database |

Copy the images from `install/images` into your inventory's image folder, such as `ox_inventory/web/images`.

**4. Restart the server.** Database tables are created on first start.

## Christmas crackers

1. Use a cracker to hold it out.
2. Another player targets you and selects **Pull the cracker**.
3. Both players tap to pull until it snaps.

<img src="docs/images/result.jpg" alt="The result card with the prizes and the joke on a slip of paper" width="320">

To share one at a table, put it down. The first player to target it takes one end and waits for a second player to take the other.

| Control | Action |
| --- | --- |
| Target | Pull a held cracker, take an end of a placed one, or pick your own back up |
| G | Put down the cracker you're holding |
| Scroll | Rotate it while placing |
| E | Place it, or pull |
| X | Put it away, or let go while waiting. Once a pull starts, neither player can let go |
| `/crown` | Take off your paper crown |
| `/crackerclaim` | Collect prizes that didn't fit in your inventory |

## Advent calendar

1. Use the calendar item, or type `/advent` if the server hands them out.
2. Your character holds it up and the camera moves in.
3. Click the glowing door to open it.

Each door unlocks at midnight on its day, and admins choose whether missed doors can be caught up. Progress belongs to the character and resets each year, so a second calendar never pays out twice. Press **Esc** or right-click to put it away.

## Christmas tree

An admin places the tree and its chalkboard from the admin panel. Then:

1. Target the tree and select **Give to the Christmas tree**. Only the things you have are listed.
2. Each goal the tree reaches lights up more of it, for every player.
3. Once a goal is reached, target the tree again and select **Collect tree rewards**. Rewards wait for players who were offline.

Use a **Tree bauble** near the tree to hang it. Baubles can be won from crackers and the calendar, and stay on the tree until a new one is started. The event ends when the final goal is reached. The top givers then receive a bonus.

## Admin panel

Open it with `/christmas`. Access requires the `bakery_christmas.admin` ace, or your license in `Config.Admin.Licenses`. Choose an activity on the left, then a tab.

![Crackers in the admin panel](docs/images/crackers.png)

| Loot pools | Jokes |
| --- | --- |
| ![Loot pools](docs/images/loot-pools.png) | ![Jokes](docs/images/jokes.png) |
| **Settings** | **Live** |
| ![Settings](docs/images/settings.png) | ![Live view](docs/images/live.png) |

| Activity | Tabs |
| --- | --- |
| Christmas crackers | **Live** pulls and placed crackers · **Crackers**, each with a look and a loot pool, plus a **Test** pull against an NPC · **Loot pools** · **Jokes** · **Settings** |
| Advent calendar | **Live** progress · **Doors**, each with set prizes or a loot pool, plus the bonus · **Loot pools** · **Settings** for the item, free calendars, catching up and the clock |
| Christmas tree | **Overview** of progress, and placing the tree and board · **Givers** · **Goals** · **Donations** · **Loot pools** · **Settings** for the daily limit, baubles, the top bonus and starting a new tree |

The tree and its board are placed by aiming at the ground: scroll to rotate, **E** to confirm. Set **Crown item** to `paper_crown` to give players their crown as an item. It keeps its colour on inventories that kq_link passes metadata to, such as ox_inventory.

## Configuration

Most options live in the admin panel. `config.lua` holds the ones that need a restart, each with a comment:

| Option | Default | Description |
| --- | --- | --- |
| `Config.Debug` | `false` | Testing tools for admins |
| `Config.Commands` | | Player command names |
| `Config.Keys` | E, G, X | Keys for pulling, placing and letting go |
| `Config.Boxes` | `cracker_box` | Items that open into crackers |
| `Config.Confetti` | `90` pieces | Amount and duration of the confetti |
| `Config.Tree` | | Draw distances and how close players must be to the tree |
| `Config.Defaults` | | Starting values for everything in the panel |

### Testing

With `Config.Debug = true`, admins get `/crackerdebug` (pull against a local NPC), `/adventdebug` (pretend it's another day) and `/treedebug` (add points or jump to a goal). Each is documented in `config.lua`. Debug mode hands out real prizes, so keep it off on a live server.

## Developers

Server events:

```lua
-- after every pull, except tests
AddEventHandler('bakery_christmas:pulled', function(winner, loser, result, crackerId) end)

-- a calendar door was opened
AddEventHandler('bakery_christmas:advent:opened', function(player, day, prizes, bonus) end)

-- the tree reached a goal; finished is true for the last one
AddEventHandler('bakery_christmas:tree:stage', function(stage, finished) end)

-- a player gave to the tree
AddEventHandler('bakery_christmas:tree:gave', function(player, donationId, amount, points) end)

-- a prize of type "event" named my_prize; otherPlayer is nil outside crackers
AddEventHandler('bakery_christmas:reward:my_prize', function(player, otherPlayer, prize) end)
```

Always listen with `AddEventHandler`. `RegisterNetEvent` would let any client trigger them.

Framework, inventory, money, notification and target code is isolated in `bridge/`.

To rebuild the interface, install Node.js and run this in `web`:

```sh
npm ci
npm run build
```

## Troubleshooting

| Problem | Solution |
| --- | --- |
| Props are invisible, have no collision, or don't animate | Reconnect. Models and animations load fully on join |
| Using an item does nothing | Check the item name matches the panel, and the folder is named `bakery_christmas` |
| No target option | Check targeting in kq_link, and move closer |
| `/christmas` says you don't have access | Add the ace from the installation steps |
| Debug commands do nothing | Set `Config.Debug = true` and restart the resource |
| The chalkboard is blank | Move within 30 m. The leaderboard only renders up close |
| Every crown item is red | Your inventory doesn't receive metadata through kq_link, or the item was spawned in |

## AI disclaimer

The 3D props, textures, animations and sounds in this resource were generated with AI by Claude (Anthropic), which also wrote the scripts that build them. Item images are renders of those props.

## Contributors

- [TheMuffinMann324](https://github.com/TheMuffinMann324): author
- [Claude](https://claude.com/claude-code) (Anthropic): code, interface, props, animations and sounds

## License

Copyright (C) 2026 Bakery. Licensed under the [GNU General Public License v3.0](LICENSE).
