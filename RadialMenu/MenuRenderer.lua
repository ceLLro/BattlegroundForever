local addonName, addon = ...
local Geometry = addon.Geometry
local Renderer = {}
Renderer.__index = Renderer
addon.MenuRenderer = setmetatable({ wedges = {} }, Renderer)

local TEXTURES = "Interface/AddOns/" .. addonName .. "/Assets/Textures/"
local WHEEL_TEXTURE = TEXTURES .. "Wheel.tga"
local OBJECTIVE_ICONS = TEXTURES .. "ObjectiveIcons.tga"
local COUNT_COLORS = {
    { 0.96, 0.96, 0.93 },
    { 1, 0.91, 0.71 },
    { 1, 0.78, 0.51 },
    { 1, 0.63, 0.43 },
    { 1, 0.45, 0.41 },
}

local function createLabel(parent, template)
    local label = parent:CreateFontString(nil, "OVERLAY", template)
    label:SetTextColor(0.94, 0.97, 0.99)
    label:SetShadowColor(0, 0, 0, 1)
    label:SetShadowOffset(1, -1)
    return label
end

local function getLabelLine(frame, wedge, index)
    if not wedge.lines[index] then
        local line = createLabel(frame, "GameFontNormal")
        line:SetJustifyH("CENTER")
        line:SetWordWrap(false)
        wedge.lines[index] = line
    end
    return wedge.lines[index]
end

local function hideLabelLines(wedge, first)
    for index = first, #wedge.lines do wedge.lines[index]:Hide() end
end

local function placeLabelLine(frame, line, x, y, fontSize)
    -- Give the full word its own box, including room for the outline and shadow.
    line:SetSize(math.ceil(line:GetUnboundedStringWidth()) + 8, math.ceil(fontSize * 1.25) + 4)
    line:ClearAllPoints()
    line:SetPoint("CENTER", frame, "CENTER", x, y)
    line:Show()
end

-- Two-word captions mirror the segment, without adding line breaks to chat or sync keys.
function Renderer:ObjectiveCaption(name)
    return (name:gsub("^(%S+)%s+(%S+)$", "%1\n%2"))
end

local function setObjectiveLabel(frame, wedge, name, x, y, angle, spacing, depth, fontPath, fontSize, labelColor, outline)
    local count, width = 0, 0
    for word in name:gmatch("%S+") do
        count = count + 1
        local line = getLabelLine(frame, wedge, count)
        line:SetFont(fontPath, fontSize, outline)
        line:SetText(word)
        width = math.max(width, line:GetUnboundedStringWidth())
    end

    -- A tall stack needs room across the segment on the sides of the wheel.
    local lineHeight = count == 2 and 1.18 or 1.10
    local height = count * math.ceil(fontSize * lineHeight)
    local s, c = math.abs(math.sin(angle)), math.abs(math.cos(angle))
    local along = math.max(1, s * width + c * height)
    local across = math.max(1, c * width + s * height)
    local scale = math.min(1, spacing / across, depth / along)
    local fitted = math.max(7, math.floor(fontSize * scale))
    local step = math.ceil(fitted * lineHeight)
    for index = 1, count do
        local line = wedge.lines[index]
        if fitted < fontSize then
            line:SetFont(fontPath, fitted, fitted >= 11 and outline or "OUTLINE")
        end
        line:SetTextColor(unpack(labelColor))
        placeLabelLine(frame, line, x, y + ((count + 1) / 2 - index) * step, fitted)
    end
    hideLabelLines(wedge, count + 1)
end

