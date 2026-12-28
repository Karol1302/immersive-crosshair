# Immersive Crosshair

A small crosshair mod for Cyberpunk 2077. Hide the crosshair, use a dot, or keep the game's reticle for the weapons you choose.

By default, regular guns have no crosshair, Smart weapons keep their reticle, and a dot normally appears when aiming with throwables or two weapons. Melee weapons, fists and arm cyberware start with no reticle.

**Download:** [Immersive Crosshair on Nexus Mods](https://www.nexusmods.com/cyberpunk2077/mods/39139)

## Requirements

- [Cyber Engine Tweaks](https://www.nexusmods.com/cyberpunk2077/mods/107)
- [Native Settings UI](https://www.nexusmods.com/cyberpunk2077/mods/3518) for the in-game menu and custom colors. Without it, other settings still work, and colors use the game's defaults.

## Install and configure

Install the ZIP with Vortex or extract it into your game folder. Install updates the same way. Other mod managers may work but haven't been tested.

Open **Mods → Immersive Crosshair** to change weapon settings, profiles, colors and opacity. The game reticle and dot have separate color and opacity settings, including optional colors for enemies.

For regular pistols, **Dot** shows a dot from the hip and follows the game's crosshair while aiming. Other firearm types also offer **Dot Hip / Vanilla ADS**. The shared Single Firearms setting overrides individual firearm choices unless set to **By Weapon Type**.

To uninstall, disable the mod in Vortex or delete the `immersive_crosshair` folder from `bin/x64/plugins/cyber_engine_tweaks/mods/`. Back up its `config.json` first if you want to keep your settings.

## Compatibility

Tested during development on game versions 2.5 and 2.5.1. Older versions haven't been tested. Other crosshair mods may conflict.

Native dual wield, [Dual Wield Anything and Everything](https://www.nexusmods.com/cyberpunk2077/mods/35667) and [Expanded Dual Wielding](https://www.nexusmods.com/cyberpunk2077/mods/35626) have had some in-game testing. Not every combination has been checked.

With either supported dual-wield mod, the more visible weapon setting wins: **Vanilla > Dot > None**. If something looks wrong, try **General → Restore Defaults**, then set up your weapons again. This resets your settings.

## Build

Run this from the project folder in PowerShell:

```powershell
.\scripts\Build-Package.ps1
```

The installable ZIP will be in `dist/`. Run `luajit tests/test.lua` for offline tests.

Found a bug or have an idea? Please share your game and mod versions, weapon, settings and steps to reproduce it.
