# BG Defender Radial - Embedded Libraries

This folder is for embedded libraries. The addon is designed to work with or without Ace3 libraries.

## Optional Libraries

If you want to use AceConfig for the settings panel, place the following libraries here:

### Ace3 Libraries (optional)
- AceAddon-3.0
- AceConfig-3.0
- AceConfigDialog-3.0
- AceConsole-3.0
- AceDB-3.0
- AceEvent-3.0
- AceHook-3.0
- AceLocale-3.0
- AceTimer-3.0
- LibStub

### Installation
1. Download from https://www.wowace.com/projects/ace3
2. Extract and place each library folder in this directory
3. Add to TOC file (already included in BGDefenderRadial.toc)

### Without Libraries
The addon includes fallback implementations for:
- Settings panel (native Blizzard options)
- Database (custom with macro workaround)
- Event handling (native)
- Timers (C_Timer)

## Recommended
For the best experience, embed Ace3 libraries. The addon will automatically detect and use them if available.