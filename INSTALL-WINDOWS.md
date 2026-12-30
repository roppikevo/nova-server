# Installing on Windows (through WSL2)

The system is built for Linux; on Windows it runs in Ubuntu inside WSL2. **This procedure has not been tested yet.** For a permanent server plain Linux is better ([INSTALL.md](INSTALL.md)).

## You need
- Windows 11 22H2 or newer (on Windows 10 the page works only on the same computer)
- an NVIDIA RTX 40 card with 8 GB and a current driver **in Windows**
- at least 32 GB RAM and 60 GB free space (about 220 GB with all add-ons)

## 1. Prepare WSL
1. Open `install-windows.ps1` on the project page and use **Download raw file**.
2. Find PowerShell in Start, choose **Run as administrator** and go to the download folder (`cd path`).
3. Run:
```powershell
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```
The script asks before every step: WSL and Ubuntu 26.04, memory and network, firewall, start at sign-in. If it asks for a restart, run it again afterwards.

## 2. Install inside Ubuntu
```bash
wsl -d Ubuntu-26.04
cd ~
sudo apt update && sudo apt install -y git curl
git clone https://github.com/roppikevo/nova-server.git
cd nova-server
bash install.sh
```
- **Do not install an NVIDIA driver inside Ubuntu.**
- CUDA: at https://developer.nvidia.com/cuda-downloads choose Linux, x86_64, **WSL-Ubuntu**, runfile (local) and paste the link when the installer asks.
- Keep the project in `~`, not on drive `C:` (`/mnt/c`).

## 3. Account and finishing
Open `http://localhost:8080` in Windows, create the first account (main administrator), then run `bash dokonci.sh` in Ubuntu.

From other devices on the network: `http://WINDOWS-PC-IP:8080` (`ipconfig` shows the IP). Do not forward the ports to the internet.

## Limits compared with Linux
- the server runs only while you are signed in to Windows and the computer is awake
- Windows takes part of the RAM and VRAM, leaving less for the model
- the terminal and the model's commands work inside Ubuntu; files on drive `C:` are not part of projects

## Removal
In Ubuntu `bash uninstall.sh`. In Windows (PowerShell as administrator):
```powershell
Unregister-ScheduledTask -TaskName nova-server
Remove-NetFirewallHyperVRule -Name nova-server
```
