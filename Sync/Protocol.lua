-- BattlegroundForever sync protocol
-- Defines message formats and encoding/decoding

local addonName, addon = ...
local Protocol = {}
addon.Protocol = Protocol

Protocol.PREFIX = "BGDR"
Protocol.VERSION = 1

-- Message Types
Protocol.MSG = {
    INC = "INC",           -- Incoming enemies report
    DEFEND = "DEF",        -- Defending objective
    SAFE = "SAFE",         -- Objective safe
    REQUEST = "REQ",       -- Request full state
    STATE = "STATE",       -- Full state dump
    HEARTBEAT = "HB",      -- Periodic sync
    FLAG = "FLAG",         -- Flag carrier update
    ORB = "ORB",           -- Orb carrier update
    PLAYER_JOIN = "PJOIN", -- Player joined BG
    PLAYER_LEAVE = "PLEAVE", -- Player left BG
}

-- Field separators
Protocol.SEP = "|"
Protocol.SUB_SEP = ";"
Protocol.KV_SEP = ":"

-- Encode INC message
-- Format: INC|version|abbr|count|sender|timestamp
function Protocol:EncodeInc(abbreviation, count, sender, timestamp)
    local countNum = (count == "5+" or (tonumber(count) or 0) >= 5) and 5 or tonumber(count) or 1
    sender = sender or UnitName("player")
    timestamp = timestamp or GetServerTime()
    
    return table.concat({
        Protocol.MSG.INC,
        Protocol.VERSION,
        abbreviation,
        countNum,
        sender,
        timestamp
    }, Protocol.SEP)
end

-- Encode DEFEND message
-- Format: DEF|version|abbr|sender|timestamp
function Protocol:EncodeDefend(abbreviation, sender, timestamp)
    sender = sender or UnitName("player")
    timestamp = timestamp or GetServerTime()
    
    return table.concat({
        Protocol.MSG.DEFEND,
        Protocol.VERSION,
        abbreviation,
        sender,
        timestamp
    }, Protocol.SEP)
end

-- Encode SAFE message
-- Format: SAFE|version|abbr|sender|timestamp
function Protocol:EncodeSafe(abbreviation, sender, timestamp)
    sender = sender or UnitName("player")
    timestamp = timestamp or GetServerTime()
    
    return table.concat({
        Protocol.MSG.SAFE,
        Protocol.VERSION,
        abbreviation,
        sender,
        timestamp
    }, Protocol.SEP)
end

-- Encode REQUEST message
-- Format: REQ|version|sender|timestamp
function Protocol:EncodeRequest(sender, timestamp)
    sender = sender or UnitName("player")
    timestamp = timestamp or GetServerTime()
    
    return table.concat({
        Protocol.MSG.REQUEST,
        Protocol.VERSION,
        sender,
        timestamp
    }, Protocol.SEP)
end

-- Encode STATE message
-- Format: STATE|version|sender|data|timestamp
-- data = abbr1:inc:defender:safe:updated;abbr2:...
function Protocol:EncodeState(sender, timestamp, states)
    sender = sender or UnitName("player")
    timestamp = timestamp or GetServerTime()
    
    local dataParts = {}
    if states then
        for abbr, state in pairs(states) do
            if state.inc or state.defender or state.safe then
                local inc = state.inc or 0
                local defender = state.defender or ""
                local safe = state.safe and "1" or "0"
                local updated = state.updated or 0
                table.insert(dataParts, table.concat({
                    abbr, inc, defender, safe, updated
                }, Protocol.KV_SEP))
            end
        end
    end
    
    return table.concat({
        Protocol.MSG.STATE,
        Protocol.VERSION,
        sender,
        table.concat(dataParts, Protocol.SUB_SEP),
        timestamp
    }, Protocol.SEP)
end

-- Encode HEARTBEAT message
-- Format: HB|version|sender|data|timestamp
function Protocol:EncodeHeartbeat(sender, timestamp, states)
    return self:EncodeState(sender, timestamp, states)
end

-- Encode FLAG message (WSG/EotS)
-- Format: FLAG|version|carrier|captured|mapID|timestamp
function Protocol:EncodeFlag(carrier, captured, mapID, timestamp)
    carrier = carrier or ""
    captured = captured and "1" or "0"
    mapID = mapID or ""
    timestamp = timestamp or GetServerTime()
    
    return table.concat({
        Protocol.MSG.FLAG,
        Protocol.VERSION,
        carrier,
        captured,
        mapID,
        timestamp
    }, Protocol.SEP)
end

-- Encode ORB message (IoC/SotA)
-- Format: ORB|version|carrier|orbType|mapID|timestamp
function Protocol:EncodeOrb(carrier, orbType, mapID, timestamp)
    carrier = carrier or ""
    orbType = orbType or ""
    mapID = mapID or ""
    timestamp = timestamp or GetServerTime()
    
    return table.concat({
        Protocol.MSG.ORB,
        Protocol.VERSION,
        carrier,
        orbType,
        mapID,
        timestamp
    }, Protocol.SEP)
end

