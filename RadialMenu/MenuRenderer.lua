-- BGDefenderRadial Menu Renderer
-- Custom visual radial menu with animations and theming

local addonName, addon = ...
local MenuRenderer = {}
addon.MenuRenderer = MenuRenderer

local Geometry = addon.Geometry
local Animations = addon.Animations

-- Menu state
MenuRenderer.activeMenu = nil
MenuRenderer.menuFrame = nil
MenuRenderer.wedges = {}
MenuRenderer.centerButton = nil
MenuRenderer.background = nil

-- Texture paths (custom art)
local TEXTURES = {
    background = "Interface/AddOns/BGDefenderRadial/Assets/Textures/RadialBG",
    wedgeNormal = "Interface/AddOns/BGDefenderRadial/Assets/Textures/WedgeNormal",
    wedgeHighlight = "Interface/AddOns/BGDefenderRadial/Assets/Textures/WedgeHighlight",
    wedgeSelected = "Interface/AddOns/BGDefenderRadial/Assets/Textures/WedgeSelected",
    centerNormal = "Interface/AddOns/BGDefenderRadial/Assets/Textures/CenterNormal",
    centerHighlight = "Interface/AddOns/BGDefenderRadial/Assets/Textures/CenterHighlight",
    divider = "Interface/AddOns/BGDefenderRadial/Assets/Textures/Divider",
    pointer = "Interface/AddOns/BGDefenderRadial/Assets/Textures/Pointer",
}

-- Fallback to Blizzard textures (Modern/Retail compatible - WoW Forever uses 12.1.5 API)
-- These use atlas textures and built-in textures that exist in modern WoW
local FALLBACK_TEXTURES = {
    -- Background: Use a solid color texture (created programmatically)
    background = "WHITE8x8",
    -- Wedges: Use action button textures
    wedgeNormal = "Interface/Buttons/UI-Quickslot2",
    wedgeHighlight = "Interface/Buttons/ButtonHilight-Square",
    wedgeSelected = "Interface/Buttons/CheckButtonHilight",
    centerNormal = "Interface/Buttons/UI-Quickslot2",
    centerHighlight = "Interface/Buttons/CheckButtonHilight",
    divider = "WHITE8x8",
    pointer = "Interface/Minimap/MinimapArrow",
}

-- Atlas textures (modern WoW/ Forever) - checked at runtime
local ATLAS_TEXTURES = {
    background = "Radial_Wheel_BG",
    wedgeNormal = "Radial_Wheel_Slice",
    wedgeHighlight = "Radial_Wheel_Select",
    wedgeSelected = "Radial_Wheel_Select",
    centerNormal = "Radial_Wheel_Select_Close",
    centerHighlight = "Radial_Wheel_Select_Close",
    divider = nil,
    pointer = "Radial_Wheel_Select_Pointer",
}

-- Color scheme
local COLORS = {
    background = {0, 0, 0, 0.85},
    wedgeNormal = {0.15, 0.15, 0.15, 0.9},
    wedgeHighlight = {1, 0.8, 0, 0.6},      -- Gold
    wedgeSelected = {1, 0.9, 0.3, 0.8},     -- Bright gold
    centerNormal = {0.2, 0.2, 0.2, 0.9},
    centerHighlight = {0.5, 0.1, 0.1, 0.8}, -- Red for cancel
    labelNormal = {1, 1, 1, 1},
    labelHighlight = {1, 1, 1, 1},
    divider = {0.3, 0.3, 0.3, 0.5},
    pointer = {1, 0.8, 0, 1},
}

function MenuRenderer:Initialize()
    addon:Debug("MenuRenderer: Initializing")
    self:CreateMenuFrame()
    addon:Debug("MenuRenderer: Initialized")
end

