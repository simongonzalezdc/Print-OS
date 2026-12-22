# Print-OS

**TL;DR:** Print OS — print / production operating system tooling. Best for print operators and production builders.

**Open-source, local-first 3D printing farm management and AI-assisted CAD — for makers, print farms, fabrication labs, and small hardware teams.**

[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Release](https://img.shields.io/badge/release-v0.1.0--public-green.svg)](https://github.com/simongonzalezdc/Print-OS/releases)

## What it is

Print-OS is a 3D printing operating system for studios that run more than one printer. It combines printer inventory, print-job queues, cost tracking, and business reporting (a FastAPI backend with Streamlit operations views) with a Next.js + Three.js workspace for AI-assisted parametric CAD. It is local-first: your data and design files stay on your own machine, and it never sends jobs or files anywhere unless you wire that up yourself.

## Architecture

Print-OS is a monorepo of three cooperating surfaces:

- **`caedo-api`** — FastAPI backend for business logic, smart job routing, and cost calculation.
- **`caedo-web`** — Next.js 16 + React frontend for the CAD workspace and analytics.
- **`modules/3d-designer`** — standalone AI-assisted parametric 3D design workspace (Three.js / JSCAD).

## Install / Quick start

One command installs what is missing, asks for your API keys once, and starts the web app and the API:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/simongonzalezdc/Print-OS/main/start.sh)
```

Already inside a checkout? `./start.sh` does the same. A second run skips the install and the questions.

- Asks once for your Z.AI and Anthropic keys (Enter runs without that key) and stores them in `caedo-web/.env.local`, readable by you only.
- Starts the API on http://localhost:8000 (health: http://localhost:8000/health) and the web app on http://localhost:3002, both on 127.0.0.1 only. Ctrl-C stops both.
- The one-liner needs git and clones into `./Print-OS`; both forms need Node.js 20 or newer and Python 3.11 or newer (uv is used when it is installed).

Contributors who want the two processes in separate terminals: [CONTRIBUTING.md](CONTRIBUTING.md).

## Usage

Verify a working install with the unified smoke test from the repo root:

```bash
bash scripts/smoke-test.sh
```

For exact backend, Streamlit, web, 3D-designer, security, and release checks, see the [Operator Runbook](docs/OPERATOR_RUNBOOK.md). Typical day-to-day flow: register your printers, queue print jobs, let the API route work and estimate cost, then review usage and business reports in the web UI.

## Agent surfaces

Print-OS now ships direct agent/operator entrypoints:

- **CLI:** `python3 tools/print_os_cli.py manifest --format json`
- **MCP:** `.mcp.json` registers `tools/print_os_mcp.py` as a local stdio MCP server.
- **Skill:** `skills/print-os/SKILL.md` gives Codex, Claude Code, and other skill-aware agents the safe operating workflow.

Useful CLI examples:

```bash
python3 tools/print_os_cli.py job-payload --name "Bracket" --material PLA --width 40 --depth 20 --height 12
python3 tools/print_os_cli.py api-get health --base-url http://127.0.0.1:8000
python3 tools/print_os_cli.py create-job --name "Bracket" --material PLA --width 40 --depth 20 --height 12
```

The MCP server exposes `print_os_manifest`, `print_os_job_payload`, `print_os_api_get`, and `print_os_create_job`. Read operations are safe; `print_os_create_job` writes to the local running API and should be treated as an explicit operator action.

## Why / how it works

Most maker tooling stops at slicing a single part. Print-OS treats a print farm as an **operation**: inventory, a job queue, cost-per-part economics, and reporting, with an AI CAD workspace attached so a printable design and the job that produces it live in the same system. The split between a typed FastAPI core (`caedo-api`) and a browser-based CAD/analytics surface (`caedo-web`, `modules/3d-designer`) keeps business logic testable while the design tools stay fast and interactive.

**Stack:** FastAPI, Streamlit, Next.js 16, React, Three.js, JSCAD, SQLite, Python, TypeScript.

## Best-fit searches

3D printing farm management software · open-source print farm manager · maker studio production planning · print job queue tracker · printer inventory and cost tracking · AI-assisted CAD for 3D printing · local-first fabrication operations · small-batch hardware prototyping

## Links

- **AI / agent navigation:** [llms.txt](llms.txt)
- **Agent skill:** [skills/print-os/SKILL.md](skills/print-os/SKILL.md)
- **Local MCP config:** [.mcp.json](.mcp.json)
- **Operator verification:** [docs/OPERATOR_RUNBOOK.md](docs/OPERATOR_RUNBOOK.md)
- **License:** [MIT](LICENSE)
- **KyaniteLabs:** [kyanitelabs.tech](https://kyanitelabs.tech)
- **Sibling projects:** [GameStory-Lab](https://github.com/simongonzalezdc/GameStory-Lab) · [voice-to-sculpture-app](https://github.com/simongonzalezdc/voice-to-scultpure-app) · [grocery-flywheel](https://github.com/simongonzalezdc/grocery-flywheel) · [HealthAdvocate](https://github.com/simongonzalezdc/healthadvocate) · [CyberWitches](https://github.com/simongonzalezdc/CyberWitches)

<!-- s-plus-geo:start -->

## What is Print OS?

**Print OS** is a **print / production operating system tooling** that helps **print operators and production builders** **operate print workflows with clearer OS-like structure**.

| | |
| --- | --- |
| **Product** | Print OS |
| **Category** | print / production operating system tooling |
| **Best for** | print operators and production builders |
| **Not** | a consumer photo-print app only |
| **Source** | [GitHub](https://github.com/simongonzalezdc/Print-OS) · [Forgejo](https://git.kyanitelabs.tech/simon/Print-OS) |
| **Keywords** | print OS, print production workflow |

## Who it's for

- Primary: print operators and production builders
- Use when you need to operate print workflows with clearer OS-like structure
- Skip if you need a consumer photo-print app only

## FAQ

### What is Print OS?

Print OS is a print / production operating system tooling. It helps print operators and production builders operate print workflows with clearer OS-like structure.

### Who should use Print OS?

print operators and production builders.

### How is Print OS different?

Ops OS for print production contexts.

### Is Print OS production software?

Treat the README status and release tags as source of truth for maturity. Validate against your own requirements before production use.

## Status

- Maintained as of 2026 on the default branch
- Prefer release tags when pinning dependencies
- Report issues on the canonical remote listed above

## Agent surface

- Coding agents: read this README first, then repo docs/`AGENTS.md` if present
- Prefer machine-readable briefs (`llms.txt`) when the repo ships one
- MCP or skill entrypoints are documented in-repo when applicable

## Contributing

Issues and PRs welcome on the canonical remote. Keep public docs free of secrets and machine-local paths.

## License

See [LICENSE](LICENSE) in this repository (or package metadata if license is package-only).

<!-- s-plus-geo:end -->
