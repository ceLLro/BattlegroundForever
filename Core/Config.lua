-- BattlegroundForever account-wide settings
local _, addon = ...
local Config = {}
addon.Config = Config

Config.mouseButtons = {
    { "LeftButton", "Left-click" },
    { "MiddleButton", "Middle-click" },
    { "Button4", "Mouse button 4" },
    { "Button5", "Mouse button 5" },
}

Config.chatModes = {
    { "instant", "Send immediately" },
    { "fallback", "Send immediately or prepare a draft" },
    { "draft", "Prepare a draft" },
}

Config.previewOutputs = {
    { "local", "Local preview" },
    { "say", "Say to nearby players" },
}

Config.menuPositions = { { 1, "Near cursor" }, { 2, "Screen center" } }

Config.highlightPresets = {
    { "profile", "Profile default" },
    { "ember", "Ember", { r = 1, g = 0.42, b = 0.30, a = 0.85 } },
    { "gold", "Gold", { r = 0.98, g = 0.74, b = 0.32, a = 0.85 } },
    { "ice", "Ice blue", { r = 0.39, g = 0.73, b = 1, a = 0.85 } },
    { "violet", "Violet", { r = 0.73, g = 0.54, b = 0.98, a = 0.85 } },
}

Config.labelPresets = {
    { "crimson", "Crimson", { 1, 0.48, 0.46 } },
    { "ivory", "Ivory", { 1, 0.95, 0.86 } },
    { "gold", "Gold", { 1, 0.79, 0.43 } },
    { "ice", "Ice blue", { 0.61, 0.84, 1 } },
}

local choicesBySetting = {
    openButton = Config.mouseButtons,
    confirmButton = Config.mouseButtons,
    chatMode = Config.chatModes,
    previewOutput = Config.previewOutputs,
    menuPosition = Config.menuPositions,
    highlightPreset = Config.highlightPresets,
    labelPreset = Config.labelPresets,
}

local defaults = {
    enabled = true,
    debug = false,
    minimapMenu = true,
    minimapAngle = 145,
    openButton = "MiddleButton",
    confirmButton = "LeftButton",
    objectiveHoverDelay = 0.15,
    countTimeout = 6,
    chatMode = "instant",
    previewOutput = "local",
    reportMessages = {},
    menuScale = 1,
    menuPosition = 1, -- Cursor. 2 is screen center.
    deadzoneRadius = 40,
    animationSpeed = 1,
    highContrast = false,
    highlightPreset = "profile",
    labelPreset = "crimson",
    showObjectiveIcons = false,
    artworkDimming = 23,
    countScale = 1,
    showCalloutPreview = true,
    returnAfterTest = true,
    highlightColor = { r = 0.25, g = 0.85, b = 0.74, a = 0.85 },
    showSyncState = true,
    enableSync = true,
    broadcastReports = true,
    showTeammates = true,
    syncThrottle = 1,
    battlegrounds = {},
}

local limits = {
    minimapAngle = { 0, 360 },
    objectiveHoverDelay = { 0, 1 },
    countTimeout = { 0, 30 },
    menuScale = { 0.5, 2 },
    deadzoneRadius = { 25, 60 },
    animationSpeed = { 0.5, 2 },
    artworkDimming = { 0, 75 },
    countScale = { 0.75, 1.5 },
    syncThrottle = { 0.5, 5 },
}

local function findChoice(choices, value)
    for _, choice in ipairs(choices) do
        if choice[1] == value then return choice end
    end
    return false
end

local function clamp(value, range)
    return math.max(range[1], math.min(range[2], value))
end

local function normalizeProfile(profile)
    for key, default in pairs(defaults) do
        if type(profile[key]) ~= type(default) or profile[key] ~= profile[key] then
            profile[key] = type(default) == "table" and CopyTable(default) or default
        end
    end
    for key, range in pairs(limits) do
        profile[key] = clamp(profile[key], range)
    end
    for component, default in pairs(defaults.highlightColor) do
        local value = tonumber(profile.highlightColor[component]) or default
        profile.highlightColor[component] = math.max(0, math.min(1, value))
    end
    for key, choices in pairs(choicesBySetting) do
        if not findChoice(choices, profile[key]) then profile[key] = defaults[key] end
    end
