-- BGDefenderRadial Objectives
-- Objective definitions, state tracking, and utilities

local addonName, addon = ...
local Objectives = {}
addon.Objectives = Objectives

-- Objective template
Objectives.Template = {
    name = "",
    abbr = "",
    icon = "Interface/Icons/INV_Misc_QuestionMark",
    poiID = nil,
    type = "node", -- node, flag, base, tower, graveyard, gate, workshop, hangar
    faction = nil, -- "alliance", "horde", "neutral"
    isCapturable = true,
    order = 0,
}

-- Create objective from data
function Objectives:Create(data)
    local obj = CopyTable(self.Template)
    for k, v in pairs(data) do
        obj[k] = v
    end
    return obj
end

-- Get all objectives for a BG type
function Objectives:GetForBGType(bgType)
    local objectives = {}
    
    if bgType == "nodes" then
        -- Generic node objectives
    elseif bgType == "ctf" then
        -- Capture the flag
    elseif bgType == "av" then
        -- Alterac Valley
    elseif bgType == "assault" then
        -- Assault maps
    end
    
    return objectives
end

-- Sort objectives by order
function Objectives:SortByOrder(objectives)
    table.sort(objectives, function(a, b)
        return (a.order or 0) < (b.order or 0)
    end)
    return objectives
end

-- Filter objectives by faction
function Objectives:FilterByFaction(objectives, faction)
    local filtered = {}
    for _, obj in ipairs(objectives) do
        if not obj.faction or obj.faction == faction or obj.faction == "neutral" then
            table.insert(filtered, obj)
        end
    end
    return filtered
end

-- Get objective icon with fallback
function Objectives:GetIcon(objective)
    if objective.icon then return objective.icon end
    
    -- Fallback by type
    local typeIcons = {
        node = "Interface/Icons/INV_Misc_Flag_02",
        flag = "Interface/Icons/INV_BannerPVP_01",
        base = "Interface/Icons/INV_BannerPVP_02",
        tower = "Interface/Icons/INV_Misc_Flag_02",
        graveyard = "Interface/Icons/Spell_Shadow_AnimateDead",
        gate = "Interface/Icons/Spell_Nature_NatureTouchGrow",
        workshop = "Interface/Icons/Trade_Engineering",
        hangar = "Interface/Icons/Ability_Vehicle_SiegeEngine",
    }
    
    return typeIcons[objective.type] or "Interface/Icons/INV_Misc_QuestionMark"
end

-- Get short display name
function Objectives:GetDisplayName(objective)
    return objective.abbr or objective.name
end

-- Validate objective data
function Objectives:Validate(objective)
    if not objective.name or objective.name == "" then return false end
    if not objective.abbr or objective.abbr == "" then return false end
    return true
end

-- Merge custom objectives with defaults
function Objectives:MergeWithDefaults(custom, defaults)
    local merged = {}
    
    for _, default in ipairs(defaults) do
        local found = false
        for _, customObj in ipairs(custom or {}) do
            if customObj.abbr == default.abbr then
                -- Merge custom over default
                local obj = CopyTable(default)
                for k, v in pairs(customObj) do
                    obj[k] = v
                end
                table.insert(merged, obj)
                found = true
                break
            end
        end
        if not found then
            table.insert(merged, default)
        end
    end
    
    -- Add any custom objectives not in defaults
    for _, customObj in ipairs(custom or {}) do
        local found = false
        for _, default in ipairs(defaults) do
            if customObj.abbr == default.abbr then
                found = true
                break
            end
        end
        if not found then
            table.insert(merged, self:Create(customObj))
        end
    end
    
    return self:SortByOrder(merged)
end

function Objectives:Initialize()
    addon:Debug("Objectives: Initialized")
end