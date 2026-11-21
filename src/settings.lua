local Config = require("config")
local Rules = require("rules")
local Settings = {}

local tab = "/immersiveCrosshairRules"
local categories = {
    { "general", "General" }, { "combat", "Combat Rules" }, { "weapons", "Weapon Types" },
    { "appearance", "Appearance" }, { "experimental", "Experimental" },
}
local titles = {
    minimalDualAds = "Immersive", smartOnly = "Smart Only", vanilla = "Vanilla", custom = "Custom",
    byType = "By Weapon Type", none = "None", dot = "Dot",
    vanillaAds = "Vanilla While Aiming", dotAds = "Dot While Aiming", dotHipVanillaAds = "Dot Hip / Vanilla ADS",
    pistol = "Pistols", revolver = "Revolvers", smg = "SMGs", assaultRifle = "Assault Rifles", shotgun = "Shotguns",
    lmg = "LMGs", precisionRifle = "Precision Rifles", sniperRifle = "Sniper Rifles (Hip Fire)", melee = "Melee Weapons",
    fists = "Fists", gorillaArms = "Gorilla Arms", mantisBlades = "Mantis Blades", monowire = "Monowire",
    launcher = "Projectile Launch System", unknown = "Unknown / Modded Weapons",
    smart = "Smart Weapons",
    off = "Off", brackets = "E3 Crosshair", triad = "Crysis Crosshair",
}
local standaloneTypes = { sniperRifle = true, melee = true, fists = true, gorillaArms = true,
    mantisBlades = true, monowire = true, launcher = true }

local function indexOf(values, current)
    for index, value in ipairs(values) do
        if value == current then return index end
    end
    return 1
end

function Settings.bind(ui, cfg, change, log)
    if not ui then return end
    local syncing = false
    local handles = {}
    local defaults = Config.defaults()
    local function sync()
        syncing = true
        local ok, err = pcall(function()
            for _, control in ipairs(handles) do ui.setOption(control.handle, control.get()) end
        end)
        syncing = false
        if not ok then log.warn("Could not synchronize the settings menu: " .. tostring(err)) end
    end

    local function edit(target, key, value, custom)
        if syncing or value == nil or target[key] == value then return end
        target[key] = value
        if target == cfg.weaponType and not standaloneTypes[key] then cfg.general.single = "byType" end
        if custom then cfg.activeProfile = "custom" end
        change()
        if custom then sync() end
    end

    local function selector(path, label, values, get, default, set, description)
        local labels = {}
        for index, value in ipairs(values) do labels[index] = titles[value] end
        local function readIndex() return indexOf(values, get()) end
        local handle = ui.addSelectorString(tab .. "/" .. path, label, description or "", labels, readIndex(),
            indexOf(values, default), function(index) if not syncing and values[index] then set(values[index]) end end)
        handles[#handles + 1] = { handle = handle, get = readIndex }
    end

    local function mode(path, label, modes, group, key)
        local target = cfg[group]
        selector(path, label, modes, function() return target[key] end, defaults[group][key],
            function(value) edit(target, key, value, true) end)
    end

    local function toggle(path, label, key)
        local function get() return cfg[key] end
        local handle = ui.addSwitch(tab .. "/" .. path, label, "", get(), defaults[key],
            function(value) edit(cfg, key, value, false) end)
        handles[#handles + 1] = { handle = handle, get = get }
    end

    local function reset()
        if syncing then return end
        Config.reset(cfg)
        change()
        sync()
    end

    ui.addTab(tab, "Immersive Crosshair")
    for _, item in ipairs(categories) do ui.addSubcategory(tab .. "/" .. item[1], item[2]) end
    toggle("general", "Enable Mod", "enabled")
    selector("general", "Active Profile", Rules.profiles,
        function() return cfg.activeProfile end, defaults.activeProfile, function(value)
            if cfg.activeProfile == value then return end
            Config.applyProfile(cfg, value)
            change()
            sync()
        end)
    ui.addButton(tab .. "/general", "Restore Defaults", "", "Reset", 36, reset)
    ui.registerRestoreDefaultsCallback(tab, true, reset)

    mode("combat", "Single Firearms", Rules.singleModes, "general", "single")
    mode("combat", "Dual Wield", Rules.behaviorModes, "general", "dual")
    mode("combat", "Throwables", Rules.behaviorModes, "general", "throwing")
    mode("combat", "Vehicles", { "vanilla", "none" }, "special", "vehicle")

    for _, key in ipairs(Rules.weaponTypes) do
        local modes = Rules.typeModes(key)
        mode("weapons", titles[key], modes, "weaponType", key)
    end

    local opacity = ui.addRangeInt(tab .. "/appearance", "Reticle Opacity", "", 0, 100, 5, cfg.opacity, defaults.opacity,
        function(value) if not syncing then edit(cfg, "opacity", value, false) end end)
    handles[#handles + 1] = { handle = opacity, get = function() return cfg.opacity end }

    selector("experimental", "Override Default Crosshair", Rules.crosshairOverrides,
        function() return cfg.crosshairOverride end, defaults.crosshairOverride,
        function(value) edit(cfg, "crosshairOverride", value, false) end,
        "E3 and Crysis replace the standard firearm crosshair, even when set to None or Dot. Smart and cyberware crosshairs stay unchanged.")

end

return Settings
