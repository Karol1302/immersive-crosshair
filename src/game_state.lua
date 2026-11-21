local Weapon = require("weapon_classifier")
local GameState = {}

function GameState.hasDualMod(getMod)
    for _, name in ipairs({ "DualWieldEverything", "ExpandedDualWielding" }) do
        local ok, mod = pcall(getMod, name)
        if ok and type(mod) == "table" and mod.enabled ~= false then return true end
    end
    return false
end

local function number(value)
    return tonumber(EnumInt(value))
end

local function readSmartStats(player, weapon)
    local stats = Game.GetStatsSystem()
    if not IsDefined(stats) then return end
    return stats:GetStatValue(player:GetEntityID(), gamedataStatType.HasSmartLink) > 0,
        stats:GetStatBoolValue(weapon:GetEntityID(), gamedataStatType.ShouldIgnoreSmartUI)
end

local function readLauncherSlot(player)
    local transaction = Game.GetTransactionSystem()
    if not IsDefined(transaction) then return end
    local item = transaction:GetItemInSlot(player, TweakDBID.new("AttachmentSlots.WeaponLeft"))
    if IsDefined(item) and WeaponObject.IsOfType(item:GetItemID(), gamedataItemType.Cyb_Launcher) then return item end
end

function GameState.new(dualMod)
    local previous = {}
    local upperAim = number(gamePSMUpperBodyStates.Aim)
    local normalVision = number(gamePSMVision.Default)
    local hip = number(gamePSMCrosshairStates.HipFire)
    local aim = number(gamePSMCrosshairStates.Aim)
    local cyberware = number(gamePSMCrosshairStates.LeftHandCyberware)
    local safe = number(gamePSMCrosshairStates.Safe)
    local default = number(gamePSMCrosshairStates.Default)
    local reload = number(gamePSMCrosshairStates.Reload)
    local sprint = number(gamePSMCrosshairStates.Sprint)
    local defs

    local function describe(hand, weapon)
        if not IsDefined(weapon) then
            previous[hand] = nil
            return nil
        end
        local id = EntityID.ToDebugStringDecimal(weapon:GetEntityID())
        local cached = previous[hand]
        if cached and cached.id == id and cached.metadataReady then return cached end
        local result = Weapon.describe(weapon, id)
        previous[hand] = result
        return result
    end

    local function read(debug)
        local player = Game.GetPlayer()
        if not IsDefined(player) then return { active = false, context = "noPlayer" } end
        defs = defs or Game.GetAllBlackboardDefs()
        local psm = player:GetPlayerStateMachineBlackboard()
        if not IsDefined(psm) then return { active = false, context = "noPlayerState" } end

        local ui = Game.GetBlackboardSystem():Get(defs.UI_System)
        if not IsDefined(ui) or ui:GetBool(defs.UI_System.IsInMenu) then return { active = false, context = "menu" } end
        local photo = Game.GetPhotoModeSystem()
        if IsDefined(photo) and photo:IsPhotoModeActive() then return { active = false, context = "photoMode" } end
        local hud = player:GetHudManager()
        if IsDefined(hud) then
            if hud:IsBraindanceActive() then return { active = false, context = "braindance" } end
            if hud:IsQuickHackPanelOpened() then return { active = false, context = "quickhack" } end
        end

        local keys = defs.PlayerStateMachine
        local state = { active = true, ads = psm:GetInt(keys.UpperBody) == upperAim, dualMod = dualMod == true }
        local stateId = psm:GetInt(keys.Crosshair)
        state.crosshairState = stateId
        state.reticleAiming = stateId == aim
        state.sprinting = stateId == sprint
        state.transient = stateId == default or stateId == reload or stateId == sprint
        local nativeDual = psm:GetBool(keys.IsDualWielding)
        local right = GameObject.GetRightActiveWeapon(player)
        local left = GameObject.GetLeftActiveWeapon(player)
        state.right, state.left = describe("right", right), describe("left", left)
        state.drawn = state.right ~= nil or state.left ~= nil
        if nativeDual == false then state.dual = false end
        if nativeDual and state.right and state.left and state.right.id ~= state.left.id then state.dual = true end

        if psm:GetInt(keys.Vision) ~= normalVision then
            state.context = "vision"
        elseif stateId == safe then
            state.context = "safe"
        elseif stateId == cyberware then
            if not state.left or state.left.weaponType ~= "launcher" then
                local ok, item = pcall(readLauncherSlot, player)
                if ok and IsDefined(item) then
                    local equipped = describe("left", item)
                    equipped.weaponType, equipped.itemType = "launcher", "Cyb_Launcher"
                    state.left = equipped
                end
            end
            if state.left and state.left.weaponType == "launcher" then
                state.context, state.drawn = "launcher", true
            else
                state.context = "cyberwareHud"
            end
        elseif stateId ~= hip and stateId ~= aim and not state.transient then
            state.context = "specialCrosshair"
        elseif IsDefined(player:GetMountedVehicle()) then
            state.context = "vehicle"
            state.drawn = true
        end
        local main = state.right or state.left
        if debug and not state.context and state.dual == false and main and main.evolution == "smart" then
            local ok, link, ignored = pcall(readSmartStats, player, state.right and right or left)
            if ok then state.smartLink, state.smartUIIgnored = link, ignored end
        end
        return state
    end

    return {
        read = read,
        clear = function() previous = {} end,
    }
end

return GameState
