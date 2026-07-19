--[[
    Vehicle property helpers (standalone, no framework)
]]

function GetVehicleProperties(vehicle)
    if not vehicle or vehicle == 0 or not DoesEntityExist(vehicle) then
        return nil
    end

    local colorPrimary, colorSecondary = GetVehicleColours(vehicle)
    local pearlescentColor, wheelColor = GetVehicleExtraColours(vehicle)
    local paintType1 = GetVehicleModColor_1(vehicle)
    local paintType2 = GetVehicleModColor_2(vehicle)

    local extras = {}
    for i = 0, 20 do
        if DoesExtraExist(vehicle, i) then
            extras[tostring(i)] = IsVehicleExtraTurnedOn(vehicle, i)
        end
    end

    local neons = {}
    for i = 0, 3 do
        neons[i + 1] = IsVehicleNeonLightEnabled(vehicle, i)
    end

    local r1, g1, b1 = GetVehicleCustomPrimaryColour(vehicle)
    local r2, g2, b2 = GetVehicleCustomSecondaryColour(vehicle)
    local nr, ng, nb = GetVehicleNeonLightsColour(vehicle)
    local tr, tg, tb = GetVehicleTyreSmokeColor(vehicle)

    local mods = {}
    for i = 0, 49 do
        mods[tostring(i)] = GetVehicleMod(vehicle, i)
    end

    return {
        model = GetEntityModel(vehicle),
        modelName = string.lower(GetDisplayNameFromVehicleModel(GetEntityModel(vehicle)) or 'car'),
        plate = string.gsub(GetVehicleNumberPlateText(vehicle) or '', '^%s*(.-)%s*$', '%1'),
        plateIndex = GetVehicleNumberPlateTextIndex(vehicle),
        bodyHealth = GetVehicleBodyHealth(vehicle),
        engineHealth = GetVehicleEngineHealth(vehicle),
        tankHealth = GetVehiclePetrolTankHealth(vehicle),
        fuelLevel = GetVehicleFuelLevel(vehicle),
        dirtLevel = GetVehicleDirtLevel(vehicle),
        color1 = colorPrimary,
        color2 = colorSecondary,
        pearlescentColor = pearlescentColor,
        wheelColor = wheelColor,
        wheels = GetVehicleWheelType(vehicle),
        windowTint = GetVehicleWindowTint(vehicle),
        xenonColor = GetVehicleXenonLightsColor and GetVehicleXenonLightsColor(vehicle) or 0,
        neonEnabled = neons,
        neonColor = { nr, ng, nb },
        extras = extras,
        tyreSmokeColor = { tr, tg, tb },
        modSpoilers = GetVehicleMod(vehicle, 0),
        modFrontBumper = GetVehicleMod(vehicle, 1),
        modRearBumper = GetVehicleMod(vehicle, 2),
        modSideSkirt = GetVehicleMod(vehicle, 3),
        modExhaust = GetVehicleMod(vehicle, 4),
        modFrame = GetVehicleMod(vehicle, 5),
        modGrille = GetVehicleMod(vehicle, 6),
        modHood = GetVehicleMod(vehicle, 7),
        modFender = GetVehicleMod(vehicle, 8),
        modRightFender = GetVehicleMod(vehicle, 9),
        modRoof = GetVehicleMod(vehicle, 10),
        modEngine = GetVehicleMod(vehicle, 11),
        modBrakes = GetVehicleMod(vehicle, 12),
        modTransmission = GetVehicleMod(vehicle, 13),
        modHorns = GetVehicleMod(vehicle, 14),
        modSuspension = GetVehicleMod(vehicle, 15),
        modArmor = GetVehicleMod(vehicle, 16),
        modTurbo = IsToggleModOn(vehicle, 18),
        modSmokeEnabled = IsToggleModOn(vehicle, 20),
        modXenon = IsToggleModOn(vehicle, 22),
        modFrontWheels = GetVehicleMod(vehicle, 23),
        modBackWheels = GetVehicleMod(vehicle, 24),
        modLivery = GetVehicleLivery(vehicle),
        modLivery2 = GetVehicleMod(vehicle, 48),
        customPrimary = { r1, g1, b1 },
        customSecondary = { r2, g2, b2 },
        mods = mods,
        paintType1 = paintType1,
        paintType2 = paintType2,
    }
end

