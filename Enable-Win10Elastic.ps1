#Requires -Version 5.0
<#
  Efek Elastis Windows 10
  Menyalakan animasi resmi Windows supaya gerak jendela, menu, tooltip,
  dan taskbar terasa lebih halus dan empuk -- nuansa yang mendekati Windows 11.

  Hanya menulis pengaturan pengguna (HKCU). Tidak mengunduh berkas,
  tidak menyuntik proses, dan tidak mengubah file sistem.
  Cadangan pengaturan asli disimpan sekali, lalu bisa dipulihkan.
#>
[CmdletBinding()]
param(
    [ValidateSet("SangatElastis", "Elastis", "Responsif", "Mati", "Pulihkan")]
    [string]$Profile,

    [switch]$RestartExplorer,
    [switch]$NoRestart,
    [switch]$ResetBackup
)

$ErrorActionPreference = "Stop"

if ($env:OS -ne "Windows_NT") {
    Write-Host "Skrip ini hanya bisa dijalankan di Windows." -ForegroundColor Red
    exit 1
}

$StateDir = Join-Path $env:LOCALAPPDATA "Win10ElasticAnim"
$BackupFile = Join-Path $StateDir "backup-original.json"
$StateFile = Join-Path $StateDir "state.json"

$Desktop = "HKCU:\Control Panel\Desktop"
$Metrics = "HKCU:\Control Panel\Desktop\WindowMetrics"
$Advanced = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced"
$VisualFx = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects"
$Dwm = "HKCU:\Software\Microsoft\Windows\DWM"
$Personalize = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"

# Topeng "Adjust for best appearance" yang dipakai dialog Performance Windows.
# Byte kedua 0x3E (bukan 0x1E) menyalakan animasi kontrol di dalam jendela.
$MaskBest = [byte[]](0x9E, 0x3E, 0x07, 0x80, 0x12, 0x00, 0x00, 0x00)
# Topeng "Adjust for best performance", lalu font smoothing dinyalakan lagi.
$MaskFast = [byte[]](0x90, 0x12, 0x03, 0x80, 0x10, 0x00, 0x00, 0x00)

if (-not ("Win10ElasticNative" -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.Runtime.InteropServices;

[StructLayout(LayoutKind.Sequential)]
public struct Win10AnimationInfo {
    public uint cbSize;
    public int iMinAnimate;
}

public static class Win10ElasticNative {
    public const uint SPI_SETDRAGFULLWINDOWS = 0x0025;
    public const uint SPI_SETANIMATION = 0x0049;
    public const uint SPI_SETFONTSMOOTHING = 0x004B;
    public const uint SPI_SETMENUSHOWDELAY = 0x006B;
    public const uint SPI_SETMENUANIMATION = 0x1003;
    public const uint SPI_SETCOMBOBOXANIMATION = 0x1005;
    public const uint SPI_SETLISTBOXSMOOTHSCROLLING = 0x1007;
    public const uint SPI_SETMENUFADE = 0x1013;
    public const uint SPI_SETSELECTIONFADE = 0x1015;
    public const uint SPI_SETTOOLTIPANIMATION = 0x1017;
    public const uint SPI_SETTOOLTIPFADE = 0x1019;
    public const uint SPI_SETCURSORSHADOW = 0x101B;
    public const uint SPI_SETDROPSHADOW = 0x1025;
    public const uint SPI_SETUIEFFECTS = 0x103F;
    public const uint SPI_SETCLIENTAREAANIMATION = 0x1043;
    public const uint SPI_SETCLEARTYPE = 0x1049;
    public const uint SPIF_UPDATE_AND_NOTIFY = 0x03;

    [DllImport("user32.dll", EntryPoint = "SystemParametersInfoW", SetLastError = true)]
    public static extern bool SetBool(uint action, uint enabled, IntPtr param, uint flags);

    [DllImport("user32.dll", EntryPoint = "SystemParametersInfoW", SetLastError = true)]
    public static extern bool SetAnimation(uint action, uint param, ref Win10AnimationInfo info, uint flags);

    [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
    public static extern IntPtr SendMessageTimeout(
        IntPtr hWnd, uint msg, UIntPtr wParam, string lParam,
        uint flags, uint timeout, out UIntPtr result);
}
"@
}

function Set-RegValue {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Name,
        [Parameter(Mandatory = $true)]$Value,
        [Parameter(Mandatory = $true)][string]$Type
    )
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -Path $Path -Force | Out-Null
    }
    New-ItemProperty -LiteralPath $Path -Name $Name -Value $Value -PropertyType $Type -Force | Out-Null
}

