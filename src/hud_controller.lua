local Hud = {}
local smartFrameCorner = "smartGun/smartGunFrame/smartGunFrame/smartGunFrameTop/smartGunFrameTopLeft"
local launcherClass = "CrosshairGameController_Launcher"

-- These fields identify reticle marks in the 2.5 REDmod controllers. Charge,
-- tracking, and optic widgets have separate bindings.
local fourSides = { "m_leftPart", "m_rightPart", "m_topPart", "m_botPart" }
local reticleParts = { "m_leftPart", "m_rightPart", "m_topPart", "m_bottomPart", "m_horiPart", "m_vertPart" }
local smartParts = {
    "m_leftPart", "m_rightPart", "m_leftPartExtra", "m_rightPartExtra",
    "m_topPart", "m_bottomPart", "m_horiPart", "m_vertPart",
}
local partRefs = {
    CrosshairGameController_Basic = { "m_leftPart", "m_rightPart", "m_upPart", "m_downPart", "m_centerPart" },
    CrosshairGameController_Simple = reticleParts,
    CrosshairGameController_Tech_Round = reticleParts,
    CrosshairGameController_Hercules = smartParts,
    Crosshair_Power_Defender = fourSides,
    Crosshair_Power_Overture = fourSides,
    Crosshair_Power_Saratoga = fourSides,
    Crosshair_Power_Tactician = fourSides,
    Crosshair_Melee_Misc = { "m_targetColorChange" },
    Crosshair_Custom_HMG = reticleParts,
    gameuiDriverCombatMountedPowerWeaponCrosshairGameController = { "m_reticleLeft", "m_reticleRight" },
}
-- The 2.5 Ink assets place the unbound center dots alongside the scripted marks.
-- Resolve leaf paths directly so charge bars and Smart locks stay separate.
local partPaths = {
    CrosshairGameController_Simple = {
        "reticle/hori", "reticle/vert", "reticle/bg_vert", "reticle/bg_horz",
        "reticle/crosshair/Details/top", "reticle/crosshair/Details/bot",
        "reticle/crosshair/Details/left", "reticle/crosshair/Details/right", "reticle/crosshair/dot",
    },
    CrosshairGameController_Melee = { "dot" },
    CrosshairGameController_Mantis_Blade = {
        "center/dot", "center/hairs/blade_1", "center/hairs/blade_2", "center/hairs/blade_3",
        "legs/bottom-R/BR", "legs/bottom-L/BL", "nose/nose-L/mantis_blade_bg", "nose/nose-R/mantis_blade_bg",
        "scales-R/mantis_blade_bg", "scales-R/s_side", "scales-L/mantis_blade_bg", "scales-L/s_side",
        "scales_small/arrow-L/mantis_blade_bg", "scales_small/arrow-R/mantis_blade_bg",
    },
    Crosshair_Melee_Nano_Wire = {
        "dot", "1_frame/frame_scales_R_scl", "1_frame/frame_scales_L_scl", "4_box/box_left", "4_box/box_right",
        "4_box/arrows/arrow_bottom", "4_box/arrows/arrow_top",
        "5_hairlines/hair_top", "5_hairlines/hair_bottom", "5_hairlines/hair_topBG", "5_hairlines/hair_bottomBG",
        "5_hairlines/inkRectangleWidget10",
    },
    [launcherClass] = { "dotgrid", "Area" },
    -- Knife side dots only appear in the game's knifeReloading style.
    Crosshair_Melee_Knife = {
        "dot", "crosshairVert/top", "crosshairVert/bottom", "crosshairVert/vert",
        "crosshairHori/markL", "crosshairHori/markR",
    },
    CrosshairGameController_Smart_Rifl = {
        "reticle_no_smart_link/hori", "reticle_no_smart_link/vert",
        "reticle_no_smart_link/bg_vert", "reticle_no_smart_link/bg_horz",
        "reticle_no_smart_link/crosshair/top", "reticle_no_smart_link/crosshair/bot",
        "reticle_no_smart_link/crosshair/left", "reticle_no_smart_link/crosshair/right",
        "reticle_no_smart_link/crosshair/leftExtra", "reticle_no_smart_link/crosshair/rightExtra",
        "reticle_no_smart_link/crosshair/dot", "smartGun/dotContainer/dot",
        smartFrameCorner,
        "smartGun/smartGunFrame/smartGunFrame/smartGunFrameTop/smartGunFrameTopRight",
        "smartGun/smartGunFrame/smartGunFrame/smartGunFrameBottom/smartGunFrameBottomLeft",
        "smartGun/smartGunFrame/smartGunFrame/smartGunFrameBottom/smartGunFrameBottomRight",
        "smartGun/smartGunBG/smartGunFrameTopLeft",
        "smartGun/smartGunBG/smartGunBG/smartBgTop/smartBgTopLeft",
        "smartGun/smartGunBG/smartGunBG/smartBgTop/smartBgTopCenter",
        "smartGun/smartGunBG/smartGunBG/smartBgTop/smartBgTopRight",
        "smartGun/smartGunBG/smartGunBG/smartBgBottom/smartBgBottomLeft",
        "smartGun/smartGunBG/smartGunBG/smartBgBottom/smartBgBottomCenter",
        "smartGun/smartGunBG/smartGunBG/smartBgBottom/smartBgBottomRight",
        "smartFots/dotTopLeft", "smartFots/dotTopRight", "smartFots/dotBottomLeft", "smartFots/dotBottomRight",
    },
}
local reticleBranches = {
    CrosshairGameController_Melee = { "triblink" },
    CrosshairGameController_Mantis_Blade = { "corners" },
    Crosshair_Melee_Nano_Wire = { "corners", "3_scope" },
    [launcherClass] = { "scopes", "arrows", "hair", "scales", "triblink" },
}
local smartDecorationBranches = {
    "smartGun/smartGunFluff",
    "smartGun/wmrk",
}
local opacityBranches = {
    CrosshairGameController_Tech_Round = { "chargeBar", "bottom_hip_bar", "realFluffText_1", "realFluffText_2" },
    CrosshairGameController_Tech_Hex = { "chargeBars", "fg", "fluffCanvas", "hori" },
    Crosshair_Tech_Omaha = { "chargeBar" },
    CrosshairGameController_Melee = { "chargeBar", "chargeBarRa" },
    CrosshairGameController_Mantis_Blade = { "scales_small/scales_small-R", "scales_small-L" },
    Crosshair_Melee_Knife = { "chargeBar", "preloader" },
    Crosshair_Melee_Nano_Wire = { "6_winch", "chargeBar" },
    [launcherClass] = { "chargeBars", "square" },
    CrosshairGameController_Smart_Rifl = {
        "smartFots/sizeBuffer/inkVerticalPanelBuffer/inkFlexWidgetBottom/fluffText",
        "smartFots/sizeBuffer/inkVerticalPanelBuffer/inkFlexWidgetBottom/fluffTextOffline",
    },
}
local deadeyePaths = {}
for class, prefix in pairs({
    CrosshairGameController_Simple = "reticle/crosshair/deadeye/",
    CrosshairGameController_Smart_Rifl = "reticle_no_smart_link/deadeye/",
}) do
    local paths = {}
    for _, name in ipairs({ "mainDot", "dotblack", "bgCircle/dot", "bgCircle/dotblack",
        "smallCrosshair/small1", "smallCrosshair/small2", "smallCrosshair/small3", "smallCrosshair/small4" }) do
        paths[#paths + 1] = prefix .. name
    end
    deadeyePaths[class] = paths
end
local directParts = {
    CrosshairGameController_Tech_Hex = { "m_leftBracket", "m_rightBracket", "m_centerPart" },
    Crosshair_Tech_Omaha = { "m_leftPart", "m_rightPart", "m_topPart" },
}
local leafClasses = {
    inkImageWidget = true, inkRectangleWidget = true, inkCircleWidget = true,
    inkShapeWidget = true, inkQuadShapeWidget = true, inkVectorGraphicWidget = true,
}

local function classOf(widget)
    return widget:GetClassName().value
end

local function isReticleLeaf(widget)
    return IsDefined(widget) and leafClasses[classOf(widget)] == true
end

local function childCount(widget)
    if not IsDefined(widget) or not widget.GetNumChildren then return 0 end
    return widget:GetNumChildren()
end

local function findChild(parent, name)
    local expected = CName.new(name)
    for index = 0, childCount(parent) - 1 do
        local child = parent:GetWidgetByIndex(index)
        if IsDefined(child) and child:GetName() == expected then return child end
    end
end

local function followPath(root, path)
    local widget = root
    local first = true
    for component in path:gmatch("[^/]+") do
        if not (first and IsDefined(widget) and widget:GetName() == CName.new(component)) then
            widget = findChild(widget, component)
            if not IsDefined(widget) then return nil end
        end
        first = false
    end
    return widget
end

local function resolveParts(controller, paths)
    local result = {}
    for _, path in ipairs(paths or {}) do
        local widget = controller:GetChildWidgetByPath(CName.new(path))
        if not IsDefined(widget) then widget = followPath(controller:GetRootCompoundWidget(), path) end
        if isReticleLeaf(widget) then result[#result + 1] = widget end
    end
    return result
end

local function collectMarks(widget, result, includeText)
    if isReticleLeaf(widget) or (includeText and IsDefined(widget) and classOf(widget) == "inkTextWidget") then
        result[#result + 1] = widget
        return
    end
    for index = 0, childCount(widget) - 1 do collectMarks(widget:GetWidgetByIndex(index), result, includeText) end
end

local function getParts(controller, class)
    local result = resolveParts(controller, partPaths[class])
    -- Some authored aim branches repeat child names. Charge and target widgets live in separate branches.
    for _, path in ipairs(reticleBranches[class] or {}) do
        collectMarks(followPath(controller:GetRootCompoundWidget(), path), result)
    end
    if class == "CrosshairGameController_Smart_Rifl" then
        for _, path in ipairs(smartDecorationBranches) do
            collectMarks(followPath(controller:GetRootCompoundWidget(), path), result, true)
        end
    end
    if #result > 0 then return result end

    for _, field in ipairs(partRefs[class] or {}) do
        local ok, widget = pcall(function() return inkWidgetRef.Get(controller[field]) end)
        if ok and isReticleLeaf(widget) then result[#result + 1] = widget end
    end
    for _, field in ipairs(directParts[class] or {}) do
        local widget = controller[field]
        if isReticleLeaf(widget) then result[#result + 1] = widget end
    end
    return result
end

local function describeTree(root)
    local rows = {}
    local function visit(widget, parent, depth)
        if not IsDefined(widget) or depth > 4 or #rows == 32 then return end
        local path = parent .. tostring(widget:GetName().value)
        rows[#rows + 1] = path .. " (" .. classOf(widget) .. ")"
        for index = 0, math.min(childCount(widget), 32 - #rows) - 1 do
            visit(widget:GetWidgetByIndex(index), path .. "/", depth + 1)
        end
    end
    visit(root, "", 0)
    return #rows > 0 and table.concat(rows, ", ") or "no root widget"
end

local function visible(widget)
    for _ = 1, 24 do
        if not IsDefined(widget) then return true end
        if not widget:IsVisible() or widget:GetOpacity() <= 0.01 then return false end
        widget = widget:GetParentWidget()
    end
    return false
end

local function reticleReference(controller, class)
    if class ~= "CrosshairGameController_Melee" and class ~= "CrosshairGameController_Mantis_Blade"
        and class ~= "Crosshair_Melee_Nano_Wire" and class ~= "CrosshairGameController_Smart_Rifl" then return nil end
    local ref = controller.m_targetColorChange
    if ref and inkWidgetRef.IsValid(ref) then return ref end
end

local function sameLayout(group, key, ref)
    if not group or not IsDefined(group.root) then return false end
    -- A game controller can reuse its Ink tree for another weapon entity.
    if group.ref and ref then return inkWidgetRef.Equals(group.ref, ref) end
    return key == group.key
end

local function fistDotStatus(parts)
    local part = parts[1]
    if not part or not IsDefined(part.widget) then return "native fists dot unmapped" end
    return visible(part.widget) and "native fists dot visible" or "native fists dot hidden"
end

function Hud.new(warn)
    local container, dot, layout, launcherController, smartOutro
    local custom = {}
    local customFailed = {}
    local spread, aiming, sprinting, triadDistance
    local outgoing = {}
    local dotFailed = false
    local reported = {}
    for _, pathGroup in ipairs({ partPaths, deadeyePaths }) do
        for _, paths in pairs(pathGroup) do
            -- Ink must recover the whole path string, including its slash separators.
            for _, path in ipairs(paths) do
                if CName.new(path).value ~= path then CName.add(path) end
            end
        end
    end

    local function setHidden(parts, hidden)
        -- Only marks this mod hid are eligible for restoration.
        for _, part in ipairs(parts) do
            local widget = part.widget
            if IsDefined(widget) then
                if hidden and widget:IsVisible() then
                    part.hidden = true
                    widget:SetVisible(false)
                elseif not hidden and part.hidden then
                    part.hidden = nil
                    if not widget:IsVisible() then widget:SetVisible(true) end
                end
            end
        end
    end

    local function markList(widgets)
        for index, widget in ipairs(widgets) do widgets[index] = { widget = widget } end
        return widgets
    end

    local function setOpacity(parts, opacity)
        for _, part in ipairs(parts) do
            local widget = part.widget
            if IsDefined(widget) then
                local current = widget:GetOpacity()
                if opacity == 100 then
                    if part.originalOpacity ~= nil then
                        if part.appliedOpacity ~= nil and math.abs(current - part.appliedOpacity) < 0.0001 then
                            widget:SetOpacity(part.originalOpacity)
                        end
                        part.originalOpacity, part.appliedOpacity = nil, nil
                    end
                else
                    if part.appliedOpacity == nil or math.abs(current - part.appliedOpacity) >= 0.0001 then
                        part.originalOpacity = current
                    end
                    local target = part.originalOpacity * opacity / 100
                    if math.abs(current - target) >= 0.0001 then widget:SetOpacity(target) end
                    part.appliedOpacity = target
                end
            end
        end
    end

    local function fade(group, opacity)
        if not group then return end
        setOpacity(group.parts, opacity)
        setOpacity(group.deadeye, opacity)
        setOpacity(group.extra, opacity)
    end

    local function restore(group)
        if not group then return end
        setHidden(group.parts, false)
        setHidden(group.deadeye, false)
    end

    local function restoreSmartOutro(force)
        if smartOutro and (force or not IsDefined(smartOutro.root) or not visible(smartOutro.root)) then
            restore(smartOutro)
            smartOutro = nil
        end
    end

    local function hideSmartFallbackOutro(controller)
        if not IsDefined(controller) or not controller:IsActive()
            or classOf(controller) ~= "CrosshairGameController_Smart_Rifl" then return end
        restoreSmartOutro(true)
        local paths = {}
        for _, path in ipairs(partPaths.CrosshairGameController_Smart_Rifl) do
            if path:find("^reticle_no_smart_link/") then paths[#paths + 1] = path end
        end
        -- Smart's ordinary fallback can remain visible after its controller stops.
        smartOutro = {
            root = controller:GetRootWidget(),
            parts = markList(resolveParts(controller, paths)),
            deadeye = markList(resolveParts(controller, deadeyePaths.CrosshairGameController_Smart_Rifl)),
        }
        setHidden(smartOutro.parts, true)
        setHidden(smartOutro.deadeye, true)
    end

    local function restoreOutgoing(force)
        for group in pairs(outgoing) do
            if force or not IsDefined(group.root) or not visible(group.root) then
                restore(group)
                fade(group, 100)
                outgoing[group] = nil
            end
        end
    end

    local function hideDot()
        if IsDefined(dot) and dot:IsVisible() then dot:SetVisible(false) end
    end

    local function hideCustom(keep)
        for kind, widgets in pairs(custom) do
            if kind ~= keep then
                for _, widget in ipairs(widgets) do
                    if IsDefined(widget) and widget:IsVisible() then widget:SetVisible(false) end
                end
            end
        end
    end

    local function release()
        restoreSmartOutro(true)
        restore(layout)
        fade(layout, 100)
        restoreOutgoing(true)
        hideDot()
        hideCustom()
    end

    local function clear()
        release()
        if IsDefined(dot) then
            local parent = dot:GetParentWidget()
            if IsDefined(parent) then parent:RemoveChild(dot) end
        end
        for _, widgets in pairs(custom) do
            for _, widget in ipairs(widgets) do
                local parent = widget:GetParentWidget()
                if IsDefined(parent) then parent:RemoveChild(widget) end
            end
        end
        custom = {}
        customFailed = {}
        spread, aiming, sprinting, triadDistance = nil, nil, nil, nil
        container, dot, layout, launcherController, dotFailed = nil, nil, nil, nil, false
    end

    local function attach(controller)
        clear()
        container = controller
    end

    local function guiState(controller)
        if layout and layout.class == "CrosshairGameController_Simple" and layout.appliedState then
            return layout.appliedState
        end
        local ok, state = pcall(function() return controller:GetCurrentCrosshairGUIState() end)
        if ok and state then return state end
        ok, state = pcall(function()
            local ref = controller.m_targetColorChange
            if ref and inkWidgetRef.IsValid(ref) then return inkWidgetRef.GetState(ref) end
        end)
        if ok and state then return state end
        return CName.new("Default")
    end

    local function setColorState(widget, state)
        if IsDefined(widget) and widget:GetState() ~= state then widget:SetState(state) end
    end

    local function syncColor(controller, nativeState)
        if not IsDefined(container) or not IsDefined(controller) or not controller:IsActive()
            or not layout or classOf(controller) ~= layout.class then return end
        if not nativeState and layout.class == "CrosshairGameController_Simple" and layout.appliedState then return end
        if nativeState and layout.class == "CrosshairGameController_Simple" then layout.appliedState = nativeState end
        local state = nativeState or guiState(controller)
        if IsDefined(dot) and dot:IsVisible() then setColorState(dot, state) end
        for _, widgets in pairs(custom) do
            for _, widget in ipairs(widgets) do
                if IsDefined(widget) and widget:IsVisible() then setColorState(widget, state) end
            end
        end
    end

    local function showDot(opacity, colorState)
        if not IsDefined(dot) and not dotFailed then
            local ok, result = pcall(function()
                local widget = NewObject("inkImageWidget")
                widget:SetName(CName.new("immersiveCrosshairReticle"))
                widget:SetInteractive(false)
                widget:SetAtlasResource([[base\gameplay\gui\widgets\crosshair\master_crosshair.inkatlas]])
                widget:SetTexturePart(CName.new("dot"))
                widget:SetFitToContent(true)
                widget:SetAnchor(inkEAnchor.Centered)
                widget:SetAnchorPoint(0.5, 0.5)
                widget:SetTintColor(29, 235, 255, 255)
                widget:SetStyle([[base\gameplay\gui\widgets\crosshair\crosshair_colors.inkstyle]])
                widget:BindProperty(CName.new("tintColor"), CName.new("Crosshair.dotColor"))
                widget:SetVisible(false)
                widget:Reparent(container:GetRootWidget())
                return widget
            end)
            if ok then dot = result else
                dotFailed = true
                warn("Could not create the combat reticle: " .. tostring(result))
            end
        end
        if not IsDefined(dot) then return false end
        if math.abs(dot:GetOpacity() - opacity / 100) >= 0.0001 then dot:SetOpacity(opacity / 100) end
        setColorState(dot, colorState)
        if not dot:IsVisible() then dot:SetVisible(true) end
        return true
    end

    local function positionTriad()
        local widgets = custom.triad
        if not widgets then return end
        local extra = spread and math.min(14, (math.abs(spread.X) + math.abs(spread.Y)) * 0.12) or 0
        local distance = (aiming and 14 or 21) + extra * (aiming and 0.5 or 1) + (sprinting and 10 or 0)
        if triadDistance == distance then return end
        triadDistance = distance
        widgets[1]:SetTranslation(0, -distance)
        widgets[2]:SetTranslation(-distance * 0.8, distance * 0.75)
        widgets[3]:SetTranslation(distance * 0.8, distance * 0.75)
    end

    local function updateSpread(controller, value)
        if not IsDefined(container) or not IsDefined(controller) or not controller:IsActive()
            or classOf(controller) ~= "CrosshairGameController_Simple" or not custom.triad then return end
        if value and type(value.X) == "number" and type(value.Y) == "number" then
            spread = { X = value.X, Y = value.Y }
            if custom.triad[1]:IsVisible() then positionTriad() end
        end
    end

    local function showCustom(kind, opacity, colorState)
        if customFailed[kind] then return false end
        if not custom[kind] then
            local shapes = kind == "brackets" and {
                { -4, -34, 2, 10, 45 }, { 4, -34, 2, 10, -45 },
                { -4, 34, 2, 10, -45 }, { 4, 34, 2, 10, 45 },
                { -34, -4, 2, 10, 45 }, { -34, 4, 2, 10, -45 },
                { 34, -4, 2, 10, -45 }, { 34, 4, 2, 10, 45 },
            } or {
                { 0, -18, 1.5, 10, 0 }, { -15, 14, 2, 10, 45 }, { 15, 14, 2, 10, -45 },
            }
            local widgets = {}
            local ok, err = pcall(function()
                for _, shape in ipairs(shapes) do
                    local widget = NewObject("inkRectangleWidget")
                    widgets[#widgets + 1] = widget
                    widget:SetInteractive(false)
                    widget:SetAnchor(inkEAnchor.Centered)
                    widget:SetAnchorPoint(0.5, 0.5)
                    widget:SetSize(shape[3], shape[4])
                    widget:SetTranslation(shape[1], shape[2])
                    widget:SetRotation(shape[5])
                    widget:SetTintColor(29, 235, 255, 255)
                    widget:SetStyle([[base\gameplay\gui\widgets\crosshair\crosshair_colors.inkstyle]])
                    widget:BindProperty(CName.new("tintColor"), CName.new("Crosshair.mainColor"))
                    widget:SetVisible(false)
                    widget:Reparent(container:GetRootWidget())
                end
            end)
            if not ok then
                customFailed[kind] = true
                for _, widget in ipairs(widgets) do
                    local parent = widget:GetParentWidget()
                    if IsDefined(parent) then parent:RemoveChild(widget) end
                end
                warn("Could not create the custom reticle: " .. tostring(err))
                return false
            end
            custom[kind] = widgets
        end
        if kind == "triad" then positionTriad() end
        for _, widget in ipairs(custom[kind]) do
            if math.abs(widget:GetOpacity() - opacity / 100) >= 0.0001 then widget:SetOpacity(opacity / 100) end
            setColorState(widget, colorState)
            if not widget:IsVisible() then widget:SetVisible(true) end
        end
        return true
    end

    local function weaponID(controller)
        if not controller.GetWeaponItemObject then return nil end
        local ok, item = pcall(controller.GetWeaponItemObject, controller)
        if ok and IsDefined(item) then return EntityID.ToDebugStringDecimal(item:GetEntityID()) end
    end

    local function apply(state, decision, debug, observed, reason, opacity, crosshairOverride)
        opacity = opacity or 100
        restoreSmartOutro(false)
        local launcher = state.context == "launcher"
        local main = launcher and state.left or state.right or state.left
        local weaponHud = state.active and state.drawn and (not state.context or launcher)
        if reason == "menu" and decision == "vanilla" then
            hideDot()
            hideCustom()
            restoreOutgoing(false)
            return "menu: holding reticle marks"
        end
        if decision == "vanilla" and (not weaponHud or reason == "disabled" or (reason == "profile.vanilla" and opacity == 100 and (not crosshairOverride or crosshairOverride == "off")) or reason == "incompleteState") then
            if reason == "safe" or (not state.context and (reason == "holstered" or reason == "incompleteState")) then
                hideDot()
                hideCustom()
                restoreOutgoing(false)
            else
                release()
            end
            if not (debug and weaponHud and state.dual == false and main and main.evolution == "smart") then
                return "native HUD"
            end
        end
        if not IsDefined(container) then return "waiting for HUD" end
        local observedActive = IsDefined(observed) and observed:IsActive()
        if observedActive and classOf(observed) == launcherClass then launcherController = observed end
        local controller, item
        if observedActive and
            ((launcher and classOf(observed) == launcherClass) or (not launcher and main and weaponID(observed) == main.id)) then
            controller, item = observed, main and main.id
        else
            controller = container:GetActiveCrosshairGameController()
            if launcher and (not IsDefined(controller) or classOf(controller) ~= launcherClass)
                and IsDefined(launcherController) and launcherController:IsActive() then
                controller = launcherController
            end
            if IsDefined(controller) and controller:IsActive() then item = weaponID(controller) end
        end
        local class = IsDefined(controller) and classOf(controller)
        if not class or not controller:IsActive() or launcher ~= (class == launcherClass)
            or (not launcher and main and item and item ~= main.id and (not state.dual or not state.left or item ~= state.left.id)) then
            hideDot()
            hideCustom()
            restoreOutgoing(false)
            return "waiting for active reticle"
        end
        if smartOutro and class == "CrosshairGameController_Smart_Rifl" then restoreSmartOutro(true) end

        local function ordinaryWeapon(weapon)
            if not weapon or (weapon.evolution ~= "power" and weapon.evolution ~= "tech") then return false end
            local kind = weapon.weaponType
            return kind ~= "melee" and kind ~= "fists" and kind ~= "throwing" and kind ~= "gorillaArms"
                and kind ~= "mantisBlades" and kind ~= "monowire" and kind ~= "launcher"
        end
        -- The opt-in override wins over per-weapon modes, but never changes special weapon HUDs.
        if class == "CrosshairGameController_Simple" and weaponHud and reason ~= "disabled"
            and not state.context and state.ads ~= nil and state.dual ~= nil
            and ordinaryWeapon(main) and (not state.dual or (ordinaryWeapon(state.right) and ordinaryWeapon(state.left)))
            and not ((state.ads or state.reticleAiming) and
                (main.weaponType == "sniperRifle" or (state.dual and state.left and state.left.weaponType == "sniperRifle")))
            and (crosshairOverride == "brackets" or crosshairOverride == "triad") then
            decision = crosshairOverride
        end

        local key = class .. ":" .. (item or (main and main.id) or "")
        local ref = reticleReference(controller, class)
        if not sameLayout(layout, key, ref) then
            spread = nil
            -- Leave outgoing marks hidden until their own root finishes fading out.
            if layout then outgoing[layout] = true end
            layout = nil
            for group in pairs(outgoing) do
                if sameLayout(group, key, ref) then
                    layout, outgoing[group] = group, nil
                    break
                end
            end
            if not layout then
                local extra = {}
                for _, path in ipairs(opacityBranches[class] or {}) do
                    collectMarks(followPath(controller:GetRootCompoundWidget(), path), extra, true)
                end
                layout = {
                    root = controller:GetRootWidget(),
                    parts = markList(getParts(controller, class)),
                    deadeye = markList(resolveParts(controller, deadeyePaths[class])),
                    extra = markList(extra),
                }
                if class == "CrosshairGameController_Smart_Rifl" then
                    layout.smartFrame = resolveParts(controller, { smartFrameCorner })[1]
                end
            end
        end
        layout.key, layout.ref, layout.class = key, ref or layout.ref, class
        restoreOutgoing(false)
        local parts = layout.parts
        fade(layout, opacity)
        aiming = state.ads == true
        sprinting = state.sprinting == true
        local trackFistDot = debug and main and main.weaponType == "fists" and class == "CrosshairGameController_Melee"

        if decision == "vanilla" then
            hideDot()
            hideCustom()
            restore(layout)
            if debug and class == "CrosshairGameController_Smart_Rifl" then
                if not IsDefined(layout.smartFrame) then return "native Smart frame unmapped" end
                local status = visible(layout.smartFrame) and "native Smart frame visible" or "native Smart frame hidden"
                local link = controller.m_hasSmartLink
                if type(link) == "boolean" then status = status .. ", HUD Smart Link: " .. tostring(link) end
                return status
            end
            if trackFistDot then return fistDotStatus(parts) end
            return "native HUD: " .. class
        end

        if debug and #parts == 0 and partPaths[class] and not reported[class] then
            reported[class] = true
            local ok, layout = pcall(function() return describeTree(controller:GetRootWidget()) end)
            warn("Unmapped reticle tree for " .. class .. ": " .. (ok and layout or tostring(layout)))
        end

        if (decision == "dot" or decision == "brackets" or decision == "triad") and #parts == 0 then
            hideDot()
            hideCustom()
            restore(layout)
            return "no mapped reticle marks: " .. class
        end

        if (decision == "brackets" or decision == "triad") and class ~= "CrosshairGameController_Simple" then
            hideDot()
            hideCustom()
            restore(layout)
            return "custom reticle unsupported: " .. class
        end

        setHidden(parts, true)
        setHidden(layout.deadeye, true)

        if decision == "dot" and launcher and not visible(layout.root) then
            hideDot()
            hideCustom()
            return "waiting for launcher reticle"
        end
        if decision == "dot" and not state.transient then
            hideCustom()
            if showDot(opacity, guiState(controller)) then return "center dot" end
            restore(layout)
            return "dot unavailable: " .. class
        end
        local sprintTriad = decision == "triad" and state.sprinting and not state.context
        local showStyle = (decision == "brackets" or decision == "triad") and (not state.transient or sprintTriad)
        if not showStyle or decision ~= "brackets" then hideDot() end
        hideCustom(showStyle and decision or nil)
        if showStyle then
            if not visible(layout.root) and not (sprintTriad and visible(container:GetRootWidget())) then
                hideDot()
                hideCustom()
                return "waiting for native reticle: " .. class
            end
            if decision == "triad" and not spread then
                local ok, value = pcall(function()
                    local defs = Game.GetAllBlackboardDefs()
                    return Game.GetBlackboardSystem():Get(defs.UI_ActiveWeaponData):GetVector2(defs.UI_ActiveWeaponData.BulletSpread)
                end)
                if ok and value and type(value.X) == "number" and type(value.Y) == "number" then spread = { X = value.X, Y = value.Y } end
            end
            local colorState = guiState(controller)
            if showCustom(decision, opacity, colorState) then
                if decision ~= "brackets" or showDot(opacity, colorState) then return "custom reticle: " .. decision end
                hideCustom()
            end
            restore(layout)
            return "custom reticle unavailable: " .. class
        end
        if decision == "dot" then return "waiting for combat stance: " .. class end
        if trackFistDot then return fistDotStatus(parts) end
        if #parts == 0 and #layout.deadeye == 0 then return "no mapped reticle marks: " .. class end
        if #layout.deadeye > 0 then return "reticle and Deadeye marks: " .. class end
        return "reticle marks: " .. class
    end

    return {
        apply = apply, attach = attach, clear = clear, release = release, syncColor = syncColor, updateSpread = updateSpread,
        hideSmartFallbackOutro = hideSmartFallbackOutro,
        isAttached = function() return IsDefined(container) end,
    }
end

return Hud
