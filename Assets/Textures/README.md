# Wheel texture

`Wheel.tga` is a 512 by 512 BGRA atlas. Tile one is a solid disk for the wheel hub. The remaining tiles are single clockwise wheel segments for wheels of two to sixteen items. The renderer rotates and tints each segment independently.

Run `node Assets/Textures/GenerateTextures.cjs` to rebuild the atlas. The addon loads the checked-in texture directly.

## Addon logo

`Logo.tga` is a 256 by 256 BGRA export of the supplied `LOGO.webp`. It appears in the settings header and as the AddOns list icon.

## Battlefield backdrop

`BattlefieldBackdrop.tga` is an original backdrop made with the built-in ImageGen tool. The 512 by 512 BGRA export fades its circular edge into the game world. Both radial wheels share this texture.

### ImageGen prompt

> Use case: stylized-concept. Asset type: square background texture behind a circular game UI wheel. Create an original, atmospheric fantasy battlefield at dusk viewed from a high, almost overhead ridge. A misty valley, a ruined stone watchtower, low battlements, two small plain cloth banners near the outer thirds, and a worn road suggest a medieval capture-point battleground. Blue-black slate, restrained desaturated teal fog, a few dim warm embers. Use painterly environmental concept art with readable broad shapes at thumbnail size. Keep the middle and most of the annular area dark and low-detail so white text laid over it stays legible. Fill the entire square with landscape, with the most relevant terrain within the central circular crop. No text, numbers, UI, logos, icons, frames, characters or visible combat.

## Objective icons

`ObjectiveIcons.tga` is a 512 by 1024 BGRA atlas with 32 illustrated 128 by 128 tiles. The two sheets were made with the built-in ImageGen tool and packed in the order listed in `Battlegrounds/Objectives.lua`. Each illustration is cropped to fill its segment. The alpha in `Wheel.tga` masks the illustration to the wheel's shape.

### ImageGen prompts

> Use case: game-ui. Asset type: a single square sprite atlas with exactly 4 columns by 4 rows (16 square icons), aligned on exact quarters. No borders, text, letters, labels, watermarks or guides. Each tile has its own centered, large, readable fantasy location illustration, clearly separated by deep navy margins. Fill the entire tile with the same dark midnight blue background; never let artwork cross cell borders. Tiny HUD icon readability, clear soft-lit shapes with warm highlights, dark edges, painted medieval fantasy, original art. Match scale and treatment across tiles. Arrange subjects left to right with precise rows:
> Row 1: a timber water-powered lumber mill with an exposed saw wheel and stacked logs; an open-front timber stable building with three horse stalls and one horse visible; a medieval blacksmith forge with orange fire and anvil; a farm with a red timber barn and golden wheat.
> Row 2: a timber-shored gold mine entrance with a cart of gold; a gray stone mountaintop graveyard with several headstones; a squat square stone bunker with arrow slits; a tall gray fortified watchtower with a torchlit door.
> Row 3: a wooden dock over blue water with mooring posts; a fortified keep with a bright blue banner; a spiked dark fortified keep with a bright red banner; a workshop with timber roof, workbench and large brass cog.
> Row 4: a large industrial hangar with open doors and a tethered balloon visible; a pipe-covered oil refinery with a chimney; a stepped stone quarry with cut blocks; a central capture-point flag on a circular stone platform.

> Use case: game-ui. Asset type: a single square sprite atlas with exactly 4 columns by 4 rows (16 square icons), aligned on exact quarters. No borders, text, letters, labels, watermarks or guides. Each tile has its own centered, large, readable fantasy location illustration, clearly separated by deep navy margins. Fill the entire tile with the same dark midnight blue background; never let artwork cross cell borders. Tiny HUD icon readability, clear soft-lit shapes with warm highlights, dark edges, painted medieval fantasy, original art. Match scale and treatment across tiles. Arrange subjects left to right with precise rows:
> Row 1: a fortified dark-stone arched gate with emerald-green door; a fortified dark-stone arched gate with sapphire-blue door; a fortified dark-stone arched gate with amethyst-purple door; a fortified dark-stone arched gate with crimson-red door.
> Row 2: a fortified dark-stone arched gate with golden-yellow door; an ancient chamber with a golden relic on a pedestal between columns; a medieval stone infirmary with glowing windows and a simple cream medical cross; a snow-covered wooden mountain relief hut with an open door and warm firelight.
> Row 3: a slim ivory mage tower with blue arcane lights and a conical roof; broken pale crystalline alien ruins glowing blue; wrecked iron machinery with green fire; a red-and-gold slender elven tower with a pointed spire.
> Row 4: a campsite with two canvas tents and an orange campfire; old collapsed stone wall with weathered columns; a wrecked medieval ship at a blue rocky cove; an open grass clearing with two distant pennants.
