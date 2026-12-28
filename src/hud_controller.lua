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
    CName.add("Hostile")
    local container, dot, layout, launcherController, smartOutro
    local colors
    local ownedColors = setmetatable({}, { __mode = "k" })
    local failedColors = setmetatable({}, { __mode = "k" })
    local colorWarning = false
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

    local function sameTint(a, b)
        return a and b and math.abs(a.Red - b.Red) < 0.0001 and math.abs(a.Green - b.Green) < 0.0001
            and math.abs(a.Blue - b.Blue) < 0.0001 and math.abs(a.Alpha - b.Alpha) < 0.0001
    end

    local function tintNative(parts, color)
        for _, part in ipairs(parts or {}) do
            local widget = part.widget
            if IsDefined(widget) and (color or part.tintApplied) then
                local ok, err = pcall(function()
                    local current = widget:GetTintColor()
                    if color then
                        if not part.tintApplied or not sameTint(current, part.tintApplied) then part.tintOriginal = current end
                        local wanted = HDRColor.new({ Red = color.red / 255, Green = color.green / 255,
                            Blue = color.blue / 255, Alpha = part.tintOriginal.Alpha })
                        if not sameTint(current, wanted) then widget:SetTintColor(wanted) end
                        part.tintApplied = widget:GetTintColor()
                    elseif part.tintApplied then
                        if sameTint(current, part.tintApplied) and part.tintOriginal then widget:SetTintColor(part.tintOriginal) end
                        part.tintOriginal, part.tintApplied = nil, nil
                    end
                end)
                if not ok and not colorWarning then warn("Native reticle color unavailable: " .. tostring(err)); colorWarning = true end
            end
        end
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
                tintNative(group.parts, nil)
                restore(group)
                fade(group, 100)
                outgoing[group] = nil
            end
        end
    end

    local function hideDot()
        if IsDefined(dot) and dot:IsVisible() then dot:SetVisible(false) end
    end

    local function release()
        restoreSmartOutro(true)
        if layout then tintNative(layout.parts, nil) end
        restore(layout)
        fade(layout, 100)
        restoreOutgoing(true)
        hideDot()
    end

    local function clear()
        release()
        if IsDefined(dot) then
            local parent = dot:GetParentWidget()
            if IsDefined(parent) then parent:RemoveChild(dot) end
        end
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

    local function chosenColor(kind, state)
        local color = colors and colors[kind]
        if not color then return nil end
        if state and state == CName.new("Hostile") and color.hostileEnabled then
            return { red = color.hostileRed, green = color.hostileGreen, blue = color.hostileBlue }
        end
        return color.enabled and color or nil
    end

    local function applyOwnedColor(widget, kind, binding, state)
        local color = chosenColor(kind, state)
        local wanted = color and (color.red .. ":" .. color.green .. ":" .. color.blue) or nil
        local current = ownedColors[widget]
        if wanted == current then return end
        if wanted and failedColors[widget] == wanted then return end
        local ok, err = pcall(function()
            if wanted then
                if not current and widget:UnbindProperty(CName.new("tintColor")) == false then error("could not unbind tint") end
                widget:SetTintColor(color.red, color.green, color.blue, 255)
            else
                if widget:BindProperty(CName.new("tintColor"), CName.new(binding)) == false then error("could not restore tint binding") end
            end
        end)
        if ok then
            ownedColors[widget] = wanted
            failedColors[widget] = nil
        else
            pcall(function() widget:BindProperty(CName.new("tintColor"), CName.new(binding)) end)
            ownedColors[widget] = nil
            failedColors[widget] = wanted
            if not colorWarning then warn("Custom reticle color unavailable: " .. tostring(err)); colorWarning = true end
        end
    end

    local function syncColor(controller, nativeState)
        if not IsDefined(container) or not IsDefined(controller) or not controller:IsActive()
            or not layout or classOf(controller) ~= layout.class then return end
        if not nativeState and layout.class == "CrosshairGameController_Simple" and layout.appliedState then return end
        if nativeState and layout.class == "CrosshairGameController_Simple" then layout.appliedState = nativeState end
        local state = nativeState or guiState(controller)
        if layout.nativeActive then tintNative(layout.parts, chosenColor("native", state)) end
        if IsDefined(dot) and dot:IsVisible() then
            setColorState(dot, state)
            applyOwnedColor(dot, "dot", "Crosshair.dotColor", state)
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
        applyOwnedColor(dot, "dot", "Crosshair.dotColor", colorState)
        if not dot:IsVisible() then dot:SetVisible(true) end
        return true
    end

    local function weaponID(controller)
        if not controller.GetWeaponItemObject then return nil end
        local ok, item = pcall(controller.GetWeaponItemObject, controller)
        if ok and IsDefined(item) then return EntityID.ToDebugStringDecimal(item:GetEntityID()) end
    end

    local function apply(state, decision, debug, observed, reason, opacity, dotOpacity)
        opacity = opacity or 100
        dotOpacity = dotOpacity or opacity
        restoreSmartOutro(false)
        local launcher = state.context == "launcher"
        local main = launcher and state.left or state.right or state.left
        local weaponHud = state.active and state.drawn and (not state.context or launcher)
        if reason == "menu" and decision == "vanilla" then
            hideDot()
            restoreOutgoing(false)
            return "menu: holding reticle marks"
        end
        local nativeColor = colors and colors.native and (colors.native.enabled or colors.native.hostileEnabled)
        if decision == "vanilla" and (not weaponHud or reason == "disabled" or (reason == "profile.vanilla" and opacity == 100 and not nativeColor) or reason == "incompleteState") then
            if reason == "safe" or (not state.context and (reason == "holstered" or reason == "incompleteState")) then
                hideDot()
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
            restoreOutgoing(false)
            return "waiting for active reticle"
        end
        if smartOutro and class == "CrosshairGameController_Smart_Rifl" then restoreSmartOutro(true) end

        local key = class .. ":" .. (item or (main and main.id) or "")
        local ref = reticleReference(controller, class)
        if not sameLayout(layout, key, ref) then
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
        local trackFistDot = debug and main and main.weaponType == "fists" and class == "CrosshairGameController_Melee"

        if decision == "vanilla" then
            layout.nativeActive = true
            hideDot()
            restore(layout)
            tintNative(parts, chosenColor("native", guiState(controller)))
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

        if decision == "dot" and #parts == 0 then
            hideDot()
            restore(layout)
            return "no mapped reticle marks: " .. class
        end

        layout.nativeActive = false
        tintNative(parts, nil)
        setHidden(parts, true)
        setHidden(layout.deadeye, true)

        if decision == "dot" and launcher and not visible(layout.root) then
            hideDot()
            return "waiting for launcher reticle"
        end
        if decision == "dot" and not state.transient then
            if showDot(dotOpacity, guiState(controller)) then return "center dot" end
            restore(layout)
            return "dot unavailable: " .. class
        end
        hideDot()
        if decision == "dot" then return "waiting for combat stance: " .. class end
        if trackFistDot then return fistDotStatus(parts) end
        if #parts == 0 and #layout.deadeye == 0 then return "no mapped reticle marks: " .. class end
        if #layout.deadeye > 0 then return "reticle and Deadeye marks: " .. class end
        return "reticle marks: " .. class
    end

    return {
        apply = apply, attach = attach, clear = clear, release = release, syncColor = syncColor,
        setColors = function(value) colors = value end,
        hideSmartFallbackOutro = hideSmartFallbackOutro,
        isAttached = function() return IsDefined(container) end,
    }
end

return Hud
