<#
  MTR-Helper-Menu.ps1 - the menu for provisioning and troubleshooting Microsoft Teams Rooms on Windows.
  Do not run this directly: start Run-MTR-Helper.cmd, which handles admin rights. Windows PowerShell 5.1.
  Keep this file ASCII-only: 5.1 misreads UTF-8 files without a BOM.
#>

$Pkg      = 'C:\Users\Skype\AppData\Local\Packages'
$BgDest   = "$Pkg\Microsoft.SkypeRoomSystem_8wekyb3d8bbwe\LocalState"          # backgrounds + XML go here
$CacheDir = "$Pkg\MSTeamsRooms_8wekyb3d8bbwe\LocalCache\Microsoft\MSTeams"      # Teams cache (different package name)
$Rigel    = 'C:\rigel\x64\scripts\provisioning\ScriptLaunch.ps1'
$BgRoot   = Join-Path (Split-Path $PSScriptRoot -Parent) 'MTR Backgrounds'      # sibling folder of "MTR Helper"

Add-Type -AssemblyName System.Drawing

function Red($m)    { Write-Host "  $m" -ForegroundColor Red }
function Green($m)  { Write-Host "  $m" -ForegroundColor Green }
function Yellow($m) { Write-Host "  $m" -ForegroundColor Yellow }

function Ask([string]$q, [bool]$yes = $true) {
    $a = Read-Host "$q $(if ($yes) { '[Y/n]' } else { '[y/N]' })"
    if ($a -eq '') { return $yes }
    return ($a -match '^[yY]')
}

function Restart-Now { shutdown.exe /r /t 10 /c "MTR Helper restart" }

# Microsoft: any image below the minimum puts ALL displays on "No Theme".
# Blocks only below the minimum (1920x1080 front of room, 1280x800 console). Other sizes just warn.
function Test-Image($f, [bool]$isConsole) {
    $min = if ($isConsole) { @(1280, 800) } else { @(1920, 1080) }
    if ($f.Length -gt 2MB) {
        Yellow ("{0} is {1:N1} MB. If backgrounds aren't applied, try compressing the files." -f $f.Name, ($f.Length / 1MB))
    }
    try {
        $img = [System.Drawing.Image]::FromFile($f.FullName)
        $w = $img.Width
        $h = $img.Height
        $img.Dispose()
    } catch {
        Yellow "$($f.Name): could not read the image size"
        return $true
    }
    if ($w -lt $min[0] -or $h -lt $min[1]) {
        Red ("{0} is {1}x{2}, below the {3}x{4} minimum (all displays would show No Theme)" -f $f.Name, $w, $h, $min[0], $min[1])
        return $false
    }
    # Microsoft's recommended front-of-room sizes: 16:9 (1080p, 4K) and 21:9 (1080p, 4K). Other sizes at or above
    # the minimum still work (scaled or cropped), so they only get a warning and are not blocked.
    if (-not $isConsole -and @('1920x1080', '3840x2160', '2560x1080', '3840x1645') -notcontains "${w}x${h}") {
        Yellow ("{0} is {1}x{2}, not a recommended size (1920x1080, 3840x2160, or 21:9 2560x1080 / 3840x1645). It will be scaled or cropped." -f $f.Name, $w, $h)
        return $true
    }
    Green ("{0} {1}x{2}" -f $f.Name, $w, $h)
    return $true
}

# The image in MTR Backgrounds\<folder>\ (first one if there are several), or $null.
function Get-RoleImage($role) {
    $dir = Join-Path $BgRoot $role
    if (-not (Test-Path -LiteralPath $dir)) { return $null }
    $imgs = @(Get-ChildItem -LiteralPath $dir -File | Where-Object { @('.jpg', '.jpeg', '.png') -contains $_.Extension.ToLower() })
    if ($imgs.Count -gt 1) { Yellow "$role has $($imgs.Count) images, using $($imgs[0].Name)" }
    if ($imgs.Count -ge 1) { return $imgs[0] }
    return $null
}

