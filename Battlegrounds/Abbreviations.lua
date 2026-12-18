-- BGDefenderRadial Abbreviations
-- Standard abbreviations for battleground objectives

local addonName, addon = ...
local Abbreviations = {}
addon.Abbreviations = Abbreviations

-- Master abbreviation table
-- Format: [mapID] = { [fullName] = "ABBR", ... }
Abbreviations.MAP_ABBREVIATIONS = {
    -- Arathi Basin
    [1461] = {
        ["Lumber Mill"] = "LM",
        ["Blacksmith"] = "BS",
        ["Farm"] = "FM",
        ["Gold Mine"] = "GM",
        ["Stables"] = "ST",
    },
    -- Warsong Gulch
    [1460] = {
        ["Flag Room"] = "FR",
        ["Mid Field"] = "MF",
        ["Our Base"] = "OB",
        ["Enemy Base"] = "EB",
        ["Graveyard"] = "GY",
        ["Alliance Flag Room"] = "AFR",
        ["Horde Flag Room"] = "HFR",
    },
    -- Eye of the Storm
    [1462] = {
        ["Mage Tower"] = "MT",
        ["Draenei Ruins"] = "DR",
        ["Fel Reaver Ruins"] = "FR",
        ["Blood Elf Tower"] = "BE",
    },
    -- Alterac Valley
    [1459] = {
        ["Stormpike Aid Station"] = "SA",
        ["Stormpike Graveyard"] = "SG",
        ["Stonehearth Graveyard"] = "SH",
        ["Stonehearth Bunker"] = "SB",
        ["Snowfall Graveyard"] = "SF",
        ["Icewing Bunker"] = "IB",
        ["Icewing Cavern"] = "IC",
        ["Dun Baldar North Bunker"] = "DB",
        ["Dun Baldar South Bunker"] = "DS",
        ["Frostwolf Graveyard"] = "FG",
        ["Frostwolf Relief Hut"] = "FR",
        ["West Frostwolf Tower"] = "WF",
        ["East Frostwolf Tower"] = "EF",
        ["Tower Point"] = "TP",
        ["Iceblood Graveyard"] = "IG",
        ["Iceblood Tower"] = "IT",
        ["Korrak the Bloodrager"] = "KOR",
    },
    -- Strand of the Ancients
    [1463] = {
        ["Green Gate"] = "GG",
        ["Blue Gate"] = "BG",
        ["Purple Gate"] = "PG",
        ["Red Gate"] = "RG",
        ["Yellow Gate"] = "YG",
        ["Ancient Courtyard"] = "AC",
        ["Docks"] = "DK",
        ["Graveyard"] = "GY",
    },
    -- Isle of Conquest
    [1464] = {
        ["Horde Keep"] = "HK",
        ["Alliance Keep"] = "AK",
        ["Workshop"] = "WS",
        ["Docks"] = "DK",
        ["Hangar"] = "HG",
        ["Refinery"] = "RF",
        ["Horde Graveyard"] = "HGY",
        ["Alliance Graveyard"] = "AGY",
    },
}

-- Reverse lookup: abbreviation -> full name
Abbreviations.REVERSE_LOOKUP = {}

function Abbreviations:Initialize()
    -- Build reverse lookup
    for mapID, abbrevs in pairs(self.MAP_ABBREVIATIONS) do
        self.REVERSE_LOOKUP[mapID] = {}
        for fullName, abbr in pairs(abbrevs) do
            self.REVERSE_LOOKUP[mapID][abbr] = fullName
        end
    end
    
    addon:Debug("Abbreviations: Initialized")
end

-- Get abbreviation for objective in current BG
function Abbreviations:GetAbbreviation(mapID, fullName)
    local abbrevs = self.MAP_ABBREVIATIONS[mapID]
    if not abbrevs then return fullName end
    
    return abbrevs[fullName] or fullName
end

-- Get full name from abbreviation
function Abbreviations:GetFullName(mapID, abbreviation)
    local reverse = self.REVERSE_LOOKUP[mapID]
    if not reverse then return abbreviation end
    
    return reverse[abbreviation] or abbreviation
end

-- Get all abbreviations for a map
function Abbreviations:GetAllForMap(mapID)
    return self.MAP_ABBREVIATIONS[mapID] or {}
end

-- Format INC message
function Abbreviations:FormatInc(mapID, abbreviation, count)
    local countStr = (count == "5+" or (tonumber(count) or 0) >= 5) and "5+" or tostring(count)
    return string.format("INC %s %s", abbreviation, countStr)
end

-- Format DEF message
function Abbreviations:FormatDefend(mapID, abbreviation)
    return string.format("DEF %s", abbreviation)
end

-- Format SAFE message
function Abbreviations:FormatSafe(mapID, abbreviation)
    return string.format("SAFE %s", abbreviation)
end

-- Parse incoming message
function Abbreviations:ParseMessage(message)
    -- Try to parse "INC LM 3" or "DEF BS" etc.
    local msgType, abbr, count = strsplit(" ", message)
    
    if msgType and abbr then
        return {
            type = msgType:upper(),
            abbreviation = abbr:upper(),
            count = count and tonumber(count) or nil,
        }
    end
    
    return nil
end

-- Validate abbreviation exists for map
function Abbreviations:IsValid(mapID, abbreviation)
    local abbrevs = self.MAP_ABBREVIATIONS[mapID]
    if not abbrevs then return false end
    
    for _, abbr in pairs(abbrevs) do
        if abbr == abbreviation then return true end
    end
    
    return false
end

-- Get abbreviation for objective object
function Abbreviations:GetForObjective(objective)
    if not objective then return "??" end
    return objective.abbr or "??"
end