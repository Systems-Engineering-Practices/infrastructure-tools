# Infrastructure Tools

Scripts and tools for infrastructure and CI/CD work, following DevOps practices. Each one lives in its own folder.

| Folder | What it does |
|---|---|
| [`devops-env/`](devops-env/README.md) | Installs the DevOps tools on Ubuntu or WSL |

Environment setup is the first one here. More will follow.

## Getting started

On a new machine, run this in Ubuntu:

```bash
git clone https://github.com/Systems-Engineering-Practices/infrastructure-tools.git
cd infrastructure-tools
bash devops-env/tools.sh install
```

If you don't have Ubuntu yet, or something goes wrong, the [setup guide](devops-env/README.md) covers both.

## Adding a tool

Put it in its own folder so it works without the others. Give it a `README.md` that says what it does and how to run it, and tests you can run with `bash <folder>/tests/run.sh`. Keep it simple, pin versions and never commit secrets.

Then add it to the table above and open a pull request, because `main` doesn't accept direct pushes.
