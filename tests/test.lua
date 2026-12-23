package.path = "src/?.lua;" .. package.path

local Config = require("config")
local Rules = require("rules")
local Weapon = require("weapon_classifier")
local Hud = require("hud_controller")
local Settings = require("settings")
local GameState = require("game_state")
local Logger = require("logger")
local passed = 0

local function expect(expected, actual, label)
    assert(expected == actual, string.format("%s: expected %s, got %s", label, tostring(expected), tostring(actual)))
    passed = passed + 1
end

local function weapon(id, kind, evolution)
    return { id = id, weaponType = kind, evolution = evolution }
end

local power = weapon("power", "pistol", "power")
local tech = weapon("tech", "shotgun", "tech")
local smart = weapon("smart", "smg", "smart")
local melee = weapon("melee", "melee")
local fists = weapon("fists", "fists")
local gorilla = weapon("gorilla", "gorillaArms")
local sniper = weapon("sniper", "sniperRifle", "power")
local knife = weapon("knife", "throwing")
local unknown = weapon("unknown", "unknown", "power")
local function state(right, left, ads, dual, context)
    return { active = true, drawn = right ~= nil or left ~= nil, right = right, left = left, ads = ads, dual = dual, context = context }
end

expect(false, GameState.hasDualMod(function() return nil end), "No companion mod")
expect(true, GameState.hasDualMod(function(name) if name == "DualWieldEverything" then return { enabled = true } end end), "Detect Dual Wield Anything and Everything")
expect(false, GameState.hasDualMod(function(name) if name == "DualWieldEverything" then return { enabled = false } end end), "Ignore disabled Dual Wield Anything and Everything")
expect(true, GameState.hasDualMod(function(name) if name == "ExpandedDualWielding" then return { config = {} } end end), "Detect Expanded Dual Wielding")
expect(true, GameState.hasDualMod(function(name)
    if name == "DualWieldEverything" then error("unavailable") end
    return { config = {} }
end), "Unavailable companion lookup does not block the other one")

local config = Config.defaults()
local betaConfig = Config.normalize({ schemaVersion = 12, dualModWeaponTypes = false,
    weaponType = { pistol = "dot" }, general = { dual = "dotAds" } })
expect(nil, betaConfig.dualModWeaponTypes, "Remove retired dual-wield mod switch")
expect("dot", betaConfig.weaponType.pistol, "Keep weapon choices when removing the switch")
expect("dotAds", betaConfig.general.dual, "Keep the normal dual rule when removing the switch")
expect(100, config.opacity, "Default keeps native opacity")
expect("off", config.crosshairOverride, "Crosshair override is off by default")
expect("off", Config.normalize({ crosshairOverride = "invalid" }).crosshairOverride, "Reject invalid crosshair override")
expect(100, Config.normalize({ opacity = 200 }).opacity, "Reject invalid opacity")
expect(nil, Config.normalize({ schemaVersion = 7, color = "red" }).color, "Retire the old color setting")
local cyberware = {
    GetWeaponRecord = function() return {
        ItemType = function() return { Type = function() return { value = "Cyb_MantisBlades" } end } end,
        Evolution = function() return nil end,
    } end,
}
expect(true, Weapon.describe(cyberware, "mantis").metadataReady, "Known arm cyberware can cache missing evolution metadata")
for _, kind in ipairs({ "fists", "melee", "gorillaArms", "mantisBlades", "monowire", "launcher" }) do
    expect("none", config.weaponType[kind], "Default hides " .. kind)
end
for _, row in ipairs({
    { "Power hip", state(power, nil, false, false), "none" },
    { "Power ADS", state(power, nil, true, false), "none" },
    { "Tech hip", state(tech, nil, false, false), "none" },
    { "Tech ADS", state(tech, nil, true, false), "none" },
    { "Smart hip", state(smart, nil, false, false), "vanilla" },
    { "Smart ADS", state(smart, nil, true, false), "vanilla" },
    { "Dual hip", state(power, tech, false, true), "none" },
    { "Dual ADS", state(power, tech, true, true), "dot" },
    { "Unconfirmed pair", state(power, tech, true, nil), "vanilla" },
    { "Inactive left Smart", state(power, smart, false, false), "none" },
    { "Left Smart uses Dual Wield", state(power, smart, false, true), "none" },
    { "Right Smart uses Dual Wield", state(smart, power, false, true), "none" },
    { "Smart pair ADS uses the same dot", state(smart, power, true, true), "dot" },
    { "Holstered", state(nil, nil, false, false), "vanilla" },
    { "Unknown metadata", state(unknown, tech, true, true), "dot" },
    { "Melee", state(melee, nil, true, false), "none" },
    { "Gun plus melee", state(melee, power, true, true), "dot" },
    { "Vision", state(smart, nil, true, false, "vision"), "vanilla" },
    { "Sniper hip", state(sniper, nil, false, false), "none" },
    { "Sniper ADS always follows the game", state(sniper, nil, true, false), "vanilla" },
    { "Equipped fists", state(fists, nil, false, false), "none" },
    { "Gorilla Arms default", state(gorilla, nil, false, false), "none" },
    { "Vehicle", state(power, nil, true, false, "vehicle"), "vanilla" },
    { "Throwing weapon hip", state(knife, nil, false, false), "none" },
    { "Throwing weapon ADS", state(knife, nil, true, false), "dot" },
}) do
    expect(row[3], Rules.evaluate(row[2], config), row[1])
end

local pair = state(power, smart, false, true)
do
    local cfg = Config.defaults()
    local modPair = state(power, tech, false, true)
    modPair.dualMod = true
    local ranks = { "none", "dot", "vanilla" }
    for i, pistolMode in ipairs(ranks) do
        for j, shotgunMode in ipairs(ranks) do
            cfg.weaponType.pistol, cfg.weaponType.shotgun = pistolMode, shotgunMode
            expect(ranks[math.max(i, j)], Rules.evaluate(modPair, cfg), "Compare both weapon modes")
            local swapped = state(tech, power, false, true)
            swapped.dualMod = true
            expect(ranks[math.max(i, j)], Rules.evaluate(swapped, cfg), "Comparison is independent of hand order")
        end
    end
    cfg.weaponType.pistol, cfg.weaponType.smart = "dot", "vanilla"
    local mixed = state(power, smart, false, true)
    mixed.dualMod = true
    expect("vanilla", Rules.evaluate(mixed, cfg), "Smart Vanilla wins over pistol Dot")
    cfg.weaponType.smart = "none"
    expect("dot", Rules.evaluate(mixed, cfg), "Pistol Dot wins over Smart None")
    local single = state(power, smart, false, false)
    single.dualMod = true
    expect("dot", Rules.evaluate(single, cfg), "An inactive offhand does not activate pair rules")
    local modded = state(power, unknown, false, true)
    modded.dualMod = true
    cfg.weaponType.unknown = "vanilla"
    expect("vanilla", Rules.evaluate(modded, cfg), "Unknown weapon uses the configured fallback")
    mixed.dualMod = false
    expect("none", Rules.evaluate(mixed, cfg), "Without a companion use the shared dual rule from hip")
    mixed.ads = true
    expect("dot", Rules.evaluate(mixed, cfg), "Without a companion use the shared dual rule during ADS")
    mixed.dualMod = true
    local scoped = state(power, sniper, true, true)
    scoped.dualMod = true
    expect("vanilla", Rules.evaluate(scoped, cfg), "Protect sniper ADS in mixed pairs")
    scoped.ads, scoped.reticleAiming = false, true
    expect("vanilla", Rules.evaluate(scoped, cfg), "Protect sniper scope during ADS exit")
    cfg.weaponType.pistol, cfg.general.throwing = "none", "dotAds"
    local thrown = state(power, knife, false, true)
    thrown.dualMod = true
    expect("none", Rules.evaluate(thrown, cfg), "Throwing rule resolves separately from hip")
    thrown.ads = true
    expect("dot", Rules.evaluate(thrown, cfg), "Throwing ADS mode participates in comparison")
    local incomplete = state(power, nil, false, true)
    incomplete.dualMod = true
    expect("vanilla", Rules.evaluate(incomplete, cfg), "Incomplete pair falls back to native HUD")
    mixed.context = "vision"
    expect("vanilla", Rules.evaluate(mixed, cfg), "Special HUD context overrides pair rules")
    cfg.activeProfile = "vanilla"
    expect("vanilla", Rules.evaluate(thrown, cfg), "Vanilla profile overrides pair rules")
