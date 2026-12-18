-- BGDefenderRadial Broadcaster
-- Handles outgoing sync messages and broadcasting

local addonName, addon = ...
local Broadcaster = {}
addon.Broadcaster = Broadcaster

local Protocol = addon.Protocol
local State = addon.State
local Comms = addon.Comms

-- Throttling
Broadcaster.lastBroadcast = {}
Broadcaster.BROADCAST_THROTTLE = 1.0 -- seconds per objective
Broadcaster.heartbeatInterval = 30 -- seconds
Broadcaster.heartbeatTimer = nil

function Broadcaster:Initialize()
    addon:Debug("Broadcaster: Initializing")
    
    -- Start heartbeat
    self:StartHeartbeat()
    
    -- Register for local reports
    addon:RegisterCallback("LOCAL_INC_REPORT", function(abbr, count)
        self:BroadcastInc(abbr, count)
    end)
    
    addon:RegisterCallback("LOCAL_DEFEND_REPORT", function(abbr)
        self:BroadcastDefend(abbr)
    end)
    
    addon:RegisterCallback("LOCAL_SAFE_REPORT", function(abbr)
        self:BroadcastSafe(abbr)
    end)
    
    -- Register for BG enter/leave
    addon:RegisterCallback("BG_ENTERED", function(bg)
        self:OnBGEntered(bg)
    end)
    
    addon:RegisterCallback("BG_LEFT", function(bg)
        self:OnBGLeft(bg)
    end)
    
    addon:RegisterCallback("PLAYER_ENTERING_WORLD", function()
        -- Request sync on login/reload if in BG
        C_Timer.After(5, function()
            if addon.Events:IsInBattleground() then
                self:RequestFullSync()
            end
        end)
    end)
    
    addon:Debug("Broadcaster: Initialized")
end

function Broadcaster:StartHeartbeat()
    if self.heartbeatTimer then
        self.heartbeatTimer:Cancel()
    end
    
    self.heartbeatTimer = C_Timer.NewTicker(self.heartbeatInterval, function()
        self:SendHeartbeat()
    end)
end

function Broadcaster:StopHeartbeat()
    if self.heartbeatTimer then
        self.heartbeatTimer:Cancel()
        self.heartbeatTimer = nil
    end
end

function Broadcaster:OnBGEntered(bg)
    addon:Debug("Broadcaster: Entered " .. bg.name)
    
    -- Send player join message
    self:BroadcastPlayerJoin()
    
    -- Request full state after a short delay
    C_Timer.After(2, function()
        self:RequestFullSync()
    end)
    
    -- Send initial heartbeat sooner
    C_Timer.After(1, function()
        self:SendHeartbeat()
    end)
end

function Broadcaster:OnBGLeft(bg)
    addon:Debug("Broadcaster: Left " .. bg.name)
    
    -- Send player leave message
    self:BroadcastPlayerLeave()
    
    -- Stop heartbeat
    self:StopHeartbeat()
end

-- Check throttle
function Broadcaster:CheckThrottle(key)
    local now = GetServerTime()
    local last = self.lastBroadcast[key] or 0
    if now - last < self.BROADCAST_THROTTLE then
        return true -- Throttled
    end
    self.lastBroadcast[key] = now
    return false -- Not throttled
end

-- Broadcast INC report
function Broadcaster:BroadcastInc(abbreviation, count)
    if self:CheckThrottle("inc_" .. abbreviation) then return end
    
    local encoded = Protocol:EncodeInc(abbreviation, count)
    Comms:SendAddonMessage(encoded)
    
    addon:Debug("Broadcaster: Sent INC " .. abbreviation .. " " .. tostring(count))
end

-- Broadcast DEFEND report
function Broadcaster:BroadcastDefend(abbreviation)
    if self:CheckThrottle("def_" .. abbreviation) then return end
    
    local encoded = Protocol:EncodeDefend(abbreviation)
    Comms:SendAddonMessage(encoded)
    
    addon:Debug("Broadcaster: Sent DEF " .. abbreviation)
end

-- Broadcast SAFE report
function Broadcaster:BroadcastSafe(abbreviation)
    if self:CheckThrottle("safe_" .. abbreviation) then return end
    
    local encoded = Protocol:EncodeSafe(abbreviation)
    Comms:SendAddonMessage(encoded)
    
    addon:Debug("Broadcaster: Sent SAFE " .. abbreviation)
end

-- Broadcast heartbeat
function Broadcaster:SendHeartbeat()
    if not addon.Events:IsInBattleground() then return end
    if not addon.Config:Get("enableSync") then return end
    
    local states = State:ExportState()
    local encoded = Protocol:EncodeHeartbeat(UnitName("player"), GetServerTime(), states)
    Comms:SendAddonMessage(encoded)
    
    addon:Debug("Broadcaster: Sent heartbeat")
end

-- Request full state
function Broadcaster:RequestFullSync()
    local encoded = Protocol:EncodeRequest()
    Comms:SendAddonMessage(encoded)
    
    addon:Debug("Broadcaster: Requested full sync")
end

-- Broadcast player join
function Broadcaster:BroadcastPlayerJoin()
    local _, class = UnitClass("player")
    local spec = ""
    if GetSpecialization then
        local specID = GetSpecialization()
        if specID then
            spec = select(2, GetSpecializationInfo(specID)) or ""
        end
    end
    
    local encoded = Protocol:EncodePlayerJoin(UnitName("player"), GetServerTime(), class, spec)
    Comms:SendAddonMessage(encoded)
end

-- Broadcast player leave
function Broadcaster:BroadcastPlayerLeave()
    local encoded = Protocol:EncodePlayerLeave(UnitName("player"), GetServerTime())
    Comms:SendAddonMessage(encoded)
end

-- Broadcast flag update (WSG/EotS)
function Broadcaster:BroadcastFlag(carrier, captured, mapID)
    local encoded = Protocol:EncodeFlag(carrier, captured, mapID)
    Comms:SendAddonMessage(encoded)
end

-- Broadcast orb update (IoC/SotA)
function Broadcaster:BroadcastOrb(carrier, orbType, mapID)
    local encoded = Protocol:EncodeOrb(carrier, orbType, mapID)
    Comms:SendAddonMessage(encoded)
end

-- Send full state to specific player (response to REQUEST)
function Broadcaster:SendFullStateTo(target)
    if not target then return end
    
    local states = State:ExportState()
    local encoded = Protocol:EncodeState(UnitName("player"), GetServerTime(), states)
    
    -- Send via whisper for direct response
    C_ChatInfo.SendAddonMessage(Protocol.PREFIX, encoded, "WHISPER", target)
    
    addon:Debug("Broadcaster: Sent full state to " .. target)
end

-- Broadcast full state to all
function Broadcaster:BroadcastFullState()
    local states = State:ExportState()
    local encoded = Protocol:EncodeState(UnitName("player"), GetServerTime(), states)
    Comms:SendAddonMessage(encoded)
end

-- Cleanup
function Broadcaster:OnLogout()
    self:StopHeartbeat()
    self:BroadcastPlayerLeave()
end

addon:RegisterCallback("PLAYER_LEAVING_WORLD", function()
    Broadcaster:OnLogout()
end)