-- BGDefenderRadial Configuration & SavedVariables
-- Handles WoW Forever's SavedVariables bug (not loaded on startup)

local addonName, addon = ...
local Config = {}
addon.Config = Config

-- Default configuration
local defaults = {
    profile = {
        -- General
        enabled = true,
        debug = false,
        
        -- Menu appearance
        menuScale = 1.0,
        deadzoneRadius = 40,
        animationSpeed = 1.0,
        
        -- Visual
        useCustomArt = true,
        highlightColor = { r = 1, g = 0.8, b = 0, a = 0.6 },
        showSyncState = true,
        showObjectiveIcons = true,
        showObjectiveLabels = true,
        
        -- Sync
        enableSync = true,
        broadcastReports = true,
        showTeammates = true,
        syncThrottle = 1.0, -- seconds between sync updates per objective
        
        -- Keybindings
        keybind = "BUTTON3", -- Middle mouse button
        
        -- Per-battleground settings (populated dynamically)
        battlegrounds = {},
    },
    global = {
        -- Global settings shared across characters
        version = 1,
        firstRun = true,
    }
}

-- Database references
Config.db = nil
Config.dbGlobal = nil

-- Forever SavedVariables workaround
-- The client writes SV on exit but never reads them back on startup
-- Solution: Use a macro to store/load settings (ForeverCompat pattern)
local SV_MACRO_NAME = "BGDefenderRadial_SV"
local SV_MACRO_ICON = "INV_MISC_QUESTIONMARK"

function Config:Initialize()
    self:LoadDatabase()
    self:RegisterDefaults()
end

