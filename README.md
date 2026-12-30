# nova-server: your own AI assistant on your own computer

[Slovensky](README.sk.md)

A chat with the Qwen4-35B-A3B model running on your own graphics card (8 GB VRAM). It works with your files and runs commands in your projects. No cloud and no monthly fees.

## Quick install

### Linux (Ubuntu, NVIDIA RTX 40 with 8 GB)
Copy this one line into a terminal (GitHub shows a copy button on the right). Run it as your normal user, without `sudo` in front:
```bash
sudo apt update && sudo apt install -y git curl && git clone https://github.com/roppikevo/nova-server.git && cd nova-server && bash install.sh
```
Then:
1. Answer the questions: `y` = yes, Enter = no. For the base system say yes to the packages, Basalt, the model (25.5 GB) and Open WebUI. If CUDA is missing, the installer asks for the link to the runfile from [NVIDIA](https://developer.nvidia.com/cuda-downloads). If it installed the NVIDIA driver, reboot and run `cd nova-server && bash install.sh` again.
2. Open `http://SERVER-IP:8080` and create the **first account** (main administrator).
3. When the page has reloaded by itself, run `bash dokonci.sh` in the `nova-server` folder.
4. Reload the page (Ctrl+F5), choose the model **Qwen4 - server** and write "create project my-project".

### Windows 11 (WSL2, untested)
In PowerShell **run as administrator**:
```powershell
iwr https://raw.githubusercontent.com/roppikevo/nova-server/main/install-windows.ps1 -OutFile install-windows.ps1
powershell -ExecutionPolicy Bypass -File .\install-windows.ps1
```
Then continue with [step 2 of the Windows guide](INSTALL-WINDOWS.md#2-install-inside-ubuntu).

### Mac and iOS: not supported
There is no version for macOS (iMac, MacBook, Mac mini) or for iPhone and iPad, and none is planned. This project is built for Linux and NVIDIA RTX 40 cards. Apple has its own system, so Mac users and developers need to handle their own port; we cannot provide support for it. The [licence](LICENSE) allows noncommercial modifications.

You can still open an already installed server from an Apple device in a web browser on your home network.

**Full guides:** [Linux](INSTALL.md) · [Windows](INSTALL-WINDOWS.md). The installer has not been tried on a clean machine yet.

## What it is
A complete home AI server: a chat web page, a language model on your own GPU, and tools that let the model actually work on your projects. It does not only answer with text. It creates a file, runs it, reads the error and fixes it. It combines Open WebUI, the Basalt-RTX40 engine and Qwen4-35B-A3B with its own control panel, tools and installer.

## What it is for
- programming and managing your own projects
- administering a home server from a terminal right in the web page
- working with files you do not want to send to a third-party service
- a shared AI server for a family or a small team

## Benefits
- **Privacy:** chats and files stay on your server. Only what you use yourself goes out: web search, an external AI service, or a command with network turned on.
- **No monthly fees:** the local model costs nothing to use; you pay for electricity and hardware.
- **Ordinary hardware:** a 35 billion parameter model on an 8 GB card.
- **It does, not just advises:** it works with files and commands, and changes can be undone.
- **You stay in control:** you see the model's commands in the terminal and you decide whether they get network access.
- **Multiple users:** everyone has their own account and projects; the administrator manages the whole system.
- **Fewer made-up results:** a detector warns when the model claims a success that did not happen. It does not catch everything.
- **Learns from experience:** it proposes lessons from its own mistakes (model weights do not change).
- **Extensible:** add more models, video, the Hermes agent and firmware analysis when you want them.

## What not to expect
- This is a compressed model on a small card: large cloud services are better at hard tasks.
- One card serves one request at a time, so several people will wait for each other.
- You need Linux (or WSL2), an RTX 40 card and some patience during installation.

## On your local network and without internet
After installation the model, chat, file work and terminal all run on your computer, and other devices connect over your home network. Internet is needed for installation, web search, updates and external AI services. **Running with the internet fully disconnected has not been tested yet.**

## Status
The system runs daily on the author's server (RTX 4060 8 GB, 30 GB RAM, Ubuntu 26.04). **The installer is new and has not been tried on a clean machine yet.** If you hit a problem, please open an Issue.

## What you get
- chat through Open WebUI, the model can also see images
- the **Qwen4 - server** model: projects, reading and editing files, sandboxed commands, undo, web search
- a terminal above the message box for administration (the model's commands and your own)
- accounts: a main administrator and further users with their own projects
- model switching, external AI over API, learning from experience
- an installer for Linux and a setup script for Windows (WSL2)

## Hardware and software
| | Tested on | Required |
|---|---|---|
| GPU | RTX 4060 8 GB, driver 595.112 | NVIDIA RTX 40 (Ada), 8 GB |
| RAM | 30 GB | 32 GB recommended |
| Disk | | 60 GB for the base system, about 220 GB for everything |
| OS | Ubuntu 26.04 | Linux x86_64 with apt and systemd, or Windows 11 with WSL2 |
| Software | CUDA 13.5, Open WebUI 0.14.3 (Python 3.11) | CUDA Toolkit 13, GCC 13+, CMake 3.30+, uv |

Model context: 65,536 tokens. Launch parameters are in `config.example.env`.

## What gets installed
**Base:** Open WebUI, the panel with terminal, tools, learning and the Qwen4 model (Basalt). The installer asks before the model and other large steps.

**Add-ons (more models, video, Hermes, REA):** nothing is added by itself. Each one asks first, Enter = no. Add them later by running `bash install.sh` again.

## Parts and sizes
| Part | Source | Size |
|---|---|---|
| Basalt-RTX40 + Qwen4-35B-A3B | GitHub, Hugging Face | 25.5 GB |
| llama.cpp + 7 models + Qwen4 GGUF | GitHub, Hugging Face (`komponenty/modely.txt`) | 5–31 GB per model, about 110 GB total |
| Wan 2.2 video (ComfyUI) | GitHub, Hugging Face, PyTorch | about 49 GB |
| Hermes agent | NousResearch/hermes-agent | |
| REA, Ghidra, firmware unpacking | psyb0t, morluto, NSA, onekey-sec | about 3 GB |
| Open WebUI 0.14.3 | PyPI | |

If something cannot be downloaded or its checksum differs, the installer **asks you for a link** (Enter = skip). It always asks for one when CUDA is missing. You can also add your own `.gguf` model from a link.

## Installation
Linux: [INSTALL.md](INSTALL.md). Windows (WSL2, untested): [INSTALL-WINDOWS.md](INSTALL-WINDOWS.md).
```bash
git clone https://github.com/roppikevo/nova-server.git
cd nova-server
bash install.sh --dry-run   # shows what it would do, changes nothing
bash install.sh
# create the first account (main administrator) in the browser, then:
bash dokonci.sh
```
The installer asks for confirmation before downloading Basalt, the model and Open WebUI, and before creating the model that has tools.

## Security, read before enabling
- **The administrator has a full shell** in the terminal, as the user the services run under. Keep the administrator account to yourself.
- The model has its **safety restrictions removed** and has tools for files and commands.
- Do not expose the server to the internet. Use your home network or a VPN (it runs without HTTPS).
- Sign-up (`NOVA_SIGNUP`) and network access for regular accounts (`NOVA_USERS_NETWORK`) are off by default.

## What the package does not contain
No keys (new ones are generated), accounts, chats, projects or data. No model weights or third-party software either; they are downloaded during installation.

## What is verified and what is not
Verified while building the package (without a GPU):
- script syntax and the installer's dry run
- with Open WebUI 0.14.3: first administrator, connecting the tools and the `Qwen4 - server` model, accounts
- status and tool services, creating a project, writing a file, running a sandboxed command

**Not verified:** a real installation on a clean machine, building Basalt and llama.cpp, downloading and running the models, video, Hermes, REA with Ghidra, start after reboot.
Compared with the original server, a small local change in Hermes (background context compression turned off) and the disabled "AI Model Switcher" function are not included.

## Known limitations
- Code comments are still in Slovak; everything you see on screen is in English.
- The English panel was checked in a test browser with simulated data, not yet on a live installation.
- The plain `Qwen4-35B-A3B` model does not get the tools by itself; use `Qwen4 - server`.
- A new account starts without a project: tell the model "create project my-project".
- Models you skip during installation do not appear in the switcher.

## Licence
This repository: **PolyForm Noncommercial 1.0.0** (file `LICENSE`). Anyone may try, study, modify and share it for noncommercial purposes; commercial use needs the author's written permission first (contact via a GitHub issue).

Third-party parts keep their own licences: Basalt-RTX40 (MIT), llama.cpp (MIT), Open WebUI (its own licence), ComfyUI (GPL-3.0), Hermes (MIT), Ghidra (Apache-2.0), and models according to their model cards.
