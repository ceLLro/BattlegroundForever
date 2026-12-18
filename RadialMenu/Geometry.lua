-- BGDefenderRadial Radial Menu Geometry
-- Wedge calculations, hit testing, and layout math

local addonName, addon = ...
local Geometry = {}
addon.Geometry = Geometry

-- Constants
Geometry.WEDGE_SPACING = 100      -- Distance from center to wedge center
Geometry.WEDGE_SELECTED_OFFSET = 20  -- Extra offset when selected
Geometry.CENTER_RADIUS = 50       -- Center deadzone radius
Geometry.ICON_MIN_SPACING = 60    -- Minimum spacing between icon centers
Geometry.ICON_MAX_RADIUS = 160    -- Maximum icon radius
Geometry.DEFAULT_DEADZONE = 40    -- Default deadzone radius

-- Wedge calculation (clockwise from top, matching RL_RadialMenu)
-- Returns wedge index (1-based) or nil if in deadzone
function Geometry:GetWedgeIndex(dx, dy, count, deadzone)
    deadzone = deadzone or self.DEFAULT_DEADZONE
    
    if count == 0 or count > 12 then return nil end
    if dx * dx + dy * dy <= deadzone * deadzone then return nil end
    
    local step = 360 / count
    -- atan2 returns radians CCW from +X; convert to degrees CW from top (12 o'clock)
    local angle = math.atan2(dy, dx)
    local degrees = math.deg(angle)
    local offset = (90 - degrees) % 360
    
    local index = math.floor((offset + step / 2) / step) % count + 1
    return index
end

-- Get wedge center angle in radians (CCW from +X, for texture rotation)
function Geometry:GetWedgeAngle(index, count)
    if count == 0 then return 0 end
    local step = 360 / count
    local degrees = 90 - (index - 1) * step
    return math.rad(degrees) % (2 * math.pi)
end

-- Get boundary angle between wedges (radians)
function Geometry:GetBoundaryAngle(index, count)
    if count == 0 then return 0 end
    local step = 360 / count
    local degrees = 90 - index * step
    return math.rad(degrees) % (2 * math.pi)
end

-- Calculate icon radius based on wedge count (prevents crowding)
function Geometry:GetIconRadius(count)
    if count < 3 then return self.WEDGE_SPACING end
    
    local needed = self.ICON_MIN_SPACING / (2 * math.sin(math.pi / count))
    return math.min(math.max(self.WEDGE_SPACING, needed), self.ICON_MAX_RADIUS)
end

-- Get outward anchor points for labels (away from center)
function Geometry:GetOutwardPoints(angle)
    local cos_a, sin_a = math.cos(angle), math.sin(angle)
    local OUTWARD_THRESHOLD = 0.38 -- sin(22.5°)
    
    local vertical = (sin_a > OUTWARD_THRESHOLD and "TOP") or (sin_a < -OUTWARD_THRESHOLD and "BOTTOM") or ""
    local horizontal = (cos_a > OUTWARD_THRESHOLD and "RIGHT") or (cos_a < -OUTWARD_THRESHOLD and "LEFT") or ""
    
    local ownerPoint = vertical .. horizontal
    local opposite = {
        TOP = "BOTTOM", BOTTOM = "TOP",
        LEFT = "RIGHT", RIGHT = "LEFT",
        [""] = ""
    }
    local point = opposite[vertical] .. opposite[horizontal]
    
    return point ~= "" and point or "CENTER", ownerPoint ~= "" and ownerPoint or "CENTER"
end

-- Get wedge position for layout
function Geometry:GetWedgePosition(index, count, radius)
    local angle = self:GetWedgeAngle(index, count)
    local x = math.cos(angle) * radius
    local y = math.sin(angle) * radius
    return x, y, angle
end

-- Check if point is in deadzone
function Geometry:IsInDeadzone(dx, dy, deadzone)
    deadzone = deadzone or self.DEFAULT_DEADZONE
    return dx * dx + dy * dy <= deadzone * deadzone
end

-- Get distance from center
function Geometry:GetDistance(dx, dy)
    return math.sqrt(dx * dx + dy * dy)
end

-- Clamp value between min and max
function Geometry:Clamp(value, min, max)
    return math.max(min, math.min(max, value))
end

-- Lerp between two values
function Geometry:Lerp(a, b, t)
    return a + (b - a) * t
end

-- Easing functions
Geometry.Easing = {
    linear = function(t) return t end,
    easeOutCubic = function(t) return 1 - (1 - t)^3 end,
    easeInCubic = function(t) return t^3 end,
    easeInOutCubic = function(t)
        if t < 0.5 then return 4 * t^3 end
        return 1 - (-2 * t + 2)^3 / 2
    end,
    easeOutQuart = function(t) return 1 - (1 - t)^4 end,
    easeOutQuint = function(t) return 1 - (1 - t)^5 end,
    easeOutExpo = function(t) return t == 1 and 1 or 1 - 2^(-10 * t) end,
}

-- Get wedge count for current menu stage
function Geometry:GetWedgeCount(stage, data)
    if stage == 1 then
        return data and #data.objectives or 0
    elseif stage == 2 then
        return 5 -- 1, 2, 3, 4, 5+
    end
    return 0
end

-- Initialize
function Geometry:Initialize()
    addon:Debug("Geometry: Initialized")
    -- Pre-calculate common values
    self.wedgeAngles = {}
    for count = 1, 12 do
        self.wedgeAngles[count] = {}
        for i = 1, count do
            self.wedgeAngles[count][i] = self:GetWedgeAngle(i, count)
        end
    end
end