function Config:LoadDatabase()
    -- Try AceDB first (standard approach)
    if addon.AceDB then
        Config.db = addon.AceDB:New("BGDefenderRadialDB", defaults, true)
        Config.dbGlobal = addon.AceDB:New("BGDefenderRadialGlobalDB", defaults.global, true)
        
        -- Check if SV actually loaded (Forever bug: they're nil on first load)
        if Config.db and Config.db.profile then
            addon:Debug("AceDB loaded successfully")
            return Config.db
        end
    end
    
    -- Fallback: Manual SV loading with macro workaround
    addon:Debug("Using Forever SavedVariables workaround")
    return self:LoadFromMacro()
end

function Config:LoadFromMacro()
    -- Try to load from macro (persists across sessions)
    local macroIndex = GetMacroIndexByName(SV_MACRO_NAME)
    local savedData = nil
    
    if macroIndex > 0 then
        local macroBody = GetMacroBody(macroIndex)
        if macroBody and macroBody ~= "" then
            -- Macro body contains serialized settings
            local func, err = loadstring(macroBody)
            if func then
                local ok, data = pcall(func)
                if ok and type(data) == "table" then
                    savedData = data
                    addon:Debug("Loaded settings from macro")
                end
            end
        end
    end
    
    -- Merge with defaults
    local profile = CopyTable(defaults.profile)
    local global = CopyTable(defaults.global)
    
    if savedData then
        if savedData.profile then
            self:MergeTable(profile, savedData.profile)
        end
        if savedData.global then
            self:MergeTable(global, savedData.global)
        end
    end
    
    -- Create mock database objects
    Config.db = {
        profile = profile,
        global = global,
        RegisterCallback = function() end,
        UnregisterCallback = function() end,
    }
    Config.dbGlobal = Config.db
    
    -- Save to macro on changes
    self:SetupMacroSave()
    
    return Config.db
end

function Config:SetupMacroSave()
    -- Save to macro on logout or periodically
    local saveFrame = CreateFrame("Frame")
    saveFrame:RegisterEvent("PLAYER_LOGOUT")
    saveFrame:RegisterEvent("PLAYER_QUITING")
    saveFrame:SetScript("OnEvent", function()
        Config:SaveToMacro()
    end)
    
    -- Also save on profile changes
    if Config.db and Config.db.RegisterCallback then
        Config.db.RegisterCallback(Config, "OnProfileChanged", "SaveToMacro")
        Config.db.RegisterCallback(Config, "OnProfileCopied", "SaveToMacro")
        Config.db.RegisterCallback(Config, "OnProfileReset", "SaveToMacro")
    end
end

function Config:SaveToMacro()
    local data = {
        profile = Config.db.profile,
        global = Config.db.global,
    }
    
    -- Serialize to Lua code
    local serialized = self:Serialize(data)
    local macroText = "return " .. serialized
    
    -- Create or update macro
    local macroIndex = GetMacroIndexByName(SV_MACRO_NAME)
    if macroIndex > 0 then
        EditMacro(macroIndex, SV_MACRO_NAME, SV_MACRO_ICON, macroText)
    else
        CreateMacro(SV_MACRO_NAME, SV_MACRO_ICON, macroText, false)
    end
    
    addon:Debug("Settings saved to macro")
end

-- Simple table serialization (for macro storage)
function Config:Serialize(tbl, indent)
    indent = indent or 0
    local spaces = string.rep("  ", indent)
    local parts = {}
    
    for k, v in pairs(tbl) do
        local key = type(k) == "string" and ("[" .. string.format("%q", k) .. "]") or "[" .. tostring(k) .. "]"
        local value
        
        if type(v) == "table" then
            value = self:Serialize(v, indent + 1)
        elseif type(v) == "string" then
            value = string.format("%q", v)
        elseif type(v) == "number" or type(v) == "boolean" then
            value = tostring(v)
        else
            value = "nil"
        end
        
        table.insert(parts, spaces .. "  " .. key .. " = " .. value)
    end
    
    return "{\n" .. table.concat(parts, ",\n") .. "\n" .. spaces .. "}"
end

function Config:MergeTable(target, source)
    for k, v in pairs(source) do
        if type(v) == "table" and type(target[k]) == "table" then
            self:MergeTable(target[k], v)
        else
            target[k] = v
        end
    end
end

function Config:RegisterDefaults()
    -- Ensure all profile keys exist
    for k, v in pairs(defaults.profile) do
        if Config.db.profile[k] == nil then
            Config.db.profile[k] = v
        end
    end
    for k, v in pairs(defaults.global) do
        if Config.db.global[k] == nil then
            Config.db.global[k] = v
        end
    end
end

function Config:Get(key)
    local keys = {strsplit(".", key)}
    local value = Config.db.profile
    for _, k in ipairs(keys) do
        if value then value = value[k] end
    end
    return value
end

function Config:Set(key, value)
    local keys = {strsplit(".", key)}
    local tbl = Config.db.profile
    for i = 1, #keys - 1 do
        local k = keys[i]
        if not tbl[k] then tbl[k] = {} end
        tbl = tbl[k]
    end
    tbl[keys[#keys]] = value
    
    -- Fire change callback
    addon:FireCallback("CONFIG_CHANGED", key, value)
    
    -- Save to macro
    self:SaveToMacro()
end

function Config:ResetDatabase()
    Config.db.profile = CopyTable(defaults.profile)
    Config.db.global = CopyTable(defaults.global)
    self:SaveToMacro()
    addon:Print("Configuration reset to defaults")
end

-- Get/set with default fallback
function Config:GetDefault(key, default)
    local value = self:Get(key)
    return value ~= nil and value or default
end

-- Battleground-specific config
function Config:GetBGConfig(mapID)
    local bgKey = tostring(mapID)
    if not Config.db.profile.battlegrounds[bgKey] then
        Config.db.profile.battlegrounds[bgKey] = {
            enabled = true,
            customObjectives = nil,
        }
    end
    return Config.db.profile.battlegrounds[bgKey]
end

function Config:SetBGConfig(mapID, key, value)
    local bgConfig = self:GetBGConfig(mapID)
    bgConfig[key] = value
    self:SaveToMacro()
end