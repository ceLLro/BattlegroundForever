-- Public reports and optional addon-to-addon messages use separate client APIs.
local _, addon = ...
local Comms = { activity = {}, activityLimit = 7 }
addon.Comms = Comms

local Protocol = addon.Protocol

Comms.counts = {
    { abbr = "1", name = "1 enemy" },
    { abbr = "2", name = "2 enemies" },
    { abbr = "3", name = "3 enemies" },
    { abbr = "4", name = "4 enemies" },
    { abbr = "5+", name = "5+ enemies" },
}

function Comms:Initialize()
    if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then
        self.syncRegistered = C_ChatInfo.RegisterAddonMessagePrefix(Protocol.PREFIX)
    end
    addon:RegisterCallback("BG_LEFT", function() self.lastReport = nil end)
end

local function trySendChat(message, channel)
    local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
    local locked = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
        and C_ChatInfo.InChatMessagingLockdown()
    if not send or locked then return false end

    local ok, result = pcall(send, message, channel)
    return ok and result ~= false
end

local function validateCallout(message)
    if #message <= 240 then return true end
    addon:Print("Callouts can use up to 240 bytes. Shorten this message in /bgf messages.")
    return false
end

function Comms:SendChatReport(message)
    if not addon.Config:Get("enabled") or not addon.Events:IsInBattleground() then return end

    local modernChannel = (C_ChatInfo and C_ChatInfo.SendChatMessage) or LE_PARTY_CATEGORY_INSTANCE
    local channel = modernChannel and "INSTANCE_CHAT" or "BATTLEGROUND"
    local mode = addon.Config:Get("chatMode")
    if mode ~= "draft" and trySendChat(message, channel) then return true end

    if mode == "instant" then
        addon:Print("WoW blocked this battleground callout: " .. message)
        return false
    end

    local openChat = (ChatFrameUtil and ChatFrameUtil.OpenChat) or ChatFrame_OpenChat
    local command = modernChannel and (SLASH_INSTANCE_CHAT1 or "/i") or (SLASH_BATTLEGROUND1 or "/bg")
    if openChat and pcall(openChat, command .. " " .. message, DEFAULT_CHAT_FRAME) then
        addon:Print("Press Enter to send " .. message .. " to your battleground.")
    else
        addon:Print("Enter " .. command .. " " .. message .. " in battleground chat.")
    end
    return false
end

function Comms:FinishPreview(bg, objective, count, output)
    local message = self:FormatIncReport(bg, objective, count)
    local status = "local"
    if output == "say" then
        if not validateCallout(message) then
            status = "tooLong"
        else
            message = "[Test] " .. message
            if trySendChat(message, "SAY") then
                status = "say"
            else
                status = "blocked"
                addon:Print("WoW blocked the /say test: " .. message)
            end
        end
    else
        addon:Print("Preview: " .. message)
    end
    return self:RecordActivity(status, bg, message)
end

function Comms:RecordActivity(kind, bg, text)
    local entry = { kind = kind, map = bg and bg.name, text = text }
    table.insert(self.activity, 1, entry)
    if #self.activity > self.activityLimit then table.remove(self.activity) end
    addon:FireCallback("CALLOUT_ACTIVITY_CHANGED")
    return entry
end

function Comms:ClearActivity()
    wipe(self.activity)
    addon:FireCallback("CALLOUT_ACTIVITY_CHANGED")
end

function Comms:CanSync()
    return self.syncRegistered and addon.Config:Get("enabled") and addon.Config:Get("enableSync")
        and addon.Detector:GetCurrentBG() and addon.Events:IsInBattleground()
end

function Comms:SendAddonMessage(message)
    if not self:CanSync() or not addon.Config:Get("broadcastReports") then return end
    if not C_ChatInfo.SendAddonMessage or #message > 255 then return end
    if C_ChatInfo.AreOutgoingAddonChatMessagesRestricted and C_ChatInfo.AreOutgoingAddonChatMessagesRestricted() then
        return
    end
    pcall(C_ChatInfo.SendAddonMessage, Protocol.PREFIX, message, "INSTANCE_CHAT")
end

function Comms:ExpandReportTemplate(template, bg, objective, count)
    local fields = {
        abbr = objective.abbr,
        objective = objective.name,
        battleground = bg.name,
        count = self.counts[count].abbr,
    }
    return (template:gsub("{(%a+)}", fields))
end

function Comms:FormatIncReport(bg, objective, count)
    return self:ExpandReportTemplate(addon.Config:GetReportTemplate(bg, objective, count), bg, objective, count)
end

function Comms:GetCallouts(bg, objective)
    local callouts = {}
    for index = 1, #self.counts do
        callouts[index] = self:FormatIncReport(bg, objective, index)
    end
    return callouts
end

function Comms:RecordIncReport(abbreviation, count, message, secureClick)
    self.lastReport = { message = message, time = GetTime() }
    self:RecordActivity(secureClick and "secure" or "live", addon.Detector:GetCurrentBG(), message)
    addon.State:UpdateLocalInc(abbreviation, count)
    local player = UnitName("player")
    if self:CanSync() and player and not (issecretvalue and issecretvalue(player)) then
        self:SendAddonMessage(Protocol:EncodeInc(abbreviation, count, player))
    end
end

function Comms:SendIncReport(abbreviation, count)
    local bg = addon.Detector:GetCurrentBG()
    local objective = addon.Detector:GetObjectiveByAbbr(abbreviation)
    if not bg or not objective then return end
    count = count == "5+" and 5 or tonumber(count)
    if not count or count < 1 or count % 1 ~= 0 then return end
    count = math.min(count, 5)

    local message = self:FormatIncReport(bg, objective, count)
    if not validateCallout(message) then return end
    local now = GetTime()
    if self.lastReport and self.lastReport.message == message and now - self.lastReport.time < 1.5 then
        return
    end
    if self:SendChatReport(message) then
        self:RecordIncReport(abbreviation, count, message)
    end
end

function Comms:OnAddonMessage(prefix, message, channel, sender)
    if not self:CanSync() then return end
    if issecretvalue and (issecretvalue(prefix) or issecretvalue(message)
        or issecretvalue(channel) or issecretvalue(sender)) then return end
    if prefix ~= Protocol.PREFIX or channel ~= "INSTANCE_CHAT" or not sender then return end
    local player = UnitName("player")
    if not (issecretvalue and issecretvalue(player)) and sender == player then return end

    local data = Protocol:Decode(message)
    local now = GetServerTime()
    if not data or data.version ~= Protocol.VERSION or not data.timestamp
        or data.timestamp > now or data.timestamp < now - 300 then return end
    local types = Protocol.MSG
    local abbreviation = data.abbreviation
    local state = addon.State
    if data.type == types.REQUEST then
        addon.Broadcaster:SendState()
    elseif data.type == types.STATE or data.type == types.HEARTBEAT then
        state:MergeRemoteStates(data.states, sender)
    elseif abbreviation and addon.Detector:GetObjectiveByAbbr(abbreviation) then
        if data.type == types.INC and data.count and data.count >= 1 and data.count <= 5 and data.count % 1 == 0 then
            state:UpdateInc(abbreviation, data.count, sender, data.timestamp)
        elseif data.type == types.DEFEND then
            state:UpdateDefend(abbreviation, sender, data.timestamp)
        elseif data.type == types.SAFE then
            state:UpdateSafe(abbreviation, sender, data.timestamp)
        end
    end
end
