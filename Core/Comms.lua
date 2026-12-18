-- BGDefenderRadial Communications
-- Handles INSTANCE_CHAT messages and addon sync protocol

local addonName, addon = ...
local Comms = {}
addon.Comms = Comms

local PREFIX = "BGDR"
local PROTOCOL_VERSION = 1

-- Message types
Comms.MSG_TYPES = {
    INC = "INC",           -- Incoming enemies
    DEFEND = "DEF",        -- Defending objective
    SAFE = "SAFE",         -- Objective safe
    REQUEST_STATE = "REQ", -- Request full state
    FULL_STATE = "STATE",  -- Full state dump
    HEARTBEAT = "HB",      -- Periodic heartbeat
    FLAG = "FLAG",         -- Flag carrier (WSG/EotS)
    ORB = "ORB",           -- Orb carrier (IoC/SotA)
}

function Comms:Initialize()
    addon:Debug("Comms: Initializing")
    
    -- Register addon message prefix
    local success = C_ChatInfo.RegisterAddonMessagePrefix(PREFIX)
    if not success then
        addon:Print("|cffff0000Failed to register addon prefix:|r " .. PREFIX)
    else
        addon:Debug("Comms: Registered prefix " .. PREFIX)
    end
    
    -- Hook CHAT_MSG_ADDON (also handled in Events)
    -- We process it here for sync messages
    addon:RegisterCallback("ADDON_MESSAGE_RECEIVED", function(message, sender)
        self:ProcessSyncMessage(message, sender)
    end)
    
    -- Heartbeat timer
    self.heartbeatTimer = nil
    self:StartHeartbeat()
    
    addon:Debug("Comms: Initialized")
end

function Comms:StartHeartbeat()
    if self.heartbeatTimer then
        self:StopHeartbeat()
    end
    
    self.heartbeatTimer = C_Timer.NewTicker(30, function()
        self:SendHeartbeat()
    end)
end

function Comms:StopHeartbeat()
    if self.heartbeatTimer then
        self.heartbeatTimer:Cancel()
        self.heartbeatTimer = nil
    end
end

-- Send a report to INSTANCE_CHAT (for all players)
function Comms:SendChatReport(message)
    if not addon.Config:Get("enabled") then return end
    
    SendChatMessage(message, "INSTANCE_CHAT")
end

-- Send addon sync message
function Comms:SendAddonMessage(message)
    if not addon.Config:Get("enableSync") then return end
    if not addon.Config:Get("broadcastReports") then return end
    
    C_ChatInfo.SendAddonMessage(PREFIX, message, "INSTANCE_CHAT")
end

-- Format and send INC report
function Comms:SendIncReport(abbreviation, count)
    local countStr = (count == "5+" or count >= 5) and "5+" or tostring(count)
    local message = string.format("INC %s %s", abbreviation, countStr)
    
    -- Send to battleground chat
    self:SendChatReport(message)
    
    -- Send to addon users
    local encoded = self:EncodeInc(abbreviation, count)
    self:SendAddonMessage(encoded)
    
    addon:Debug("Sent INC report: " .. message)
    
    -- Update local state
    if addon.State then
        addon.State:UpdateLocalInc(abbreviation, count)
    end
end

-- Send DEFEND report
function Comms:SendDefendReport(abbreviation)
    local message = string.format("DEF %s", abbreviation)
    self:SendChatReport(message)
    
    local encoded = self:EncodeDefend(abbreviation)
    self:SendAddonMessage(encoded)
    
    if addon.State then
        addon.State:UpdateLocalDefend(abbreviation)
    end
end

-- Send SAFE report
function Comms:SendSafeReport(abbreviation)
    local message = string.format("SAFE %s", abbreviation)
    self:SendChatReport(message)
    
    local encoded = self:EncodeSafe(abbreviation)
    self:SendAddonMessage(encoded)
    
    if addon.State then
        addon.State:UpdateLocalSafe(abbreviation)
    end
end

