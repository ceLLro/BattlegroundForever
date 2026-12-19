local addonName, addon = ...
local Theme, Config = addon.Theme, addon.Config
local color = Theme.color
local Panel = {}
addon.SettingsPanel = Panel

local WIDTH, HEIGHT = 884, 620
local CONTENT, PANEL_HEIGHT = 640, 358
local TABS = {
    { "controls", "Controls", "Workshop", "Choose your mouse buttons, timing and chat delivery." },
    { "appearance", "Appearance", "MageTower", "Hover over the preview to inspect a segment." },
    { "messages", "Messages", "Flag", "Set a shared message or customize a single objective. Leave a field blank to inherit." },
    { "practice", "Practice", "Midfield", "Inspect the wheel here or run a test with the buttons below." },
    { "activity", "Activity", "Watchtower", "Review the last seven callouts from this session and manage team markers." },
}
local RESULT_TITLES = {
    ["local"] = "Local preview",
    say = "/say sent",
    blocked = "/say blocked",
    tooLong = "Callout too long",
    cancelled = "Test cancelled",
    secure = "Battleground macro",
    live = "Battleground sent",
}

local function displayText(text)
    return (text:gsub("|", "||"))
end

local function onSettingChanged(setting, refresh)
    addon:RegisterCallback("CONFIG_CHANGED", function(key)
        if not key or key == setting then refresh() end
    end)
    refresh()
end

local function card(parent, x, width, heading)
    local frame = CreateFrame("Frame", nil, parent)
    frame:SetPoint("TOPLEFT", x, -58)
    frame:SetSize(width, PANEL_HEIGHT)
    Theme.Surface(frame, color.card, color.divider)
    if heading then
        Theme.Label(frame, heading, 16, color.accent):SetPoint("TOPLEFT", 16, -15)
        Theme.Rule(frame, 16, 44, width - 32)
    end
    return frame
end

local function dropdown(parent, x, y, width, key, text, choices)
    Theme.Label(parent, text):SetPoint("TOPLEFT", x, -y)
    local menu = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    menu:SetPoint("TOPLEFT", x, -y - 19)
    menu:SetWidth(width)
    menu:SetupMenu(function(_, root)
        for _, choice in ipairs(choices) do
            local value = choice[1]
            root:CreateRadio(choice[2], function() return Config:Get(key) == value end,
                function() Config:Set(key, value) end)
        end
    end)
    onSettingChanged(key, function() menu:GenerateMenu() end)
    return menu
end

-- The entire labelled row is a target, including the space before the switch.
local function toggle(parent, y, width, key, text, tip, x)
    local control = CreateFrame("CheckButton", nil, parent)
    control:SetSize(width, 31)
    control:SetPoint("TOPLEFT", x or 16, -y)
    control:EnableMouse(true)
    control:RegisterForClicks("LeftButtonUp")
    local label = Theme.Label(control, text)
    label:SetPoint("LEFT")
    local track = Theme.Texture(control, "ARTWORK", 0, color.border)
    track:SetSize(30, 14)
    track:SetPoint("RIGHT", -1, 0)
    local thumb = Theme.Texture(control, "ARTWORK", 1, color.text)
    thumb:SetSize(10, 10)
    local function refresh()
        local checked = Config:Get(key)
        control:SetChecked(checked)
        track:SetColorTexture(unpack(checked and color.ready or color.border))
        thumb:ClearAllPoints()
        thumb:SetPoint("CENTER", track, "CENTER", checked and 8 or -8, 0)
        thumb:SetColorTexture(unpack(checked and color.inset or color.text))
    end
    control:SetScript("OnClick", function(self) Config:Set(key, not not self:GetChecked()) end)
    control:SetScript("OnEnter", function() label:SetTextColor(unpack(color.accent)) end)
    local function reset() label:SetTextColor(unpack(color.text)) end
    control:SetScript("OnLeave", reset)
    control:SetScript("OnHide", reset)
    if tip then Theme.Tip(control, text, tip) end
    onSettingChanged(key, refresh)
end

