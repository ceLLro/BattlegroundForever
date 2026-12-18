-- BGDefenderRadial Keybindings
-- Manages user-configurable keybindings for the radial menu

local addonName, addon = ...
local Keybindings = {}
addon.Keybindings = Keybindings

local Config = addon.Config

-- Binding constants
Keybindings.BINDING_NAME = "BGDEFENDERRADIAL_OPENMENU"
Keybindings.BINDING_HEADER = "BG Defender Radial"
Keybindings.BINDING_ACTION = "CLICK BGDefenderRadialKeybindFrame:LeftButton"

function Keybindings:Initialize()
    addon:Debug("Keybindings: Initializing")
    
    -- Create binding header and action in Blizzard's binding system
    self:RegisterBinding()
    
    -- Register initial keybind
    self:RegisterKeybind()
    
    addon:Debug("Keybindings: Initialized")
end

function Keybindings:RegisterBinding()
    -- This creates the binding in WoW's keybinding UI
    -- The actual binding is stored in the user's bindings-cache.wtf
    -- We just need to ensure our secure button can receive the binding
    
    -- The binding is handled via SetOverrideBindingClick in InputHandler
    -- This function ensures the binding category exists
end

function Keybindings:RegisterKeybind()
    local key = Config:Get("keybind") or "BUTTON3"
    
    -- Clear any existing override
    local frame = _G["BGDefenderRadialKeybindFrame"]
    if frame then
        ClearOverrideBindings(frame)
        
        -- Set new override binding
        -- Priority: true means it overrides other bindings
        SetOverrideBindingClick(frame, true, key, "BGDefenderRadialKeybindFrame", "LeftButton")
        
        addon:Debug("Keybindings: Registered override for " .. key)
    end
end

function Keybindings:UnregisterKeybind()
    local frame = _G["BGDefenderRadialKeybindFrame"]
    if frame then
        ClearOverrideBindings(frame)
        addon:Debug("Keybindings: Cleared override bindings")
    end
end

function Keybindings:GetCurrentKeybind()
    return Config:Get("keybind") or "BUTTON3"
end

function Keybindings:SetKeybind(key)
    if not key or key == "" then
        key = "BUTTON3"
    end
    
    Config:Set("keybind", key)
    self:RegisterKeybind()
    
    addon:Print("Keybind set to: " .. key)
end

function Keybindings:ResetToDefault()
    self:SetKeybind("BUTTON3")
end

-- Validate keybind format
function Keybindings:IsValidKeybind(key)
    if not key then return false end
    
    -- Valid formats: BUTTON1-31, KEY_*, MOUSEWHEELUP/DOWN, 
    -- with optional modifiers: SHIFT-, CTRL-, ALT-, META-
    local validKeys = {
        ["BUTTON1"] = true, ["BUTTON2"] = true, ["BUTTON3"] = true,
        ["BUTTON4"] = true, ["BUTTON5"] = true,
        ["MOUSEWHEELUP"] = true, ["MOUSEWHEELDOWN"] = true,
    }
    
    -- Check for modifier prefixes
    local baseKey = key
    local modifiers = {"SHIFT-", "CTRL-", "ALT-", "META-"}
    for _, mod in ipairs(modifiers) do
        if key:sub(1, #mod) == mod then
            baseKey = key:sub(#mod + 1)
            break
        end
    end
    
    -- Check if base key is valid
    if validKeys[baseKey] then return true end
    
    -- Check for keyboard keys (A-Z, 0-9, F1-F24, etc.)
    if baseKey:match("^[A-Z]$") or baseKey:match("^[0-9]$") or baseKey:match("^F%d+$") then
        return true
    end
    
    -- Check for special keys
    local specialKeys = {
        "SPACE", "ENTER", "ESCAPE", "TAB", "BACKSPACE", "DELETE",
        "HOME", "END", "PAGEUP", "PAGEDOWN", "INSERT",
        "UP", "DOWN", "LEFT", "RIGHT",
        "NUMPAD0", "NUMPAD1", "NUMPAD2", "NUMPAD3", "NUMPAD4",
        "NUMPAD5", "NUMPAD6", "NUMPAD7", "NUMPAD8", "NUMPAD9",
        "NUMPADMULTIPLY", "NUMPADPLUS", "NUMPADMINUS", "NUMPADDIVIDE",
    }
    
    for _, sk in ipairs(specialKeys) do
        if baseKey == sk then return true end
    end
    
    return false
end

-- Get binding text for display
function Keybindings:GetBindingText(key)
    key = key or self:GetCurrentKeybind()
    
    -- Convert to user-friendly format
    local display = key
    display = display:gsub("BUTTON1", "Left Click")
    display = display:gsub("BUTTON2", "Right Click")
    display = display:gsub("BUTTON3", "Middle Click")
    display = display:gsub("BUTTON4", "Button 4")
    display = display:gsub("BUTTON5", "Button 5")
    display = display:gsub("MOUSEWHEELUP", "Mouse Wheel Up")
    display = display:gsub("MOUSEWHEELDOWN", "Mouse Wheel Down")
    display = display:gsub("SHIFT%-", "Shift + ")
    display = display:gsub("CTRL%-", "Ctrl + ")
    display = display:gsub("ALT%-", "Alt + ")
    display = display:gsub("META%-", "Meta + ")
    
    return display
end

-- Hook into Blizzard's keybinding UI
function Keybindings:HookKeybindingUI()
    -- Add our binding category if it doesn't exist
    if not _G["BINDING_HEADER_BGDEFENDERRADIAL"] then
        _G["BINDING_HEADER_BGDEFENDERRADIAL"] = "BG Defender Radial"
    end
    
    if not _G["BINDING_NAME_BGDEFENDERRADIAL_OPENMENU"] then
        _G["BINDING_NAME_BGDEFENDERRADIAL_OPENMENU"] = "Open Radial Menu"
    end
end

-- Call hook on load
Keybindings:HookKeybindingUI()