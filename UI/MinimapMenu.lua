local addonName, addon = ...
local Menu = {}
addon.MinimapMenu = Menu

local textures = "Interface/AddOns/" .. addonName .. "/Assets/Textures/"
local iconSize = 32

local function showLauncherTip(owner, draggable)
    addon.Theme.ShowTooltip(owner, addon.NAME, "Left-click to open settings  |cffefc278/bgf|r",
        draggable and "Drag to move around the minimap.")
end

local compartmentOwner
function BattlegroundForever_OnCompartmentEnter(_, button)
    compartmentOwner = button
    showLauncherTip(button)
end

function BattlegroundForever_OnCompartmentLeave()
    addon.Theme.HideTooltip(compartmentOwner)
    compartmentOwner = nil
end

function Menu:Initialize()
    local map = Minimap or MinimapCluster
    if not map then return end

    local theme = addon.Theme
    local config = addon.Config
    -- Minimap addon trays discover named buttons attached directly to the map.
    local button = CreateFrame("Button", addonName .. "MinimapButton", map)
    button:SetSize(iconSize, iconSize)
    button:SetFrameLevel(map:GetFrameLevel() + 5)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")

    local border = button:CreateTexture(nil, "BACKGROUND")
    border:SetAllPoints()
    border:SetTexture(textures .. "Wheel.tga")
    addon.Geometry:SetSegmentTexCoords(border, 1, 0)
    local logo = button:CreateTexture(nil, "ARTWORK")
    button.icon = logo
    logo:SetSize(22, 22)
    logo:SetPoint("CENTER")
    logo:SetTexture(textures .. "Logo.tga")
    local caption = theme.Label(button, "BF", 10, { 1, 0.83, 0.56, 1 })
    caption:SetPoint("BOTTOM", button, "TOP", 0, 3)

    local dragAngle, moved
    local function onMinimap()
        return button:GetParent() == map and button:GetScript("OnDragStart") ~= nil
    end
    local function place()
        if not onMinimap() then return end
        local angle = math.rad(dragAngle or config:Get("minimapAngle"))
        local x, y = math.cos(angle), math.sin(angle)
        if GetMinimapShape and GetMinimapShape() == "SQUARE" then
            local edge = math.max(math.abs(x), math.abs(y))
            x, y = x / edge, y / edge
        end
        local radiusX = map:GetWidth() / 2 + 3
        local radiusY = map:GetHeight() / 2 + 3
        button:ClearAllPoints()
        button:SetPoint("CENTER", map, "CENTER", x * radiusX, y * radiusY)
    end
    local function updateDrag()
        local cx, cy = map:GetCenter()
        local w, h = map:GetWidth(), map:GetHeight()
        if not cx or w <= 0 or h <= 0 then return end
        local x, y = GetCursorPosition()
        local scale = map:GetEffectiveScale()
        dragAngle = math.deg(math.atan2((y / scale - cy) / h, (x / scale - cx) / w)) % 360
        place()
    end
    local function finishDrag()
        if not dragAngle then return end
        local angle = dragAngle
        dragAngle = nil
        button:SetScript("OnUpdate", nil)
        config:Set("minimapAngle", angle)
    end

    button:SetScript("OnMouseDown", function() moved = false end)
    button:SetScript("OnClick", function()
        theme.HideTooltip(button)
        if not moved then addon.SettingsPanel:Toggle() end
    end)
    button:SetScript("OnDragStart", function(self)
        if not onMinimap() then return end
        theme.HideTooltip(self)
        moved = true
        dragAngle = config:Get("minimapAngle")
        self:SetScript("OnUpdate", updateDrag)
        updateDrag()
    end)
    button:SetScript("OnDragStop", function()
        if dragAngle then updateDrag() end
        finishDrag()
    end)

    local function clearHighlight()
        theme.HideTooltip(button)
        border:SetVertexColor(0.44, 0.32, 0.19, 1)
    end
    clearHighlight()
    button:SetScript("OnEnter", function(self)
        if dragAngle then return end
        border:SetVertexColor(0.92, 0.72, 0.42, 1)
        showLauncherTip(self, onMinimap())
    end)
    button:SetScript("OnLeave", clearHighlight)
    button:SetScript("OnHide", function()
        finishDrag()
        clearHighlight()
    end)

    local function refreshStyle()
        local standalone = onMinimap()
        border:SetShown(standalone)
        caption:SetShown(standalone)
        if not standalone then finishDrag() end
    end
    hooksecurefunc(button, "SetParent", function()
        clearHighlight()
        refreshStyle()
    end)
    button:SetScript("OnShow", refreshStyle)

    local function refresh(key)
        if not key or key == "minimapMenu" then button:SetShown(config:Get("minimapMenu")) end
        if not key or key == "minimapAngle" then place() end
    end
    button:RegisterEvent("PLAYER_ENTERING_WORLD")
    button:RegisterEvent("UI_SCALE_CHANGED")
    button:SetScript("OnEvent", function() C_Timer.After(0, place) end)
    map:HookScript("OnSizeChanged", place)
    addon:RegisterCallback("CONFIG_CHANGED", refresh)
    refresh()
    refreshStyle()
end
