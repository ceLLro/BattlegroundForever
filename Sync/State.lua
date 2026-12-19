-- BattlegroundForever sync state
-- Manages shared battleground state from sync messages

local addonName, addon = ...
local State = {}
addon.State = State

-- State storage
State.objectives = {}      -- [abbr] = {inc, defender, safe, updated, sender}
State.players = {}         -- [name] = {class, spec, objective, role, updated}
State.flags = {}           -- [mapID] = {carrier, captured, updated}
State.orbs = {}            -- [mapID] = {carrier, type, updated}
State.lastFullSync = 0
State.messageCount = 0

-- Throttling
State.lastUpdate = {}      -- [abbr] = timestamp
State.UPDATE_THROTTLE = 1.0 -- seconds

function State:Initialize()
    addon:RegisterCallback("BG_LEFT", function() self:ClearAll() end)
    self.cleanupTimer = C_Timer.NewTicker(60, function()
        self:CleanupStaleState()
    end)
end


-- Update INC state
function State:UpdateInc(abbr, count, sender, timestamp)
    if not abbr or not count then return end
    
    if not self.objectives[abbr] then
        self.objectives[abbr] = {}
    end
    
    local obj = self.objectives[abbr]
    local isNewer = not obj.updated or timestamp >= obj.updated
    
    if isNewer then
        obj.inc = count
        obj.sender = sender
        obj.updated = timestamp
        obj.defender = nil -- INC clears defender
        obj.safe = false   -- INC clears safe
        
        -- Update player role
        self:UpdatePlayerRole(sender, abbr, "inc")
        
        self.messageCount = self.messageCount + 1
        addon:FireCallback("STATE_INC_UPDATED", abbr, count, sender, timestamp)
    end
end

-- Update DEFEND state
function State:UpdateDefend(abbr, sender, timestamp)
    if not abbr then return end
    
    if not self.objectives[abbr] then
        self.objectives[abbr] = {}
    end
    
    local obj = self.objectives[abbr]
    local isNewer = not obj.updated or timestamp >= obj.updated
    
    if isNewer then
        obj.defender = sender
        obj.updated = timestamp
        obj.inc = 0        -- Defending clears INC
        obj.safe = false
        
        self:UpdatePlayerRole(sender, abbr, "defend")
        
        self.messageCount = self.messageCount + 1
        addon:FireCallback("STATE_DEFEND_UPDATED", abbr, sender, timestamp)
    end
end

-- Update SAFE state
function State:UpdateSafe(abbr, sender, timestamp)
    if not abbr then return end
    
    if not self.objectives[abbr] then
        self.objectives[abbr] = {}
    end
    
    local obj = self.objectives[abbr]
    local isNewer = not obj.updated or timestamp >= obj.updated
    
    if isNewer then
        obj.safe = true
        obj.sender = sender
        obj.updated = timestamp
        obj.inc = 0
        obj.defender = nil
        
        self:UpdatePlayerRole(sender, abbr, "safe")
        
        self.messageCount = self.messageCount + 1
        addon:FireCallback("STATE_SAFE_UPDATED", abbr, sender, timestamp)
    end
end

function State:MergeRemoteStates(states, sender)
    local now = GetServerTime()
    for abbreviation, data in pairs(states) do
        local current = self.objectives[abbreviation]
        if addon.Detector:GetObjectiveByAbbr(abbreviation)
            and data.inc >= 0 and data.inc <= 5 and data.inc % 1 == 0
            and data.updated >= now - 300 and data.updated <= now
            and (not current or data.updated > current.updated) then
            data.sender = sender
            self.objectives[abbreviation] = data
            addon:FireCallback("STATE_HEARTBEAT_UPDATED", abbreviation, data, sender)
        end
    end
end


-- Update player role tracking
function State:UpdatePlayerRole(player, objective, role)
    if not self.players[player] then
        self.players[player] = {
            class = "",
            spec = "",
            updated = 0,
        }
    end
    
    local p = self.players[player]
    p.objective = objective
    p.role = role
    p.updated = GetServerTime()
end

-- Local report updates (from our own reports)
function State:UpdateLocalInc(abbr, count)
    if not abbr then return end
    
    if not self.objectives[abbr] then
        self.objectives[abbr] = {}
    end
    
    local obj = self.objectives[abbr]
    obj.inc = count
    obj.sender = UnitName("player")
    obj.updated = GetServerTime()
    obj.defender = nil
    obj.safe = false
    
    addon:FireCallback("STATE_LOCAL_INC_UPDATED", abbr, count)
end