function Get-RegValue {
    param([string]$Path, [string]$Name)
    if (-not (Test-Path -LiteralPath $Path)) { return $null }
    $property = Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
    if ($null -eq $property) { return $null }
    return $property.$Name
}

function ConvertTo-Hex {
    param($Bytes)
    if ($null -eq $Bytes) { return $null }
    return ([BitConverter]::ToString([byte[]]$Bytes)).Replace("-", "")
}

function ConvertFrom-Hex {
    param([string]$Hex)
    if ([string]::IsNullOrWhiteSpace($Hex)) { return $null }
    $clean = $Hex.Replace("-", "").Replace(" ", "")
    $bytes = New-Object byte[] ($clean.Length / 2)
    for ($i = 0; $i -lt $bytes.Length; $i++) {
        $bytes[$i] = [Convert]::ToByte($clean.Substring($i * 2, 2), 16)
    }
    return $bytes
}

function Set-SpiBool {
    param([uint32]$Action, [bool]$Enabled)
    $flag = 0
    if ($Enabled) { $flag = 1 }
    $ok = [Win10ElasticNative]::SetBool(
        $Action, [uint32]$flag, [IntPtr]::Zero, [Win10ElasticNative]::SPIF_UPDATE_AND_NOTIFY)
    if (-not $ok) {
        $code = [Runtime.InteropServices.Marshal]::GetLastWin32Error()
        Write-Warning ("Pengaturan animasi 0x{0:X} tidak diterapkan (kode {1})." -f $Action, $code)
    }
}

function Set-MinAnimate {
    param([bool]$Enabled)
    $info = New-Object Win10AnimationInfo
    $info.cbSize = [uint32][Runtime.InteropServices.Marshal]::SizeOf([type][Win10AnimationInfo])
    $info.iMinAnimate = 0
    if ($Enabled) { $info.iMinAnimate = 1 }
    $ok = [Win10ElasticNative]::SetAnimation(
        [Win10ElasticNative]::SPI_SETANIMATION, $info.cbSize, [ref]$info,
        [Win10ElasticNative]::SPIF_UPDATE_AND_NOTIFY)
    if (-not $ok) {
        Write-Warning "Animasi minimize/restore tidak bisa diubah lewat API. Nilai registri tetap ditulis."
    }
}

function Send-SettingChange {
    foreach ($section in @("Policy", "WindowMetrics", "Environment")) {
        $unused = [UIntPtr]::Zero
        [Win10ElasticNative]::SendMessageTimeout(
            [IntPtr]0xFFFF, 0x001A, [UIntPtr]::Zero, $section, 0x0002, 1500, [ref]$unused) | Out-Null
    }
}

function Save-OriginalBackup {
    if ((Test-Path -LiteralPath $BackupFile) -and -not $ResetBackup) {
        return
    }
    if (-not (Test-Path -LiteralPath $StateDir)) {
        New-Item -ItemType Directory -Path $StateDir -Force | Out-Null
    }
    $backup = [ordered]@{
        savedAt              = (Get-Date).ToString("o")
        UserPreferencesMask  = (ConvertTo-Hex (Get-RegValue $Desktop "UserPreferencesMask"))
        MenuShowDelay        = (Get-RegValue $Desktop "MenuShowDelay")
        DragFullWindows      = (Get-RegValue $Desktop "DragFullWindows")
        FontSmoothing        = (Get-RegValue $Desktop "FontSmoothing")
        FontSmoothingType    = (Get-RegValue $Desktop "FontSmoothingType")
        MinAnimate           = (Get-RegValue $Metrics "MinAnimate")
        VisualFXSetting      = (Get-RegValue $VisualFx "VisualFXSetting")
        TaskbarAnimations    = (Get-RegValue $Advanced "TaskbarAnimations")
        ListviewAlphaSelect  = (Get-RegValue $Advanced "ListviewAlphaSelect")
        ListviewShadow       = (Get-RegValue $Advanced "ListviewShadow")
        ExtendedUIHoverTime  = (Get-RegValue $Advanced "ExtendedUIHoverTime")
        EnableAeroPeek       = (Get-RegValue $Dwm "EnableAeroPeek")
        EnableTransparency   = (Get-RegValue $Personalize "EnableTransparency")
    }
    $backup | ConvertTo-Json | Set-Content -LiteralPath $BackupFile -Encoding UTF8
    Write-Host "Cadangan pengaturan asli disimpan:" -ForegroundColor DarkGray
    Write-Host "  $BackupFile" -ForegroundColor DarkGray
}

