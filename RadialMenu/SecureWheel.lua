local addonName, addon = ...
local Wheel = {}
addon.SecureWheel = Wheel

local Geometry = addon.Geometry
local mouseKeys = {
    LeftButton = "BUTTON1", MiddleButton = "BUTTON3",
    Button4 = "BUTTON4", Button5 = "BUTTON5",
}

-- Only Blizzard's secure handlers move the click targets or choose the preloaded macro.
-- The visual wheel is separate and can still animate and update labels in combat.
local INDEX_AT_CURSOR = [[
    local segments, deadzone = ...
    local x, y = self:GetMousePosition()
    if not x then return nil end
    x, y = x - 0.5, y - 0.5
    local distance = x * x + y * y
    if distance <= deadzone * deadzone or distance > 0.25 then return nil end
    local step = 2 * math.pi / segments
    local angle = (math.pi / 2 - math.atan2(y, x)) % (2 * math.pi)
    return math.floor((angle + step / 2) / step) % segments + 1
]]

local POSITION_WHEEL = [[
    local diameter = ...
    self:SetWidth(diameter)
    self:SetHeight(diameter)
    self:ClearAllPoints()
    if self:GetAttribute("cursor-position") then
        self:SetPoint("CENTER", "$cursor", "BOTTOMLEFT", 0, 0)
    else
        self:SetPoint("CENTER", "$screen", "CENTER", 0, 0)
    end
]]

local OPEN_COUNTS = [[
    local index = ...
    self:SetAttribute("objective", index)
    self:SetAttribute("pressed-count", nil)
    self:GetFrameRef("objectives"):Hide()
    self:RunAttribute("position-wheel", self:GetAttribute("count-size"))
    local x, y = self:GetMousePosition()
    local deadzone = self:GetAttribute("deadzone")
    local needsCenter = not x or (x - 0.5) ^ 2 + (y - 0.5) ^ 2 > deadzone ^ 2
    self:SetAttribute("needs-center", needsCenter and true or nil)
    self:GetFrameRef("counts"):Show()
    self:SetAttribute("phase", 2)
    self:RegisterAutoHide(0.1)
    self:CallMethod("DrawWheel")
]]

local OPEN_WHEEL = [[
    local wheel = self:GetFrameRef("wheel")
    if wheel:IsShown() then
        wheel:Hide()
        return
    end
    wheel:RunAttribute("position-wheel", wheel:GetAttribute("objective-size"))
    wheel:SetAttribute("phase", 1)
    wheel:GetFrameRef("objectives"):Show()
    wheel:GetFrameRef("counts"):Hide()
    wheel:SetBindingClick(true, "ESCAPE", wheel:GetAttribute("cancel-button"), "LeftButton")
    wheel:SetBindingClick(true, "BUTTON2", wheel:GetAttribute("cancel-button"), "RightButton")
    wheel:Show()
    wheel:RegisterAutoHide(0.1)
    wheel:CallMethod("DrawWheel")
]]

local AIM_OBJECTIVE = [[
    if control:GetAttribute("phase") ~= 1 then return end
    local index = self:GetAttribute("objective-index")
    if control:RunAttribute("index-at-cursor", control:GetAttribute("objective-count"),
        control:GetAttribute("deadzone")) ~= index then return end
    control:RunAttribute("open-counts", index)
]]

local CONFIRM_COUNT = [[
    if button == "RightButton" then
        control:Hide()
        return false
    end
    if control:GetAttribute("phase") ~= 2 or button ~= control:GetAttribute("confirm-button") then
        return false
    end
    local index
    if not control:GetAttribute("needs-center") then
        index = control:RunAttribute("index-at-cursor", 5, control:GetAttribute("deadzone"))
    end
    if down then
        control:SetAttribute("pressed-count", index)
        return false
    end
    local pressed = control:GetAttribute("pressed-count")
    local objective = control:GetAttribute("objective")
    local macro = index and index == pressed and control:GetAttribute("call-" .. objective .. "-" .. index)
    if not macro then
        control:Hide()
        if index and index == pressed then control:CallMethod("InvalidCallout") end
        return false
    end
    self:SetAttribute("macrotext", macro)
    return nil, index
]]

local FINISH_COUNT = [[
    local objective = control:GetAttribute("objective")
    self:SetAttribute("macrotext", nil)
    control:Hide()
    control:CallMethod("CalloutClicked", objective, message)
]]

local CLOSE_WHEEL = [[
    self:SetAttribute("phase", nil)
    self:SetAttribute("pressed-count", nil)
    self:ClearBindings()
    self:UnregisterAutoHide()
    self:CallMethod("CloseVisual")
]]