local function coverSegment(frame, wedge, count, angle, inner, outer, textureKey)
    local left, right, bottom, top = Geometry:GetSegmentBounds(count, angle, inner, outer)
    local width, height = right - left, top - bottom
    local u1, u2, v1, v2 = addon.Objectives:GetIconTexCoords(textureKey)
    -- Crop the square illustration to fill this rectangle while keeping it upright.
    local cropU = (u2 - u1) * (1 - math.min(1, width / height)) / 2
    local cropV = (v2 - v1) * (1 - math.min(1, height / width)) / 2
    wedge.icon:ClearAllPoints()
    wedge.icon:SetPoint("TOPLEFT", frame, "CENTER", left, top)
    wedge.icon:SetSize(width, height)
    wedge.icon:SetTexCoord(u1 + cropU, u2 - cropU, v1 + cropV, v2 - cropV)
    Geometry:SetSegmentTexCoords(wedge.mask, count, angle)
    wedge.icon:Show()
end

function Renderer:Initialize()
    local frame = CreateFrame("Frame", addonName .. "Wheel", UIParent)
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:Hide()
    frame:SetScript("OnHide", function()
        self.items = nil
        self.secureLayout = nil
        self.callouts = nil
        if frame:IsShown() then frame:Hide() end
        if addon.InputHandler then addon.InputHandler:OnMenuHidden() end
    end)
    frame:SetScript("OnUpdate", function(_, elapsed)
        if self.secureLayout then
            addon.SecureWheel:UpdateVisual()
        else
            addon.InputHandler:Update()
        end
        if frame:IsShown() then self:Animate(elapsed) end
    end)
    table.insert(UISpecialFrames, frame:GetName())

    self:CreateArtwork(frame)
    local theme = addon.Theme
    self.ribbon = theme.Gradient(frame, "BACKGROUND", 1, "VERTICAL",
        { 0.02, 0.03, 0.05, 0.86 }, { 0.06, 0.09, 0.12, 0.94 })
    self.caption = theme.Label(frame, "", 13)
    self.caption:SetPoint("CENTER", self.ribbon, "TOP", 0, -15)
    self.caption:SetJustifyH("CENTER")
    self.caption:SetWordWrap(true)
    self.caption:SetMaxLines(2)
    self.detail = theme.Label(frame, "", 14, theme.color.accent)
    self.detail:SetPoint("CENTER", self.ribbon, "TOP", 0, -15)
    self.detail:SetWordWrap(false)
    self.detail:SetMaxLines(1)
    self.hint = theme.Label(frame, "", 11, theme.color.ready)
    self.cancelHint = theme.Label(frame, "Right-click to cancel", 11, theme.color.muted)
    self.hint:SetPoint("BOTTOMRIGHT", self.ribbon, "BOTTOM", -9, 3)
    self.cancelHint:SetPoint("BOTTOMLEFT", self.ribbon, "BOTTOM", 5, 3)

    local clickRegion = CreateFrame("Frame", nil, frame)
    clickRegion:SetAllPoints()
    clickRegion:EnableMouse(true)
    clickRegion:Hide()
    clickRegion:SetScript("OnMouseDown", function(_, button) addon.InputHandler:OnCountDown(button) end)
    clickRegion:SetScript("OnMouseUp", function(_, button) addon.InputHandler:OnCountUp(button) end)
    self.clickRegion = clickRegion

    for _, event in ipairs({
        "STATE_INC_UPDATED", "STATE_DEFEND_UPDATED", "STATE_SAFE_UPDATED",
        "STATE_LOCAL_INC_UPDATED", "STATE_LOCAL_DEFEND_UPDATED", "STATE_LOCAL_SAFE_UPDATED",
        "STATE_HEARTBEAT_UPDATED", "STATE_CLEARED",
    }) do
        addon:RegisterCallback(event, function() self:UpdateSyncIndicators() end)
    end
end

