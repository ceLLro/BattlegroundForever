-- Use instance IDs to identify battlegrounds independently of the client's language.
local _, addon = ...
local Detector = {}
addon.Detector = Detector

function Detector:CheckBattleground()
    local bg
    if addon.Events:IsInBattleground() then
        local instanceID = select(8, GetInstanceInfo())
        bg = addon.Objectives:GetForInstance(instanceID)
        if not bg and C_Map and C_Map.GetBestMapForUnit then
            bg = addon.Objectives:GetForMap(C_Map.GetBestMapForUnit("player"))
        end
    end

    if bg ~= self.currentBG then
        self:ClearBattleground()
        self.currentBG = bg
        if bg then
            addon:Debug("Detected " .. bg.name)
            addon:FireCallback("BG_ENTERED", bg)
        end
    end
    return bg
end

function Detector:ClearBattleground()
    local previous = self.currentBG
    self.currentBG = nil
    if previous then addon:FireCallback("BG_LEFT", previous) end
end

function Detector:GetCurrentBG()
    return self.currentBG
end

function Detector:GetCurrentObjectives()
    return self.currentBG and self.currentBG.objectives or {}
end

function Detector:GetObjectiveByAbbr(abbreviation)
    if self.currentBG then
        return addon.Objectives:FindByAbbreviation(self.currentBG, abbreviation)
    end
end
