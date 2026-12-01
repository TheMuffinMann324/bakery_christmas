# Bakery Christmas

Christmas activities for FiveM, set up in one admin panel.

- **Christmas crackers:** hold one out or leave it on a table, and pull it with another player.
- **Advent calendar:** every player's own calendar, with 24 doors that really open.
- **Christmas tree:** a community tree the whole server decorates together, with a chalkboard leaderboard.

| Hold one out | Pull | Snap |
| --- | --- | --- |
| ![A player holding a cracker out to another](docs/images/offer.jpg) | ![Two players pulling a cracker, with the tug of war bar](docs/images/tug.jpg) | ![The torn cracker, confetti and the prizes added to the inventory](docs/images/snap.jpg) |

## Features

- **Real props:** six cracker designs that tear into a big and a small half, six paper crowns, eight little toys and a box. All models are included.
- **Custom animations:** matched clips for holding, tugging, winning, losing and putting the crown on, kept in step for both players and everyone watching.
- **Two ways to pull:** held out to another player, or left on a table, counter or floor for anyone to take an end of.
- **Tug of war:** tap to pull the odds your way, or switch to pure luck.
- **Random contents:** crowns, jokes, confetti, toys, items, money, custom events and jackpots, rolled by the server.
- **Advent calendar:** players hold it up, the camera moves in, and the door to open glows. Click it and it swings open on the model. Every door has its own prizes or a roll from the calendar's own loot pools, with a bonus for opening all 24.
- **Christmas tree:** players give money and items to light it up goal by goal: lights, tinsel, presents, then the star. Baubles won from crackers and the calendar hang on it for everyone to see, and the leaderboard is chalked on a board beside it. Everyone who helped collects a reward for each goal, and the top givers get a bonus.
- **Admin panel:** activities down the side, each with its own tabs. Everything is edited in game.
- **Your target:** options go through kq_link, so they use the target you already have.

## Requirements