-- Only the live renderer owns input, bindings and lifecycle callbacks. The settings
-- preview shares the drawing code but has independent textures and selection state.
function Renderer:CreateArtwork(frame)
    self.frame = frame
    self.rim = addon.Theme.Disc(frame, 1, addon.Theme.color.brass)
    self.rim:SetDrawLayer("BACKGROUND", -2)
    self.rim:SetPoint("CENTER")
    self.backdrop = frame:CreateTexture(nil, "BACKGROUND")
    self.backdrop:SetPoint("CENTER")
    self.backdrop:SetTexture(TEXTURES .. "BattlefieldBackdrop.tga")

    self.hubRim = frame:CreateTexture(nil, "ARTWORK", nil, 2)
    self.hubRim:SetPoint("CENTER")
    self.hubRim:SetTexture(WHEEL_TEXTURE)
    Geometry:SetSegmentTexCoords(self.hubRim, 1, 0)

    self.hub = frame:CreateTexture(nil, "ARTWORK", nil, 3)
    self.hub:SetPoint("CENTER")
    self.hub:SetTexture(WHEEL_TEXTURE)
    self.hub:SetVertexColor(0.05, 0.08, 0.12, 0.94)
    Geometry:SetSegmentTexCoords(self.hub, 1, 0)

    self.selectionArc = {}
    for index = 1, 10 do
        local edge = frame:CreateLine(nil, "ARTWORK", nil, 1)
        edge:SetThickness(2.5)
        edge:Hide()
        self.selectionArc[index] = edge
    end

    self.title = createLabel(frame, "GameFontNormal")
    self.title:SetPoint("CENTER", 0, -7)
    self.step = createLabel(frame, "GameFontHighlightSmall")
end

function Renderer:GetWedge(index)
    if self.wedges[index] then return self.wedges[index] end

    local fill = self.frame:CreateTexture(nil, "ARTWORK")
    fill:SetPoint("CENTER")
    fill:SetTexture(WHEEL_TEXTURE)
    local divider = self.frame:CreateLine(nil, "ARTWORK", nil, 1)
    divider:SetThickness(1.5)
    divider:SetColorTexture(0.76, 0.88, 0.90, 0.38)
    local icon = self.frame:CreateTexture(nil, "ARTWORK", nil, -1)
    icon:SetTexture(OBJECTIVE_ICONS)
    local mask = self.frame:CreateMaskTexture()
    mask:SetAllPoints(self.frame)
    mask:SetTexture(WHEEL_TEXTURE, "CLAMPTOBLACKADDITIVE", "CLAMPTOBLACKADDITIVE")
    icon:AddMaskTexture(mask)
    local indicator = self.frame:CreateTexture(nil, "OVERLAY", nil, 1)
    indicator:SetSize(5, 5)

    local wedge = { fill = fill, divider = divider, icon = icon, mask = mask, lines = {}, indicator = indicator }
    self.wedges[index] = wedge
    return wedge
end

function Renderer:GetCursor()
    local x, y = GetCursorPosition()
    local scale = UIParent:GetEffectiveScale()
    return x / scale, y / scale
end

function Renderer:Position(x, y)
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    if addon.Config:Get("menuPosition") == 2 then
        x, y = width / 2, height / 2
    end
    local margin = self.radius + 6
    self.x = math.max(margin, math.min(width - margin, x))
    self.y = math.max(margin + 24, math.min(height - margin, y))
    self.frame:ClearAllPoints()
    self.frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", self.x, self.y)
end