local function slider(parent, x, y, width, key, text, step, format)
    Theme.Label(parent, text):SetPoint("TOPLEFT", x, -y)
    local valueLabel = Theme.Label(parent, "", 12, color.accent)
    valueLabel:SetPoint("TOPRIGHT", parent, "TOPLEFT", x + width, -y)
    local control = CreateFrame("Slider", nil, parent)
    control:SetPoint("TOPLEFT", x, -y - 19)
    control:SetSize(width, 20)
    control:EnableMouse(true)
    control:SetOrientation("HORIZONTAL")
    local min, max = Config:GetRange(key)
    control:SetMinMaxValues(min, max)
    control:SetValueStep(step)
    control:SetObeyStepOnDrag(true)
    local track = Theme.Texture(control, "BACKGROUND", 0, color.border)
    track:SetPoint("LEFT", 5, 0)
    track:SetPoint("RIGHT", -5, 0)
    track:SetHeight(4)
    local fill = Theme.Texture(control, "BACKGROUND", 1, color.brass)
    fill:SetPoint("LEFT", track, "LEFT")
    fill:SetHeight(4)
    local thumb = Theme.Texture(control, "ARTWORK", 0, color.accent)
    thumb:SetSize(10, 16)
    control:SetThumbTexture(thumb)
    local updating
    control:SetScript("OnValueChanged", function(_, value)
        if not updating then Config:Set(key, value) end
    end)
    onSettingChanged(key, function()
        local value = Config:Get(key)
        updating = true
        control:SetValue(value)
        updating = false
        fill:SetWidth(math.max(1, (width - 10) * (value - min) / (max - min)))
        valueLabel:SetText(key == "countTimeout" and value == 0 and "Off" or format:format(value))
    end)
    return control
end

function Panel:BuildControls(page)
    local mouse = card(page, 0, 312, "Mouse and timing")
    dropdown(mouse, 16, 59, 280, "openButton", "Open the wheel", Config.mouseButtons)
    dropdown(mouse, 16, 118, 280, "confirmButton", "Confirm the count", Config.mouseButtons)
    slider(mouse, 16, 182, 280, "objectiveHoverDelay", "Practice hover delay", 0.05, "%.2f s")
    slider(mouse, 16, 238, 280, "countTimeout", "Practice count timeout", 1, "%.0f s")
    Theme.Rule(mouse, 16, 292, 280)
    Theme.Copy(mouse, "Right-click or press Esc to cancel. Set the timeout to zero to practice without a timer.", 16, 306, 280)

    local delivery = card(page, 328, 312, "Chat and addon")
    dropdown(delivery, 16, 59, 280, "chatMode", "Battleground delivery", Config.chatModes)
    dropdown(delivery, 16, 118, 280, "previewOutput", "Default output for /bgf test", Config.previewOutputs)
    toggle(delivery, 180, 280, "enabled", "Enable battleground wheel", "Practice stays available when the live wheel is off.")
    toggle(delivery, 215, 280, "minimapMenu", "Show minimap button", "You can always open these settings with /bgf.")
    toggle(delivery, 250, 280, "debug", "Show debug messages")
    Theme.Rule(delivery, 16, 292, 280)
    Theme.Copy(delivery, "Changes save automatically. Combat can delay live bindings and messages until it ends.", 16, 306, 280)
end

