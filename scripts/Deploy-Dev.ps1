#Requires -Version 5.1
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory)]
    [string]$GameDirectory
)

$ErrorActionPreference = 'Stop'
$game = Get-Item -LiteralPath $GameDirectory
if (-not $game.PSIsContainer -or -not (Test-Path -LiteralPath (Join-Path $game.FullName 'bin/x64/Cyberpunk2077.exe') -PathType Leaf)) {
    throw 'Provide the Cyberpunk 2077 game directory containing bin/x64/Cyberpunk2077.exe.'
}

$destination = $game.FullName
foreach ($part in @('bin', 'x64', 'plugins', 'cyber_engine_tweaks', 'mods', 'immersive_crosshair')) {
    $destination = Join-Path $destination $part
    $existing = Get-Item -LiteralPath $destination -Force -ErrorAction SilentlyContinue
    if ($existing -and (-not $existing.PSIsContainer -or $existing.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint))) {
        throw "Deployment requires a normal directory at $destination."
    }
    if (-not $existing -and $part -notin @('mods', 'immersive_crosshair')) {
        throw 'Install Cyber Engine Tweaks before deploying the mod.'
    }
}

$project = Split-Path -Parent $PSScriptRoot
. (Join-Path $PSScriptRoot 'Build-Runtime.ps1')
$runtime = Get-ModRuntime -Project $project
$files = @('init.lua')

foreach ($file in $files) {
    $existing = Get-Item -LiteralPath (Join-Path $destination $file) -Force -ErrorAction SilentlyContinue
    if ($existing -and ($existing.PSIsContainer -or $existing.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint) -or $existing.LinkType -eq 'HardLink')) {
        throw "Deployment will not overwrite a linked or managed path at $($existing.FullName)."
    }
}

if ($PSCmdlet.ShouldProcess($destination, 'Copy Immersive Crosshair runtime')) {
    New-Item -ItemType Directory -Path $destination -Force | Out-Null
    [IO.File]::WriteAllText((Join-Path $destination 'init.lua'), $runtime, [Text.UTF8Encoding]::new($false))
}
