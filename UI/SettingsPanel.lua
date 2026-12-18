-- BGDefenderRadial Settings Panel
-- Configuration UI using AceConfig-3.0 or native Blizzard options

local addonName, addon = ...
local SettingsPanel = {}
addon.SettingsPanel = SettingsPanel

local Config = addon.Config

-- Options table for AceConfig
SettingsPanel.options = {
    name = "BG Defender Radial",
    type = "group",
    args = {
        header = {
            order = 1,
            type = "header",
            name = "|cff00ff00BG Defender Radial|r v" .. addon.VERSION,
        },
        general = {
            order = 10,
            type = "group",
            name = "General",
            inline = true,
            args = {
                enabled = {
                    order = 1,
                    type = "toggle",
                    name = "Enable Addon",
                    desc = "Master toggle for the addon",
                    get = function() return Config:Get("enabled") end,
                    set = function(_, val) Config:Set("enabled", val) end,
                    width = "full",
                },
                debug = {
                    order = 2,
                    type = "toggle",
                    name = "Debug Mode",
                    desc = "Print debug messages to chat",
                    get = function() return Config:Get("debug") end,
                    set = function(_, val) Config:Set("debug", val) end,
                    width = "full",
                },
            }
        },
        menu = {
            order = 20,
            type = "group",
            name = "Radial Menu",
            inline = true,
            args = {
                menuScale = {
                    order = 1,
                    type = "range",
                    name = "Menu Scale",
                    desc = "Size of the radial menu",
                    min = 0.5, max = 2.0, step = 0.05,
                    get = function() return Config:Get("menuScale") end,
                    set = function(_, val) Config:Set("menuScale", val) end,
                    width = "full",
                },
                deadzoneRadius = {
                    order = 2,
                    type = "range",
                    name = "Center Deadzone",
                    desc = "Radius of the center area where no wedge is selected",
                    min = 20, max = 100, step = 5,
                    get = function() return Config:Get("deadzoneRadius") end,
                    set = function(_, val) Config:Set("deadzoneRadius", val) end,
                    width = "full",
                },
                animationSpeed = {
                    order = 3,
                    type = "range",
                    name = "Animation Speed",
                    desc = "Speed of menu open/close animations",
                    min = 0.5, max = 2.0, step = 0.1,
                    get = function() return Config:Get("animationSpeed") end,
                    set = function(_, val) Config:Set("animationSpeed", val) end,
                    width = "full",
                },
            }
        },
        visual = {
            order = 30,
            type = "group",
            name = "Visual",
            inline = true,
            args = {
                useCustomArt = {
                    order = 1,
                    type = "toggle",
                    name = "Use Custom Art",
                    desc = "Use custom textures instead of Blizzard defaults",
                    get = function() return Config:Get("useCustomArt") end,
                    set = function(_, val) Config:Set("useCustomArt", val) end,
                    width = "full",
                },
                highlightColor = {
                    order = 2,
                    type = "color",
                    name = "Highlight Color",
                    desc = "Color for highlighted wedge",
                    hasAlpha = true,
                    get = function()
                        local c = Config:Get("highlightColor")
                        return c.r, c.g, c.b, c.a
                    end,
                    set = function(_, r, g, b, a)
                        Config:Set("highlightColor", {r = r, g = g, b = b, a = a})
                    end,
                    width = "full",
                },
                showSyncState = {
                    order = 3,
                    type = "toggle",
                    name = "Show Team Sync State",
                    desc = "Display indicators for teammate reports on wedges",
                    get = function() return Config:Get("showSyncState") end,
                    set = function(_, val) Config:Set("showSyncState", val) end,
                    width = "full",
                },
                showObjectiveIcons = {
                    order = 4,
                    type = "toggle",
                    name = "Show Objective Icons",
                    desc = "Display icons on menu wedges",
                    get = function() return Config:Get("showObjectiveIcons") end,
                    set = function(_, val) Config:Set("showObjectiveIcons", val) end,
                    width = "full",
                },
                showObjectiveLabels = {
                    order = 5,
                    type = "toggle",
                    name = "Show Objective Labels",
                    desc = "Display abbreviations on menu wedges",
                    get = function() return Config:Get("showObjectiveLabels") end,
                    set = function(_, val) Config:Set("showObjectiveLabels", val) end,
                    width = "full",
                },
            }
        },
        sync = {
            order = 40,
            type = "group",
            name = "Team Sync",
            inline = true,
            args = {
                enableSync = {
                    order = 1,
                    type = "toggle",
                    name = "Enable Team Sync",
                    desc = "Share and receive reports with other addon users",
                    get = function() return Config:Get("enableSync") end,
                    set = function(_, val) Config:Set("enableSync", val) end,
                    width = "full",
                },
                broadcastReports = {
                    order = 2,
                    type = "toggle",
                    name = "Broadcast My Reports",
                    desc = "Send your reports to other addon users",
                    get = function() return Config:Get("broadcastReports") end,
                    set = function(_, val) Config:Set("broadcastReports", val) end,
                    width = "full",
                },
                showTeammates = {
                    order = 3,
                    type = "toggle",
                    name = "Show Teammate Positions",
                    desc = "Display indicators for where teammates are defending",
                    get = function() return Config:Get("showTeammates") end,
                    set = function(_, val) Config:Set("showTeammates", val) end,
                    width = "full",
                },
                syncThrottle = {
                    order = 4,
                    type = "range",
                    name = "Sync Throttle (seconds)",
                    desc = "Minimum time between sync updates for same objective",
                    min = 0.5, max = 5.0, step = 0.5,
                    get = function() return Config:Get("syncThrottle") end,
                    set = function(_, val) Config:Set("syncThrottle", val) end,
                    width = "full",
                },
            }
        },
        keybinds = {
            order = 50,
            type = "group",
            name = "Keybindings",
            inline = true,
            args = {
                keybind = {
                    order = 1,
                    type = "keybinding",
                    name = "Open Radial Menu",
                    desc = "Key to open the radial menu (default: Middle Mouse Button)",
                    get = function() return Config:Get("keybind") end,
                    set = function(_, val)
                        Config:Set("keybind", val)
                        if addon.Keybindings then
                            addon.Keybindings:RegisterKeybind()
                        end
                    end,
                    width = "full",
                },
                keybindNote = {
                    order = 2,
                    type = "description",
                    name = "|cffffcc00Note:|r Changes take effect immediately. Use standard WoW keybinding format (e.g., BUTTON3, SHIFT-BUTTON3, CTRL-SHIFT-BUTTON3).",
                    width = "full",
                },
            }
        },
        advanced = {
            order = 60,
            type = "group",
            name = "Advanced",
            inline = true,
            args = {
                resetConfig = {
                    order = 1,
                    type = "execute",
                    name = "Reset to Defaults",
                    desc = "Reset all settings to default values (requires reload)",
                    func = function()
                        StaticPopup_Show("BGDEFENDERRADIAL_RESET_CONFIRM")
                    end,
                    width = "full",
                },
                testMenu = {
                    order = 2,
                    type = "execute",
                    name = "Test Radial Menu",
                    desc = "Open a test radial menu (works outside BG)",
                    func = function()
                        addon:TestRadialMenu()
                    end,
                    width = "full",
                },
                syncStats = {
                    order = 3,
                    type = "execute",
                    name = "Show Sync Stats",
                    desc = "Display current sync statistics in chat",
                    func = function()
                        if addon.State then
                            local stats = addon.State:GetStats()
                            addon:Print("Sync Stats:")
                            for k, v in pairs(stats) do
                                addon:Print("  " .. k .. ": " .. tostring(v))
                            end
                        end
                    end,
                    width = "full",
                },
            }
        },
    }
}

