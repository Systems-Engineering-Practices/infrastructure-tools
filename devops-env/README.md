# DevOps environment setup

`tools.sh` installs what you need for DevOps work on Ubuntu, including Ubuntu under Windows (WSL): Docker, a local Kubernetes cluster, OpenTofu, Terragrunt, the GitLab CLI and the CodeMie CLI.

You can run it as often as you like. It only installs what is missing or out of date.

## Quick start

If you're on Windows and don't have Ubuntu yet, install it from PowerShell:

```powershell
wsl --install -d Ubuntu-24.04
```

Then, in Ubuntu, download this repository:

```bash
sudo apt-get update && sudo apt-get install -y git
git clone https://github.com/Systems-Engineering-Practices/infrastructure-tools.git
cd infrastructure-tools
```

Run the setup as your normal user, not with `sudo`. It asks for your password when it needs it.

```bash
bash devops-env/tools.sh install
```

When it finishes, close the terminal, open a new one and sign in:

```bash
codemie setup                                 # CodeMie
glab auth login --hostname gitlab.com         # GitLab; use your own server's name if you have one
```

## Commands

| To | Run |
|---|---|
| See what's installed or missing, without changing anything | `bash devops-env/tools.sh` |
| Install or update everything | `bash devops-env/tools.sh install` |
| Get Claude Code and Codex too | `bash devops-env/tools.sh install claude codex` |
| Work with a cloud instead of a local cluster | `bash devops-env/tools.sh install aws` (or `azure`, `gcp`) |

Each line of output starts with a status:

| Status | Meaning |
|---|---|
| `ok` | Ready |
| `missing` | Not installed, or older than needed. `install` fixes it |
| `install` | Being installed now |
| `manual` | You need to do this step yourself. The line says how |
| `info` | A tip |

## What gets installed

| Tool | What it's for |
|---|---|
| git, curl, CA certificates | Basics |
| Docker | Building and running containers |
| k3s | A small local Kubernetes cluster, only if you don't have one running |
| `kubectl`, Kustomize, Helm | Deploying to Kubernetes |
| OpenTofu, Terragrunt | Infrastructure as code |
| GitLab CLI (`glab`) | Working with GitLab from the terminal |
| Node.js | Needed by CodeMie, Claude Code and Codex |
| CodeMie CLI | AI coding assistant |
| Claude Code, Codex | AI coding agents, only if you ask for them |

Command-line tools go into `~/.local` in your home folder. Docker, system packages and k3s are installed for the whole system, which is why the script needs `sudo`.

The AWS, Azure and Google Cloud CLIs aren't installed. If you name a cloud, the script checks for its CLI and gives you the official link.

## If something goes wrong

| You see | What to do |
|---|---|
| `run as your own user, not with sudo` | Run the command again without `sudo` |
| `docker daemon: enable systemd` | Add the lines `[boot]` and `systemd=true` to `/etc/wsl.conf`, run `wsl --shutdown` in PowerShell, open Ubuntu and run `install` again |
| Docker says `permission denied` | Close the terminal and open a new one |
| `command not found` for a tool you just installed | Open a new terminal |
| `cluster not reachable` | Check `systemctl status k3s`. If you set `KUBECONFIG`, check that it points to the right file |
| `checksum mismatch` | The download was damaged. Run it again, and if it happens again, don't use the file |

## Good to know

- Anyone in the `docker` group effectively has administrator (root) rights on the machine.
- Versions are fixed at the top of [`tools.sh`](tools.sh). To upgrade, change the number and run `install`.
- If you already have a newer version, it stays. Claude Code is the exception when it's out of date: it updates itself to its latest release.
- k3s comes from its official installer. Its access file is copied to `~/.kube/config` if you don't have one.
- The script ignores Windows programs that WSL adds to `PATH`, so only Linux tools count.

## For maintainers

```bash
bash devops-env/tests/run.sh                  # quick checks
INSTALL_TEST=1 bash devops-env/tests/run.sh   # also installs into a fresh Ubuntu container (needs Docker)
```

The test container has no systemd, so the tests don't cover starting Docker, adding you to the `docker` group or installing k3s.
