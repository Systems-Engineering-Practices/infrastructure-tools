<div align="center">

# 🧰 DevOps Environment Setup

**One script that turns a fresh Ubuntu or Windows WSL into a ready DevOps workstation.**

🐳 Docker · ☸️ Kubernetes · 🏗️ OpenTofu · 🦊 GitLab CLI · 🤖 CodeMie

[Quick start](#-quick-start) · [Commands](#-commands) · [What you get](#-what-gets-installed) · [Troubleshooting](#-if-something-goes-wrong)

</div>

---

> [!TIP]
> It is safe to run again and again: it only installs what is missing or old.

## 🚀 Quick start

### 1️⃣ Install Ubuntu (Windows only)

Skip this if you already have Ubuntu. In PowerShell:

```powershell
wsl --install -d Ubuntu-24.04
```

### 2️⃣ Download this repository (in Ubuntu)

```bash
sudo apt-get update && sudo apt-get install -y git
git clone https://github.com/Systems-Engineering-Practices/infrastructure-tools.git
cd infrastructure-tools
```

### 3️⃣ Run the setup

Run it as your normal user, not with `sudo`. It asks for your password when needed.

```bash
bash devops-env/tools.sh install
```

### 4️⃣ Sign in

Close the terminal, open a new one, then:

```bash
codemie setup                                 # CodeMie
glab auth login --hostname gitlab.com         # GitLab; use your own server's name if you have one
```

## 🎮 Commands

| I want to | Command |
|---|---|
| See what is installed or missing (changes nothing) | `bash devops-env/tools.sh` |
| Install or update everything | `bash devops-env/tools.sh install` |
| Also get Claude Code and Codex | `bash devops-env/tools.sh install claude codex` |
| Work with a cloud instead of a local cluster | `bash devops-env/tools.sh install aws` (or `azure`, `gcp`) |

Each line of the output starts with a status:

| Status | Meaning |
|---|---|
| ✅ `ok` | Ready |
| ⚠️ `missing` | Not installed, or older than needed; `install` fixes it |
| ⬇️ `install` | Being installed now |
| ✋ `manual` | You need to do this step; the line says how |
| ℹ️ `info` | A tip |

## 📦 What gets installed

| Tool | What it is for |
|---|---|
| git, curl, CA certificates | Basics |
| Docker | Building and running containers |
| k3s | A small local Kubernetes cluster, only if you have none |
| `kubectl`, Kustomize, Helm | Deploying to Kubernetes |
| OpenTofu, Terragrunt | Infrastructure as code |
| GitLab CLI (`glab`) | Working with GitLab from the terminal |
| Node.js | Needed by CodeMie, Claude Code and Codex |
| CodeMie CLI | AI coding assistant |
| Claude Code, Codex | Optional AI coding agents |

The AWS, Azure and Google Cloud CLIs are not installed. The script checks for them and gives you the official link.

Command-line tools go into `~/.local` in your home folder. Docker, system packages and k3s are installed system-wide, which is why `sudo` is needed.

## 🩺 If something goes wrong

| You see | What to do |
|---|---|
| `run as your own user, not with sudo` | Run the command again without `sudo` |
| `docker daemon: enable systemd` | Add the lines `[boot]` and `systemd=true` to `/etc/wsl.conf`, run `wsl --shutdown` in PowerShell, open Ubuntu and run `install` again |
| Docker says `permission denied` | Close the terminal and open a new one |
| `command not found` for a tool just installed | Open a new terminal |
| `cluster not reachable` | Check `systemctl status k3s`; if you set `KUBECONFIG`, check that it points to the right file |
| `checksum mismatch` | The download was damaged. Run again; if it repeats, do not use the file |

## 💡 Good to know

> [!IMPORTANT]
> Members of the `docker` group effectively have administrator (root) rights on the machine.

- Versions are fixed at the top of [`tools.sh`](tools.sh). To upgrade, change the number and run `install`.
- A newer version you already have is kept. The exception is Claude Code: if outdated, it updates itself to its latest release.
- k3s is installed with its official installer, and its access file is copied to `~/.kube/config` if you do not have one.
- Windows programs that WSL adds to `PATH` are ignored, so only Linux tools count.

## 🔧 For maintainers

```bash
bash devops-env/tests/run.sh                  # quick checks
INSTALL_TEST=1 bash devops-env/tests/run.sh   # also installs into a fresh Ubuntu container (needs Docker)
```

The test container has no systemd, so starting Docker, adding you to the `docker` group and installing k3s are not covered by the tests.
