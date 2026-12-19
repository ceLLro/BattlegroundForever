-- Run from the repository root with Lua 5.1: lua tests/smoke.lua
local addonName, addon = "BattlegroundForever", {}
local frames, timers, chat, drafts, sync, printed = {}, {}, {}, {}, {}, {}
local x, y, now = 400, 300, 10
local instanceID, uiMapID, instanceType, held, locked, editFocused
local screenScale = 1

local Region = {}
Region.__index = Region
function Region:SetScript(event, handler) self.scripts[event] = handler end
function Region:GetScript(event) return self.scripts[event] end
function Region:HookScript(event, handler)
    local original = self.scripts[event]
    self.scripts[event] = function(...)
        if original then original(...) end
        handler(...)
    end
end
function Region:RegisterEvent(event) self.events[event] = true end
function Region:UnregisterEvent(event) self.events[event] = nil end
function Region:GetName() return self.name end
function Region:GetParent() return self.parent end
function Region:SetParent(parent) self.parent = parent end
function Region:SetShown(shown) if shown then self:Show() else self:Hide() end end
function Region:IsShown() return self.shown end
function Region:Show()
    local wasShown = self.shown
    self.shown = true
    if not wasShown and self.scripts.OnShow then self.scripts.OnShow(self) end
end
function Region:Hide()
    local wasShown = self.shown
    self.shown = false
    if wasShown and self.scripts.OnHide then self.scripts.OnHide(self) end
end
function Region:SetAlpha(alpha) self.alpha = alpha end
function Region:GetAlpha() return self.alpha end
function Region:SetText(text) self.text = text end
function Region:GetText() return self.text end
function Region:SetFocus()
    self.focused = true
    if self.scripts.OnEditFocusGained then self.scripts.OnEditFocusGained(self) end
end
function Region:ClearFocus()
    if not self.focused then return end
    self.focused = false
    if self.scripts.OnEditFocusLost then self.scripts.OnEditFocusLost(self) end
end
function Region:HasFocus() return self.focused end
function Region:SetCursorPosition(value) self.cursor = value end
function Region:SetTexCoord(...) self.texCoords = { ... } end
function Region:SetTexture(path) self.texture = path end
function Region:SetFont(path, size, flags)
    self.fontPath, self.fontSize, self.fontFlags = path, size, flags
end
function Region:GetUnboundedStringWidth() return #self.text * self.fontSize * 0.53 end
function Region:SetSize(width, height) self.width, self.height = width, height end
function Region:SetPoint(...) self.point = { ... } end
function Region:SetTextColor(...) self.textColor = { ... } end
function Region:AddMaskTexture(mask) self.mask = mask end
function Region:SetChecked(value) self.checked = value end
function Region:GetChecked() return self.checked end
function Region:SetValue(value)
    self.value = value
    if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self, value) end
end
function Region:GetFrameLevel() return self.frameLevel or 1 end
function Region:SetScale(value) self.scale = value end
function Region:SetupMenu(generator) self.menuGenerator = generator end
function Region:GenerateMenu()
    self.choices = {}
    self.menuGenerator(self, {
        CreateRadio = function(_, name, _, select) self.choices[name] = select end,
    })
end
local function newRegion(name)
    return setmetatable({ name = name, shown = true, scripts = {}, events = {} }, Region)
