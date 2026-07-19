--[[
    BSRP Garage — server (MySQL / oxmysql)
    Table: bsrp_player_vehicles
]]

local function getIdentifier(src)
    if GetResourceState('bsrp') == 'started' then
        local id = exports.bsrp:GetIdentifier(src)
        if id then return id end
    end
    local preferred = nil
    for _, id in ipairs(GetPlayerIdentifiers(src) or {}) do
        if id:find('license:') == 1 then return id end
        if id:find('fivem:') == 1 and not preferred then preferred = id end
        if id:find('steam:') == 1 and not preferred then preferred = id end
    end
    return preferred or ('src:' .. tostring(src))
end

local function genUid()
    return ('V%d%d'):format(os.time() % 100000000, math.random(1000, 9999))
end

local function normalizePlate(plate)
    plate = tostring(plate or ''):gsub('%s+', '')
    return plate:upper()
end

local function decodeProps(raw)
    if type(raw) == 'table' then return raw end
    if type(raw) ~= 'string' or raw == '' then return {} end
    local ok, data = pcall(json.decode, raw)
    return (ok and type(data) == 'table') and data or {}
end

local function rowToVehicle(row)
    return {
        uid = row.uid,
        label = row.label or row.model_name or 'Vehicle',
        modelName = row.model_name or 'unknown',
        plate = row.plate or '',
        props = decodeProps(row.props),
        state = row.state or 'garaged',
        garage = row.garage or 'Garage',
        storedAt = row.stored_at,
        source = row.source,
    }
end

