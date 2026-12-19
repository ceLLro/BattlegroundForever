local _, addon = ...
local Input = {}
addon.InputHandler = Input

local function hasEditFocus()
    local focus = GetCurrentKeyBoardFocus and GetCurrentKeyBoardFocus()
    if focus and focus.HasFocus and focus:HasFocus() then return true end
    local chatBox = ChatFrameUtil and ChatFrameUtil.GetActiveWindow and ChatFrameUtil.GetActiveWindow()
    return chatBox and chatBox:HasFocus()
end

local function inputUnavailable()
    return hasEditFocus() or (GameMenuFrame and GameMenuFrame:IsShown())
        or (WorldMapFrame and WorldMapFrame:IsShown())
        or (addon.SettingsPanel.frame and addon.SettingsPanel.frame:IsShown())
end

function Input:Initialize()
    self.frame = CreateFrame("Frame")
    self.frame:SetScript("OnEvent", function(_, event, button)
        if button == "RightButton" then
            if event == "GLOBAL_MOUSE_DOWN" then self:Cancel() end
            return
        end
        if button ~= addon.Config:Get("openButton") then return end
        if event == "GLOBAL_MOUSE_DOWN" then
            self.openPressed = not self.session and not inputUnavailable()
        elseif self.openPressed then
            self.openPressed = false
            if not self.session and not inputUnavailable() then self:OpenObjectives() end
        end
    end)

    addon:RegisterCallback("BG_ENTERED", function(bg)
        if self.session and self.session.bg ~= bg then self:Cancel() end
        self:RefreshMouseEvents()
    end)
    addon:RegisterCallback("BG_LEFT", function(bg)
        if self.session and self.session.bg == bg then self:Cancel() end
        self:RefreshMouseEvents()
    end)
    addon:RegisterCallback("CONFIG_CHANGED", function(key)
        if key == "debug" then return end
        self.openPressed = false
        self:Cancel()
        self:RefreshMouseEvents()
    end)
end

function Input:RefreshMouseEvents()
    local canOpen = self.inWorld and addon.Config:Get("enabled") and addon.Detector:GetCurrentBG()
        and not addon.SecureWheel:IsBound()
    if canOpen or self.session then
        self.frame:RegisterEvent("GLOBAL_MOUSE_DOWN")
    else
        self.frame:UnregisterEvent("GLOBAL_MOUSE_DOWN")
    end
    if canOpen then
        self.frame:RegisterEvent("GLOBAL_MOUSE_UP")
    else
        self.openPressed = false
        self.frame:UnregisterEvent("GLOBAL_MOUSE_UP")
    end
end

function Input:OnEnteringWorld()
    self.inWorld = true
    self:RefreshMouseEvents()
end

function Input:OnLeavingWorld()
    self.inWorld = false
    self:Cancel()
    self:RefreshMouseEvents()
end

function Input:GetPreviewMap(battleground)
    return addon.Detector:GetCurrentBG() or battleground or addon.Objectives:GetForMap(1461)
end

function Input:StartPreview(output, battleground, onFinish)
    if not self.inWorld then return end
    if addon.SecureWheel:IsOpen() then
        addon:Print("Right-click or press Escape to close the battleground wheel before starting a test.")
        return
    end
    self:Cancel()
    output = output or addon.Config:Get("previewOutput")
    local bg = self:OpenObjectives(output, battleground, onFinish)
    if not bg then return end
    if battleground and battleground ~= bg then
        addon:Print("Testing " .. bg.name .. ", your current battleground.")
    end
    if output == "say" then
        addon:Print("/say test. Choose an objective and click a count to send one test message to nearby players.")
    else
        addon:Print("Local test. Choose an objective and click a count to preview the callout.")
    end
    return true
end

function Input:ShowWheel(items, stage, title, caption, hint, callouts)
    local renderer = addon.MenuRenderer
    renderer:ShowWheel(items, stage, title, caption, hint, nil, callouts)
    local index, outside = renderer:Sample(renderer:GetCursor())
    self.session.hint = hint
    self.session.needsCenter = index ~= nil or outside
    if self.session.needsCenter then renderer.hint:SetText("Aim from center") end
