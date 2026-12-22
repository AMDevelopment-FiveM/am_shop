local opened, opening, busy
local targetPaused = false
local blips = {}
local targets, ownedPeds = {}, {}
local targetResource = 'ox_target'
local robberyResource = 'kd_storerobbery'

local function robberyCashier(store)
    if GetResourceState(robberyResource) ~= 'started' then return nil end
    local ok, ped, phase, generation = pcall(function()
        return exports[robberyResource]:GetShopCashier(store.robberyId)
    end)
    if ok and ped and DoesEntityExist(ped) then return ped, phase, generation end
end

local function available(store, ped)
    if not ped or not DoesEntityExist(ped) or IsPedDeadOrDying(ped, true) then return false end
    if store.robberyId then
        local actual, phase = robberyCashier(store)
        return actual == ped and phase == 'idle'
    end
    return ownedPeds[store.id] == ped
end

local function canShop(store, ped)
    local player = PlayerPedId()
    return Config.StoreEnabled(store) and not opened and not opening and not busy
        and not IsEntityDead(player) and not IsPedInAnyVehicle(player, false)
        and #(GetEntityCoords(player) - store.pos) <= Config.CheckoutDistance
        and available(store, ped)
end

local function close()
    if not opened then return end
    opened = nil
    SetNuiFocusKeepInput(false)
    SetNuiFocus(false, false)
    SendNUIMessage({type='close'})
end

-- ox_target owns NUI focus while choosing an option. Never test that focus
-- in canInteract, or the option vanishes as soon as the cursor is enabled.
local function resumeTarget()
    if not targetPaused then return end
    targetPaused = false
    if GetResourceState(targetResource) == 'started' then
        exports[targetResource]:disableTargeting(false)
    end
end

local function open(store, ped)
    if not canShop(store, ped) then return end
    opening = true
    -- Return immediately to ox_target's NUI handler, before awaiting callbacks.
    CreateThread(function()
        local success, err = pcall(function()
            if GetResourceState(targetResource) ~= 'started' then return end
            exports[targetResource]:disableTargeting(true)
            targetPaused = true
            -- Let its raycast loop finish and release its own NUI focus.
            Wait(200)
            if IsNuiFocused() then return end

            local ok, result = pcall(lib.callback.await, 'am_shop:open', false, store.id)
            if not ok or not result or not result.ok then
                return lib.notify({type='error', description=result and type(result)=='table' and result.message or 'Kassen svarer ikke lige nu.'})
            end
            opening = false
            if IsNuiFocused() or not canShop(store, ped) then return end
            result.inventoryImagePath = GetConvar('inventory:imagepath', 'nui://ox_inventory/web/images')
            for _, item in ipairs(result.products or {}) do
                local itemOk, definition = pcall(function() return exports.ox_inventory:Items(item.inventoryId or item.id) end)
                if itemOk and type(definition) == 'table' then
                    local clientImage = type(definition.client) == 'table' and definition.client.image
                    local icon = clientImage or definition.image
                    if type(icon) == 'string' then item.inventoryImage = icon end
                end
            end
            if IsNuiFocused() or not canShop(store, ped) then return end
            opened = store
            SetNuiFocus(true, true)
            SetNuiFocusKeepInput(false)
            SendNUIMessage({type='open', shop=result})
        end)
        opening = false
        resumeTarget()
        if not success then
            if opened then close() end
            print(('[am_shop] Kunne ikke åbne butik: %s'):format(tostring(err)))
        end
    end)
end

RegisterNUICallback('close', function(_, cb)
    if not busy then close() end
    cb({ok=not busy})
end)

RegisterNUICallback('balance', function(data, cb)
    if not opened or type(data) ~= 'table' or type(data.session) ~= 'number' then return cb({ok=false}) end
    local ok, result = pcall(lib.callback.await, 'am_shop:balance', 500, data.session)
    cb(ok and type(result) == 'table' and result or {ok=false})
end)

RegisterNUICallback('checkout', function(data, cb)
    if not opened or busy then return cb({ok=false, retry=true, message='Kassen er ikke klar.'}) end
    busy = true
    local ok, result = pcall(lib.callback.await, 'am_shop:checkout', false, data)
    busy = false
    cb(ok and type(result) == 'table' and result or {ok=false, retry=true, message='Kassen svarede ikke. Tryk Betal igen.'})
end)

local function removeTarget(id)
    local entry = targets[id]
    if not entry then return end
    targets[id] = nil
    if GetResourceState(targetResource) == 'started' then
        exports[targetResource]:removeLocalEntity(entry.ped, entry.name)
    end
end

local function setTarget(store, ped, generation)
    local old = targets[store.id]
    if old and old.ped == ped and old.generation == generation then return end
    removeTarget(store.id)
    if not ped or not DoesEntityExist(ped) or GetResourceState(targetResource) ~= 'started' then return end
    local name = 'am_shop:open:' .. store.id
    exports[targetResource]:addLocalEntity(ped, {{
        name = name,
        icon = Config.Target.icon,
        label = Config.Target.label,
        distance = Config.Target.distance,
        canInteract = function(entity)
            return canShop(store, entity)
        end,
        onSelect = function(data)
            open(store, data.entity)
        end,
    }})
    targets[store.id] = { ped = ped, name = name, generation = generation, borrowed = store.robberyId ~= nil }
