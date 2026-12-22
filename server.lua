local ox = exports.ox_inventory
local ESX = exports.es_extended:getSharedObject()
local sessions, lastOpen = {}, {}
local stores, catalogs = {}, {}
local serial = 0

for key, shop in pairs(Config.Shops) do
    local catalog = {}
    for _, p in ipairs(shop.inventory) do
        local item = p.name
        assert(type(item) == 'string' and item:match('^[%w_%-]+$') and item ~= Config.CashItem and
            type(p.price) == 'number' and p.price >= 1 and p.price <= 1000000 and p.price % 1 == 0,
            ('AM Shop: Ugyldig vare eller pris i %s: %s'):format(key, tostring(item)))
        assert(not catalog[item], 'AM Shop: Dublet i ' .. key .. ': ' .. item)
        p.id = item
        catalog[item] = p
    end
    catalogs[key] = catalog
end
for _, store in ipairs(Config.Stores) do
    assert(not stores[store.id], 'AM Shop: Dublet: ' .. store.id)
    stores[store.id] = store
end

local function fail(message, extra)
    local result = extra or {}
    result.ok, result.message = false, message
    return result
end

local function near(id, store)
    -- Behold den eksisterende afstands-/betalingsvalidering. Et røveri lukker kassen.
    if store.robberyId then
        if GetResourceState('kd_storerobbery') ~= 'started' then return false end
        local ok, available = pcall(function()
            return exports.kd_storerobbery:IsShopCashierAvailable(store.robberyId)
        end)
        if not ok or available ~= true then return false end
    end
    local ped = GetPlayerPed(id)
    return ped ~= 0 and DoesEntityExist(ped) and GetEntityHealth(ped) > 0 and GetVehiclePedIsIn(ped, false) == 0
        and #(GetEntityCoords(ped) - store.pos) <= Config.CheckoutDistance
end

local function characterId(player)
    if not player then return nil end
    local identifier = player.identifier
    if (type(identifier) ~= 'string' or identifier == '') and type(player.getIdentifier) == 'function' then
        identifier = player.getIdentifier()
    end
    if type(identifier) == 'string' and identifier ~= '' then return identifier end
end

local function paymentBalance(id, player, method)
    local value
    if method == 'cash' and Config.Payment.cash and ox:Items(Config.CashItem) then
        value = ox:Search(id, 'count', Config.CashItem)
    elseif method == 'bank' and Config.Payment.bank then
        local account = player.getAccount('bank')
        value = account and account.money
    end
    if type(value) == 'number' and value == value and value > -math.huge and value < math.huge then
        return value
    end
end

lib.callback.register('am_shop:open', function(id, key)
    local store = type(key) == 'string' and stores[key]
    if not store or not Config.StoreEnabled(store) or not near(id, store) then return fail('Gå hen til kassen for at handle.') end
    local prev = sessions[id]
    if prev and prev.busy then return fail('Kassen er ved at behandle din betaling.') end
    local now = GetGameTimer()
    if lastOpen[id] and now - lastOpen[id] < 500 then return fail('Vent et øjeblik og prøv igen.') end
    lastOpen[id] = now
    local player = ESX.GetPlayerFromId(id)
    local holder = characterId(player)
    if not holder or not ox:GetInventory(id) then return fail('Din karakter eller dit inventory er ikke klar.') end
    local catalog, stocked = {}, {}
    for _, p in ipairs(Config.Shops[store.shopKey].inventory) do
        local def = ox:Items(p.id)
        if def then
            stocked[p.id] = p.id
            catalog[#catalog + 1] = {id=p.id, label=p.label or def.label or p.id, price=p.price, section=p.section or 'Diverse',
                art=p.art, image=p.image, inventoryId=p.id}
        end
    end
    if #catalog == 0 then return fail('Butikken har ingen varer lige nu.') end
    local payment = {
        cash = paymentBalance(id, player, 'cash') ~= nil,
        bank = paymentBalance(id, player, 'bank') ~= nil,
    }
    if not payment.cash and not payment.bank then return fail('Ingen betalingsmetoder er tilgængelige.') end
    serial = serial + 1
    sessions[id] = { serial = serial, holder = holder, store = store, stocked = stocked, untilAt = now + Config.SessionSeconds * 1000, order = 0 }
    return {
        ok = true, session = serial, name = store.name, district = store.district,
        theme = store.theme or 'market',
        products = catalog, currency = Config.Currency, maxItem = Config.MaxPerItem,
        maxBasket = Config.MaxBasket, payment = payment,
    }
end)

