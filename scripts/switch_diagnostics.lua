-- Included only in the separately packaged weapon-switch diagnostic build.
local SwitchTrace = (function()
    local start = os.clock()
    local lastSnapshot, lastController
    local lastMarks = {}
    local watched, watchUntil, nextWatch, lastWatched
    local lastEvent = {}
    local count, limit = 0, 1200
    local events = {
        OnInitialize = true, OnPlayerAttach = true, OnPlayerDetach = true, OnUninitialize = true,
        OnWeaponSwap = true, OnPSMCrosshairStateChanged = true, UpdateCrosshairState = true,
        OnPreIntro = true, OnPreOutro = true, OnItemAddedToSlot = true,
        OnItemRemovedFromSlot = true, OnUpperBodyStateChange = true,
    }

    local function clean(value)
        local text = tostring(value == nil and "-" or value):gsub("[%c|]", " ")
        return text
    end

    local function log(message)
        if count >= limit then return end
        count = count + 1
        print(string.format("[Immersive Crosshair SWITCH] +%.3fs %s", os.clock() - start, message))
        if count == limit then print("[Immersive Crosshair SWITCH] Log limit reached; restart game to resume diagnostics.") end
    end

    local function weapon(value)
        if not value then return "-" end
        return table.concat({ clean(value.name), clean(value.id), clean(value.itemType),
            clean(value.weaponType), clean(value.evolution), clean(value.metadataReady) }, "/")
    end

    local function weaponRule(value, config)
        if not value then return "-" end
        local kind = value.evolution == "smart" and "smart" or value.weaponType
        if kind == "throwing" then return clean(config.general.throwing) end
        return clean(config.weaponType[kind] or config.weaponType.unknown)
    end

    local function safe(action)
        local ok, err = pcall(action)
        if not ok then pcall(log, "diagnostic error=" .. clean(err)) end
    end

    local trace = {}
    function trace.start()
        safe(function() log("START diagnostic build 1.0.2-beta.3 menu test; weapon=name/id/itemType/type/evolution/metadataReady") end)
    end
    function trace.event(class, method)
        if not events[method] then return end
        safe(function()
            local key, now = class .. "." .. method, os.clock()
            if not lastEvent[key] or now - lastEvent[key] >= 0.25 then
                lastEvent[key] = now
                log("event=" .. key)
            end
        end)
    end
    function trace.controller(class, item, expected, left, active)
        safe(function()
            local value = "controller=" .. clean(class) .. " | controllerWeapon=" .. clean(item)
                .. " | expected=" .. clean(expected) .. " | left=" .. clean(left) .. " | active=" .. clean(active)
            if value ~= lastController then lastController = value; log(value) end
        end)
    end
    function trace.marks(stage, class, parts, root, outgoing, isVisible)
        safe(function()
            local function countVisible(items)
                local count = 0
                for _, part in ipairs(items or {}) do
                    if IsDefined(part.widget) and isVisible(part.widget) then count = count + 1 end
                end
                return count
            end
            local previous = {}
            for group in pairs(outgoing) do
                previous[#previous + 1] = clean(group.class) .. ":" .. countVisible(group.parts)
                    .. "/" .. #(group.parts or {}) .. ":root=" .. clean(IsDefined(group.root) and isVisible(group.root))
            end
            table.sort(previous)
            local value = "marks=" .. clean(class) .. " | stage=" .. clean(stage) .. " | visible=" .. countVisible(parts) .. "/" .. #parts
                .. " | root=" .. clean(IsDefined(root) and isVisible(root))
                .. " | outgoing=" .. (#previous > 0 and table.concat(previous, ",") or "-")
            if value ~= lastMarks[stage] then lastMarks[stage] = value; log(value) end
        end)
    end
    function trace.watched(stage, class, parts, root, active, isVisible, group)
        safe(function()
            local count = 0
            for _, widget in ipairs(parts) do
                if IsDefined(widget) and isVisible(widget) then count = count + 1 end
            end
            group = group or "reticle"
            local value = "watched=" .. clean(class) .. " | group=" .. clean(group) .. " | stage=" .. clean(stage)
                .. " | visible=" .. count .. "/" .. #parts .. " | active=" .. clean(active)
                .. " | root=" .. clean(IsDefined(root) and isVisible(root))
            if value ~= lastWatched[group] then lastWatched[group] = value; log(value) end
        end)
    end
    function trace.watch(controller, inspect)
        safe(function()
            watched = setmetatable({ controller }, { __mode = "v" })
            watchUntil, nextWatch, lastWatched = os.clock() + 0.8, 0, {}
            inspect(controller, "before-outro")
        end)
    end
    function trace.poll(inspect)
        if not watched then return end
        safe(function()
            local now, controller = os.clock(), watched[1]
            if now > watchUntil or not IsDefined(controller) then watched = nil; return end
            if now >= nextWatch then
                nextWatch = now + 0.05
                inspect(controller, "after-outro")
            end
        end)
    end
    function trace.snapshot(state, decision, reason, result, config, force)
        safe(function()
            local value = "right=" .. weapon(state.right) .. " | left=" .. weapon(state.left)
                .. " | active=" .. clean(state.active) .. " | drawn=" .. clean(state.drawn)
                .. " | ads=" .. clean(state.ads) .. " | dual=" .. clean(state.dual)
                .. " | crosshairState=" .. clean(state.crosshairState) .. " | reticleAiming=" .. clean(state.reticleAiming)
                .. " | transient=" .. clean(state.transient) .. " | context=" .. clean(state.context)
                .. " | enabled=" .. clean(config.enabled) .. " | profile=" .. clean(config.activeProfile)
                .. " | singleSetting=" .. clean(config.general.single) .. " | dualSetting=" .. clean(config.general.dual)
                .. " | rightSetting=" .. weaponRule(state.right, config) .. " | leftSetting=" .. weaponRule(state.left, config)
                .. " | opacity=" .. clean(config.opacity) .. " | override=" .. clean(config.crosshairOverride)
                .. " | decision=" .. clean(decision)
                .. " | rule=" .. clean(reason) .. " | result=" .. clean(result)
            if value ~= lastSnapshot then
                lastSnapshot = value
                log("state " .. value .. " | forced=" .. clean(force))
            end
        end)
    end
    return trace
end)()
