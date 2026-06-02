local activeWax = {}
local pendingWax = {}
local requestCooldowns = {}
local successCooldowns = {}
local itemToTier = {}

for tierKey, tier in pairs(Config.Tiers) do
    itemToTier[tier.item] = tierKey
end

local function debugPrint(message)
    if Config.Debug then
        print(('[rustys-wax] %s'):format(message))
    end
end

local function notify(source, data)
    TriggerClientEvent('ox_lib:notify', source, data)
end

local function isValidSource(source)
    return type(source) == 'number' and source > 0
end

local function getPlayer(source)
    if GetResourceState('qbx_core') ~= 'started' then return nil end

    return exports.qbx_core:GetPlayer(source)
end

local function getNow()
    return os.time()
end

local function isRateLimited(bucket, source, seconds)
    local now = getNow()
    local expires = bucket[source]

    if expires and expires > now then
        return true, expires - now
    end

    bucket[source] = now + seconds
    return false, 0
end

local function hasItem(source, itemName)
    if GetResourceState('ox_inventory') ~= 'started' then return false end

    local count = exports.ox_inventory:Search(source, 'count', itemName)
    return (count or 0) > 0
end

local function removeItem(source, itemName)
    if GetResourceState('ox_inventory') ~= 'started' then return false end

    local removed = exports.ox_inventory:RemoveItem(source, itemName, 1)
    return removed == true
end

local function hasRequiredGroup(source)
    if not Config.Apply.requireGroup then return true end
    if GetResourceState('qbx_core') ~= 'started' then return false end

    return exports.qbx_core:HasGroup(source, Config.Apply.groups) == true
end

local function getVehicleFromNetId(netId)
    if type(netId) ~= 'number' or netId <= 0 then return nil end

    local vehicle = NetworkGetEntityFromNetworkId(netId)
    if not vehicle or vehicle == 0 then return nil end
    if not DoesEntityExist(vehicle) or GetEntityType(vehicle) ~= 2 then return nil end

    return vehicle
end

local function getPlate(vehicle)
    return (GetVehicleNumberPlateText(vehicle) or ''):gsub('^%s+', ''):gsub('%s+$', '')
end

local function validateDistance(source, vehicle)
    local ped = GetPlayerPed(source)
    if not ped or ped == 0 or not DoesEntityExist(ped) then
        return false, 'Invalid player.'
    end

    local playerCoords = GetEntityCoords(ped)
    local vehicleCoords = GetEntityCoords(vehicle)
    local distance = #(playerCoords - vehicleCoords)

    if distance > Config.Apply.maxDistance then
        return false, 'You are too far away from the vehicle.'
    end

    return true
end

local function cleanupPending()
    local now = getNow()

    for source, data in pairs(pendingWax) do
        if data.expires <= now then
            pendingWax[source] = nil
        end
    end
end

local function cleanupWax()
    local now = getNow()

    for netId, data in pairs(activeWax) do
        local vehicle = getVehicleFromNetId(netId)
        local staleEntity = not vehicle
        local staleIdentity = false

        if vehicle and data.model and GetEntityModel(vehicle) ~= data.model then
            staleIdentity = true
        end

        if vehicle and data.plate and getPlate(vehicle) ~= data.plate then
            staleIdentity = true
        end

        if data.expires <= now or staleEntity or staleIdentity then
            if vehicle then
                Entity(vehicle).state:set('rustysWax', nil, true)
            end

            activeWax[netId] = nil
            TriggerClientEvent('rustys_wax:client:clearWaxedVehicle', -1, netId)
        end
    end
end

local function createSessionId(source)
    return ('%s:%s:%s'):format(source, getNow(), math.random(100000, 999999))
end

local function registerUsableItems()
    if GetResourceState('qbx_core') ~= 'started' then
        print('[rustys-wax] qbx_core is not started; usable wax items were not registered.')
        return
    end

    for itemName, tierKey in pairs(itemToTier) do
        exports.qbx_core:CreateUseableItem(itemName, function(source, item)
            local usedItem = item and item.name or itemName
            local resolvedTier = itemToTier[usedItem]

            if not resolvedTier then return end

            if not hasItem(source, usedItem) then
                notify(source, Config.Notifications.noItem)
                return
            end

            TriggerClientEvent('rustys_wax:client:useWaxItem', source, resolvedTier)
        end)

        debugPrint(('Registered usable item %s for tier %s'):format(itemName, tierKey))
    end
end

lib.callback.register('rustys_wax:server:getActiveWax', function()
    cleanupWax()
    return activeWax
end)