-- Encode functions
function Comms:EncodeInc(abbreviation, count)
    local countNum = (count == "5+" or count >= 5) and 5 or tonumber(count) or 1
    return string.format("%s|%d|%s|%d|%s|%d",
        Comms.MSG_TYPES.INC,
        PROTOCOL_VERSION,
        abbreviation,
        countNum,
        UnitName("player"),
        GetServerTime()
    )
end

function Comms:EncodeDefend(abbreviation)
    return string.format("%s|%d|%s|%s|%d",
        Comms.MSG_TYPES.DEFEND,
        PROTOCOL_VERSION,
        abbreviation,
        UnitName("player"),
        GetServerTime()
    )
end

function Comms:EncodeSafe(abbreviation)
    return string.format("%s|%d|%s|%s|%d",
        Comms.MSG_TYPES.SAFE,
        PROTOCOL_VERSION,
        abbreviation,
        UnitName("player"),
        GetServerTime()
    )
end

function Comms:EncodeHeartbeat()
    local playerName = UnitName("player")
    local states = {}
    
    if addon.State then
        states = addon.State:GetAllStates()
    end
    
    -- Serialize states
    local stateData = {}
    for abbr, data in pairs(states) do
        if data.inc or data.defender or data.safe then
            table.insert(stateData, string.format("%s:%d:%s:%s",
                abbr,
                data.inc or 0,
                data.defender or "",
                data.safe and "1" or "0"
            ))
        end
    end
    
    return string.format("%s|%d|%s|%s|%d",
        Comms.MSG_TYPES.HEARTBEAT,
        PROTOCOL_VERSION,
        playerName,
        table.concat(stateData, ";"),
        GetServerTime()
    )
end

function Comms:SendHeartbeat()
    if not addon.Events:IsInBattleground() then return end
    
    local encoded = self:EncodeHeartbeat()
    self:SendAddonMessage(encoded)
end

-- Request full state from team
function Comms:RequestFullState()
    local encoded = string.format("%s|%d|%s|%d",
        Comms.MSG_TYPES.REQUEST_STATE,
        PROTOCOL_VERSION,
        UnitName("player"),
        GetServerTime()
    )
    self:SendAddonMessage(encoded)
end

-- Send full state to requester
function Comms:SendFullState(target)
    if not addon.State then return end
    
    local states = addon.State:GetAllStates()
    local stateData = {}
    
    for abbr, data in pairs(states) do
        if data.inc or data.defender or data.safe then
            table.insert(stateData, string.format("%s:%d:%s:%s:%d",
                abbr,
                data.inc or 0,
                data.defender or "",
                data.safe and "1" or "0",
                data.updated or 0
            ))
        end
    end
    
    local encoded = string.format("%s|%d|%s|%s|%d",
        Comms.MSG_TYPES.FULL_STATE,
        PROTOCOL_VERSION,
        UnitName("player"),
        table.concat(stateData, ";"),
        GetServerTime()
    )
    
    if target then
        C_ChatInfo.SendAddonMessage(PREFIX, encoded, "WHISPER", target)
    else
        self:SendAddonMessage(encoded)
    end
end

