fx_version 'cerulean'
game 'gta5'
name 'rsg-puzzles'
author 'RexShack'
version '1.0.0'
repository 'https://github.com/Rexshack-FiveM/rsg-puzzles'
description 'RSG hacking puzzles for FiveM for GTA V Enhanced: line up the blocks of a circuit board, or arrange letters to find a password. Other resources use them through exports'
shared_scripts { '@rsg-core/shared/locale.lua', '@rsg-core/shared/callback.lua', 'shared/config.lua' }
client_scripts { 'client/main.lua' }
server_scripts { 'shared/words.lua', 'server/main.lua' }
ui_page 'html/index.html'
files { 'html/*', 'locales/*.json' }
dependencies { 'rsg-core' }
