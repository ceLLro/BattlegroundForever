-- Publish battleground-scoped snapshots using the existing BGDR protocol.
local _, addon = ...
local Broadcaster = {}
addon.Broadcaster = Broadcaster

function Broadcaster:Initialize()
    addon:RegisterCallback("BG_ENTERED", function(bg)
        local function send()
            if addon.Detector:GetCurrentBG() == bg then self:SendState() end
        end
        self.timer = C_Timer.NewTicker(30, send)
    end)
    addon:RegisterCallback("BG_LEFT", function()
        if self.timer then self.timer:Cancel() end
        self.timer = nil
        self.lastState = nil
    end)
end

function Broadcaster:SendState()
    if not addon.Comms:CanSync() then return end
    local now = GetTime()
    if self.lastState and now - self.lastState < 2 then return end
    self.lastState = now

    local states = addon.State:GetAllStates()
    local batch = {}
    local protocol = addon.Protocol
    local sender, timestamp = UnitName("player"), GetServerTime()
    if not sender or (issecretvalue and issecretvalue(sender)) then return end
    local message
    for abbreviation, state in pairs(states) do
        batch[abbreviation] = state
        local candidate = protocol:EncodeState(sender, timestamp, batch)
        if #candidate > 255 and message then
            addon.Comms:SendAddonMessage(message)
            batch = { [abbreviation] = state }
            candidate = protocol:EncodeState(sender, timestamp, batch)
        end
        message = candidate
    end
    if message then addon.Comms:SendAddonMessage(message) end
end