local function loadVehicles(identifier)
    local rows = MySQL.query.await(
        'SELECT * FROM bsrp_player_vehicles WHERE identifier = ? ORDER BY id ASC',
        { identifier }
    ) or {}
    local list = {}
    for _, row in ipairs(rows) do
        list[#list + 1] = rowToVehicle(row)
    end
    return list
end

local function getByUid(identifier, uid)
    local row = MySQL.single.await(
        'SELECT * FROM bsrp_player_vehicles WHERE identifier = ? AND uid = ? LIMIT 1',
        { identifier, uid }
    )
    if not row then return nil end
    return rowToVehicle(row)
end

local function countVehicles(identifier)
    local n = MySQL.scalar.await(
        'SELECT COUNT(*) FROM bsrp_player_vehicles WHERE identifier = ?',
        { identifier }
    )
    return tonumber(n) or 0
end

local function slimList(vehicles)
    local list = {}
    for _, v in ipairs(vehicles) do
        list[#list + 1] = {
            uid = v.uid,
            label = v.label or v.modelName or 'Vehicle',
            modelName = v.modelName or 'unknown',
            plate = v.plate or '',
            state = v.state or 'garaged',
            garage = v.garage or 'Garage',
        }
    end
    return list
end

local function notify(src, msg, nType)
    TriggerClientEvent('bsrp-garage:notify', src, msg, nType or 'garage')
end

local function pushList(src, identifier)
    TriggerClientEvent('bsrp-garage:vehicles', src, slimList(loadVehicles(identifier)))
end

-- One-time migrate from JSON if table empty and file exists
CreateThread(function()
    MySQL.ready(function()
        MySQL.query([[
            CREATE TABLE IF NOT EXISTS `bsrp_player_vehicles` (
              `id` INT UNSIGNED NOT NULL AUTO_INCREMENT,
              `uid` VARCHAR(32) NOT NULL,
              `identifier` VARCHAR(64) NOT NULL,
              `plate` VARCHAR(16) NOT NULL DEFAULT '',
              `label` VARCHAR(48) NOT NULL DEFAULT 'Vehicle',
              `model_name` VARCHAR(64) NOT NULL DEFAULT 'unknown',
              `props` LONGTEXT NULL,
              `state` VARCHAR(16) NOT NULL DEFAULT 'garaged',
              `garage` VARCHAR(48) NOT NULL DEFAULT 'Garage',
              `source` VARCHAR(32) NULL DEFAULT NULL,
              `stored_at` INT UNSIGNED NULL DEFAULT NULL,
              `created_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
              `updated_at` TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
              PRIMARY KEY (`id`),
              UNIQUE KEY `uq_uid` (`uid`),
              KEY `idx_identifier` (`identifier`),
              KEY `idx_plate` (`plate`)
            ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;
        ]])

        local count = MySQL.scalar.await('SELECT COUNT(*) FROM bsrp_player_vehicles') or 0
        if tonumber(count) == 0 then
            local raw = LoadResourceFile(GetCurrentResourceName(), Config.DataFile or 'data/garages.json')
            if raw and raw ~= '' then
                local ok, data = pcall(json.decode, raw)
                if ok and type(data) == 'table' then
                    local inserted = 0
                    for identifier, pack in pairs(data) do
                        local vehicles = type(pack) == 'table' and (pack.vehicles or pack) or {}
                        if type(vehicles) == 'table' then
                            for _, v in ipairs(vehicles) do
                                if type(v) == 'table' and v.uid then
                                    MySQL.insert.await(
                                        [[INSERT INTO bsrp_player_vehicles
                                          (uid, identifier, plate, label, model_name, props, state, garage, source, stored_at)
                                          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]],
                                        {
                                            v.uid,
                                            identifier,
                                            normalizePlate(v.plate),
                                            v.label or v.modelName or 'Vehicle',
                                            v.modelName or 'unknown',
                                            json.encode(v.props or {}),
                                            v.state or 'garaged',
                                            v.garage or 'Garage',
                                            v.source,
                                            v.storedAt or os.time(),
                                        }
                                    )
                                    inserted = inserted + 1
                                end
                            end
                        end
                    end
                    print(('^2[bsrp-garage]^7 Migrated %d vehicles from JSON → MySQL'):format(inserted))
                end
            end
        end
        print('^2[bsrp-garage]^7 MySQL ready (bsrp_player_vehicles)')
    end)
end)

RegisterNetEvent('bsrp-garage:getVehicles', function()
    local src = source
    pushList(src, getIdentifier(src))
end)

RegisterNetEvent('bsrp-garage:store', function(props, garageName)
    local src = source
    if type(props) ~= 'table' or not props.model then
        notify(src, 'Invalid vehicle data.', 'error')
        return
    end

    local identifier = getIdentifier(src)
    local max = Config.MaxVehicles or 40
    local plate = normalizePlate(props.plate)
    props.plate = plate

    -- Existing by plate
    if plate ~= '' then
        local existing = MySQL.single.await(
            'SELECT * FROM bsrp_player_vehicles WHERE identifier = ? AND plate = ? LIMIT 1',
            { identifier, plate }
        )
        if existing then
            MySQL.update.await(
                [[UPDATE bsrp_player_vehicles SET props = ?, model_name = ?, label = COALESCE(NULLIF(label,''), ?),
                   state = 'garaged', garage = ?, stored_at = ? WHERE id = ?]],
                {
                    json.encode(props),
                    props.modelName or existing.model_name,
                    props.modelName or 'Vehicle',
                    garageName or existing.garage or 'Garage',
                    os.time(),
                    existing.id,
                }
            )
            notify(src, ('Stored %s (%s).'):format(existing.label or props.modelName or 'Vehicle', plate), 'garage')
            pushList(src, identifier)
            TriggerClientEvent('bsrp-garage:storeOk', src)
            return
        end
    end

    if countVehicles(identifier) >= max then
        notify(src, ('Garage full (%d max).'):format(max), 'error')
        return
    end

    local uid = genUid()
    local label = props.modelName or 'Vehicle'
    MySQL.insert.await(
        [[INSERT INTO bsrp_player_vehicles
          (uid, identifier, plate, label, model_name, props, state, garage, source, stored_at)
          VALUES (?, ?, ?, ?, ?, ?, 'garaged', ?, 'garage', ?)]],
        {
            uid, identifier, plate, label, props.modelName or 'vehicle',
            json.encode(props), garageName or 'Garage', os.time(),
        }
    )
    notify(src, ('Stored %s.'):format(label), 'garage')
    pushList(src, identifier)
    TriggerClientEvent('bsrp-garage:storeOk', src)
end)

RegisterNetEvent('bsrp-garage:retrieve', function(uid, garageName)
    local src = source
    local identifier = getIdentifier(src)
    local veh = getByUid(identifier, uid)
    if not veh then
        notify(src, 'Vehicle not found.', 'error')
        return
    end
    if veh.state == 'out' then
        notify(src, 'That vehicle is already out. Use impound if lost.', 'error')
        return
    end
    if veh.state == 'impounded' then
        notify(src, 'That vehicle is at impound. Go to the impound lot.', 'error')
        return
    end
    if type(veh.props) ~= 'table' or not veh.props.model then
        notify(src, 'Vehicle data is corrupt.', 'error')
        return
    end

    MySQL.update.await(
        'UPDATE bsrp_player_vehicles SET state = ?, garage = COALESCE(?, garage) WHERE uid = ? AND identifier = ?',
        { 'out', garageName, uid, identifier }
    )
    TriggerClientEvent('bsrp-garage:spawnVehicle', src, veh.props, veh.uid)
    pushList(src, identifier)
end)

RegisterNetEvent('bsrp-garage:setState', function(uid, state)
    local src = source
    local identifier = getIdentifier(src)
    if state ~= 'garaged' and state ~= 'out' and state ~= 'impounded' then return end
    MySQL.update.await(
        'UPDATE bsrp_player_vehicles SET state = ? WHERE uid = ? AND identifier = ?',
        { state, uid, identifier }
    )
    pushList(src, identifier)
end)

RegisterNetEvent('bsrp-garage:rename', function(uid, label)
    local src = source
    local identifier = getIdentifier(src)
    label = tostring(label or ''):gsub('^%s+', ''):gsub('%s+$', '')
    if label == '' then return end
    if #label > 24 then label = label:sub(1, 24) end
    MySQL.update.await(
        'UPDATE bsrp_player_vehicles SET label = ? WHERE uid = ? AND identifier = ?',
        { label, uid, identifier }
    )
    notify(src, 'Vehicle renamed.')
    pushList(src, identifier)
end)

RegisterNetEvent('bsrp-garage:delete', function(uid)
    local src = source
    local identifier = getIdentifier(src)
    MySQL.update.await(
        'DELETE FROM bsrp_player_vehicles WHERE uid = ? AND identifier = ?',
        { uid, identifier }
    )
    notify(src, 'Vehicle deleted from garage.')
    pushList(src, identifier)
end)

RegisterNetEvent('bsrp-garage:impoundReturn', function(uid)
    local src = source
    local identifier = getIdentifier(src)
    local veh = getByUid(identifier, uid)
    if not veh then
        notify(src, 'Vehicle not found.')
        return
    end
    if veh.state ~= 'out' and veh.state ~= 'impounded' and veh.state ~= 'garaged' then
        notify(src, 'Cannot retrieve that vehicle.')
        return
    end
    MySQL.update.await(
        'UPDATE bsrp_player_vehicles SET state = ? WHERE uid = ? AND identifier = ?',
        { 'out', uid, identifier }
    )
    TriggerClientEvent('bsrp-garage:spawnImpound', src, veh.props, veh.uid)
    pushList(src, identifier)
end)

local function addOwnedVehicle(src, props, label, garageName, state)
    if type(src) ~= 'number' or type(props) ~= 'table' or not props.model then
        return false, 'invalid'
    end
    local identifier = getIdentifier(src)
    local plate = normalizePlate(props.plate)
    props.plate = plate

    if plate ~= '' then
        local existing = MySQL.single.await(
            'SELECT * FROM bsrp_player_vehicles WHERE identifier = ? AND plate = ? LIMIT 1',
            { identifier, plate }
        )
        if existing then
            MySQL.update.await(
                [[UPDATE bsrp_player_vehicles SET props = ?, model_name = ?, label = ?, state = ?, garage = ?, stored_at = ?
                   WHERE id = ?]],
                {
                    json.encode(props),
                    props.modelName or existing.model_name,
                    label or existing.label or props.modelName or 'Vehicle',
                    state or 'out',
                    garageName or existing.garage or 'PDM',
                    os.time(),
                    existing.id,
                }
            )
            return existing.uid, 'updated'
        end
    end

    if countVehicles(identifier) >= (Config.MaxVehicles or 40) then
        return false, 'full'
    end

    local uid = genUid()
    MySQL.insert.await(
        [[INSERT INTO bsrp_player_vehicles
          (uid, identifier, plate, label, model_name, props, state, garage, source, stored_at)
          VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)]],
        {
            uid,
            identifier,
            plate,
            label or props.modelName or 'Vehicle',
            props.modelName or 'vehicle',
            json.encode(props),
            state or 'out',
            garageName or 'PDM',
            garageName or 'PDM',
            os.time(),
        }
    )
    return uid, 'added'
end

exports('AddVehicle', function(src, props, label)
    local uid = addOwnedVehicle(src, props, label, 'PDM', 'out')
    return uid
end)

exports('RegisterVehicle', function(vehicle, label, garageName)
    -- Client-side export may call this; prefer event with props from client
    return false
end)

RegisterNetEvent('bsrp-garage:addOwned', function(props, label, garageName)
    local src = source
    if type(props) ~= 'table' then return end
    local uid, status = addOwnedVehicle(src, props, label, garageName or 'PDM', 'out')
    if not uid then
        if status == 'full' then
            notify(src, 'Garage full — could not register vehicle.', 'error')
        else
            notify(src, 'Could not register vehicle.', 'error')
        end
        return
    end
    if status == 'updated' then
        notify(src, ('%s updated in your garage.'):format(label or props.modelName or 'Vehicle'), 'garage')
    else
        notify(src, ('%s added to your garage (drive to a garage to store).'):format(label or props.modelName or 'Vehicle'), 'garage')
    end
    pushList(src, getIdentifier(src))
end)

print('^2[bsrp-garage]^7 Loaded (MySQL / oxmysql)')