function State:UpdateLocalDefend(abbr)
    if not abbr then return end
    
    if not self.objectives[abbr] then
        self.objectives[abbr] = {}
    end
    
    local obj = self.objectives[abbr]
    obj.defender = UnitName("player")
    obj.updated = GetServerTime()
    obj.inc = 0
    obj.safe = false
    
    addon:FireCallback("STATE_LOCAL_DEFEND_UPDATED", abbr)
end

function State:UpdateLocalSafe(abbr)
    if not abbr then return end
    
    if not self.objectives[abbr] then
        self.objectives[abbr] = {}
    end
    
    local obj = self.objectives[abbr]
    obj.safe = true
    obj.sender = UnitName("player")
    obj.updated = GetServerTime()
    obj.inc = 0
    obj.defender = nil
    
    addon:FireCallback("STATE_LOCAL_SAFE_UPDATED", abbr)
end

-- Get objective state
function State:GetObjectiveState(abbr)
    return self.objectives[abbr]
end

-- Get all objective states
function State:GetAllStates()
    return self.objectives
end

-- Get states for current BG only
function State:GetCurrentBGStates()
    local Detector = addon.Detector
    local bg = Detector and Detector:GetCurrentBG()
    if not bg then return {} end
    
    local states = {}
    for _, obj in ipairs(bg.objectives or {}) do
        if self.objectives[obj.abbr] then
            states[obj.abbr] = self.objectives[obj.abbr]
        end
    end
    return states
end

-- Get player info
function State:GetPlayerInfo(name)
    return self.players[name]
end

-- Get all players
function State:GetAllPlayers()
    return self.players
end

-- Get players at objective
function State:GetPlayersAtObjective(abbr)
    local players = {}
    for name, info in pairs(self.players) do
        if info.objective == abbr then
            table.insert(players, {name = name, info = info})
        end
    end
    return players
end

-- Flag state
function State:UpdateFlag(mapID, carrier, captured, timestamp)
    if not self.flags[mapID] then
        self.flags[mapID] = {}
    end
    
    self.flags[mapID].carrier = carrier
    self.flags[mapID].captured = captured
    self.flags[mapID].updated = timestamp or GetServerTime()
    
    addon:FireCallback("STATE_FLAG_UPDATED", mapID, carrier, captured)
end

function State:GetFlagState(mapID)
    return self.flags[mapID]
end

-- Orb state
function State:UpdateOrb(mapID, carrier, orbType, timestamp)
    if not self.orbs[mapID] then
        self.orbs[mapID] = {}
    end
    
    self.orbs[mapID].carrier = carrier
    self.orbs[mapID].type = orbType
    self.orbs[mapID].updated = timestamp or GetServerTime()
    
    addon:FireCallback("STATE_ORB_UPDATED", mapID, carrier, orbType)
end

function State:GetOrbState(mapID)
    return self.orbs[mapID]
end

-- Cleanup stale state (older than 5 minutes)
function State:CleanupStaleState()
    local now = GetServerTime()
    local STALE_THRESHOLD = 300 -- 5 minutes
    
    local cleaned = 0
    
    for abbr, obj in pairs(self.objectives) do
        if obj.updated and now - obj.updated > STALE_THRESHOLD then
            self.objectives[abbr] = nil
            cleaned = cleaned + 1
        end
    end
    
    for name, player in pairs(self.players) do
        if player.updated and now - player.updated > STALE_THRESHOLD then
            self.players[name] = nil
            cleaned = cleaned + 1
        end
    end
    
    if cleaned > 0 then
        addon:FireCallback("STATE_CLEARED")
    end
end

-- Clear all state (on BG leave)
function State:ClearAll()
    wipe(self.objectives)
    wipe(self.players)
    wipe(self.flags)
    wipe(self.orbs)
    self.lastFullSync = 0
    self.messageCount = 0
    
    addon:FireCallback("STATE_CLEARED")
end

-- Get stats
function State:GetStats()
    return {
        objectivesTracked = self:GetTableSize(self.objectives),
        playersTracked = self:GetTableSize(self.players),
        flagsTracked = self:GetTableSize(self.flags),
        orbsTracked = self:GetTableSize(self.orbs),
        messagesReceived = self.messageCount,
        lastFullSync = self.lastFullSync,
    }
end

function State:GetTableSize(tbl)
    local count = 0
    for _ in pairs(tbl) do count = count + 1 end
    return count
end

-- Export state for full sync
function State:ExportState()
    local export = {}
    for abbr, obj in pairs(self.objectives) do
        export[abbr] = {
            inc = obj.inc,
            defender = obj.defender,
            safe = obj.safe,
            updated = obj.updated,
        }
    end
    return export
end
