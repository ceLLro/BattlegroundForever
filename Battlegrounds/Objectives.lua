-- Objective order determines the clockwise layout, starting at twelve o'clock.
local _, addon = ...
local Objectives = {}
addon.Objectives = Objectives

-- Tile order in Assets/Textures/ObjectiveIcons.tga, from top left.
local iconTiles = {
    "LumberMill", "Stables", "Blacksmith", "Farm",
    "GoldMine", "Graveyard", "Bunker", "Watchtower",
    "Docks", "AllianceKeep", "HordeKeep", "Workshop",
    "Hangar", "Refinery", "Quarry", "Flag",
    "GreenGate", "BlueGate", "PurpleGate", "RedGate",
    "YellowGate", "RelicChamber", "Infirmary", "ReliefHut",
    "MageTower", "DraeneiRuins", "FelReaverRuins", "BloodElfTower",
    "Camp", "Ruins", "Shipwreck", "Midfield",
}
local icons = {}
for index, name in ipairs(iconTiles) do
    icons[name] = index - 1
end

function Objectives:GetIconTexCoords(name)
    local tile = icons[name] or icons.Flag
    local column, row = tile % 4, math.floor(tile / 4)
    -- Keep texture filtering inside this tile.
    return (column * 128 + 0.5) / 512, (column * 128 + 127.5) / 512,
        (row * 128 + 0.5) / 1024, (row * 128 + 127.5) / 1024
end

