Config = {}
Config.Currency = 'DKK'
Config.CashItem = 'money'
Config.Payment = { cash = true, bank = true }
-- Target må nå over disken; serverens oprindelige kasseafstand bevares.
Config.Target = { distance = 3.0, label = 'Åbn butik', icon = 'fa-solid fa-basket-shopping' }
Config.Peds = { spawnDistance = 60.0, despawnDistance = 85.0, modelTimeout = 5000 }
Config.CheckoutDistance = 3.0
Config.SessionSeconds = 600
Config.MaxPerItem = 20
Config.MaxBasket = 50
Config.Blips = true

Config.BlipCategory = { id = 1, name = 'Butikker' }

Config.PriceMultiplier = 1.0
local function price(value)
    return math.max(1, math.floor(value * Config.PriceMultiplier + 0.5))
end

-- robberyId = præcist id i kd_storerobbery/config_stores.lua (ingen ekstra ped).
-- ped.pos = vec4(x, y, z, heading), z i samme højde som spillerkoordinater.
-- Ret ped.pos efter dit MLO; pos er fortsat kundens kasseposition til servervalidering.
Config.Shops = {
    Supermarked = {
        enabled = true,
        name = 'Supermarked',
        theme = 'market',
        blip = { id = 52, colour = 2, scale = 0.8, enabled = true },
        inventory = {
            { name = 'rullepapir', price = price(10), label = 'Rullepapir', section = 'Diverse', art = 'bag' },
            { name = 'pose', price = price(50), label = 'Pose', section = 'Diverse', art = 'bag' },
            { name = 'strips', price = price(50), label = 'Strips', section = 'Diverse', art = 'bag' },
            { name = 'tacos', price = price(20), label = 'Tacos', section = 'Mad & Snacks', art = 'hotdog' },
            { name = 'sandwich', price = price(35), label = 'Sandwich', section = 'Mad & Snacks', art = 'sandwich' },
            { name = 'kebab', price = price(50), label = 'Kebab', section = 'Mad & Snacks', art = 'sandwich' },
            { name = 'pdonut', price = price(50), label = 'Donut', section = 'Mad & Snacks', art = 'donut' },
            { name = 'chipssalt', price = price(50), label = 'Saltchips', section = 'Mad & Snacks', art = 'chips' },
            { name = 'tosti', price = price(50), label = 'Tosti', section = 'Mad & Snacks', art = 'sandwich' },
            { name = 'snikkel_candy', price = price(50), label = 'Snikkel Candy', section = 'Mad & Snacks', art = 'snack' },
            { name = 'coffee', price = price(20), label = 'Kaffe', section = 'Drikkevarer', art = 'coffee' },
            { name = 'orangejuice', price = price(15), label = 'Appelsinjuice', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'gocagola', price = price(20), label = 'Goca Gola', section = 'Drikkevarer', art = 'cola' },
            { name = 'milk', price = price(5), label = 'Mælk', section = 'Drikkevarer', art = 'water' },
            { name = 'water', price = price(20), label = 'Vand', section = 'Drikkevarer', art = 'water' },
            { name = 'sprunk', price = price(50), label = 'Sprunk', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'green_tea_lemonade', price = price(50), label = 'Grøn te-lemonade', section = 'Drikkevarer', art = 'coffee' },
            { name = 'manman_strawberry', price = price(50), label = 'ManMan Jordbær', section = 'Drikkevarer', art = 'cola' },
            { name = 'manman_mango', price = price(50), label = 'ManMan Mango', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'manman_grenade', price = price(50), label = 'ManMan Granatæble', section = 'Drikkevarer', art = 'cola' },
            { name = 'manman_dragon_fruit', price = price(50), label = 'ManMan Dragefrugt', section = 'Drikkevarer', art = 'cola' },
            { name = 'manman_coconut', price = price(50), label = 'ManMan Kokos', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'whiskey', price = price(50), label = 'Whiskey', section = 'Alkohol', art = 'cola' },
            { name = 'vodka', price = price(5), label = 'Vodka', section = 'Alkohol', art = 'water' },
            { name = 'beer', price = price(50), label = 'Øl', section = 'Alkohol', art = 'cola' },
            { name = 'beer_pindayho', price = price(50), label = 'Pindayho Beer', section = 'Alkohol', art = 'cola' },
            { name = 'beer_dignity', price = price(50), label = 'Dignity Beer', section = 'Alkohol', art = 'cola' },
        },
        locations = {
            { pos = vec3(1135.57678222656, -981.78125, 46.015798187255), district = 'Murrieta Heights', robberyId = 'liquor_elrancho' },
            { pos = vec3(375.1355, 327.5568, 103.5747), district = 'Vinewood', robberyId = '247_clinton' },
            { pos = vec3(2555.4856, 383.3025, 108.6312), district = 'Palomino Freeway', robberyId = '247_tataviam' },
            { pos = vec3(2677.5845, 3282.3970, 55.2495), district = 'Senora Freeway', robberyId = '247_senora' },
            { pos = vec3(1961.1262, 3742.7837, 32.3521), district = 'Sandy Shores', robberyId = '247_sandy' },
            { pos = vec3(1166.18151855469, 2709.35327148438, 37.75771484375), district = 'Route 68', robberyId = 'liquor_route68' },
            { pos = vec3(547.0941, 2669.2288, 42.1649), district = 'Harmony', robberyId = '247_harmony' },
            { pos = vec3(1730.6620, 6415.8745, 35.0456), district = 'Paleto Bay', robberyId = '247_chiliad' },
            { pos = vec3(-3243.8250, 1002.4189, 12.8391), district = 'Banham Canyon', robberyId = '247_chumash' },
            { pos = vec3(-2967.8818359375, 390.78662109375, 14.643314933776), district = 'Banham Canyon', robberyId = 'liquor_greatocean' },
            { pos = vec3(-3041.3140, 586.1468, 7.9173), district = 'Chumash', robberyId = '247_ineseno' },
            { pos = vec3(-1486.76574707031, -379.553985595703, 39.763387298584), district = 'Morningwood', robberyId = 'liquor_morningwood' },
            { pos = vec3(-1223.18127441406, -907.385681152344, 11.926346397399), district = 'Vespucci', robberyId = 'liquor_vespucci' },
            { pos = vec3(26.6887, -1345.6233, 29.5053), district = 'Strawberry', robberyId = '247_strawberry' },
        },
    },

    Tankstation = {
        enabled = true,
        name = 'LTD Tankstation',
        theme = 'gas',
        blip = { id = 52, colour = 3, scale = 0.8, enabled = true },
        inventory = {
            { name = 'rullepapir', price = price(10), label = 'Rullepapir', section = 'Diverse', art = 'bag' },
            { name = 'pose', price = price(50), label = 'Pose', section = 'Diverse', art = 'bag' },
            { name = 'strips', price = price(50), label = 'Strips', section = 'Diverse', art = 'bag' },
            { name = 'tacos', price = price(20), label = 'Tacos', section = 'Mad & Snacks', art = 'hotdog' },
            { name = 'sandwich', price = price(35), label = 'Sandwich', section = 'Mad & Snacks', art = 'sandwich' },
            { name = 'kebab', price = price(50), label = 'Kebab', section = 'Mad & Snacks', art = 'sandwich' },
            { name = 'pdonut', price = price(50), label = 'Donut', section = 'Mad & Snacks', art = 'donut' },
            { name = 'chipssalt', price = price(50), label = 'Saltchips', section = 'Mad & Snacks', art = 'chips' },
            { name = 'tosti', price = price(50), label = 'Tosti', section = 'Mad & Snacks', art = 'sandwich' },
            { name = 'snikkel_candy', price = price(50), label = 'Snikkel Candy', section = 'Mad & Snacks', art = 'snack' },
            { name = 'coffee', price = price(20), label = 'Kaffe', section = 'Drikkevarer', art = 'coffee' },
            { name = 'orangejuice', price = price(15), label = 'Appelsinjuice', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'gocagola', price = price(20), label = 'Goca Gola', section = 'Drikkevarer', art = 'cola' },
            { name = 'milk', price = price(5), label = 'Mælk', section = 'Drikkevarer', art = 'water' },
            { name = 'water', price = price(20), label = 'Vand', section = 'Drikkevarer', art = 'water' },
            { name = 'sprunk', price = price(50), label = 'Sprunk', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'green_tea_lemonade', price = price(50), label = 'Grøn te-lemonade', section = 'Drikkevarer', art = 'coffee' },
            { name = 'manman_strawberry', price = price(50), label = 'ManMan Jordbær', section = 'Drikkevarer', art = 'cola' },
            { name = 'manman_mango', price = price(50), label = 'ManMan Mango', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'manman_grenade', price = price(50), label = 'ManMan Granatæble', section = 'Drikkevarer', art = 'cola' },
            { name = 'manman_dragon_fruit', price = price(50), label = 'ManMan Dragefrugt', section = 'Drikkevarer', art = 'cola' },
            { name = 'manman_coconut', price = price(50), label = 'ManMan Kokos', section = 'Drikkevarer', art = 'sprunk' },
            { name = 'whiskey', price = price(50), label = 'Whiskey', section = 'Alkohol', art = 'cola' },
            { name = 'vodka', price = price(5), label = 'Vodka', section = 'Alkohol', art = 'water' },
            { name = 'beer', price = price(50), label = 'Øl', section = 'Alkohol', art = 'cola' },
            { name = 'beer_pindayho', price = price(50), label = 'Pindayho Beer', section = 'Alkohol', art = 'cola' },
            { name = 'beer_dignity', price = price(50), label = 'Dignity Beer', section = 'Alkohol', art = 'cola' },
        },
        locations = {
            { pos = vec3(-48.0340, -1756.4348, 29.4241), district = 'Davis', robberyId = 'ltd_davis' },
            { pos = vec3(1162.8302, -322.8044, 69.2081), district = 'Mirror Park', robberyId = 'ltd_mirrorpark' },
            { pos = vec3(1699.3513, 4924.3535, 42.0667), district = 'Grapeseed', robberyId = 'ltd_grapeseed' },
            { pos = vec3(-1821.7505, 793.1185, 138.1310), district = 'Richman Glen', robberyId = 'ltd_richman' },
            { pos = vec3(-708.0508, -913.3560, 19.2187), district = 'Little Seoul', robberyId = 'ltd_littleseoul' },
        },
    },

    DollarPills = {
        enabled = true,
        name = 'Dollar Pills',
        theme = 'dollar',
        blip = { id = 59, colour = 7, scale = 0.8, enabled = true },
        inventory = {
            { name = 'bag', price = price(25000), label = 'Taske', section = 'Diverse' },
            { name = 'rullepapir', price = price(10), label = 'Rullepapir', section = 'Diverse' },
            { name = 'hackerdevice', price = price(20000), label = 'Hacker Device', section = 'Elektronik' },
            { name = 'virus', price = price(20000), label = 'Virus', section = 'Elektronik' },
            { name = 'svejser', price = price(20000), label = 'Svejser', section = 'Værktøj' },
            { name = 'strips', price = price(50), label = 'Strips', section = 'Diverse' },
            { name = 'pose', price = price(50), label = 'Pose', section = 'Diverse' },
            { name = 'papkasse', price = price(170), label = 'Papkasse', section = 'Diverse' }, 
            { name = 'lockpick', price = price(9000), label = 'Dirk', section = 'Værktøj' },
            { name = 'spray', price = price(450), label = 'Spray', section = 'Diverse' },
            { name = 'spray_remover', price = price(1750), label = 'Sprayfjerner', section = 'Diverse' },
            { name = 'advanced_lockpick', price = price(10000), label = 'Avanceret dirk', section = 'Værktøj' },
            { name = 'safecracker', price = price(25000), label = 'Safecracker', section = 'Værktøj' },
            { name = 'plastikpose', price = price(100), label = 'Plastik pose', section = 'Diverse' },
        },
        locations = {
            { pos = vec3(68.7970, -1569.5527, 29.6978), district = 'Davis', ped = { model = 'cs_ashley', pos = vec4(68.7970, -1569.5527, 29.6978, 47.7609) } },
        },
    },

    DigitalDen = {
        enabled = true,
        name = 'DigitalDen',
        theme = 'digital',
        blip = { id = 521, colour = 27, scale = 0.8, enabled = true },
        inventory = {
            { name = 'iphone', price = price(20000), label = 'iPhone', section = 'Telefoner' },
            { name = 'oneplus', price = price(12000), label = 'OnePlus', section = 'Telefoner' },
            { name = 'samsung', price = price(8500), label = 'Samsung', section = 'Telefoner' },
            { name = 'radio', price = price(7500), label = 'Radio', section = 'Kommunikation' },
        },
        locations = {
            { pos = vec3(-510.1996, 283.8357, 83.3757), district = 'Vinewood', ped = { model = 'cs_andreas', pos = vec4(-510.1996, 283.8357, 83.3757, 176.3064) } },
        },
    },

    DirtAndGrow = {
        enabled = true,
        name = 'Dirt & Grow',
        theme = 'grow',
        blip = { id = 52, colour = 25, scale = 0.8, enabled = true },
        inventory = {
            { name = 'watering_can', price = price(250), label = 'Vandkande', section = 'Haveudstyr' },
            { name = 'fertilizer', price = price(150), label = 'Gødning', section = 'Gødning' },
        },
        locations = {
            -- Foreløbig placering ved Grapeseed; tilpas efter dit map/MLO.
            { pos = vec3(2310.1113, 4885.1772, 41.8082), district = 'Grapeseed', ped = { model = 'a_m_m_farmer_01', pos = vec4(2310.1113, 4885.1772, 41.8082, 52.6473) } },
        },
    },

    Vabenbutik = {
        enabled = true,
        name = 'Våbenbutik',
        theme = 'armory',
        blip = { id = 110, colour = 1, scale = 0.8, enabled = true },
        inventory = {
            { name = 'WEAPON_KNIFE', price = price(7500), label = 'Kniv', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_SWITCHBLADE', price = price(9000), label = 'Springkniv', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_HATCHET', price = price(2500), label = 'Økse', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_MACHETE', price = price(12000), label = 'Machete', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_BAT', price = price(4500), label = 'Baseballbat', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_CROWBAR', price = price(1500), label = 'Koben', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_GOLFCLUB', price = price(1000), label = 'Golfkølle', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_WRENCH', price = price(1500), label = 'Skruenøgle', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_HAMMER', price = price(1500), label = 'Hammer', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_POOLCUE', price = price(1000), label = 'Billardkø', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_FLASHLIGHT', price = price(5000), label = 'Lommelygte', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_KNUCKLE', price = price(2500), label = 'Knojern', section = 'Nærkamp & udstyr' },
            { name = 'WEAPON_DAGGER', price = price(8500), label = 'Dolk', section = 'Nærkamp & udstyr' },
        },
        locations = {
            { pos = vec3(1682.0232, 3771.8521, 35.5897), district = 'Sandy Shores', ped = { model = 's_m_y_ammucity_01', pos = vec4(1681.6011, 3773.2415, 35.5897, 216.9552) } },
            { pos = vec3(250.0189, -45.6759, 69.9411), district = 'Hawick', ped = { model = 's_m_y_ammucity_01', pos = vec4(250.0189, -45.6759, 69.9411, 113.1950) } },
            { pos = vec3(845.7147, -1030.0677, 28.1949), district = 'La Mesa', ped = { model = 's_m_y_ammucity_01', pos = vec4(845.7147, -1030.0677, 28.1949, 42.1049) } },
            { pos = vec3(-330.2467, 6078.9414, 31.4548), district = 'Paleto Bay', ped = { model = 's_m_y_ammucity_01', pos = vec4(-330.2467, 6078.9414, 31.4548, 272.8784) } },
            { pos = vec3(-665.5286, -938.8754, 21.8293), district = 'Little Seoul', ped = { model = 's_m_y_ammucity_01', pos = vec4(-665.5286, -938.8754, 21.8293, 224.2817) } },
            { pos = vec3(-1308.4326, -390.1297, 36.6958), district = 'Morningwood', ped = { model = 's_m_y_ammucity_01', pos = vec4(-1308.4326, -390.1297, 36.6958, 127.0625) } },
            { pos = vec3(-1117.8208, 2693.6331, 18.5542), district = 'Route 68', ped = { model = 's_m_y_ammucity_01', pos = vec4(-1117.8208, 2693.6331, 18.5542, 265.0845) } },
            { pos = vec3(2571.1780, 297.8724, 108.7349), district = 'Palomino Freeway', ped = { model = 's_m_y_ammucity_01', pos = vec4(2571.1780, 297.8724, 108.7349, 47.0456) } },
            { pos = vec3(-3170.0056, 1083.2709, 20.8387), district = 'Chumash', ped = { model = 's_m_y_ammucity_01', pos = vec4(-3170.0056, 1083.2709, 20.8387, 294.2058) } },
            { pos = vec3(20.5518, -1107.8295, 29.7799), district = 'Pillbox Hill', ped = { model = 's_m_y_ammucity_01', pos = vec4(20.5518, -1107.8295, 29.7799, 159.6439) } },
        },
    },

}

Config.Stores = {}
local validThemes = { market=true, gas=true, dollar=true, digital=true, armory=true, grow=true }
for key, shop in pairs(Config.Shops) do
    assert(validThemes[shop.theme], 'AM Shop: Ugyldigt tema for ' .. key)
    for index, location in ipairs(shop.locations) do
        Config.Stores[#Config.Stores + 1] = {
            id = key .. ':' .. index,
            shopKey = key,
            pos = type(location) == 'table' and location.pos or location,
            district = type(location) == 'table' and (location.district or '') or '',
            name = shop.name,
            theme = shop.theme,
            robberyId = type(location) == 'table' and location.robberyId or nil,
            ped = type(location) == 'table' and location.ped or nil,
        }
    end
end

function Config.StoreEnabled(store)
    return Config.Shops[store.shopKey].enabled == true
end
