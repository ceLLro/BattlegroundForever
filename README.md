# Battleground Forever

Report incoming enemies to your battleground team with two mouse-driven radial wheels. Pick an objective, choose the enemy count, and send a callout like `Stables 3` to Instance Chat. Built for **World of Warcraft: Forever** 1.60.1 (interface 16001).

**Version 1.0** · **Author Sickness Giver** · **Last updated 2026-12-19**

## Install

1. Copy the addon into `World of Warcraft/_forever_/Interface/AddOns/BattlegroundForever/`. Place `BattlegroundForever.toc` and the `Assets`, `Battlegrounds`, `Core`, `RadialMenu`, `Sync`, and `UI` directories directly inside it.
2. Launch WoW Forever and enable **Battleground Forever** in the AddOns list. Use `/reload` to load an update to an already installed copy.
3. Hover over the logo in your minimap's addon tray or WoW's AddOn Compartment to see **Battleground Forever**. Click it or type `/bgf` to open the standalone settings window. On the default minimap, you can drag the **BF** icon around the rim.

## Make a callout

1. Middle-click in a supported battleground to open the objective wheel.
2. Aim at an objective's name to open the count wheel.
3. Aim at `1`, `2`, `3`, `4`, or `5+` and left-click. With the default delivery setting, this sends the callout on that click.

Right-click or press Esc to cancel. If the count wheel opens away from your cursor, return to its center before aiming. The confirm press and release must land in the same count segment.

The wheel detects your active match automatically. In Warsong Gulch, both the live and test wheels show Warsong Gulch objectives.

## Practice and customize

Open **Appearance** or **Practice** to inspect both wheels without sending chat. Hover over a segment in **Objectives**, switch to **Counts**, and hover over a number to see the configured message. The preview scales to fit the window. Use **Test locally** to try the full-size wheel.

Choose a **Practice map** in the footer. During a match, **Active map** shows the detected battleground. Your practice selection returns when you leave.

- In **Practice**, **Test locally** prints to your own chat window. **Test via /say** sends one message prefixed with `[Test]` to nearby players after you confirm a count. The window can return to the same tab and map after a test, with the result in **Last test**.
- In **Controls**, choose the open and confirm buttons, practice timing, and chat delivery. **Prepare a draft** puts the callout into the chat box for you to review and send.
- In **Appearance**, turn on **Objective icons** to restore the illustrated segments. The default wheel shows names over a shared backdrop. Two-word names such as Gold Mine stack on the wheel and stay on one line in chat. You can also adjust wheel size, position, animation, colors, number size, and dimming. **Reset styling** restores the default look and keeps your templates.
- In **Messages**, edit each count's shared template or override it for one objective. Press Tab or Shift+Tab to move between counts. Empty fields show the inherited template in muted text. Each row previews the result and warns when it exceeds 240 bytes. Use `{objective}`, `{count}`, `{battleground}`, or `{abbr}`. The default is `{abbr} {count}`. For example, `{objective} needs help ({count})` becomes `Stables needs help (3)`.
- In **Activity**, review the last seven callouts and practice results, hover for full text, and configure team markers. A **Battleground macro** entry records the secure button click. Instance Chat shows whether WoW delivered it.

### Commands

| Command | Action |
| --- | --- |
| `/bgf` | Open settings |
| `/bgf practice` | Open the practice tab |
| `/bgf test local AV` | Preview Alterac Valley privately |
| `/bgf test say Arathi Basin` | Practice with a labeled `/say` message |
| `/bgf messages` | Open the template editor |
| `/bgf activity` | Open recent callouts |

`/bgf test [local|say] [map]` accepts full map names and the shortcuts below for out-of-match practice. Omit the map outside a match to practice Arathi Basin. Omit the output to use the saved test output setting.

### Map configurations

| Battleground | Shortcut |
| --- | --- |
| Arathi Basin | `AB` |
| Warsong Gulch | `WSG` |
| Alterac Valley | `AV` |
| Darkspear Islands | `DI` |
| Eye of the Storm | `EOTS` |
| Strand of the Ancients | `SOTA` |
| Isle of Conquest | `IOC` |

All seven configurations are available in practice. Live reporting activates when your Forever client exposes a matching battleground.

## Development

- **Maps and visuals**. To add a map, provide its instance ID, UI map ID, shortcut, and ordered objectives. The wheel starts at twelve o'clock and runs clockwise. Each map can have up to 16 segments. [Map definitions](Battlegrounds/Objectives.lua) · [Texture atlas and credits](Assets/Textures/README.md)
- **Chat and settings**. The secure action button loads its callout macros outside combat. Changes to live mouse bindings and messages made during combat apply when combat ends. WoW controls chat delivery and the availability of optional team sync. The addon uses account-wide SavedVariables. [Forever secure buttons](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_FrameXML/SecureTemplates.lua) · [Forever chat API](https://github.com/Gethe/wow-ui-source/blob/forever/Interface/AddOns/Blizzard_APIDocumentationGenerated/ChatInfoDocumentation.lua)
- Run `lua tests/smoke.lua` from the repository root with Lua 5.1. The suite uses mocked frames and chat to exercise launcher tooltips, all seven preview maps, both wheel stages, cancellation, templates, and secure click logic. Verify delivery by sending a callout in a live match and checking Instance Chat.

Inspired by [BG Defender](https://www.curseforge.com/wow/addons/bg-defender).
