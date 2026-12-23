local Rules = {}

Rules.profiles = { "minimalDualAds", "smartOnly", "vanilla", "custom" }
Rules.modes = { "vanilla", "none", "dot" }
Rules.firearmModes = { "vanilla", "none", "dot", "dotHipVanillaAds" }
Rules.crosshairOverrides = { "off", "brackets", "triad" }
Rules.nativeDotModes = { "dot", "none" }
Rules.behaviorModes = { "vanilla", "none", "dot", "vanillaAds", "dotAds", "dotHipVanillaAds" }
Rules.singleModes = { "byType", unpack(Rules.behaviorModes) }
Rules.weaponTypes = {
    "pistol", "revolver", "smg", "assaultRifle", "shotgun", "lmg",
    "precisionRifle", "smart", "sniperRifle", "melee", "fists", "gorillaArms", "mantisBlades", "monowire", "launcher", "unknown",
}

local presets = {
    minimalDualAds = { single = "byType", dual = "dotAds", throwing = "dotAds" },
    smartOnly = { single = "byType", dual = "none", throwing = "none" },
}

local function decide(mode, ads, reason)
    if mode == "vanillaAds" then return ads and "vanilla" or "none", reason end
    if mode == "dotAds" then return ads and "dot" or "none", reason end
    if mode == "dotHipVanillaAds" then return ads and "vanilla" or "dot", reason end
    return mode, reason
end

local function pistolMode(mode, ads, reticleAiming, reason)
    if mode ~= "dot" then return decide(mode, ads, reason) end
    if reticleAiming == nil then return ads and "vanilla" or "dot", reason end
    if reticleAiming then return "vanilla", reason end
    if ads then return "none", reason end
    return "dot", reason
end

local function pairMode(weapon, config, ads, reticleAiming)
    local kind = weapon.weaponType or "unknown"
    if kind == "throwing" then return decide(config.general.throwing, ads) end
    if weapon.evolution == "smart" then kind = "smart" end
    local mode = config.weaponType[kind] or config.weaponType.unknown
    if kind == "pistol" then return pistolMode(mode, ads, reticleAiming) end
    return decide(mode, ads)
end

local function pairDecision(state, config)
    local right, left = state.right, state.left
    if not right or not left then return "vanilla", "incompleteState" end
    if (state.ads or state.reticleAiming) and
        (right.weaponType == "sniperRifle" or left.weaponType == "sniperRifle") then
        return "vanilla", "sniper.ads"
    end
    local priority = { none = 1, dot = 2, vanilla = 3 }
    local a, b = pairMode(right, config, state.ads, state.reticleAiming), pairMode(left, config, state.ads, state.reticleAiming)
    if not priority[a] or not priority[b] then return "vanilla", "incompleteState" end
    return priority[a] >= priority[b] and a or b, "dual.weaponTypes"
end

function Rules.typeDefault(kind)
    if kind == "smart" then return "vanilla" end
    return "none"
end

function Rules.typeModes(kind)
    if kind == "melee" or kind == "fists" then return Rules.nativeDotModes end
    if kind == "pistol" then return Rules.modes end
    if kind == "sniperRifle" or kind == "gorillaArms" or kind == "mantisBlades" or kind == "monowire" or kind == "launcher" then
        return Rules.modes
    end
    return Rules.firearmModes
end

function Rules.evaluate(state, config)
    if not config.enabled then return "vanilla", "disabled" end
    if config.activeProfile == "vanilla" then return "vanilla", "profile.vanilla" end
    if not state.active then return "vanilla", state.context or "inactive" end
    if state.context == "launcher" then return config.weaponType.launcher, "weaponType.launcher" end
    if not state.drawn then return "vanilla", "holstered" end
    if state.ads == nil or state.dual == nil then return "vanilla", "incompleteState" end

    local ads = state.ads
    if state.context == "vehicle" then
        return config.special.vehicle, "vehicle"
    elseif state.context then
        return "vanilla", state.context
    end
    if state.dual then
        if state.dualMod then return pairDecision(state, config) end
        return decide(config.general.dual, ads, "dual")
    end

    local weapon = state.right or state.left
    local kind = weapon and weapon.weaponType or "unknown"
    if kind == "sniperRifle" then
        if ads or state.reticleAiming then return "vanilla", "sniper.ads" end
        return config.weaponType.sniperRifle, "sniper.hip"
    end
    if kind == "throwing" then return decide(config.general.throwing, ads, "throwing") end
    if kind == "melee" or kind == "fists" then
        local mode = config.weaponType[kind]
        return mode == "dot" and "vanilla" or "none", "weaponType." .. kind
    end
    if kind == "gorillaArms" or kind == "mantisBlades" or kind == "monowire" or kind == "launcher" then
        return config.weaponType[kind], "weaponType." .. kind
    end
    if config.general.single ~= "byType" then
        return decide(config.general.single, ads, "single")
    end
    if weapon and weapon.evolution == "smart" then kind = "smart" end
    if kind == "pistol" then return pistolMode(config.weaponType.pistol, ads, state.reticleAiming, "weaponType.pistol") end
    return decide(config.weaponType[kind] or config.weaponType.unknown, ads, "weaponType." .. kind)
end

function Rules.preset(profile)
    local source = presets[profile] or presets.minimalDualAds
    local result = {}
    for key, mode in pairs(source) do result[key] = mode end
    return result
end

return Rules
