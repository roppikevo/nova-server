# nova-server na Windows: pripravi WSL2 + Ubuntu. Samotny system sa potom instaluje v Ubuntu cez install.sh.
# Spusti v PowerShelli ako spravca (zo svojho uctu):
#   powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
# Kazdy krok sa najprv opyta. Enter = nie.
$ErrorActionPreference = "Stop"
$env:WSL_UTF8 = "1"
$Distro = "Ubuntu-26.04"
$WslVM = "{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}"

function Ano($otazka) { (Read-Host "$otazka [a/N]") -match "^[aAyY]" }
function Krok($t) { Write-Host ""; Write-Host "=== $t" }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { Write-Host "Spusti PowerShell ako spravca."; exit 1 }
$build = [Environment]::OSVersion.Version.Build

Krok "1/5 Kontrola pocitaca"
if (-not (Get-Command nvidia-smi -ErrorAction SilentlyContinue)) {
    Write-Host "Chyba ovladac NVIDIA. Nainstaluj ho vo Windows z https://www.nvidia.com/drivers a spusti znova."
    exit 1
}
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader
$ram = [int][math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
Write-Host "RAM: $ram GB, Windows build: $build"
if ($ram -lt 32) { Write-Host "POZOR: pre Windows aj model je odporucanych aspon 32 GB RAM." }
if ($build -lt 22621) { Write-Host "POZOR: bez Windows 11 22H2 pojde stranka iba na tomto pocitaci, nie z domacej siete." }

Krok "2/5 WSL a $Distro"
wsl --status *> $null
if ($LASTEXITCODE -ne 0) {
    if (-not (Ano "WSL nie je zapnute. Nainstalovat?")) { exit 1 }
    wsl --install --no-distribution
    Write-Host "Restartuj pocitac a spusti tento skript znova."
    exit 0
}
$mam = @(wsl --list --quiet) -contains $Distro
if ($mam) { Write-Host "$Distro uz existuje." }
else {
    if (-not (Ano "Nainstalovat $Distro (WSL2)?")) { exit 1 }
    wsl --update
    $kam = Read-Host "Priecinok pre disk Ubuntu, treba 60 az 220 GB (napr. D:\WSL\nova), Enter = disk C:"
    Write-Host "Po instalacii si v Ubuntu zvol meno a heslo, potom napis: exit"
    if ($kam) { wsl --install $Distro --location $kam } else { wsl --install $Distro }
    if (@(wsl --list --quiet) -notcontains $Distro) {
        Write-Host "Instalacia $Distro zlyhala. Pozri 'wsl --list --online' alebo restartuj a skus znova."
        exit 1
    }
}

Krok "3/5 Pamat a siet WSL (.wslconfig)"
$cfg = Join-Path $env:USERPROFILE ".wslconfig"
$mem = [math]::Max(8, $ram - 4)
$riadky = @("[wsl2]", "memory=${mem}GB")
if ($build -ge 22621) { $riadky += "networkingMode=mirrored" }
if (Test-Path $cfg) {
    Write-Host "$cfg uz existuje, nemenim ho. Skontroluj, ze obsahuje:"
    $riadky | ForEach-Object { Write-Host "  $_" }
} elseif (Ano "Vytvorit $cfg (pamat ${mem} GB, pristup zo siete)?") {
    Set-Content -Path $cfg -Value $riadky -Encoding ascii
    wsl --shutdown
}

Krok "4/5 Firewall (porty 8080 a 18093, iba sukromna siet)"
if ($build -ge 22621) {
    if (Get-NetFirewallHyperVRule -Name "nova-server" -ErrorAction SilentlyContinue) { Write-Host "Pravidlo uz existuje." }
    elseif (Ano "Povolit pristup k stranke z ostatnych zariadeni v domacej sieti?") {
        New-NetFirewallHyperVRule -Name "nova-server" -DisplayName "nova-server" -Direction Inbound -VMCreatorId $WslVM -Protocol TCP -LocalPorts 8080,18093 -Profiles Private -Action Allow | Out-Null
        Write-Host "Hotovo. Siet vo Windows musi byt nastavena ako Sukromna."
    }
} else { Write-Host "Preskocene (starsi Windows)." }

Krok "5/5 Spustanie po prihlaseni do Windows"
if (Ano "Drzat server zapnuty (uloha, ktora po prihlaseni spusti WSL a necha ho bezat)?") {
    $a = New-ScheduledTaskAction -Execute "conhost.exe" -Argument "--headless wsl.exe -d $Distro --exec sleep infinity"
    $t = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
    $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    Register-ScheduledTask -TaskName "nova-server" -Action $a -Trigger $t -Settings $s -Force | Out-Null
    Start-ScheduledTask -TaskName "nova-server"
    Write-Host "Hotovo. Server bezi, kym si prihlaseny a pocitac nespi."
}

Write-Host ""
Write-Host "Teraz otvor Ubuntu:  wsl -d $Distro"
Write-Host "A v nom:"
Write-Host "  cd ~"
Write-Host "  sudo apt update && sudo apt install -y git curl"
Write-Host "  git clone https://github.com/roppikevo/nova-server.git"
Write-Host "  cd nova-server && bash install.sh"
