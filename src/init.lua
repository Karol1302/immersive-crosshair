local Config = require("config")
local GameState = require("game_state")
local Hud = require("hud_controller")
local Logger = require("logger")
local Rules = require("rules")
local Settings = require("settings")

local log = Logger.new()
local stateReader, hud, config, save
local needsUpdate = false
local elapsed = 0
local previous, decision, reason
local nativeColorAvailable = false

local function changed()
    needsUpdate = true
end

local function readState()
    local valid, state = pcall(stateReader.read, false)
    if valid then return state end
    log.warn("Game state unavailable: " .. tostring(state))
    return { active = false, context = "stateUnavailable" }
end

local function refresh(force, controller)
    local state = readState()
    if force or not previous or state.ads ~= previous.ads or state.dual ~= previous.dual
        or state.reticleAiming ~= previous.reticleAiming
        or state.drawn ~= previous.drawn or state.active ~= previous.active or state.context ~= previous.context
        or state.right ~= previous.right or state.left ~= previous.left then
        decision, reason = Rules.evaluate(state, config)
    end
    previous = state
    hud.apply(state, decision, false, controller, reason, config.opacityNative, config.opacityDot)
end

local function isPassive()
    return not config.enabled or (config.activeProfile == "vanilla" and config.opacityNative == 100
        and not (nativeColorAvailable and (config.colors.native.enabled or config.colors.native.hostileEnabled)))
end

local function guarded(label, action)
    return function(...)
        local ok, errorMessage = pcall(action, ...)
        if not ok then
            log.warn(label .. ": " .. tostring(errorMessage))
            if hud then pcall(hud.clear) end
        end
    end
end

local function hook(timing, class, method, action)
    local ok, errorMessage = pcall(timing, class, method, guarded(class .. "." .. method, action))
    if not ok then log.warn("Hook unavailable for " .. class .. "." .. method .. ": " .. tostring(errorMessage)) end
end

local function attach(controller)
    hud.attach(controller)
    changed()
end

local function detach()
    hud.clear()
    stateReader.clear()
    previous = nil
end

registerForEvent("onInit", guarded("Initialization failed", function()
    -- GetMod is available at onInit; both supported CET mods export a table.
    local dualMod = GameState.hasDualMod(GetMod)
    stateReader = GameState.new(dualMod)
    if dualMod then print("[Immersive Crosshair] Optional dual-wield mod detected.") end
    hud = Hud.new(log.warn)
    config, save = Config.open("config.json", json, log.warn)
    local settingsAvailable, nativeSettings = pcall(GetMod, "nativeSettings")
    if not settingsAvailable or type(nativeSettings) ~= "table" then nativeSettings = nil end
    nativeColorAvailable = nativeSettings ~= nil
    hud.setColors(nativeSettings and config.colors or nil)

    local container = "gameuiCrosshairContainerController"
    local controller = "gameuiCrosshairBaseGameController"
    hook(ObserveAfter, container, "OnInitialize", attach)
    hook(ObserveAfter, container, "OnPlayerAttach", attach)
    hook(ObserveBefore, container, "OnPlayerDetach", detach)
    hook(ObserveBefore, container, "OnUninitialize", detach)
    for _, method in ipairs({ "OnWeaponSwap", "OnPSMVisionStateChanged", "OnPSMVehicleInTPPChanged" }) do
        hook(ObserveAfter, container, method, function(self)
            if not hud.isAttached() then attach(self) end
            changed()
        end)
    end
    local function reticleChanged(self)
        changed()
        if not isPassive() and hud.isAttached() and self:IsActive() then
            -- Apply before rendering the marks that the native transition just updated.
            refresh(false, self)
        end
    end
    hook(ObserveAfter, controller, "OnPSMCrosshairStateChanged", reticleChanged)
    hook(ObserveAfter, controller, "UpdateCrosshairState", reticleChanged)
    hook(ObserveAfter, controller, "OnPreIntro", reticleChanged)
    hook(ObserveBefore, controller, "OnPreOutro", function(self)
        if not isPassive() and hud.isAttached() then hud.hideSmartFallbackOutro(self) end
    end)
    hook(ObserveAfter, controller, "OnPreOutro", changed)
    hook(ObserveAfter, controller, "UpdateCrosshairGUIState", function(self)
        if not isPassive() then hud.syncColor(self) end
    end)
    hook(ObserveAfter, "CrosshairGameController_Simple", "ApplyCrosshairGUIState", function(self, state)
        if not isPassive() then hud.syncColor(self, state) end
    end)
    hook(ObserveAfter, "CrosshairGameController_Launcher", "OnPSMLeftHandCyberwareStateChanged", reticleChanged)
    for _, method in ipairs({ "OnItemAddedToSlot", "OnItemRemovedFromSlot", "OnUpperBodyStateChange", "OnVehicleStateChange" }) do
        hook(ObserveAfter, "PlayerPuppet", method, changed)
    end

    local ok, errorMessage = pcall(function()
        Settings.bind(nativeSettings, config, function()
            hud.setColors(config.colors)
            save(config)
            if isPassive() then hud.release() end
            changed()
        end, log)
    end)
    if not ok then log.warn("Settings menu unavailable: " .. tostring(errorMessage)) end
end))

registerForEvent("onUpdate", guarded("HUD update failed", function(delta)
    if not config or not hud.isAttached() then return end
    if isPassive() and not needsUpdate then return end
    elapsed = elapsed + delta
    if not needsUpdate and elapsed < 0.18 then return end
    elapsed = 0
    local force = needsUpdate
    needsUpdate = false
    refresh(force)
end))

registerForEvent("onShutdown", guarded("HUD cleanup failed", function()
    if hud then detach() end
end))

return {}
