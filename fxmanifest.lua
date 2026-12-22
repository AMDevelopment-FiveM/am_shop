shared_script '@ElectronAC/src/include/shared.lua'
fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'am_shop'
author 'AM Development'
description 'Konfigurerbare butikker med indkøbskurv'
version '2.3.0'

dependencies { '/onesync', 'es_extended', 'ox_lib', 'ox_inventory', 'ox_target'}
shared_scripts { '@ox_lib/init.lua', 'config.lua' }
client_script 'client.lua'
server_script 'server.lua'

ui_page 'web/index-v22.html'
files { 'web/index-v22.html', 'web/style-v22.css', 'web/app-v22.js', 'web/assets/products.png', 'web/assets/basket.png', 'web/assets/extra.png', 'web/assets/payment-card.svg', 'web/assets/payment-coins.svg', 'web/assets/store-logo.png', 'web/assets/ammu-nation-logo.svg', 'web/assets/*.webp' }