end

local function migrateReportOverrides(reportMessages)
    for _, bg in ipairs(addon.Objectives:GetBattlegrounds()) do
        local prefix = bg.instanceID .. ":"
        for _, objective in ipairs(bg.objectives) do
            local previous = objective.legacyAbbr
            if previous and previous ~= objective.abbr then
                local oldKey, newKey = prefix .. previous, prefix .. objective.abbr
                local old, current = reportMessages[oldKey], reportMessages[newKey]
                if type(old) == "table" then
                    if type(current) == "table" then
                        for count, message in pairs(old) do
                            if current[count] == nil then current[count] = message end
                        end
                    else
                        reportMessages[newKey] = old
                    end
                    reportMessages[oldKey] = nil
                end
            end
        end
    end
end

function Config:Initialize()
    local db = BattlegroundForeverDB or BGDefenderRadialDB
    if type(db) ~= "table" then db = {} end
    if type(db.profile) ~= "table" then
        local character = (UnitName("player") or "") .. " - " .. (GetRealmName() or "")
        local profileName = type(db.profileKeys) == "table" and db.profileKeys[character] or "Default"
        local profile = type(db.profiles) == "table" and db.profiles[profileName]
        db.profile = type(profile) == "table" and CopyTable(profile) or {}
    end
    normalizeProfile(db.profile)
    migrateReportOverrides(db.profile.reportMessages)
    BattlegroundForeverDB = db
    BGDefenderRadialDB = nil
    self.db = db
end

function Config:Get(key)
    return self.db.profile[key]
end

function Config:GetDefault(key)
    return defaults[key]
end

function Config:GetRange(key)
    return unpack(limits[key])
end

function Config:Set(key, value)
    if defaults[key] == nil or type(value) ~= type(defaults[key]) or value ~= value then return end
    local choices = choicesBySetting[key]
    if choices and not findChoice(choices, value) then return end
    local range = limits[key]
    if range then value = clamp(value, range) end
    if self:Get(key) == value then return end
    self.db.profile[key] = value
    addon:FireCallback("CONFIG_CHANGED", key, value)
end

function Config:ResetWheelStyle()
    for _, key in ipairs({ "highlightPreset", "labelPreset", "countScale", "showObjectiveIcons", "artworkDimming", "highContrast" }) do
        self:Set(key, defaults[key])
    end
end

function Config:GetHighlightColor()
    return findChoice(self.highlightPresets, self:Get("highlightPreset"))[3] or self:Get("highlightColor")
end

function Config:GetLabelColor()
    return findChoice(self.labelPresets, self:Get("labelPreset"))[3]
end

local function messageScope(bg, objective)
    if bg and objective then return bg.instanceID .. ":" .. objective.abbr end
    return "defaults"
end

function Config:GetReportOverride(bg, objective, count)
    local messages = self:Get("reportMessages")[messageScope(bg, objective)]
    local value = type(messages) == "table" and messages[count]
    if type(value) == "string" and value ~= "" then return value end
end

function Config:GetReportTemplate(bg, objective, count)
    return self:GetReportOverride(bg, objective, count)
        or self:GetReportOverride(nil, nil, count) or "{abbr} {count}"
end

function Config:SetReportOverride(bg, objective, count, text)
    local scope = messageScope(bg, objective)
    local byScope = self:Get("reportMessages")
    local value = text:gsub("%c", " "):match("^%s*(.-)%s*$")
    local messages = byScope[scope]
    if type(messages) ~= "table" then
        if value == "" then return end
        messages = {}
        byScope[scope] = messages
    end
    value = value ~= "" and value or nil
    if messages[count] == value then return end
    messages[count] = value
    if not next(messages) then byScope[scope] = nil end
    addon:FireCallback("REPORT_TEMPLATE_CHANGED")
end

function Config:ResetDatabase()
    local profile = self.db.profile
    wipe(profile)
    normalizeProfile(profile)
    addon:FireCallback("CONFIG_CHANGED")
end