function Renderer:LayoutArtwork(items, stage, title, layout)
    local count = #items
    assert(count >= 1 and count <= Geometry.MAX_SEGMENTS, "Unsupported objective count")
    local config = addon.Config
    local isObjectiveWheel = stage == 1
    self.radius = layout and layout.radius or Geometry:GetRadius(count, config:Get("menuScale"), isObjectiveWheel)
    local deadzone = layout and layout.deadzone or config:Get("deadzoneRadius") / 120
    self.deadzone = deadzone * self.radius
    self.stage = stage
    self.items = items
    self.highContrast = config:Get("highContrast")
    self.artworkDim = config:Get("artworkDimming") / 100
    local showIcons = isObjectiveWheel and config:Get("showObjectiveIcons")
    local outline = (showIcons or self.highContrast) and "THICKOUTLINE" or "OUTLINE"
    if isObjectiveWheel and not showIcons then
        -- Subdue the shared landscape, leaving the labels and selection arc prominent.
        self.artworkDim = 0.44 + 0.56 * self.artworkDim
    end
    self.selected = nil
    self.color = config:GetHighlightColor()
    self.reveal = 0
    self:DrawSelectionArc(nil)

    local diameter = 2 * self.radius
    self.frame:SetSize(diameter, diameter)
    self.rim:SetSize(diameter + 4, diameter + 4)
    self.backdrop:SetSize(diameter, diameter)
    self.hubRim:SetVertexColor(self.color.r, self.color.g, self.color.b, 0.94)
    self.hubRim:SetSize(self.deadzone * 2 + 3, self.deadzone * 2 + 3)
    self.hub:SetSize(self.deadzone * 2, self.deadzone * 2)
    self.hub:SetVertexColor(0.05, 0.08, 0.12, isObjectiveWheel and 1 or 0.94)
    self.title:SetText(title)
    local hubFont = GameFontHighlight:GetFont()
    self.title:SetFont(hubFont, math.min(15, math.max(10, math.floor(self.deadzone * 0.30))), "")
    local fits = self.title:GetUnboundedStringWidth() <= self.deadzone * 1.8
    self.title:SetShown(fits)
    self.step:SetFont(hubFont, self.deadzone < 20 and 9 or 11, "")
    self.step:SetText(stage .. "/2")
    self.step:SetTextColor(self.color.r, self.color.g, self.color.b)
    self.step:ClearAllPoints()
    self.step:SetPoint("CENTER", 0, fits and 9 or 0)

    local fontObject = (isObjectiveWheel and SystemFont16_Shadow_ThickOutline)
        or NumberFont_Outline_Large or GameFontNormalLarge
    local fontPath = fontObject:GetFont()
    local fontSize = isObjectiveWheel and math.max(10, math.min(22, math.floor(self.radius * 0.16)))
        or math.max(12, math.min(56, math.floor(self.radius * 0.30 * config:Get("countScale"))))
    local spacing = self.radius * 1.4 * math.sin(math.pi / math.max(2, count)) - 4
    local depth = 2 * math.min(self.radius * 0.30, self.radius * 0.70 - self.deadzone) - 4
    local labelColor = config:GetLabelColor()
    if self.highContrast then
        labelColor = { labelColor[1] * 0.65 + 0.35, labelColor[2] * 0.65 + 0.35, labelColor[3] * 0.65 + 0.35 }
    end

    for index, item in ipairs(items) do
        local wedge = self:GetWedge(index)
        local x, y, angle = Geometry:GetWedgePosition(index, count, self.radius * 0.7)
        wedge.highlight = 0
        wedge.fill:SetSize(diameter, diameter)
        Geometry:SetSegmentTexCoords(wedge.fill, count, angle)
        self:TintWedge(wedge)
        wedge.fill:Show()
        local boundary = angle + math.pi / count
        local sx, sy = math.sin(boundary), math.cos(boundary)
        local inner, outer = self.deadzone, self.radius - 6
        wedge.divider:SetStartPoint("CENTER", self.frame, sx * inner, sy * inner)
        wedge.divider:SetEndPoint("CENTER", self.frame, sx * outer, sy * outer)
        wedge.divider:SetShown(count > 1)

        if showIcons then
            coverSegment(self.frame, wedge, count, angle, self.deadzone, self.radius, item.icon)
        else
            wedge.icon:Hide()
        end
        if isObjectiveWheel then
            setObjectiveLabel(self.frame, wedge, item.name, x, y, angle, spacing, depth,
                fontPath, fontSize, labelColor, outline)
        else
            local label = getLabelLine(self.frame, wedge, 1)
            label:SetFont(fontPath, fontSize, "THICKOUTLINE")
            label:SetTextColor(unpack(COUNT_COLORS[index]))
            label:SetText(item.abbr)
            placeLabelLine(self.frame, label, x, y, fontSize)
            hideLabelLines(wedge, 2)
        end

        wedge.indicator:ClearAllPoints()
        wedge.indicator:SetPoint("CENTER", self.frame, "CENTER", x * 1.30, y * 1.30)
    end
    for index = count + 1, #self.wedges do
        local wedge = self.wedges[index]
        wedge.fill:Hide()
        wedge.divider:Hide()
        wedge.icon:Hide()
        hideLabelLines(wedge, 1)
        wedge.indicator:Hide()
    end
