# nova-server on Windows: prepares WSL2 + Ubuntu. The system itself is then installed inside Ubuntu with install.sh.
# Run in PowerShell as administrator (from your own account):
#   powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
# Every step asks first. Enter = no.
$ErrorActionPreference = "Stop"
$env:WSL_UTF8 = "1"
$Distro = "Ubuntu-26.04"
$WslVM = "{40E0AC32-46A5-438A-A0B2-2B479E8F2E90}"

function Ano($otazka) { (Read-Host "$otazka [y/N]") -match "^[yYaA]" }
function Krok($t) { Write-Host ""; Write-Host "=== $t" }

$admin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $admin) { Write-Host "Run PowerShell as administrator."; exit 1 }
$build = [Environment]::OSVersion.Version.Build

Krok "1/5 Checking the computer"
if (-not (Get-Command nvidia-smi -ErrorAction SilentlyContinue)) {
    Write-Host "NVIDIA driver is missing. Install it in Windows from https://www.nvidia.com/drivers and run again."
    exit 1
}
nvidia-smi --query-gpu=name,memory.total --format=csv,noheader
$ram = [int][math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1GB)
Write-Host "RAM: $ram GB, Windows build: $build"
if ($ram -lt 32) { Write-Host "WARNING: at least 32 GB RAM is recommended for Windows plus the model." }
if ($build -lt 22621) { Write-Host "WARNING: without Windows 11 22H2 the page works only on this computer, not from the home network." }

Krok "2/5 WSL and $Distro"
wsl --status *> $null
if ($LASTEXITCODE -ne 0) {
    if (-not (Ano "WSL is not enabled. Install it?")) { exit 1 }
    wsl --install --no-distribution
    Write-Host "Restart the computer and run this script again."
    exit 0
}
$mam = @(wsl --list --quiet) -contains $Distro
if ($mam) { Write-Host "$Distro already exists." }
else {
    if (-not (Ano "Install $Distro (WSL2)?")) { exit 1 }
    wsl --update
    $kam = Read-Host "Folder for the Ubuntu disk, needs at least 60 GB (e.g. D:\WSL\nova), Enter = drive C:"
    Write-Host "After installation choose a user name and password in Ubuntu, then type: exit"
    if ($kam) { wsl --install $Distro --location $kam } else { wsl --install $Distro }
    if (@(wsl --list --quiet) -notcontains $Distro) {
        Write-Host "Installing $Distro failed. Check 'wsl --list --online' or restart and try again."
        exit 1
    }
}

Krok "3/5 WSL memory and network (.wslconfig)"
$cfg = Join-Path $env:USERPROFILE ".wslconfig"
$mem = [math]::Max(8, $ram - 4)
$riadky = @("[wsl2]", "memory=${mem}GB")
if ($build -ge 22621) { $riadky += "networkingMode=mirrored" }
if (Test-Path $cfg) {
    Write-Host "$cfg already exists, leaving it unchanged. Check that it contains:"
    $riadky | ForEach-Object { Write-Host "  $_" }
} elseif (Ano "Create $cfg (memory ${mem} GB, network access)?") {
    Set-Content -Path $cfg -Value $riadky -Encoding ascii
    wsl --shutdown
}

Krok "4/5 Firewall (ports 8080 and 18093, private network only)"
if ($build -ge 22621) {
    if (Get-NetFirewallHyperVRule -Name "nova-server" -ErrorAction SilentlyContinue) { Write-Host "The rule already exists." }
    elseif (Ano "Allow other devices on your home network to open the page?") {
        New-NetFirewallHyperVRule -Name "nova-server" -DisplayName "nova-server" -Direction Inbound -VMCreatorId $WslVM -Protocol TCP -LocalPorts 8080,18093 -Profiles Private -Action Allow | Out-Null
        Write-Host "Done. The Windows network must be set to Private."
    }
} else { Write-Host "Skipped (older Windows)." }

Krok "5/5 Start after signing in to Windows"
if (Ano "Keep the server running (a task that starts WSL at sign-in and keeps it alive)?") {
    $a = New-ScheduledTaskAction -Execute "conhost.exe" -Argument "--headless wsl.exe -d $Distro --exec sleep infinity"
    $t = New-ScheduledTaskTrigger -AtLogOn -User "$env:USERDOMAIN\$env:USERNAME"
    $s = New-ScheduledTaskSettingsSet -ExecutionTimeLimit ([TimeSpan]::Zero) -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
    Register-ScheduledTask -TaskName "nova-server" -Action $a -Trigger $t -Settings $s -Force | Out-Null
    Start-ScheduledTask -TaskName "nova-server"
    Write-Host "Done. The server runs while you are signed in and the computer is awake."
}

Write-Host ""
Write-Host "Now open Ubuntu:  wsl -d $Distro"
Write-Host "Then inside it:"
Write-Host "  cd ~"
Write-Host "  sudo apt update && sudo apt install -y git curl"
Write-Host "  git clone https://github.com/roppikevo/nova-server.git"
Write-Host "  cd nova-server && bash install.sh"