local battlegrounds = {
    -- Arathi Basin
    {
        uiMapID = 1461,
        instanceID = 529,
        name = "Arathi Basin",
        shortName = "AB",

        objectives = {
            {name = "Lumber Mill", abbr = "Lumber Mill", legacyAbbr = "LM", icon = "LumberMill"},
            {name = "Blacksmith", abbr = "Blacksmith", legacyAbbr = "BS", icon = "Blacksmith"},
            {name = "Farm", abbr = "Farm", legacyAbbr = "FM", icon = "Farm"},
            {name = "Gold Mine", abbr = "Gold Mine", legacyAbbr = "GM", icon = "GoldMine"},
            {name = "Stables", abbr = "Stables", legacyAbbr = "ST", icon = "Stables"},
        }
    },
    -- Warsong Gulch
    {
        uiMapID = 1460,
        instanceID = 489,
        name = "Warsong Gulch",
        shortName = "WSG",

        objectives = {
            {name = "Alliance Flag Room", abbr = "Alliance Flag Room", legacyAbbr = "AFR", icon = "AllianceKeep"},
            {name = "Alliance Graveyard", abbr = "Alliance Graveyard", legacyAbbr = "AGY", icon = "Graveyard"},
            {name = "Midfield", abbr = "Midfield", legacyAbbr = "MF", icon = "Midfield"},
            {name = "Horde Graveyard", abbr = "Horde Graveyard", legacyAbbr = "HGY", icon = "Graveyard"},
            {name = "Horde Flag Room", abbr = "Horde Flag Room", legacyAbbr = "HFR", icon = "HordeKeep"},
        }
    },
    -- Eye of the Storm
    {
        uiMapID = 112,
        instanceID = 566,
        name = "Eye of the Storm",
        shortName = "EOTS",

        objectives = {
            {name = "Mage Tower", abbr = "Mage Tower", legacyAbbr = "MT", icon = "MageTower"},
            {name = "Draenei Ruins", abbr = "Draenei Ruins", legacyAbbr = "DR", icon = "DraeneiRuins"},
            {name = "Fel Reaver Ruins", abbr = "Fel Reaver Ruins", legacyAbbr = "FR", icon = "FelReaverRuins"},
            {name = "Blood Elf Tower", abbr = "Blood Elf Tower", legacyAbbr = "BE", icon = "BloodElfTower"},
            {name = "Flag", abbr = "Flag", legacyAbbr = "FLAG", icon = "Flag"},
        }
    },
    -- Alterac Valley
    {
        uiMapID = 1459,
        instanceID = 30,
        name = "Alterac Valley",
        shortName = "AV",

        objectives = {
            -- Alliance side
            {name = "Stormpike Aid Station", abbr = "Stormpike Aid Station", legacyAbbr = "SA", icon = "Infirmary"},
            {name = "Stormpike Graveyard", abbr = "Stormpike Graveyard", legacyAbbr = "SG", icon = "Graveyard"},
            {name = "Stonehearth Graveyard", abbr = "Stonehearth Graveyard", legacyAbbr = "SH", icon = "Graveyard"},
            {name = "Stonehearth Bunker", abbr = "Stonehearth Bunker", legacyAbbr = "SB", icon = "Bunker"},
            {name = "Snowfall Graveyard", abbr = "Snowfall Graveyard", legacyAbbr = "SF", icon = "Graveyard"},
            {name = "Icewing Bunker", abbr = "Icewing Bunker", legacyAbbr = "IB", icon = "Bunker"},
            {name = "Dun Baldar North Bunker", abbr = "Dun Baldar North Bunker", legacyAbbr = "DB", icon = "Bunker"},
            {name = "Dun Baldar South Bunker", abbr = "Dun Baldar South Bunker", legacyAbbr = "DS", icon = "Bunker"},
            -- Horde side
            {name = "Frostwolf Graveyard", abbr = "Frostwolf Graveyard", legacyAbbr = "FG", icon = "Graveyard"},
            {name = "Frostwolf Relief Hut", abbr = "Frostwolf Relief Hut", legacyAbbr = "FR", icon = "ReliefHut"},
            {name = "West Frostwolf Tower", abbr = "West Frostwolf Tower", legacyAbbr = "WF", icon = "Watchtower"},
            {name = "East Frostwolf Tower", abbr = "East Frostwolf Tower", legacyAbbr = "EF", icon = "Watchtower"},
            {name = "Tower Point", abbr = "Tower Point", legacyAbbr = "TP", icon = "Watchtower"},
            {name = "Iceblood Graveyard", abbr = "Iceblood Graveyard", legacyAbbr = "IG", icon = "Graveyard"},
            {name = "Iceblood Tower", abbr = "Iceblood Tower", legacyAbbr = "IT", icon = "Watchtower"},
        }
    },
    -- Strand of the Ancients
    {
        uiMapID = 128,
        instanceID = 607,
        name = "Strand of the Ancients",
        shortName = "SOTA",

        objectives = {
            {name = "Green Gate", abbr = "Green Gate", legacyAbbr = "GG", icon = "GreenGate"},
            {name = "Blue Gate", abbr = "Blue Gate", legacyAbbr = "BG", icon = "BlueGate"},
            {name = "Purple Gate", abbr = "Purple Gate", legacyAbbr = "PG", icon = "PurpleGate"},
            {name = "Red Gate", abbr = "Red Gate", legacyAbbr = "RG", icon = "RedGate"},
            {name = "Yellow Gate", abbr = "Yellow Gate", legacyAbbr = "YG", icon = "YellowGate"},
            {name = "Chamber of Ancient Relics", abbr = "Chamber of Ancient Relics", legacyAbbr = "RELIC", icon = "RelicChamber"},
            {name = "East Graveyard", abbr = "East Graveyard", legacyAbbr = "EGY", icon = "Graveyard"},
            {name = "West Graveyard", abbr = "West Graveyard", legacyAbbr = "WGY", icon = "Graveyard"},
            {name = "South Graveyard", abbr = "South Graveyard", legacyAbbr = "SGY", icon = "Graveyard"},
            {name = "Docks", abbr = "Docks", legacyAbbr = "DK", icon = "Docks"},
        }
    },
    -- Isle of Conquest
    {
        uiMapID = 169,
        instanceID = 628,
        name = "Isle of Conquest",
        shortName = "IOC",

        objectives = {
            {name = "Horde Keep", abbr = "Horde Keep", legacyAbbr = "HK", icon = "HordeKeep"},
            {name = "Alliance Keep", abbr = "Alliance Keep", legacyAbbr = "AK", icon = "AllianceKeep"},
            {name = "Workshop", abbr = "Workshop", legacyAbbr = "WS", icon = "Workshop"},
            {name = "Docks", abbr = "Docks", legacyAbbr = "DK", icon = "Docks"},
            {name = "Hangar", abbr = "Hangar", legacyAbbr = "HG", icon = "Hangar"},
            {name = "Refinery", abbr = "Refinery", legacyAbbr = "RF", icon = "Refinery"},
            {name = "Quarry", abbr = "Quarry", legacyAbbr = "QY", icon = "Quarry"},
            {name = "Horde Graveyard", abbr = "Horde Graveyard", legacyAbbr = "HGY", icon = "Graveyard"},
            {name = "Alliance Graveyard", abbr = "Alliance Graveyard", legacyAbbr = "AGY", icon = "Graveyard"},
        }
    },
    {
        uiMapID = 2524,
        instanceID = 2997,
        name = "Darkspear Islands",
        shortName = "DI",
        objectives = {
            {name = "Abandoned Tower", abbr = "Abandoned Tower", legacyAbbr = "AT", icon = "Watchtower"},
            {name = "Camp", abbr = "Camp", legacyAbbr = "CAMP", icon = "Camp"},
            {name = "Ruins", abbr = "Ruins", legacyAbbr = "RUINS", icon = "Ruins"},
            {name = "Shipwreck Cove", abbr = "Shipwreck Cove", legacyAbbr = "SC", icon = "Shipwreck"},
            {name = "Central Flag", abbr = "Central Flag", legacyAbbr = "FLAG", icon = "Flag"},
        },
    },
}

local instances, maps = {}, {}
for _, bg in ipairs(battlegrounds) do
    maps[bg.uiMapID] = bg
    instances[bg.instanceID] = bg
end

-- Clients with remastered variants still use the same callouts.
instances[2106] = instances[489]
instances[2107] = instances[529]
instances[968] = instances[566]

function Objectives:GetBattlegrounds()
    return battlegrounds
end

function Objectives:GetForInstance(instanceID)
    return instances[instanceID]
end

function Objectives:GetForMap(uiMapID)
    return maps[uiMapID]
end

function Objectives:GetForName(name)
    name = name:lower():gsub("%s+", " ")
    for _, bg in ipairs(battlegrounds) do
        if bg.name:lower() == name or (bg.shortName and bg.shortName:lower() == name) then
            return bg
        end
    end
end

function Objectives:FindByAbbreviation(bg, abbreviation)
    for _, objective in ipairs(bg.objectives) do
        if objective.abbr == abbreviation then return objective end
    end
end
