fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'bsrp-garage'
author 'BS Race'
description 'BSRP garage system — MySQL (bsrp_player_vehicles), works with bsrp-pdm'
version '2.0.0'

ui_page 'html/index.html'

shared_script 'config.lua'

client_scripts {
    'client/vehicles.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'server/main.lua',
}

files {
    'html/index.html',
    'html/style.css',
    'html/script.js',
    'data/garages.json',
}

dependencies {
    'oxmysql',
    'ox_target',
}
