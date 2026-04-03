fx_version 'cerulean'
game 'rdr3'
rdr3_warning 'I acknowledge that this is a prerelease build of RedM, and I am aware my resources *will* become incompatible once RedM ships.'

author 'Your Server'
description 'Bag detection via playerskin.clothes accessories hash (console only)'
version '1.0.1'

client_scripts {
    'client.lua'
}

shared_scripts { 
    'config.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua', -- IMPORTANT: provides global MySQL.*.await
    'server.lua'
}

dependencies {
    'rsg-core',
    'oxmysql',
}