lib.callback.register('am_shop:balance', function(id, session)
    local s = sessions[id]
    local player = ESX.GetPlayerFromId(id)
    if not s or type(session) ~= 'number' or session ~= s.serial or characterId(player) ~= s.holder
        or GetGameTimer() > s.untilAt or not near(id, s.store) then
        return fail('Åbn butikken igen.')
    end
    return {ok=true, totals={
        cash=paymentBalance(id, player, 'cash'),
        bank=paymentBalance(id, player, 'bank'),
    }}
end)

local function prepare(id, s, cart)
    if type(cart) ~= 'table' then return end
    local lines, count, sum, weight, newSlots = {}, 0, 0, 0, 0
    local inv = ox:GetInventory(id)
    if not inv or type(inv.items) ~= 'table' or type(inv.slots) ~= 'number' then
        return nil, 'Dit inventory er ikke klar.'
    end
    local used, stack = 0, {}
    for _, entry in pairs(inv.items) do
        if entry.name then
            used = used + 1
            if type(entry.metadata) ~= 'table' or not next(entry.metadata) then stack[entry.name] = true end
        end
    end
    for name, qty in pairs(cart) do
        local p = type(name) == 'string' and catalogs[s.store.shopKey][name]
        if not p or type(qty) ~= 'number' or not math.tointeger(qty) or qty < 1 or qty > Config.MaxPerItem then return end
        local inventoryId = s.stocked[name]
        local def = inventoryId and ox:Items(inventoryId)
        if not def then return end
        count, sum, weight = count + qty, sum + p.price * qty, weight + (def.weight or 0) * qty
        if count > Config.MaxBasket then return end
        if def.stack == false then newSlots = newSlots + qty
        elseif not stack[inventoryId] then newSlots = newSlots + 1 end
        if not ox:CanCarryItem(id, inventoryId, qty) then return nil, 'Du har ikke plads til alle varerne.' end
        lines[#lines + 1] = {product = p, item = inventoryId, qty = qty, nonstack = def.stack == false}
    end
    if count == 0 then return end
    if newSlots > inv.slots - used or not ox:CanCarryWeight(id, weight) then
        return nil, 'Du har ikke plads til alle varerne.'
    end
    table.sort(lines, function(a,b) return a.product.id < b.product.id end)
    return lines, nil, sum
end

local function adjustPayment(id, player, method, delta, before)
    local ok, accepted = pcall(function()
        if method == 'cash' then
            if delta < 0 then return ox:RemoveItem(id, Config.CashItem, -delta) == true end
            return ox:AddItem(id, Config.CashItem, delta) == true
        end
        if delta < 0 then return player.removeAccountMoney('bank', -delta, 'AM Shop') ~= false end
        return player.addAccountMoney('bank', delta, 'AM Shop: retur') ~= false
    end)
    local after = paymentBalance(id, player, method)
    if ok and accepted and after and math.abs(after - before - delta) < 0.000001 then
        return true
    end
    -- Uændret saldo er et afvist træk; en uklar ændring skal afstemmes i stedet for at prøve igen.
    return false, not ok or after == nil or after ~= before
end

local function applyPayment(id, player, method, amount)
    local before = paymentBalance(id, player, method)
    if before == nil then return false, 'Betalingsmetoden er ikke tilgængelig.' end
    if before < amount then
        return false, method == 'cash' and 'Du har ikke nok kontanter.' or 'Der er ikke nok på kontoen.'
    end
    local confirmed, needsReview = adjustPayment(id, player, method, -amount, before)
    return confirmed, 'Pengene blev ikke trukket. Ingen varer blev udleveret.', needsReview
end

local function refund(id, player, method, amount)
    local before = paymentBalance(id, player, method)
    if before == nil then return false end
    return adjustPayment(id, player, method, amount, before)
end

local function copy(t)
    if type(t) ~= 'table' then return t end
    local cloned = {}
    for k, v in pairs(t) do cloned[k] = copy(v) end
    return cloned
end

local function checkout(id, s, data)
    if data.method ~= 'cash' and data.method ~= 'bank' then return fail('Ugyldig betalingsmetode.') end
    local player = ESX.GetPlayerFromId(id)
    if sessions[id] ~= s or characterId(player) ~= s.holder or not Config.StoreEnabled(s.store) or GetGameTimer() > s.untilAt or not near(id, s.store) then
        return fail('Gå hen til kassen igen.')
    end
    local lines, reason, total = prepare(id, s, data.cart)
    if not lines then return fail(reason or 'Kurven er tom eller indeholder ugyldige varer.') end
    local paid, issue, needsReview = applyPayment(id, player, data.method, total)
    if not paid then
        if not needsReview then return fail(issue) end
        local reference = s.serial .. '-' .. data.order
        print(('[am_shop] UKLAR BETALING: spiller=%s køb=%s beløb=%d metode=%s')
            :format(id, reference, total, data.method))
        return fail(('Trækket kunne ikke bekræftes. Ingen varer udleveret. Kontakt staff med nr. %s.'):format(reference),
            { reference=reference, review=true })
    end
    local delivered, charged = {}, 0
    for _, line in ipairs(lines) do
        local p = line.product
        local batch = line.nonstack and 1 or line.qty
        for _ = 1, line.qty // batch do
            local ok, success = pcall(function() return ox:AddItem(id, line.item, batch, copy(p.metadata)) end)
            if not ok or not success then break end
            delivered[p.id] = (delivered[p.id] or 0) + batch
            charged = charged + p.price * batch
        end
    end
    local returned = total - charged
    if returned > 0 then
        local ok, success = pcall(refund, id, player, data.method, returned)
        if not ok or not success then
            print(('[am_shop] MANUEL REFUSION: spiller=%s session=%d køb=%d beløb=%d metode=%s')
                :format(id, s.serial, data.order, returned, data.method))
            return fail(('Nogle varer blev ikke leveret. Kontakt staff med kvittering %d-%d for refundering.'):format(s.serial, data.order),
                { delivered = delivered, charged = total, reference = s.serial .. '-' .. data.order, review = true })
        end
    end
    if charged == 0 then return fail('Varerne kunne ikke leveres. Hele beløbet er returneret.') end
    return {
        ok = true, delivered = delivered, charged = charged, refunded = returned,
        reference = s.serial .. '-' .. data.order, method = data.method,
        partial = returned > 0,
    }
end

lib.callback.register('am_shop:checkout', function(id, data)
    local s = sessions[id]
    if type(data) ~= 'table' or not s or data.session ~= s.serial then
        return fail('Åbn butikken igen.', { reopen = true })
    end
    local player = ESX.GetPlayerFromId(id)
    if characterId(player) ~= s.holder then return fail('Åbn butikken igen.', { reopen = true }) end
    if s.busy then return fail('Betalingen behandles stadig.', { retry = true }) end
    if s.result and data.order == s.order then return s.result end
    if type(data.order) ~= 'number' or data.order ~= s.order + 1 or GetGameTimer() > s.untilAt then
        return fail('Åbn butikken igen.', { reopen = true })
    end
    s.busy = true
    local ok, result = pcall(function()
        if not Config.StoreEnabled(s.store) or not near(id, s.store) then return fail('Du skal stå ved en aktiv butikskasse.') end
        return checkout(id, s, data)
    end)
    if not ok then
        print(('[am_shop] Fejl ved køb %d-%d (spiller %d): %s'):format(s.serial, data.order, id, tostring(result)))
        result = fail(('Kassen kunne ikke bekræfte købet. Kontakt staff med nummer %d-%d.'):format(s.serial, data.order),
            { reference = s.serial .. '-' .. data.order, review = true })
    end
    s.busy, s.order, s.result = false, data.order, result
    return result
end)

AddEventHandler('playerDropped', function()
    sessions[source], lastOpen[source] = nil, nil
end)
