-- BGDefenderRadial Core Initialization
-- WoW Forever (Interface 16001) - Modern Mainline API

local addonName, addon = ...
_G[addonName] = addon

addon.VERSION = "1.0.0"
addon.NAME = "BG Defender Radial"

-- Global namespace for cross-file access
BGDefenderRadial = addon

-- Library stubs (will be replaced with actual libs if embedded)
addon.LibStub = LibStub
addon.AceAddon = addon.LibStub and addon.LibStub("AceAddon-3.0", true)
addon.AceConfig = addon.LibStub and addon.LibStub("AceConfig-3.0", true)
addon.AceConfigDialog = addon.LibStub and addon.LibStub("AceConfigDialog-3.0", true)
addon.AceDB = addon.LibStub and addon.LibStub("AceDB-3.0", true)

-- Event frame for addon lifecycle
local eventFrame = CreateFrame("Frame", addonName .. "EventFrame")
addon.eventFrame = eventFrame

-- Callback registry for inter-module communication
local callbacks = {}
addon.callbacks = callbacks

function addon:RegisterCallback(event, func)
    if not callbacks[event] then callbacks[event] = {} end
    table.insert(callbacks[event], func)
end

function addon:UnregisterCallback(event, func)
    if not callbacks[event] then return end
    for i, f in ipairs(callbacks[event]) do
        if f == func then
            table.remove(callbacks[event], i)
            break
        end
    end
end

function addon:FireCallback(event, ...)
    if not callbacks[event] then return end
    for _, func in ipairs(callbacks[event]) do
        local ok, err = pcall(func, ...)
        if not ok then
            print("|cffff0000" .. addonName .. " callback error:|r " .. tostring(err))
        end
    end
end

-- Print helper
function addon:Print(msg)
    print("|cff00ff00" .. addonName .. ":|r " .. tostring(msg))
end

function addon:Debug(msg)
    if addon.db and addon.db.profile.debug then
        print("|cff8888ff" .. addonName .. " Debug:|r " .. tostring(msg))
    end
end

-- Initialize modules
local function InitializeModules()
    addon:Debug("Initializing modules...")
    
    -- Core modules (load order matters)
    if addon.Config then addon.Config:Initialize() end
    if addon.Events then addon.Events:Initialize() end
    if addon.Comms then addon.Comms:Initialize() end
    
    -- Radial menu
    if addon.Geometry then addon.Geometry:Initialize() end
    if addon.MenuRenderer then addon.MenuRenderer:Initialize() end
    if addon.InputHandler then addon.InputHandler:Initialize() end
    if addon.Animations then addon.Animations:Initialize() end
    
    -- Battlegrounds
    if addon.Detector then addon.Detector:Initialize() end
    if addon.Objectives then addon.Objectives:Initialize() end
    if addon.Abbreviations then addon.Abbreviations:Initialize() end
    
    -- Sync
    if addon.Protocol then addon.Protocol:Initialize() end
    if addon.State then addon.State:Initialize() end
    if addon.Broadcaster then addon.Broadcaster:Initialize() end
    
    -- UI
    if addon.SettingsPanel then addon.SettingsPanel:Initialize() end
    if addon.Keybindings then addon.Keybindings:Initialize() end
    
    addon:Debug("All modules initialized")
end

-- Addon loaded event
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:SetScript("OnEvent", function(self, event, name)
    if name == addonName then
        self:UnregisterEvent("ADDON_LOADED")
        
        -- Load saved variables (with Forever workaround)
        addon.db = addon.Config:LoadDatabase()
        
        -- Initialize all modules
        InitializeModules()
        
        -- Register slash commands
        addon:RegisterSlashCommands()
        
        addon:Print("Loaded v" .. addon.VERSION)
    end
end)

-- Player login (for things that need player data)
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:SetScript("OnEvent", function(self, event)
    addon:FireCallback("PLAYER_LOGIN")
    
    -- Register keybinding after login
    if addon.Keybindings then
        addon.Keybindings:RegisterKeybind()
    end
end)

-- Slash commands
function addon:RegisterSlashCommands()
    SLASH_BGDEFENDERRADIAL1 = "/bgdr"
    SLASH_BGDEFENDERRADIAL2 = "/bgdefenderradial"
    SlashCmdList["BGDEFENDERRADIAL"] = function(msg)
        msg = msg:lower():trim()
        if msg == "" or msg == "config" or msg == "settings" then
            addon.SettingsPanel:Open()
        elseif msg == "debug" then
            addon.db.profile.debug = not addon.db.profile.debug
            addon:Print("Debug mode: " .. (addon.db.profile.debug and "ON" or "OFF"))
        elseif msg == "reset" then
            addon.Config:ResetDatabase()
            ReloadUI()
        elseif msg == "test" then
            addon:TestRadialMenu()
        else
            addon:Print("Commands: /bgdr [config|debug|reset|test]")
        end
    end
end

-- Test function for development
function addon:TestRadialMenu()
    local bgData = {
        name = "Test BG",
        objectives = {
            {name = "Lumber Mill", abbr = "LM", icon = "Interface/Icons/INV_Misc_Log_01"},
            {name = "Blacksmith", abbr = "BS", icon = "Interface/Icons/Trade_BlackSmithing"},
            {name = "Farm", abbr = "FM", icon = "Interface/Icons/INV_Misc_Food_Wheat_01"},
            {name = "Gold Mine", abbr = "GM", icon = "Interface/Icons/INV_Ore_Gold_01"},
            {name = "Stables", abbr = "ST", icon = "Interface/Icons/Ability_Mount_RidingHorse"},
        }
    }
    if addon.MenuRenderer then
        addon.MenuRenderer:ShowObjectivesMenu(bgData)
    end
end

-- Global function for addon compartment
function BGDefenderRadial_OpenSettings()
    if addon.SettingsPanel then
        addon.SettingsPanel:Open()
    end
end