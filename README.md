<div align="center">

# 🛠️ Infrastructure Tools

**Ready-to-use tools for infrastructure and CI/CD work, following DevOps practices.**

![Platform](https://img.shields.io/badge/platform-Ubuntu%20%7C%20WSL-E95420?logo=ubuntu&logoColor=white)
![Shell](https://img.shields.io/badge/shell-Bash-4EAA25?logo=gnubash&logoColor=white)

[Tools](#-tools) · [Start here](#-start-here) · [Add a tool](#-add-a-tool)

</div>

---

## 📦 Tools

| Tool | Folder | What it does |
|---|---|---|
| 🧰 **[Environment setup](devops-env/README.md)** | `devops-env/` | Turns a fresh Ubuntu or WSL machine into a DevOps workstation with one command |

> [!NOTE]
> Environment setup is the first tool here. More will follow.

## 🚀 Start here

New machine? Three commands and you are ready:

```bash
git clone https://github.com/Systems-Engineering-Practices/infrastructure-tools.git
cd infrastructure-tools
bash devops-env/tools.sh install
```

No Ubuntu yet, or something went wrong? See the [full guide](devops-env/README.md).

## 🤝 Add a tool

1. 📁 Give it its own folder, so it works without the others.
2. 📝 Include a `README.md` that says what it does and how to run it.
3. ✅ Include tests, run with `bash <folder>/tests/run.sh`.
4. 🔒 Keep it simple, pin versions and never commit secrets.
5. 🗂️ Add it to the [tools table](#-tools).
6. 🔀 Open a pull request: `main` does not accept direct pushes.