end
config.general.throwing = "vanilla"
expect("vanilla", Rules.evaluate(state(knife, nil, true, false), config), "Throwables opt back into the native reticle")
config.general.throwing = "vanillaAds"
expect("vanilla", Rules.evaluate(state(knife, nil, true, false), config), "Vanilla While Aiming uses the native reticle in ADS")
expect("none", Rules.evaluate(state(knife, nil, false, false), config), "Vanilla While Aiming hides hip marks")
config.weaponType.sniperRifle = "dot"
expect("dot", Rules.evaluate(state(sniper, nil, false, false), config), "Sniper dot from the hip")
local exitingScope = state(sniper, nil, false, false)
exitingScope.reticleAiming = true
expect("vanilla", Rules.evaluate(exitingScope, config), "Keep the custom dot out of the scope during aim exit")
config.weaponType.pistol = "dot"
expect("dot", Rules.evaluate(state(power, nil, false, false), config), "Per-type dot from the hip")
expect("vanilla", Rules.evaluate(state(power, nil, true, false), config), "Pistol dot uses native HUD while aiming")
do
    local cfg = Config.normalize({ schemaVersion = Config.schemaVersion, activeProfile = "custom", weaponType = { pistol = "dotHipVanillaAds", shotgun = "none" } })
    expect("dot", cfg.weaponType.pistol, "Migrate beta pistol setting to simplified Dot")
    expect("dot", Rules.evaluate(state(power, nil, false, false), cfg), "Per-type hip dot is visible")
    expect("vanilla", Rules.evaluate(state(power, nil, true, false), cfg), "Per-type ADS follows native HUD")
    local transition = state(power, nil, true, false)
    transition.reticleAiming = false
    expect("none", Rules.evaluate(transition, cfg), "Suppress marks until the ADS HUD state arrives")
    transition.reticleAiming = true
    expect("vanilla", Rules.evaluate(transition, cfg), "Give control to the game after ADS HUD state arrives")
    transition.ads = false
    expect("vanilla", Rules.evaluate(transition, cfg), "Keep native HUD while leaving ADS")
    transition.reticleAiming = false
    expect("dot", Rules.evaluate(transition, cfg), "Restore dot after leaving ADS")
    local mixed = state(power, tech, false, true)
    mixed.dualMod = true
    expect("dot", Rules.evaluate(mixed, cfg), "Mixed pair compares the resolved hip mode")
    mixed.ads = true
    expect("vanilla", Rules.evaluate(mixed, cfg), "Mixed pair compares the resolved ADS mode")
    mixed.dualMod = false
    expect("dot", Rules.evaluate(mixed, cfg), "Native dual wield retains its shared rule")
end
expect("none", Rules.evaluate(pair, config), "Single weapon types do not affect a pair")
config.weaponType.smart = "none"
expect("none", Rules.evaluate(state(smart, nil, true, false), config), "Smart has the same None mode")
config.weaponType.smart = "vanilla"
expect("vanilla", Rules.evaluate(state(smart, nil, true, false), config), "Smart retains exact game behavior as an option")
config.general.single = "dotHipVanillaAds"
expect("vanilla", Rules.evaluate(state(power, nil, true, false), config), "Shared single-weapon aim mode")
expect("dot", Rules.evaluate(state(power, nil, false, false), config), "Shared single-weapon hip mode")
expect("vanilla", Rules.evaluate(state(smart, nil, true, false), config), "Shared single rule includes Smart")
expect("vanilla", Rules.evaluate(state(sniper, nil, true, false), config), "Shared single rule leaves sniper ADS native")
config.weaponType.melee, config.weaponType.fists = "dot", "dot"
expect("vanilla", Rules.evaluate(state(melee, nil, false, false), config), "Melee dot uses the native indicator")
expect("vanilla", Rules.evaluate(state(fists, nil, true, false), config), "Fist dot uses the native indicator")
config.weaponType.gorillaArms = "dot"
expect("dot", Rules.evaluate(state(gorilla, nil, false, false), config), "Gorilla Arms can use the center dot")
config.weaponType.gorillaArms = "vanilla"
expect("vanilla", Rules.evaluate(state(gorilla, nil, false, false), config), "Gorilla Arms can use the native reticle")
config.weaponType.mantisBlades, config.weaponType.monowire, config.weaponType.launcher = "dot", "none", "dot"
expect("dot", Rules.evaluate(state(weapon("mantis", "mantisBlades"), nil, true, false), config), "Mantis has its own rule")
expect("none", Rules.evaluate(state(weapon("wire", "monowire"), nil, true, false), config), "Monowire has its own rule")
expect("dot", Rules.evaluate(state(power, weapon("launcher", "launcher"), false, nil, "launcher"), config),
    "Active launcher rule wins over the right-hand firearm and does not require dual state")
expect("vanilla", Rules.evaluate(state(power, nil, false, false, "cyberwareHud"), config), "Other left-hand cyberware follows the game")
config.special.vehicle = "none"
expect("none", Rules.evaluate(state(smart, nil, true, false, "vehicle"), config), "Vehicle opt-in")
config.enabled = false
expect("vanilla", Rules.evaluate(pair, config), "Disabled")
config.enabled = true
Config.applyProfile(config, "vanilla")
expect("vanilla", Rules.evaluate(pair, config), "Vanilla bypass")
Config.applyProfile(config, "smartOnly")
expect("none", Rules.evaluate(state(power, tech, true, true), config), "Smart Only dual")
expect("none", Rules.evaluate(state(knife, nil, true, false), config), "Smart Only throwing")
expect("none", Rules.evaluate(pair, config), "Smart Only mixed pair uses Dual Wield")

local migrated = Config.normalize({ profile = "adsOnly", enabled = false, debugLogging = true, extra = 42, general = { smart = "bad", extra = "keep" } })
expect(Config.schemaVersion, migrated.schemaVersion, "Schema migration")
expect("custom", migrated.activeProfile, "Removed profile migrates to Custom")
expect(false, migrated.enabled, "False setting survives")
expect(nil, migrated.debug, "Retire legacy diagnostics")
expect(nil, migrated.debugLogging, "Retire legacy diagnostics alias")
local alpha17 = Config.normalize({ schemaVersion = 9, debug = true, activeProfile = "custom", opacity = 55,
    weaponType = { pistol = "dot" }, general = { dual = "dotAds" } })
expect(nil, alpha17.debug, "Remove previously enabled debug logging on upgrade")
expect(55, alpha17.opacity, "Keep opacity on upgrade")
expect("dot", alpha17.weaponType.pistol, "Keep weapon settings on upgrade")
expect("dotAds", alpha17.general.dual, "Keep dual wield settings on upgrade")
expect("none", migrated.weaponType.smart, "Legacy Smart aim-only mode keeps its hip default in the type selector")
expect("vanillaAds", migrated.general.single, "Legacy ADS single rule survives")
expect(42, migrated.extra, "Unknown top-level value survives")
Config.reset(migrated)
expect("keep", migrated.general.extra, "Unknown nested setting survives reset")
expect(nil, Config.normalize({ schemaVersion = Config.schemaVersion + 1 }), "Future schema")
local oldDefault = Config.normalize({ schemaVersion = 2, activeProfile = "minimalDualAds", general = { dualAds = "always" } })
expect("dotAds", oldDefault.general.dual, "Old default dual profile adopts the new ADS dot")
expect("dotAds", oldDefault.general.throwing, "Old default throw rule adopts the new ADS dot")
local oldCustom = Config.normalize({ schemaVersion = 2, activeProfile = "custom", general = { singleAds = "always" },
    weaponType = { throwing = "ads", pistol = "always" }, evolution = { tech = "hip" }, special = { vehicle = "never" } })
expect("vanillaAds", oldCustom.general.single, "Custom single ADS setting survives")
expect("vanillaAds", oldCustom.general.throwing, "Custom throw aim setting survives")
expect("vanilla", oldCustom.weaponType.pistol, "Saved pistol Full setting becomes Vanilla")
expect("none", oldCustom.special.vehicle, "Saved vehicle hide setting survives")
local alpha6 = Config.normalize({ schemaVersion = 3, activeProfile = "custom", smartPriority = true,
    general = { smart = "vanillaHip", single = "vanillaHip" }, special = { scope = "dot" },
    weaponType = { melee = "vanilla", cyberware = "dot", sniperRifle = "none" } })
expect("vanilla", alpha6.weaponType.smart, "Migrate the old Smart selection to Vanilla")
expect("vanilla", alpha6.general.single, "Removed hip-only Vanilla preserves its hip appearance")
expect("dot", alpha6.weaponType.melee, "Migrate native melee to Dot")
expect("dot", alpha6.weaponType.fists, "Migrate Gorilla Arms from the combat cyberware rule")
expect(nil, alpha6.special.scope, "Retire the old scope ADS override")
expect(nil, alpha6.smartPriority, "Retire the old Smart priority")
local alpha8 = Config.normalize({ schemaVersion = 4, activeProfile = "custom", weaponType = { smart = "none", cyberware = "dot" } })
expect("none", alpha8.weaponType.smart, "Keep explicit hiding for Smart")
expect("dot", alpha8.weaponType.mantisBlades, "Mantis inherits the saved shared cyberware mode")
expect("dot", alpha8.weaponType.monowire, "Monowire inherits the saved shared cyberware mode")
expect("vanilla", alpha8.weaponType.launcher, "Launcher starts with the previous native behavior")
local alpha9 = Config.normalize({ schemaVersion = 5, activeProfile = "custom", weaponType = { smart = "dot" } })
expect("dot", alpha9.weaponType.smart, "Keep an explicit Smart Dot selection")
local alpha11 = Config.normalize({ schemaVersion = 6, weaponType = { fists = "dot" } })
expect("dot", alpha11.weaponType.gorillaArms, "Gorilla Arms inherits the saved fists choice")
local alpha16 = Config.normalize({ schemaVersion = 8, weaponType = { pistol = "dot" } })
expect(100, alpha16.opacity, "Existing configurations retain full opacity")
expect("dot", alpha16.weaponType.pistol, "Upgrade preserves firearm choices")
local legacyReticles = Config.normalize({ schemaVersion = 10, activeProfile = "custom", general = { single = "triad" },
    weaponType = { pistol = "brackets", shotgun = "dot" } })
expect("off", legacyReticles.crosshairOverride, "New global override stays off after upgrade")
expect("vanilla", legacyReticles.general.single, "Legacy shared custom reticle migrates to vanilla")
expect("vanilla", legacyReticles.weaponType.pistol, "Legacy custom weapon reticle migrates to vanilla")
expect("dot", legacyReticles.weaponType.shotgun, "Other weapon settings survive migration")