-- Process incoming sync message
function Comms:ProcessSyncMessage(message, sender)
    if sender == UnitName("player") then return end -- Ignore own messages
    
    local parts = {strsplit("|", message)}
    local msgType = parts[1]
    local version = tonumber(parts[2]) or 0
    
    if version > PROTOCOL_VERSION then
        addon:Debug("Received newer protocol version: " .. version)
    end
    
    addon:Debug("Received sync: " .. msgType .. " from " .. sender)
    
    if msgType == Comms.MSG_TYPES.INC then
        -- INC|version|abbr|count|sender|timestamp
        local abbr = parts[3]
        local count = tonumber(parts[4])
        local msgSender = parts[5]
        local timestamp = tonumber(parts[6])
        self:HandleInc(abbr, count, msgSender, timestamp)
        
    elseif msgType == Comms.MSG_TYPES.DEFEND then
        -- DEFEND|version|abbr|sender|timestamp
        local abbr = parts[3]
        local msgSender = parts[4]
        local timestamp = tonumber(parts[5])
        self:HandleDefend(abbr, msgSender, timestamp)
        
    elseif msgType == Comms.MSG_TYPES.SAFE then
        -- SAFE|version|abbr|sender|timestamp
        local abbr = parts[3]
        local msgSender = parts[4]
        local timestamp = tonumber(parts[5])
        self:HandleSafe(abbr, msgSender, timestamp)
        
    elseif msgType == Comms.MSG_TYPES.REQUEST_STATE then
        -- REQ|version|sender|timestamp
        local msgSender = parts[3]
        self:SendFullState(msgSender)
        
    elseif msgType == Comms.MSG_TYPES.FULL_STATE then
        -- STATE|version|sender|data|timestamp
        local msgSender = parts[3]
        local data = parts[4]
        self:HandleFullState(data, msgSender)
        
    elseif msgType == Comms.MSG_TYPES.HEARTBEAT then
        -- HB|version|sender|data|timestamp
        local msgSender = parts[3]
        local data = parts[4]
        self:HandleHeartbeat(data, msgSender)
    end
end

-- Handlers
function Comms:HandleInc(abbr, count, sender, timestamp)
    if addon.State then
        addon.State:UpdateInc(abbr, count, sender, timestamp)
    end
    addon:FireCallback("SYNC_INC_RECEIVED", abbr, count, sender, timestamp)
end

function Comms:HandleDefend(abbr, sender, timestamp)
    if addon.State then
        addon.State:UpdateDefend(abbr, sender, timestamp)
    end
    addon:FireCallback("SYNC_DEFEND_RECEIVED", abbr, sender, timestamp)
end

function Comms:HandleSafe(abbr, sender, timestamp)
    if addon.State then
        addon.State:UpdateSafe(abbr, sender, timestamp)
    end
    addon:FireCallback("SYNC_SAFE_RECEIVED", abbr, sender, timestamp)
end

function Comms:HandleFullState(data, sender)
    if not data or data == "" then return end
    
    local entries = {strsplit(";", data)}
    for _, entry in ipairs(entries) do
        local parts = {strsplit(":", entry)}
        if #parts >= 5 then
            local abbr = parts[1]
            local inc = tonumber(parts[2])
            local defender = parts[3]
            local safe = parts[4] == "1"
            local updated = tonumber(parts[5])
            
            if addon.State then
                if inc > 0 then
                    addon.State:UpdateInc(abbr, inc, sender, updated)
                end
                if defender ~= "" then
                    addon.State:UpdateDefend(abbr, defender, updated)
                end
                if safe then
                    addon.State:UpdateSafe(abbr, sender, updated)
                end
            end
        end
    end
    
    addon:FireCallback("SYNC_FULL_STATE_RECEIVED", sender)
end

function Comms:HandleHeartbeat(data, sender)
    if not data or data == "" then return end
    
    local entries = {strsplit(";", data)}
    for _, entry in ipairs(entries) do
        local parts = {strsplit(":", entry)}
        if #parts >= 4 then
            local abbr = parts[1]
            local inc = tonumber(parts[2])
            local defender = parts[3]
            local safe = parts[4] == "1"
            
            if addon.State then
                -- Only update if newer (heartbeats are periodic)
                local current = addon.State:GetObjectiveState(abbr)
                if not current or (inc > 0 and (not current.inc or inc >= current.inc)) then
                    if inc > 0 then
                        addon.State:UpdateInc(abbr, inc, sender, GetServerTime())
                    end
                end
                if defender ~= "" and (not current or not current.defender) then
                    addon.State:UpdateDefend(abbr, defender, GetServerTime())
                end
                if safe and (not current or not current.safe) then
                    addon.State:UpdateSafe(abbr, sender, GetServerTime())
                end
            end
        end
    end
end

-- Cleanup on logout
function Comms:OnLogout()
    self:StopHeartbeat()
end

addon:RegisterCallback("PLAYER_LEAVING_WORLD", function()
    Comms:OnLogout()
end)