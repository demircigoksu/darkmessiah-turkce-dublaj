# Dark Messiah of Might and Magic Turkce Dublaj kurucu (v1.0.0)
# Kullanim: KUR.bat (oyun klasorunu kendisi bulur) ya da: powershell -File kur.ps1 [-Oyun "D:\...\Dark Messiah Might and Magic Single Player"] [-Kaldir]
# Dublaj mm\sound klasorune acik ses dosyasi olarak eklenir. Oyunun kendi arsivleri (vpks) degistirilmez.
param([string]$Oyun = "", [switch]$Kaldir)
$ErrorActionPreference = "Stop"
$Burasi = Split-Path -Parent $MyInvocation.MyCommand.Path
$Ad = "Dark Messiah Might and Magic Single Player"

function Oyun-Bul {
    $adaylar = @()
    foreach ($k in "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam", "HKCU:\Software\Valve\Steam") {
        try { $p = (Get-ItemProperty $k -ErrorAction Stop); if ($p.InstallPath) { $adaylar += $p.InstallPath }; if ($p.SteamPath) { $adaylar += $p.SteamPath } } catch {}
    }
    $kutuphaneler = @()
    foreach ($s in $adaylar | Select-Object -Unique) {
        $kutuphaneler += $s
        $vdf = Join-Path $s "steamapps\libraryfolders.vdf"
        if (Test-Path $vdf) { Select-String $vdf -Pattern '"path"\s+"([^"]+)"' -AllMatches | ForEach-Object { $_.Matches } | ForEach-Object { $kutuphaneler += ($_.Groups[1].Value -replace '\\\\', '\') } }
    }
    foreach ($l in $kutuphaneler | Select-Object -Unique) {
        $g = Join-Path $l "steamapps\common\$Ad"
        if (Test-Path (Join-Path $g "mm\gameinfo.txt")) { return $g }
    }
    return ""
}

if (-not $Oyun) { $Oyun = Oyun-Bul }
if (-not $Oyun -or -not (Test-Path (Join-Path $Oyun "mm\gameinfo.txt"))) {
    Write-Host "Dark Messiah klasoru bulunamadi." -ForegroundColor Red
    Write-Host "Klasoru elle vermek icin:"
    Write-Host ('  KUR.bat "D:\SteamLibrary\steamapps\common\' + $Ad + '"')
    exit 1
}
$Hedef = Join-Path $Oyun "mm"
$Yedek = Join-Path $Hedef "_turkce_dublaj_yedek"
$Kayit = Join-Path $Hedef "_turkce_dublaj_kurulum.txt"

function Kaldir-Dublaj {
    $n = 0; $klasorler = @{}
    foreach ($r in Get-Content $Kayit -Encoding UTF8) {
        if (-not $r) { continue }
        $h = Join-Path $Hedef $r; $y = Join-Path $Yedek $r
        if (Test-Path $y) { Copy-Item $y $h -Force } else { Remove-Item $h -Force -ErrorAction SilentlyContinue }
        $k = Split-Path $r; while ($k) { $klasorler[$k] = 1; $k = Split-Path $k }
        $n++
    }
    foreach ($k in $klasorler.Keys | Sort-Object Length -Descending) {
        $t = Join-Path $Hedef $k
        if ((Test-Path $t) -and -not (Get-ChildItem $t -Force | Select-Object -First 1)) { Remove-Item $t -Force }
    }
    Remove-Item $Kayit -Force; Remove-Item $Yedek -Recurse -Force -ErrorAction SilentlyContinue
    return $n
}

if ($Kaldir) {
    if (-not (Test-Path $Kayit)) { Write-Host "Kurulu Turkce dublaj bulunamadi."; exit 0 }
    $n = Kaldir-Dublaj
    Write-Host "$n Turkce ses kaldirildi. Oyun orijinal sesleriyle acilir." -ForegroundColor Green
    exit 0
}

$Kaynak = Join-Path $Burasi "mm"
if (-not (Test-Path (Join-Path $Kaynak "sound"))) { Write-Host "mm klasoru bulunamadi. Arsivi tam actiginizdan emin olun." -ForegroundColor Red; exit 1 }
Write-Host "Oyun: $Oyun"
if (Test-Path $Kayit) { Write-Host "Onceki surum bulundu, once o kaldiriliyor..." -ForegroundColor Yellow; [void](Kaldir-Dublaj) }
$dosyalar = @(Get-ChildItem $Kaynak -Recurse -File)
$liste = New-Object System.Collections.Generic.List[string]
foreach ($f in $dosyalar) { $liste.Add($f.FullName.Substring($Kaynak.Length + 1)) }
foreach ($r in $liste) {
    $h = Join-Path $Hedef $r
    if (Test-Path $h) { $y = Join-Path $Yedek $r; New-Item -ItemType Directory (Split-Path $y) -Force | Out-Null; Copy-Item $h $y -Force }
}
[IO.File]::WriteAllLines($Kayit, $liste, (New-Object Text.UTF8Encoding $false))
$i = 0
foreach ($r in $liste) {
    $h = Join-Path $Hedef $r
    New-Item -ItemType Directory (Split-Path $h) -Force | Out-Null
    Copy-Item (Join-Path $Kaynak $r) $h -Force; $i++
    if ($i % 500 -eq 0) { Write-Host "  $i / $($liste.Count)" }
}
Write-Host "$i Turkce ses kuruldu: mm\sound" -ForegroundColor Green
Write-Host "Oyunun kendi arsivlerine dokunulmadi. Kaldirmak icin KALDIR.bat"
