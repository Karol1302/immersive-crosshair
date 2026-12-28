#Requires -Version 5.1
[CmdletBinding()]
param([switch]$Performance, [switch]$Diagnostics)

$ErrorActionPreference = 'Stop'
$project = Split-Path -Parent $PSScriptRoot
$version = (Get-Content -Raw -LiteralPath (Join-Path $project 'VERSION')).Trim()
if ($version -notmatch '^\d+\.\d+\.\d+(?:-[a-zA-Z0-9.-]+)?$') { throw 'Invalid release version.' }

. (Join-Path $PSScriptRoot 'Build-Runtime.ps1')
$runtime = Get-ModRuntime -Project $project -Performance:$Performance -Diagnostics:$Diagnostics

$dist = Join-Path $project 'dist'
New-Item -ItemType Directory -Path $dist -Force | Out-Null
$suffix = if ($Performance) { '-performance-test' } elseif ($Diagnostics) { '-color-diagnostics' } else { '' }
$zipPath = Join-Path $dist "Immersive-Crosshair-$version$suffix.zip"
$tempPath = Join-Path $dist ([guid]::NewGuid().ToString() + '.tmp')
$installPath = 'bin/x64/plugins/cyber_engine_tweaks/mods/immersive_crosshair'

Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.IO.Compression
try {
    $zip = [System.IO.Compression.ZipFile]::Open($tempPath, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        $entry = $zip.CreateEntry("$installPath/init.lua", [System.IO.Compression.CompressionLevel]::Optimal)
        $stream = $entry.Open()
        try {
            $writer = [IO.StreamWriter]::new($stream, [Text.UTF8Encoding]::new($false))
            try { $writer.Write($runtime) } finally { $writer.Dispose() }
        } finally { $stream.Dispose() }
    } finally {
        $zip.Dispose()
    }
    Move-Item -LiteralPath $tempPath -Destination $zipPath -Force
} finally {
    if (Test-Path -LiteralPath $tempPath) { Remove-Item -LiteralPath $tempPath }
}

Get-Item -LiteralPath $zipPath
