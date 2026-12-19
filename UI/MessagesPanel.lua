local _, addon = ...
local Theme, Config, Comms = addon.Theme, addon.Config, addon.Comms
local color = Theme.color
local Panel = {}
addon.MessagesPanel = Panel

function Panel:Initialize(page)
    local frame = CreateFrame("Frame", nil, page)
    frame:SetPoint("TOPLEFT", 0, -58)
    frame:SetSize(640, 358)
    Theme.Surface(frame, color.card, color.divider)

    local mapMenu = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
    mapMenu:SetPoint("TOPLEFT", 16, -13)
    mapMenu:SetWidth(240)
    mapMenu:SetDefaultText("All objectives")

    local objectiveMenu = CreateFrame("DropdownButton", nil, frame, "WowStyle1DropdownTemplate")
    objectiveMenu:SetPoint("LEFT", mapMenu, "RIGHT", 12, 0)
    objectiveMenu:SetWidth(356)
    objectiveMenu:SetDefaultText("Choose objective")
    objectiveMenu:Hide()
    objectiveMenu:SetupMenu(function(_, root)
        if not self.bg then return end
        for _, objective in ipairs(self.bg.objectives) do
            root:CreateRadio(objective.name, function() return self.objective == objective end, function()
                self.objective = objective
                self:RefreshFields()
            end)
        end
    end)
    self.example = Theme.Label(frame, "", 12, color.muted)
    self.example:SetPoint("LEFT", mapMenu, "RIGHT", 16, 0)
    Theme.Rule(frame, 16, 53, 608)

    self.fields, self.samples, self.placeholders = {}, {}, {}
    for index, count in ipairs(Comms.counts) do
        local row = 65 + (index - 1) * 51
        Theme.Label(frame, count.name, 13, color.text):SetPoint("TOPLEFT", 17, -row - 6)
        local edit = CreateFrame("EditBox", nil, frame)
        edit:SetSize(499, 25)
        edit:SetPoint("TOPLEFT", 125, -row)
        edit:SetFontObject(GameFontHighlight)
        edit:SetTextInsets(8, 8, 0, 0)
        edit:EnableMouse(true)
        edit:SetAutoFocus(false)
        edit:SetMaxLetters(240)
        local _, edge = Theme.Surface(edit, color.inset, color.border)
        local placeholder = Theme.Label(edit, "", 12, { 0.53, 0.62, 0.68, 1 })
        placeholder:SetPoint("LEFT", 8, 0)
        placeholder:SetWidth(480)
        placeholder:SetJustifyH("LEFT")
        placeholder:SetWordWrap(false)
        placeholder:SetMaxLines(1)
        self.placeholders[index] = placeholder
        edit:SetScript("OnEditFocusGained", function(field)
            Theme.HideTooltip(field)
            edge:SetColorTexture(unpack(color.accent))
            placeholder:Hide()
        end)
        edit:SetScript("OnEditFocusLost", function(field)
            edge:SetColorTexture(unpack(color.border))
            placeholder:SetShown(field:GetText() == "")
        end)
        edit:SetScript("OnEnterPressed", function(field) field:ClearFocus() end)
        edit:SetScript("OnEscapePressed", function(field) field:ClearFocus() end)
        edit:SetScript("OnTabPressed", function()
            local direction = IsShiftKeyDown() and -1 or 1
            self.fields[(index - 1 + direction) % #self.fields + 1]:SetFocus()
        end)
        edit:SetScript("OnHide", function(field) field:ClearFocus() end)
        edit:SetScript("OnTextChanged", function(field, userInput)
            placeholder:SetShown(not field:HasFocus() and field:GetText() == "")
            if userInput then Config:SetReportOverride(self.bg, self.objective, index, field:GetText()) end
        end)
        local sample = Theme.Label(frame, "", 12, color.muted)
        sample:SetPoint("TOPLEFT", 132, -row - 29)
        sample:SetWidth(486)
        sample:SetJustifyH("LEFT")
        sample:SetWordWrap(false)
        sample:SetMaxLines(1)
        edit:SetScript("OnEnter", function(field)
            if not field:HasFocus() then Theme.ShowTooltip(field, count.name, sample:GetText()) end
        end)
        edit:SetScript("OnLeave", Theme.HideTooltip)
        edit:HookScript("OnHide", Theme.HideTooltip)
        self.fields[index], self.samples[index] = edit, sample
    end
    Theme.Rule(frame, 16, 321, 608)
    Theme.Label(frame, "Tokens", 12, color.accent):SetPoint("TOPLEFT", 16, -332)
    Theme.Label(frame, "{objective}      {count}      {battleground}      {abbr}", 12, color.muted):SetPoint("TOPLEFT", 125, -332)

    local function selectMap(bg)
        self.bg = bg
        self.objective = bg and bg.objectives[1]
        objectiveMenu:SetShown(bg ~= nil)
        if bg then objectiveMenu:GenerateMenu() end
        self:RefreshFields()
    end
    mapMenu:SetupMenu(function(_, root)
        root:CreateRadio("All objectives", function() return self.bg == nil end, function() selectMap(nil) end)
        for _, bg in ipairs(addon.Objectives:GetBattlegrounds()) do
            root:CreateRadio(bg.name, function() return self.bg == bg end, function() selectMap(bg) end)
        end
    end)

    page:SetScript("OnShow", function() self:RefreshFields() end)
    addon:RegisterCallback("CONFIG_CHANGED", function(key)
        if key == nil then self:RefreshFields() end
    end)
    addon:RegisterCallback("REPORT_TEMPLATE_CHANGED", function() self:RefreshSamples() end)
    self:RefreshFields()
end

function Panel:RefreshFields()
    for index, field in ipairs(self.fields) do
        field:ClearFocus()
        field:SetText(Config:GetReportOverride(self.bg, self.objective, index) or "")
        field:SetCursorPosition(0)
        self.placeholders[index]:SetShown(field:GetText() == "")
    end
    self:RefreshSamples()
end

function Panel:RefreshSamples()
    local bg = self.bg or addon.InputHandler:GetPreviewMap(addon.SettingsPanel.practiceMap)
    local objective = self.objective or bg.objectives[1]
    self.example:SetShown(not self.bg)
    self.example:SetText("Example   /   " .. objective.name)
    for index, sample in ipairs(self.samples) do
        local template = Config:GetReportTemplate(self.bg, self.objective, index)
        self.placeholders[index]:SetText((template:gsub("|", "||")))
        local message = Comms:ExpandReportTemplate(template, bg, objective, index)
        local tooLong = #message > 240
        sample:SetText(tooLong and ("Too long  %d/240 bytes"):format(#message) or message:gsub("|", "||"))
        sample:SetTextColor(unpack(tooLong and color.warning or color.muted))
    end
end

function Panel:Open()
    addon.SettingsPanel:Open("messages")
end
