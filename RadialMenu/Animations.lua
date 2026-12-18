-- BGDefenderRadial Animations
-- Handles smooth animations for menu open/close, wedge transitions, etc.

local addonName, addon = ...
local Animations = {}
addon.Animations = Animations

local Geometry = addon.Geometry

-- Animation pool for reuse
local animationPool = {}
local activeAnimations = {}

function Animations:Initialize()
    addon:Debug("Animations: Initialized")
end

-- Create a new animation
function Animations:CreateAnimation(target, duration, easing, onUpdate, onComplete)
    local anim = {
        target = target,
        duration = duration or 0.2,
        easing = easing or Geometry.Easing.easeOutCubic,
        onUpdate = onUpdate,
        onComplete = onComplete,
        startTime = 0,
        isPlaying = false,
        startValues = {},
        endValues = {},
    }
    
    return anim
end

-- Play animation
function Animations:Play(anim, startValues, endValues)
    anim.startValues = startValues or {}
    anim.endValues = endValues or {}
    anim.startTime = GetTime()
    anim.isPlaying = true
    
    table.insert(activeAnimations, anim)
    
    -- Ensure update frame is running
    self:EnsureUpdateFrame()
end

-- Stop animation
function Animations:Stop(anim)
    anim.isPlaying = false
    for i, a in ipairs(activeAnimations) do
        if a == anim then
            table.remove(activeAnimations, i)
            break
        end
    end
end

-- Update all active animations
function Animations:UpdateAnimations()
    local now = GetTime()
    local i = 1
    
    while i <= #activeAnimations do
        local anim = activeAnimations[i]
        
        if not anim.isPlaying then
            table.remove(activeAnimations, i)
        else
            local elapsed = now - anim.startTime
            local progress = math.min(elapsed / anim.duration, 1)
            local eased = anim.easing(progress)
            
            -- Call update callback
            if anim.onUpdate then
                anim.onUpdate(anim.target, eased, anim.startValues, anim.endValues)
            end
            
            if progress >= 1 then
                anim.isPlaying = false
                if anim.onComplete then
                    anim.onComplete(anim.target)
                end
                table.remove(activeAnimations, i)
            else
                i = i + 1
            end
        end
    end
    
    -- Stop update frame if no animations
    if #activeAnimations == 0 then
        self:StopUpdateFrame()
    end
end

-- Update frame
local updateFrame = nil

function Animations:EnsureUpdateFrame()
    if updateFrame then return end
    
    updateFrame = CreateFrame("Frame")
    updateFrame:SetScript("OnUpdate", function()
        Animations:UpdateAnimations()
    end)
end

function Animations:StopUpdateFrame()
    if updateFrame then
        updateFrame:SetScript("OnUpdate", nil)
        updateFrame = nil
    end
end

-- Pre-built animation presets

-- Fade in/out
function Animations:FadeIn(frame, duration, onComplete)
    local anim = self:CreateAnimation(frame, duration, Geometry.Easing.easeOutCubic, 
        function(target, progress)
            target:SetAlpha(progress)
        end,
        onComplete
    )
    frame:SetAlpha(0)
    frame:Show()
    self:Play(anim, {alpha = 0}, {alpha = 1})
    return anim
end

function Animations:FadeOut(frame, duration, onComplete)
    local anim = self:CreateAnimation(frame, duration, Geometry.Easing.easeInCubic,
        function(target, progress)
            target:SetAlpha(1 - progress)
        end,
        function(target)
            target:Hide()
            if onComplete then onComplete(target) end
        end
    )
    self:Play(anim, {alpha = 1}, {alpha = 0})
    return anim
end

-- Scale in/out
function Animations:ScaleIn(frame, duration, onComplete)
    local anim = self:CreateAnimation(frame, duration, Geometry.Easing.easeOutQuart,
        function(target, progress)
            target:SetScale(0.8 + 0.2 * progress)
        end,
        onComplete
    )
    frame:SetScale(0.8)
    frame:Show()
    self:Play(anim, {scale = 0.8}, {scale = 1})
    return anim
end

function Animations:ScaleOut(frame, duration, onComplete)
    local anim = self:CreateAnimation(frame, duration, Geometry.Easing.easeInQuart,
        function(target, progress)
            target:SetScale(1 - 0.2 * progress)
        end,
        function(target)
            target:Hide()
            if onComplete then onComplete(target) end
        end
    )
    self:Play(anim, {scale = 1}, {scale = 0.8})
    return anim
end

-- Slide in from direction
function Animations:SlideIn(frame, duration, fromX, fromY, onComplete)
    local startX, startY = frame:GetCenter()
    local anim = self:CreateAnimation(frame, duration, Geometry.Easing.easeOutCubic,
        function(target, progress)
            local x = fromX + (startX - fromX) * progress
            local y = fromY + (startY - fromY) * progress
            target:ClearAllPoints()
            target:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x, y)
        end,
        onComplete
    )
    frame:ClearAllPoints()
    frame:SetPoint("CENTER", UIParent, "BOTTOMLEFT", fromX, fromY)
    frame:Show()
    self:Play(anim)
    return anim
end

