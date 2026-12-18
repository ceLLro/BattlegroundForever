# BG Defender Radial - Custom Textures

Place the following texture files in this directory. All textures should be power-of-2 dimensions (e.g., 256x256, 512x512) with transparency support (TGA or PNG format).

## Required Textures

### Background & Frame
- **RadialBG.tga** - Main background texture (512x512)
  - Dark semi-transparent circular background with vignette
  - Used as the base layer of the radial menu

- **Vignette.tga** - Vignette overlay (512x512)
  - Radial gradient from transparent center to dark edges
  - Blend mode: BLEND

### Wedges
- **WedgeNormal.tga** - Default wedge state (256x256)
  - Dark semi-transparent wedge shape
  - 12 o'clock position, pointing outward

- **WedgeHighlight.tga** - Hover highlight (256x256)
  - Gold/amber glow effect for mouseover
  - Blend mode: ADD

- **WedgeSelected.tga** - Selected state (256x256)
  - Brighter gold highlight for confirmed selection
  - Blend mode: ADD

### Center Button
- **CenterNormal.tga** - Center button default (128x128)
  - Circular button with "X" or cancel icon
  - Dark semi-transparent

- **CenterHighlight.tga** - Center button hover (128x128)
  - Red highlight for cancel action
  - Blend mode: ADD

### Dividers & Pointer
- **Divider.tga** - Wedge divider lines (256x4)
  - Thin line for separating wedges
  - Dark semi-transparent

- **Pointer.tga** - Direction pointer (64x64)
  - Arrow/triangle pointing outward
  - Gold color

## Texture Coordinates

All wedge textures should be oriented with the wedge pointing UP (12 o'clock) in the texture file. The addon will rotate them appropriately using `SetRotation()`.

## Color Scheme (for reference)

- Background: Black @ 85% opacity
- Wedge Normal: Dark gray @ 90% opacity
- Highlight: Gold (1.0, 0.8, 0.0) @ 60% opacity
- Selected: Bright gold (1.0, 0.9, 0.3) @ 80% opacity
- Center Normal: Dark gray @ 90% opacity
- Center Highlight: Red (0.5, 0.1, 0.1) @ 80% opacity
- Dividers: Dark gray @ 50% opacity
- Pointer: Gold (1.0, 0.8, 0.0) @ 100% opacity

## Fallback

If custom textures are not found, the addon will automatically fall back to Blizzard default textures.