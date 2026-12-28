function Get-ModRuntime {
    param([Parameter(Mandatory)][string]$Project, [switch]$Performance, [switch]$Diagnostics)

    if ($Performance -and $Diagnostics) { throw 'Choose one diagnostic build type.' }

    $modules = @(
        @{ Name = 'Rules'; File = 'rules.lua' },
        @{ Name = 'Weapon'; File = 'weapon_classifier.lua' },
        @{ Name = 'Config'; File = 'config.lua' },
        @{ Name = 'GameState'; File = 'game_state.lua' },
        @{ Name = 'Hud'; File = 'hud_controller.lua' },
        @{ Name = 'Logger'; File = 'logger.lua' },
        @{ Name = 'Settings'; File = 'settings.lua' }
    )
    $parts = [System.Collections.Generic.List[string]]::new()
    $parts.Add('-- Generated from the project source. Edit the files in src instead.')
    $license = [IO.File]::ReadAllText((Join-Path $Project 'LICENSE')).TrimEnd()
    if ($license.Contains(']=]')) { throw 'The license cannot be embedded as a Lua comment.' }
    $parts.Add("--[=[`n$license`n]=]")
    if ($Diagnostics) { $parts.Add([IO.File]::ReadAllText((Join-Path $Project 'scripts/switch_diagnostics.lua'))) }
    foreach ($module in $modules) {
        $source = [IO.File]::ReadAllText((Join-Path $Project "src/$($module.File)"))
        $source = [regex]::Replace($source, '(?m)^local \w+ = require\("[^"]+"\)\r?\n', '')
        if ($Diagnostics -and $module.Name -eq 'Hud') {
            $anchor = '        local class = IsDefined(controller) and classOf(controller)'
            if (($source.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'HUD diagnostic anchor missing or ambiguous.' }
            $source = $source.Replace($anchor, $anchor + "`n        SwitchTrace.controller(class, item, main and main.id, state.left and state.left.id, IsDefined(controller) and controller:IsActive())")
            $anchor = '        local state = nativeState or guiState(controller)'
            if (($source.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Target diagnostic anchor missing or ambiguous.' }
            $source = $source.Replace($anchor, $anchor + "`n        SwitchTrace.target(classOf(controller), state)")
            $insertions = [ordered]@{
                '            ownedColors[widget] = wanted' = '            SwitchTrace.color(kind, state, wanted, true)'
            }
            foreach ($needle in $insertions.Keys) {
                if (($source.Split(@($needle), [StringSplitOptions]::None).Count - 1) -ne 1) { throw "Color diagnostic anchor missing or ambiguous: $needle" }
                $source = $source.Replace($needle, $needle + "`n" + $insertions[$needle])
            }
            $anchor = '            tintNative(parts, chosenColor("native", guiState(controller)))'
            if (($source.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Native color diagnostic anchor missing or ambiguous.' }
            $source = $source.Replace($anchor, $anchor + "`n            SwitchTrace.native(parts, guiState(controller))")
            $anchor = '        setHidden(parts, true)'
            if (($source.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Reticle diagnostic pre-hide anchor missing or ambiguous.' }
            $source = $source.Replace($anchor, "        SwitchTrace.marks(`"before`", class, parts, layout.root, outgoing, visible)`n" + $anchor)
            $anchor = '        setHidden(layout.deadeye, true)'
            if (($source.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'Reticle diagnostic anchor missing or ambiguous.' }
            $source = $source.Replace($anchor, $anchor + "`n        SwitchTrace.marks(`"after`", class, parts, layout.root, outgoing, visible)")
            $inspect = @'
    local function inspect(controller, stage)
        if not IsDefined(controller) then return end
        local class = classOf(controller)
        local widgets
        if class == "CrosshairGameController_Smart_Rifl" then
            local paths = {}
            for _, path in ipairs(partPaths[class]) do
                if path:find("^reticle_no_smart_link/") then paths[#paths + 1] = path end
            end
            widgets = resolveParts(controller, paths)
            SwitchTrace.watched(stage, class, resolveParts(controller, deadeyePaths[class]),
                controller:GetRootWidget(), controller:IsActive(), visible, "deadeye")
        elseif class == "CrosshairGameController_Simple" then
            widgets = getParts(controller, class)
        else
            return
        end
        SwitchTrace.watched(stage, class, widgets, controller:GetRootWidget(), controller:IsActive(), visible)
    end
'@
            $anchor = '(?m)^    return \{\r?\n(?=        apply = apply,)'
            if ([regex]::Matches($source, $anchor).Count -ne 1) { throw 'HUD inspector anchor missing or ambiguous.' }
            $source = [regex]::Replace($source, $anchor, [System.Text.RegularExpressions.MatchEvaluator]{ param($match) $inspect + "`n" + $match.Value })
            $anchor = '        apply = apply, attach = attach, clear = clear, release = release, syncColor = syncColor,'
            if (($source.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) { throw 'HUD inspector export anchor missing or ambiguous.' }
            $source = $source.Replace($anchor, $anchor + "`n        inspect = inspect,")
        }
        $parts.Add("local $($module.Name) = (function()`n$source`nend)()")
    }
    $entry = [IO.File]::ReadAllText((Join-Path $Project 'src/init.lua'))
    $entry = [regex]::Replace($entry, '(?m)^local \w+ = require\("[^"]+"\)\r?\n', '')
    if ($Diagnostics) {
        $instrumentation = [ordered]@{
            '    hud.apply(state, decision, false, controller, reason, config.opacityNative, config.opacityDot)' = '    local result = hud.apply(state, decision, false, controller, reason, config.opacityNative, config.opacityDot)' + "`n    SwitchTrace.snapshot(state, decision, reason, result, config, force)"
            '    local ok, errorMessage = pcall(timing, class, method, guarded(class .. "." .. method, action))' = '    local ok, errorMessage = pcall(timing, class, method, guarded(class .. "." .. method, function(...) SwitchTrace.event(class, method); return action(...) end))'
            '    stateReader = GameState.new(dualMod)' = '    SwitchTrace.start()' + "`n    stateReader = GameState.new(dualMod)"
            '    hook(ObserveBefore, controller, "OnPreOutro", function(self)' = '    hook(ObserveBefore, controller, "OnPreOutro", function(self)' + "`n        if not isPassive() and hud.isAttached() then SwitchTrace.watch(self, hud.inspect) end"
            '    if not config or not hud.isAttached() then return end' = '    if hud then SwitchTrace.poll(hud.inspect) end' + "`n" + '    if not config or not hud.isAttached() then return end'
        }
        foreach ($anchor in $instrumentation.Keys) {
            if (($entry.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) { throw "Switch diagnostic anchor missing or ambiguous: $anchor" }
            $entry = $entry.Replace($anchor, $instrumentation[$anchor])
        }
    }
    if ($Performance) {
        $instrumentation = [ordered]@{
            'local function refresh(force, controller)' = 'local function refresh(force, controller)' + "`n    local perfStart = Perf.start()"
            '    hud.apply(state, decision, false, controller, reason, config.opacityNative, config.opacityDot)' = '    hud.apply(state, decision, false, controller, reason, config.opacityNative, config.opacityDot)' + "`n    Perf.stop(`"refresh`", perfStart)"
            '        if not isPassive() then hud.syncColor(self) end' = '        if not isPassive() then' + "`n            local perfStart = Perf.start()`n            hud.syncColor(self)`n            Perf.stop(`"color`", perfStart)`n        end"
            '        if not isPassive() then hud.syncColor(self, state) end' = '        if not isPassive() then' + "`n            local perfStart = Perf.start()`n            hud.syncColor(self, state)`n            Perf.stop(`"color`", perfStart)`n        end"
            '    if not config or not hud.isAttached() then return end' = '    if config then Perf.frame(delta, config.enabled and (isPassive() and "passive" or "active") or "disabled", hud.isAttached()) end' + "`n    if not config or not hud.isAttached() then return end"
            '    if hud then detach() end' = '    Perf.report()' + "`n    if hud then detach() end"
        }
        foreach ($anchor in $instrumentation.Keys) {
            if (($entry.Split(@($anchor), [StringSplitOptions]::None).Count - 1) -ne 1) {
                throw "Performance instrumentation anchor missing or ambiguous: $anchor"
            }
            $entry = $entry.Replace($anchor, $instrumentation[$anchor])
        }
        $parts.Add([IO.File]::ReadAllText((Join-Path $Project 'scripts/performance.lua')))
    }
    $parts.Add($entry)
    return ($parts -join "`n`n")
}
