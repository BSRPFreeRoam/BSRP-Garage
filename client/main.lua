--[[
    BSRP Garage - client
    No framework / SQL - futuristic NUI
]]

local menuOpen = false
local nearGarage = nil
local nearImpound = false
local vehicleList = {}
local spawnCoords = nil
local currentGarageName = 'Garage'
local isImpoundMenu = false

local function notify(msg, ntype, length)
    local ok = pcall(function()
        exports['thommie-notify']:notify(tostring(msg or ''), ntype or 'garage', length or 3500)
    end)
    if not ok then
        BeginTextCommandThefeedPost('STRING')
        AddTextComponentSubstringPlayerName(tostring(msg or ''))
        EndTextCommandThefeedPostTicker(false, true)
    end
end

local function buildPayload()
    local list = vehicleList
    if isImpoundMenu then
        local filtered = {}
        for i = 1, #vehicleList do
            local st = vehicleList[i].state or 'garaged'
            if st == 'out' or st == 'impounded' then
                filtered[#filtered + 1] = vehicleList[i]
            end
        end
        list = filtered
    end
    return {
        shopName = isImpoundMenu and 'BSRACE // IMPOUND' or (Config.ShopName or 'GARAGE'),
        subtitle = isImpoundMenu and 'RECOVER LOST VEHICLES' or (Config.Subtitle or 'STORE / RETRIEVE'),
        garageName = currentGarageName,
        vehicles = list,
        maxVehicles = Config.MaxVehicles or 40,
        isImpound = isImpoundMenu,
        canStore = (not isImpoundMenu) and IsPedInAnyVehicle(PlayerPedId(), false),
    }
end

RegisterNetEvent('bsrp-garage:notify', function(msg, ntype, length)
    notify(msg, ntype, length)
end)

RegisterNetEvent('bsrp-garage:vehicles', function(list)
    vehicleList = list or {}
    if menuOpen then
        SendNUIMessage({
            action = 'update',
            data = buildPayload(),
        })
    end
end)

local function openMenu(garage, impound)
    if menuOpen then
        return
    end
    isImpoundMenu = impound == true
    if garage then
        currentGarageName = garage.name or 'Garage'
        spawnCoords = garage.spawn
    elseif isImpoundMenu and Config.Impound then
        currentGarageName = Config.Impound.name or 'Impound'
        spawnCoords = Config.Impound.spawn
    end
    menuOpen = true
    SetNuiFocus(true, true)
    TriggerServerEvent('bsrp-garage:getVehicles')
    SendNUIMessage({
        action = 'open',
        data = buildPayload(),
    })
end

local function closeMenu()
    if not menuOpen then
        return
    end
    menuOpen = false
    SetNuiFocus(false, false)
    SendNUIMessage({ action = 'close' })
    isImpoundMenu = false
end

local function tryStore()
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then
        notify('You must be in a vehicle to store it.', 'error')
        return
    end
    local veh = GetVehiclePedIsIn(ped, false)
    if Config.MustBeDriver ~= false and GetPedInVehicleSeat(veh, -1) ~= ped then
        notify('You must be the driver.', 'error')
        return
    end
    local props = GetVehicleProperties(veh)
    if not props then
        notify('Could not read vehicle.', 'error')
        return
    end
    -- normalize plate
    props.plate = string.gsub(props.plate or '', '%s+', '')
    TriggerServerEvent('bsrp-garage:store', props, currentGarageName or 'Garage')
end

RegisterNetEvent('bsrp-garage:storeOk', function()
    CreateThread(function()
        local ped = PlayerPedId()
        if IsPedInAnyVehicle(ped, false) then
            local veh = GetVehiclePedIsIn(ped, false)
            TaskLeaveVehicle(ped, veh, 16)
            local timeout = GetGameTimer() + 2500
            while IsPedInAnyVehicle(ped, false) and GetGameTimer() < timeout do
                Wait(100)
            end
            if DoesEntityExist(veh) then
                SetEntityAsMissionEntity(veh, true, true)
                DeleteVehicle(veh)
            end
        end
        notify('Vehicle stored.', 'garage')
        TriggerServerEvent('bsrp-garage:getVehicles')
    end)
end)

local function isSpawnClear(coords, radius)
    radius = radius or 3.0
    local vehicles = GetGamePool('CVehicle')
    for i = 1, #vehicles do
        local v = vehicles[i]
        if DoesEntityExist(v) then
            local d = #(GetEntityCoords(v) - coords)
            if d < radius then
                return false, v
            end
        end
    end
    return true, nil
end

local function spawnAt(props, uid, coords4)
    if not props or not coords4 then
        notify('No spawn point set.', 'error')
        if uid then
            TriggerServerEvent('bsrp-garage:setState', uid, 'garaged')
        end
        return
    end

    local ped = PlayerPedId()
    local coords = vector3(coords4.x + 0.0, coords4.y + 0.0, coords4.z + 0.0)
    local heading = (coords4.w or 0.0) + 0.0

    if Config.DeleteCurrentOnSpawn and IsPedInAnyVehicle(ped, false) then
        local cur = GetVehiclePedIsIn(ped, false)
        if GetPedInVehicleSeat(cur, -1) == ped then
            SetEntityAsMissionEntity(cur, true, true)
            DeleteVehicle(cur)
            Wait(200)
        end
    end

    local clear, blocking = isSpawnClear(coords, 2.8)
    if not clear and blocking then
        -- try nudge spawn slightly
        local rad = math.rad(heading)
        coords = vector3(
            coords.x + math.cos(rad) * 3.0,
            coords.y + math.sin(rad) * 3.0,
            coords.z
        )
    end

    local veh = SpawnVehicleFromProps(props, coords, heading, true)
    if not veh or veh == 0 then
        notify('Failed to spawn vehicle.', 'error')
        if uid then
            TriggerServerEvent('bsrp-garage:setState', uid, 'garaged')
        end
        return
    end

    SetPedIntoVehicle(ped, veh, -1)
    SetVehicleEngineOn(veh, true, true, false)
    SetVehicleOnGroundProperly(veh)
    notify(('Retrieved %s.'):format(props.modelName or props.plate or 'vehicle'), 'garage')
    closeMenu()
end

RegisterNetEvent('bsrp-garage:spawnVehicle', function(props, uid)
    if not spawnCoords then
        -- fallback: use nearest garage spawn
        local pedCoords = GetEntityCoords(PlayerPedId())
        local best, bestD = nil, 99999.0
        for _, g in ipairs(Config.Garages or {}) do
            local d = #(pedCoords - g.coords)
            if d < bestD then
                bestD = d
                best = g
            end
        end
        if best then
            spawnCoords = best.spawn
        end
    end
    spawnAt(props, uid, spawnCoords)
end)

RegisterNetEvent('bsrp-garage:spawnImpound', function(props, uid)
    local spawn = Config.Impound and Config.Impound.spawn
    spawnAt(props, uid, spawn)
end)

-- NUI
RegisterNUICallback('close', function(_, cb)
    closeMenu()
    cb({ ok = true })
end)

RegisterNUICallback('store', function(_, cb)
    tryStore()
    cb({ ok = true })
end)

RegisterNUICallback('retrieve', function(data, cb)
    local uid = data and data.uid
    if not uid then
        cb({ ok = false })
        return
    end
    if isImpoundMenu then
        TriggerServerEvent('bsrp-garage:impoundReturn', uid)
    else
        TriggerServerEvent('bsrp-garage:retrieve', uid, currentGarageName)
    end
    cb({ ok = true })
end)

RegisterNUICallback('rename', function(data, cb)
    if data and data.uid and data.label then
        TriggerServerEvent('bsrp-garage:rename', data.uid, data.label)
    end
    cb({ ok = true })
end)

RegisterNUICallback('delete', function(data, cb)
    if data and data.uid then
        TriggerServerEvent('bsrp-garage:delete', data.uid)
    end
    cb({ ok = true })
end)

RegisterNUICallback('refresh', function(_, cb)
    TriggerServerEvent('bsrp-garage:getVehicles')
    cb({ ok = true, data = buildPayload() })
end)

-- Blips
CreateThread(function()
    if Config.Blip and Config.Blip.enabled ~= false then
        for _, g in ipairs(Config.Garages or {}) do
            local blip = AddBlipForCoord(g.coords.x, g.coords.y, g.coords.z)
            SetBlipSprite(blip, Config.Blip.sprite or 357)
            SetBlipDisplay(blip, 4)
            SetBlipScale(blip, Config.Blip.scale or 0.75)
            SetBlipColour(blip, Config.Blip.color or 3)
            SetBlipAsShortRange(blip, true)
            BeginTextCommandSetBlipName('STRING')
            AddTextComponentSubstringPlayerName(g.name or Config.Blip.label or 'Garage')
            EndTextCommandSetBlipName(blip)
        end
    end

    if Config.Impound and Config.Impound.enabled and Config.Impound.blip then
        local c = Config.Impound.coords
        local b = Config.Impound.blip
        local blip = AddBlipForCoord(c.x, c.y, c.z)
        SetBlipSprite(blip, b.sprite or 68)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, b.scale or 0.75)
        SetBlipColour(blip, b.color or 17)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName('STRING')
        AddTextComponentSubstringPlayerName(b.label or 'Impound')
        EndTextCommandSetBlipName(blip)
    end
end)

