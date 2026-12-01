fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'bakery_christmas'
author 'Bakery'
description 'Christmas activities - crackers to pull with other players, an advent calendar with doors that open, a community tree and snowmen to build'
version '2.2.0'

ui_page 'web/dist/index.html'

files {
    'web/dist/index.html',
    'web/dist/board.html',
    'web/dist/assets/*',
    'web/dist/props/*',
    'web/dist/props/snow/*',
    'web/dist/sounds/*',
}

data_file 'DLC_ITYP_REQUEST' 'stream/bcc_props.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/bad_props.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/bct_props.ytyp'
data_file 'DLC_ITYP_REQUEST' 'stream/bcs_props.ytyp'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'shared/utils.lua',
    'shared/props.lua',
    'shared/advent.lua',
    'shared/tree.lua',
    'shared/snowman.lua',
    'shared/snowman_more.lua',
}

client_scripts {
    'bridge/client.lua',
    'client/nui.lua',
    'client/world.lua',
    'client/effects.lua',
    'client/crackers/pull.lua',
    'client/crackers/hold.lua',
    'client/crackers/placed.lua',
    'client/crackers/debug.lua',
    'client/advent.lua',
    'client/tree.lua',
    'client/snowman.lua',
    'client/main.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'bridge/server.lua',
    'server/db.lua',
    'server/data.lua',
    'server/rewards.lua',
    'server/crackers/crackers.lua',
    'server/crackers/pulls.lua',
    'server/crackers/debug.lua',
    'server/advent/data.lua',
    'server/advent/advent.lua',
    'server/tree/data.lua',
    'server/tree/tree.lua',
    'server/snowman/data.lua',
    'server/snowman/snowman.lua',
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