end

function Input:OpenObjectives(preview, battleground, onFinish)
    local bg = addon.Detector:CheckBattleground()
    if preview then bg = self:GetPreviewMap(battleground) end
    if not bg or (not preview and not addon.Config:Get("enabled")) then
        self:RefreshMouseEvents()
        return
    end

    self.session = { bg = bg, preview = preview, waitForFocus = preview and hasEditFocus(), onFinish = onFinish }
    local hint = preview == "say" and "/say test" or (preview == "local" and "Local test" or "Point to pick")
    self:ShowWheel(bg.objectives, 1, "Objective", bg.name, hint)
    self:RefreshMouseEvents()
    return bg
end

function Input:OnCountDown(button)
    local session = self.session
    if not session or not session.objective or button ~= addon.Config:Get("confirmButton")
        or session.confirmButton or inputUnavailable() then return end

    local renderer = addon.MenuRenderer
    session.confirmButton = button
    if not session.needsCenter then
        session.confirmIndex = renderer:Sample(renderer:GetCursor())
    end
end

function Input:Update()
    local session = self.session
    if not session then return end
    if session.waitForFocus then
        if hasEditFocus() then return end
        session.waitForFocus = nil
    end
    local now = GetTime()
    if inputUnavailable() or (IsMouselooking and IsMouselooking())
        or (session.expires and now >= session.expires)
        or (session.confirmButton and IsMouseButtonDown and not IsMouseButtonDown(session.confirmButton)) then
        self:Cancel()
        return
    end

    local renderer = addon.MenuRenderer
    local index, outside = renderer:Sample(renderer:GetCursor())
    if session.needsCenter then
        if not index and not outside then
            session.needsCenter = false
            renderer.hint:SetText(session.hint)
        end
        return
    end
    if outside then
        self:Cancel()
        return
    end

    renderer:Highlight(index)
    if session.objective then return end

    if index ~= session.hoverIndex then
        session.hoverIndex = index
        session.hoverSince = now
    end
    if index and now - session.hoverSince >= addon.Config:Get("objectiveHoverDelay") then
        local objective = session.bg.objectives[index]
        local timeout = addon.Config:Get("countTimeout")
        -- Re-anchor at the cursor so the count starts in its dead zone.
        session.objective = objective
        session.expires = timeout > 0 and now + timeout or nil
        local hint = session.preview == "local" and "Click to preview"
            or session.preview == "say" and "Click for /say"
            or addon.Config:Get("chatMode") == "draft" and "Click to draft" or "Click to send"
        self:ShowWheel(addon.Comms.counts, 2, "Enemies", objective.name, hint,
            addon.Comms:GetCallouts(session.bg, objective))
    end
end

function Input:OnCountUp(button)
    local session = self.session
    if not session or session.confirmButton ~= button then return end
    local renderer = addon.MenuRenderer
    local index = renderer:Sample(renderer:GetCursor())
    if not index or index ~= session.confirmIndex or inputUnavailable()
        or (session.expires and GetTime() >= session.expires) then
        self:Cancel()
        return
    end
    if not session.preview and addon.Detector:CheckBattleground() ~= session.bg then
        self:Cancel()
        return
    end

    self.session = nil
    renderer:HideMenu()
    if session.preview then
        local result = addon.Comms:FinishPreview(session.bg, session.objective, index, session.preview)
        if session.onFinish then session.onFinish(result) end
    else
        addon.Comms:SendIncReport(session.objective.abbr, index)
    end
end

function Input:OnMenuHidden()
    local session = self.session
    self.session = nil
    self:RefreshMouseEvents()
    if session and session.onFinish then
        session.onFinish({ kind = "cancelled", map = session.bg.name })
    end
end

function Input:Cancel()
    if not self.session then return end
    addon.MenuRenderer:HideMenu()
end