-- Register options with AceConfig
function SettingsPanel:Initialize()
    addon:Debug("SettingsPanel: Initializing")
    
    if addon.AceConfig then
        addon.AceConfig:RegisterOptionsTable("BGDefenderRadial", self.options)
        
        if addon.AceConfigDialog then
            addon.AceConfigDialog:AddToBlizOptions("BGDefenderRadial", "BG Defender Radial")
        end
        
        -- Register slash command
        self:RegisterSlashCommand()
        
        -- Register reset confirmation popup
        self:RegisterResetPopup()
    else
        -- Fallback: create native options panel
        self:CreateNativePanel()
    end
    
    addon:Debug("SettingsPanel: Initialized")
end

function SettingsPanel:RegisterSlashCommand()
    -- Already registered in Init.lua
end

function SettingsPanel:RegisterResetPopup()
    StaticPopupDialogs["BGDEFENDERRADIAL_RESET_CONFIRM"] = {
        text = "Reset all BG Defender Radial settings to defaults? This will reload the UI.",
        button1 = "Yes",
        button2 = "No",
        OnAccept = function()
            Config:ResetDatabase()
            ReloadUI()
        end,
        timeout = 0,
        whileDead = true,
        hideOnEscape = true,
        preferredIndex = 3,
    }
end

function SettingsPanel:CreateNativePanel()
    -- Fallback native panel if AceConfig not available
    local panel = CreateFrame("Frame", "BGDefenderRadialOptionsPanel")
    panel.name = "BG Defender Radial"
    
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("BG Defender Radial v" .. addon.VERSION)
    
    local enabled = CreateFrame("CheckButton", nil, panel, "InterfaceOptionsCheckButtonTemplate")
    enabled:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -16)
    enabled.Text:SetText("Enable Addon")
    enabled:SetChecked(Config:Get("enabled"))
    enabled:SetScript("OnClick", function(self)
        Config:Set("enabled", self:GetChecked())
    end)
    
    InterfaceOptions_AddCategory(panel)
end

function SettingsPanel:Open()
    if addon.AceConfigDialog then
        addon.AceConfigDialog:Open("BGDefenderRadial")
    else
        InterfaceOptionsFrame_OpenToCategory("BG Defender Radial")
        InterfaceOptionsFrame_OpenToCategory("BG Defender Radial") -- Twice to ensure it opens
    end
end

function SettingsPanel:Close()
    if addon.AceConfigDialog then
        addon.AceConfigDialog:Close("BGDefenderRadial")
    end
end