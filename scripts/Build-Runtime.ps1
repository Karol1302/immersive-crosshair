function Get-ModRuntime {
    param([Parameter(Mandatory)][string]$Project, [switch]$Performance)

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
    foreach ($module in $modules) {
        $source = [IO.File]::ReadAllText((Join-Path $Project "src/$($module.File)"))
        $source = [regex]::Replace($source, '(?m)^local \w+ = require\("[^"]+"\)\r?\n', '')
        $parts.Add("local $($module.Name) = (function()`n$source`nend)()")
    }
    $entry = [IO.File]::ReadAllText((Join-Path $Project 'src/init.lua'))
    $entry = [regex]::Replace($entry, '(?m)^local \w+ = require\("[^"]+"\)\r?\n', '')
    if ($Performance) {
        $instrumentation = [ordered]@{
            'local function refresh(force, controller)' = 'local function refresh(force, controller)' + "`n    local perfStart = Perf.start()"
            '    hud.apply(state, decision, false, controller, reason, config.opacity, config.crosshairOverride)' = '    hud.apply(state, decision, false, controller, reason, config.opacity, config.crosshairOverride)' + "`n    Perf.stop(`"refresh`", perfStart)"
            '        if not isPassive() then hud.syncColor(self) end' = '        if not isPassive() then' + "`n            local perfStart = Perf.start()`n            hud.syncColor(self)`n            Perf.stop(`"color`", perfStart)`n        end"
            '        if not isPassive() then hud.syncColor(self, state) end' = '        if not isPassive() then' + "`n            local perfStart = Perf.start()`n            hud.syncColor(self, state)`n            Perf.stop(`"color`", perfStart)`n        end"
            '        if not isPassive() then hud.updateSpread(self, spread) end' = '        if not isPassive() then' + "`n            local perfStart = Perf.start()`n            hud.updateSpread(self, spread)`n            Perf.stop(`"spread`", perfStart)`n        end"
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