function Write-State {
    param([string]$Name)
    if (-not (Test-Path -LiteralPath $StateDir)) {
        New-Item -ItemType Directory -Path $StateDir -Force | Out-Null
    }
    [ordered]@{
        profile   = $Name
        appliedAt = (Get-Date).ToString("o")
    } | ConvertTo-Json | Set-Content -LiteralPath $StateFile -Encoding UTF8
}

function Apply-AnimationProfile {
    param(
        [bool]$Animations,
        [int]$MenuDelay,
        [int]$Hover,
        [byte[]]$Mask,
        [int]$VisualSetting,
        [int]$Transparency
    )

    $on = "0"
    if ($Animations) { $on = "1" }

    Set-RegValue $Desktop "UserPreferencesMask" $Mask "Binary"
    Set-RegValue $Desktop "MenuShowDelay" ([string]$MenuDelay) "String"
    Set-RegValue $Desktop "DragFullWindows" $on "String"
    Set-RegValue $Desktop "FontSmoothing" "2" "String"
    Set-RegValue $Desktop "FontSmoothingType" 2 "DWord"
    Set-RegValue $Metrics "MinAnimate" $on "String"
    Set-RegValue $VisualFx "VisualFXSetting" $VisualSetting "DWord"
    Set-RegValue $Advanced "TaskbarAnimations" ([int]$Animations) "DWord"
    Set-RegValue $Advanced "ListviewAlphaSelect" ([int]$Animations) "DWord"
    Set-RegValue $Advanced "ListviewShadow" ([int]$Animations) "DWord"
    Set-RegValue $Advanced "ExtendedUIHoverTime" $Hover "DWord"
    Set-RegValue $Dwm "EnableAeroPeek" ([int]$Animations) "DWord"
    Set-RegValue $Personalize "EnableTransparency" $Transparency "DWord"

    # Saklar induk harus nyala dulu, kalau tidak efek lain diabaikan Windows.
    Set-SpiBool ([Win10ElasticNative]::SPI_SETUIEFFECTS) $true
    Set-SpiBool ([Win10ElasticNative]::SPI_SETFONTSMOOTHING) $true
    Set-SpiBool ([Win10ElasticNative]::SPI_SETCLEARTYPE) $true
    Set-SpiBool ([Win10ElasticNative]::SPI_SETDRAGFULLWINDOWS) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETMENUANIMATION) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETMENUFADE) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETCOMBOBOXANIMATION) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETLISTBOXSMOOTHSCROLLING) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETSELECTIONFADE) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETTOOLTIPANIMATION) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETTOOLTIPFADE) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETCLIENTAREAANIMATION) $Animations
    Set-SpiBool ([Win10ElasticNative]::SPI_SETCURSORSHADOW) $true
    Set-SpiBool ([Win10ElasticNative]::SPI_SETDROPSHADOW) $true
    Set-MinAnimate $Animations

    $delayOk = [Win10ElasticNative]::SetBool(
        [Win10ElasticNative]::SPI_SETMENUSHOWDELAY, [uint32]$MenuDelay,
        [IntPtr]::Zero, [Win10ElasticNative]::SPIF_UPDATE_AND_NOTIFY)
    if (-not $delayOk) {
        Write-Warning "Jeda menu tidak berubah lewat API. Nilai registri tetap ditulis."
    }

    if (-not $Animations) {
        Set-SpiBool ([Win10ElasticNative]::SPI_SETUIEFFECTS) $false
        # ClearType tetap nyala supaya teks tidak terlihat kasar.
        Set-SpiBool ([Win10ElasticNative]::SPI_SETFONTSMOOTHING) $true
        Set-SpiBool ([Win10ElasticNative]::SPI_SETCLEARTYPE) $true
        Set-SpiBool ([Win10ElasticNative]::SPI_SETDROPSHADOW) $true
    }

    Send-SettingChange
}

