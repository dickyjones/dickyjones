# Builds and starts OCCUPIED. Normally run by double-clicking Build.bat, Play.bat or Editor.bat.
# Works in the PowerShell that ships with Windows. Keep this file plain ASCII.
param(
    [ValidateSet('Build', 'Play', 'Editor')]
    [string]$Action = 'Build',

    # Only needed if Unreal is somewhere unusual, for example -Engine "D:\UE_5.6"
    [string]$Engine = $env:OCC_ENGINE
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Project = Join-Path $Root 'Occupied.uproject'

function Stop-WithMessage([string]$Message) {
    Write-Host ''
    Write-Host $Message -ForegroundColor Red
    exit 1
}

# Unreal versions installed by the Epic Games Launcher, newest first.
function Get-InstalledEngines {
    $Key = 'HKLM:\SOFTWARE\EpicGames\Unreal Engine'
    if (-not (Test-Path $Key)) { return @() }
    $Found = foreach ($Item in Get-ChildItem $Key) {
        $Folder = (Get-ItemProperty $Item.PSPath).InstalledDirectory
        if ($Item.PSChildName -match '^5\.\d+$' -and $Folder -and (Test-Path $Folder)) {
            [pscustomobject]@{ Version = [version]$Item.PSChildName; Folder = $Folder }
        }
    }
    return @($Found | Sort-Object Version -Descending)
}

$ProjectText = [IO.File]::ReadAllText($Project)
$Wanted = ($ProjectText | ConvertFrom-Json).EngineAssociation

if (-not $Engine) {
    $Engines = @(Get-InstalledEngines)
    if ($Engines.Count -eq 0) {
        Stop-WithMessage 'No Unreal Engine 5 was found. Install it from the Epic Games Launcher, or run Build.bat -Engine "D:\path\to\UE_5.x"'
    }
    if ($Wanted) {
        $Chosen = $Engines | Where-Object { "$($_.Version)" -eq $Wanted } | Select-Object -First 1
        if (-not $Chosen) {
            Stop-WithMessage "This project uses Unreal $Wanted, which is not installed. Found: $($Engines.Version -join ', ')"
        }
    } else {
        $Chosen = $Engines[0]
        # Remember the version, so that double-clicking the project opens the same one.
        $ProjectText = $ProjectText -replace '"EngineAssociation":\s*""', ('"EngineAssociation": "{0}"' -f $Chosen.Version)
        [IO.File]::WriteAllText($Project, $ProjectText)
        Write-Host "Project set to Unreal $($Chosen.Version). Commit Occupied.uproject to keep this."
    }
    $Engine = $Chosen.Folder
}

$BuildTool = Join-Path $Engine 'Engine/Build/BatchFiles/Build.bat'
$Editor = Join-Path $Engine 'Engine/Binaries/Win64/UnrealEditor.exe'
foreach ($File in $BuildTool, $Editor) {
    if (-not (Test-Path $File)) { Stop-WithMessage "That does not look like an Unreal Engine folder. Missing: $File" }
}
Write-Host "Using Unreal in $Engine"

& $BuildTool OccupiedEditor Win64 Development "-Project=$Project" -WaitMutex
if ($LASTEXITCODE -ne 0) {
    Stop-WithMessage @'
The build failed. The first line above containing "error" is the one that matters. Copy it back to Claude.
If it says no compiler or toolchain was found: open the Visual Studio Installer, choose Modify,
tick "Desktop development with C++" and "Game development with C++", then try again.
'@
}
Write-Host 'Build succeeded.' -ForegroundColor Green

if ($Action -eq 'Play') {
    Write-Host 'Starting. The first start can sit on a black or grey screen for several minutes while shaders compile.'
    & $Editor $Project -game -windowed -ResX=1600 -ResY=900 -log
} elseif ($Action -eq 'Editor') {
    & $Editor $Project
}
exit 0