end

function Renderer:ShowWheel(items, stage, title, caption, hint, layout, callouts)
    self.secureLayout = layout
    self.callouts = addon.Config:Get("showCalloutPreview") and callouts or nil
    self.defaultCaption = stage == 2 and self:ObjectiveCaption(caption) or caption
    self:LayoutArtwork(items, stage, title, layout)
    self.caption:SetText(self.defaultCaption)
    self.caption:Show()
    self.detail:Hide()
    self.hint:SetText(hint)
    if layout then
        self.x, self.y = layout.x, layout.y
        self.frame:ClearAllPoints()
        self.frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", self.x, self.y)
    else
        self:Position(self:GetCursor())
    end
    local screenW, screenH = UIParent:GetWidth(), UIParent:GetHeight()
    local width = math.min(screenW - 12, math.max(270, math.min(self.radius * 2 + 40, 390)))
    local left = math.max(6, math.min(screenW - width - 6, self.x - width / 2))
    local height, gap, margin = Geometry.STRIP_HEIGHT, Geometry.STRIP_GAP, Geometry.STRIP_MARGIN
    local bottom = self.y - self.radius - height - gap
    if bottom < margin then bottom = self.y + self.radius + gap end
    self.ribbon:ClearAllPoints()
    self.ribbon:SetSize(width, height)
    self.ribbon:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left, math.min(screenH - height - margin, bottom))
    self.caption:SetWidth(width - 18)
    self.detail:SetWidth(width - 18)
    self.clickRegion:SetShown(stage == 2 and not layout)
    self:UpdateSyncIndicators()
    self.frame:SetAlpha(0.54)
    self.frame:Show()
end

function Renderer:UpdateSyncIndicators()
    if not self.items then return end
    local config = addon.Config
    for index, item in ipairs(self.items) do
        local indicator = self.wedges[index].indicator
        local state = self.stage == 1 and config:Get("enableSync") and config:Get("showSyncState")
            and addon.State:GetObjectiveState(item.abbr)
        if state and state.inc and state.inc > 0 then
            indicator:SetColorTexture(1, 0.36, 0.32, 1)
            indicator:Show()
        elseif state and state.defender and config:Get("showTeammates") then
            indicator:SetColorTexture(0.4, 0.9, 0.56, 1)
            indicator:Show()
        elseif state and state.safe then
            indicator:SetColorTexture(0.46, 0.8, 1, 1)
            indicator:Show()
        else
            indicator:Hide()
        end
    end
end