function Panel:BuildAppearance(page)
    local wheel = card(page, 0, 344)
    local reset = Theme.Button(page, "Reset styling", 116, 28, function() Config:ResetWheelStyle() end)
    reset:SetPoint("TOPRIGHT", 0, -6)
    Theme.Tip(reset, "Reset styling", "Restore text-only segments, default colors, number size, dimming and contrast. Keep wheel layout and messages.")
    dropdown(wheel, 16, 18, 147, "menuPosition", "Position", Config.menuPositions)
    dropdown(wheel, 181, 18, 147, "highlightPreset", "Highlight", Config.highlightPresets)
    dropdown(wheel, 16, 80, 147, "labelPreset", "Text color", Config.labelPresets)
    slider(wheel, 181, 81, 147, "artworkDimming", "Dimming", 1, "%.0f%%")
    Theme.Rule(wheel, 16, 142, 312)
    slider(wheel, 16, 159, 147, "menuScale", "Wheel size", 0.05, "%.2fx")
    slider(wheel, 181, 159, 147, "countScale", "Numbers", 0.05, "%.2fx")
    slider(wheel, 16, 215, 147, "deadzoneRadius", "Dead zone", 5, "%.0f")
    slider(wheel, 181, 215, 147, "animationSpeed", "Animation", 0.1, "%.1fx")
    Theme.Rule(wheel, 16, 268, 312)
    toggle(wheel, 276, 312, "showCalloutPreview", "Preview message on hover")
    toggle(wheel, 312, 147, "showObjectiveIcons", "Objective icons", "Show the individual illustrations behind the objective names.")
    toggle(wheel, 312, 147, "highContrast", "High contrast", "Darken the background and brighten objective labels.", 181)

    local highlight = Theme.Disc(wheel, 10, color.accent)
    highlight:SetPoint("TOPLEFT", 315, -20)
    onSettingChanged("highlightPreset", function()
        local tint = Config:GetHighlightColor()
        highlight:SetVertexColor(tint.r, tint.g, tint.b, 1)
    end)
    local label = Theme.Disc(wheel, 10, color.accent)
    label:SetPoint("TOPLEFT", 150, -82)
    onSettingChanged("labelPreset", function() label:SetVertexColor(unpack(Config:GetLabelColor())) end)
end