lib.callback.register('rustys_wax:server:beginWax', function(source, netId, tierKey)
    cleanupPending()

    if not isValidSource(source) then
        return {
            success = false,
            message = 'Invalid player.'
        }
    end

    if not getPlayer(source) then
        return {
            success = false,
            message = 'Player is not loaded.'
        }
    end

    if type(tierKey) ~= 'string' then
        return {
            success = false,
            message = 'Invalid wax request.'
        }
    end

    local limited, remaining = isRateLimited(requestCooldowns, source, Config.Apply.requestCooldown)
    if limited then
        return {
            success = false,
            message = ('Please wait %s seconds before trying again.'):format(remaining)
        }
    end

    if pendingWax[source] then
        return {
            success = false,
            message = 'You are already applying a wax kit.'
        }
    end

    local tier = Config.Tiers[tierKey]
    if not tier then
        return {
            success = false,
            message = 'Invalid wax tier.'
        }
    end

    if not hasRequiredGroup(source) then
        return {
            success = false,
            message = Config.Notifications.notAllowed.description
        }
    end

    local vehicle = getVehicleFromNetId(netId)
    if not vehicle then
        return {
            success = false,
            message = 'Invalid vehicle.'
        }
    end

    local closeEnough, distanceMessage = validateDistance(source, vehicle)
    if not closeEnough then
        return {
            success = false,
            message = distanceMessage
        }
    end

    if not hasItem(source, tier.item) then
        return {
            success = false,
            message = Config.Notifications.noItem.description
        }
    end

    local successLimited, successRemaining = successCooldowns[source] and successCooldowns[source] > getNow(), (successCooldowns[source] or 0) - getNow()
    if successLimited then
        return {
            success = false,
            message = ('Please wait %s seconds before waxing another vehicle.'):format(successRemaining)
        }
    end

    local sessionId = createSessionId(source)

    pendingWax[source] = {
        sessionId = sessionId,
        tierKey = tierKey,
        netId = netId,
        model = GetEntityModel(vehicle),
        plate = getPlate(vehicle),
        expires = getNow() + Config.Apply.pendingTimeout
    }

    return {
        success = true,
        sessionId = sessionId
    }
end)

lib.callback.register('rustys_wax:server:finishWax', function(source, sessionId, passed)
    cleanupPending()

    if not isValidSource(source) then
        return {
            success = false,
            message = 'Invalid player.'
        }
    end

    if not getPlayer(source) then
        return {
            success = false,
            message = 'Player is not loaded.'
        }
    end

    if type(sessionId) ~= 'string' then
        return {
            success = false,
            message = 'Invalid wax session.'
        }
    end

    local pending = pendingWax[source]
    pendingWax[source] = nil

    if not pending or pending.sessionId ~= sessionId then
        return {
            success = false,
            message = 'Wax session expired.'
        }
    end

    if passed ~= true then
        return {
            success = false,
            message = Config.Notifications.failed.description
        }
    end

    local tier = Config.Tiers[pending.tierKey]
    if not tier then
        return {
            success = false,
            message = 'Invalid wax tier.'
        }
    end

    local vehicle = getVehicleFromNetId(pending.netId)
    if not vehicle then
        return {
            success = false,
            message = 'Invalid vehicle.'
        }
    end

    if GetEntityModel(vehicle) ~= pending.model or getPlate(vehicle) ~= pending.plate then
        return {
            success = false,
            message = 'Vehicle changed during wax application.'
        }
    end

    local closeEnough, distanceMessage = validateDistance(source, vehicle)
    if not closeEnough then
        return {
            success = false,
            message = distanceMessage
        }
    end

    if not hasRequiredGroup(source) then
        return {
            success = false,
            message = Config.Notifications.notAllowed.description
        }
    end

    if not hasItem(source, tier.item) then
        return {
            success = false,
            message = Config.Notifications.noItem.description
        }
    end

    if not removeItem(source, tier.item) then
        return {
            success = false,
            message = 'Unable to remove wax kit.'
        }
    end

    local expires = getNow() + tier.duration

    activeWax[pending.netId] = {
        tier = pending.tierKey,
        label = tier.label,
        expires = expires,
        dirtLevel = Config.Protection.dirtLevel,
        model = GetEntityModel(vehicle),
        plate = getPlate(vehicle)
    }

    successCooldowns[source] = getNow() + Config.Apply.successCooldown

    Entity(vehicle).state:set('rustysWax', activeWax[pending.netId], true)
    TriggerClientEvent('rustys_wax:client:setWaxedVehicle', -1, pending.netId, activeWax[pending.netId])

    return {
        success = true,
        message = ('%s applied. Vehicle will stay clean for %s minutes.'):format(tier.label, math.floor(tier.duration / 60))
    }
end)

CreateThread(function()
    registerUsableItems()

    while true do
        Wait(Config.Protection.cleanupInterval * 1000)
        cleanupPending()
        cleanupWax()
    end
end)

AddEventHandler('playerDropped', function()
    local source = source

    pendingWax[source] = nil
    requestCooldowns[source] = nil
    successCooldowns[source] = nil
end)