function Restore-OriginalBackup {
    if (-not (Test-Path -LiteralPath $BackupFile)) {
        Write-Host "Belum ada cadangan. Jalankan salah satu profil dulu." -ForegroundColor Yellow
        exit 1
    }
    $data = Get-Content -LiteralPath $BackupFile -Raw -Encoding UTF8 | ConvertFrom-Json

    function Restore-One {
        param($Path, $Name, $Value, $Type, $IsMask)
        $missing = $false
        if ($null -eq $Value) { $missing = $true }
        elseif ($Value -is [string] -and $Value -eq "") { $missing = $true }
        if ($missing) {
            if (Test-Path -LiteralPath $Path) {
                Remove-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue
            }
            return
        }
        if ($IsMask) {
            $bytes = ConvertFrom-Hex ([string]$Value)
            if ($null -eq $bytes) { return }
            Set-RegValue $Path $Name $bytes "Binary"
            return
        }
        if ($Type -eq "DWord") {
            Set-RegValue $Path $Name ([int]$Value) "DWord"
            return
        }
        Set-RegValue $Path $Name ([string]$Value) "String"
    }

    Restore-One $Desktop "UserPreferencesMask" $data.UserPreferencesMask "Binary" $true
    Restore-One $Desktop "MenuShowDelay" $data.MenuShowDelay "String" $false
    Restore-One $Desktop "DragFullWindows" $data.DragFullWindows "String" $false
    Restore-One $Desktop "FontSmoothing" $data.FontSmoothing "String" $false
    Restore-One $Desktop "FontSmoothingType" $data.FontSmoothingType "DWord" $false
    Restore-One $Metrics "MinAnimate" $data.MinAnimate "String" $false
    Restore-One $VisualFx "VisualFXSetting" $data.VisualFXSetting "DWord" $false
    Restore-One $Advanced "TaskbarAnimations" $data.TaskbarAnimations "DWord" $false
    Restore-One $Advanced "ListviewAlphaSelect" $data.ListviewAlphaSelect "DWord" $false
    Restore-One $Advanced "ListviewShadow" $data.ListviewShadow "DWord" $false
    Restore-One $Advanced "ExtendedUIHoverTime" $data.ExtendedUIHoverTime "DWord" $false
    Restore-One $Dwm "EnableAeroPeek" $data.EnableAeroPeek "DWord" $false
    Restore-One $Personalize "EnableTransparency" $data.EnableTransparency "DWord" $false

    $animate = $true
    if ([string]$data.MinAnimate -eq "0" -or [string]$data.VisualFXSetting -eq "2") { $animate = $false }
    Set-SpiBool ([Win10ElasticNative]::SPI_SETUIEFFECTS) $true
    Set-SpiBool ([Win10ElasticNative]::SPI_SETMENUANIMATION) $animate
    Set-SpiBool ([Win10ElasticNative]::SPI_SETMENUFADE) $animate
    Set-SpiBool ([Win10ElasticNative]::SPI_SETCOMBOBOXANIMATION) $animate
    Set-SpiBool ([Win10ElasticNative]::SPI_SETLISTBOXSMOOTHSCROLLING) $animate
    Set-SpiBool ([Win10ElasticNative]::SPI_SETSELECTIONFADE) $animate
    Set-SpiBool ([Win10ElasticNative]::SPI_SETTOOLTIPANIMATION) $animate
    Set-SpiBool ([Win10ElasticNative]::SPI_SETTOOLTIPFADE) $animate
    Set-SpiBool ([Win10ElasticNative]::SPI_SETCLIENTAREAANIMATION) $animate
    Set-MinAnimate $animate
    if ($null -ne $data.MenuShowDelay -and [string]$data.MenuShowDelay -match '^\d+$') {
        [Win10ElasticNative]::SetBool(
            [Win10ElasticNative]::SPI_SETMENUSHOWDELAY, [uint32]$data.MenuShowDelay,
            [IntPtr]::Zero, [Win10ElasticNative]::SPIF_UPDATE_AND_NOTIFY) | Out-Null
    }
    $drag = $true
    if ([string]$data.DragFullWindows -eq "0") { $drag = $false }
    Set-SpiBool ([Win10ElasticNative]::SPI_SETDRAGFULLWINDOWS) $drag
    $smooth = $true
    if ([string]$data.FontSmoothing -eq "0") { $smooth = $false }
    Set-SpiBool ([Win10ElasticNative]::SPI_SETFONTSMOOTHING) $smooth
    if (-not $animate) {
        Set-SpiBool ([Win10ElasticNative]::SPI_SETUIEFFECTS) $false
        Set-SpiBool ([Win10ElasticNative]::SPI_SETFONTSMOOTHING) $smooth
    }
    Send-SettingChange
}

