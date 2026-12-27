fx_version 'cerulean'
game 'gta5'
name 'rsg-darts'
author 'RexShack'
version '1.0.1'
repository 'https://github.com/Rexshack-FiveM/rsg-darts'
description 'RSG darts for FiveM for GTA V Enhanced: two players at a dartboard, 301 with legs and sets, and an optional bet the winner takes'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua' }
client_scripts { 'client/board.lua', 'client/main.lua', 'client/aim.lua' }
server_scripts { 'server/score.lua', 'server/main.lua', 'server/match.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core' }