-- Pulse animation (for highlighting)
function Animations:Pulse(frame, duration, scale, onComplete)
    local originalScale = frame:GetScale()
    local anim = self:CreateAnimation(frame, duration, Geometry.Easing.easeInOutCubic,
        function(target, progress)
            local p = progress * 2
            if p > 1 then p = 2 - p end
            local s = originalScale + (scale - originalScale) * p
            target:SetScale(s)
        end,
        function(target)
            target:SetScale(originalScale)
            if onComplete then onComplete(target) end
        end
    )
    self:Play(anim)
    return anim
end

-- Rotate animation
function Animations:Rotate(frame, duration, fromAngle, toAngle, onComplete)
    local anim = self:CreateAnimation(frame, duration, Geometry.Easing.easeOutCubic,
        function(target, progress)
            local angle = fromAngle + (toAngle - fromAngle) * progress
            target:SetRotation(angle)
        end,
        onComplete
    )
    self:Play(anim)
    return anim
end

-- Wedge highlight animation
function Animations:HighlightWedge(wedge, highlight, duration)
    if highlight then
        -- Scale up and show highlight
        local anim = self:CreateAnimation(wedge, duration or 0.1, Geometry.Easing.easeOutCubic,
            function(target, progress)
                target.icon:SetSize(48 + 6 * progress, 48 + 6 * progress)
                if target.highlight then
                    target.highlight:SetAlpha(progress)
                end
            end
        )
        if wedge.highlight then wedge.highlight:Show() end
        self:Play(anim)
    else
        -- Scale down and hide highlight
        local anim = self:CreateAnimation(wedge, duration or 0.1, Geometry.Easing.easeInCubic,
            function(target, progress)
                target.icon:SetSize(54 - 6 * progress, 54 - 6 * progress)
                if target.highlight then
                    target.highlight:SetAlpha(1 - progress)
                end
            end,
            function(target)
                if target.highlight then target.highlight:Hide() end
                target.icon:SetSize(48, 48)
            end
        )
        self:Play(anim)
    end
end

-- Staggered wedge entrance (for menu open)
function Animations:StaggeredEntrance(wedges, delay, duration)
    for i, wedge in ipairs(wedges) do
        local anim = self:CreateAnimation(wedge, duration or 0.2, Geometry.Easing.easeOutQuart,
            function(target, progress)
                local scale = 0.5 + 0.5 * progress
                target:SetScale(scale)
                target:SetAlpha(progress)
            end
        )
        wedge:SetScale(0.5)
        wedge:SetAlpha(0)
        wedge:Show()
        
        C_Timer.After((i - 1) * (delay or 0.03), function()
            self:Play(anim)
        end)
    end
end

-- Menu open animation (combines multiple effects)
function Animations:AnimateMenuOpen(frame, wedges, centerButton, duration)
    duration = duration or 0.25
    
    -- Frame fade + scale
    local frameAnim = self:CreateAnimation(frame, duration, Geometry.Easing.easeOutQuart,
        function(target, progress)
            target:SetScale(0.9 + 0.1 * progress)
            target:SetAlpha(progress)
        end
    )
    frame:SetScale(0.9)
    frame:SetAlpha(0)
    frame:Show()
    self:Play(frameAnim)
    
    -- Staggered wedges
    if wedges then
        self:StaggeredEntrance(wedges, 0.02, duration * 0.6)
    end
    
    -- Center button
    if centerButton then
        local centerAnim = self:CreateAnimation(centerButton, duration * 0.5, Geometry.Easing.easeOutQuart,
            function(target, progress)
                target:SetScale(0.8 + 0.2 * progress)
                target:SetAlpha(progress)
            end
        )
        centerButton:SetScale(0.8)
        centerButton:SetAlpha(0)
        centerButton:Show()
        self:Play(centerAnim)
    end
end

-- Menu close animation
function Animations:AnimateMenuClose(frame, wedges, centerButton, duration, onComplete)
    duration = duration or 0.15
    local completed = 0
    local total = 1 + (wedges and #wedges or 0) + (centerButton and 1 or 0)
    
    local function checkComplete()
        completed = completed + 1
        if completed >= total and onComplete then
            onComplete()
        end
    end
    
    -- Frame fade + scale
    local frameAnim = self:CreateAnimation(frame, duration, Geometry.Easing.easeInQuart,
        function(target, progress)
            target:SetScale(1 - 0.1 * progress)
            target:SetAlpha(1 - progress)
        end,
        checkComplete
    )
    self:Play(frameAnim)
    
    -- Wedges
    if wedges then
        for _, wedge in ipairs(wedges) do
            local wedgeAnim = self:CreateAnimation(wedge, duration, Geometry.Easing.easeInQuart,
                function(target, progress)
                    target:SetScale(1 - 0.5 * progress)
                    target:SetAlpha(1 - progress)
                end,
                checkComplete
            )
            self:Play(wedgeAnim)
        end
    end
    
    -- Center button
    if centerButton then
        local centerAnim = self:CreateAnimation(centerButton, duration, Geometry.Easing.easeInQuart,
            function(target, progress)
                target:SetScale(1 - 0.2 * progress)
                target:SetAlpha(1 - progress)
            end,
            checkComplete
        )
        self:Play(centerAnim)
    end
end

-- Easing functions (also in Geometry, duplicated for convenience)
Animations.Easing = Geometry.Easing