for _, row in ipairs({
    { "Wea_Handgun", "Smart", "pistol", "smart" }, { "Wea_Revolver", "Power", "revolver", "power" },
    { "Wea_ShotgunDual", "Tech", "shotgun", "tech" }, { "Wea_Knife", "Throwable", "throwing" },
    { "Wea_Katana", "Blade", "melee" }, { "Cyb_StrongArms", nil, "gorillaArms" }, { "Wea_Fists", "Blunt", "fists" },
    { "Cyb_MantisBlades", nil, "mantisBlades" }, { "Cyb_NanoWires", nil, "monowire" }, { "Cyb_Launcher", nil, "launcher" },
    { "CustomWeapon", "Smart", "unknown", "smart" }, { nil, nil, "unknown" },
}) do
    local kind, evolution = Weapon.classify(row[1], row[2])
    expect(row[3], kind, "Weapon type " .. tostring(row[1]))
    expect(row[4], evolution, "Weapon evolution " .. tostring(row[2]))
end

local controls, updates = {}, 0
local function control(label, callback)
    local value = { callback = callback }
    controls[label] = value
    return value
end
local ui = {
    addTab = function() end, addSubcategory = function() end, registerRestoreDefaultsCallback = function() end,
    addSwitch = function(_, label, description, _, _, callback)
        local handle = control(label, callback); handle.description = description; return handle
    end,
    addRangeInt = function(_, label, description, _, _, _, _, _, callback)
        local handle = control(label, callback); handle.description = description; return handle
    end,
    addSelectorString = function(path, label, description, labels, _, _, callback)
        local handle = control(label, callback)
        handle.labels = labels
        handle.description = description
        handle.path = path
        return handle
    end,
    addButton = function(_, label, description, _, _, callback)
        local handle = control(label, callback); handle.description = description; return handle
    end,
    setOption = function(handle, value) handle.value = value; handle.callback(value) end,
}
config = Config.defaults()
local function change() updates = updates + 1 end
local logger = { warn = error }
Settings.bind(nil, config, change, logger)
Settings.bind(ui, config, change, logger)
controls["Active Profile"].callback(2)
expect("smartOnly", config.activeProfile, "Menu selects profile")
expect(1, updates, "Menu synchronization suppresses nested callbacks")
expect("Immersive, Smart Only, Vanilla, Custom", table.concat(controls["Active Profile"].labels, ", "), "Simplified profiles")
expect("Vanilla, None, Dot", table.concat(controls.Pistols.labels, ", "), "Simplified pistol choices")
expect("Off, E3 Crosshair, Crysis Crosshair", table.concat(controls["Override Default Crosshair"].labels, ", "), "Global override choices")
expect("/immersiveCrosshairRules/experimental", controls["Override Default Crosshair"].path, "Override is in Experimental")
expect(nil, controls["Smart Weapon Priority"], "Smart priority is absent from the menu")
expect(nil, controls["Enable Debug Logging"], "Debug toggle is absent from the menu")
expect(nil, controls["Current Weapon and Rule"], "Snapshot button is absent from the menu")
expect("Vanilla, None, Dot, Dot Hip / Vanilla ADS", table.concat(controls["Smart Weapons"].labels, ", "), "Smart uses the standard weapon choices")
for _, label in ipairs({ "Mantis Blades", "Monowire", "Projectile Launch System" }) do
    expect("Vanilla, None, Dot", table.concat(controls[label].labels, ", "), label .. " has independent choices")
end
expect("Dot, None", table.concat(controls["Fists"].labels, ", "), "Fists have a dedicated native dot choice")
expect("Vanilla, None, Dot", table.concat(controls["Gorilla Arms"].labels, ", "), "Gorilla Arms have independent reticle modes")
expect(nil, controls["Crosshair Color"], "Color selector was removed")
expect("Dot, None", table.concat(controls["Melee Weapons"].labels, ", "), "Melee has two choices")
for label, item in pairs(controls) do
    if item.description ~= nil and label ~= "Override Default Crosshair" then
        expect("", item.description, "Other settings have no tooltip descriptions")
    end
end
expect(true, controls["Override Default Crosshair"].description:find("None or Dot", 1, true) ~= nil,
    "Experimental tooltip explains that it replaces None or Dot")
expect(nil, controls["Scopes"], "Remove scope ADS menu control")
expect("Vanilla, None, Dot", table.concat(controls["Sniper Rifles (Hip Fire)"].labels, ", "), "Sniper hip choices")
expect("Vanilla, None, Dot, Vanilla While Aiming, Dot While Aiming, Dot Hip / Vanilla ADS",
    table.concat(controls["Dual Wield"].labels, ", "), "Combat mode list contains only supported combinations")
controls["Single Firearms"].callback(5)
expect("vanillaAds", config.general.single, "Menu sets a shared single weapon mode")
controls.Pistols.callback(3)
expect("custom", config.activeProfile, "Weapon edit selects Custom")
expect("byType", config.general.single, "Weapon edit activates By Weapon Type")
expect(4, controls["Active Profile"].value, "Menu displays Custom")
controls["Restore Defaults"].callback()
expect("minimalDualAds", config.activeProfile, "Reset profile")
expect(nil, controls["Use Weapon Types With Dual-Wield Mods"], "Retired dual-wield switch is absent")
expect("none", config.weaponType.pistol, "Reset weapon rule")
expect(4, updates, "One refresh per edit")
controls["Reticle Opacity"].callback(50)
expect(50, config.opacity, "Opacity slider updates settings")
controls["Override Default Crosshair"].callback(2)
expect("brackets", config.crosshairOverride, "Experimental selector chooses E3")
controls["Restore Defaults"].callback()
expect(100, config.opacity, "Reset restores opacity")
expect("off", config.crosshairOverride, "Reset disables crosshair override")

-- Minimal Ink doubles exercise visibility ownership and teardown without CET.
IsDefined = function(value) return value ~= nil end
do
    EnumInt = function(value) return value end
    gamePSMUpperBodyStates = { Aim = 3 }
    gamePSMVision = { Default = 0 }
    gamePSMCrosshairStates = { Default = 0, HipFire = 1, Aim = 2, Safe = 3, LeftHandCyberware = 4, Reload = 5, Sprint = 7 }
    local ss = { UpperBody = 0, Crosshair = 1, Vision = 0, IsDualWielding = false }
    local uiValues = { IsInMenu = false }
    local function board(values)
        return { GetInt = function(_, key) return values[key] end, GetBool = function(_, key) return values[key] end }
    end
    local psm, menu = board(ss), board(uiValues)
    local defs = { PlayerStateMachine = {}, UI_System = { IsInMenu = "IsInMenu" } }
    for key in pairs(ss) do defs.PlayerStateMachine[key] = key end
    local vehicle
    local player = {
        GetPlayerStateMachineBlackboard = function() return psm end, GetMountedVehicle = function() return vehicle end,
        GetHudManager = function() return nil end,
    }
    local function entity(id)
        return { GetEntityID = function() return { hash = id } end }
    end
    EntityID = { ToDebugStringDecimal = function(id) return tostring(id.hash) end }
    local right, left = entity(10), entity(11)
    GameObject = { GetRightActiveWeapon = function() return right end, GetLeftActiveWeapon = function() return left end }
    Game = {
        GetPlayer = function() return player end, GetAllBlackboardDefs = function() return defs end,
        GetBlackboardSystem = function() return { Get = function() return menu end } end, GetPhotoModeSystem = function() return nil end,
    }
    local reader = GameState.new()
    expect(false, reader.read().dual, "Both objects without the native dual flag")
    expect("unknown", reader.read().right.weaponType, "Item record can arrive after the weapon entity")
    function right:GetWeaponRecord()
        return {
            ItemType = function() return { Type = function() return { value = "Wea_Handgun" } end } end,
            Evolution = function() return { Type = function() return { value = "Power" } end } end,
        }
    end
    expect("pistol", reader.read().right.weaponType, "Read metadata again for the same entity")
    ss.IsDualWielding = true
    expect(true, reader.read().dual, "Native dual flag with two weapon instances")
    ss.UpperBody = gamePSMUpperBodyStates.Aim
    expect(true, reader.read().ads, "ADS comes from the upper body state")
    left = right
    expect(nil, reader.read().dual, "Same entity in both hands is not dual wield")
    left = nil
    expect(nil, reader.read().dual, "Missing offhand while dual state changes")
    ss.IsDualWielding = false
    ss.UpperBody, ss.Crosshair = 0, gamePSMCrosshairStates.Reload
    local reloading = reader.read()
    expect(true, reloading.transient, "Reload is a combat transition")
    expect("none", Rules.evaluate(reloading, Config.defaults()), "Keep the reticle hidden through reload")
    ss.Crosshair = gamePSMCrosshairStates.Safe
    expect("vanilla", Rules.evaluate(reader.read(), Config.defaults()), "Safe contexts follow the game")
    expect("safe", reader.read().context, "Identify the native safe crosshair state")
    ss.UpperBody, ss.Crosshair = gamePSMUpperBodyStates.Aim, gamePSMCrosshairStates.Aim
    expect(true, reader.read().reticleAiming, "Read native reticle aim state")
    right = entity(12)
    function right:GetWeaponRecord()
        return {
            ItemType = function() return { Type = function() return { value = "Wea_Knife" } end } end,
            Evolution = function() return { Type = function() return { value = "Throwable" } end } end,
        }
    end
    local throwing = reader.read()
    expect(true, throwing.ads, "Throw aiming uses the mechanical ADS state")
    expect("dot", Rules.evaluate(throwing, Config.defaults()), "Throw aim uses the default ADS dot")
    ss.Crosshair = gamePSMCrosshairStates.HipFire
    expect("dot", Rules.evaluate(reader.read(), Config.defaults()), "The ADS dot uses the upper-body state during the transition")
    ss.Crosshair = gamePSMCrosshairStates.Sprint
    expect(true, reader.read().sprinting, "Read native sprint state")
    expect(true, reader.read().transient, "Sprint remains a protected transition for other reticles")
    ss.Crosshair = gamePSMCrosshairStates.HipFire
    right = entity(13)
    function right:GetWeaponRecord()
        return {
            ItemType = function() return { Type = function() return { value = "Wea_Handgun" } end } end,
            Evolution = function() return { Type = function() return { value = "Smart" } end } end,
        }
    end
    gamedataStatType = { HasSmartLink = 1, ShouldIgnoreSmartUI = 2 }
    function player:GetEntityID() return { hash = 9 } end
    function Game.GetStatsSystem()
        return {
            GetStatValue = function(_, id, stat) return id.hash == 9 and stat == gamedataStatType.HasSmartLink and 1 or 0 end,
            GetStatBoolValue = function(_, id, stat) return id.hash == 13 and stat == gamedataStatType.ShouldIgnoreSmartUI end,
        }
    end
    expect(nil, reader.read().smartLink, "Skip Smart Link queries outside diagnostic mode")
    local smartStats = reader.read(true)
    expect(true, smartStats.smartLink, "Read the player's Smart Link stat")
    expect(true, smartStats.smartUIIgnored, "Read the weapon's Smart UI exception")
    local launcherItem = entity(14)
    function launcherItem:GetItemID() return 14 end
    gamedataItemType = { Cyb_Launcher = "Cyb_Launcher" }
    TweakDBID = { new = function(id) return id end }
    WeaponObject = { IsOfType = function(item, kind) return item == 14 and kind == "Cyb_Launcher" end }
    function Game.GetTransactionSystem()
        return { GetItemInSlot = function(_, owner, slot)
            if owner == player and slot == "AttachmentSlots.WeaponLeft" then return launcherItem end
        end }
    end
    ss.Crosshair = gamePSMCrosshairStates.LeftHandCyberware
    expect("launcher", reader.read().context, "Confirm the equipped launcher when active weapon lookup omits it")
    expect("launcher", reader.read().left.weaponType, "Use the verified item in the left slot")
    ss.Crosshair = gamePSMCrosshairStates.HipFire
    expect(nil, reader.read().context, "An inactive launcher does not override the right-hand weapon")
    vehicle = {}
    expect("vehicle", reader.read().context, "Mounted weapon context")
    ss.Vision = 1
    expect("vision", reader.read().context, "Scanner takes priority over vehicle")
    uiValues.IsInMenu = true
    expect(false, reader.read().active, "Menu releases HUD")
