# Installing on Linux (local server)

Tested versions: Ubuntu 26.04, RTX 4060 8 GB, 30 GB RAM, CUDA 13.5. **The installer has not been tried on a clean machine yet.**

## You need
- Linux x86_64 with `apt` and `systemd`, a user with `sudo`
- an NVIDIA RTX 40 card with at least 6 GB (8 GB recommended), driver 580+, at least 16 GB RAM (32 GB recommended)
- at least 60 GB free in `/opt`
- internet during installation

## 1. Prepare the system
```bash
sudo apt update && sudo apt install -y git curl ubuntu-drivers-common
sudo ubuntu-drivers install      # NVIDIA driver, skip if nvidia-smi already works
sudo reboot
```
After the reboot `nvidia-smi` must show your card.

## 2. CUDA Toolkit 13
At https://developer.nvidia.com/cuda-downloads choose Linux, x86_64, **runfile (local)** and copy the link to the `.run` file. The installer asks for it when CUDA is missing.

## 3. Get the project
```bash
git clone https://github.com/roppikevo/nova-server.git
cd nova-server
```

## 4. Install (no sudo in front)
```bash
bash install.sh --check     # only tests whether this computer is suitable
bash install.sh --dry-run   # only shows the steps
bash install.sh
```
If nova-server is already installed, the installer lists the files it would replace, asks first and saves them to `~/nova-server-backup-DATE`.

It asks for your `sudo` password itself. Answer questions with `y` = yes, Enter = no. For the base system confirm the packages, Basalt, the model (25.5 GB) and Open WebUI. Add-ons can be skipped and added later.

## 5. First account and finishing
1. On the server, or from another computer on the network, open `http://SERVER-IP:8080` (`hostname -I` shows the IP).
2. Create the **first account**; it is the main administrator. Do it right away.
3. Wait until the page reloads by itself.
4. Run `bash dokonci.sh`, then reload the page (Ctrl+F5).
5. Choose the model **Qwen4 - server** and write: "create project my-project".

## 6. Access from your home network
If the `ufw` firewall is on, open ports 8080 (page) and 18093 (control panel) for your own network only (adjust the range):
```bash
sudo ufw allow from 192.168.1.0/24 to any port 8080,18093 proto tcp
```
**Do not forward these ports** on your router to the internet. Use a VPN for outside access.

If the server's IP changes, edit `NOVA_HOSTS` in `~/.config/nova-server.env` and restart the server. It is best to give the server a fixed IP on the router.

## Troubleshooting
| Problem | Check |
|---|---|
| the page does not open | `systemctl status open-webui` |
| the model does not answer (loading takes about a minute) | `tail -50 ~/nova-agent/basalt40/server.log` |
| the model cannot work with files | `systemctl --user status most`; did you run `dokonci.sh`? |
| something was skipped or failed | run `bash install.sh` again |
| an update replaced your own changes | `bash ~/nova-server-backup-DATE/restore.sh`, then reboot |

## Uninstall
```bash
bash uninstall.sh
```
