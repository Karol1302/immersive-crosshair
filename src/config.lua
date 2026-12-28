local Rules = require("rules")
local Config = { schemaVersion = 15 }

local function colorDefaults()
    local result = {}
    for _, key in ipairs({ "dot", "native" }) do
        result[key] = { enabled = false, red = 29, green = 235, blue = 255, hostileEnabled = false, hostileRed = 255, hostileGreen = 0, hostileBlue = 0 }
    end
    return result
end

local function contains(values, value)
    for _, choice in ipairs(values) do
        if choice == value then return true end
    end
    return false
end

local function object(value)
    return type(value) == "table" and value or {}
end

function Config.applyProfile(config, profile)
    config.activeProfile = profile
    if profile == "custom" or profile == "vanilla" then return end
    for key, value in pairs(Rules.preset(profile)) do config.general[key] = value end
    for _, key in ipairs(Rules.weaponTypes) do config.weaponType[key] = Rules.typeDefault(key) end
    config.special.vehicle = "vanilla"
end

local legacyMode = { always = "vanilla", never = "none", ads = "vanillaAds", hip = "vanillaHip", vanilla = "vanilla" }

local function migrateLegacy(data)
    local general, special = data.general, data.special
    local profile = data.activeProfile
    local oldBase = data.baseProfile or profile
    local adsOnly = oldBase == "adsOnly" or profile == "adsOnly"
    local smartOnly = oldBase == "smartOnly"
    local custom = profile == "custom" or profile == "vanilla" or adsOnly
    local function convertPair(hip, aim, defaultAim, hiddenMode)
        local hipMode = legacyMode[general[hip]]
        local hipVisible = hipMode == "vanilla" or hipMode == "vanillaHip"
        local aimMode = legacyMode[general[aim]]
        local aimVisible = aimMode == "vanilla" or aimMode == "vanillaAds" or (aimMode == nil and defaultAim)
        if hipVisible then return aimVisible and "vanilla" or "vanillaHip" end
        return aimVisible and "vanillaAds" or hiddenMode
    end

    if custom then
        general.single = convertPair("singleHip", "singleAds", adsOnly, "byType")
        general.dual = convertPair("dualHip", "dualAds", not smartOnly, "none")
        general.throwing = legacyMode[data.weaponType.throwing] or legacyMode[special.throwing] or "none"
        general.smart = legacyMode[object(data.evolution).smart] or legacyMode[general.smart] or (adsOnly and "vanillaAds" or "vanilla")
    else
        for key, value in pairs(Rules.preset(profile)) do general[key] = value end
    end
    if profile == "adsOnly" then data.activeProfile = "custom" end

    local oldArms = legacyMode[data.weaponType.cyberware] or legacyMode[special.cyberware]
    data.weaponType.cyberware = (oldArms == "vanilla" or oldArms == "vanillaHip") and "vanilla" or "none"
    for _, key in ipairs(Rules.weaponTypes) do
        if key ~= "gorillaArms" and key ~= "mantisBlades" and key ~= "monowire" and key ~= "launcher" then
            local mode = legacyMode[data.weaponType[key]] or legacyMode[special[key]]
            data.weaponType[key] = (mode == "vanilla" or mode == "vanillaHip") and "vanilla" or "none"
        end
    end
    special.vehicle = legacyMode[special.vehicle] or "vanilla"

    data.baseProfile, data.weaponType.throwing = nil, nil
    data.keepDeadeye = nil
    general.singleHip, general.singleAds, general.dualHip, general.dualAds = nil, nil, nil, nil
    special.melee, special.throwing, special.cyberware = nil, nil, nil
end

local function migrateWeaponTypes(data)
    for _, key in ipairs({ "single", "dual", "throwing" }) do
        if data.general[key] == "vanillaHip" then data.general[key] = "vanilla" end
    end
    local types, smart = data.weaponType, data.general.smart
    if smart == "vanillaHip" then smart = "vanilla" end
    if smart == "vanillaAds" or smart == "dotAds" then smart = "none" end
    types.smart = smart or Rules.typeDefault("smart")
    types.fists = types.cyberware
    for _, key in ipairs({ "melee", "fists" }) do
        if types[key] == "vanilla" then types[key] = "dot" end
    end
    data.general.smart, data.special.scope, data.smartPriority, data.evolution = nil, nil, nil, nil