end
function Region:CreateTexture()
    local texture = newRegion()
    self.textures = self.textures or {}
    self.textures[#self.textures + 1] = texture
    return texture
end
function Region:CreateMaskTexture() return newRegion() end
function Region:CreateFontString()
    local label = newRegion()
    self.labels = self.labels or {}
    self.labels[#self.labels + 1] = label
    return label
end
function Region:CreateLine() return newRegion() end
for _, method in ipairs({
    "SetFrameStrata", "SetFrameLevel", "ClearAllPoints", "SetDrawLayer", "SetTextInsets",
    "SetVertexColor", "SetFontObject", "SetColorTexture",
    "SetAllPoints", "EnableMouse", "SetWidth", "SetDefaultText", "SetAutoFocus", "SetMaxLetters",
    "SetClampedToScreen", "RegisterForClicks", "SetShadowColor", "SetShadowOffset", "SetHeight",
    "SetStartPoint", "SetEndPoint", "SetThickness", "SetOrientation", "SetMinMaxValues",
    "SetValueStep", "SetObeyStepOnDrag", "SetThumbTexture",
    "SetJustifyH", "SetWordWrap", "SetNonSpaceWrap",
    "SetFontString", "SetGradient", "SetMaxLines", "SetMovable",
    "RegisterForDrag", "StartMoving", "StopMovingOrSizing",
}) do Region[method] = function() end end

UIParent = {
    GetWidth = function() return 800 end,
    GetHeight = function() return 600 end,
    GetEffectiveScale = function() return screenScale end,
}
UISpecialFrames, SlashCmdList = {}, {}
Minimap = newRegion("Minimap")
Minimap:SetSize(160, 160)
Minimap.GetWidth = function(self) return self.width end
Minimap.GetHeight = function(self) return self.height end
Minimap.GetCenter = function() return 400, 300 end
Minimap.GetEffectiveScale = function() return screenScale end
GameTooltip = newRegion("GameTooltip")
GameTooltip:Hide()
function GameTooltip:SetOwner(owner, anchor)
    self.owner, self.anchor, self.lines = owner, anchor, {}
end
function GameTooltip:GetOwner() return self.owner end
function GameTooltip:AddLine(line) self.lines[#self.lines + 1] = line end
function GameTooltip:Hide() self.owner = nil; Region.Hide(self) end
function IsShiftKeyDown() return false end
GameFontHighlightSmall = { GetFont = function() return "Fonts/mock.ttf", 10, "" end }
GameFontNormalLarge = { GetFont = function() return "Fonts/mock.ttf", 16, "" end }
GameFontHighlight = GameFontHighlightSmall
SystemFont16_Shadow_ThickOutline = { GetFont = function() return "Fonts/mock-condensed.ttf", 16, "" end }
NumberFont_Outline_Large = SystemFont16_Shadow_ThickOutline
function CreateColor(...) return { ... } end
function hooksecurefunc(object, method, hook)
    local original = object[method]
    object[method] = function(...)
        original(...)
        hook(...)
    end
end
function CreateFrame(_, name, parent)
    local frame = newRegion(name)
    frame.parent = parent
    frames[#frames + 1] = frame
    if name then _G[name] = frame end
    return frame
end
function GetTime() return now end
function GetServerTime() return 1000 end
function GetCursorPosition() return x * screenScale, y * screenScale end
function UnitName() return "Tester" end
function GetRealmName() return "Realm" end
function GetCurrentKeyBoardFocus()
    if editFocused ~= nil then return { HasFocus = function() return editFocused end } end
end
function IsMouseButtonDown(button) return button == held end
function IsInInstance() return instanceType ~= nil, instanceType end
function GetInstanceInfo() return nil, instanceType, nil, nil, nil, nil, nil, instanceID end
function wipe(table) for k in pairs(table) do table[k] = nil end end
function CopyTable(source)
    local target = {}
    for k, v in pairs(source) do target[k] = type(v) == "table" and CopyTable(v) or v end
    return target
end
function strsplit(delimiter, value)
    local result, first = {}, 1
    while true do
        local boundary = value:find(delimiter, first, true)
        result[#result + 1] = value:sub(first, boundary and boundary - 1)
        if not boundary then return unpack(result) end
        first = boundary + #delimiter
    end
end

C_Map = { GetBestMapForUnit = function() return uiMapID end }
C_Timer = {
    After = function(delay, callback) timers[#timers + 1] = { now + delay, callback } end,
    NewTicker = function() return { Cancel = function() end } end,
}
C_ChatInfo = {
    RegisterAddonMessagePrefix = function(prefix) assert(prefix == "BGDR") return true end,
    InChatMessagingLockdown = function() return locked end,
    SendChatMessage = function(message, channel) chat[#chat + 1] = { message, channel } end,
    SendAddonMessage = function(_, message, channel) sync[#sync + 1] = { message, channel } end,
}
ChatFrameUtil = { OpenChat = function(text) drafts[#drafts + 1] = text end }

local stdout = print
print = function(message) printed[#printed + 1] = message end
BGDefenderRadialDB = { profiles = { Default = {
    menuScale = 1.15,
    reportMessages = {
        ["529:ST"] = { [1] = "Old report", [2] = "Use current report" },
        ["529:Stables"] = { [2] = "Current report" },
    },
} } }
if LoadAddonForSmokeTest then
    LoadAddonForSmokeTest(addonName, addon)
else
    for line in io.lines("BattlegroundForever.toc") do
        local file = line:match("^([^#]+%.lua)%s*$")
        if file then assert(loadfile((file:gsub("\\", "/"))))(addonName, addon) end
    end
end

local flagLeft, _, flagTop = addon.Objectives:GetIconTexCoords("Flag")
for _, bg in ipairs(addon.Objectives:GetBattlegrounds()) do
    for _, objective in ipairs(bg.objectives) do
        assert(objective.abbr == objective.name)
        local left, right, top, bottom = addon.Objectives:GetIconTexCoords(objective.icon)
        assert(left >= 0 and right <= 1 and top >= 0 and bottom <= 1)
        if objective.icon ~= "Flag" then assert(left ~= flagLeft or top ~= flagTop) end
    end
end

local function emit(event, ...)
    for _, frame in ipairs(frames) do
        if frame.events[event] then frame.scripts.OnEvent(frame, event, ...) end
    end
end

local function flushCallbacks()
    for index = #timers, 1, -1 do
        if timers[index][1] <= now then
            local timer = table.remove(timers, index)
            timer[2]()
        end
    end
end

for count = 2, addon.Geometry.MAX_SEGMENTS do
    for index = 1, count do
        local dx, dy, angle = addon.Geometry:GetWedgePosition(index, count, 70)
        assert(addon.Geometry:GetWedgeIndex(dx, dy, count, 20, 100) == index)
        local left, right, bottom, top = addon.Geometry:GetSegmentBounds(count, angle, 20, 100)
        for sample = -8, 8 do
            local direction = angle + math.pi * sample / (8 * count)
            for radius = 20, 100, 40 do
                local x, y = radius * math.sin(direction), radius * math.cos(direction)
                assert(x >= left - 0.001 and x <= right + 0.001)
                assert(y >= bottom - 0.001 and y <= top + 0.001)
            end
        end
    end
end
local function press(button)
    held = button
    emit("GLOBAL_MOUSE_DOWN", button)
    local wheel = addon.MenuRenderer
    if wheel.frame:IsShown() and wheel.clickRegion:IsShown() then
        wheel.clickRegion.scripts.OnMouseDown(wheel.clickRegion, button)
    end
end
local function release(button)
    held = nil
    local wheel = addon.MenuRenderer
    if wheel.frame:IsShown() and wheel.clickRegion:IsShown() then
        wheel.clickRegion.scripts.OnMouseUp(wheel.clickRegion, button)
    end
    emit("GLOBAL_MOUSE_UP", button)
end
local function click(button)
    press(button)
    release(button)
end
local function assertLabelLines(wedge, ...)
    local words = { ... }
    for index, word in ipairs(words) do
        local line = wedge.lines[index]
        assert(line:IsShown() and line:GetText() == word)
        assert(line.width > line:GetUnboundedStringWidth() and line.height > line.fontSize)
        if index > 1 then assert(wedge.lines[index - 1].point[5] > line.point[5]) end
    end
    for index = #words + 1, #wedge.lines do assert(not wedge.lines[index]:IsShown()) end
end
local function clickOption(text)
    for _, frame in ipairs(frames) do
        if frame.parent == addon.SettingsPanel.frame and frame:GetText() == text and frame.scripts.OnClick then
            frame.scripts.OnClick(frame)
            return
        end
    end
    error("Missing settings button " .. text)
end
local function move(px, py)
    x, y = px, py
    local wheel = addon.MenuRenderer.frame
    if wheel:IsShown() then wheel.scripts.OnUpdate(wheel, 1 / 60) end
end
local function aim(index)
    local wheel = addon.MenuRenderer
    local dx, dy = addon.Geometry:GetWedgePosition(index, #wheel.items, wheel.radius * 0.7)
    move(wheel.x + dx, wheel.y + dy)
    assert(wheel.selected == index)
end
local function selectObjective(index)
    if addon.InputHandler.session then
        local renderer = addon.MenuRenderer
        move(renderer.x, renderer.y)
    else
        move(400, 300)
        click(addon.Config:Get("openButton"))
    end
    assert(addon.InputHandler.session and not addon.InputHandler.session.objective)
    aim(index)
    now = now + 0.1
    move(x, y)
    assert(not addon.InputHandler.session.objective)
    now = now + 0.06
    move(x, y)
    local session = addon.InputHandler.session
    assert(session.objective == session.bg.objectives[index])
    assert(addon.MenuRenderer.stage == 2 and not addon.MenuRenderer.selected)
end
local function selectCount(index)
    aim(index)
    click(addon.Config:Get("confirmButton"))
    assert(not addon.MenuRenderer.frame:IsShown())
end
local function enter(id, mapID, kind)
    emit("PLAYER_LEAVING_WORLD")
    instanceID, uiMapID, instanceType = id, mapID, kind
    emit("PLAYER_ENTERING_WORLD", false, false)
end

emit("ADDON_LOADED", "AnotherAddon")
assert(SlashCmdList.BATTLEGROUNDFOREVER == nil)
emit("ADDON_LOADED", addonName)
assert(addon.Config:Get("menuScale") == 1.15)
assert(BattlegroundForeverDB and not BGDefenderRadialDB)
assert(addon.VERSION == "1.0")
local arathi = addon.Objectives:GetForInstance(529)
local stables = arathi.objectives[5]
assert(addon.Config:GetReportOverride(arathi, stables, 1) == "Old report")
assert(addon.Config:GetReportOverride(arathi, stables, 2) == "Current report")
assert(addon.Config:Get("reportMessages")["529:ST"] == nil)
addon.Config:Set("countScale", 5)
assert(addon.Config:Get("countScale") == 1.5)
addon.Config:Set("countScale", "large")
assert(addon.Config:Get("countScale") == 1.5)
addon.Config:Set("labelPreset", "gold")
addon.Config:Set("showObjectiveIcons", true)
addon.Config:Set("returnAfterTest", false)
addon.Config:ResetWheelStyle()
assert(not addon.Config:Get("showObjectiveIcons"))
assert(addon.Config:Get("countScale") == 1 and addon.Config:Get("labelPreset") == "crimson")
assert(addon.Config:GetReportOverride(arathi, stables, 2) == "Current report")
assert(not addon.Config:Get("returnAfterTest"))
addon.Config:Set("returnAfterTest", true)
addon.Config:SetReportOverride(arathi, stables, 1, "")
addon.Config:SetReportOverride(arathi, stables, 2, "")
local minimapButton = BattlegroundForeverMinimapButton
assert(minimapButton.parent == Minimap and minimapButton.point[1] == "CENTER" and minimapButton.point[2] == Minimap)
assert(minimapButton:GetText() == nil)
local caption = minimapButton.labels[1]
assert(caption:GetText() == "BF" and caption.point[2] == minimapButton and caption.point[3] == "TOP")
local logo = minimapButton.icon
assert(logo.texture == "Interface/AddOns/BattlegroundForever/Assets/Textures/Logo.tga" and not logo.mask)
assert(BattlegroundForeverMinimapTestButton == nil)
local options = addon.SettingsPanel
assert(addon.NAME == "Battleground Forever" and SLASH_BATTLEGROUNDFOREVER1 == "/bgf")
assert(minimapButton:IsShown() and not options.frame:IsShown())

minimapButton.scripts.OnEnter(minimapButton)
assert(GameTooltip:IsShown() and GameTooltip:GetOwner() == minimapButton)
assert(GameTooltip:GetText() == addon.NAME and GameTooltip.lines[2]:find("Drag"))
minimapButton.scripts.OnLeave(minimapButton)
assert(not GameTooltip:IsShown())
minimapButton.scripts.OnEnter(minimapButton)
x, y = 480, 300
minimapButton.scripts.OnMouseDown(minimapButton)
minimapButton.scripts.OnDragStart(minimapButton)
assert(not GameTooltip:IsShown())
assert(math.abs(minimapButton.point[4] - 83) < 0.001)
x, y = 400, 380
minimapButton.scripts.OnUpdate(minimapButton)
minimapButton.scripts.OnDragStop(minimapButton)
assert(addon.Config:Get("minimapAngle") == 90 and not minimapButton.scripts.OnUpdate)
assert(math.abs(minimapButton.point[4]) < 0.001 and math.abs(minimapButton.point[5] - 83) < 0.001)
minimapButton.scripts.OnClick(minimapButton)
assert(not options.frame:IsShown())

GetMinimapShape = function() return "SQUARE" end
addon.Config:Set("minimapAngle", 45)
assert(math.abs(minimapButton.point[4] - 83) < 0.001 and math.abs(minimapButton.point[5] - 83) < 0.001)
Minimap:SetSize(200, 160)
Minimap.scripts.OnSizeChanged(Minimap)
assert(math.abs(minimapButton.point[4] - 103) < 0.001)
Minimap:SetSize(160, 160)
GetMinimapShape = nil

local addonTray = newRegion("AddonTray")
BattlegroundForever_OnCompartmentEnter(addonName, addonTray)
assert(GameTooltip:IsShown() and GameTooltip:GetOwner() == addonTray and GameTooltip:GetText() == addon.NAME)
minimapButton.scripts.OnLeave(minimapButton)
assert(GameTooltip:IsShown(), "A different button owns this tooltip")
BattlegroundForever_OnCompartmentLeave()
assert(not GameTooltip:IsShown())
minimapButton:SetParent(addonTray)
minimapButton:SetPoint("TOPLEFT", addonTray, "TOPLEFT", 10, -10)
assert(not caption:IsShown() and not minimapButton.textures[1]:IsShown() and logo:IsShown())
addon.Config:Set("minimapAngle", addon.Config:GetDefault("minimapAngle"))
Minimap.scripts.OnSizeChanged(Minimap)
assert(minimapButton.point[2] == addonTray and minimapButton.point[4] == 10)
minimapButton.scripts.OnEnter(minimapButton)
assert(GameTooltip:IsShown() and GameTooltip:GetOwner() == minimapButton and GameTooltip:GetText() == addon.NAME)
assert(GameTooltip.lines[1]:find("/bgf") and #GameTooltip.lines == 1)
minimapButton.scripts.OnMouseDown(minimapButton)
minimapButton.scripts.OnClick(minimapButton)
assert(options.frame:IsShown() and not GameTooltip:IsShown())
minimapButton.scripts.OnClick(minimapButton)
assert(not options.frame:IsShown())
minimapButton:SetParent(Minimap)
Minimap.scripts.OnSizeChanged(Minimap)
assert(minimapButton.point[2] == Minimap and caption:IsShown())
x, y = 400, 300

minimapButton.scripts.OnMouseDown(minimapButton)
minimapButton.scripts.OnClick(minimapButton)
assert(options.frame:IsShown() and options.activePage == "controls")
assert(options.frame.scale < 1 and options.status.text == "Outside a battleground")
clickOption("Appearance")
assert(options.activePage == "appearance" and options.pages.appearance.tab.active)
do
    local panel = options.preview
    assert(panel.holder:IsShown() and panel.wheel.items == arathi.objectives)
    assert(panel.wheel.frame ~= addon.MenuRenderer.frame and not panel.wheel.clickRegion)
    assert(not addon.MenuRenderer.frame:IsShown() and not addon.InputHandler.session)
    local frame = panel.wheel.frame
    frame.GetCenter = function() return 400, 300 end
    frame.GetEffectiveScale = function() return 1 end
    frame.scripts.OnEnter(frame)
    local dx, dy = addon.Geometry:GetWedgePosition(4, 5, panel.wheel.radius * 0.7)
    x, y = 400 + dx, 300 + dy
    frame.scripts.OnUpdate(frame, 0.05)
    assertLabelLines(panel.wheel.wedges[4], "Gold", "Mine")
    assert(panel.caption:GetText() == "Gold\nMine")
    assert(not panel.wheel.wedges[4].icon:IsShown() and not panel.wheel.wedges[5].icon:IsShown())
    addon.Config:Set("showObjectiveIcons", true)
    assert(panel.wheel.wedges[4].icon:IsShown() and panel.wheel.wedges[5].icon:IsShown())
    addon.Config:Set("showObjectiveIcons", false)
    assert(not panel.wheel.wedges[4].icon:IsShown() and panel.caption:GetText() == "Gold\nMine")
    panel.tabs[2].scripts.OnClick()
    assert(panel.caption:GetText() == "Gold Mine 3")
    panel.tabs[1].scripts.OnClick()
    dx, dy = addon.Geometry:GetWedgePosition(5, 5, panel.wheel.radius * 0.7)
    x, y = 400 + dx, 300 + dy
    frame.scripts.OnUpdate(frame, 0.05)
    assert(panel.indices[1] == 5 and panel.wheel.selected == 5)
    frame.scripts.OnLeave(frame)
    assert(not frame.scripts.OnUpdate)
    panel.tabs[2].scripts.OnClick()
    assert(panel.wheel.items == addon.Comms.counts and panel.wheel.stage == 2)
    addon.Config:Set("highlightPreset", "ice")
    assert(panel.wheel.color.b == 1)
    addon.Config:Set("highlightPreset", "profile")
    panel.tabs[1].scripts.OnClick()
    assert(panel.wheel.selected == 5 and #chat == 0 and not addon.InputHandler.session)
    x, y = 400, 300
end
SlashCmdList.BATTLEGROUNDFOREVER("messages")
assert(options.activePage == "messages" and not options.pages.appearance.frame:IsShown() and not options.preview.holder:IsShown())
click("RightButton")
assert(not options.frame:IsShown())
SlashCmdList.BATTLEGROUNDFOREVER("")
assert(options.frame:IsShown() and options.activePage == "controls")
minimapButton.scripts.OnClick(minimapButton)
assert(not options.frame:IsShown())
minimapButton.scripts.OnEnter(minimapButton)
addon.Config:Set("minimapMenu", false)
assert(not minimapButton:IsShown() and not GameTooltip:IsShown())
BattlegroundForever_OpenSettings()
assert(options.frame:IsShown() and options.activePage == "controls")
click("RightButton")
addon.Config:Set("minimapMenu", true)
assert(minimapButton:IsShown())
enter()
click("MiddleButton")
assert(not addon.MenuRenderer.frame:IsShown())

SlashCmdList.BATTLEGROUNDFOREVER("practice")
assert(options.activePage == "practice" and options.pages.practice.tab.active)
local practiceMenu = options.mapPicker
assert(practiceMenu and practiceMenu.parent == options.frame)
do
    local panel = options.preview
    for _, bg in ipairs(addon.Objectives:GetBattlegrounds()) do
        practiceMenu.choices[bg.name]()
        for _, scale in ipairs({ 0.5, 1, 2 }) do
            addon.Config:Set("menuScale", scale)
            for stage = 1, 2 do
                panel.tabs[stage].scripts.OnClick()
                assert(panel.wheel.items == (stage == 1 and bg.objectives or addon.Comms.counts))
                assert((panel.wheel.frame.width + 4) * panel.wheel.frame.scale <= 234.001)
                assert(not addon.MenuRenderer.frame:IsShown() and #chat == 0 and not addon.InputHandler.session)
                for index, item in ipairs(panel.wheel.items) do
                    local words = {}
                    local label = stage == 1 and item.name or item.abbr
                    for word in label:gmatch("%S+") do words[#words + 1] = word end
                    assertLabelLines(panel.wheel.wedges[index], unpack(words))
                end
            end
        end
    end
    panel.tabs[1].scripts.OnClick()
    addon.Config:Set("menuScale", 1.15)
end
-- At maximum scale even the 15-objective wheel must leave the strip clear.
do
    local oldWidth, oldHeight = UIParent.GetWidth, UIParent.GetHeight
    local renderer = addon.MenuRenderer
    local bg = addon.Objectives:GetForName("AV")
    addon.Config:Set("menuScale", 2)
    for _, size in ipairs({ { 640, 480 }, { 800, 600 }, { 1366, 768 }, { 1920, 1080 } }) do
        local w, h = unpack(size)
        UIParent.GetWidth = function() return w end
        UIParent.GetHeight = function() return h end
        options:FitToScreen()
        assert(options.frame.width * options.frame.scale <= w - 23.9)
        assert(options.frame.height * options.frame.scale <= h - 23.9)
        for _, point in ipairs({ { 0, 0 }, { w / 2, h / 2 }, { w, h } }) do
            x, y = unpack(point)
            renderer:ShowWheel(bg.objectives, 1, "Objective", bg.name, "Point to pick")
            local strip = renderer.ribbon
            local left, bottom = strip.point[4], strip.point[5]
            assert(left > 0 and left + strip.width < w and bottom > 0 and bottom + strip.height < h)
            assert(bottom > renderer.y + renderer.radius or bottom + strip.height < renderer.y - renderer.radius)
            renderer:HideMenu()
        end
    end
    UIParent.GetWidth, UIParent.GetHeight = oldWidth, oldHeight
    options:FitToScreen()
    x, y = 400, 300
    addon.Config:Set("menuScale", 1.15)
end
practiceMenu.choices["Alterac Valley"]()
assert(options.preview.bg.name == "Alterac Valley" and #options.preview.wheel.items == 15)
assert(addon.MessagesPanel.samples[3]:GetText() == "Stormpike Aid Station 3")
clickOption("Controls")
clickOption("Test locally")
assert(addon.InputHandler.session.bg.name == "Alterac Valley")
assert(#addon.MenuRenderer.items == 15 and #chat == 0)
click("RightButton")
assert(not addon.InputHandler.session and #chat == 0)
assert(not options.frame:IsShown())
flushCallbacks()
assert(options.frame:IsShown() and options.activePage == "controls")
assert(options.practiceMap.name == "Alterac Valley" and options.testStatus:GetText() == "Test cancelled")
click("RightButton")

minimapButton.scripts.OnClick(minimapButton)
practiceMenu.choices["Arathi Basin"]()
clickOption("Test locally")
assert(not options.frame:IsShown() and addon.MenuRenderer.frame:IsShown())
assert(addon.InputHandler.session.preview == "local")
local preview = addon.MenuRenderer
assert(preview.hint:GetText() == "Local test")
assertLabelLines(preview.wedges[1], "Lumber", "Mill")
assertLabelLines(preview.wedges[4], "Gold", "Mine")
assert(preview.wedges[4].lines[1].fontSize > 14
    and preview.wedges[4].lines[1].fontPath == "Fonts/mock-condensed.ttf")
assertLabelLines(preview.wedges[5], "Stables")
assert(not preview.wedges[5].icon:IsShown() and preview.wedges[4].lines[1].fontFlags == "OUTLINE")
aim(4)
assert(preview.caption:GetText() == "Gold\nMine")
selectObjective(4)
assert(preview.caption:GetText() == "Gold\nMine")
aim(3)
assert(preview.detail:GetText() == "Gold Mine 3")
selectCount(3)
assert(printed[#printed]:match("Gold Mine 3$") and #chat == 0)
flushCallbacks()
addon.Config:Set("showObjectiveIcons", true)
clickOption("Test locally")
assert(preview.wedges[1].icon:IsShown() and preview.wedges[5].icon:IsShown())
assert(preview.wedges[1].icon.texture:match("/ObjectiveIcons%.tga$"))
assert(preview.wedges[1].icon.texCoords[1] ~= preview.wedges[5].icon.texCoords[1])
local millWedge = preview.wedges[1]
assert(millWedge.icon.mask == millWedge.mask and millWedge.mask.texture:match("/Wheel%.tga$"))
for i, coord in ipairs(millWedge.fill.texCoords) do
    assert(millWedge.mask.texCoords[i] == coord)
end
local _, _, millTop, millBottom = addon.Objectives:GetIconTexCoords("LumberMill")
assert(millWedge.icon.texCoords[3] > millTop and millWedge.icon.texCoords[4] < millBottom)
assert(millWedge.lines[1].fontFlags == "THICKOUTLINE" and millWedge.lines[1].textColor[2] < 0.5)
assert(addon.MenuRenderer.frame:GetAlpha() < 1 and addon.MenuRenderer.wedges[1].divider:IsShown())
addon.MenuRenderer.frame.scripts.OnUpdate(addon.MenuRenderer.frame, 0.085)
assert(addon.MenuRenderer.frame:GetAlpha() == 1)
click("RightButton")
assert(not addon.InputHandler.session and #chat == 0)
flushCallbacks()
assert(options.frame:IsShown())
click("RightButton")

addon.Config:Set("highContrast", true)
addon.Config:Set("highlightPreset", "ice")
addon.Config:Set("labelPreset", "ivory")
addon.Config:Set("countScale", 1.5)
addon.Config:Set("showCalloutPreview", false)
SlashCmdList.BATTLEGROUNDFOREVER("test local")
assert(preview.highContrast and millWedge.lines[1].textColor[2] > 0.9 and preview.color.b == 1)
selectObjective(1)
aim(4)
assert(preview.selectionArc[1]:IsShown() and not preview.detail:IsShown())
assert(preview.wedges[4].lines[1].fontSize >= 50)
click("RightButton")
addon.Config:Set("highContrast", false)
addon.Config:Set("highlightPreset", "profile")
addon.Config:Set("labelPreset", "crimson")
addon.Config:Set("countScale", 1)
addon.Config:Set("showCalloutPreview", true)
SlashCmdList.BATTLEGROUNDFOREVER("test local")
selectObjective(1)
aim(4)
press("LeftButton")
click("RightButton")
release("LeftButton")
assert(not addon.InputHandler.session and #chat == 0)
SlashCmdList.BATTLEGROUNDFOREVER("practice")
clickOption("Test locally")
selectObjective(1)
assertLabelLines(preview.wedges[4], "4")
assert(not preview.wedges[4].icon:IsShown())
assert(preview.wedges[4].lines[1].fontFlags == "THICKOUTLINE" and preview.wedges[4].lines[1].fontSize >= 35)
assert(preview.wedges[1].lines[1].textColor[2] > preview.wedges[5].lines[1].textColor[2])
aim(4)
assert(preview.detail:IsShown() and preview.detail:GetText() == "Lumber Mill 4")
assert(preview.hint:GetText() == "Click to preview")
selectCount(4)
assert(#chat == 0 and #drafts == 0 and printed[#printed]:match("Lumber Mill 4$"))
flushCallbacks()
assert(options.frame:IsShown() and options.activePage == "practice")
assert(options.testStatus:GetText() == "Local preview" and options.testMessage:GetText() == "Lumber Mill 4")
assert(addon.Comms.activity[1].kind == "local")
click("RightButton")
enter(529, nil, "pvp")

move(400, 300)
click("LeftButton")
assert(not addon.MenuRenderer.frame:IsShown())
click("MiddleButton")
assert(addon.MenuRenderer.frame:IsShown() and #chat == 0)
for _, name in ipairs(UISpecialFrames) do _G[name]:Hide() end

selectObjective(1)
release("LeftButton")
assert(#chat == 0 and addon.MenuRenderer.stage == 2)
aim(5)
assert(#chat == 0 and not addon.InputHandler.session.confirmIndex)
selectCount(5)
assert(chat[1][1] == "Lumber Mill 5+" and chat[1][2] == "INSTANCE_CHAT")
assert(sync[1][1]:match("^INC|1|Lumber Mill|5|") and addon.State:GetObjectiveState("Lumber Mill").inc == 5)
selectObjective(1)
selectCount(5)
assert(#chat == 1)
now = now + 2
screenScale = 0.72
selectObjective(1)
selectCount(1)
assert(chat[2][1] == "Lumber Mill 1")

locked = true
selectObjective(1)
selectCount(2)
assert(#chat == 2 and #drafts == 0 and printed[#printed]:match("blocked"))
addon.Config:Set("chatMode", "fallback")
selectObjective(1)
selectCount(2)
assert(#chat == 2 and drafts[1] == "/i Lumber Mill 2")
locked = false

local sendChat = C_ChatInfo.SendChatMessage
C_ChatInfo.SendChatMessage = function() error("send blocked") end
addon.Config:Set("chatMode", "instant")
assert(addon.Comms:SendChatReport("BS 3") == false and #drafts == 1)
C_ChatInfo.SendChatMessage = sendChat
addon.Config:Set("chatMode", "draft")
assert(addon.Comms:SendChatReport("BS 3") == false and drafts[2] == "/i BS 3")
addon.Config:Set("chatMode", "instant")

-- The confirmation click can hit a new sector before the next animation frame.
selectObjective(1)
local wheel = addon.MenuRenderer
local dx, dy = addon.Geometry:GetWedgePosition(3, 5, wheel.radius * 0.7)
x, y = wheel.x + dx, wheel.y + dy
click("LeftButton")
assert(table.remove(chat)[1] == "Lumber Mill 3")
assert(not addon.InputHandler.session)

-- The opening click opens the objective wheel. The configured count click sends.
move(400, 300)
press("MiddleButton")
assert(not addon.InputHandler.session)
release("MiddleButton")
aim(5)
now = now + 0.2
move(x, y)
assert(addon.InputHandler.session.objective.abbr == "Stables")
aim(3)
click("MiddleButton")
assert(#chat == 2 and addon.MenuRenderer.stage == 2)
click("LeftButton")
assert(table.remove(chat)[1] == "Stables 3")

-- Passing over an objective before reaching another resets the dwell timer.
move(400, 300)
click("MiddleButton")
aim(2)
now = now + 0.1
aim(3)
now = now + 0.1
move(x, y)
assert(not addon.InputHandler.session.objective)
now = now + 0.06
move(x, y)
assert(addon.InputHandler.session.objective.abbr == "Farm")
click("LeftButton") -- Cancel from the count wheel's center.
assert(not addon.InputHandler.session and #chat == 2)

selectObjective(1)
for _, name in ipairs(UISpecialFrames) do _G[name]:Hide() end
assert(not addon.InputHandler.session and #chat == 2)
selectObjective(1)
now = now + 7
move(x, y)
assert(not addon.InputHandler.session and #chat == 2)
selectObjective(1)
aim(1)
press("LeftButton")
move(800, 600)
release("LeftButton")
assert(not addon.InputHandler.session and #chat == 2)

selectObjective(1)
aim(1)
press("LeftButton")
aim(2)
release("LeftButton")
assert(not addon.InputHandler.session and #chat == 2)

move(2, 2)
click("MiddleButton")
assert(addon.InputHandler.session.needsCenter)
move(addon.MenuRenderer.x, addon.MenuRenderer.y)
aim(1)
now = now + 0.2
move(x, y)
assert(addon.MenuRenderer.stage == 2 and #chat == 2)
emit("PLAYER_LEAVING_WORLD")
assert(not addon.InputHandler.session and not addon.State:GetObjectiveState("Lumber Mill"))
release("LeftButton")

enter(30, nil, "pvp")
assert(#addon.Detector:GetCurrentObjectives() == 15)
move(400, 300)
click("MiddleButton")
assertLabelLines(wheel.wedges[7], "Dun", "Baldar", "North", "Bunker")
assert(wheel.wedges[15].icon:IsShown())
click("RightButton")
selectObjective(15)
selectCount(3)
assert(chat[3][1] == "Iceblood Tower 3")
emit("CHAT_MSG_ADDON", "BGDR", "INC|1|Icewing Bunker|2|Ally|1000", "INSTANCE_CHAT", "Ally")
assert(addon.State:GetObjectiveState("Icewing Bunker").inc == 2)
emit("CHAT_MSG_ADDON", "BGDR", "INC|1|LM|4|Ally|1000", "INSTANCE_CHAT", "Ally")
assert(addon.State:GetObjectiveState("LM") == nil)
enter(2997, nil, "pvp")
assert(addon.Detector:GetCurrentBG().name == "Darkspear Islands")
enter(9999, 2524, "pvp")
assert(addon.Detector:GetCurrentBG().name == "Darkspear Islands")
enter(9999, nil, "pvp")
click("MiddleButton")
assert(not addon.MenuRenderer.frame:IsShown() and #chat == 3)
enter(529, 1461, "arena")
assert(not addon.Detector:GetCurrentBG())

enter(529, nil, "pvp")
selectObjective(1)
editFocused = true
press("LeftButton")
move(x, y)
release("LeftButton")
assert(not addon.InputHandler.session and #chat == 3)
editFocused = false

SlashCmdList.BATTLEGROUNDFOREVER("messages")
local fields = addon.MessagesPanel.fields
local placeholder = addon.MessagesPanel.placeholders[1]
assert(placeholder:IsShown() and placeholder:GetText() == "{abbr} {count}")
fields[1].scripts.OnEnter(fields[1])
assert(GameTooltip:IsShown() and GameTooltip.lines[1] == "Lumber Mill 1")
fields[5].scripts.OnTabPressed()
assert(fields[1].focused and not placeholder:IsShown() and not GameTooltip:IsShown())
fields[1].scripts.OnEscapePressed(fields[1])
assert(not fields[1].focused and placeholder:IsShown())
fields[3]:SetText(string.rep("x", 236) .. "{abbr}")
fields[3].scripts.OnTextChanged(fields[3], true)
assert(addon.MessagesPanel.samples[3]:GetText():find("Too long"))
fields[3]:SetText("{abbr} incoming: {count}")
fields[3].scripts.OnTextChanged(fields[3], true)
assert(addon.MessagesPanel.samples[3]:GetText() == "Lumber Mill incoming: 3")
local mapMenu, objectiveMenu
for _, frame in ipairs(frames) do
    if frame.menuGenerator then
        frame:GenerateMenu()
        if frame.choices["All objectives"] then mapMenu = frame end
    end
end
mapMenu.choices["Arathi Basin"]()
for _, frame in ipairs(frames) do
    if frame.choices and frame.choices.Stables then objectiveMenu = frame end
end
objectiveMenu.choices.Stables()
assert(addon.MessagesPanel.placeholders[3]:GetText() == "{abbr} incoming: {count}")
fields[3]:SetText("{objective} needs help ({count})")
fields[3].scripts.OnTextChanged(fields[3], true)
assert(addon.MessagesPanel.samples[3]:GetText() == "Stables needs help (3)")
clickOption("Close")
selectObjective(1)
selectCount(3)
assert(chat[4][1] == "Lumber Mill incoming: 3")
selectObjective(5)
selectCount(3)
assert(chat[5][1] == "Stables needs help (3)")
assert(#drafts == 2)

fields[3]:SetText("")
fields[3].scripts.OnTextChanged(fields[3], true)
SlashCmdList.BATTLEGROUNDFOREVER("test")
selectObjective(5)
selectCount(3)
assert(printed[#printed]:match("Stables incoming: 3$") and #chat == 5)

addon.Config:Set("openButton", "Button4")
addon.Config:Set("confirmButton", "Button4")
addon.Config:Set("openButton", "RightButton")
addon.Config:Set("confirmButton", "RightButton")
assert(addon.Config:Get("openButton") == "Button4" and addon.Config:Get("confirmButton") == "Button4")
addon.Config:Set("objectiveHoverDelay", 0)
addon.Config:Set("countTimeout", 0)
move(400, 300)
click("MiddleButton")
assert(not addon.InputHandler.session)
click("Button4")
move(wheel.x, wheel.y + wheel.radius * 0.7)
assert(addon.MenuRenderer.stage == 2)
now = now + 31
move(x, y)
assert(addon.InputHandler.session)
aim(2)
click("LeftButton")
assert(addon.InputHandler.session and #chat == 5)
click("Button4")
assert(chat[6][1] == "Lumber Mill 2" and not addon.InputHandler.session)

addon.Config:Set("enabled", false)
click("Button4")
assert(not addon.MenuRenderer.frame:IsShown() and #chat == 6)
SlashCmdList.BATTLEGROUNDFOREVER("reset")
assert(addon.Config:Get("enabled") and addon.Config:Get("menuScale") == 1)
assert(addon.Config:Get("confirmButton") == "LeftButton" and addon.Config:Get("chatMode") == "instant")
assert(addon.Config:GetReportTemplate(nil, nil, 3) == "{abbr} {count}")

-- A SAY test uses the same configured message outside a battleground and lasts for one wheel.
enter()
assert(addon.Config:Get("previewOutput") == "local")
addon.Config:SetReportOverride(nil, nil, 5, "{objective} needs help ({count})")
local chatBefore, syncBefore = #chat, #sync
-- A slash-command test opens even while the chat edit box is losing focus.
editFocused = true
SlashCmdList.BATTLEGROUNDFOREVER("test say")
assert(#chat == chatBefore and addon.MenuRenderer.frame:IsShown())
assert(addon.MenuRenderer.hint:GetText() == "/say test")
move(x, y)
assert(addon.InputHandler.session and addon.InputHandler.session.waitForFocus)
editFocused = false
selectObjective(5)
assert(addon.MenuRenderer.hint:GetText() == "Click for /say")
assert(#chat == chatBefore)
selectCount(5)
assert(#chat == chatBefore + 1 and #sync == syncBefore)
assert(chat[#chat][1] == "[Test] Stables needs help (5+)" and chat[#chat][2] == "SAY")
click("MiddleButton")
assert(not addon.InputHandler.session)
assert(addon.Config:Get("previewOutput") == "local")

addon.Config:Set("previewOutput", "say")
SlashCmdList.BATTLEGROUNDFOREVER("test local")
selectObjective(5)
selectCount(2)
assert(#chat == chatBefore + 1 and printed[#printed]:match("Stables 2$"))

SlashCmdList.BATTLEGROUNDFOREVER("test")
selectObjective(5)
selectCount(2)
assert(#chat == chatBefore + 2 and chat[#chat][2] == "SAY")

locked = true
minimapButton.scripts.OnClick(minimapButton)
clickOption("Test via /say")
assert(addon.MenuRenderer.frame:IsShown() and addon.InputHandler.session.preview == "say")
selectObjective(5)
selectCount(2)
assert(#chat == chatBefore + 2 and #drafts == 2 and printed[#printed]:match("blocked the /say test"))
flushCallbacks()
assert(options.frame:IsShown() and options.testStatus:GetText() == "/say blocked")
assert(addon.Comms.activity[1].kind == "blocked")
click("RightButton")
locked = false

enter(529, nil, "pvp")
selectObjective(5)
selectCount(1)
assert(#chat == chatBefore + 3 and chat[#chat][1] == "Stables 1" and chat[#chat][2] == "INSTANCE_CHAT")

-- Execute the actual restricted snippets in a frame/binding mock. The simulated
-- native click records the macro that the WoW button would receive.
local bindings, macros = {}, {}
local combat, runningSnippet = false, false
local function snippet(frame, control, body, names, ...)
    if not body then return end
    assert(not body:find("[{}]") and not body:find("function", 1, true))
    local executable = assert(loadstring("return function(" .. names .. ") " .. body .. " end"))
    setfenv(executable, setmetatable({ self = frame, control = control }, { __index = _G }))
    local wasSecure = runningSnippet
    runningSnippet = true
    local first, second = executable()(...)
    runningSnippet = wasSecure
    return first, second
end
function InCombatLockdown() return combat end
function Region:SetAttribute(key, value)
    assert(not combat or runningSnippet)
    self.attributes = self.attributes or {}
    self.attributes[key] = value
end
function Region:GetAttribute(key) return self.attributes and self.attributes[key] end
function Region:SetFrameRef(key, frame)
    self.references = self.references or {}
    self.references[key] = frame
end
function Region:GetFrameRef(key) return self.references[key] end
function Region:RunAttribute(key, ...)
    return snippet(self, self, self:GetAttribute(key), "...", ...)
end
function Region:ClearBindings() bindings[self] = nil end
function Region:SetBindingClick(_, key, name)
    bindings[self] = bindings[self] or {}
    bindings[self][key] = _G[name]
end
function ClearOverrideBindings(frame)
    assert(not combat)
    frame:ClearBindings()
end
function SetOverrideBindingClick(frame, priority, key, name)
    assert(not combat)
    frame:SetBindingClick(priority, key, name)
end
function Region:SetWidth(value) self.width = value end
function Region:SetHeight(value) self.height = value end
function Region:SetSize(width, height) self.width, self.height = width, height end
function Region:SetPoint(_, relative, _, px, py)
    if relative == "$cursor" then self.cx, self.cy = x, y end
    if relative == "$screen" then self.cx, self.cy = 400, 300 end
end
function Region:GetCenter() return self.cx, self.cy end
function Region:SetAllPoints(parent) self.rectParent = parent or self.parent end
function Region:GetMousePosition()
    local frame = self.rectParent or self
    local dx, dy = (x - frame.cx) / frame.width + 0.5, (y - frame.cy) / frame.height + 0.5
    if dx >= 0 and dx <= 1 and dy >= 0 and dy <= 1 then return dx, dy end
end
function Region:RegisterAutoHide(delay) self.hideDelay = delay end
function Region:UnregisterAutoHide() self.hideDelay = nil end
function Region:CallMethod(name, ...) return self[name](self, ...) end
function Region:SetMouseMotionEnabled() end
function SecureHandlerSetFrameRef(frame, key, value) frame:SetFrameRef(key, value) end
function SecureHandlerWrapScript(frame, hook, control, pre, post)
    frame:SetScript(hook, function(_, button, down)
        local names = hook == "OnClick" and "button,down" or "..."
        local allow, result = snippet(frame, control, pre, names, button, down)
        if allow == false then return end
        if hook == "OnClick" and not down and frame:GetAttribute("*type*") == "macro" then
            macros[#macros + 1] = frame:GetAttribute("macrotext")
        end
        if result then snippet(frame, control, post, "message,button,down", result, button, down) end
    end)
end
local function openSecureWheel()
    move(400, 300)
    local secure = addon.SecureWheel
    assert(bindings[secure.opener].BUTTON3 == secure.opener)
    snippet(secure.opener, secure.opener, secure.opener:GetAttribute("_onclick"), "button", "LeftButton")
    flushCallbacks()
    assert(addon.MenuRenderer.secureLayout and addon.MenuRenderer.stage == 1)
    assert(bindings[secure.frame].BUTTON2 and bindings[secure.frame].ESCAPE)
    return secure
end
local function openSecureObjective(index)
    local secure = openSecureWheel()
    aim(index)
    local target = secure.targets[index]
    target.scripts.OnEnter(target)
    flushCallbacks()
    assert(addon.MenuRenderer.stage == 2 and addon.MenuRenderer.selected == nil)
    return secure.frame:GetFrameRef("counts")
end

addon.SecureWheel:Configure()
combat, locked = true, true
local chatExisting = #chat
local secure = openSecureWheel()
assertLabelLines(addon.MenuRenderer.wedges[4], "Gold", "Mine")
assert(not addon.MenuRenderer.wedges[4].icon:IsShown())
aim(4)
assert(addon.MenuRenderer.caption:GetText() == "Gold\nMine")
assert(secure.frame:GetAttribute("call-4-3") == "/i Gold Mine 3")
local externalCancel = bindings[secure.frame].BUTTON2
snippet(externalCancel, externalCancel, externalCancel:GetAttribute("_onclick"), "button", "RightButton")
assert(not secure:IsOpen() and not bindings[secure.frame] and not addon.MenuRenderer.frame:IsShown())
openSecureWheel()
snippet(secure.frame, secure.frame, secure.frame:GetAttribute("_onclick"), "button", "RightButton")
assert(not secure:IsOpen() and not bindings[secure.frame])
openSecureWheel()
local objectiveTarget = secure.targets[5]
snippet(objectiveTarget, objectiveTarget, objectiveTarget:GetAttribute("_onclick"), "button", "RightButton")
assert(not secure:IsOpen() and not bindings[secure.frame] and #macros == 0)

local countButton = openSecureObjective(5)
aim(3)
countButton.scripts.OnClick(countButton, "LeftButton", true)
countButton.scripts.OnClick(countButton, "RightButton", true)
countButton.scripts.OnClick(countButton, "LeftButton", false)
assert(not secure:IsOpen() and not bindings[secure.frame] and #macros == 0)

countButton = openSecureObjective(5)
assert(addon.MenuRenderer.title.text == "Enemies" and addon.MenuRenderer.caption.text == "Stables")
aim(3)
countButton.scripts.OnClick(countButton, "LeftButton", true)
assert(#macros == 0)
countButton.scripts.OnClick(countButton, "LeftButton", false)
assert(#macros == 1 and macros[1] == "/i Stables 3" and #chat == chatExisting)
assert(not addon.SecureWheel:IsOpen() and not addon.MenuRenderer.frame:IsShown())
assert(not bindings[addon.SecureWheel.frame])

countButton = openSecureObjective(5)
aim(3)
countButton.scripts.OnClick(countButton, "LeftButton", true)
aim(1)
countButton.scripts.OnClick(countButton, "LeftButton", false)
assert(#macros == 1 and not addon.SecureWheel:IsOpen())

local map = addon.Detector:GetCurrentBG()
addon.Config:SetReportOverride(map, map.objectives[5], 3, "{objective} needs help ({count})")
assert(addon.SecureWheel.pending)
countButton = openSecureObjective(5)
aim(3)
assert(addon.MenuRenderer.detail:GetText() == "Stables 3")
countButton.scripts.OnClick(countButton, "RightButton", true)
combat = false
emit("PLAYER_REGEN_ENABLED")
assert(not addon.SecureWheel.pending)
combat = true
countButton = openSecureObjective(5)
aim(3)
assert(addon.MenuRenderer.detail:GetText() == "Stables needs help (3)")
countButton.scripts.OnClick(countButton, "LeftButton", true)
countButton.scripts.OnClick(countButton, "LeftButton", false)
assert(#macros == 2 and macros[2] == "/i Stables needs help (3)")
assert(addon.Comms.activity[1].kind == "secure" and addon.Comms.activity[1].text == "Stables needs help (3)")

-- A newer count wheel can replace one whose visual update is still queued.
local function aimBeforeRedraw(index)
    x, y = 400, 300
    snippet(secure.opener, secure.opener, secure.opener:GetAttribute("_onclick"), "button", "LeftButton")
    local offsetX, offsetY = addon.Geometry:GetWedgePosition(index, #secure.bg.objectives, secure.radius * 0.7)
    x, y = x + offsetX, y + offsetY
    secure.targets[index].scripts.OnEnter(secure.targets[index])
    assert(secure.frame:GetAttribute("phase") == 2)
end
aimBeforeRedraw(1)
snippet(externalCancel, externalCancel, externalCancel:GetAttribute("_onclick"), "button", "RightButton")
aimBeforeRedraw(5)
flushCallbacks()
assert(addon.MenuRenderer.caption:GetText() == "Stables")
snippet(externalCancel, externalCancel, externalCancel:GetAttribute("_onclick"), "button", "RightButton")

combat, locked = false, false
enter(529, nil, "pvp")
emit("CHAT_MSG_ADDON", "BGDR", "INC|1|Lumber Mill|4|Ally|1000", "INSTANCE_CHAT", "Ally")
emit("CHAT_MSG_ADDON", "BGDR", "SAFE|1|Lumber Mill|Ally|999", "INSTANCE_CHAT", "Ally")
emit("CHAT_MSG_ADDON", "BGDR", "DEF|1|Lumber Mill|Ally|999", "INSTANCE_CHAT", "Ally")
local state = addon.State:GetObjectiveState("Lumber Mill")
assert(state.inc == 4 and not state.safe and not state.defender)
emit("CHAT_MSG_ADDON", "BGDR", "SAFE|1|Lumber Mill|Ally|1000", "INSTANCE_CHAT", "Ally")
assert(state.safe and state.inc == 0)

enter(30, nil, "pvp")
addon.Config:Set("menuPosition", 2)
combat = true
countButton = openSecureObjective(1)
assert(secure.frame:GetAttribute("needs-center"))
move(addon.MenuRenderer.x, addon.MenuRenderer.y + addon.MenuRenderer.radius * 0.7)
assert(not addon.MenuRenderer.selected)
countButton.scripts.OnClick(countButton, "LeftButton", true)
countButton.scripts.OnClick(countButton, "LeftButton", false)
assert(#macros == 2 and not secure:IsOpen())
countButton = openSecureObjective(1)
move(addon.MenuRenderer.x, addon.MenuRenderer.y)
secure.center.scripts.OnEnter(secure.center)
aim(3)
assert(not secure.frame:GetAttribute("needs-center"))
countButton.scripts.OnClick(countButton, "RightButton", true)
combat = false
addon.Config:Set("menuPosition", 1)

enter()
assert(not addon.SecureWheel:IsBound() and not bindings[addon.SecureWheel.opener])
local chatTotal = #chat
for _, bg in ipairs(addon.Objectives:GetBattlegrounds()) do
    SlashCmdList.BATTLEGROUNDFOREVER("test local " .. bg.name)
    assert(addon.InputHandler.session.bg == bg and addon.InputHandler.session.preview == "local")
    click("RightButton")
end
SlashCmdList.BATTLEGROUNDFOREVER("test say WSG")
assert(addon.InputHandler.session.bg.name == "Warsong Gulch" and addon.InputHandler.session.preview == "say")
click("RightButton")
SlashCmdList.BATTLEGROUNDFOREVER("test local unknown map")
assert(not addon.InputHandler.session and printed[#printed]:match("Unknown battleground") and #chat == chatTotal)

SlashCmdList.BATTLEGROUNDFOREVER("activity")
assert(options.frame:IsShown() and options.activePage == "activity")
assert(#addon.Comms.activity == addon.Comms.activityLimit)
addon.Comms:ClearActivity()
assert(#addon.Comms.activity == 0)
addon.Config:Set("returnAfterTest", false)
clickOption("Test locally")
click("RightButton")
flushCallbacks()
assert(not options.frame:IsShown() and not addon.InputHandler.session)
addon.Config:Set("returnAfterTest", true)
SlashCmdList.BATTLEGROUNDFOREVER("practice")
clickOption("Test locally")
for _, name in ipairs(UISpecialFrames) do _G[name]:Hide() end
flushCallbacks()
assert(options.frame:IsShown() and options.activePage == "practice")
clickOption("Test locally")
enter()
flushCallbacks()
assert(not options.frame:IsShown() and options.testReturn == nil)

-- A saved practice map cannot replace the active radial wheel's objectives.
practiceMenu.choices["Alterac Valley"]()
local warsong = addon.Objectives:GetForName("WSG")
enter(2106, 1461, "pvp") -- The active instance takes priority over an old UI map ID.
assert(addon.Detector:GetCurrentBG() == warsong and minimapButton:IsShown())
assert(not practiceMenu:IsShown() and options.lockedMap:GetText() == warsong.name)
openSecureWheel()
assert(addon.MenuRenderer.items == warsong.objectives)
snippet(externalCancel, externalCancel, externalCancel:GetAttribute("_onclick"), "button", "RightButton")
SlashCmdList.BATTLEGROUNDFOREVER("test local AV")
assert(addon.InputHandler.session.bg == warsong and addon.MenuRenderer.items == warsong.objectives)
selectObjective(3)
selectCount(2)
assert(#chat == chatTotal and addon.Comms.activity[1].text == "Midfield 2")

enter(9999, 1460, "pvp")
assert(addon.Detector:GetCurrentBG() == warsong)
enter()
assert(minimapButton:IsShown() and options.practiceMap.name == "Alterac Valley" and practiceMenu:IsShown())
minimapButton.scripts.OnClick(minimapButton)
clickOption("Test locally")
local practiceBG = addon.InputHandler.session.bg
assert(practiceBG.name == "Alterac Valley" and addon.InputHandler.session.preview == "local")
selectObjective(1)
selectCount(3)
assert(#chat == chatTotal and addon.Comms.activity[1].kind == "local")
assert(printed[#printed]:match("Stormpike Aid Station 3$"))

flushCallbacks()
assert(options.frame:IsShown())
clickOption("Test via /say")
assert(addon.InputHandler.session.preview == "say" and #chat == chatTotal)
selectObjective(1)
selectCount(3)
assert(#chat == chatTotal + 1 and chat[#chat][2] == "SAY")
assert(chat[#chat][1] == "[Test] Stormpike Aid Station 3")

stdout("BattlegroundForever smoke tests passed (" .. _VERSION .. ")")