-- ox_target zones (preferred) + marker/E fallback
local targetZoneIds = {}
local zoneHint = false

local function clearGarageTargets()
    if GetResourceState('ox_target') ~= 'started' then return end
    for _, id in ipairs(targetZoneIds) do
        pcall(function()
            exports.ox_target:removeZone(id)
        end)
    end
    targetZoneIds = {}
end

local function registerGarageTargets()
    clearGarageTargets()
    if Config.UseTarget == false then return end
    if GetResourceState('ox_target') ~= 'started' then
        print('[bsrp-garage] ox_target not started — using E marker fallback')
        return
    end

    local radius = Config.TargetRadius or 2.2

    for i, g in ipairs(Config.Garages or {}) do
        local garage = g
        local id = exports.ox_target:addSphereZone({
            coords = garage.coords,
            radius = radius,
            debug = false,
            options = {
                {
                    name = ('bsrp_garage_open_%s'):format(i),
                    icon = 'fa-solid fa-warehouse',
                    label = ('Open Garage — %s'):format(garage.name or 'Garage'),
                    distance = radius + 0.8,
                    onSelect = function()
                        nearGarage = garage
                        openMenu(garage, false)
                    end,
                },
                {
                    name = ('bsrp_garage_store_%s'):format(i),
                    icon = 'fa-solid fa-square-parking',
                    label = 'Store Vehicle',
                    distance = radius + 0.8,
                    canInteract = function()
                        return IsPedInAnyVehicle(PlayerPedId(), false)
                    end,
                    onSelect = function()
                        nearGarage = garage
                        currentGarageName = garage.name or 'Garage'
                        tryStore()
                    end,
                },
            },
        })
        targetZoneIds[#targetZoneIds + 1] = id
    end

    if Config.Impound and Config.Impound.enabled then
        local id = exports.ox_target:addSphereZone({
            coords = Config.Impound.coords,
            radius = radius,
            debug = false,
            options = {
                {
                    name = 'bsrp_impound_open',
                    icon = 'fa-solid fa-car-burst',
                    label = ('Open Impound — %s'):format(Config.Impound.name or 'Impound'),
                    distance = radius + 0.8,
                    onSelect = function()
                        nearImpound = true
                        openMenu(nil, true)
                    end,
                },
            },
        })
        targetZoneIds[#targetZoneIds + 1] = id
    end
end

CreateThread(function()
    local t = 0
    while GetResourceState('ox_target') ~= 'started' and t < 80 do
        Wait(250)
        t = t + 1
    end
    Wait(400)
    if Config.UseTarget ~= false then
        registerGarageTargets()
    end
end)

AddEventHandler('onResourceStart', function(res)
    if res == 'ox_target' or res == GetCurrentResourceName() then
        if Config.UseTarget ~= false then
            Wait(400)
            registerGarageTargets()
        end
    end
end)

-- Marker / E fallback when target disabled or ox_target missing
CreateThread(function()
    while true do
        local useFallback = Config.UseTarget == false or GetResourceState('ox_target') ~= 'started'
        if not useFallback then
            -- Still track nearest garage for /garage command
            local ped = PlayerPedId()
            local coords = GetEntityCoords(ped)
            nearGarage = nil
            nearImpound = false
            local bestD = (Config.InteractDistance or 3.0) + 2.0
            for _, g in ipairs(Config.Garages or {}) do
                local dist = #(coords - g.coords)
                if dist < bestD then
                    bestD = dist
                    nearGarage = g
                end
            end
            if Config.Impound and Config.Impound.enabled then
                local dist = #(coords - Config.Impound.coords)
                if dist < (Config.InteractDistance or 3.0) + 2.0 then
                    nearImpound = true
                end
            end
            Wait(500)
        else
            local sleep = 500
            if not menuOpen then
                local ped = PlayerPedId()
                local coords = GetEntityCoords(ped)
                nearGarage = nil
                nearImpound = false
                local near = false

                for _, g in ipairs(Config.Garages or {}) do
                    local dist = #(coords - g.coords)
                    if dist < (Config.MarkerDistance or 28.0) then
                        sleep = 0
                        if Config.DrawMarker ~= false then
                            local m = Config.Marker
                            DrawMarker(
                                m.type,
                                g.coords.x, g.coords.y, g.coords.z - 0.95,
                                0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                                m.scale.x, m.scale.y, m.scale.z,
                                m.color.r, m.color.g, m.color.b, m.color.a,
                                m.bob, m.rotate, 2, false, nil, nil, false
                            )
                        end
                    end
                    if dist < (Config.InteractDistance or 3.0) then
                        near = true
                        nearGarage = g
                        sleep = 0
                        if not zoneHint then
                            zoneHint = true
                            notify(('Garage - press E (%s)'):format(g.name or 'Garage'), 'garage', 3500)
                        end
                        if IsControlJustReleased(0, Config.InteractKey or 38) then
                            openMenu(g, false)
                        end
                    end
                end

                if Config.Impound and Config.Impound.enabled then
                    local c = Config.Impound.coords
                    local dist = #(coords - c)
                    if dist < (Config.MarkerDistance or 28.0) then
                        sleep = 0
                        if Config.DrawMarker ~= false then
                            DrawMarker(
                                27, c.x, c.y, c.z - 0.95,
                                0.0, 0.0, 0.0, 0.0, 0.0, 0.0,
                                2.0, 2.0, 0.5,
                                255, 120, 40, 140,
                                false, true, 2, false, nil, nil, false
                            )
                        end
                    end
                    if dist < (Config.InteractDistance or 3.0) then
                        near = true
                        nearImpound = true
                        sleep = 0
                        if not zoneHint then
                            zoneHint = true
                            notify('Impound - press E to recover vehicles', 'garage', 3500)
                        end
                        if IsControlJustReleased(0, Config.InteractKey or 38) then
                            openMenu(nil, true)
                        end
                    end
                end

                if not near then
                    zoneHint = false
                end
            else
                sleep = 200
            end
            Wait(sleep)
        end
    end
end)

RegisterCommand(Config.Command or 'garage', function()
    if menuOpen then
        closeMenu()
        return
    end
    if nearGarage then
        openMenu(nearGarage, false)
    elseif nearImpound then
        openMenu(nil, true)
    else
        local ped = PlayerPedId()
        local coords = GetEntityCoords(ped)
        local best, bestD = nil, 99999.0
        for _, g in ipairs(Config.Garages or {}) do
            local d = #(coords - g.coords)
            if d < bestD then
                bestD = d
                best = g
            end
        end
        if best then
            openMenu(best, false)
            if bestD > 50.0 then
                notify('Opened nearest garage. Stand on a garage marker to spawn safely.', 'info')
            end
        else
            notify('No garages configured.', 'error')
        end
    end
end, false)

if Config.MenuKey then
    RegisterKeyMapping(Config.Command or 'garage', 'Open garage menu', 'keyboard', Config.MenuKey)
end

RegisterCommand('storevehicle', function()
    if nearGarage then
        currentGarageName = nearGarage.name or 'Garage'
    else
        currentGarageName = 'Garage'
    end
    tryStore()
end, false)

TriggerEvent('chat:addSuggestion', '/' .. (Config.Command or 'garage'), 'Open the garage menu')
TriggerEvent('chat:addSuggestion', '/storevehicle', 'Store current vehicle in garage')

exports('OpenGarage', function()
    if nearGarage then
        openMenu(nearGarage, false)
    elseif nearImpound then
        openMenu(nil, true)
    end
end)

exports('StoreCurrentVehicle', tryStore)

--- Register a vehicle entity into the player's garage list (used by PDM, etc.)
--- @param vehicle number entity
--- @param label string|nil display name
--- @param garageName string|nil e.g. "PDM"
exports('RegisterVehicle', function(vehicle, label, garageName)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return false
    end
    local props = GetVehicleProperties(vehicle)
    if not props then
        return false
    end
    props.plate = string.gsub(props.plate or '', '%s+', '')
    if props.plate == '' then
        -- generate a simple unique plate so garage can track it
        props.plate = ('BS%05d'):format(math.random(0, 99999))
        SetVehicleNumberPlateText(vehicle, props.plate)
    end
    TriggerServerEvent('bsrp-garage:addOwned', props, label or props.modelName, garageName or 'PDM')
    return true
end)

--- Register whatever the local player is currently driving
exports('RegisterCurrentVehicle', function(label, garageName)
    local ped = PlayerPedId()
    if not IsPedInAnyVehicle(ped, false) then
        return false
    end
    local veh = GetVehiclePedIsIn(ped, false)
    return exports['bsrp-garage']:RegisterVehicle(veh, label, garageName)
end)

AddEventHandler('onResourceStop', function(res)
    if res == GetCurrentResourceName() then
        clearGarageTargets()
        if menuOpen then
            SetNuiFocus(false, false)
        end
    end
end)