end

local function splitCyberware(data)
    local types = data.weaponType
    types.mantisBlades = types.mantisBlades or types.cyberware
    types.monowire = types.monowire or types.cyberware
    types.cyberware = nil
end

function Config.normalize(data)
    data = object(data)
    if type(data.schemaVersion) == "number" and data.schemaVersion > Config.schemaVersion then
        return nil, "configuration was created by a newer version"
    end
    if data.schemaVersion == nil or data.schemaVersion == 0 then
        data.activeProfile = data.activeProfile or data.profile
    end
    local oldSchema = tonumber(data.schemaVersion) or 0
    data.schemaVersion = Config.schemaVersion
    if type(data.enabled) ~= "boolean" then data.enabled = true end
    data.dualModWeaponTypes = nil
    data.debug, data.debugLogging = nil, nil
    if oldSchema < 8 then data.color = nil end
    local function opacity(value)
        if type(value) ~= "number" or value < 0 or value > 100 or value ~= math.floor(value) then return 100 end
        return value
    end
    local oldOpacity = opacity(data.opacity)
    data.opacityNative = opacity(data.opacityNative == nil and oldOpacity or data.opacityNative)
    data.opacityDot = opacity(data.opacityDot == nil and oldOpacity or data.opacityDot)
    data.opacity = nil
    data.crosshairOverride = nil
    data.general = object(data.general)
    data.weaponType = object(data.weaponType)
    data.special = object(data.special)
    data.colors = object(data.colors)
    data.colors.custom, data.colors.brackets, data.colors.triad = nil, nil, nil
    local colors = colorDefaults()
    for key, default in pairs(colors) do
        local color = object(data.colors[key])
        if type(color.enabled) ~= "boolean" then color.enabled = false end
        if type(color.hostileEnabled) ~= "boolean" then color.hostileEnabled = false end
        for _, channel in ipairs({ "red", "green", "blue", "hostileRed", "hostileGreen", "hostileBlue" }) do
            local value = color[channel]
            if type(value) ~= "number" or value ~= math.floor(value) or value < 0 or value > 255 then color[channel] = default[channel] end
        end
        data.colors[key] = color
    end
    if oldSchema < 11 then
        if data.general.single == "brackets" or data.general.single == "triad" then data.general.single = "vanilla" end
        for _, key in ipairs(Rules.weaponTypes) do
            if data.weaponType[key] == "brackets" or data.weaponType[key] == "triad" then data.weaponType[key] = "vanilla" end
        end
    end
    if oldSchema < 3 then migrateLegacy(data) end
    if oldSchema < 4 then migrateWeaponTypes(data) end
    if oldSchema < 5 then splitCyberware(data) end
    if oldSchema > 0 and oldSchema < 5 and data.weaponType.launcher == nil then
        data.weaponType.launcher = "vanilla"
    end
    if oldSchema < 6 and data.weaponType.smart == "frame" then data.weaponType.smart = "vanilla" end
    if oldSchema < 7 then data.weaponType.gorillaArms = data.weaponType.gorillaArms or data.weaponType.fists end
    if data.weaponType.pistol == "dotHipVanillaAds" then data.weaponType.pistol = "dot" end
    if not contains(Rules.profiles, data.activeProfile) then data.activeProfile = "minimalDualAds" end
    local defaults = Rules.preset(data.activeProfile)
    if not contains(Rules.singleModes, data.general.single) then data.general.single = defaults.single end
    for _, key in ipairs({ "dual", "throwing" }) do
        if not contains(Rules.behaviorModes, data.general[key]) then data.general[key] = defaults[key] end
    end
    for _, key in ipairs(Rules.weaponTypes) do
        local allowed = Rules.typeModes(key)
        if not contains(allowed, data.weaponType[key]) then data.weaponType[key] = Rules.typeDefault(key) end
    end
    if data.special.vehicle ~= "none" then data.special.vehicle = "vanilla" end
    return data
