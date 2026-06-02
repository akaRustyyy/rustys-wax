fx_version 'cerulean'
game 'gta5'

lua54 'yes'

author 'akaRustyyy'
description 'Secure vehicle wax kit system using ox_lib, ox_target, ox_inventory, and Qbox made with Codex'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'shared/config.lua'
}

client_scripts {
    'client/client.lua'
}

server_scripts {
    'server/server.lua'
}

dependencies {
    'qbx_core',
    'ox_lib',
    'ox_target',
    'ox_inventory'
}
