local activeWax = {}
local applying = false

local function debugPrint(message)
    if Config.Debug then
        print(('[rustys-wax] %s'):format(message))
    end
end

local function notify(data)
    lib.notify(data)
end

local function getTierCount(tier)
    if GetResourceState('ox_inventory') ~= 'started' then return 0 end

    return exports.ox_inventory:Search('count', tier.item) or 0
end

local function isValidVehicle(vehicle)
    return vehicle and vehicle ~= 0 and DoesEntityExist(vehicle) and IsEntityAVehicle(vehicle)
end

local function getVehicleNetId(vehicle)
    if not isValidVehicle(vehicle) then return nil end

    if not NetworkGetEntityIsNetworked(vehicle) then return nil end

    local netId = NetworkGetNetworkIdFromEntity(vehicle)
    if not netId or netId == 0 then return nil end

    return netId
end

local function getNearestVehicle()
    local ped = cache.ped or PlayerPedId()
    local coords = GetEntityCoords(ped)
    local vehicle = lib.getClosestVehicle(coords, Config.Apply.nearestVehicleDistance, true)

    if not isValidVehicle(vehicle) then return nil end
    return vehicle
end

local function setWaxAnim(enabled)
    local ped = cache.ped or PlayerPedId()

    if enabled then
        TaskStartScenarioInPlace(ped, Config.Apply.scenario, 0, true)
        return
    end

    ClearPedTasks(ped)
end

local function runWaxAction(tier)
    if Config.Progress.enabled then
        local completed = lib.progressCircle({
            duration = tier.progressDuration,
            label = Config.Progress.label,
            position = 'bottom',
            canCancel = Config.Progress.canCancel,
            disable = Config.Progress.disable
        })

        if not completed then return false end
    end

    if Config.SkillCheck.enabled then
        return lib.skillCheck(tier.skillDifficulty, Config.SkillCheck.inputs)
    end

    return true
end

local function applyLocalWax(netId, data)
    if not netId or type(data) ~= 'table' then return end

    activeWax[netId] = data

    if NetworkDoesNetworkIdExist(netId) then
        local vehicle = NetworkGetEntityFromNetworkId(netId)

        if isValidVehicle(vehicle) then
            SetVehicleDirtLevel(vehicle, data.dirtLevel or Config.Protection.dirtLevel)
            WashDecalsFromVehicle(vehicle, Config.Protection.decalWashStrength)
        end
    end
end

local function applyWax(vehicle, tierKey)
    if applying then return end

    local tier = Config.Tiers[tierKey]
    if not tier then return end

    if not isValidVehicle(vehicle) then
        notify(Config.Notifications.invalidVehicle)
        return
    end

    local netId = getVehicleNetId(vehicle)
    if not netId then
        notify(Config.Notifications.invalidVehicle)
        return
    end

    applying = true

    local begin = lib.callback.await('rustys_wax:server:beginWax', false, netId, tierKey)
    if not begin or not begin.success then
        applying = false
        notify({
            title = 'Rusty Wax',
            description = begin and begin.message or 'Unable to start wax application.',
            type = 'error'
        })
        return
    end

    setWaxAnim(true)
    local passed = runWaxAction(tier)
    setWaxAnim(false)

    local result = lib.callback.await('rustys_wax:server:finishWax', false, begin.sessionId, passed == true)
    applying = false

    if not result or not result.success then
        notify({
            title = 'Rusty Wax',
            description = result and result.message or Config.Notifications.failed.description,
            type = 'error'
        })
        return
    end

    notify({
        title = 'Rusty Wax',
        description = result.message,
        type = 'success'
    })
end

local function openWaxMenu(vehicle)
    if not isValidVehicle(vehicle) then
        notify(Config.Notifications.invalidVehicle)
        return
    end

    local options = {}

    for _, tierKey in ipairs(Config.TierOrder) do
        local tier = Config.Tiers[tierKey]
        local count = getTierCount(tier)

        options[#options + 1] = {
            title = tier.label,
            description = ('%s In inventory: %s'):format(tier.description, count),
            icon = count > 0 and 'spray-can-sparkles' or 'ban',
            disabled = count < 1,
            onSelect = function()
                applyWax(vehicle, tierKey)
            end
        }
    end

    lib.registerContext({
        id = 'rustys_wax:apply_menu',
        title = 'Rusty Wax Kits',
        options = options
    })

    lib.showContext('rustys_wax:apply_menu')
end

RegisterNetEvent('rustys_wax:client:useWaxItem', function(tierKey)
    if applying then return end

    local vehicle = getNearestVehicle()
    if not vehicle then
        notify(Config.Notifications.noVehicle)
        return
    end

    applyWax(vehicle, tierKey)
end)

RegisterNetEvent('rustys_wax:client:setWaxedVehicle', function(netId, data)
    applyLocalWax(netId, data)
end)

RegisterNetEvent('rustys_wax:client:clearWaxedVehicle', function(netId)
    if not netId then return end
    activeWax[netId] = nil
end)

CreateThread(function()
    local protected = lib.callback.await('rustys_wax:server:getActiveWax', false)
    if type(protected) ~= 'table' then return end

    for netId, data in pairs(protected) do
        applyLocalWax(netId, data)
    end
end)

CreateThread(function()
    if not Config.Target.enabled then return end

    exports.ox_target:addGlobalVehicle({
        {
            name = Config.Target.optionName,
            icon = Config.Target.icon,
            label = Config.Target.label,
            distance = Config.Target.distance,
            canInteract = function(entity)
                return not applying and isValidVehicle(entity)
            end,
            onSelect = function(data)
                openWaxMenu(data.entity)
            end
        }
    })
end)

if Config.Command.enabled then
    RegisterCommand(Config.Command.name, function()
        local vehicle = getNearestVehicle()

        if not vehicle then
            notify(Config.Notifications.noVehicle)
            return
        end

        openWaxMenu(vehicle)
    end, Config.Command.restricted)
end

CreateThread(function()
    while true do
        local hasActiveWax = next(activeWax) ~= nil
        Wait(hasActiveWax and (Config.Protection.cleanInterval * 1000) or 5000)

        for netId, data in pairs(activeWax) do
            if NetworkDoesNetworkIdExist(netId) then
                local vehicle = NetworkGetEntityFromNetworkId(netId)

                if isValidVehicle(vehicle) then
                    SetVehicleDirtLevel(vehicle, data.dirtLevel or Config.Protection.dirtLevel)
                    WashDecalsFromVehicle(vehicle, Config.Protection.decalWashStrength)
                else
                    debugPrint(('Vehicle missing for netId %s'):format(netId))
                end
            end
        end
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if resourceName ~= GetCurrentResourceName() then return end

    SetNuiFocus(false, false)

    if Config.Target.enabled then
        exports.ox_target:removeGlobalVehicle(Config.Target.optionName)
    end
end)
