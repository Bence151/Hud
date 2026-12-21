fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'esx_hud'
description 'Minimalista, teljesen testreszabható ESX HUD övvel és tempomattal'
version '1.0.0'

shared_script '@esx_adminduty/guard.lua'

shared_script 'config.lua'
client_script 'client/main.lua'
server_scripts { '@oxmysql/lib/MySQL.lua', 'server/main.lua' }
shared_script '@esx_adminduty/guard.lua'
ui_page 'html/index.html'
files { 'html/index.html', 'html/style.css', 'html/script.js', 'html/admin.css', 'html/admin.js' }

dependencies { 'es_extended', 'oxmysql' }
