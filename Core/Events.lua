-- BGDefenderRadial Event Handling
-- Centralizes all game event registration and dispatch

local addonName, addon = ...
local Events = {}
addon.Events = Events

local eventFrame = CreateFrame("Frame", addonName .. "Events")
Events.frame = eventFrame

-- Event handlers registry
local handlers = {}

function Events:Initialize()
    addon:Debug("Events: Initializing")
    
    -- Register core events
    self:RegisterEvent("ZONE_CHANGED_NEW_AREA", "OnZoneChanged")
    self:RegisterEvent("ZONE_CHANGED", "OnZoneChanged")
    self:RegisterEvent("PLAYER_ENTERING_WORLD", "OnPlayerEnteringWorld")
    self:RegisterEvent("PLAYER_LEAVING_WORLD", "OnPlayerLeavingWorld")
    self:RegisterEvent("PLAYER_REGEN_ENABLED", "OnRegenEnabled")
    self:RegisterEvent("PLAYER_REGEN_DISABLED", "OnRegenDisabled")
    self:RegisterEvent("CHAT_MSG_ADDON", "OnAddonMessage")
    self:RegisterEvent("CHAT_MSG_BG_SYSTEM_HORDE", "OnBGSystemMessage")
    self:RegisterEvent("CHAT_MSG_BG_SYSTEM_ALLIANCE", "OnBGSystemMessage")
    self:RegisterEvent("CHAT_MSG_BG_SYSTEM_NEUTRAL", "OnBGSystemMessage")
    self:RegisterEvent("UPDATE_BATTLEFIELD_SCORE", "OnBattlefieldScoreUpdate")
    self:RegisterEvent("UPDATE_BATTLEFIELD_STATUS", "OnBattlefieldStatusUpdate")
    
    -- Set up event dispatch
    eventFrame:SetScript("OnEvent", function(self, event, ...)
        local handler = handlers[event]
        if handler then
            local ok, err = pcall(handler, ...)
            if not ok then
                addon:Print("|cffff0000Event handler error (" .. event .. "):|r " .. tostring(err))
            end
        end
    end)
    
    addon:Debug("Events: Registered " .. self:GetRegisteredCount() .. " events")
end

function Events:RegisterEvent(event, handlerName)
    if not eventFrame:IsEventRegistered(event) then
        eventFrame:RegisterEvent(event)
    end
    handlers[event] = self[handlerName] or function() end
end

function Events:UnregisterEvent(event)
    eventFrame:UnregisterEvent(event)
    handlers[event] = nil
end

function Events:GetRegisteredCount()
    local count = 0
    for _ in pairs(handlers) do count = count + 1 end
    return count
end

-- Zone change detection
function Events:OnZoneChanged()
    addon:Debug("Zone changed: " .. GetZoneText())
    addon:FireCallback("ZONE_CHANGED", GetZoneText(), GetSubZoneText(), GetMinimapZoneText())
    
    -- Check if we entered/left a battleground
    if addon.Detector then
        addon.Detector:CheckBattleground()
    end
end

function Events:OnPlayerEnteringWorld()
    addon:Debug("Player entering world")
    addon:FireCallback("PLAYER_ENTERING_WORLD")
    
    -- Check current zone on login/reload
    if addon.Detector then
        addon.Detector:CheckBattleground()
    end
end

function Events:OnPlayerLeavingWorld()
    addon:Debug("Player leaving world")
    addon:FireCallback("PLAYER_LEAVING_WORLD")
    
    -- Save settings
    if addon.Config then
        addon.Config:SaveToMacro()
    end
    
    -- Hide radial menu if open
    if addon.MenuRenderer then
        addon.MenuRenderer:HideMenu()
    end
end

-- Combat state
function Events:OnRegenEnabled()
    addon:Debug("Combat ended")
    addon:FireCallback("REGEN_ENABLED")
    
    -- Rebuild secure frames if needed
    if addon.InputHandler then
        addon.InputHandler:OnRegenEnabled()
    end
end

function Events:OnRegenDisabled()
    addon:Debug("Combat started")
    addon:FireCallback("REGEN_DISABLED")
    
    -- Close radial menu on combat start (safety)
    if addon.MenuRenderer then
        addon.MenuRenderer:HideMenu()
    end
end

-- Addon communication
function Events:OnAddonMessage(prefix, message, channel, sender)
    if prefix == "BGDR" and channel == "INSTANCE_CHAT" then
        addon:FireCallback("ADDON_MESSAGE_RECEIVED", message, sender)
    end
end

-- Battleground system messages
function Events:OnBGSystemMessage(message)
    addon:FireCallback("BG_SYSTEM_MESSAGE", message)
end

-- Battlefield updates
function Events:OnBattlefieldScoreUpdate()
    addon:FireCallback("BATTLEFIELD_SCORE_UPDATE")
end

function Events:OnBattlefieldStatusUpdate()
    addon:FireCallback("BATTLEFIELD_STATUS_UPDATE")
    
    -- Check for BG entry/exit
    for i = 1, GetMaxBattlefieldID() do
        local status = GetBattlefieldStatus(i)
        if status == "active" then
            addon:FireCallback("BATTLEFIELD_ENTERED", i)
        elseif status == "none" then
            addon:FireCallback("BATTLEFIELD_LEFT", i)
        end
    end
end

-- Utility: Check if in battleground
function Events:IsInBattleground()
    local inInstance, instanceType = IsInInstance()
    return inInstance and instanceType == "pvp"
end

-- Utility: Get current battlefield map ID
function Events:GetCurrentBattlefieldMapID()
    if C_Map and C_Map.GetBestMapForUnit then
        return C_Map.GetBestMapForUnit("player")
    end
    return nil
end