local CANCEL_ON_RIGHT = [[
    if button == "RightButton" then self:GetFrameRef("wheel"):Hide() end
]]

function Wheel:Create()
    if self.frame then return true end
    if not SecureHandlerWrapScript or not SecureHandlerSetFrameRef then return false end

    local frame = CreateFrame("Button", nil, UIParent, "SecureHandlerClickTemplate")
    frame:SetFrameStrata("FULLSCREEN_DIALOG")
    frame:SetFrameLevel(101)
    frame:SetClampedToScreen(true)
    frame:EnableMouse(true)
    frame:Hide()
    frame:RegisterForClicks("RightButtonDown")
    SecureHandlerSetFrameRef(frame, "wheel", frame)
    frame:SetAttribute("_onclick", CANCEL_ON_RIGHT)
    frame:SetAttribute("index-at-cursor", INDEX_AT_CURSOR)
    frame:SetAttribute("position-wheel", POSITION_WHEEL)
    frame:SetAttribute("open-counts", OPEN_COUNTS)
    frame.DrawWheel = function()
        if self.drawPending then return end
        self.drawPending = true
        C_Timer.After(0, function()
            self.drawPending = nil
            if not frame:IsShown() then return end
            -- The wheel may have advanced, closed, or reopened since this was queued.
            local stage = frame:GetAttribute("phase")
            if stage == 1 or stage == 2 then self:Draw(stage, frame:GetAttribute("objective")) end
        end)
    end
    frame.CloseVisual = function() self:CloseVisual() end
    frame.InvalidCallout = function()
        addon:Print("Shorten this callout in /bgf messages. Callouts can use up to 240 bytes.")
    end
    frame.CalloutClicked = function(_, index, count)
        if self.bg and self.bg == addon.Detector:GetCurrentBG() then
            local objective = self.bg.objectives[index]
            local text = self.callouts[index][count]
            addon.Comms:RecordIncReport(objective.abbr, count, text, true)
        end
    end
    self.frame = frame

    local opener = CreateFrame("Button", addonName .. "OpenWheel", UIParent, "SecureHandlerClickTemplate")
    opener:RegisterForClicks("AnyUp")
    SecureHandlerSetFrameRef(opener, "wheel", frame)
    opener:SetAttribute("_onclick", OPEN_WHEEL)
    self.opener = opener

    local cancel = CreateFrame("Button", addonName .. "CancelWheel", UIParent, "SecureHandlerClickTemplate")
    cancel:RegisterForClicks("AnyUp")
    SecureHandlerSetFrameRef(cancel, "wheel", frame)
    cancel:SetAttribute("_onclick", [[ self:GetFrameRef("wheel"):Hide() ]])
    frame:SetAttribute("cancel-button", cancel:GetName())

    local objectives = CreateFrame("Frame", nil, frame, "SecureHandlerBaseTemplate")
    objectives:SetAllPoints()
    SecureHandlerSetFrameRef(frame, "objectives", objectives)
    self.targets = {}
    for index = 1, Geometry.MAX_SEGMENTS do
        local target = CreateFrame("Button", nil, objectives, "SecureHandlerClickTemplate")
        target:EnableMouse(true)
        target:RegisterForClicks("RightButtonDown")
        SecureHandlerSetFrameRef(target, "wheel", frame)
        target:SetAttribute("_onclick", CANCEL_ON_RIGHT)
        target:SetAttribute("objective-index", index)
        SecureHandlerWrapScript(target, "OnEnter", frame, AIM_OBJECTIVE)
        self.targets[index] = target
    end

    local counts = CreateFrame("Button", nil, frame, "SecureActionButtonTemplate")
    counts:SetAllPoints()
    counts:RegisterForClicks("AnyUp", "AnyDown")
    counts:SetAttribute("useOnKeyDown", false)
    counts:SetAttribute("*type*", "macro")
    SecureHandlerSetFrameRef(frame, "counts", counts)
    SecureHandlerWrapScript(counts, "OnClick", frame, CONFIRM_COUNT, FINISH_COUNT)

    local center = CreateFrame("Frame", nil, counts, "SecureHandlerBaseTemplate")
    center:SetPoint("CENTER")
    center:SetMouseMotionEnabled(true)
    SecureHandlerWrapScript(center, "OnEnter", frame, [[ control:SetAttribute("needs-center", nil) ]])
    self.center = center
    SecureHandlerWrapScript(frame, "OnHide", frame, CLOSE_WHEEL)
    return true
end

