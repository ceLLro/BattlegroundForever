-- BGDefenderRadial Battleground Detector
-- Detects current battleground and provides map/objective data

local addonName, addon = ...
local Detector = {}
addon.Detector = Detector

local Objectives = addon.Objectives

-- Battleground configurations (Map IDs for WoW Forever)
-- Note: Map IDs may differ from retail; these are best estimates
Detector.BG_CONFIGS = {
    -- Arathi Basin
    [1461] = {
        mapID = 1461,
        name = "Arathi Basin",
        type = "nodes",
        objectives = {
            {name = "Lumber Mill", abbr = "LM", icon = "Interface/Icons/INV_Misc_Log_01", poiID = nil},
            {name = "Blacksmith", abbr = "BS", icon = "Interface/Icons/Trade_BlackSmithing", poiID = nil},
            {name = "Farm", abbr = "FM", icon = "Interface/Icons/INV_Misc_Food_Wheat_01", poiID = nil},
            {name = "Gold Mine", abbr = "GM", icon = "Interface/Icons/INV_Ore_Gold_01", poiID = nil},
            {name = "Stables", abbr = "ST", icon = "Interface/Icons/Ability_Mount_RidingHorse", poiID = nil},
        }
    },
    -- Warsong Gulch
    [1460] = {
        mapID = 1460,
        name = "Warsong Gulch",
        type = "ctf",
        objectives = {
            {name = "Flag Room", abbr = "FR", icon = "Interface/Icons/INV_BannerPVP_01"},
            {name = "Mid Field", abbr = "MF", icon = "Interface/Icons/INV_Misc_Flag_01"},
            {name = "Our Base", abbr = "OB", icon = "Interface/Icons/INV_BannerPVP_02"},
            {name = "Enemy Base", abbr = "EB", icon = "Interface/Icons/INV_BannerPVP_03"},
            {name = "Graveyard", abbr = "GY", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
        }
    },
    -- Eye of the Storm
    [1462] = {
        mapID = 1462,
        name = "Eye of the Storm",
        type = "nodes",
        objectives = {
            {name = "Mage Tower", abbr = "MT", icon = "Interface/Icons/Spell_Arcane_PortalDalaran"},
            {name = "Draenei Ruins", abbr = "DR", icon = "Interface/Icons/Spell_Arcane_TeleportExodar"},
            {name = "Fel Reaver Ruins", abbr = "FR", icon = "Interface/Icons/Spell_Shadow_ShadowBolt"},
            {name = "Blood Elf Tower", abbr = "BE", icon = "Interface/Icons/Spell_Fire_Fireball"},
        }
    },
    -- Alterac Valley
    [1459] = {
        mapID = 1459,
        name = "Alterac Valley",
        type = "av",
        objectives = {
            -- Alliance side
            {name = "Stormpike Aid Station", abbr = "SA", icon = "Interface/Icons/Spell_Holy_PrayerOfHealing02"},
            {name = "Stormpike Graveyard", abbr = "SG", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
            {name = "Stonehearth Graveyard", abbr = "SH", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
            {name = "Stonehearth Bunker", abbr = "SB", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Snowfall Graveyard", abbr = "SF", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
            {name = "Icewing Bunker", abbr = "IB", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Icewing Cavern", abbr = "IC", icon = "Interface/Icons/Spell_Frost_FrostArmor"},
            {name = "Dun Baldar North Bunker", abbr = "DB", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Dun Baldar South Bunker", abbr = "DS", icon = "Interface/Icons/INV_Misc_Flag_02"},
            -- Horde side
            {name = "Frostwolf Graveyard", abbr = "FG", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
            {name = "Frostwolf Relief Hut", abbr = "FR", icon = "Interface/Icons/Spell_Holy_PrayerOfHealing02"},
            {name = "West Frostwolf Tower", abbr = "WF", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "East Frostwolf Tower", abbr = "EF", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Tower Point", abbr = "TP", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Iceblood Graveyard", abbr = "IG", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
            {name = "Iceblood Tower", abbr = "IT", icon = "Interface/Icons/INV_Misc_Flag_02"},
            -- Neutral
            {name = "Korrak the Bloodrager", abbr = "KOR", icon = "Interface/Icons/Ability_Warrior_SavageBlow"},
        }
    },
    -- Strand of the Ancients
    [1463] = {
        mapID = 1463,
        name = "Strand of the Ancients",
        type = "assault",
        objectives = {
            {name = "Green Gate", abbr = "GG", icon = "Interface/Icons/Spell_Nature_NatureTouchGrow"},
            {name = "Blue Gate", abbr = "BG", icon = "Interface/Icons/Spell_Frost_FrostArmor"},
            {name = "Purple Gate", abbr = "PG", icon = "Interface/Icons/Spell_Shadow_ShadowBolt"},
            {name = "Red Gate", abbr = "RG", icon = "Interface/Icons/Spell_Fire_Fireball"},
            {name = "Yellow Gate", abbr = "YG", icon = "Interface/Icons/Spell_Nature_Lightning"},
            {name = "Ancient Courtyard", abbr = "AC", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Docks", abbr = "DK", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Graveyard", abbr = "GY", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
        }
    },
    -- Isle of Conquest
    [1464] = {
        mapID = 1464,
        name = "Isle of Conquest",
        type = "assault",
        objectives = {
            {name = "Horde Keep", abbr = "HK", icon = "Interface/Icons/INV_BannerPVP_01"},
            {name = "Alliance Keep", abbr = "AK", icon = "Interface/Icons/INV_BannerPVP_02"},
            {name = "Workshop", abbr = "WS", icon = "Interface/Icons/Trade_Engineering"},
            {name = "Docks", abbr = "DK", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Hangar", abbr = "HG", icon = "Interface/Icons/Ability_Vehicle_SiegeEngine"},
            {name = "Refinery", abbr = "RF", icon = "Interface/Icons/INV_Misc_Flag_02"},
            {name = "Horde Graveyard", abbr = "HGY", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
            {name = "Alliance Graveyard", abbr = "AGY", icon = "Interface/Icons/Spell_Shadow_AnimateDead"},
        }
    },
    -- Seething Shore (if available)
    -- Deepwind Gorge (if available)
}

-- Cache
Detector.currentBG = nil
Detector.lastCheck = 0

function Detector:Initialize()
    addon:Debug("Detector: Initializing")
    
    -- Register for zone changes
    addon:RegisterCallback("ZONE_CHANGED", function()
        self:CheckBattleground()
    end)
    
    addon:RegisterCallback("PLAYER_ENTERING_WORLD", function()
        self:CheckBattleground()
    end)
    
    addon:RegisterCallback("BATTLEFIELD_ENTERED", function()
        self:CheckBattleground()
    end)
    
    addon:RegisterCallback("BATTLEFIELD_LEFT", function()
        self:OnBattlefieldLeft()
    end)
    
    -- Initial check
    self:CheckBattleground()
    
    addon:Debug("Detector: Initialized")
end

function Detector:CheckBattleground()
    local now = GetTime()
    if now - self.lastCheck < 1 then return end -- Throttle
    self.lastCheck = now
    
    -- Check if in instance
    local inInstance, instanceType = IsInInstance()
    if not inInstance or instanceType ~= "pvp" then
        if self.currentBG then
            self:OnBattlefieldLeft()
        end
        return
    end
    
    -- Get map ID
    local mapID = C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player")
    
    -- Also try GetCurrentMapAreaID for older API
    if not mapID and GetCurrentMapAreaID then
        mapID = GetCurrentMapAreaID()
    end
    
    if not mapID then
        addon:Debug("Detector: Could not determine map ID")
        return
    end
    
    local config = self.BG_CONFIGS[mapID]
    if not config then
        addon:Debug("Detector: Unknown battleground map ID: " .. tostring(mapID))
        -- Try to get zone name as fallback
        local zoneName = GetZoneText()
        config = self:FindBGByName(zoneName)
    end
    
    if config then
        if not self.currentBG or self.currentBG.mapID ~= config.mapID then
            self.currentBG = config
            addon:Debug("Detector: Entered " .. config.name .. " (MapID: " .. mapID .. ")")
            addon:FireCallback("BG_ENTERED", config)
        end
    else
        addon:Debug("Detector: No config for map ID " .. tostring(mapID))
    end
end

function Detector:FindBGByName(zoneName)
    for _, config in pairs(self.BG_CONFIGS) do
        if config.name == zoneName then
            return config
        end
    end
    return nil
end

function Detector:OnBattlefieldLeft()
    if self.currentBG then
        addon:Debug("Detector: Left " .. self.currentBG.name)
        addon:FireCallback("BG_LEFT", self.currentBG)
        self.currentBG = nil
    end
end

function Detector:GetCurrentBG()
    return self.currentBG
end

function Detector:IsInBattleground()
    return self.currentBG ~= nil
end

-- Get objectives for current BG
function Detector:GetCurrentObjectives()
    if not self.currentBG then return {} end
    return self.currentBG.objectives or {}
end

-- Get objective by abbreviation
function Detector:GetObjectiveByAbbr(abbr)
    if not self.currentBG then return nil end
    
    for _, obj in ipairs(self.currentBG.objectives or {}) do
        if obj.abbr == abbr then
            return obj
        end
    end
    return nil
end

-- Dynamic objective updates (for AV towers, etc.)
function Detector:UpdateObjectivesFromPOI()
    if not self.currentBG then return end
    
    if self.currentBG.type ~= "av" and self.currentBG.type ~= "assault" then return end
    
    -- Use Area POI system for dynamic objectives
    if C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap then
        local pois = C_AreaPoiInfo.GetAreaPOIForMap(self.currentBG.mapID)
        if pois then
            for _, poiID in ipairs(pois) do
                local poi = C_AreaPoiInfo.GetAreaPOIInfo(self.currentBG.mapID, poiID)
                if poi then
                    self:ProcessPOI(poi)
                end
            end
        end
    end
end

function Detector:ProcessPOI(poi)
    -- Match POI to objective
    for _, obj in ipairs(self.currentBG.objectives or {}) do
        if obj.poiID == poi.poiID or obj.name == poi.name then
            -- Update objective state based on POI
            obj.atlasName = poi.atlasName
            obj.textureIndex = poi.textureIndex
            obj.isCapturable = poi.isCapturable
            break
        end
    end
end

-- Register for POI updates
function Detector:RegisterPOIUpdates()
    if C_AreaPoiInfo and C_AreaPoiInfo.RegisterAreaPOIUpdate then
        C_AreaPoiInfo.RegisterAreaPOIUpdate(function()
            self:UpdateObjectivesFromPOI()
        end)
    end
end