- FXServer with OneSync enabled
- [ox_lib](https://github.com/overextended/ox_lib/releases)
- [oxmysql](https://github.com/overextended/oxmysql/releases), connected to your database
- [kq_link](https://github.com/Kuzkay/kq_link/releases), set up for your framework, inventory and target

Your framework, inventory and target are whatever kq_link supports.

## Install

**1. Add the resource.** Put the folder in your server's `resources` folder. It must be named `bakery_christmas`. If you downloaded a ZIP from GitHub, remove `-main` from the folder name.

**2. Add it to `server.cfg`,** after your framework and inventory:

```cfg
ensure ox_lib
ensure oxmysql
ensure kq_link
ensure bakery_christmas

add_ace group.admin bakery_christmas.admin allow
```

**3. Add the items.**

| Inventory | Copy the contents of | Into |
| --- | --- | --- |
| ox_inventory | `install/ox_items.lua` | `ox_inventory/data/items.lua` |
| QBCore | `install/qb_items.lua` | `qb-core/shared/items.lua` |
| ESX | `install/esx_items.sql` | Run it on your database |

Then copy the pictures from `install/images` into your inventory's image folder (`ox_inventory/web/images` for ox_inventory).

**4. Restart the server.** Database tables are created automatically.

## Christmas crackers

1. Use a cracker to hold it out.
2. Someone else targets you and picks **Pull the cracker**.
3. Both of you tap to pull until it snaps.

<img src="docs/images/result.jpg" alt="The result card with the prizes and the joke on a slip of paper" width="320">

To share one at a table, put it down. The first player targets it, takes an end and waits. The second takes the other end.

| Control | What it does |
| --- | --- |
| Target | Pull a cracker someone holds out, take an end of a placed one, or pick yours back up |
| G | Put down the cracker you're holding |
| Scroll | Turn it while placing |
| E | Place it, or pull |
| X | Put it away, or let go while waiting for someone. Once the pull starts there's no letting go |
| `/crown` | Take your paper crown off |
| `/crackerclaim` | Collect prizes you had no room for |

## Advent calendar

1. Type `/advent` to get your calendar, if the server gives them out.
2. Use it. Your character holds it up and the camera moves in.
3. Click the glowing door.

A door opens at midnight on its day. Admins choose whether past doors can still be opened. Progress belongs to the character and starts over every year, so a second calendar never gives a second prize. **Esc** or right click puts it away.

## Christmas tree

An admin places the tree and its chalkboard from the panel. After that:

1. Target the tree and pick **Give to the Christmas tree**. You only see what you have.
2. Every goal the tree reaches lights a bit more of it up, for everyone.
3. Target it again and pick **Collect tree rewards** once a goal is reached. Rewards wait for you, so nobody misses out by being offline.

Use a **Tree bauble** near the tree to hang it. Baubles come from crackers and the calendar, and stay on the tree until a new one is started. The event ends when the last goal is reached.

## Admin panel

`/christmas` opens it. You need the `bakery_christmas.admin` ace, or your license in `Config.Admin.Licenses`. Pick an activity on the left, then a tab.

![Crackers in the admin panel](docs/images/crackers.png)

| Loot pools | Jokes |
| --- | --- |
| ![Loot pools](docs/images/loot-pools.png) | ![Jokes](docs/images/jokes.png) |
| **Settings** | **Live** |
| ![Settings](docs/images/settings.png) | ![Live view](docs/images/live.png) |

**Christmas crackers**

- **Live:** recent pulls and every placed cracker.
- **Crackers:** each one is an item with a look and a loot pool. **Test** pulls one against an NPC without using it up.
- **Loot pools, Jokes and Settings:** prizes and odds, the slips of paper, and how pulling works.

**Advent calendar**

- **Live:** who has opened what this year.
- **Doors:** what's behind each door, and the bonus. Set prizes or a loot pool.
- **Loot pools:** the calendar's own, separate from the crackers'.
- **Settings:** the item, free calendars, catching up, and the clock doors open by.

**Christmas tree**

- **Overview:** how far it's got. **Place** or **Move** the tree and the board by aiming at the ground, like putting a cracker down: scroll turns it, E places it.
- **Givers:** the top givers and the latest gifts.
- **Goals:** the points each one needs, what it lights up, and its reward.
- **Donations:** what players can give and how many points it's worth. Money given leaves the economy.
- **Loot pools and Settings:** the tree's own pools, the daily limit, baubles, the top bonus, and starting a new tree.

Set **Crown item** to `paper_crown` to also give players their crown as an item. It remembers its colour on inventories that kq_link can pass metadata to, such as ox_inventory.

## Settings

Most settings are in the panel. `config.lua` holds what needs a restart, with a comment on each option:

| Option | Default | What it does |
| --- | --- | --- |
| `Config.Debug` | `false` | Testing tools for admins |
| `Config.Commands` | | Names of the player commands |
| `Config.Keys` | E, G, X | Keys for pulling, placing and letting go |
| `Config.Boxes` | `cracker_box` | Items that open into crackers |
| `Config.Confetti` | `90` pieces | How much confetti, and for how long |
| `Config.Defaults` | | Starting values for everything in the panel |

### Testing alone

Set `Config.Debug = true` and restart the script. Admins can then use `/crackerdebug`, with a local NPC as the other player, `/adventdebug`, which pretends it's another day, and `/treedebug`, which adds points or jumps the tree to a goal. The commands are listed under `Config.Debug` in `config.lua`.

Debug crackers are free and hand out real prizes, so turn it back off on a live server.

## For developers

```lua
-- server: after every pull, except tests
AddEventHandler('bakery_christmas:pulled', function(winner, loser, result, crackerId) end)

-- server: a calendar door was opened
AddEventHandler('bakery_christmas:advent:opened', function(player, day, prizes, bonus) end)

-- server: the tree reached a goal. finished: it was the last one
AddEventHandler('bakery_christmas:tree:stage', function(stage, finished) end)

-- server: a player gave to the tree
AddEventHandler('bakery_christmas:tree:gave', function(player, donationId, amount, points) end)

-- server: a prize of type "event" named my_prize
AddEventHandler('bakery_christmas:reward:my_prize', function(player, otherPlayer, prize) end)     -- otherPlayer is nil from the calendar and the tree
```

Always use `AddEventHandler` for these. `RegisterNetEvent` would let any player trigger the prize from their own client.

The inventory, money, notification and target code is in `bridge/` if you need to connect something else.

To change the interface, install Node.js and run this in the `web` folder. It rebuilds `web/dist`:

```sh
npm ci
npm run build
```

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Crackers are invisible or nothing animates | Reconnect to the server. Models and animations only load fully when you join |
| Using a cracker does nothing | Check the item name matches the one in the panel and the folder is named `bakery_christmas` |
| No target option | Check targeting is set up in kq_link, and stand closer |
| `/christmas` says you don't have access | Add the ace from step 2 of the install |
| `/crackerdebug` does nothing | Set `Config.Debug = true` and restart the script |
| The tree or chalkboard has no collision, or doesn't show | Reconnect to the server, for the same reason |
| The chalkboard is blank | Get within 30 m of it. The leaderboard is only drawn up close |
| Every crown item is red | Your inventory isn't passed metadata by kq_link, or the item was spawned in |

## Moving from bakery_christmascrackers

Replace the old folder with this one and change these:

| Where | From | To |
| --- | --- | --- |
| `server.cfg` | `ensure bakery_christmascrackers` | `ensure bakery_christmas` |
| `server.cfg` | `bakery_christmascrackers.admin` | `bakery_christmas.admin` |
| ox_inventory items | `bakery_christmascrackers.use` | `bakery_christmas.use` |
| Your own scripts | `bakery_christmascrackers:` events | `bakery_christmas:` |
| Admin command | `/crackers` | `/christmas` |

Your crackers, pools, jokes, settings and placed crackers carry over. Add the new `advent_calendar` and `tree_bauble` items from `install`. Don't run both resources: they share props.

## AI disclaimer

The 3D props, textures, animations and sounds in this resource were generated with AI. They were made by Claude (Anthropic), which wrote the scripts that build them. Item images and catalogue pictures are renders of those props.

## Contributors

- [TheMuffinMann324](https://github.com/TheMuffinMann324): author
- [Claude](https://claude.com/claude-code) (Anthropic): code, interface, props, animations and sounds

## License

Copyright (C) 2026 Bakery. Licensed under the [GNU General Public License v3.0](LICENSE).