function Wheel:Initialize()
    for _, event in ipairs({ "BG_ENTERED", "BG_LEFT", "REPORT_TEMPLATE_CHANGED" }) do
        addon:RegisterCallback(event, function() self:Configure() end)
    end
    addon:RegisterCallback("CONFIG_CHANGED", function(key)
        if key == nil or key == "enabled" or key == "chatMode" or key == "openButton"
            or key == "confirmButton" or key == "menuScale" or key == "menuPosition" or key == "deadzoneRadius" then
            self:Configure()
        end
    end)
end

function Wheel:Configure()
    if InCombatLockdown and InCombatLockdown() then
        self.pending = true
        return
    end
    self.pending = nil
    if self.frame then
        self.frame:Hide()
        ClearOverrideBindings(self.frame)
        ClearOverrideBindings(self.opener)
        self:CloseVisual()
        self.bg = nil
        self.callouts = nil
    end

    local config = addon.Config
    local bg = addon.Detector:GetCurrentBG()
    if bg and config:Get("enabled") and config:Get("chatMode") ~= "draft" and self:Create() then
        local frame = self.frame
        local count = #bg.objectives
        local radius = Geometry:GetRadius(count, config:Get("menuScale"), true)
        local countRadius = Geometry:GetRadius(#addon.Comms.counts, config:Get("menuScale"))
        local size = math.min(radius * 0.5, radius * 0.9 * math.sin(math.pi / count))
        local deadzone = config:Get("deadzoneRadius") / 120
        local slash = SLASH_INSTANCE_CHAT1
        slash = type(slash) == "string" and slash:match("^/%S+$") or "/i"

        frame:SetAttribute("objective-count", count)
        frame:SetAttribute("objective-size", radius * 2)
        frame:SetAttribute("count-size", countRadius * 2)
        frame:SetAttribute("cursor-position", config:Get("menuPosition") == 1)
        frame:SetAttribute("deadzone", deadzone / 2)
        frame:SetAttribute("confirm-button", config:Get("confirmButton"))
        local centerSize = countRadius * deadzone * math.sqrt(2)
        self.center:SetSize(centerSize, centerSize)

        local callouts = {}
        for index, target in ipairs(self.targets) do
            target:SetShown(index <= count)
            if index <= count then
                local x, y = Geometry:GetWedgePosition(index, count, radius * 0.7)
                target:ClearAllPoints()
                target:SetPoint("CENTER", frame, "CENTER", x, y)
                target:SetSize(size, size)
                callouts[index] = addon.Comms:GetCallouts(bg, bg.objectives[index])
                for enemyCount, text in ipairs(callouts[index]) do
                    local macro = #text <= 240 and not text:find("%c") and (slash .. " " .. text) or nil
                    frame:SetAttribute("call-" .. index .. "-" .. enemyCount, macro)
                end
            end
        end

        self.bg = bg
        self.callouts = callouts
        self.radius = radius
        self.countRadius = countRadius
        self.deadzone = deadzone
        SetOverrideBindingClick(self.opener, false, mouseKeys[config:Get("openButton")], self.opener:GetName())
    end
    addon.InputHandler:RefreshMouseEvents()
end

function Wheel:IsBound()
    return self.bg ~= nil
end

function Wheel:IsOpen()
    return self.frame and self.frame:IsShown()
end

function Wheel:Draw(stage, index)
    addon.InputHandler:Cancel()
    local x, y = self.frame:GetCenter()
    if not self.bg or not x or not y then return end
    local renderer = addon.MenuRenderer
    if stage == 1 then
        renderer:ShowWheel(self.bg.objectives, 1, "Objective", self.bg.name, "Point to pick",
            { x = x, y = y, radius = self.radius, deadzone = self.deadzone })
    else
        local objective = self.bg.objectives[index]
        renderer:ShowWheel(addon.Comms.counts, 2, "Enemies", objective.name, "Click to send",
            { x = x, y = y, radius = self.countRadius, deadzone = self.deadzone }, self.callouts[index])
    end
end

function Wheel:UpdateVisual()
    local renderer = addon.MenuRenderer
    if renderer.stage == 2 then
        local needsCenter = self.frame:GetAttribute("needs-center")
        renderer.hint:SetText(needsCenter and "Aim from center" or "Click to send")
        renderer:Highlight(not needsCenter and renderer:Sample(renderer:GetCursor()) or nil)
    else
        renderer:Highlight(renderer:Sample(renderer:GetCursor()))
    end
end

function Wheel:CloseVisual()
    local renderer = addon.MenuRenderer
    if renderer.secureLayout then renderer:HideMenu() end
end
