# rsg-darts
Darts for two players for the RSG FiveM framework (GTA V Enhanced): 301 with legs and sets, and an optional bet the winner takes.

## Where
The three dartboards the game's own darts scripts use, with an icon on the map:
- Yellow Jack (Sandy Shores)
- Tequi-la-la (West Vinewood)
- Lost MC Clubhouse (East Vinewood)

## How it works
1. Aim at the dartboard with rsg-target (hold Left Alt) and choose **Darts**.
2. Choose the bet (0 to $5,000 each, cash), the legs and the sets, and press **Find an opponent**. Players nearby get a message.
3. The other player uses the same board, sees the bet and accepts. Now both bets are taken.
4. Both throw one dart at the bull. Whoever is nearest to the middle begins; after that the players take turns at beginning a leg.
5. Three darts a turn, from 301 down to exactly 0. The last dart must be a double or the bull. Too many points, or 1 left: bust, and the turn does not count.
6. The winner gets both bets.

**Throwing:** the mouse aims, left click throws, right click steadies your hand for 1.5 seconds, once for each dart. With a controller: left stick, RT and LT. You have 30 seconds for each dart.

**Giving up:** hold Backspace while you throw, or type `/leavedarts`. Walking away, dying, leaving the server or letting the time run out three times in a row also loses the game and the bet.

**Practice alone** throws one leg without a bet.

## Install
1. Put `rsg-darts` in `resources` and add `ensure rsg-darts` after `rsg-carmeet` in server.cfg. It has no tables.
2. Needs rsg-core. Optional: rsg-target, rsg-police, rsg-anticheat, rsg-chat 1.2.14. rsg-ipl opens the clubhouse.

Settings: `shared/config.lua`.

## Test
One player can test aiming, scoring and the boards with **Practice alone**. Bets need two players. Nothing has been tested in game yet; see "To check in game" in DOCS.md.

## Discord log
Channel `darts`: `set rsg_webhook_darts "https://discord.com/api/webhooks/..."` in server.cfg (or the default `set rsg_webhook`). Logged: results of games with a bet of $100 or more (`Config.LogResults`, `Config.LogMinimum`).

## 1.0.1: clean-up
Less work for every frame while aiming. Nothing else changes.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store

## License
Copyright (C) 2026 RexShack. Released under the [GNU General Public License v3.0](LICENSE) (GPLv3).