-- Encode PLAYER_JOIN
function Protocol:EncodePlayerJoin(sender, timestamp, class, spec)
    sender = sender or UnitName("player")
    timestamp = timestamp or GetServerTime()
    class = class or select(2, UnitClass("player"))
    spec = spec or ""
    
    return table.concat({
        Protocol.MSG.PLAYER_JOIN,
        Protocol.VERSION,
        sender,
        class,
        spec,
        timestamp
    }, Protocol.SEP)
end

-- Encode PLAYER_LEAVE
function Protocol:EncodePlayerLeave(sender, timestamp)
    sender = sender or UnitName("player")
    timestamp = timestamp or GetServerTime()
    
    return table.concat({
        Protocol.MSG.PLAYER_LEAVE,
        Protocol.VERSION,
        sender,
        timestamp
    }, Protocol.SEP)
end

-- Decode message
function Protocol:Decode(message)
    if not message or message == "" then return nil end
    
    local parts = {strsplit(Protocol.SEP, message)}
    if #parts < 2 then return nil end
    
    local msgType = parts[1]
    local version = tonumber(parts[2]) or 0
    
    if version > Protocol.VERSION then
        addon:Debug("Protocol: Received newer version " .. version)
    end
    
    local decoded = {
        type = msgType,
        version = version,
        raw = message,
    }
    
    if msgType == Protocol.MSG.INC then
        -- INC|version|abbr|count|sender|timestamp
        decoded.abbreviation = parts[3]
        decoded.count = tonumber(parts[4])
        decoded.sender = parts[5]
        decoded.timestamp = tonumber(parts[6])
        
    elseif msgType == Protocol.MSG.DEFEND then
        -- DEF|version|abbr|sender|timestamp
        decoded.abbreviation = parts[3]
        decoded.sender = parts[4]
        decoded.timestamp = tonumber(parts[5])
        
    elseif msgType == Protocol.MSG.SAFE then
        -- SAFE|version|abbr|sender|timestamp
        decoded.abbreviation = parts[3]
        decoded.sender = parts[4]
        decoded.timestamp = tonumber(parts[5])
        
    elseif msgType == Protocol.MSG.REQUEST then
        -- REQ|version|sender|timestamp
        decoded.sender = parts[3]
        decoded.timestamp = tonumber(parts[4])
        
    elseif msgType == Protocol.MSG.STATE then
        -- STATE|version|sender|data|timestamp
        decoded.sender = parts[3]
        decoded.data = parts[4]
        decoded.timestamp = tonumber(parts[5])
        decoded.states = self:ParseStateData(parts[4])
        
    elseif msgType == Protocol.MSG.HEARTBEAT then
        -- HB|version|sender|data|timestamp
        decoded.sender = parts[3]
        decoded.data = parts[4]
        decoded.timestamp = tonumber(parts[5])
        decoded.states = self:ParseStateData(parts[4])
        
    elseif msgType == Protocol.MSG.FLAG then
        -- FLAG|version|carrier|captured|mapID|timestamp
        decoded.carrier = parts[3]
        decoded.captured = parts[4] == "1"
        decoded.mapID = tonumber(parts[5])
        decoded.timestamp = tonumber(parts[6])
        
    elseif msgType == Protocol.MSG.ORB then
        -- ORB|version|carrier|orbType|mapID|timestamp
        decoded.carrier = parts[3]
        decoded.orbType = parts[4]
        decoded.mapID = tonumber(parts[5])
        decoded.timestamp = tonumber(parts[6])
        
    elseif msgType == Protocol.MSG.PLAYER_JOIN then
        decoded.sender = parts[3]
        decoded.class = parts[4]
        decoded.spec = parts[5]
        decoded.timestamp = tonumber(parts[6])
        
    elseif msgType == Protocol.MSG.PLAYER_LEAVE then
        decoded.sender = parts[3]
        decoded.timestamp = tonumber(parts[4])
    end
    
    return decoded
end

-- Parse state data string
function Protocol:ParseStateData(data)
    if not data or data == "" then return {} end
    
    local states = {}
    local entries = {strsplit(Protocol.SUB_SEP, data)}
    
    for _, entry in ipairs(entries) do
        local parts = {strsplit(Protocol.KV_SEP, entry)}
        if #parts >= 5 then
            local abbr = parts[1]
            states[abbr] = {
                inc = tonumber(parts[2]) or 0,
                defender = parts[3] ~= "" and parts[3] or nil,
                safe = parts[4] == "1",
                updated = tonumber(parts[5]) or 0,
            }
        end
    end
    
    return states
end

-- Validate message
function Protocol:Validate(decoded)
    if not decoded then return false end
    if not decoded.type then return false end
    if not Protocol.MSG[decoded.type] and not Protocol.MSG[string.lower(decoded.type)] then return false end
    return true
end

-- Get message type from raw message
function Protocol:GetMessageType(message)
    local parts = {strsplit(Protocol.SEP, message)}
    return parts[1]
end

function Protocol:Initialize()
    addon:Debug("Protocol: Initialized")
end
