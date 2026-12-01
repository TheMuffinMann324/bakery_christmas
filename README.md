# Bakery Christmas

Three Christmas activities for FiveM, set up from one in-game admin panel.

| Hold one out | Pull | Snap |
| --- | --- | --- |
| ![A player holding a cracker out to another](docs/images/offer.jpg) | ![Two players pulling a cracker, with the tug of war bar](docs/images/tug.jpg) | ![The torn cracker, confetti and the prizes added to the inventory](docs/images/snap.jpg) |

### Christmas crackers
Hold a cracker out to another player, or leave it on a table for anyone to grab. Tap to win the tug of war, and the winner gets the prizes.

### Advent calendar
Every character gets their own calendar. Hold it up and open today's door on the model, with prizes behind each one and a bonus for all 24.

### Christmas tree
The whole server decorates one tree together. Give money and items to light it up goal by goal, hang baubles for everyone to see, and get your name on the chalkboard.

All models, animations and sounds are included.

---

## Installation

**You need:** OneSync, [ox_lib](https://github.com/overextended/ox_lib/releases), [oxmysql](https://github.com/overextended/oxmysql/releases) and [kq_link](https://github.com/Kuzkay/kq_link/releases). kq_link connects your framework, inventory and target.

**1.** Put the folder in `resources` and name it `bakery_christmas`.

**2.** Add this to `server.cfg`, after your framework and inventory:

```cfg
ensure ox_lib
ensure oxmysql
ensure kq_link
ensure bakery_christmas

add_ace group.admin bakery_christmas.admin allow
```

**3.** Add the items for your inventory:

- **ox_inventory:** copy `install/ox_items.lua` into `ox_inventory/data/items.lua`
- **QBCore:** copy `install/qb_items.lua` into `qb-core/shared/items.lua`
- **ESX:** run `install/esx_items.sql` on your database

Then copy `install/images` into your inventory's image folder.

**4.** Restart the server. The database tables are made for you.

---

## How to play

### Crackers

1. Use a cracker to hold it out.
2. Another player targets you and picks **Pull the cracker**.
3. Both tap **E** until it snaps.

Or press **G** to put it down on a table. Scroll turns it and **E** places it. Two players then take an end each.

<img src="docs/images/result.jpg" alt="The result card with the prizes and the joke on a slip of paper" width="300">

### Advent calendar

1. Use the calendar, or type `/advent` to get one.
2. Click the glowing door.

A new door unlocks every midnight. **Esc** puts it away.

### Christmas tree

1. Target the tree and pick **Give to the Christmas tree**.
2. When a goal is reached, more of the tree lights up for everyone.
3. Target it again and pick **Collect tree rewards**.

Use a **Tree bauble** near the tree to hang it. Baubles come from crackers and the calendar.

### Commands

| Command | What it does |
| --- | --- |
| `/advent` | Hold up your advent calendar |
| `/crown` | Take off your paper crown |
| `/crackerclaim` | Collect prizes that didn't fit in your inventory |
| `/christmas` | Open the admin panel |

---

## Admin panel

Type `/christmas`. Pick an activity on the left, then a tab. Everything saves straight away, with no restart.

![Crackers in the admin panel](docs/images/crackers.png)

- **Crackers:** the crackers, their loot pools, the jokes, and a live view of every pull.
- **Advent calendar:** what's behind each door, the loot pools, and who has opened what.
- **Christmas tree:** place the tree and its chalkboard, then set the goals, what players can give, and the rewards.

To place the tree or board, aim at the ground: scroll turns it, **E** places it.

| Loot pools | Settings |
| --- | --- |
| ![Loot pools](docs/images/loot-pools.png) | ![Settings](docs/images/settings.png) |

---

## Configuration

Almost everything is in the admin panel. `config.lua` only holds what needs a restart, like command names, keys and draw distances, and each option has a comment.

**Testing on your own:** set `Config.Debug = true` and restart. Admins can then pull crackers against an NPC, change the calendar's date and add points to the tree. Turn it off on a live server, because the prizes are real.

---

## Troubleshooting

| Problem | Fix |
| --- | --- |
| Props are invisible or you walk through them | Reconnect to the server |
| Using an item does nothing | Check the folder is named `bakery_christmas` |
| No target option | Check targeting is set up in kq_link |
| No access to `/christmas` | Add the `add_ace` line from step 2 |
| The chalkboard is blank | Walk closer. It only draws within 30 m |

---

## Credits

- [TheMuffinMann324](https://github.com/TheMuffinMann324): author
- [Claude](https://claude.com/claude-code) (Anthropic): code, interface, props, animations and sounds

The 3D props, textures, animations and sounds were generated with AI by Claude, which wrote the scripts that build them.

## License

Copyright (C) 2026 Bakery. Licensed under the [GNU General Public License v3.0](LICENSE).