function MenuRenderer:CreateMenuFrame()
    -- Main menu frame
    local frame = CreateFrame("Frame", "BGDefenderRadialMenu", UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetFrameLevel(100)
    frame:SetSize(400, 400)
    frame:SetPoint("CENTER")
    frame:Hide()
    frame:SetClampedToScreen(true)
    
    -- Background
    local bg = frame:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    self:ApplyTexture(bg, "background", COLORS.background)
    self.background = bg
    
    -- Background vignette (gradient overlay - created programmatically)
    local vignette = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
    vignette:SetAllPoints()
    vignette:SetColorTexture(0, 0, 0, 0)
    vignette:SetGradient("RADIAL", CreateColor(0, 0, 0, 0), CreateColor(0, 0, 0, 0.6))
    vignette:SetBlendMode("BLEND")
    self.vignette = vignette
    
    -- Dividers container
    local dividers = CreateFrame("Frame", nil, frame)
    dividers:SetAllPoints()
    self.dividers = dividers
    self.dividerTextures = {}
    
    -- Wedges container
    local wedges = CreateFrame("Frame", nil, frame)
    wedges:SetAllPoints()
    self.wedgesContainer = wedges
    
    -- Center button
    local center = CreateFrame("Button", nil, frame)
    center:SetSize(80, 80)
    center:SetPoint("CENTER")
    center:RegisterForClicks("AnyUp")
    center:SetScript("OnClick", function() self:OnCenterClick() end)
    center:SetScript("OnEnter", function() self:OnCenterEnter() end)
    center:SetScript("OnLeave", function() self:OnCenterLeave() end)
    
    center.icon = center:CreateTexture(nil, "ARTWORK")
    center.icon:SetAllPoints()
    self:ApplyTexture(center.icon, "centerNormal", COLORS.centerNormal)
    
    center.highlight = center:CreateTexture(nil, "HIGHLIGHT")
    center.highlight:SetAllPoints()
    self:ApplyTexture(center.highlight, "centerHighlight", COLORS.centerHighlight)
    center.highlight:SetBlendMode("ADD")
    
    center.label = center:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    center.label:SetPoint("CENTER", 0, -10)
    center.label:SetText("CANCEL")
    center.label:SetTextColor(unpack(COLORS.labelNormal))
    
    self.centerButton = center
    
    -- Pointer (direction indicator)
    local pointer = frame:CreateTexture(nil, "OVERLAY", nil, 2)
    pointer:SetSize(32, 32)
    self:ApplyTexture(pointer, "pointer", COLORS.pointer)
    pointer:Hide()
    self.pointer = pointer
    
    -- Animation group
    self.animGroup = frame:CreateAnimationGroup()
    self.animGroup:SetScript("OnFinished", function()
        if self.activeMenu and self.activeMenu.closing then
            frame:Hide()
            self.activeMenu = nil
        end
    end)
    
    -- Scale animation for open/close
    self.scaleAnim = self.animGroup:CreateAnimation("Scale")
    self.scaleAnim:SetOrder(1)
    self.scaleAnim:SetDuration(0.15)
    self.scaleAnim:SetSmoothing("OUT")
    
    -- Alpha animation
    self.alphaAnim = self.animGroup:CreateAnimation("Alpha")
    self.alphaAnim:SetOrder(1)
    self.alphaAnim:SetDuration(0.15)
    self.alphaAnim:SetSmoothing("OUT")
    
    self.menuFrame = frame
    
    -- Initialize texture system (check what's available)
    self:InitializeTextures()
    
    -- Hide initially
    frame:Hide()
end

-- Texture resolution: Custom -> Atlas -> Fallback -> Solid Color
function MenuRenderer:InitializeTextures()
    self.resolvedTextures = {}
    
    for key, customPath in pairs(TEXTURES) do
        local texture = self:ResolveTexture(key, customPath)
        self.resolvedTextures[key] = texture
    end
    
    addon:Debug("MenuRenderer: Textures resolved")
end

function MenuRenderer:ResolveTexture(key, customPath)
    -- 1. Try custom texture first
    if customPath and customPath ~= "" then
        local info = C_Texture.GetAtlasInfo(customPath)
        if info then
            return {type = "atlas", value = customPath}
        end
        -- For file paths, we can't easily check without trying to load
        -- Assume custom exists if path is set (will fall back at render time)
        return {type = "file", value = customPath}
    end
    
    -- 2. Try atlas texture
    local atlasName = ATLAS_TEXTURES[key]
    if atlasName then
        local info = C_Texture.GetAtlasInfo(atlasName)
        if info then
            return {type = "atlas", value = atlasName}
        end
    end
    
    -- 3. Use fallback
    local fallback = FALLBACK_TEXTURES[key]
    if fallback then
        if fallback == "WHITE8x8" then
            return {type = "solid", value = {1, 1, 1, 1}} -- White, will be colored by vertex color
        end
        return {type = "file", value = fallback}
    end
    
    -- 4. Last resort: solid white
    return {type = "solid", value = {1, 1, 1, 1}}
end

function MenuRenderer:GetTexture(key)
    local resolved = self.resolvedTextures[key]
    if not resolved then
        return "WHITE8x8"
    end
    
    if resolved.type == "atlas" then
        return resolved.value
    elseif resolved.type == "file" then
        return resolved.value
    elseif resolved.type == "solid" then
        return "WHITE8x8"
    end
    
    return "WHITE8x8"
end

function MenuRenderer:ApplyTexture(textureObj, key, color)
    local resolved = self.resolvedTextures[key]
    if not resolved then return end
    
    if resolved.type == "atlas" then
        textureObj:SetAtlas(resolved.value, true)
        if color then textureObj:SetVertexColor(unpack(color)) end
    elseif resolved.type == "file" then
        textureObj:SetTexture(resolved.value)
        if color then textureObj:SetVertexColor(unpack(color)) end
    elseif resolved.type == "solid" then
        textureObj:SetColorTexture(unpack(resolved.value))
        if color then textureObj:SetVertexColor(unpack(color)) end
    end
end

-- Show objectives menu (Stage 1)
function MenuRenderer:ShowObjectivesMenu(bgData)
    if self.activeMenu then self:HideMenu() end
    
    self.activeMenu = {
        stage = 1,
        bgData = bgData,
        objectives = bgData.objectives,
        selectedIndex = nil,
        startTime = GetTime(),
    }
    
    self:BuildWedges(bgData.objectives)
    self:UpdateCenterButton("stage1")
    self:ShowMenu()
end

-- Show enemy count menu (Stage 2)
function MenuRenderer:ShowEnemyCountMenu(objective, bgData)
    if self.activeMenu then self:HideMenu() end
    
    local counts = {1, 2, 3, 4, "5+"}
    local countData = {}
    for i, count in ipairs(counts) do
        table.insert(countData, {
            name = tostring(count) .. (count == "5+" and "+" or ""),
            abbr = tostring(count),
            icon = "Interface/Icons/Spell_ChargePositive", -- Placeholder
            count = count,
        })
    end
    
    self.activeMenu = {
        stage = 2,
        objective = objective,
        bgData = bgData,
        counts = counts,
        countData = countData,
        selectedIndex = nil,
        startTime = GetTime(),
    }
    
    self:BuildWedges(countData)
    self:UpdateCenterButton("stage2")
    self:ShowMenu()
end

function MenuRenderer:BuildWedges(items)
    -- Clear existing wedges
    for _, wedge in ipairs(self.wedges) do
        wedge:Hide()
        wedge:SetParent(nil)
    end
    wipe(self.wedges)
    
    -- Clear dividers
    for _, tex in ipairs(self.dividerTextures) do
        tex:Hide()
    end
    wipe(self.dividerTextures)
    
    local count = #items
    if count == 0 then return end
    
    local radius = Geometry:GetIconRadius(count)
    local wedgeSize = 90
    
    for i, item in ipairs(items) do
        local wedge = self:CreateWedge(i, count, radius, wedgeSize, item)
        self.wedges[i] = wedge
    end
    
    -- Create dividers
    self:CreateDividers(count, radius)
end

function MenuRenderer:CreateWedge(index, count, radius, size, item)
    local wedge = CreateFrame("Button", nil, self.wedgesContainer)
    wedge:SetSize(size, size)
    wedge:SetFrameLevel(self.wedgesContainer:GetFrameLevel() + 1)
    
    local x, y, angle = Geometry:GetWedgePosition(index, count, radius)
    wedge:SetPoint("CENTER", self.menuFrame, "CENTER", x, y)
    
    -- Background
    wedge.bg = wedge:CreateTexture(nil, "BACKGROUND")
    wedge.bg:SetAllPoints()
    self:ApplyTexture(wedge.bg, "wedgeNormal", COLORS.wedgeNormal)
    
    -- Highlight overlay
    wedge.highlight = wedge:CreateTexture(nil, "HIGHLIGHT")
    wedge.highlight:SetAllPoints()
    self:ApplyTexture(wedge.highlight, "wedgeHighlight", COLORS.wedgeHighlight)
    wedge.highlight:SetBlendMode("ADD")
    wedge.highlight:Hide()
    
    -- Selected overlay
    wedge.selected = wedge:CreateTexture(nil, "OVERLAY")
    wedge.selected:SetAllPoints()
    self:ApplyTexture(wedge.selected, "wedgeSelected", COLORS.wedgeSelected)
    wedge.selected:SetBlendMode("ADD")
    wedge.selected:Hide()
    
    -- Icon
    wedge.icon = wedge:CreateTexture(nil, "ARTWORK")
    wedge.icon:SetSize(48, 48)
    wedge.icon:SetPoint("CENTER", 0, 8)
    wedge.icon:SetTexture(item.icon or "Interface/Icons/INV_Misc_QuestionMark")
    wedge.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    
    -- Label (abbreviation)
    wedge.label = wedge:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    wedge.label:SetPoint("CENTER", 0, -18)
    wedge.label:SetText(item.abbr or "")
    wedge.label:SetTextColor(unpack(COLORS.labelNormal))
    wedge.label:SetShadowOffset(1, -1)
    wedge.label:SetShadowColor(0, 0, 0, 1)
    
    -- Sync indicator (small dot)
    wedge.syncIcon = wedge:CreateTexture(nil, "OVERLAY", nil, 1)
    wedge.syncIcon:SetSize(16, 16)
    wedge.syncIcon:SetPoint("TOPRIGHT", -4, -4)
    wedge.syncIcon:SetTexture("Interface/Minimap/PartyRaidBlips")
    wedge.syncIcon:SetTexCoord(0, 0.5, 0, 0.5)
    wedge.syncIcon:Hide()
    
    -- Data
    wedge.index = index
    wedge.item = item
    wedge.angle = angle
    
    -- Scripts
    wedge:SetScript("OnEnter", function() self:OnWedgeEnter(wedge) end)
    wedge:SetScript("OnLeave", function() self:OnWedgeLeave(wedge) end)
    wedge:SetScript("OnClick", function() self:OnWedgeClick(wedge) end)
    
    return wedge
end

function MenuRenderer:CreateDividers(count, radius)
    if count < 2 then return end
    
    local dividerLength = radius * 2 + 50
    local dividerWidth = 2
    
    for i = 1, count do
        local angle = Geometry:GetBoundaryAngle(i, count)
        local cos_a, sin_a = math.cos(angle), math.sin(angle)
        
        local divider = self.dividers:CreateTexture(nil, "ARTWORK")
        divider:SetSize(dividerLength, dividerWidth)
        divider:SetPoint("CENTER", self.menuFrame, "CENTER", cos_a * (radius * 0.3), sin_a * (radius * 0.3))
        divider:SetRotation(angle + math.pi / 2)
        self:ApplyTexture(divider, "divider", COLORS.divider)
        divider:SetBlendMode("BLEND")
        
        table.insert(self.dividerTextures, divider)
    end
end

function MenuRenderer:UpdateCenterButton(stage)
    local center = self.centerButton
    
    if stage == "stage1" then
        self:ApplyTexture(center.icon, "centerNormal", COLORS.centerNormal)
        center.label:SetText("CANCEL")
        center.label:SetTextColor(1, 0.3, 0.3, 1)
    elseif stage == "stage2" then
        self:ApplyTexture(center.icon, "centerNormal", COLORS.centerNormal)
        center.label:SetText("BACK")
        center.label:SetTextColor(1, 1, 1, 1)
    end
end

function MenuRenderer:ShowMenu()
    local frame = self.menuFrame
    local scale = addon.Config:Get("menuScale") or 1.0
    local animSpeed = addon.Config:Get("animationSpeed") or 1.0
    
    frame:SetScale(scale)
    frame:SetAlpha(0)
    frame:Show()
    
    -- Animate in
    self.scaleAnim:SetScaleFrom(0.8, 0.8)
    self.scaleAnim:SetScaleTo(1, 1)
    self.scaleAnim:SetDuration(0.15 / animSpeed)
    
    self.alphaAnim:SetFromAlpha(0)
    self.alphaAnim:SetToAlpha(1)
    self.alphaAnim:SetDuration(0.15 / animSpeed)
    
    self.animGroup:Play()
    
    -- Position at cursor
    self:PositionAtCursor()
end

function MenuRenderer:HideMenu()
    if not self.activeMenu then return end
    
    local animSpeed = addon.Config:Get("animationSpeed") or 1.0
    self.activeMenu.closing = true
    
    self.scaleAnim:SetScaleFrom(1, 1)
    self.scaleAnim:SetScaleTo(0.8, 0.8)
    self.scaleAnim:SetDuration(0.1 / animSpeed)
    
    self.alphaAnim:SetFromAlpha(1)
    self.alphaAnim:SetToAlpha(0)
    self.alphaAnim:SetDuration(0.1 / animSpeed)
    
    self.animGroup:Play()
end

function MenuRenderer:PositionAtCursor()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    
    self.menuFrame:ClearAllPoints()
    self.menuFrame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
end

-- Interaction handlers
function MenuRenderer:OnWedgeEnter(wedge)
    if not self.activeMenu then return end
    
    self.activeMenu.selectedIndex = wedge.index
    self:HighlightWedge(wedge.index)
    self:UpdatePointer(wedge.angle)
end

function MenuRenderer:OnWedgeLeave(wedge)
    -- Don't clear selection on leave, only on entering another
end

function MenuRenderer:OnWedgeClick(wedge)
    if not self.activeMenu then return end
    
    self.activeMenu.selectedIndex = wedge.index
    self:ConfirmSelection()
end

function MenuRenderer:OnCenterEnter()
    if not self.activeMenu then return end
    self.activeMenu.selectedIndex = nil
    self:HighlightWedge(nil)
    self.centerButton.highlight:Show()
    self.pointer:Hide()
end

function MenuRenderer:OnCenterLeave()
    self.centerButton.highlight:Hide()
end

function MenuRenderer:OnCenterClick()
    if not self.activeMenu then return end
    
    if self.activeMenu.stage == 1 then
        -- Cancel entirely
        self:HideMenu()
    elseif self.activeMenu.stage == 2 then
        -- Go back to stage 1
        self:ShowObjectivesMenu(self.activeMenu.bgData)
    end
end

function MenuRenderer:HighlightWedge(index)
    for i, wedge in ipairs(self.wedges) do
        if i == index then
            wedge.selected:Show()
            wedge.highlight:Show()
            wedge.icon:SetSize(54, 54)
            wedge.label:SetTextColor(1, 1, 0.2, 1)
        else
            wedge.selected:Hide()
            wedge.highlight:Hide()
            wedge.icon:SetSize(48, 48)
            wedge.label:SetTextColor(1, 1, 1, 1)
        end
    end
end

function MenuRenderer:UpdatePointer(angle)
    if not angle then
        self.pointer:Hide()
        return
    end
    
    self.pointer:SetRotation(angle + math.pi / 2)
    self.pointer:SetPoint("CENTER", self.menuFrame, "CENTER", math.cos(angle) * 60, math.sin(angle) * 60)
    self.pointer:Show()
end

function MenuRenderer:ConfirmSelection()
    if not self.activeMenu or not self.activeMenu.selectedIndex then return end
    
    local index = self.activeMenu.selectedIndex
    local item = self.wedges[index].item
    
    if self.activeMenu.stage == 1 then
        -- Go to stage 2 (enemy count)
        self:ShowEnemyCountMenu(item, self.activeMenu.bgData)
    elseif self.activeMenu.stage == 2 then
        -- Send report!
        local count = item.count
        local abbr = self.activeMenu.objective.abbr
        
        if addon.Comms then
            addon.Comms:SendIncReport(abbr, count)
        end
        
        self:HideMenu()
    end
end

-- Update sync indicators on wedges
function MenuRenderer:UpdateSyncIndicators()
    if not self.activeMenu or not addon.State then return end
    
    for _, wedge in ipairs(self.wedges) do
        local abbr = wedge.item.abbr
        local state = addon.State:GetObjectiveState(abbr)
        
        if state then
            if state.inc and state.inc > 0 then
                wedge.syncIcon:SetVertexColor(1, 0.2, 0.2, 1) -- Red for INC
                wedge.syncIcon:Show()
            elseif state.defender then
                wedge.syncIcon:SetVertexColor(0.2, 1, 0.2, 1) -- Green for defended
                wedge.syncIcon:Show()
            elseif state.safe then
                wedge.syncIcon:SetVertexColor(0.2, 0.8, 1, 1) -- Blue for safe
                wedge.syncIcon:Show()
            else
                wedge.syncIcon:Hide()
            end
        else
            wedge.syncIcon:Hide()
        end
    end
end

-- Mouse tracking for wedge selection (called from InputHandler)
function MenuRenderer:UpdateMouseSelection()
    if not self.activeMenu or not self.menuFrame:IsShown() then return end
    
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    local cx, cy = self.menuFrame:GetCenter()
    
    if not cx then return end
    
    local dx = (x / scale) - cx
    local dy = (y / scale) - cy
    
    local count = #self.wedges
    local deadzone = addon.Config:Get("deadzoneRadius") or Geometry.DEFAULT_DEADZONE
    local index = Geometry:GetWedgeIndex(dx, dy, count, deadzone)
    
    if index and index ~= self.activeMenu.selectedIndex then
        self.activeMenu.selectedIndex = index
        self:HighlightWedge(index)
        self:UpdatePointer(self.wedges[index].angle)
    elseif not index and self.activeMenu.selectedIndex then
        -- In deadzone or outside
        self.activeMenu.selectedIndex = nil
        self:HighlightWedge(nil)
        self.pointer:Hide()
    end
end

-- Check if menu is open
function MenuRenderer:IsMenuOpen()
    return self.activeMenu ~= nil and self.menuFrame:IsShown()
end

-- Get current menu stage
function MenuRenderer:GetCurrentStage()
    return self.activeMenu and self.activeMenu.stage or 0
end