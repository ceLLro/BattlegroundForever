-- BGDefenderRadial Input Handler
-- Handles middle mouse button, mouse movement, and keyboard input

local addonName, addon = ...
local InputHandler = {}
addon.InputHandler = InputHandler

local MenuRenderer = addon.MenuRenderer
local Geometry = addon.Geometry

-- State
InputHandler.isTracking = false
InputHandler.keybindFrame = nil
InputHandler.overrideKey = nil

function InputHandler:Initialize()
    addon:Debug("InputHandler: Initializing")
    
    -- Create secure keybind frame
    self:CreateKeybindFrame()
    
    -- Register keybinding
    self:RegisterKeybind()
    
    -- Register callbacks
    addon:RegisterCallback("CONFIG_CHANGED", function(key, value)
        if key == "keybind" then
            self:RegisterKeybind()
        end
    end)
    
    addon:RegisterCallback("REGEN_ENABLED", function()
        self:OnRegenEnabled()
    end)
    
    addon:RegisterCallback("REGEN_DISABLED", function()
        self:OnRegenDisabled()
    end)
    
    addon:RegisterCallback("ZONE_CHANGED", function()
        self:OnZoneChanged()
    end)
    
    addon:Debug("InputHandler: Initialized")
end

function InputHandler:CreateKeybindFrame()
    -- Secure frame for override bindings
    self.keybindFrame = CreateFrame("Button", "BGDefenderRadialKeybindFrame", UIParent, "SecureActionButtonTemplate")
    self.keybindFrame:SetAttribute("type", "click")
    self.keybindFrame:RegisterForClicks("AnyDown", "AnyUp")
    self.keybindFrame:SetScript("OnClick", function(self, button, down)
        if down then
            InputHandler:OnKeyDown(button)
        else
            InputHandler:OnKeyUp(button)
        end
    end)
    self.keybindFrame:Hide()
end

function InputHandler:RegisterKeybind()
    local key = addon.Config:Get("keybind") or "BUTTON3"
    
    -- Clear existing override
    if self.overrideKey then
        ClearOverrideBindings(self.keybindFrame)
        self.overrideKey = nil
    end
    
    -- Set new override binding
    -- Using SecureActionButtonTemplate with override binding
    SetOverrideBindingClick(self.keybindFrame, true, key, "BGDefenderRadialKeybindFrame", "LeftButton")
    self.overrideKey = key
    
    addon:Debug("InputHandler: Registered keybind " .. key)
end

function InputHandler:OnKeyDown(button)
    -- Only respond to left button (our override binding)
    if button ~= "LeftButton" then return end
    
    -- Check if enabled
    if not addon.Config:Get("enabled") then return end
    
    -- Check if in battleground
    if not addon.Events:IsInBattleground() then
        addon:Debug("Not in battleground, ignoring")
        return
    end
    
    -- Get current battleground data
    local bgData = addon.Detector and addon.Detector:GetCurrentBG()
    if not bgData then
        addon:Debug("No BG data available")
        return
    end
    
    addon:Debug("Opening radial menu for " .. bgData.name)
    
    -- Start tracking mouse
    self.isTracking = true
    self.dragStartX, self.dragStartY = GetCursorPosition()
    
    -- Show stage 1 menu
    if addon.MenuRenderer then
        addon.MenuRenderer:ShowObjectivesMenu(bgData)
    end
end

function InputHandler:OnKeyUp(button)
    if button ~= "LeftButton" then return end
    
    if not self.isTracking then return end
    
    -- Confirm selection if one is highlighted
    if addon.MenuRenderer and addon.MenuRenderer.activeMenu then
        local menu = addon.MenuRenderer.activeMenu
        if menu.selectedIndex then
            addon.MenuRenderer:ConfirmSelection()
        else
            -- No selection - cancel or go back
            if menu.stage == 1 then
                addon.MenuRenderer:HideMenu()
            elseif menu.stage == 2 then
                addon.MenuRenderer:ShowObjectivesMenu(menu.bgData)
            end
        end
    end
    
    self.isTracking = false
end

function InputHandler:OnRegenEnabled()
    -- Re-register keybind after combat
    self:RegisterKeybind()
end

function InputHandler:OnRegenDisabled()
    -- Close menu on combat start
    if addon.MenuRenderer then
        addon.MenuRenderer:HideMenu()
    end
    self.isTracking = false
end

function InputHandler:OnZoneChanged()
    -- Re-check battleground status
    if not addon.Events:IsInBattleground() then
        if addon.MenuRenderer then
            addon.MenuRenderer:HideMenu()
        end
        self.isTracking = false
    end
end

-- Update loop for mouse tracking (called from OnUpdate)
function InputHandler:Update()
    if not self.isTracking then return end
    
    if addon.MenuRenderer then
        addon.MenuRenderer:UpdateMouseSelection()
    end
end

-- Handle escape key to cancel
function InputHandler:OnEscapePressed()
    if self.isTracking and addon.MenuRenderer then
        addon.MenuRenderer:HideMenu()
        self.isTracking = false
        return true -- Consumed
    end
    return false
end

-- Hook escape key
local escapeFrame = CreateFrame("Frame")
escapeFrame:SetScript("OnKeyDown", function(self, key)
    if key == "ESCAPE" then
        InputHandler:OnEscapePressed()
    end
end)
escapeFrame:SetPropagateKeyboardInput(true)

-- For testing: manual trigger
function InputHandler:TestOpen()
    local bgData = addon.Detector and addon.Detector:GetCurrentBG()
    if bgData then
        self:OnKeyDown("LeftButton")
    else
        addon:Print("Not in a battleground")
    end
end