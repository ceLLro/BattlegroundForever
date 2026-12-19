local _, addon = ...
local Geometry = {}
addon.Geometry = Geometry

Geometry.MAX_SEGMENTS = 16
-- Leave room on at least one side of the cursor for the instruction strip.
Geometry.STRIP_HEIGHT = 46
Geometry.STRIP_GAP = 6
Geometry.STRIP_MARGIN = 4

function Geometry:GetRadius(count, scale, showObjectiveNames)
    local width, height = UIParent:GetWidth(), UIParent:GetHeight()
    local baseRadius = 120
    if showObjectiveNames then
        if count > 10 then
            baseRadius = 218
        elseif count > 7 then
            baseRadius = 173
        else
            baseRadius = 134
        end
    end
    local stripSpace = self.STRIP_HEIGHT + self.STRIP_GAP + self.STRIP_MARGIN
    return math.min(baseRadius * scale, (width - 12) / 2, height / 2 - stripSpace)
end

function Geometry:GetWedgeIndex(dx, dy, count, deadzone, radius)
    local distanceSquared = dx * dx + dy * dy
    if distanceSquared > radius * radius then return nil, true end
    if distanceSquared <= deadzone * deadzone then return nil, false end

    local step = 2 * math.pi / count
    local clockwise = (math.pi / 2 - math.atan2(dy, dx)) % (2 * math.pi)
    return math.floor((clockwise + step / 2) / step) % count + 1, false
end

function Geometry:GetWedgePosition(index, count, radius)
    local angle = (index - 1) * 2 * math.pi / count
    return radius * math.sin(angle), radius * math.cos(angle), angle
end

function Geometry:GetSegmentBounds(count, angle, inner, outer)
    if count == 1 then return -outer, outer, -outer, outer end

    local half = math.pi / count
    local first, last = angle - half, angle + half
    local left, right, bottom, top = outer, -outer, outer, -outer
    local function include(direction, radius)
        local x, y = radius * math.sin(direction), radius * math.cos(direction)
        left, right = math.min(left, x), math.max(right, x)
        bottom, top = math.min(bottom, y), math.max(top, y)
    end
    include(first, inner)
    include(first, outer)
    include(last, inner)
    include(last, outer)

    -- If the arc crosses a cardinal direction, that point can extend the bounds.
    local turn = 2 * math.pi
    for quadrant = 0, 3 do
        local cardinal = quadrant * math.pi / 2
        if (cardinal - first) % turn <= 2 * half then include(cardinal, outer) end
    end
    return left, right, bottom, top
end

-- Each tile has a 44-pixel radius inside 128 pixels of transparent padding.
-- Rotate around the tile center in UV space so the sample stays inside its tile.
function Geometry:SetSegmentTexCoords(texture, count, angle)
    local tile = count - 1
    local u = (tile % 4 + 0.5) / 4
    local v = (math.floor(tile / 4) + 0.5) / 4
    local size = 44 / 512
    local c, s = math.cos(angle) * size, math.sin(angle) * size
    texture:SetTexCoord(
        u - c - s, v + s - c,
        u - c + s, v + s + c,
        u + c - s, v - s - c,
        u + c + s, v - s + c
    )
end