function Panel:BuildActivity(page)
    local history = card(page, 0, 388, "Recent callouts")
    local comms = addon.Comms
    local clear = Theme.Button(history, "Clear", 65, 24, function() comms:ClearActivity() end)
    clear:SetPoint("TOPRIGHT", -14, -10)
    local empty = Theme.Copy(history, "No callouts yet. Run a local test to see your first result here.", 16, 64, 350, 13)
    local rows = {}
    for index = 1, comms.activityLimit do
        local frame = CreateFrame("Frame", nil, history)
        frame:SetPoint("TOPLEFT", 16, -49 - (index - 1) * 43)
        frame:SetSize(356, 42)
        frame:EnableMouse(true)
        local dot = Theme.Disc(frame, 7, color.ready)
        dot:SetPoint("TOPLEFT", 0, -9)
        local message = Theme.Label(frame, "", 13)
        message:SetPoint("TOPLEFT", 16, -5)
        message:SetWidth(338)
        message:SetJustifyH("LEFT")
        message:SetWordWrap(false)
        message:SetMaxLines(1)
        local detail = Theme.Label(frame, "", 11, color.muted)
        detail:SetPoint("BOTTOMLEFT", 16, 6)
        if index < comms.activityLimit then Theme.Rule(frame, 0, 42, 356) end
        frame:SetScript("OnEnter", function(self) Theme.ShowTooltip(self, detail:GetText(), message:GetText()) end)
        frame:SetScript("OnLeave", Theme.HideTooltip)
        frame:SetScript("OnHide", Theme.HideTooltip)
        rows[index] = { frame = frame, message = message, detail = detail, dot = dot }
    end
    local function refresh()
        empty:SetShown(#comms.activity == 0)
        clear:SetShown(#comms.activity ~= 0)
        for index, row in ipairs(rows) do
            local entry = comms.activity[index]
            row.frame:SetShown(entry ~= nil)
            if entry then
                row.message:SetText(displayText(entry.text))
                local name = RESULT_TITLES[entry.kind]
                row.detail:SetText(entry.map and name .. "  /  " .. entry.map or name)
                local failed = entry.kind == "blocked" or entry.kind == "tooLong"
                row.dot:SetVertexColor(unpack(failed and color.warning or (entry.kind == "local" and color.blue or color.ready)))
            end
        end
    end
    addon:RegisterCallback("CALLOUT_ACTIVITY_CHANGED", refresh)
    refresh()

    local team = card(page, 404, 236, "Team indicators")
    toggle(team, 53, 204, "enableSync", "Enable team sync", "Exchange objective updates with other Battleground Forever users.")
    toggle(team, 90, 204, "broadcastReports", "Share my reports", "Share markers when sync is enabled. This does not affect Instance Chat.")
    toggle(team, 127, 204, "showSyncState", "Show team markers")
    toggle(team, 164, 204, "showTeammates", "Show defenders")
    Theme.Rule(team, 16, 211, 204)
    Theme.Label(team, "Marker colors", 13, color.accent):SetPoint("TOPLEFT", 16, -228)
    for index, state in ipairs({
        { { 1, 0.36, 0.32, 1 }, "Incoming enemies" },
        { { 0.4, 0.9, 0.56, 1 }, "Teammate defending" },
        { { 0.46, 0.8, 1, 1 }, "Reported safe" },
    }) do
        local dot = Theme.Disc(team, 8, state[1])
        dot:SetPoint("TOPLEFT", 17, -261 - (index - 1) * 29)
        Theme.Label(team, state[2], 12, color.muted):SetPoint("LEFT", dot, "RIGHT", 10, 0)
    end
end

function Panel:BuildPractice(page)
    local guide = card(page, 0, 344)
    self.mapInfo = Theme.Label(guide, "", 18, color.accent)
    self.mapInfo:SetPoint("TOPLEFT", 17, -16)
    self.mapSummary = Theme.Copy(guide, "", 17, 43, 309)
    Theme.Rule(guide, 16, 73, 312)
    local function step(number, text)
        local y = 93 + (number - 1) * 41
        Theme.Label(guide, tostring(number), 15, color.accent):SetPoint("TOPLEFT", 17, -y)
        return Theme.Copy(guide, text, 42, y, 284, 13)
    end
    step(1, "Start a test below. Aim at an objective.")
    step(2, "Move from the center toward a count.")
    local confirm = step(3, "")
    onSettingChanged("confirmButton", function()
        for _, choice in ipairs(Config.mouseButtons) do
            if choice[1] == Config:Get("confirmButton") then
                confirm:SetText(choice[2] .. " to confirm or right-click to cancel.")
            end
        end
    end)
    Theme.Rule(guide, 16, 218, 312)
    Theme.Copy(guide, "Local tests stay in your chat window. A /say test sends one [Test] message to nearby players when you confirm.", 17, 236, 305)
    toggle(guide, 309, 312, "returnAfterTest", "Return to settings after a test")
end

function Panel:BuildPreview()
    local holder = CreateFrame("Frame", nil, self.frame)
    holder:SetSize(280, PANEL_HEIGHT)
    holder:SetPoint("TOPLEFT", 580, -172)
    Theme.Surface(holder, color.inset, color.divider)
    holder:Hide()
    local area = CreateFrame("Frame", nil, holder)
    area:SetSize(234, 234)
    area:SetPoint("TOP", 0, -55)
    local caption = Theme.Label(holder, "", 14, color.accent)
    caption:SetPoint("CENTER", holder, "BOTTOM", 0, 46)
    caption:SetWidth(256)
    caption:SetJustifyH("CENTER")
    local detail = Theme.Label(holder, "", 11, color.muted)
    detail:SetPoint("BOTTOM", 0, 11)
    local preview = { holder = holder, caption = caption, stage = 1, indices = { 1, 3 }, tabs = {} }
    self.preview = preview
    local function showSelection(index)
        preview.indices[preview.stage] = index
        local bg = preview.bg
        local objective = bg.objectives[preview.indices[1]]
        local text
        if preview.stage == 1 then
            text = preview.wheel:ObjectiveCaption(objective.name)
        elseif Config:Get("showCalloutPreview") then
            text = addon.Comms:FormatIncReport(bg, objective, index)
        else
            text = addon.Comms.counts[index].name
        end
        caption:SetText(displayText(text))
        detail:SetText(bg.name .. "   /   " .. #bg.objectives .. " objectives")
    end
    preview.wheel = addon.MenuRenderer:CreatePreview(area, showSelection)
    function preview:Refresh()
        if not holder:IsShown() then return end
        local bg = addon.InputHandler:GetPreviewMap(Panel.practiceMap)
        if self.bg ~= bg then
            self.bg = bg
            self.indices[1] = 1
        end
        for index, tab in ipairs(self.tabs) do tab:SetActive(index == self.stage) end
        caption:SetWordWrap(self.stage == 1)
        caption:SetMaxLines(self.stage == 1 and 2 or 1)
        local items = self.stage == 1 and bg.objectives or addon.Comms.counts
        self.wheel:Preview(items, self.stage, self.indices[self.stage], 234)
        showSelection(self.indices[self.stage])
    end
    for stage, name in ipairs({ "Objectives", "Counts" }) do
        local tab = Theme.Button(holder, name, 121, 28, function()
            preview.stage = stage
            preview:Refresh()
        end)
        tab:SetPoint("TOPLEFT", 15 + (stage - 1) * 129, -14)
        preview.tabs[stage] = tab
    end
    addon:RegisterCallback("CONFIG_CHANGED", function()
        if self.frame:IsShown() then preview:Refresh() end
    end)
end

function Panel:BuildHeader(frame)
    local header = CreateFrame("Frame", nil, frame)
    header:SetPoint("TOPLEFT", 1, -1)
    header:SetPoint("TOPRIGHT", -1, -1)
    header:SetHeight(93)
    header:EnableMouse(true)
    header:RegisterForDrag("LeftButton")
    header:SetScript("OnDragStart", function() frame:StartMoving() end)
    header:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)

    Theme.Texture(header, "BACKGROUND", 0, color.sidebar):SetAllPoints()
    local vista = header:CreateTexture(nil, "BACKGROUND", nil, 1)
    vista:SetTexture("Interface/AddOns/" .. addonName .. "/Assets/Textures/BattlefieldBackdrop.tga")
    -- Sample inside the backdrop's circular alpha mask to keep the horizon continuous.
    vista:SetTexCoord(0.23, 0.77, 0.095, 0.197)
    vista:SetSize(494, 93)
    vista:SetPoint("RIGHT", -104, 0)
    local transparent = { color.sidebar[1], color.sidebar[2], color.sidebar[3], 0 }
    local fadeLeft = Theme.Gradient(header, "BACKGROUND", 2, "HORIZONTAL", color.sidebar, transparent)
    fadeLeft:SetPoint("TOPLEFT", vista, "TOPLEFT")
    fadeLeft:SetSize(152, 93)
    local fadeRight = Theme.Gradient(header, "BACKGROUND", 2, "HORIZONTAL", transparent, color.sidebar)
    fadeRight:SetPoint("TOPRIGHT", vista, "TOPRIGHT")
    fadeRight:SetSize(152, 93)
    Theme.Rule(header, 0, 92, WIDTH - 2, color.brass)

    Theme.Icon(header, nil, 80):SetPoint("LEFT", 14, 0)
    local title = Theme.Label(header, addon.NAME, 26, color.accent, "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 108, -20)
    self.statusDot = Theme.Disc(header, 8, color.ready)
    self.statusDot:SetPoint("TOPLEFT", 110, -60)
    self.status = Theme.Label(header, "", 13, color.muted)
    self.status:SetPoint("LEFT", self.statusDot, "RIGHT", 8, 0)
    local close = Theme.Button(frame, "Close", 77, 30, function() self:Close() end)
    close:SetPoint("TOPRIGHT", -23, -31)
    close:SetFrameLevel(header:GetFrameLevel() + 1)
    Theme.Tip(close, addon.NAME, "Right-click or press Esc to close.")
end

function Panel:BuildNavigation(frame)
    local sidebar = Theme.Texture(frame, "BACKGROUND", 2, color.sidebar)
    sidebar:SetPoint("TOPLEFT", 1, -94)
    sidebar:SetSize(195, 456)
    local split = Theme.Texture(frame, "ARTWORK", 0, color.divider)
    split:SetPoint("TOPLEFT", 196, -94)
    split:SetSize(1, 456)
    for index, tab in ipairs(TABS) do
        local key, name, icon, description = unpack(tab)
        local page = CreateFrame("Frame", nil, frame)
        page:SetPoint("TOPLEFT", 220, -114)
        page:SetSize(CONTENT, 416)
        page:Hide()
        Theme.Label(page, name, 21, color.text, "GameFontNormalLarge"):SetPoint("TOPLEFT", 0, 0)
        Theme.Copy(page, description, 0, 29, key == "appearance" and 500 or CONTENT)
        local tabButton = Theme.Button(frame, name, 171, 45, function() self:Open(key) end, "nav", icon)
        tabButton:SetPoint("TOPLEFT", 13, -114 - (index - 1) * 51)
        self.pages[key] = { frame = page, tab = tabButton }
    end
    Theme.Rule(frame, 20, 391, 156)
    Theme.Label(frame, "Last test", 14, color.accent):SetPoint("TOPLEFT", 22, -410)
    self.testStatus = Theme.Label(frame, "No test yet", 13, color.muted)
    self.testStatus:SetPoint("TOPLEFT", 22, -437)
    self.testMessage = Theme.Copy(frame, "Try a local test to preview your callout.", 22, 460, 151)
    self.testMessage:SetMaxLines(4)
end

function Panel:BuildFooter(frame)
    Theme.Rule(frame, 1, 550, WIDTH - 2, color.border)
    Theme.Label(frame, "Version " .. addon.VERSION, 12, color.accent):SetPoint("BOTTOMLEFT", 22, 37)
    Theme.Label(frame, "By Sickness Giver", 12, color.muted):SetPoint("BOTTOMLEFT", 22, 18)
    self.mapLabel = Theme.Label(frame, "Practice map", 13)
    self.mapLabel:SetPoint("BOTTOMLEFT", 220, 29)
    self.lockedMap = Theme.Label(frame, "", 13, color.ready)
    self.lockedMap:SetPoint("BOTTOMLEFT", 328, 29)
    local menu = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
    self.mapPicker = menu
    menu:SetPoint("LEFT", frame, "BOTTOMLEFT", 324, 35)
    menu:SetWidth(239)
    menu:SetupMenu(function(_, root)
        for _, bg in ipairs(addon.Objectives:GetBattlegrounds()) do
            root:CreateRadio(bg.name, function()
                return addon.InputHandler:GetPreviewMap(self.practiceMap) == bg
            end, function()
                self.practiceMap = bg
                self:RefreshMap()
            end)
        end
    end)

    local function test(output)
        self:StartTest(output, addon.Detector:GetCurrentBG() or self.practiceMap)
    end
    local sayTest = Theme.Button(frame, "Test via /say", 129, 35, function() test("say") end)
    sayTest:SetPoint("BOTTOMRIGHT", -24, 17)
    Theme.Tip(sayTest, "Public test", "Confirming a count sends one [Test] message to nearby players.")
    local localTest = Theme.Button(frame, "Test locally", 137, 35, function() test("local") end, "primary")
    localTest:SetPoint("RIGHT", sayTest, "LEFT", -10, 0)
    Theme.Tip(localTest, "Private test", "Only you see the result in your chat window and Activity.")
end

function Panel:RefreshMap()
    local current = addon.Detector:GetCurrentBG()
    local bg = addon.InputHandler:GetPreviewMap(self.practiceMap)
    self.mapInfo:SetText(bg.name)
    self.mapSummary:SetText(#bg.objectives .. " objectives   /   " .. (current and "Active match" or "Practice map"))
    self.mapLabel:SetText(current and "Active map" or "Practice map")
    self.mapPicker:SetShown(not current)
    self.lockedMap:SetShown(current ~= nil)
    if current then
        self.lockedMap:SetText(current.name)
    else
        self.mapPicker:GenerateMenu()
    end
    if self.frame:IsShown() then
        self.preview:Refresh()
        addon.MessagesPanel:RefreshSamples()
    end
end

function Panel:Initialize()
    local frame = CreateFrame("Frame", addonName .. "Options", UIParent)
    frame:SetSize(WIDTH, HEIGHT)
    frame:SetPoint("CENTER")
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:Hide()
    self.frame = frame
    self.pages = {}
    table.insert(UISpecialFrames, frame:GetName())
    Theme.Surface(frame, color.background, color.brass)
    self:BuildHeader(frame)
    self:BuildNavigation(frame)
    self:BuildControls(self.pages.controls.frame)
    self:BuildAppearance(self.pages.appearance.frame)
    addon.MessagesPanel:Initialize(self.pages.messages.frame)
    self:BuildPractice(self.pages.practice.frame)
    self:BuildActivity(self.pages.activity.frame)
    self:BuildPreview()
    self:BuildFooter(frame)

    frame:SetScript("OnShow", function()
        self:FitToScreen()
        self:RefreshStatus()
        self:RefreshMap()
        frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
        frame:RegisterEvent("DISPLAY_SIZE_CHANGED")
        frame:RegisterEvent("UI_SCALE_CHANGED")
    end)
    frame:SetScript("OnHide", function()
        frame:StopMovingOrSizing()
        frame:UnregisterEvent("GLOBAL_MOUSE_DOWN")
        frame:UnregisterEvent("DISPLAY_SIZE_CHANGED")
        frame:UnregisterEvent("UI_SCALE_CHANGED")
    end)
    frame:SetScript("OnEvent", function(_, event, mouseButton)
        if event == "GLOBAL_MOUSE_DOWN" then
            if mouseButton == "RightButton" then self:Close() end
        else
            self:FitToScreen()
        end
    end)
    onSettingChanged("enabled", function() self:RefreshStatus() end)
    for _, event in ipairs({ "BG_ENTERED", "BG_LEFT" }) do
        addon:RegisterCallback(event, function()
            self:RefreshStatus()
            self:RefreshMap()
        end)
    end
end

function Panel:FitToScreen()
    local scale = math.min(1, (UIParent:GetWidth() - 24) / WIDTH, (UIParent:GetHeight() - 24) / HEIGHT)
    self.frame:SetScale(scale)
end

function Panel:RefreshStatus()
    local bg = addon.Detector:GetCurrentBG()
    local enabled = Config:Get("enabled")
    local status = not enabled and "Wheel disabled" or (bg and bg.name or "Outside a battleground")
    self.status:SetText(status)
    local tint = not enabled and color.warning or (bg and color.ready or color.muted)
    self.status:SetTextColor(unpack(tint))
    self.statusDot:SetVertexColor(unpack(enabled and not bg and color.accent or tint))
end

function Panel:Open(page)
    page = page or "controls"
    self.testReturn = nil
    addon.InputHandler:Cancel()
    if self.activePage ~= page then
        if self.activePage then
            local previous = self.pages[self.activePage]
            previous.frame:Hide()
            previous.tab:SetActive(false)
        end
        self.activePage = page
        self.pages[page].frame:Show()
        self.pages[page].tab:SetActive(true)
        self.preview.holder:SetShown(page == "appearance" or page == "practice")
        if self.frame:IsShown() then self.preview:Refresh() end
    end
    self.frame:Show()
end

function Panel:Close()
    self.testReturn = nil
    self.frame:Hide()
end

function Panel:Toggle()
    if self.frame:IsShown() then self:Close() else self:Open() end
end

function Panel:StartTest(output, battleground)
    local wasOpen = self.frame:IsShown() or self.testReturn ~= nil
    local ticket = wasOpen and Config:Get("returnAfterTest") and {} or nil
    self.testReturn = ticket
    self.frame:Hide()

    local input = addon.InputHandler
    local started = input:StartPreview(output, battleground, function(result)
        local success = result.kind == "local" or result.kind == "say"
        self.testStatus:SetText(RESULT_TITLES[result.kind])
        self.testStatus:SetTextColor(unpack(success and color.ready or (result.kind == "cancelled" and color.muted or color.warning)))
        self.testMessage:SetText(displayText(result.text or result.map or ""))
        if not ticket or self.testReturn ~= ticket then return end
        if not input.inWorld then
            self.testReturn = nil
            return
        end

        -- Restore after WoW finishes handling the click or Escape that closed the wheel.
        C_Timer.After(0, function()
            if self.testReturn ~= ticket then return end
            self.testReturn = nil
            if input.inWorld and not input.session and not addon.SecureWheel:IsOpen() then self.frame:Show() end
        end)
    end)
    if not started then
        self.testReturn = nil
        if wasOpen then self.frame:Show() end
    end
end