function SetVehicleProperties(vehicle, props)
    if not vehicle or vehicle == 0 or not props then
        return
    end

    SetVehicleModKit(vehicle, 0)

    if props.plate then
        SetVehicleNumberPlateText(vehicle, props.plate)
    end
    if props.plateIndex then
        SetVehicleNumberPlateTextIndex(vehicle, props.plateIndex)
    end
    if props.bodyHealth then
        SetVehicleBodyHealth(vehicle, props.bodyHealth + 0.0)
    end
    if props.engineHealth then
        SetVehicleEngineHealth(vehicle, props.engineHealth + 0.0)
    end
    if props.tankHealth then
        SetVehiclePetrolTankHealth(vehicle, props.tankHealth + 0.0)
    end
    if props.fuelLevel then
        SetVehicleFuelLevel(vehicle, props.fuelLevel + 0.0)
    end
    if props.dirtLevel then
        SetVehicleDirtLevel(vehicle, props.dirtLevel + 0.0)
    end
    if props.color1 and props.color2 then
        SetVehicleColours(vehicle, props.color1, props.color2)
    end
    if props.customPrimary then
        SetVehicleCustomPrimaryColour(vehicle, props.customPrimary[1] or 0, props.customPrimary[2] or 0, props.customPrimary[3] or 0)
    end
    if props.customSecondary then
        SetVehicleCustomSecondaryColour(vehicle, props.customSecondary[1] or 0, props.customSecondary[2] or 0, props.customSecondary[3] or 0)
    end
    if props.pearlescentColor and props.wheelColor then
        SetVehicleExtraColours(vehicle, props.pearlescentColor, props.wheelColor)
    end
    if props.wheels then
        SetVehicleWheelType(vehicle, props.wheels)
    end
    if props.windowTint then
        SetVehicleWindowTint(vehicle, props.windowTint)
    end

    if props.neonEnabled then
        for i = 0, 3 do
            SetVehicleNeonLightEnabled(vehicle, i, props.neonEnabled[i + 1] == true)
        end
    end
    if props.neonColor then
        SetVehicleNeonLightsColour(vehicle, props.neonColor[1] or 255, props.neonColor[2] or 0, props.neonColor[3] or 255)
    end
    if props.tyreSmokeColor then
        SetVehicleTyreSmokeColor(vehicle, props.tyreSmokeColor[1] or 255, props.tyreSmokeColor[2] or 255, props.tyreSmokeColor[3] or 255)
    end

    if props.extras then
        for id, enabled in pairs(props.extras) do
            local extraId = tonumber(id)
            if extraId and DoesExtraExist(vehicle, extraId) then
                SetVehicleExtra(vehicle, extraId, enabled and 0 or 1)
            end
        end
    end

    local function applyMod(modType, value)
        if value ~= nil then
            SetVehicleMod(vehicle, modType, value, false)
        end
    end

    applyMod(0, props.modSpoilers)
    applyMod(1, props.modFrontBumper)
    applyMod(2, props.modRearBumper)
    applyMod(3, props.modSideSkirt)
    applyMod(4, props.modExhaust)
    applyMod(5, props.modFrame)
    applyMod(6, props.modGrille)
    applyMod(7, props.modHood)
    applyMod(8, props.modFender)
    applyMod(9, props.modRightFender)
    applyMod(10, props.modRoof)
    applyMod(11, props.modEngine)
    applyMod(12, props.modBrakes)
    applyMod(13, props.modTransmission)
    applyMod(14, props.modHorns)
    applyMod(15, props.modSuspension)
    applyMod(16, props.modArmor)
    applyMod(23, props.modFrontWheels)
    applyMod(24, props.modBackWheels)
    applyMod(48, props.modLivery2)

    if props.modTurbo ~= nil then
        ToggleVehicleMod(vehicle, 18, props.modTurbo)
    end
    if props.modSmokeEnabled ~= nil then
        ToggleVehicleMod(vehicle, 20, props.modSmokeEnabled)
    end
    if props.modXenon ~= nil then
        ToggleVehicleMod(vehicle, 22, props.modXenon)
    end
    if props.xenonColor and SetVehicleXenonLightsColor then
        SetVehicleXenonLightsColor(vehicle, props.xenonColor)
    end
    if props.modLivery and props.modLivery >= 0 then
        SetVehicleLivery(vehicle, props.modLivery)
    end

    if props.mods then
        for k, v in pairs(props.mods) do
            local id = tonumber(k)
            if id and v ~= nil then
                SetVehicleMod(vehicle, id, v, false)
            end
        end
    end
end

function SpawnVehicleFromProps(props, coords, heading, network)
    if not props or not props.model then
        return nil
    end
    local hash = props.model
    if type(hash) == 'string' then
        hash = joaat(hash)
    end
    hash = tonumber(hash)
    if not hash or not IsModelInCdimage(hash) or not IsModelAVehicle(hash) then
        -- fallback by model name string
        if props.modelName and props.modelName ~= '' then
            hash = joaat(props.modelName)
        end
    end
    if not hash or not IsModelInCdimage(hash) then
        return nil
    end
    RequestModel(hash)
    local t = GetGameTimer() + 8000
    while not HasModelLoaded(hash) and GetGameTimer() < t do
        Wait(0)
    end
    if not HasModelLoaded(hash) then
        return nil
    end

    RequestCollisionAtCoord(coords.x, coords.y, coords.z)
    local veh = CreateVehicle(hash, coords.x, coords.y, coords.z, heading or 0.0, network ~= false, false)
    if not veh or veh == 0 then
        SetModelAsNoLongerNeeded(hash)
        return nil
    end
    SetEntityAsMissionEntity(veh, true, true)
    SetVehicleHasBeenOwnedByPlayer(veh, true)
    SetVehicleNeedsToBeHotwired(veh, false)
    SetVehicleOnGroundProperly(veh)
    SetVehicleProperties(veh, props)
    if props.plate and props.plate ~= '' then
        SetVehicleNumberPlateText(veh, props.plate)
    end
    SetVehicleEngineOn(veh, true, true, false)
    SetModelAsNoLongerNeeded(hash)
    return veh
end
