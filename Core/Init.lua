-- BattlegroundForever addon lifecycle
local addonName, addon = ...
_G[addonName] = addon

addon.VERSION = "1.0"
addon.NAME = "Battleground Forever"

function BattlegroundForever_OpenSettings()
    addon.SettingsPanel:Open()
end

local callbacks = {}

function addon:RegisterCallback(event, handler)
    callbacks[event] = callbacks[event] or {}
    table.insert(callbacks[event], handler)
end

function addon:FireCallback(event, ...)
    for _, handler in ipairs(callbacks[event] or {}) do
        handler(...)
    end
end

function addon:Print(message)
    print("|cff8ce2d2" .. self.NAME .. ":|r " .. tostring(message))
end

function addon:Debug(message)
    if self.Config.db and self.Config:Get("debug") then
        self:Print(message)
    end
end

local function startTest(arguments)
    local output, map = arguments:match("^(%S+)%s*(.*)$")
    if output ~= "local" and output ~= "say" then
        output, map = nil, arguments
    end
    local battleground
    if map ~= "" then
        battleground = addon.Objectives:GetForName(map)
        if not battleground then
            addon:Print("Unknown battleground. Pick a map in /bgf practice or use its name, such as /bgf test local Alterac Valley.")
            return
        end
    end
    addon.SettingsPanel:StartTest(output, battleground)
end

local function registerSlashCommands()
    SLASH_BATTLEGROUNDFOREVER1 = "/bgf"
    SLASH_BATTLEGROUNDFOREVER2 = "/bgforever"
    SLASH_BATTLEGROUNDFOREVER3 = "/battlegroundforever"
    SLASH_BATTLEGROUNDFOREVER4 = "/bgdr"
    SLASH_BATTLEGROUNDFOREVER5 = "/bgdefenderradial"
    SlashCmdList.BATTLEGROUNDFOREVER = function(message)
        local command = message:match("^%s*(.-)%s*$"):lower()
        if command == "" or command == "config" or command == "settings" then
            addon.SettingsPanel:Open()
        elseif command == "debug" then
            local enabled = not addon.Config:Get("debug")
            addon.Config:Set("debug", enabled)
            addon:Print("Debug mode " .. (enabled and "enabled." or "disabled."))
        elseif command == "reset" then
            addon.Config:ResetDatabase()
            addon:Print("Settings restored to defaults.")
        elseif command == "test" or command:match("^test%s") then
            startTest(command:match("^test%s*(.*)$"))
        elseif command == "messages" then
            addon.MessagesPanel:Open()
        elseif command == "practice" then
            addon.SettingsPanel:Open("practice")
        elseif command == "activity" then
            addon.SettingsPanel:Open("activity")
        else
            addon:Print("Commands: /bgf [config|debug|messages|practice|activity|reset|test [local|say] [map]]")
        end
    end
end

local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    addon.Config:Initialize()
    addon.Comms:Initialize()
    addon.State:Initialize()
    addon.Broadcaster:Initialize()
    addon.MenuRenderer:Initialize()
    addon.InputHandler:Initialize()
    addon.SecureWheel:Initialize()
    addon.Events:Initialize()
    registerSlashCommands()
    addon.SettingsPanel:Initialize()
    addon.MinimapMenu:Initialize()
end)