function Install-Backgrounds {
    $room = ''
    while ($room -notin @('S', 'D')) {
        $room = (Read-Host 'Room type: [S]ingle or [D]ual display').Trim().ToUpper()
    }
    $room = if ($room -eq 'S') { 'Single' } else { 'Dual' }
    if (-not (Test-Path -LiteralPath $BgDest)) { Red "Teams Rooms folder not found: $BgDest"; return }

    # Each room type has its own folders, so single and dual rooms can use different images and resolutions.
    #   Dual room:   Dual\Right -> main display slot, Dual\Left -> extended display slot, Dual\Console -> console.
    #   Single room: Single\Display -> main display slot (a single room has no extended display), Single\Console -> console.
    $ext = $null
    if ($room -eq 'Single') {
        $main = Get-RoleImage 'Single\Display'
        $con  = Get-RoleImage 'Single\Console'
        if (-not $main) { Red 'No image in Single\Display (the single room display, main display slot)'; return }
    } else {
        $main = Get-RoleImage 'Dual\Right'
        $ext  = Get-RoleImage 'Dual\Left'
        $con  = Get-RoleImage 'Dual\Console'
        if (-not $main) { Red 'No image in Dual\Right (main display slot)'; return }
        if (-not $ext)  { Red 'No image in Dual\Left (extended display slot). A dual room needs both front-of-room images.'; return }
    }

    # File on the USB/desktop, name it gets on the device, its XML element, and which slot it fills.
    $items = @(@{ File = $main; Dest = 'Main-FoR'; Tag = 'CustomBackgroundMainFoRDisplay'; Slot = 'main display slot' })
    if ($ext) { $items += @{ File = $ext; Dest = 'Extended-FoR'; Tag = 'CustomBackgroundExtendedFoRDisplay'; Slot = 'extended display slot' } }
    if ($con) { $items += @{ File = $con; Dest = 'Console'; Tag = 'CustomBackgroundConsole'; Slot = 'touch console' } }

    Write-Host "  Room type: $room"
    $allOk = $true
    foreach ($i in $items) {
        $isCon = ($i.Dest -eq 'Console')
        if (-not (Test-Image $i.File $isCon)) { $allOk = $false }
    }
    if (-not $allOk) {
        if (-not (Ask 'An image is below the minimum size, so ALL displays will show No Theme. Copy anyway?' $false)) { return }
    }

    try {
        $xml = "<SkypeSettings>`r`n  <Theming>`r`n    <ThemeName>Custom</ThemeName>`r`n"
        foreach ($i in $items) {
            $name = $i.Dest + $i.File.Extension.ToLower()
            Copy-Item -LiteralPath $i.File.FullName -Destination (Join-Path $BgDest $name) -Force -ErrorAction Stop
            $xml += "    <$($i.Tag)>$name</$($i.Tag)>`r`n"
            Green "$($i.File.Name) -> $name ($($i.Slot))"
        }
        $xml += "  </Theming>`r`n</SkypeSettings>`r`n"
        [System.IO.File]::WriteAllText((Join-Path $BgDest 'SkypeSettings.xml'), $xml, (New-Object System.Text.UTF8Encoding $false))
        Green "Wrote SkypeSettings.xml in $BgDest"
    } catch {
        Red "Copy failed: $($_.Exception.Message)"
        return
    }
    if (Ask 'Restart now to apply?') { Restart-Now }
}

function Get-Logs {
    & powershell.exe -ExecutionPolicy Unrestricted $Rigel CollectSrsV2Logs.ps1
    Write-Host "`n  The zip is in C:\rigel"
}

function Clear-TeamsCache([bool]$Confirm = $true) {
    if (-not (Test-Path -LiteralPath $CacheDir)) { Red "Cache folder not found: $CacheDir"; return $false }
    if ($Confirm -and -not (Ask "Delete everything inside $CacheDir ?")) { return $false }
    Get-ChildItem -LiteralPath $CacheDir -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
    if (@(Get-ChildItem -LiteralPath $CacheDir -Force).Count -gt 0) {
        Yellow 'Some items could not be deleted. Is the app in Admin mode?'
        return $false
    }
    Green 'Cache cleared.'
    return $true
}

function Set-RegionLanguage {
    Write-Host '  First install and set the language in Windows, then sign out and back in to the admin account.'
    if (-not (Ask 'Done that?')) { return }
    & powershell.exe -ExecutionPolicy Unrestricted $Rigel ApplyCurrentRegionAndLanguage.ps1
    if (Ask 'Clear cache and restart now?') {
        if (Clear-TeamsCache $false) { Restart-Now }
    } else {
        Yellow 'Remember: clear the cache (option 3) and restart.'
    }
}

while ($true) {
    Clear-Host
    Write-Host "=== MTR Helper - $env:COMPUTERNAME ===`n" -ForegroundColor Cyan
    Write-Host '  1  Install custom backgrounds (single / dual display)'
    Write-Host '  2  Collect logs'
    Write-Host '  3  Clear Teams Rooms cache'
    Write-Host '  4  Apply current region and language'
    Write-Host '  Q  Quit'
    $choice = (Read-Host "`nChoose").Trim().ToUpper()
    if ($choice -eq 'Q') { exit }
    if ($choice -notin @('1', '2', '3', '4')) { continue }
    switch ($choice) {
        '1' { Install-Backgrounds }
        '2' { Get-Logs }
        '3' { if (Clear-TeamsCache) { if (Ask 'Restart now?') { Restart-Now } } }
        '4' { Set-RegionLanguage }
    }
    Read-Host "`nPress Enter for the menu" | Out-Null
}
