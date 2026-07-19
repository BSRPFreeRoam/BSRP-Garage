Config = {}

Config.MenuKey = 'F6'
Config.Command = 'garage'
Config.InteractKey = 38 -- E (fallback when ox_target missing)
Config.InteractDistance = 4.0
Config.MarkerDistance = 35.0

-- Prefer ox_target (eye) at garage / impound zones
Config.UseTarget = true
Config.TargetRadius = 6.5 -- sphere size for ox_target (was 2.2)
Config.DrawMarker = false -- markers off when using target; set true for fallback look

Config.ShopName = 'BSRACE // GARAGE'
Config.Subtitle = 'STORE · RETRIEVE · FREE'
Config.MaxVehicles = 40

-- Storage file (no SQL)
Config.DataFile = 'data/garages.json'

-- When retrieving, delete the currently driven vehicle first
Config.DeleteCurrentOnSpawn = true

-- Only store vehicles the player is driving
Config.MustBeDriver = true

Config.Blip = {
    enabled = true,
    sprite = 357,
    color = 3,
    scale = 0.75,
    label = 'Garage',
}

Config.Marker = {
    type = 27,
    scale = vector3(2.4, 2.4, 0.6),
    color = { r = 0, g = 229, b = 255, a = 140 },
    bob = false,
    rotate = true,
}

Config.Impound = {
    enabled = false,
    name = 'Impound Lot',
    -- Open lot next to Davis impound (not inside a booth)
    coords = vector3(408.95, -1625.55, 29.29),
    spawn = vector4(395.80, -1644.50, 29.29, 320.0),
    blip = { sprite = 68, color = 17, scale = 0.75, label = 'Impound' },
}

--[[
    Open parking lots only (outside buildings / toll booths).
    coords  = stand here and press E (marker)
    spawn   = vehicle appears here (clear road/lot space)
]]
Config.Garages = {
    {
        name = 'Legion Square',
        coords = vector3(215.65, -809.95, 30.73),
        spawn = vector4(222.55, -799.35, 30.55, 250.0),
    },
    {
        name = 'Pillbox Hill',
        coords = vector3(275.20, -345.40, 45.17),
        spawn = vector4(266.90, -332.20, 44.92, 250.0),
    },
    {
        name = 'Rockford Hills',
        coords = vector3(-281.25, -888.10, 31.32),
        spawn = vector4(-294.80, -886.40, 31.08, 168.0),
    },
    {
        name = 'Del Perro Beach',
        coords = vector3(-2030.40, -465.55, 11.60),
        spawn = vector4(-2036.90, -478.20, 11.45, 320.0),
    },
    {
        name = 'Recycle Center',
        coords = vector3(707.28, -1391.64, 26.51),
        spawn = vector4(732.11, -1399.89, 25.50, 282.23),
    },
    {
        name = 'Mirror Park',
        coords = vector3(1037.15, -771.80, 58.01),
        spawn = vector4(1026.40, -779.55, 57.90, 310.0),
    },
    {
        name = 'Bus Depot',
        coords = vector3(412.27, -640.28, 27.50),
        spawn = vector4(403.41, -648.78, 27.50, 95.60)
    },
    {
        name = 'Vespucci Beach',
        coords = vector3(-1155.30, -1511.10, 4.35),
        spawn = vector4(-1162.90, -1506.20, 4.25, 320.0),
    },
    {
        name = 'Downtown Vinewood',
        coords = vector3(-813.70, 179.15, 72.15),
        spawn = vector4(-823.40, 180.55, 71.95, 250.0),
    },
    {
        name = 'Sandy Shores',
        coords = vector3(1737.80, 3710.55, 34.14),
        spawn = vector4(1725.20, 3714.60, 34.05, 20.0),
    },
    {
        name = 'Paleto Bay',
        coords = vector3(107.80, 6611.90, 31.98),
        spawn = vector4(121.35, 6599.40, 31.95, 270.0),
    },
    {
        name = 'LSIA Parking',
        coords = vector3(-982.40, -2640.85, 13.98),
        spawn = vector4(-973.10, -2632.20, 13.83, 150.0),
    },
    {
        name = 'PDM Street Lot',
        coords = vector3(-15.60, -1108.90, 26.67),
        spawn = vector4(-23.90, -1095.40, 26.45, 160.0),
    },
}