function Restart-ExplorerIfNeeded {
    if ($NoRestart) { return }
    $answer = "N"
    if ($RestartExplorer) {
        $answer = "Y"
    }
    else {
        Write-Host ""
        Write-Host "Mulai ulang Explorer supaya taskbar dan transparansi ikut berubah." -ForegroundColor Cyan
        Write-Host "Jendela Explorer yang sedang terbuka akan tertutup. Aplikasi lain tetap jalan."
        $answer = Read-Host "Lanjutkan? (Y/N)"
    }
    if ($answer -notmatch '^[Yy]') {
        Write-Host "Explorer tidak dimulai ulang. Keluar-masuk akun jika efeknya belum terasa." -ForegroundColor DarkGray
        return
    }
    Write-Host "Memulai ulang Explorer..." -ForegroundColor Cyan
    Stop-Process -Name explorer -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 900
    if (-not (Get-Process -Name explorer -ErrorAction SilentlyContinue)) {
        Start-Process explorer.exe
    }
}

function Show-Banner {
    param([string]$Title, [string]$Detail)
    Write-Host ""
    Write-Host "  $Title" -ForegroundColor Cyan
    Write-Host "  $Detail" -ForegroundColor Gray
    Write-Host ""
}

$catalog = @{
    SangatElastis = @{
        Title   = "Sangat elastis"
        Detail  = "Animasi penuh, jeda menu 400 ms. Gerakan terasa paling empuk."
        Apply   = $true
        Anim    = $true
        Delay   = 400
        Hover   = 400
        Mask    = $MaskBest
        Visual  = 1
        Glass   = 1
    }
    Elastis = @{
        Title   = "Elastis, mirip Windows 11"
        Detail  = "Animasi penuh dengan jeda yang lebih gesit (200 ms)."
        Apply   = $true
        Anim    = $true
        Delay   = 200
        Hover   = 250
        Mask    = $MaskBest
        Visual  = 1
        Glass   = 1
    }
    Responsif = @{
        Title   = "Responsif"
        Detail  = "Animasi tetap nyala, tetapi menu muncul hampir seketika."
        Apply   = $true
        Anim    = $true
        Delay   = 40
        Hover   = 120
        Mask    = $MaskBest
        Visual  = 3
        Glass   = 1
    }
    Mati = @{
        Title   = "Animasi dimatikan"
        Detail  = "Mode performa. ClearType dan bayangan jendela tetap nyala."
        Apply   = $true
        Anim    = $false
        Delay   = 0
        Hover   = 80
        Mask    = $MaskFast
        Visual  = 2
        Glass   = 0
    }
}

function Invoke-SelectedProfile {
    param([string]$Name)
    if ($Name -eq "Pulihkan") {
        Show-Banner "Memulihkan pengaturan asli" $BackupFile
        Restore-OriginalBackup
        Write-State "Pulihkan"
        Write-Host "Pengaturan dikembalikan ke cadangan pertama." -ForegroundColor Green
        Restart-ExplorerIfNeeded
        return
    }
    $chosen = $catalog[$Name]
    Show-Banner $chosen.Title $chosen.Detail
    Save-OriginalBackup
    Apply-AnimationProfile -Animations $chosen.Anim -MenuDelay $chosen.Delay -Hover $chosen.Hover `
        -Mask $chosen.Mask -VisualSetting $chosen.Visual -Transparency $chosen.Glass
    Write-State $Name
    Write-Host "Selesai: $($chosen.Title)." -ForegroundColor Green
    Write-Host "Coba minimize sebuah jendela, buka menu klik kanan, dan arahkan mouse ke ikon taskbar."
    Restart-ExplorerIfNeeded
}

if ($Profile) {
    Invoke-SelectedProfile $Profile
    exit 0
}

while ($true) {
    Write-Host ""
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host "  Efek elastis Windows 10   (nuansa Windows 11)" -ForegroundColor Cyan
    Write-Host "==============================================" -ForegroundColor Cyan
    Write-Host "  [1] Sangat elastis     animasi penuh, paling empuk"
    Write-Host "  [2] Elastis            seimbang, paling mirip Win11"
    Write-Host "  [3] Responsif          animasi nyala, jeda singkat"
    Write-Host "  [4] Matikan animasi    mode performa"
    Write-Host "  [5] Pulihkan cadangan"
    Write-Host "  [0] Keluar"
    Write-Host ""
    $pick = Read-Host "Pilih nomor"
    switch ($pick) {
        "1" { Invoke-SelectedProfile "SangatElastis" }
        "2" { Invoke-SelectedProfile "Elastis" }
        "3" { Invoke-SelectedProfile "Responsif" }
        "4" { Invoke-SelectedProfile "Mati" }
        "5" { Invoke-SelectedProfile "Pulihkan" }
        "0" { exit 0 }
        default { Write-Host "Nomor tidak dikenal." -ForegroundColor Yellow }
    }
}
