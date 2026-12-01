fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'bakery_christmascrackers'
author 'Bakery'
description 'Christmas crackers - place them, hold one out, and pull them with another player'
version '1.0.1'

ui_page 'web/dist/index.html'

files {
    'web/dist/index.html',
    'web/dist/assets/*',
    'web/dist/props/*',
    'web/dist/sounds/*',
}

data_file 'DLC_ITYP_REQUEST' 'stream/bcc_props.ytyp'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared/utils.lua',
    'shared/props.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/nui.lua',
    'client/world.lua',
    'client/effects.lua',
    'client/pull.lua',
    'client/hold.lua',
    'client/placed.lua',
    'client/debug.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server.lua',
    'server/db.lua',
    'server/data.lua',
    'server/rewards.lua',
    'server/crackers.lua',
    'server/pulls.lua',
    'server/debug.lua',
    'server/admin.lua',
    'server/main.lua',
}

dependencies {
    '/onesync',
    'ox_lib',
    'oxmysql',
    'kq_link',
}

escrow_ignore {
    'config.lua',
    'shared/*.lua',
    'bridge/*.lua',
}
