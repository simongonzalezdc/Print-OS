# Contributing to simongonzalezdc/Print-OS

<!-- EMPOWER_ORCHESTRATOR:START -->
## Agent-law contribution rule

This repository follows the Empower Orchestrator law in `docs/agent-law/empower-orchestrator.md`.

If a change exposes a repeated task or repeated agent failure, contributors and agents should either ship the smallest durable prevention artifact or explain why this PR is intentionally one-off.

Automation and durable system changes require the scale/severity/reversibility/predictability blast-radius check before dispatch.
<!-- EMPOWER_ORCHESTRATOR:END -->

## Running the two processes by hand

`./start.sh` (see the root README) is the supported start. To run the API and the web app in separate terminals instead:

1. Keys live in `caedo-web/.env.local` (written by `./start.sh`, mode 0600) as `ZAI_API_KEY` and `ANTHROPIC_API_KEY` lines, and Next.js reads that file. The API reads no file: it reads its environment, so export `ZAI_API_KEY` in its terminal first. Nothing loads a root `.env`.
2. API terminal:

   ```bash
   cd caedo-api
   uv venv --python 3.14 .venv && uv pip install --python .venv/bin/python -r requirements.txt
   PYTHONPATH=. .venv/bin/python -m uvicorn api.main:app --host 127.0.0.1 --port 8000
   ```

3. Web app terminal (port 3002 is the one the smoke test checks):

   ```bash
   cd caedo-web
   npm install
   SKIP_OLLAMA_BOOT=true npm run dev -- --hostname 127.0.0.1 --port 3002
   ```

The one-liner in the README makes a shallow clone; `git fetch --unshallow` gives it history.
