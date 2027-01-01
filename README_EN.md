# D4keyHelp

<div align="center">

[简体中文](README.md) · **English**

</div>

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![AutoHotkey](https://img.shields.io/badge/AutoHotkey-v2.0-green.svg)](https://www.autohotkey.com/)
[![Release](https://img.shields.io/github/v/release/duzefu/D4keyHelp?label=Release)](https://github.com/duzefu/D4keyHelp/releases)

A **Diablo IV** keyboard/mouse macro tool with a GUI and customizable profiles. Built on AutoHotkey v2.0; all hotkeys only work while the Diablo IV window is active.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/main-en-dark.png" />
  <source media="(prefers-color-scheme: light)" srcset="docs/images/main-en-light.png" />
  <img alt="D4 Key Helper's two-column window with Split LMB, Auto repeat for interaction, and HP-based potions enabled in an example profile" src="docs/images/main-en-light.png" />
</picture>

Full-size screenshots · [Light theme](docs/images/main-en-light.png) · [Dark theme](docs/images/main-en-dark.png)

**Demo video** (1 min 38 s). The video shows an earlier version. See the screenshot above for the current layout.

https://github.com/user-attachments/assets/26f0ba7f-a3bc-4468-b734-fce76c4f680c

---

## Table of Contents

- [Quick Start](#quick-start)
- [UI Overview](#ui-overview)
- [Hotkeys](#hotkeys)
- [Features](#features)
- [Limitations](#limitations)
- [About](#about)

---

## Quick Start

### Option 1: Download the exe (recommended, no AHK needed)

Grab `D4keyHelp.exe` from [Releases](https://github.com/duzefu/D4keyHelp/releases) and double-click it.

### Option 2: Run from source

1. Install the **latest AutoHotkey v2.0** (note: **not** the more common v1.3, the two are incompatible)
2. Double-click `D4keyHelp.ahk`

### Three steps to get going

1. In the upper-left **Skills** panel, pick a **Mode** and an **Interval** for each skill.
2. Switch back to the game and press **F1** to start (press it again to stop)
3. Your settings are saved automatically and restored on the next launch

---

## UI Overview

Switch between four profiles at the top. **Skills** and **Auto potion** are on the left, with **Actions** and **Tools** on the right. Check an action to enable it. The bottom bar shows the macro status, toggle key, and save and start controls. On smaller displays, use the scrollbars to reach the remaining controls.

Use the top-right buttons to switch themes or change the language (Chinese by default, or English). Both actions reload the script, so stop the macro first.

### 1. Skills

Six rows: **Skill 1–4** + **LMB skill** + **RMB skill**. Each row has:

| Column | Description |
| --- | --- |
| Key | Skills 1-4 accept any key; the mouse skill rows default to the left/right mouse button, but you can type any key name (e.g. `5`, `XButton1`) to rebind them, and pick LMB/RMB from the dropdown to switch back |
| Mode | `Off` / `Repeat` / `Keep buff` / `Hold` |
| Interval (ms) | Time between two triggers, 300 by default |
| Delay (ms) | Delay between press and release, 10 by default |
| Random delay | Adds random jitter to the delay, on by default |

How the modes differ:

- **Repeat** — triggers over and over at a fixed interval, good for damage skills
- **Keep buff** — watches the skill icon and only re-casts once the buff has dropped, instead of mashing the key
- **Hold** — keeps the key held down, good for channeled skills

#### Split LMB

In Diablo IV, open **Options → Controls → Key Bindings** and uncheck **Combine Move / Interact / Basic Skill Slot**. For example, bind Move & Interact to LMB and Basic Skill to `5`. Stop the macro, enable **Split LMB**, match **Basic skill** and **Interact** to your game bindings, and choose a skill strategy. The helper leaves game settings unchanged.

- **Keep casting** (default) keeps skills and potions running. Holding the interact key suspends force move, automatic mouse movement and the macro's Shift until release.
- **Pause macro** pauses combat immediately on press. Releasing the key starts a configurable delay (500 ms by default). Pressing again resets the countdown.
- **Auto repeat** sends the interact key at the selected interval (300 ms by default, adjustable from 20 to 60000 ms). It skips repeats while you hold the interact key or Shift and stops when you pause or stop the macro or switch away from the game.
- Select a mouse button or type a single key name such as `F` or `XButton1`. This key takes precedence over **Pause on click**. Repeating LMB clicks at the cursor and may move your character or click menus. For interaction alone, bind a dedicated interact key in both the game and the helper.
- Each profile stores both bindings. Turning Split LMB off restores the previous LMB skill key. Turning it back on restores your split settings.

### 2. Actions, Auto potion, and Tools

| Feature | Default key | Default interval | Description |
| -------- | --- | -------- | ----------------------- |
| Hold Shift | —   | —        | Every macro key press is sent with Shift (attack in place) |
| Dodge | Space | 1000 ms  | Automatic dodge |
| Auto potion | Q | 15000 ms | Check **Enable** in the lower left and select **Timed** or **Based on HP** |
| Skip if shielded | —   | —        | A shield covering the globe hides your real HP: checked = skip (default), unchecked = drink anyway |
| Force move | ``` | 50 ms    | Automatic force move |
| Auto mouse move | —   | 1000 ms  | Six-point screen movement pattern, for AFK compass farming |
| Pause on click | —   | 3000 ms  | Pauses the macro for a while after you click manually, handy for looting or using the UI |
| Compass mode | —   | 65000 ms | Clicks the offering at your feet on a timer to start the next run automatically |
| Upgrade rares | —   | —        | Also upgrades rare items to Legendary while auto-transmuting |
| Test globe | —   | —        | Detects the globe once, 3 seconds after clicking (time to switch back to the game); the result shows up in the status bar below |
| HP threshold | —   | 50 %     | Drink only below this HP percentage (50 is exactly the middle of the globe) |
| Debug log | —   | —        | When off, nothing is logged; the adjacent **Clear log** deletes the existing logs |

### 3. Bottom Bar

- **Status**: Not running / Running / Paused / Temp paused
- **Toggle key**: can be a keyboard hotkey, or Middle / Side 1 / Side 2 mouse button (left and right buttons are not allowed)
- **Start/Stop** button: turns into a red "Stop" while running
- **Save settings**: manual save; changing a control also auto-saves, and the settings are saved once more on exit

### 4. Profiles

The top of the window holds four independent profiles, **Profile 1–4** by default; click one to switch, **right-click a profile name to rename it**. Everything is saved automatically and restored on the next launch. Profiles you have not renamed follow the UI language.

---

## Hotkeys

> Every hotkey only works while the Diablo IV window is active.

| Hotkey | Action |
| :---: | --- |
| **F1** | Start / stop the combat macro (rebindable from the bottom bar) |
| **F3** | Auto transmute; press again while running to cancel |
| **Tab** | Press once to open the map and pause the macro. Release and press again to close the map and resume. Holding Tab counts as one press. |
| **LMB / RMB** | With **Pause on click** enabled, a manual click pauses the macro temporarily |

---

## Features

### F3 auto transmute

At the **Horadric Cube** screen, press F3: it scans the item grid at the bottom right, identifies Legendary items by the orange/red glow on their border, skips Rare (yellow), Magic (blue) and empty slots, then right-clicks each Legendary in turn and clicks transmute/reforge. Press F3 again at any time to cancel.

### Upgrade rares

When ticked, auto transmute handles rare items first: it adds an affix to the rare (or randomly rerolls one if it already has four), upgrades it to Legendary, and then transmutes it.

### Keep buff

Watches the skill icon to see whether the buff is still up, and only re-casts once it has dropped. **Only verified at 2K resolution** so far, and it requires the in-game UI to have the action bar centered at the bottom. Other resolutions should work in theory but are untested — verify for yourself.

### Auto potion

Check **Enable** in the lower-left **Auto potion** panel, then set the key, mode, and interval. Disabling the feature preserves the profile settings. **Test globe** works even when auto potion is off. Click it and switch back to the game within three seconds. The test itself never presses the potion key.

- **Timed** (default) presses the key at the chosen interval. The HP threshold and shield option are disabled.
- **Based on HP** checks the globe at the chosen interval. Selecting this mode manually changes intervals above 5000 ms to 1500 ms. Re-enabling the feature or loading a profile keeps the saved interval.

In **Based on HP** mode, the helper estimates HP in three steps.

1. It locates the orb center and the liquid level on its own, with no manual point picking
2. The liquid level is converted into an HP percentage, matching how the globe reads in-game
3. The potion key is only pressed below the **HP threshold**; pressing it at high HP does nothing anyway, so no potions are wasted

A few notes:

- **Threshold**: 50% is exactly the middle line of the globe. Raise it to drink earlier (70%, say), lower it to save potions
- **Interval**: setting the potion interval to 1000–2000 ms is recommended
- **Shields**: a shield covering the globe hides the real HP. "Skip if shielded" is on by default because the shield is already absorbing damage; if your build keeps a shield up permanently, untick it and the macro will drink as usual
- When the globe cannot be detected (covered by UI, not in game, …) it falls back to the original "drink on a timer" behaviour instead of skipping potions

### Auto mouse move + Compass mode

**Auto mouse move** was made for the compass: combined with force move, it walks you in circles so you collect souls and fight automatically. As long as a teammate picks the offering, you can AFK the whole run.

**Compass mode** was originally designed to pick the offering fully automatically: about once a minute of fighting it clicks the offering at your feet and starts the next run by itself. This only suits builds that need no positioning and are immune to everything, otherwise it will cause trouble.

Illustration

---

## Limitations

- Requires **AutoHotkey v2.0**; incompatible with v1.3
- The pixel-detection features (Keep buff, auto transmute) are tuned for a **2K resolution** and the default UI layout
- HP check derives the globe's position from the screen size; other resolutions should work but are untested. If detection looks off, click **Test globe** and check the result in the status bar
- All hotkeys **only work while the Diablo IV window is active**; the macro pauses automatically when you switch away
- The helper tracks Tab presses and cannot see whether the map is open. Closing it with Esc or the mouse can put the macro out of sync. If the macro stays paused after you close the map, press the start/stop hotkey (F1 by default) to stop it, then press again to restart.

---

## About

### Background

It started as an attempt to tweak [@WeijieH/D3keyHelper](https://github.com/WeijieH/D3keyHelper), but no matter how I changed it, AHK 1.3 had a weird "mouse gets stuck" issue in Diablo IV (pressing F1 to pause could leave the mouse frozen while the macro kept running). Porting it to AHK 2.0 made the problem disappear. I didn't feel like porting the old macro to AHK 2.0 either, so I just wrote a small one — this is it.

### Notes

1. This script uses pixel sampling (for the Keep buff feature); I have no idea whether it can get you banned
2. Personally I have played several seasons without ever being banned (Steam, international server), including heavy use of overlays, so I don't think a ban is likely
3. That said, a mouse macro like this is often worse than a controller macro — anyone who has used Steam's controller macros will know what I mean — so it isn't all that powerful either

### License

[MIT](https://opensource.org/licenses/MIT)

---

## Star History

<a href="https://star-history.com/#duzefu/D4keyHelp&Date">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=duzefu/D4keyHelp&type=Date&theme=dark" />
    <source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=duzefu/D4keyHelp&type=Date" />
    <img alt="Star History Chart" src="https://api.star-history.com/svg?repos=duzefu/D4keyHelp&type=Date" />
  </picture>
</a>
