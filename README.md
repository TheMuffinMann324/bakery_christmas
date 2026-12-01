# Bakery Christmas Crackers

Christmas crackers for FiveM. Players hold one out or leave it on a table, and pull it with someone else. It ends with a bang, a paper crown, a terrible joke and maybe a prize.

| Hold one out | Pull | Snap |
| --- | --- | --- |
| ![A player holding a cracker out to another](docs/images/offer.jpg) | ![Two players pulling a cracker, with the tug of war bar](docs/images/tug.jpg) | ![The torn cracker, confetti and the prizes added to the inventory](docs/images/snap.jpg) |

## Features

- **Real props:** six cracker designs that tear into a big and a small half, six paper crowns, eight little toys and a box. All models are included.
- **Custom animations:** matched clips for holding, tugging, winning, losing and putting the crown on, kept in step for both players and everyone watching.
- **Two ways to pull:** held out to another player, or left on a table, counter or floor for anyone to take an end of.
- **Tug of war:** tap to pull the odds your way, or switch to pure luck.
- **Random contents:** crowns, jokes, confetti, toys, items, money, custom events and jackpots, rolled by the server.
- **Admin panel:** crackers, loot pools, jokes, settings and a live view, all edited in game.
- **Your target:** options go through kq_link, so they use the target you already have.

## Requirements

- FXServer with OneSync enabled
- [ox_lib](https://github.com/overextended/ox_lib/releases)
- [oxmysql](https://github.com/overextended/oxmysql/releases), connected to your database
- [kq_link](https://github.com/Kuzkay/kq_link/releases), set up for your framework, inventory and target

Your framework, inventory and target are whatever kq_link supports.

## Install

**1. Add the resource.** Put the folder in your server's `resources` folder. It must be named `bakery_christmascrackers`. If you downloaded a ZIP from GitHub, remove `-main` from the folder name.

**2. Add it to `server.cfg`,** after your framework and inventory:

```cfg
ensure ox_lib
ensure oxmysql
ensure kq_link
ensure bakery_christmascrackers

add_ace group.admin bakery_christmascrackers.admin allow
```

**3. Add the items.**

| Inventory | Copy the contents of | Into |
| --- | --- | --- |
| ox_inventory | `install/ox_items.lua` | `ox_inventory/data/items.lua` |
| QBCore | `install/qb_items.lua` | `qb-core/shared/items.lua` |
| ESX | `install/esx_items.sql` | Run it on your database |

Then copy the pictures from `install/images` into your inventory's image folder (`ox_inventory/web/images` for ox_inventory).

**4. Restart the server.** Database tables are created automatically.

## How to use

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
| X | Put it away, or let go |
| `/crown` | Take your paper crown off |
| `/crackerclaim` | Collect prizes you had no room for |

## Admin panel

`/crackers` opens it. You need the `bakery_christmascrackers.admin` ace, or your license in `Config.Admin.Licenses`.

![Crackers in the admin panel](docs/images/crackers.png)

| Loot pools | Jokes |
| --- | --- |
| ![Loot pools](docs/images/loot-pools.png) | ![Jokes](docs/images/jokes.png) |
| **Settings** | **Live** |
| ![Settings](docs/images/settings.png) | ![Live view](docs/images/live.png) |

- **Live:** recent pulls and every placed cracker.
- **Crackers:** each one is an item with a look and a loot pool. **Test** pulls one against an NPC without using it up.
- **Loot pools:** weighted prizes, who gets them, and the odds of a crown, a joke and a big confetti burst.
- **Jokes** and **Settings:** tug strength, timings, limits, crowns and more. Changes apply as soon as you save.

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

Set `Config.Debug = true` and restart the script. Admins can then use `/crackerdebug`, with a local NPC as the other player. The commands are listed under `Config.Debug` in `config.lua`.

Debug crackers are free and hand out real prizes, so turn it back off on a live server.

## For developers

```lua
-- server: after every pull, except tests
AddEventHandler('bakery_christmascrackers:pulled', function(winner, loser, result, crackerId) end)

-- server: a prize of type "event" named my_prize
AddEventHandler('bakery_christmascrackers:reward:my_prize', function(player, otherPlayer, prize) end)
```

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
| Using a cracker does nothing | Check the item name matches the one in the panel and the folder is named `bakery_christmascrackers` |
| No target option | Check targeting is set up in kq_link, and stand closer |
| `/crackers` says you don't have access | Add the ace from step 2 of the install |
| `/crackerdebug` does nothing | Set `Config.Debug = true` and restart the script |
| Every crown item is red | Your inventory isn't passed metadata by kq_link, or the item was spawned in |

## AI disclaimer

The 3D props, animations and sounds in this resource were generated with AI. They were made by Claude (Anthropic), which wrote the scripts that build them. Item images and catalogue pictures are renders of those props.

## Contributors

- [TheMuffinMann324](https://github.com/TheMuffinMann324): author
- [Claude](https://claude.com/claude-code) (Anthropic): code, interface, props, animations and sounds

## License

Copyright (C) 2026 Bakery. Licensed under the [GNU General Public License v3.0](LICENSE).
