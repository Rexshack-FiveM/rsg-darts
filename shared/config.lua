Config = {}
Config.UseTarget = true      -- rsg-target at the board; without it a prompt and the E key are used

-- The boards. coords and heading are those of the dartboard itself (the prop prop_dart_bd_cab_01), not of a player.
-- The first two are written in the game's own scripts. The third is worked out from the place of its scoreboard there.
-- Where the game has no board at that place, one is hung up.
Config.Boards = {
    { id = 'yellowjack', name = 'Yellow Jack', coords = vector3(1992.2932, 3050.5828, 47.9897), heading = 57.783 },
    { id = 'tequilala', name = 'Tequi-la-la', coords = vector3(-572.0407, 294.1958, 79.9374), heading = -0.09 },
    { id = 'lostmc', name = 'Lost MC Clubhouse', coords = vector3(989.1296, -100.3972, 75.5817), heading = 222.568 },
}
Config.Blip = { sprite = 103, colour = 0, scale = 0.7 } -- icon on the map, false for none

-- The bet: each player puts in this much, the winner takes both.
Config.MaxBet = 5000         -- dollars; 0 turns bets off
Config.DefaultBet = 100
Config.PayWith = 'cash'      -- 'cash' or 'bank'

-- The game.
Config.Points = 301
Config.DoubleOut = true      -- the last dart of a leg has to be a double or the bull (50), as in the game's own darts
Config.Legs = { 1, 2, 3 }    -- legs needed to win a set, to choose from
Config.Sets = { 1, 2, 3 }    -- sets needed to win the game, to choose from
Config.ShotSeconds = 30      -- time for one dart; too late counts as a miss
Config.MaxTimeouts = 3       -- this many in a row and the game is lost
Config.Practice = true       -- one player can throw a leg alone, without a bet

-- Aiming. The hand moves by itself and right click steadies it for a moment, once for each dart. All sizes are in metres on the board:
-- the board has a radius of 0.226, a treble or double is about 0.012 wide.
Config.Aim = {
    speed = 0.03,            -- how fast the mouse moves the aim
    pad = 0.18,              -- metres a second with a controller or W A S D
    sway = 0.022,            -- how far the hand moves
    steady = 0.25,           -- share of the sway that is left while steadying
    steadyMs = 1500,         -- how long that lasts
}
-- Added to every dart by the server, so nobody can hit exactly what they want, not even with a changed game.
Config.Scatter = 0.009

Config.WaitMinutes = 10      -- how long an open game waits for a second player
Config.WaitRange = 12.0      -- metres from the board the player who waits may go
Config.PlayRange = 9.0       -- farther than this from the board during a game means giving up
Config.WatchRange = 40.0     -- players this near see the darts fly
Config.AnnounceRange = 25.0  -- players this near are told that somebody is looking for an opponent, 0 for nobody
Config.PanelPosition = 'right' -- the score on the screen: 'right', 'left' or 'top-left'
Config.LeaveCommand = 'leavedarts' -- false for none (holding Backspace also works while you throw)

-- Discord log (rsg-core webhook channel "darts").
Config.LogResults = true     -- games with a bet
Config.LogMinimum = 100      -- from this bet on