end

local function deleteOwned(id)
    removeTarget(id)
    local ped = ownedPeds[id]
    ownedPeds[id] = nil
    if ped and DoesEntityExist(ped) then DeleteEntity(ped) end
end

local retryAt = {}
local function spawnOwned(store)
    local cfg = store.ped
    if not cfg or (retryAt[store.id] or 0) > GetGameTimer() then return nil end
    local model = type(cfg.model) == 'number' and cfg.model or joaat(cfg.model)
    if not IsModelInCdimage(model) or not IsModelValid(model) or not IsModelAPed(model) then
        print(('[am_shop] Ugyldig ped-model: %s (%s)'):format(tostring(cfg.model), store.id))
        retryAt[store.id] = GetGameTimer() + 30000
        return nil
    end
    RequestModel(model)
    local deadline = GetGameTimer() + Config.Peds.modelTimeout
    while not HasModelLoaded(model) and GetGameTimer() < deadline do Wait(50) end
    if not HasModelLoaded(model) then
        SetModelAsNoLongerNeeded(model)
        retryAt[store.id] = GetGameTimer() + 10000
        return nil
    end
    local pos = cfg.pos
    if #(GetEntityCoords(PlayerPedId()) - store.pos) > Config.Peds.spawnDistance then
        SetModelAsNoLongerNeeded(model)
        return nil
    end
    local ped = CreatePed(4, model, pos.x, pos.y, pos.z - 1.0, pos.w, false, false)
    SetModelAsNoLongerNeeded(model)
    if ped == 0 or not DoesEntityExist(ped) then
        retryAt[store.id] = GetGameTimer() + 10000
        return nil
    end
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetEntityInvincible(ped, true)
    SetPedCanRagdoll(ped, false)
    FreezeEntityPosition(ped, true)
    ownedPeds[store.id] = ped
    return ped
end

-- Only stream our own peds. Robbery cashiers remain entirely owned by kd_storerobbery.
CreateThread(function()
    while true do
        local pos = GetEntityCoords(PlayerPedId())
        local nearest = math.huge
        for _, store in ipairs(Config.Stores) do
            local dist = #(pos - store.pos)
            if Config.StoreEnabled(store) then
                nearest = math.min(nearest, dist)
                if store.robberyId then
                    local ped, _, generation
                    if dist <= Config.Peds.despawnDistance then ped, _, generation = robberyCashier(store) end
                    setTarget(store, ped, generation)
                elseif store.ped then
                    local ped = ownedPeds[store.id]
                    if ped and (not DoesEntityExist(ped) or IsPedDeadOrDying(ped, true) or dist > Config.Peds.despawnDistance) then
                        deleteOwned(store.id)
                        ped = nil
                    end
                    if not ped and dist <= Config.Peds.spawnDistance then ped = spawnOwned(store) end
                    setTarget(store, ped)
                end
            else
                deleteOwned(store.id)
            end
        end
        Wait(nearest <= Config.Peds.despawnDistance and 500 or 1500)
    end
end)

-- Keep the existing automatic close when a player leaves the checkout area.
CreateThread(function()
    while true do
        if opened and not busy then
            local player = PlayerPedId()
            local entry = targets[opened.id]
            if IsEntityDead(player) or IsPedInAnyVehicle(player, false)
                or #(GetEntityCoords(player) - opened.pos) > Config.CheckoutDistance
                or not entry or not available(opened, entry.ped) then
                close()
            end
        end
        Wait(opened and 250 or 750)
    end
end)

CreateThread(function()
    if Config.Blips then
        local category = Config.BlipCategory
        if category and category.id >= 12 and category.id <= 133 then
            AddTextEntry('BLIP_CAT_' .. category.id, category.name)
        end
        for _, store in ipairs(Config.Stores) do
            local shop = Config.Shops[store.shopKey]
            local settings = shop.blip
            if Config.StoreEnabled(store) and settings and settings.enabled ~= false then
                local blip = AddBlipForCoord(store.pos.x, store.pos.y, store.pos.z)
                SetBlipSprite(blip, settings.id)
                SetBlipColour(blip, settings.colour)
                SetBlipScale(blip, settings.scale or 0.8)
                SetBlipDisplay(blip, 4)
                SetBlipAsShortRange(blip, true)
                SetBlipCategory(blip, settings.category or (category and category.id) or 1)
                BeginTextCommandSetBlipName('STRING')
                AddTextComponentSubstringPlayerName(shop.name)
                EndTextCommandSetBlipName(blip)
                blips[#blips + 1] = blip
            end
        end
    end
end)

AddEventHandler('onClientResourceStop', function(name)
    if name == robberyResource then
        for id, entry in pairs(targets) do
            if entry.borrowed then removeTarget(id) end
        end
        if opened and opened.robberyId and not busy then close() end
        return
    end
    if name == targetResource then
        targetPaused = false
        -- ox_target discards registrations on restart; the stream thread re-adds them.
        targets = {}
        return
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    resumeTarget()
    if opened then close() end
    for id in pairs(targets) do removeTarget(id) end
    for id in pairs(ownedPeds) do deleteOwned(id) end
    for _, blip in ipairs(blips) do RemoveBlip(blip) end
end)
