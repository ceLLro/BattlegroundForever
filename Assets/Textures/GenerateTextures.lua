-- BGDefenderRadial Texture Generator
-- Run this in-game (via /run or DevTools) to generate placeholder textures
-- Creates textures using WoW's built-in texture APIs

local TextureGenerator = {}

-- Generate a simple solid color texture with optional gradient
function TextureGenerator:CreateSolidTexture(name, width, height, r, g, b, a, gradient)
    local texture = CreateFrame("Frame"):CreateTexture(name, "ARTWORK")
    texture:SetSize(width, height)
    
    if gradient then
        -- Create gradient using multiple texture layers or vertex colors
        texture:SetColorTexture(r, g, b, a)
        texture:SetGradient("HORIZONTAL", CreateColor(r, g, b, a), CreateColor(r*0.5, g*0.5, b*0.5, a))
    else
        texture:SetColorTexture(r, g, b, a)
    end
    
    return texture
end

-- Create wedge-shaped texture (pie slice)
function TextureGenerator:CreateWedgeTexture(name, size, angleStart, angleEnd, r, g, b, a)
    -- WoW doesn't support arbitrary polygon textures directly
    -- This creates a square texture with a wedge mask
    local texture = CreateFrame("Frame"):CreateTexture(name, "ARTWORK")
    texture:SetSize(size, size)
    texture:SetColorTexture(r, g, b, a)
    
    -- Note: For actual wedge shapes, you'd need a mask texture or pre-made TGA
    return texture
end

-- Generate all placeholder textures for the addon
function TextureGenerator:GenerateAll()
    local textures = {}
    
    -- 1. Radial Background (512x512) - Dark circular with vignette
    textures.background = self:CreateSolidTexture("BGDR_RadialBG", 512, 512, 0, 0, 0, 0.85, true)
    
    -- 2. Vignette (512x512) - Radial gradient
    textures.vignette = self:CreateSolidTexture("BGDR_Vignette", 512, 512, 0, 0, 0, 0.5, true)
    
    -- 3. Wedge Normal (256x256) - Dark wedge
    textures.wedgeNormal = self:CreateSolidTexture("BGDR_WedgeNormal", 256, 256, 0.15, 0.15, 0.15, 0.9)
    
    -- 4. Wedge Highlight (256x256) - Gold highlight
    textures.wedgeHighlight = self:CreateSolidTexture("BGDR_WedgeHighlight", 256, 256, 1, 0.8, 0, 0.6)
    
    -- 5. Wedge Selected (256x256) - Bright gold
    textures.wedgeSelected = self:CreateSolidTexture("BGDR_WedgeSelected", 256, 256, 1, 0.9, 0.3, 0.8)
    
    -- 6. Center Normal (128x128) - Dark circle
    textures.centerNormal = self:CreateSolidTexture("BGDR_CenterNormal", 128, 128, 0.2, 0.2, 0.2, 0.9)
    
    -- 7. Center Highlight (128x128) - Red
    textures.centerHighlight = self:CreateSolidTexture("BGDR_CenterHighlight", 128, 128, 0.5, 0.1, 0.1, 0.8)
    
    -- 8. Divider (256x4) - Thin line
    textures.divider = self:CreateSolidTexture("BGDR_Divider", 256, 4, 0.3, 0.3, 0.3, 0.5)
    
    -- 9. Pointer (64x64) - Gold arrow
    textures.pointer = self:CreateSolidTexture("BGDR_Pointer", 64, 64, 1, 0.8, 0, 1)
    
    print("|cff00ff00BGDefenderRadial:|r Generated " .. #textures .. " placeholder textures")
    print("Note: These are runtime textures. For persistent custom art, create TGA files.")
    
    return textures
end

-- Quick in-game command to test
SLASH_BGDR_GENTEX1 = "/bgdrgentex"
SlashCmdList["BGDR_GENTEX"] = function()
    TextureGenerator:GenerateAll()
end

-- Export for addon use
_G.BGDR_TextureGenerator = TextureGenerator