end

function Config.defaults()
    return Config.normalize({})
end

function Config.reset(data)
    Config.applyProfile(data, "minimalDualAds")
    data.enabled = true
    data.opacityNative, data.opacityDot = 100, 100
    data.colors = colorDefaults()
end

local function read(path)
    local file, err, code = io.open(path, "r")
    if not file then return nil, err, code end
    local content, readError = file:read("*a")
    file:close()
    return content, readError
end

local function write(path, content)
    local file, err = io.open(path, "w")
    if not file then return nil, err end
    local written, writeError = file:write(content)
    local closed, closeError = file:close()
    return written and closed, writeError or closeError
end

local function decode(codec, content)
    if not content or not content:find("^%s*{") then return nil end
    local ok, value = pcall(codec.decode, content)
    if ok and type(value) == "table" then return value end
end

local function missing(err, code)
    return code == 2 or (type(err) == "string" and err:lower():find("no such file", 1, true) ~= nil)
end

function Config.open(path, codec, warn)
    if type(codec) ~= "table" or type(codec.decode) ~= "function" or type(codec.encode) ~= "function" then
        warn("CET JSON support is unavailable. Settings changes are temporary.")
        return Config.defaults(), function() return false end
    end
    local content, err, code = read(path)
    local data = decode(codec, content)
    local canWrite = content ~= nil or missing(err, code)
    local needsSave = not data or data.schemaVersion ~= Config.schemaVersion

    if not data and canWrite then
        if content then warn("Invalid config detected. Recovery preserves it as config.json.invalid.") end
        local backup = read(path .. ".bak")
        data = decode(codec, backup)
        if data then warn("Recovered settings from config.json.bak.") end
    elseif not canWrite then
        warn("Could not read config: " .. tostring(err))
    end

    local normalized, validationError = Config.normalize(data)
    if not normalized then
        warn(validationError .. ". Settings changes are temporary.")
        canWrite = false
        normalized = Config.defaults()
    end

    local function save(settings)
        if not canWrite then return false end
        local ok, encoded = pcall(codec.encode, settings)
        if not ok or not decode(codec, encoded) then
            warn("Could not encode config: " .. tostring(encoded))
            return false
        end
        local function failed(message, failure)
            warn(message .. ": " .. tostring(failure))
            return false
        end
        local temp, backup = path .. ".tmp", path .. ".bak"
        local prepared, prepareError = write(temp, encoded .. "\n")
        if not prepared then return failed("Could not prepare config", prepareError) end

        local current, readError, readCode = read(path)
        local rotated = false
        if current then
            local currentData = decode(codec, current)
            if currentData then
                local _, versionError = Config.normalize(currentData)
                if versionError then return failed("Could not replace config", versionError) end
                local existingBackup, backupError, backupCode = read(backup)
                if existingBackup then
                    local removed, removeError = os.remove(backup)
                    if not removed then return failed("Could not replace config backup", removeError) end
                elseif not missing(backupError, backupCode) then
                    return failed("Could not read config backup", backupError)
                end
                -- CET rejects renaming onto an existing file, including on Windows.
                local moved, moveError = os.rename(path, backup)
                if not moved then return failed("Could not back up config", moveError) end
                rotated = true
            else
                local preserved, preserveError = write(path .. ".invalid", current)
                if not preserved then return failed("Could not preserve invalid config", preserveError) end
                local removed, removeError = os.remove(path)
                if not removed then return failed("Could not replace invalid config", removeError) end
            end
        elseif not missing(readError, readCode) then
            return failed("Could not read config", readError)
        end

        local committed, commitError = os.rename(temp, path)
        if committed then return true end
        if rotated then os.rename(backup, path) end
        return failed("Could not save config", commitError)
    end

    if needsSave and canWrite then save(normalized) end
    return normalized, save
end

return Config
