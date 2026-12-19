-- Dispatch client events for battleground lifecycle, input and team sync.
local _, addon = ...
local Events = {}
addon.Events = Events

function Events:IsInBattleground()
    local inInstance, instanceType = IsInInstance()
    return inInstance and instanceType == "pvp"
end

function Events:Initialize()
    local frame = CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:RegisterEvent("PLAYER_LEAVING_WORLD")
    frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
    frame:RegisterEvent("UPDATE_BATTLEFIELD_STATUS")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("CHAT_MSG_ADDON")
    frame:SetScript("OnEvent", function(_, event, ...)
        if event == "CHAT_MSG_ADDON" then
            addon.Comms:OnAddonMessage(...)
        elseif event == "PLAYER_REGEN_ENABLED" then
            if addon.SecureWheel.pending then addon.SecureWheel:Configure() end
        elseif event == "PLAYER_LEAVING_WORLD" then
            addon.InputHandler:OnLeavingWorld()
            addon.Detector:ClearBattleground()
        else
            if event == "PLAYER_ENTERING_WORLD" then
                addon.InputHandler:OnEnteringWorld()
            end
            addon.Detector:CheckBattleground()
        end
    end)
end