function Renderer:Sample(x, y)
    return Geometry:GetWedgeIndex(x - self.x, y - self.y, #self.items, self.deadzone, self.radius)
end

function Renderer:Highlight(index)
    if self.selected == index then return end
    self.selected = index
    self:DrawSelectionArc(index)
    if not self.caption then return end
    if self.stage == 1 then
        self.caption:SetText(index and self:ObjectiveCaption(self.items[index].name) or self.defaultCaption)
    elseif index and self.callouts then
        local message = self.callouts[index]
        self.detail:SetText(#message > 240 and "Callout exceeds 240 bytes" or message:gsub("|", "||"))
        self.caption:Hide()
        self.detail:Show()
    else
        self.caption:Show()
        self.detail:Hide()
    end
end

function Renderer:DrawSelectionArc(index)
    if not index then
        for _, line in ipairs(self.selectionArc) do line:Hide() end
        return
    end
    local half = math.pi / #self.items
    local radius = self.radius - 3
    local angle = (2 * index - 3) * half + 0.02
    local step = (2 * half - 0.04) / #self.selectionArc
    local x, y = radius * math.sin(angle), radius * math.cos(angle)
    for _, line in ipairs(self.selectionArc) do
        angle = angle + step
        local nextX, nextY = radius * math.sin(angle), radius * math.cos(angle)
        line:SetStartPoint("CENTER", self.frame, x, y)
        line:SetEndPoint("CENTER", self.frame, nextX, nextY)
        line:SetColorTexture(self.color.r, self.color.g, self.color.b, 0.95)
        line:Show()
        x, y = nextX, nextY
    end
end

function Renderer:CreatePreview(parent, onSelection)
    local preview = setmetatable({ wedges = {} }, Renderer)
    local frame = CreateFrame("Frame", nil, parent)
    preview:CreateArtwork(frame)
    frame:SetPoint("CENTER")
    frame:EnableMouse(true)
    local function inspect()
        local cx, cy = frame:GetCenter()
        if not cx or not preview.items then return end
        local x, y = GetCursorPosition()
        local scale = frame:GetEffectiveScale()
        local index = Geometry:GetWedgeIndex(x / scale - cx, y / scale - cy,
            #preview.items, preview.deadzone, preview.radius)
        if index and preview.selected ~= index then
            preview:Highlight(index)
            onSelection(index)
        end
    end
    local function onUpdate(_, elapsed)
        inspect()
        preview:Animate(elapsed)
    end
    local function stopInspecting()
        frame:SetScript("OnUpdate", nil)
        if preview.items then preview:Animate(1) end
    end
    frame:SetScript("OnLeave", stopInspecting)
    frame:SetScript("OnHide", stopInspecting)
    frame:SetScript("OnEnter", function() frame:SetScript("OnUpdate", onUpdate) end)
    return preview
end

function Renderer:Preview(items, stage, index, available)
    self:LayoutArtwork(items, stage, stage == 1 and "Objective" or "Enemies")
    self.frame:SetScale(math.min(1, available / (2 * self.radius + 4)))
    self:Highlight(index)
    self:Animate(1)
end

function Renderer:TintWedge(wedge)
    local t, c = wedge.highlight, self.color
    local selectedOpacity = self.stage == 1 and 0.55 or 0.78
    local dim = self.stage == 1 and self.artworkDim or 0.23
    if self.stage == 1 and self.highContrast then dim = math.max(0.65, dim) end
    wedge.fill:SetVertexColor(
        0.06 + (c.r - 0.06) * t,
        0.10 + (c.g - 0.10) * t,
        0.16 + (c.b - 0.16) * t,
        dim + (math.max(dim, c.a * selectedOpacity) - dim) * t
    )
end

function Renderer:Animate(elapsed)
    local time = elapsed * addon.Config:Get("animationSpeed")
    if self.reveal < 1 then
        self.reveal = math.min(1, self.reveal + time / 0.085)
        local progress = 1 - (1 - self.reveal) ^ 3
        local diameter = self.radius * 2 * (0.92 + 0.08 * progress)
        self.backdrop:SetSize(diameter, diameter)
        self.frame:SetAlpha(0.54 + 0.46 * progress)
    end
    local step = math.min(1, time * 38)
    for index = 1, #self.items do
        local wedge = self.wedges[index]
        local target = index == self.selected and 1 or 0
        if wedge.highlight ~= target then
            wedge.highlight = wedge.highlight + (target - wedge.highlight) * step
            if math.abs(wedge.highlight - target) < 0.01 then wedge.highlight = target end
            self:TintWedge(wedge)
        end
    end
end

function Renderer:HideMenu()
    self.frame:Hide()
end
