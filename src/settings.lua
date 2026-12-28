local Config = require("config")
local Rules = require("rules")
local Settings = {}

local tab = "/immersiveCrosshairRules"
local categories = {
    { "general", "General" }, { "combat", "Combat Rules" }, { "weapons", "Weapon Types" },
    { "colorNative", "Vanilla Color" }, { "hostileNative", "Vanilla Enemy Color" },
    { "colorDot", "Dot Color" }, { "hostileDot", "Dot Enemy Color" },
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

    for _, entry in ipairs({
        { "native", "colorNative", false }, { "native", "hostileNative", true },
        { "dot", "colorDot", false }, { "dot", "hostileDot", true },
    }) do
        local key, path, enemy = entry[1], entry[2], entry[3]
        if not enemy then
            local opacityKey = key == "native" and "opacityNative" or "opacityDot"
            local opacity = ui.addRangeInt(tab .. "/" .. path, "Opacity", "", 0, 100, 5,
                cfg[opacityKey], defaults[opacityKey], function(value) edit(cfg, opacityKey, value, false) end)
            handles[#handles + 1] = { handle = opacity, get = function() return cfg[opacityKey] end }
        end
        local enabledKey = enemy and "hostileEnabled" or "enabled"
        local channels = enemy and { "hostileRed", "hostileGreen", "hostileBlue" } or { "red", "green", "blue" }
        local function color() return cfg.colors[key] end
        local sliders, preview = {}, nil
        local function availability()
            local enabled = color()[enabledKey]
            for _, slider in ipairs(sliders) do
                pcall(function()
                    if slider.controller then
                        local root = slider.controller:GetRootWidget()
                        root:SetInteractive(enabled)
                        root:SetOpacity(enabled and 1 or 0.35)
                    end
                end)
            end
            if preview then pcall(function() if IsDefined(preview) then preview:SetOpacity(enabled and 1 or 0.35) end end) end
        end
        local function updatePreview()
            if preview then pcall(function()
                if IsDefined(preview) then preview:SetTintColor(color()[channels[1]], color()[channels[2]], color()[channels[3]], 255) end
            end) end
        end
        local label = enemy and "Custom Enemy Color" or "Fixed Color"
        local handle = ui.addSwitch(tab .. "/" .. path, label, "", color()[enabledKey], false,
            function(value) edit(color(), enabledKey, value, false); availability() end)
        handles[#handles + 1] = { handle = handle, get = function() return color()[enabledKey] end }
        for index, name in ipairs({ "Red", "Green", "Blue" }) do
            local channel = channels[index]
            local slider
            slider = ui.addRangeInt(tab .. "/" .. path, name, "", 0, 255, 1,
                color()[channel], defaults.colors[key][channel], function(value)
                    if not syncing then
                        if color()[enabledKey] then
                            edit(color(), channel, value, false)
                        else
                            syncing = true
                            local ok, err = pcall(ui.setOption, slider, color()[channel])
                            syncing = false
                            if not ok then log.warn("Could not reset disabled slider: " .. tostring(err)) end
                        end
                    end
                    updatePreview()
                end)
            sliders[#sliders + 1] = slider
            handles[#handles + 1] = { handle = slider, get = function() return color()[channel] end }
        end
        if ui.addCustom then
            ui.addCustom(tab .. "/" .. path, function(parent)
                local ok, err = pcall(function()
                    local widget = NewObject("inkRectangleWidget")
                    widget:SetSize(120, 20)
                    widget:SetInteractive(false)
                    widget:SetTintColor(color()[channels[1]], color()[channels[2]], color()[channels[3]], 255)
                    widget:Reparent(parent)
                    preview = widget
                    availability()
                end)
                if not ok then log.warn("Color preview unavailable: " .. tostring(err)) end
            end)
        end
    end

end

return Settings
