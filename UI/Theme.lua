local addonName, addon = ...
local Theme = {}
addon.Theme = Theme
local textures = "Interface/AddOns/" .. addonName .. "/Assets/Textures/"
local color = {
    background = { 0.044, 0.058, 0.079, 1 },
    sidebar = { 0.056, 0.075, 0.097, 1 },
    card = { 0.077, 0.102, 0.133, 1 },
    inset = { 0.037, 0.054, 0.073, 1 },
    border = { 0.23, 0.29, 0.34, 1 },
    divider = { 0.145, 0.19, 0.23, 1 },
    text = { 0.96, 0.95, 0.91, 1 },
    muted = { 0.68, 0.75, 0.80, 1 },
    accent = { 1, 0.81, 0.50, 1 },
    brass = { 0.56, 0.40, 0.21, 1 },
    ready = { 0.43, 0.88, 0.74, 1 },
    warning = { 1, 0.53, 0.44, 1 },
    blue = { 0.54, 0.8, 1, 1 },
}
Theme.color = color

function Theme.Texture(parent, layer, level, tint)
    local texture = parent:CreateTexture(nil, layer, nil, level)
    texture:SetColorTexture(unpack(tint))
    return texture
end

function Theme.Gradient(parent, layer, level, direction, start, finish)
    local texture = Theme.Texture(parent, layer, level, { 1, 1, 1, 1 })
    texture:SetGradient(direction, CreateColor(unpack(start)), CreateColor(unpack(finish)))
    return texture
end

function Theme.Surface(frame, fill, edge)
    local border = Theme.Texture(frame, "BACKGROUND", 0, edge or color.border)
    border:SetAllPoints()
    local background = Theme.Texture(frame, "BACKGROUND", 1, fill)
    background:SetPoint("TOPLEFT", 1, -1)
    background:SetPoint("BOTTOMRIGHT", -1, 1)
    return background, border
end

function Theme.Rule(parent, x, y, width, tint)
    local rule = Theme.Texture(parent, "ARTWORK", 0, tint or color.divider)
    rule:SetPoint("TOPLEFT", x, -y)
    rule:SetSize(width, 1)
end

function Theme.Disc(parent, size, tint)
    local dot = parent:CreateTexture(nil, "ARTWORK", nil, 2)
    dot:SetSize(size, size)
    dot:SetTexture(textures .. "Wheel.tga")
    addon.Geometry:SetSegmentTexCoords(dot, 1, 0)
    dot:SetVertexColor(unpack(tint))
    return dot
end

function Theme.Icon(parent, key, size)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    if key then
        icon:SetTexture(textures .. "ObjectiveIcons.tga")
        icon:SetTexCoord(addon.Objectives:GetIconTexCoords(key))
    else
        icon:SetTexture(textures .. "Logo.tga")
    end
    return icon
end

function Theme.Label(parent, text, size, tint, template)
    local label = parent:CreateFontString(nil, "OVERLAY", template or "GameFontHighlight")
    local path = (template and _G[template] or GameFontHighlight):GetFont()
    label:SetFont(path, size or 13, "")
    label:SetTextColor(unpack(tint or color.text))
    label:SetText(text)
    return label
end

function Theme.Copy(parent, text, x, y, width, size)
    local label = Theme.Label(parent, text, size or 12, color.muted)
    label:SetPoint("TOPLEFT", x, -y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetWordWrap(true)
    return label
end

function Theme.ShowTooltip(owner, title, body, extra)
    if not owner or not GameTooltip then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    GameTooltip:SetText(title, 1, 0.81, 0.5)
    if body then GameTooltip:AddLine(body, 0.96, 0.95, 0.91, true) end
    if extra then GameTooltip:AddLine(extra, 0.68, 0.75, 0.8, true) end
    GameTooltip:Show()
end

function Theme.HideTooltip(owner)
    if owner and GameTooltip and GameTooltip:GetOwner() == owner then GameTooltip:Hide() end
end

function Theme.Tip(frame, title, body)
    frame:HookScript("OnEnter", function(self)
        Theme.ShowTooltip(self, title, body)
    end)
    frame:HookScript("OnLeave", Theme.HideTooltip)
    frame:HookScript("OnHide", Theme.HideTooltip)
end

function Theme.Button(parent, text, width, height, action, style, iconKey)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(width, height)
    button:EnableMouse(true)
    button:RegisterForClicks("LeftButtonUp")
    local nav, primary = style == "nav", style == "primary"
    local fill = primary and { 0.82, 0.56, 0.24, 1 } or { 0.105, 0.143, 0.18, 1 }
    local hot = primary and { 1, 0.76, 0.40, 1 } or { 0.16, 0.21, 0.25, 1 }
    local selected = { 0.21, 0.17, 0.13, 1 }
    local background, border = Theme.Surface(button, fill)
    local shine = Theme.Gradient(button, "BACKGROUND", 2, "VERTICAL",
        { 1, 0.86, 0.61, 0 }, { 1, 0.86, 0.61, primary and 0.52 or 0.06 })
    shine:SetPoint("TOPLEFT", 1, -1)
    shine:SetPoint("BOTTOMRIGHT", -1, 1)
    local label = Theme.Label(button, text, nav and 14 or 13)
    button:SetFontString(label)
    button:SetText(text)
    label:ClearAllPoints()
    local marker, icon
    if nav then
        marker = Theme.Texture(button, "ARTWORK", 0, color.accent)
        marker:SetPoint("TOPLEFT")
        marker:SetSize(3, height)
        local trim = Theme.Texture(button, "BACKGROUND", 3, color.border)
        trim:SetSize(32, 32)
        trim:SetPoint("LEFT", 12, 0)
        icon = Theme.Icon(button, iconKey, 30)
        icon:SetPoint("LEFT", 13, 0)
        label:SetPoint("LEFT", 54, 0)
    else
        label:SetPoint("CENTER")
    end
    if primary then label:SetShadowOffset(0, 0) end

    local function refresh(self)
        local lit = self.hovered or self.active
        if nav then
            background:SetShown(lit)
            border:SetShown(lit)
            shine:SetShown(lit)
            marker:SetShown(self.active)
            icon:SetAlpha(lit and 1 or 0.76)
        end
        background:SetColorTexture(unpack(self.active and selected or (lit and hot or fill)))
        border:SetColorTexture(unpack(primary and color.accent or (lit and color.brass or color.border)))
        label:SetTextColor(unpack(primary and color.inset or (self.active and color.accent or color.text)))
    end
    button.SetActive = function(self, active)
        self.active = active
        refresh(self)
    end
    button:SetScript("OnEnter", function(self)
        self.hovered = true
        refresh(self)
    end)
    local function clearHover(self)
        self.hovered = false
        refresh(self)
    end
    button:SetScript("OnLeave", clearHover)
    button:SetScript("OnHide", clearHover)
    button:SetScript("OnClick", action)
    button:SetActive(false)
    return button
end
