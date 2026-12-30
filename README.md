# Infrastructure Tools

A collection of ready-to-use tools for infrastructure and CI/CD work, following DevOps practices.

## Tools

| Tool | What it does |
|---|---|
| [Environment setup](devops-env/README.md) (`devops-env/`) | Prepares an Ubuntu or WSL machine with the DevOps tools in one command |

Environment setup is the first tool here; more will follow.

## Start here

On a new machine, follow the [environment setup quick start](devops-env/README.md#quick-start).

## Adding a tool

- Give it its own folder, so it works without the others.
- Include a `README.md` that says what it does and how to run it.
- Include tests, run with `bash <folder>/tests/run.sh`.
- Keep it simple, pin versions and never commit secrets.
- Add it to the table above.
- Open a pull request: `main` does not accept direct pushes.
