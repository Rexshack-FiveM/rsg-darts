# rsg-darts: documentation

## What comes from the game
From `darts.c`, `am_darts.c` and `launcher_darts.c`: the places of the boards at Yellow Jack and Tequi-la-la, the sizes of all rings, the order of the numbers, 301 with double out, legs and sets, the throw for the bull, where the players stand, the camera, the reticle, the flight of the dart and the sounds.

The clubhouse board is not written there directly. It was worked out from the place of its scoreboard; the same sum gives exactly the known board at Yellow Jack. When the game has no board at a place, one is hung up.

Written for this resource: the score panel, the sway of the hand, the bets and the page. The game's cutscenes before and after a game are not used.

## Configuration (`shared/config.lua`)
| Setting | What it does |
|---|---|
| `Boards` | Place and heading of each dartboard (of the board, not of a player) |
| `Blip` | Icon on the map, `false` for none |
| `MaxBet`, `DefaultBet`, `PayWith` | Bet for each player: up to $5,000, cash. `MaxBet = 0` turns bets off |
| `Points`, `DoubleOut` | 301, and whether the last dart must be a double or the bull |
| `Legs`, `Sets` | The choices for the number needed to win |
| `ShotSeconds`, `MaxTimeouts` | 30 seconds for a dart, three in a row too late loses |
| `Practice` | One player may throw a leg alone |
| `Aim` | Speed of the mouse and controller, sway of the hand, steadying |
| `Scatter` | Random spread the server adds to each dart |
| `WaitMinutes`, `WaitRange`, `PlayRange`, `WatchRange`, `AnnounceRange` | Waiting and distances |
| `PanelPosition`, `LeaveCommand`, `LogResults`, `LogMinimum` | Panel, command and log |

Too hard or too easy? Change `Aim.sway` first, then `Scatter`.

## Security
- A player's game only sends where it aims. The server adds the scatter, works out where the dart lands and keeps the score. A changed game could aim perfectly; with the default scatter it would still hit the treble 20 only about half the time.
- The server checks whose turn it is, the number of the dart, the distance to the board and the time between darts.
- The accepting player accepts one certain offer; the bet cannot be changed under their hands.
- Both bets are taken together or not at all. The winner is paid by citizen ID, also when they have just left. When the resource stops, both bets are paid back. A crash of the whole server loses the bets of the games being played at that moment.

## Money
Bets are taken and paid as `transfer:darts` and given back as `transfer:darts_back`. No money is made or lost, so rsg-economy does not count it and darts are not in the automatic balance. There is no fee for the house.

## Exports
Server: `exports['rsg-darts']:IsPlaying(src)` is true while the player is in a game.

## Permissions and tables
None.

## To check in game
1. Each place: is the board there, does the target work, and is the clubhouse door open? The Lost MC members there may be hostile.
2. Aiming: is the mouse speed right (`Config.Aim.speed`), is the difficulty right, and does the dart land where the panel says?
3. Do the players stand well, and does the throwing animation look right? The animation names are from the game's own list, but how they look together was not checked.
4. The dart: size, direction and depth in the board, and the sounds.
5. Two players: the turns, the panel, the bet, giving up, and what a bystander sees.
6. Push-to-talk and the chat while aiming.

## Discord log
Channel `darts` (`set rsg_webhook_darts`). Event: `result`. Switches: `Config.LogResults`, `Config.LogMinimum`.

## 1.0.1: clean-up
Less work for every frame while aiming. Nothing else changes.

## Support
- https://buymeacoffee.com/rexshack
- https://rexshack.tebex.store
