param(
    [string]$Sdl2Root = 'C:\SDL2',
    [ValidateSet('User','Machine','Process')][string]$Scope = 'User',
    [switch]$CopyDllToProject
)

function Test-Dir([string]$Path) {
    if (-not (Test-Path $Path)) { throw "Path not found: $Path" }
}

$ErrorActionPreference = 'Stop'

# Resolve key paths
$IncludeDir = Join-Path $Sdl2Root 'include'
$LibDir64   = Join-Path $Sdl2Root 'lib\\x64'
$LibDirAlt  = Join-Path $Sdl2Root 'lib'

# Validate SDL2 layout (prefer x64 lib dir)
Test-Dir $IncludeDir
if (Test-Path (Join-Path $LibDir64 'SDL2.lib')) {
    $LibDir = $LibDir64
} elseif (Test-Path (Join-Path $LibDirAlt 'x64\\SDL2.lib')) {
    $LibDir = (Join-Path $LibDirAlt 'x64')
} elseif (Test-Path (Join-Path $LibDirAlt 'SDL2.lib')) {
    $LibDir = $LibDirAlt
} else {
    throw "Could not find SDL2.lib under $Sdl2Root. Checked: $LibDir64, $LibDirAlt, $($LibDirAlt + '\\x64')"
}

# Set environment variables
[Environment]::SetEnvironmentVariable('SDL2_INCLUDE_DIR', $IncludeDir, $Scope)
[Environment]::SetEnvironmentVariable('SDL2_LIB_DIR', $LibDir, $Scope)

Write-Host "Set SDL2_INCLUDE_DIR=$IncludeDir ($Scope)"
Write-Host "Set SDL2_LIB_DIR=$LibDir ($Scope)"

# Optionally copy DLL into project zig-out/bin
if ($CopyDllToProject) {
    $DllSrc = Join-Path $LibDir 'SDL2.dll'
    if (-not (Test-Path $DllSrc)) {
        # Some zips put the DLL under bin
        $DllSrc = Join-Path $Sdl2Root 'bin\\SDL2.dll'
    }
    if (-not (Test-Path $DllSrc)) {
        Write-Warning "SDL2.dll not found in $LibDir or $($Sdl2Root + '\\bin'). Skipping copy."
    } else {
        $ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
        $DstDir = Join-Path $ProjectRoot 'zig-out\\bin'
        New-Item -ItemType Directory -Force -Path $DstDir | Out-Null
        Copy-Item -Force $DllSrc (Join-Path $DstDir 'SDL2.dll')
        Write-Host "Copied SDL2.dll to $DstDir"
    }
}

Write-Host "Done. Restart your terminal (or VS Code) to pick up User/Machine env changes."