end

inkWidgetRef = {
    Get = function(value) return value and (value.widget or value) end,
    GetState = function(value) return value.widget:GetState() end,
    IsValid = function(value) return value.widget ~= nil end,
    Equals = function(first, second) return first.widget == second.widget end,
}
local namePool = {}
local nameType = { __eq = function(a, b) return a.hash == b.hash end }
CName = {
    add = function(value) namePool[value] = true end,
    new = function(value) return setmetatable({ hash = value, value = namePool[value] and value or "" }, nameType) end,
}
inkEAnchor = { Centered = 1 }
local function widget(class, parent, name)
    name = name or "root"
    CName.add(name)
    local self = { visible = true, writes = 0, parent = parent, opacity = 1 }
    function self:GetClassName() return { value = class } end
    function self:GetName() return CName.new(name) end
    function self:GetParentWidget() return self.parent end
    function self:GetOpacity() return self.opacity end
    function self:SetOpacity(value) self.opacity = value end
    function self:GetState() return self.state end
    function self:SetState(value) self.state = value end
    function self:IsVisible() return self.visible end
    function self:SetVisible(value) self.visible = value; self.writes = self.writes + 1 end
    function self:RemoveChild(child) child.parent = nil end
    function self:Reparent(value) self.parent = value end
    function self:SetAtlasResource(atlas) self.atlas = atlas end
    function self:SetTexturePart(part) self.texturePart = part.value end
    function self:BindProperty(_, value) self.colorBinding = value.hash end
    function self:SetTranslation(x, y) self.x, self.y = x, y end
    function self:SetRotation(value) self.rotation = value end
    function self:SetSize(width, height) self.width, self.height = width, height end
    for _, method in ipairs({ "SetName", "SetInteractive", "SetAnchor", "SetAnchorPoint", "SetTintColor", "SetStyle",
        "SetFitToContent", "SetFontFamily", "SetFontSize", "SetTextDirect" }) do self[method] = function() end end
    return self
end
local dot, panel, text
local customWidgets = {}
NewObject = function(class)
    if class == "inkImageWidget" then dot = widget(class); return dot end
    if class == "inkRectangleWidget" then
        local rectangle = widget(class)
        customWidgets[#customWidgets + 1] = rectangle
        return rectangle
    end
    if class == "inkVerticalPanelWidget" then panel = widget(class); return panel end
    if class == "inkTextWidget" then text = widget(class); return text end
end
local root = widget("inkCanvasWidget")
local activeRoot = widget("inkCanvasWidget", root)
local function children(parent, widgets)
    function parent:GetNumChildren() return #widgets end
    function parent:GetWidgetByIndex(index) return widgets[index + 1] end
end
local smartGun = widget("inkFlexWidget", activeRoot, "smartGun")
local fluff = widget("inkVerticalPanelWidget", smartGun, "smartGunFluff")
local fluffMark = widget("inkImageWidget", fluff, "marker")
local fluffText = widget("inkTextWidget", fluff, "counter")
local smartLock = widget("inkImageWidget", smartGun, "holderLock")
children(activeRoot, { smartGun })
children(smartGun, { fluff, smartLock })
children(fluff, { fluffMark, fluffText })
local mark = widget("inkImageWidget", activeRoot)
local lock = widget("inkImageWidget", activeRoot)
local smartDeadeyeDot = widget("inkCircleWidget", activeRoot)
local smartFrameParent = widget("inkCanvasWidget", activeRoot)
local smartFrame = widget("inkImageWidget", smartFrameParent)
local smartFaintDot = widget("inkImageWidget", activeRoot)
local controller = widget("CrosshairGameController_Smart_Rifl")
local targetState = "Civilian"
CName.add("Civilian")
CName.add("Hostile")
function controller:GetCurrentCrosshairGUIState() return CName.new(targetState) end
local smartFramePath = "smartGun/smartGunFrame/smartGunFrame/smartGunFrameTop/smartGunFrameTopLeft"
function controller:GetChildWidgetByPath(path)
    if path.value == "reticle_no_smart_link/crosshair/left" then return mark end
    if path.value == "reticle_no_smart_link/deadeye/mainDot" then return smartDeadeyeDot end
    if path.value == "smartGun/holderLock" then return lock end
    if path.value == smartFramePath then return smartFrame end
    if path.value == "smartFots/dotBottomLeft" then return smartFaintDot end
end
function controller:IsActive() return true end
function controller:GetRootWidget() return activeRoot end
controller.GetRootCompoundWidget = controller.GetRootWidget
local container = { GetRootWidget = function() return root end, GetActiveCrosshairGameController = function() return controller end }
local hud = Hud.new(error)
hud.attach(container)
hud.apply(pair, "none")
hud.apply(pair, "none")
expect(1, mark.writes, "No redundant hide")
expect(false, mark.visible, "Hide reticle mark")
expect(true, lock.visible, "Preserve lock-on")
expect(false, smartDeadeyeDot.visible, "Explicit hide suppresses the Smart Deadeye marks")
expect(false, smartFrame.visible, "None hides the Smart aim frame")
expect(false, smartFaintDot.visible, "None hides the faint Smart guide dots")
expect(false, fluffMark.visible, "None hides the Smart frame decorations")
expect(false, fluffText.visible, "None hides the Smart frame text")
expect(true, smartLock.visible, "None preserves the separate Smart lock holder")
expect(0, root.writes, "No container writes")
expect("menu: holding reticle marks", hud.apply({active = false, context = "menu"}, "vanilla", false, nil, "menu"), "Menu retains owned reticle marks")
expect(false, mark.visible, "Menu does not reveal the hidden crosshair")
expect(false, smartDeadeyeDot.visible, "Menu does not reveal hidden Deadeye marks")
expect(true, smartLock.visible, "Menu does not hide Smart targeting")
expect("native Smart frame visible", hud.apply(pair, "vanilla", true), "Report whether the native frame is visible")
expect(true, mark.visible, "Restore owned mark")
expect(true, smartDeadeyeDot.visible, "Vanilla restores the Deadeye indicator")
expect(true, smartFrame.visible, "Vanilla restores the Smart aim frame")
expect(true, fluffMark.visible, "Vanilla restores the Smart frame decorations")
expect(true, fluffText.visible, "Vanilla restores the Smart frame text")
local singleSmart = state(smart, nil, false, false)
smartFrameParent:SetVisible(false)
expect("native Smart frame hidden", hud.apply(singleSmart, "vanilla", true), "Vanilla respects a hidden native Smart frame")
expect(false, smartFrameParent.visible, "Vanilla leaves the native frame under game control")
expect(true, mark.visible, "Vanilla preserves the normal aiming marks without Smart Link")
expect(nil, dot, "Smart Vanilla adds no aiming dot")
expect(0, lock.writes, "Leave Smart targeting indicators under game control")
smartFrameParent:SetVisible(true)
hud.hideSmartFallbackOutro(controller)
expect(false, mark.visible, "Hide the outgoing Smart fallback mark")
expect(false, smartDeadeyeDot.visible, "Hide the outgoing Smart Deadeye mark")
expect(true, smartFrame.visible, "Do not hide the Smart targeting frame during outro")
expect(true, smartLock.visible, "Do not hide Smart targeting indicators during outro")
hud.apply(singleSmart, "vanilla", false, nil, "weaponType.smart")
expect(true, mark.visible, "Restore Smart fallback marks when the controller is reused")
expect(true, smartDeadeyeDot.visible, "Restore the Smart Deadeye mark when the controller is reused")
hud.hideSmartFallbackOutro(controller)
expect(false, mark.visible, "Suppress Smart fallback on the next outro")
hud.release()
expect(true, mark.visible, "Disabling the mod restores an outgoing Smart fallback")
expect(true, smartDeadeyeDot.visible, "Disabling the mod restores an outgoing Smart Deadeye mark")
mark:SetVisible(false)
smartDeadeyeDot:SetVisible(false)
hud.hideSmartFallbackOutro(controller)
hud.release()
expect(false, mark.visible, "Do not restore a Smart mark already hidden by the game")
expect(false, smartDeadeyeDot.visible, "Do not restore a Smart Deadeye mark already hidden by the game")
mark:SetVisible(true)
smartDeadeyeDot:SetVisible(true)
hud.hideSmartFallbackOutro(controller)
activeRoot:SetVisible(false)
hud.apply(singleSmart, "vanilla", false, nil, "weaponType.smart")
expect(true, mark.visible, "Restore outgoing Smart marks after the root disappears")
expect(false, activeRoot.visible, "Restoring Smart marks does not show the parent")
activeRoot:SetVisible(true)
expect("native Smart frame visible", hud.apply(singleSmart, "vanilla", true), "Vanilla follows the game when it enables the native frame")
hud.apply(singleSmart, "vanilla", false, nil, "weaponType.smart", 50)
expect(0.5, fluffText.opacity, "Apply opacity to mapped Smart reticle text")
expect(1, lock.opacity, "Preserve Smart target lock opacity")
hud.apply(singleSmart, "vanilla", false, nil, "weaponType.smart", 100)
expect(1, fluffText.opacity, "Restore mapped Smart reticle text opacity")
expect("custom reticle unsupported: CrosshairGameController_Smart_Rifl", hud.apply(singleSmart, "triad"), "Unsupported special layout keeps its native reticle")
expect("native HUD: CrosshairGameController_Smart_Rifl", hud.apply(singleSmart, "vanilla", false, nil, "weaponType.smart", 100, "brackets"),
    "Global override leaves the Smart layout native")
activeRoot:SetVisible(false)
controller.m_hasSmartLink = false
expect("native Smart frame hidden, HUD Smart Link: false", hud.apply(state(smart, nil, true, false), "vanilla", true, nil, "disabled"),
    "Disabled diagnostics report the game's actual Smart frame and HUD Link state")
hud.apply(pair, "vanilla")
expect(nil, dot, "Vanilla respects the game hiding its reticle")
hud.apply(pair, "dot", false, nil, "dual", 40)
expect(true, dot.visible, "Independent center dot")
expect("Civilian", dot.state.value, "Dot starts with the game's target state")
targetState = "Hostile"
hud.syncColor(controller)
expect("Hostile", dot.state.value, "Dot follows the game's hostile target state")
local smartStateGetter = controller.GetCurrentCrosshairGUIState
local smartNativeState = widget("inkCanvasWidget")
smartNativeState:SetState(CName.new("Civilian"))
controller.m_targetColorChange = { widget = smartNativeState }
controller.GetCurrentCrosshairGUIState = function() error("unavailable") end
hud.syncColor(controller)
expect("Civilian", dot.state.value, "Dot falls back to the native widget state when the getter is unavailable")
controller.GetCurrentCrosshairGUIState = smartStateGetter
controller.m_targetColorChange = nil
expect(0.4, dot.opacity, "Apply opacity before displaying a new dot")
expect([[base\gameplay\gui\widgets\crosshair\master_crosshair.inkatlas]], dot.atlas, "Use the shipped melee atlas")
expect("dot", dot.texturePart, "Use the shipped melee dot art")
expect(false, mark.visible, "Dot suppresses the main marks")
expect(false, smartDeadeyeDot.visible, "Do not display a second Deadeye dot")
expect(false, fluffMark.visible, "Dot hides the Smart frame decorations")
expect(false, fluffText.visible, "Dot hides the Smart frame text")
expect(true, lock.visible, "Dot preserves Smart lock-on")
expect(false, activeRoot.visible, "Preserve hidden game root")
pair.transient = true
hud.apply(pair, "dot")
expect(false, dot.visible, "Hide the dot during reload")
pair.transient = nil
hud.clear()
expect(nil, dot.parent, "Remove fallback on teardown")

local simple = widget("CrosshairGameController_Simple")
local reticleRoot = widget("inkCanvasWidget", activeRoot, "reticle")
local crosshair = widget("inkCanvasWidget", reticleRoot, "crosshair")
local details = widget("inkCanvasWidget", crosshair, "Details")
local centerMark = widget("inkCircleWidget", crosshair, "dot")
local sideMark = widget("inkRectangleWidget", details, "left")
local deadeye = widget("inkCanvasWidget", crosshair, "deadeye")
local yellowDot = widget("inkCircleWidget", deadeye, "mainDot")
local hiddenYellow = widget("inkImageWidget", deadeye, "dotblack")
hiddenYellow:SetVisible(false)
children(activeRoot, { reticleRoot })
children(reticleRoot, { crosshair })
children(crosshair, { details, centerMark, deadeye })
children(details, { sideMark })
children(deadeye, { yellowDot, hiddenYellow })
simple.IsActive, simple.GetRootWidget = controller.IsActive, controller.GetRootWidget
simple.GetCurrentCrosshairGUIState = controller.GetCurrentCrosshairGUIState
simple.GetRootCompoundWidget = simple.GetRootWidget
function simple:GetChildWidgetByPath() return nil end
controller = simple
activeRoot:SetVisible(true)
hud.attach(container)
hud.apply(state(power, nil, false, false), "none")
expect(false, centerMark.visible, "Simple reticle hides the previously unmapped center dot")
expect(false, sideMark.visible, "Simple reticle hides native rectangle marks")
expect(false, yellowDot.visible, "Simple reticle hides the yellow Deadeye dot")
expect(0, deadeye.writes, "Deadeye controller owns the parent visibility")
expect(true, activeRoot.visible, "Simple reticle leaves its root visible")
hud.apply({active = false, context = "menu"}, "vanilla", false, nil, "menu")
expect(false, centerMark.visible, "Keep the ordinary center hidden in menus")
expect(false, sideMark.visible, "Keep ordinary side marks hidden in menus")
hud.apply(state(power, nil, false, false), "none", false, nil, "weaponType.pistol")
expect(false, sideMark.visible, "Returning to None does not reveal native marks")
hud.apply({active = false, context = "menu"}, "vanilla", false, nil, "menu")
hud.apply(state(power, nil, false, false), "vanilla", false, nil, "weaponType.pistol")
expect(true, centerMark.visible, "Vanilla restores native center after menu")
expect(true, sideMark.visible, "Vanilla restores native sides after menu")
hud.apply(state(power, nil, false, false), "none", false, nil, "weaponType.pistol")
hud.apply({active = false, context = "menu"}, "vanilla", false, nil, "menu")
hud.release()
expect(true, sideMark.visible, "Disabling while in menu restores native marks")
hud.apply(state(power, nil, false, false), "vanilla", false, nil, "weaponType.pistol", 50)
expect(0.5, centerMark.opacity, "Apply opacity to native reticle")
centerMark.opacity = 0.8
hud.apply(state(power, nil, false, false), "vanilla", false, nil, "weaponType.pistol", 50)
expect(0.4, centerMark.opacity, "Respect a changed game opacity")
hud.release()
expect(0.8, centerMark.opacity, "Restore the game's latest opacity on release")
hud.apply(state(power, nil, false, false), "brackets", false, nil, "weaponType.pistol", 50)
expect(8, #customWidgets, "Create the Brackets reticle")
expect(true, customWidgets[1].visible, "Show the custom reticle")
expect(true, dot.visible, "E3 includes the center dot")
expect("Hostile", dot.state.value, "E3 dot follows target state")
expect("Hostile", customWidgets[1].state.value, "E3 marks follow target state")
expect("Crosshair.dotColor", dot.colorBinding, "Dot uses the game's dot color")
expect("Crosshair.mainColor", customWidgets[1].colorBinding, "Reticle lines use the game's main color")
expect(34, customWidgets[7].x, "E3 reticle has wider spacing")
expect(45, customWidgets[5].rotation, "Left E3 upper segment faces outward")
expect(-45, customWidgets[6].rotation, "Left E3 lower segment faces outward")
expect(-45, customWidgets[7].rotation, "Right E3 upper segment faces outward")
expect(45, customWidgets[8].rotation, "Right E3 lower segment faces outward")
local e3Writes, dotWrites = customWidgets[1].writes, dot.writes
hud.apply(state(power, nil, false, false), "brackets", false, nil, "weaponType.pistol", 50)
expect(e3Writes, customWidgets[1].writes, "E3 avoids redundant visibility changes")
expect(dotWrites, dot.writes, "E3 dot avoids redundant visibility changes")
expect(0.5, customWidgets[1].opacity, "Apply opacity to the custom reticle")
expect(false, centerMark.visible, "Custom reticle suppresses native marks")
hud.apply(state(power, nil, false, false), "triad")
expect(11, #customWidgets, "Create the Triad reticle")
expect(1.5, customWidgets[9].width, "The vertical Crysis line is slightly thinner")
expect(2, customWidgets[10].width, "The diagonal Crysis line keeps its width")
expect(false, customWidgets[1].visible, "Switching styles hides Brackets")
expect(true, customWidgets[9].visible, "Show Triad")
expect(false, dot.visible, "Crysis does not use the E3 center dot")
targetState = "Civilian"
hud.syncColor(simple)
expect("Civilian", customWidgets[9].state.value, "Crysis follows the game's target state")
hud.syncColor(simple, CName.new("Hostile"))
expect("Hostile", customWidgets[9].state.value, "Use the exact state supplied by the game event")
local unrelated = widget("CrosshairGameController_Melee")
unrelated.IsActive = function() return true end
hud.syncColor(unrelated, CName.new("Civilian"))
expect("Hostile", customWidgets[9].state.value, "Ignore target states from unrelated HUD controllers")
local nativeTarget = widget("inkCanvasWidget")
nativeTarget:SetState(CName.new("Hostile"))
simple.m_targetColorChange = { widget = nativeTarget }
hud.syncColor(simple)
expect("Hostile", customWidgets[9].state.value, "Keep the state applied by the game when the later callback runs")
hud.syncColor(simple, CName.new("Civilian"))
expect("Civilian", customWidgets[9].state.value, "Use the next native state when the target changes")
simple.m_targetColorChange = nil
local hipDistance = -customWidgets[9].y
hud.updateSpread(simple, { X = 50, Y = 50 })
expect(true, -customWidgets[9].y > hipDistance, "Crysis expands with bullet spread")
local spreadDistance = -customWidgets[9].y
hud.apply(state(power, nil, true, false), "triad")
expect(true, -customWidgets[9].y < spreadDistance, "Crysis tightens while aiming")
local sprint = state(power, nil, false, false)
sprint.sprinting, sprint.transient = true, true
activeRoot:SetVisible(false)
expect("custom reticle: triad", hud.apply(sprint, "triad"), "Crysis remains visible while sprinting")
expect(true, -customWidgets[9].y > spreadDistance, "Crysis expands while sprinting")
expect(true, customWidgets[9].visible, "Show the sprint reticle even when the game hides its normal root")
activeRoot:SetVisible(true)
activeRoot:SetVisible(false)
expect("waiting for native reticle: CrosshairGameController_Simple",
    hud.apply(state(power, nil, false, false), "triad"), "Respect a hidden native reticle root")
expect(false, customWidgets[9].visible, "Hide Triad with the native root")
activeRoot:SetVisible(true)
expect("custom reticle: brackets", hud.apply(state(power, nil, false, false), "vanilla", false, nil, "weaponType.pistol", 100, "brackets"),
    "Global E3 override replaces the normal visible crosshair")
expect("custom reticle: triad", hud.apply(state(power, tech, true, true), "vanilla", false, nil, "dual", 100, "triad"),
    "Global Crysis override applies to vanilla dual wield")
expect("custom reticle: brackets", hud.apply(state(unknown, nil, false, false), "vanilla", false, nil, "weaponType.unknown", 100, "brackets"),
    "Normal crosshairs also work for unknown weapons")
local unclassified = weapon("unclassified", "unknown")
expect("native HUD: CrosshairGameController_Simple", hud.apply(state(unclassified, nil, false, false), "vanilla", false, nil, "weaponType.unknown", 100, "brackets"),
    "Do not override when Smart classification is unavailable")
expect("native HUD", hud.apply(state(power, nil, false, false), "vanilla", false, nil, "disabled", 100, "brackets"),
    "Disabled mod does not replace a crosshair")
expect("custom reticle: brackets", hud.apply(state(power, nil, false, false), "vanilla", false, nil, "profile.vanilla", 100, "brackets"),
    "Explicit override also works with the Vanilla profile")
expect("native HUD: CrosshairGameController_Simple", hud.apply(state(sniper, nil, true, false), "vanilla", false, nil, "profile.vanilla", 100, "brackets"),
    "Sniper ADS is protected even with the Vanilla profile")
expect("native HUD", hud.apply(state(power, nil, false, false, "vision"), "vanilla", false, nil, "vision", 100, "brackets"),
    "Special HUD contexts remain native")
expect("custom reticle: brackets", hud.apply(state(power, nil, false, false), "dot", false, nil, "weaponType.pistol", 100, "brackets"),
    "E3 override replaces a pistol Dot rule")
expect("custom reticle: triad", hud.apply(state(power, nil, false, false), "none", false, nil, "weaponType.pistol", 100, "triad"),
    "Crysis override replaces a pistol None rule")
expect("reticle and Deadeye marks: CrosshairGameController_Simple", hud.apply(state(power, nil, false, false), "none", false, nil, "weaponType.pistol", 100, "off"),
    "Turning the override off restores the pistol None rule")
expect(false, customWidgets[9].visible, "Turning the override off hides the Crysis reticle")
expect("custom reticle: brackets", hud.apply(state(power, tech, false, true), "none", false, nil, "dual", 100, "brackets"),
    "Override replaces the dual wield None rule for ordinary weapons")
expect("native HUD: CrosshairGameController_Simple", hud.apply(state(smart, nil, false, false), "vanilla", false, nil, "weaponType.smart", 100, "brackets"),
    "Smart is protected even if it uses the simple controller")
expect("center dot", hud.apply(state(power, smart, true, true), "dot", false, nil, "dual", 100, "brackets"),
    "Mixed Smart dual wield does not receive the ordinary firearm override")
expect("reticle and Deadeye marks: CrosshairGameController_Simple", hud.apply(state(gorilla, nil, false, false), "none", false, nil, "weaponType.gorillaArms", 100, "brackets"),
    "Cyberware remains controlled by its own rule")
hud.apply(state(power, nil, false, false), "none")
expect(false, customWidgets[9].visible, "None hides custom reticles")
hud.apply(state(power, nil, false, false), "none")
hud.apply(state(power, nil, false, false, "safe"), "vanilla", false, nil, "safe")
expect(false, centerMark.visible, "Keep owned marks hidden through the safe transition")
hud.apply(state(power, nil, false, false), "none")
expect(false, centerMark.visible, "Avoid revealing marks on return from safe state")
hud.apply(state(power, nil, false, false), "vanilla")
expect(true, centerMark.visible, "Simple reticle restores the center dot")
expect(false, hiddenYellow.visible, "Do not reveal an initially hidden Deadeye mark")
function simple:GetRootCompoundWidget() return reticleRoot end
hud.attach(container)
hud.apply(state(power, nil, false, false), "none")
expect(false, centerMark.visible, "Lookup works when the branch itself is the root")
local transition = state(power, nil, false, false)
transition.transient = true
expect("waiting for combat stance: CrosshairGameController_Simple", hud.apply(transition, "dot"),
    "Wait before showing a reticle during a transition")
expect(false, centerMark.visible, "Transition should not flash hidden marks")
hud.apply(state(), "vanilla", false, nil, "holstered")
expect(false, centerMark.visible, "Keep the outgoing reticle hidden when holstering")

local blade = widget("CrosshairGameController_Melee")
local bladeRoot = widget("inkCanvasWidget", root)
local bladeMark = widget("inkImageWidget", bladeRoot)
local meter = widget("inkRectangleWidget", bladeRoot)
blade.IsActive = controller.IsActive
function blade:GetRootWidget() return bladeRoot end
blade.GetRootCompoundWidget = blade.GetRootWidget
function blade:GetChildWidgetByPath(path)
    if path.value == "dot" then return bladeMark end
    if path.value == "chargeBar/chargeBarFG" then return meter end
end
function blade:GetWeaponItemObject() return { GetEntityID = function() return { hash = melee.id } end } end
function simple:GetWeaponItemObject() return { GetEntityID = function() return { hash = power.id } end } end
hud.apply(state(melee, nil, false, false), "none", false, blade)
expect(false, bladeMark.visible, "Apply native intro before the container updates its selection")
expect(false, centerMark.visible, "Outgoing reticle stays hidden while the game fades it out")
activeRoot:SetVisible(false)
controller = blade
hud.apply(state(melee, nil, false, false), "none")
expect(true, centerMark.visible, "Restore outgoing marks after the root is invisible")
expect(false, bladeMark.visible, "Melee reticle hides the dot")
expect(true, meter.visible, "Melee reticle preserves its charge bar")
hud.clear()

hud.attach(container)
blade.m_targetColorChange = { widget = bladeMark }
hud.apply(state(melee, nil, false, false), "none")
function blade:GetWeaponItemObject() return { GetEntityID = function() return { hash = fists.id } end } end
blade.m_targetColorChange = { widget = bladeMark }
local fistState, fistConfig = state(fists, nil, false, false), Config.defaults()
fistConfig.weaponType.fists = "dot"
expect("native fists dot visible", hud.apply(fistState, (Rules.evaluate(fistState, fistConfig)), true),
    "A reused melee HUD restores the dot on switching to Gorilla Arms")
expect(true, bladeMark.visible, "Melee ownership survives a weapon ID change")
fistConfig.weaponType.fists = "none"
hud.apply(fistState, (Rules.evaluate(fistState, fistConfig)))
expect(false, bladeMark.visible, "None hides the native fists and Gorilla Arms dot")
fistConfig.weaponType.fists = "dot"
hud.apply(fistState, (Rules.evaluate(fistState, fistConfig)))
expect(true, bladeMark.visible, "Fists restore their native dot")
expect(nil, dot.parent, "Fists use their own HUD dot without an overlay")
hud.clear()

local armsRoot = widget("inkCanvasWidget", root)
local armsDot = widget("inkImageWidget", armsRoot, "dot")
local armsLines = widget("inkCanvasWidget", armsRoot, "triblink")
local line1 = widget("inkImageWidget", armsLines, "triblink")
local line2 = widget("inkImageWidget", armsLines, "triblink")
local line3 = widget("inkImageWidget", armsLines, "triblink")
local armsCharge = widget("inkImageWidget", armsRoot, "charge")
children(armsRoot, { armsDot, armsLines, armsCharge })
children(armsLines, { line1, line2, line3 })
local armsHud = widget("CrosshairGameController_Melee")
armsHud.IsActive = blade.IsActive
function armsHud:GetRootWidget() return armsRoot end
armsHud.GetRootCompoundWidget = armsHud.GetRootWidget
function armsHud:GetChildWidgetByPath() return nil end
function armsHud:GetWeaponItemObject() return { GetEntityID = function() return { hash = gorilla.id } end } end
controller = armsHud
hud.attach(container)
local armsState = state(gorilla, nil, false, false)
hud.apply(armsState, "none")
expect(false, line1.visible, "Gorilla None hides first native line")
expect(false, line2.visible, "Gorilla None hides second native line")
expect(false, line3.visible, "Gorilla None hides third native line")
expect(true, armsCharge.visible, "Gorilla None preserves charge feedback")
hud.apply(armsState, "dot")
expect(true, dot.visible, "Gorilla Dot shows the blue center dot")
expect(false, line1.visible, "Gorilla Dot keeps native lines hidden")
hud.apply(armsState, "vanilla")
expect(false, dot.visible, "Gorilla Vanilla hides the mod dot")
expect(true, line1.visible, "Gorilla Vanilla restores the native lines")
expect(true, line2.visible, "Gorilla Vanilla restores the second line")
expect(true, line3.visible, "Gorilla Vanilla restores the third line")
hud.clear()

local mantis = widget("CrosshairGameController_Mantis_Blade")
local mantisRoot = widget("inkCanvasWidget", root)
local mantisDot = widget("inkImageWidget", mantisRoot)
local firstCorner = widget("inkImageWidget", mantisRoot, "mantis_blade_bg")
local lastCorner = widget("inkImageWidget", mantisRoot, "mantis_blade_bg")
local cornerRoot = widget("inkCanvasWidget", mantisRoot, "corners")
local mantisCharge = widget("inkImageWidget", mantisRoot)
local mantisArrow = widget("inkImageWidget", mantisRoot)
children(mantisRoot, { cornerRoot })
children(cornerRoot, { firstCorner, lastCorner })
mantis.IsActive = blade.IsActive
function mantis:GetRootWidget() return mantisRoot end
mantis.GetRootCompoundWidget = mantis.GetRootWidget
function mantis:GetChildWidgetByPath(path)
    if path.value == "center/dot" then return mantisDot end
    if path.value == "scales_small/arrow-L/mantis_blade_bg" then return mantisArrow end
    if path.value == "scales_small/scales_small-R/mantis_blade_fill" then return mantisCharge end
end
controller = mantis
hud.attach(container)
local mantisState = state(weapon("mantis", "mantisBlades"), nil, false, false)
hud.apply(mantisState, "none")
expect(false, mantisDot.visible, "None hides the Mantis aim dot")
expect(false, firstCorner.visible, "Hide the first Mantis corner")
expect(false, lastCorner.visible, "Hide the repeated Mantis corner")
expect(false, mantisArrow.visible, "Hide the remaining Mantis side arrow")
expect(0, mantisCharge.writes, "Keep the Mantis charge fill under game control")
hud.apply(mantisState, "dot")
expect(true, dot.visible, "Dot replaces the Mantis reticle")
hud.apply(mantisState, "vanilla")
expect(false, dot.visible, "Vanilla removes the custom Mantis dot")
expect(true, mantisDot.visible, "Vanilla restores the native Mantis reticle")
expect(true, lastCorner.visible, "Vanilla restores all suppressed corners")
hud.clear()

local wireRoot = widget("inkCanvasWidget", root)
local wireDot = widget("inkImageWidget", wireRoot)
local wireLine = widget("inkImageWidget", wireRoot)
local wireLineBg = widget("inkImageWidget", wireRoot)
local wireFaintLine = widget("inkRectangleWidget", wireRoot)
local wireCharge = widget("inkRectangleWidget", wireRoot)
local wireHud = widget("Crosshair_Melee_Nano_Wire")
wireHud.IsActive = blade.IsActive
function wireHud:GetRootWidget() return wireRoot end
wireHud.GetRootCompoundWidget = wireHud.GetRootWidget
function wireHud:GetChildWidgetByPath(path)
    if path.value == "dot" then return wireDot end
    if path.value == "5_hairlines/hair_top" then return wireLine end
    if path.value == "5_hairlines/hair_topBG" then return wireLineBg end
    if path.value == "5_hairlines/inkRectangleWidget10" then return wireFaintLine end
    if path.value == "chargeBar/chargeBarFG" then return wireCharge end
end
controller = wireHud
hud.attach(container)
local wireState = state(weapon("wire", "monowire"), nil, false, false)
hud.apply(wireState, "none")
expect(false, wireDot.visible, "Monowire None hides its native dot")
expect(false, wireLine.visible, "Monowire None hides the center charge line")
expect(false, wireLineBg.visible, "Monowire None hides the center line background")
expect(false, wireFaintLine.visible, "Monowire None hides the faint center line")
hud.apply(wireState, "dot")
expect(true, dot.visible, "Monowire Dot replaces the native reticle")
expect(false, wireLine.visible, "Monowire Dot keeps the center lines hidden")
expect(false, wireFaintLine.visible, "Monowire Dot keeps the faint center line hidden")
hud.apply(wireState, "vanilla")
expect(true, wireDot.visible, "Monowire Vanilla restores its native dot")
expect(true, wireLine.visible, "Monowire Vanilla restores its center lines")
expect(true, wireLineBg.visible, "Monowire Vanilla restores its center line background")
expect(true, wireFaintLine.visible, "Monowire Vanilla restores the faint center line")
expect(0, wireCharge.writes, "Protect the separate Monowire charge bar")
hud.clear()

local launcherRoot = widget("inkCanvasWidget", root)
local launcherScope = widget("inkCanvasWidget", launcherRoot, "scopes")
local launcherMark = widget("inkImageWidget", launcherScope)
local launcherCharge = widget("inkCanvasWidget", launcherRoot, "chargeBars")
local launcherLines = widget("inkCanvasWidget", launcherRoot, "triblink")
local launcherLine1 = widget("inkImageWidget", launcherLines, "triblink")
local launcherLine2 = widget("inkImageWidget", launcherLines, "triblink")
local launcherLine3 = widget("inkImageWidget", launcherLines, "triblink")
children(launcherRoot, { launcherScope, launcherCharge, launcherLines })
children(launcherScope, { launcherMark })
children(launcherLines, { launcherLine1, launcherLine2, launcherLine3 })
local launcherHud = widget("CrosshairGameController_Launcher")
launcherHud.IsActive = blade.IsActive
function launcherHud:GetRootWidget() return launcherRoot end
launcherHud.GetRootCompoundWidget = launcherHud.GetRootWidget
function launcherHud:GetChildWidgetByPath() return nil end
hud.attach(container)
local launchState = state(power, weapon("launcher", "launcher"), false, false, "launcher")
expect("waiting for active reticle", hud.apply(launchState, "none"), "Do not apply the arm launcher rule to the preceding HUD")
hud.apply(launchState, "none", false, launcherHud)
expect(false, launcherMark.visible, "Apply the arm launcher rule to its own controller")
expect(false, launcherLine1.visible, "Hide the first launcher line")
expect(false, launcherLine2.visible, "Hide the second launcher line")
expect(false, launcherLine3.visible, "Hide the third launcher line")
hud.apply(launchState, "dot")
expect(true, dot.visible, "Use the observed launcher while the container still reports the preceding HUD")
controller = launcherHud
launcherRoot:SetVisible(false)
hud.apply(launchState, "dot")
expect(false, dot.visible, "Launcher dot follows the native drawable window")
hud.apply(launchState, "vanilla")
expect(true, launcherMark.visible, "Launcher Vanilla restores the stock marks")
expect(true, launcherLine1.visible, "Launcher Vanilla restores the first line")
expect(true, launcherLine2.visible, "Launcher Vanilla restores the second line")
expect(true, launcherLine3.visible, "Launcher Vanilla restores the third line")
expect(0, launcherCharge.writes, "Protect launcher charge feedback")
hud.clear()

local techRoot = widget("inkCanvasWidget", root)
local techMark = widget("inkImageWidget", techRoot, "left")
local techCharge = widget("inkCanvasWidget", techRoot, "chargeBars")
local techChargeFill = widget("inkRectangleWidget", techCharge, "fill")
children(techRoot, { techMark, techCharge })
children(techCharge, { techChargeFill })
local techHud = widget("CrosshairGameController_Tech_Hex")
techHud.IsActive = blade.IsActive
function techHud:GetRootWidget() return techRoot end
techHud.GetRootCompoundWidget = techHud.GetRootWidget
function techHud:GetChildWidgetByPath() return nil end
techHud.m_leftBracket = techMark
controller = techHud
hud.attach(container)
hud.apply(state(tech, nil, false, false), "vanilla", false, nil, "weaponType.shotgun", 50)
expect(0.5, techMark.opacity, "Fade the mapped Tech reticle")
expect(0.5, techChargeFill.opacity, "Fade the Tech charge decoration")
hud.release()
expect(1, techChargeFill.opacity, "Restore the Tech charge decoration")
hud.clear()

local knifeHud = widget("Crosshair_Melee_Knife")
local knifeRoot = widget("inkCanvasWidget", root)
local knifeDot = widget("inkImageWidget", knifeRoot)
local knifeMark = widget("inkImageWidget", knifeRoot)
local knifeCharge = widget("inkRectangleWidget", knifeRoot)
local knifeRecovery = widget("inkImageWidget", knifeRoot)
local knifeRecoveryDot = widget("inkImageWidget", knifeRoot)
local knifeWidgets = {
    ["dot"] = knifeDot, ["crosshairHori/markL"] = knifeMark,
    ["chargeBar/chargeBarFG"] = knifeCharge, ["preloader/thinL/thinL"] = knifeRecovery,
    ["crosshairHori/dotL"] = knifeRecoveryDot,
}
knifeHud.IsActive = blade.IsActive
function knifeHud:GetRootWidget() return knifeRoot end
knifeHud.GetRootCompoundWidget = knifeHud.GetRootWidget
function knifeHud:GetChildWidgetByPath(path) return knifeWidgets[path.value] end
controller = knifeHud
hud.attach(container)
local throwState = state(knife, nil, true, false)
local throwConfig = Config.defaults()
hud.apply(throwState, (Rules.evaluate(throwState, throwConfig)))
expect(true, dot.visible, "Throwables display the selected ADS dot")
expect(false, knifeDot.visible, "Hide the knife aim dot")
expect(false, knifeMark.visible, "Hide the knife aim side mark")
expect(0, knifeCharge.writes, "Retain the knife charge bar")
expect(0, knifeRecovery.writes, "Retain the knife recovery animation")
expect(0, knifeRecoveryDot.writes, "Retain the knife reload style side dots")
throwConfig.general.throwing = "vanilla"
hud.apply(throwState, (Rules.evaluate(throwState, throwConfig)))
expect(false, dot.visible, "Vanilla hides the mod dot")
expect(true, knifeDot.visible, "Vanilla restores the knife aim dot")
expect(true, knifeMark.visible, "Vanilla restores the knife aim side mark")
hud.clear()

local diagnostics = {}
local diagnosticHud = Hud.new(function(message) diagnostics[#diagnostics + 1] = message end)
function simple:GetRootCompoundWidget() return activeRoot end
local empty = widget("inkCanvasWidget", activeRoot, "empty")
children(activeRoot, { empty })
controller = simple
diagnosticHud.attach(container)
expect("no mapped reticle marks: CrosshairGameController_Simple", diagnosticHud.apply(state(power, nil, false, false), "dot"),
    "Do not add a second reticle to an unmapped layout")
expect(0, #diagnostics, "Unmapped tree is quiet without debug")
diagnosticHud.apply(state(power, nil, false, false), "none", true)
diagnosticHud.apply(state(power, nil, false, false), "none", true)
expect(1, #diagnostics, "Unmapped tree logged once")
expect(true, diagnostics[1]:find("root/empty (inkCanvasWidget)", 1, true) ~= nil, "Unmapped log includes the live path")
diagnosticHud.clear()

do
    local messages, originalPrint = {}, print
    print = function(message) messages[#messages + 1] = message end
    local log = Logger.new()
    log.warn("test warning")
    log.warn("test warning")
    print = originalPrint
    expect(1, #messages, "Warnings are logged only once")
end

if arg and arg[1] and arg[2] then
    local json = assert(loadfile(arg[1]))()
    local path = arg[2] .. "/config.json"
    local function put(fileName, content)
        local file = assert(io.open(fileName, "w"))
        assert(file:write(content))
        assert(file:close())
    end
    local function read(fileName)
        local file = assert(io.open(fileName, "r"))
        local content = file:read("*a")
        file:close()
        return content
    end
    local warnings = {}
    local function warn(message) warnings[#warnings + 1] = message end
    local fileConfig, save = Config.open(path, json, warn)
    expect(Config.schemaVersion, json.decode(read(path)).schemaVersion, "Create config automatically")
    fileConfig.opacity = 55
    expect(true, save(fileConfig), "Persist edited settings")
    expect(55, json.decode(read(path)).opacity, "Read persisted field")
    expect(nil, json.decode(read(path)).dualModWeaponTypes, "Retired dual-wield switch is not saved")
    local originalRename = os.rename
    os.rename = function(old, new)
        if old == path .. ".tmp" then return nil, "simulated rename failure" end
        return originalRename(old, new)
    end
    fileConfig.opacity = 80
    expect(false, save(fileConfig), "Failed installation of new settings")
    os.rename = originalRename
    expect(55, json.decode(read(path)).opacity, "Failed save keeps last good settings")
    expect(true, save(fileConfig), "Retry save")
    put(path, "{broken JSON")
    local recovered = Config.open(path, json, warn)
    expect(55, recovered.opacity, "Recover last good backup")
    expect("{broken JSON", read(path .. ".invalid"), "Keep original invalid data")
    put(path, '{"schemaVersion":2,"activeProfile":"adsOnly","debug":true}')
    local upgraded = Config.open(path, json, warn)
    expect("custom", upgraded.activeProfile, "Migrate saved ADS Only profile")
    expect("vanillaAds", json.decode(read(path)).general.single, "Persist the migrated single rule")
    expect(2, json.decode(read(path .. ".bak")).schemaVersion, "Back up the original settings on upgrade")
    put(path, '{"schemaVersion":5,"activeProfile":"custom","weaponType":{"smart":"frame","mantisBlades":"none","monowire":"dot","launcher":"none"}}')
    Config.open(path, json, warn)
    local weaponType = json.decode(read(path)).weaponType
    expect("vanilla", weaponType.smart, "Persist Vanilla in place of the retired Frame setting")
    expect("none", weaponType.mantisBlades, "Preserve the Mantis Blades setting on upgrade")
    expect("dot", weaponType.monowire, "Preserve the Monowire setting on upgrade")
    expect("none", weaponType.launcher, "Preserve the launcher setting on upgrade")
    expect(5, json.decode(read(path .. ".bak")).schemaVersion, "Keep an alpha.9 configuration backup")
    put(path, '{"schemaVersion":6,"activeProfile":"custom","weaponType":{"fists":"dot","mantisBlades":"none","monowire":"dot","launcher":"none"}}')
    Config.open(path, json, warn)
    weaponType = json.decode(read(path)).weaponType
    expect("dot", weaponType.fists, "Preserve the saved fists setting")
    expect("dot", weaponType.gorillaArms, "Persist the inherited Gorilla Arms setting")
    expect("none", weaponType.mantisBlades, "Preserve Mantis settings when splitting Gorilla Arms")
    expect("dot", weaponType.monowire, "Preserve Monowire settings when splitting Gorilla Arms")
    expect("none", weaponType.launcher, "Preserve launcher settings when splitting Gorilla Arms")
    put(path, '{"schemaVersion":7,"color":"red","activeProfile":"custom","weaponType":{"smart":"dot","launcher":"none"},"general":{"dual":"dotAds"}}')
    Config.open(path, json, warn)
    local migratedColor = json.decode(read(path))
    expect(nil, migratedColor.color, "Remove the retired color from persisted settings")
    expect("dot", migratedColor.weaponType.smart, "Keep the Smart setting during color removal")
    expect("dotAds", migratedColor.general.dual, "Keep the dual-wield rule during color removal")
    expect("red", json.decode(read(path .. ".bak")).color, "Back up the alpha.15 settings")
    put(path, '{"schemaVersion":8,"activeProfile":"custom","weaponType":{"pistol":"dot"}}')
    Config.open(path, json, warn)
    local migratedOpacity = json.decode(read(path))
    expect(100, migratedOpacity.opacity, "Persist default opacity on upgrade")
    expect("dot", migratedOpacity.weaponType.pistol, "Keep settings during opacity upgrade")
    put(path, '{"schemaVersion":10,"activeProfile":"custom","general":{"single":"triad"},"weaponType":{"pistol":"brackets","shotgun":"dot"}}')
    Config.open(path, json, warn)
    local upgradedReticles = json.decode(read(path))
    expect("off", upgradedReticles.crosshairOverride, "New override is disabled after file migration")
    expect("vanilla", upgradedReticles.general.single, "Retired shared reticle migrates in saved file")
    expect("vanilla", upgradedReticles.weaponType.pistol, "Retired weapon reticle migrates in saved file")
    expect("dot", upgradedReticles.weaponType.shotgun, "Other saved weapon choices survive file migration")
    put(path, '{"schemaVersion":12,"activeProfile":"custom","dualModWeaponTypes":false,"weaponType":{"pistol":"dot"},"general":{"dual":"dotAds"}}')
    Config.open(path, json, warn)
    local upgradedDual = json.decode(read(path))
    expect(nil, upgradedDual.dualModWeaponTypes, "Remove the retired switch from the saved configuration")
    expect("dot", upgradedDual.weaponType.pistol, "Keep the saved weapon rule during switch removal")
    expect("dotAds", upgradedDual.general.dual, "Keep the normal dual rule during switch removal")
    expect(false, json.decode(read(path .. ".bak")).dualModWeaponTypes, "Back up the previous beta settings")
    put(path, '{"schemaVersion":88,"unknown":true}')
    local _, saveFuture = Config.open(path, json, warn)
    expect(false, saveFuture(Config.defaults()), "Reject future schema write")
    expect(88, json.decode(read(path)).schemaVersion, "Keep future config intact")
end

print(string.format("%d checks passed%s", passed, arg and arg[2] and "" or " (JSON file checks skipped)"))
