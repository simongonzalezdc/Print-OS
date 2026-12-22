#!/usr/bin/env bash
# Print-OS start command: brings the API (caedo-api) and the web app (caedo-web) up
# and asks for the API keys once.
#
#   ./start.sh                                   from inside a checkout
#   bash <(curl -fsSL https://raw.githubusercontent.com/simongonzalezdc/Print-OS/main/start.sh)
#                                                from anywhere: clones Print-OS and runs there
#
# First run: creates caedo-api/.venv and installs requirements.txt, installs the web
# app's npm packages, asks for the keys the apps read (one line each, Enter = run
# without) and stores them in caedo-web/.env.local (mode 0600). Every run starts
# both processes and prints their URLs. Ctrl-C stops both. Nothing here is printed
# to stdout except the prompts' labels; keys are never echoed.
set -euo pipefail

REPO_URL="https://github.com/simongonzalezdc/Print-OS.git"

log() { printf '%s\n' "$*"; }
die() { printf 'start.sh: %s\n' "$*" >&2; exit 1; }

usage() {
  cat <<'EOF'
Print-OS start command

  ./start.sh                start the API and the web app (the first run also installs
                            and asks for the keys once)
  bash <(curl -fsSL https://raw.githubusercontent.com/simongonzalezdc/Print-OS/main/start.sh)
                            from anywhere: clone Print-OS into ./Print-OS, then start

Options
  --ref <branch|tag|commit>  what the fetched form clones (default: main)
  --reconfigure              ask for the keys again; Enter keeps a stored key
  --help                     this text

Environment
  PORT=3002  BACKEND_PORT=8000  HOST=127.0.0.1   ports and bind address
  PRINT_OS_DIR                               where the fetched form clones (default: ./Print-OS)
EOF
}

REF=main
RECONFIGURE=0
while [ $# -gt 0 ]; do
  case "$1" in
    --ref) [ $# -ge 2 ] || die "--ref needs a value"; REF="$2"; shift 2 ;;
    --ref=*) REF="${1#--ref=}"; shift ;;
    --reconfigure) RECONFIGURE=1; shift ;;
    -h|--help) usage; exit 0 ;;
    *) die "unknown option '$1' (--help lists them)" ;;
  esac
done

# Where is the checkout? Inside one, this script sits next to caedo-api/ and
# caedo-web/. Fetched with bash <(curl ...), it does not, so clone one and run
# the clone's own start.sh.
ROOT=""
if [ -n "${BASH_SOURCE[0]:-}" ]; then
  ROOT="$(cd -- "$(dirname -- "$BASH_SOURCE[0]")" 2>/dev/null && pwd -P)" || ROOT=""
fi
if [ -z "$ROOT" ] || [ ! -d "$ROOT/caedo-api" ] || [ ! -d "$ROOT/caedo-web" ]; then
  command -v git >/dev/null 2>&1 || die "git is required to fetch Print-OS (https://git-scm.com/downloads)"
  DEST="${PRINT_OS_DIR:-$PWD/Print-OS}"
  if [ -f "$DEST/start.sh" ] && [ -d "$DEST/caedo-api" ]; then
    exec bash "$DEST/start.sh" "$@"
  fi
  if [ -e "$DEST" ]; then
    die "$DEST exists but is not a Print-OS checkout. Run ./start.sh from inside a checkout, or point PRINT_OS_DIR at a new directory."
  fi
  log "No checkout next to this script: cloning Print-OS ($REF) into $DEST"
  mkdir -p "$DEST"
  git -C "$DEST" init -q
  git -C "$DEST" remote add origin "$REPO_URL"
  git -C "$DEST" fetch -q --depth 1 origin "$REF" || die "could not fetch '$REF' from $REPO_URL"
  git -C "$DEST" checkout -q --detach FETCH_HEAD
  [ -f "$DEST/start.sh" ] || die "'$REF' has no start.sh; nothing to run"
  exec bash "$DEST/start.sh" "$@"
fi

API="$ROOT/caedo-api"
WEB="$ROOT/caedo-web"
ENV_LOCAL="$WEB/.env.local"
PORT="${PORT:-3002}"
BACKEND_PORT="${BACKEND_PORT:-8000}"
HOST="${HOST:-127.0.0.1}"
WEB_URL="http://localhost:$PORT"
API_URL="http://localhost:$BACKEND_PORT"

# --- prerequisites -----------------------------------------------------------
command -v node >/dev/null 2>&1 || die "Node.js 20 or newer is required (https://nodejs.org)"
command -v npm >/dev/null 2>&1 || die "npm is required (it ships with Node.js)"
NODE_MAJOR="$(node -p 'process.versions.node.split(".")[0]')"
case "$NODE_MAJOR" in ''|*[!0-9]*) die "could not read the Node.js version" ;; esac
[ "$NODE_MAJOR" -ge 20 ] || die "Node.js 20 or newer is required; found $(node --version)"
[ "$PORT" = "$BACKEND_PORT" ] && die "PORT and BACKEND_PORT are both $PORT; they must differ"

# --- API: a virtualenv with requirements.txt --------------------------------
if [ ! -x "$API/.venv/bin/python" ]; then
  log "Creating caedo-api/.venv (first run only)"
  if command -v uv >/dev/null 2>&1; then
    uv venv -q --python 3.14 "$API/.venv"
  else
    python3 -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)' 2>/dev/null \
      || die "Python 3.11 or newer is required (pandas 3 needs it); found $(python3 --version 2>&1). Install uv (https://docs.astral.sh/uv/) or a newer Python."
    python3 -m venv "$API/.venv" \
      || die "python3 could not create a virtualenv here (on Debian/Ubuntu: sudo apt install python3-venv), or install uv (https://docs.astral.sh/uv/)."
  fi
fi
log "Installing the API's Python packages (about a minute the first time, instant after)"
if command -v uv >/dev/null 2>&1; then
  uv pip install -q --python "$API/.venv/bin/python" -r "$API/requirements.txt"
else
  "$API/.venv/bin/python" -m pip --version >/dev/null 2>&1 || "$API/.venv/bin/python" -m ensurepip --upgrade >/dev/null
  "$API/.venv/bin/python" -m pip install -q -r "$API/requirements.txt"
fi

# --- web app: node_modules ---------------------------------------------------
# A stamp of package.json + package-lock.json inside node_modules says "installed for
# exactly these". It is written after the install, from the files as npm leaves them
# (npm install rewrites an out-of-step lock), so a second run matches and skips.
if [ ! -x "$WEB/node_modules/.bin/next" ] || [ "$(cat "$WEB/node_modules/.print-os-install" 2>/dev/null)" != "$(cat "$WEB/package.json" "$WEB/package-lock.json" | cksum)" ]; then
  log "Installing the web app's npm packages (first run only)"
  if ! (cd "$WEB" && npm ci --no-audit --no-fund --loglevel=error 2>/dev/null); then
    log "  package-lock.json is out of step with package.json (npm ci refused); using npm install instead"
    (cd "$WEB" && npm install --no-audit --no-fund --loglevel=error)
  fi
  cat "$WEB/package.json" "$WEB/package-lock.json" | cksum > "$WEB/node_modules/.print-os-install"
fi

# --- keys: asked once, stored in caedo-web/.env.local (0600), never printed --
# Names are the ones the apps read: lib/ai/provider.ts (caedo-web) and
# caedoapi/ai/client.py (caedo-api, which reads its environment, not a file).
umask 077
stored() {
  local v
  [ -f "$ENV_LOCAL" ] || return 0
  v="$(tr -d '\r' < "$ENV_LOCAL" | sed -n "s/^$1=//p" | head -n 1)"
  v="${v%\"}"; v="${v#\"}"; v="${v%\'}"; v="${v#\'}"
  printf '%s' "$v"
}
ANSWER=""
ask_key() {   # ask_key NAME "label"
  local have
  have="$(stored "$1")"
  if [ -n "$have" ] && [ "$RECONFIGURE" = 0 ]; then log "  $1: already stored"; return; fi
  if [ ! -t 0 ]; then die "no terminal to ask for $1 on. Run ./start.sh in a terminal, or put a $1 line in $ENV_LOCAL yourself."; fi
  if [ -n "$have" ]; then
    printf '  %s [%s; Enter keeps the stored one]: ' "$2" "$1"
  else
    printf '  %s [%s; Enter runs without it]: ' "$2" "$1"
  fi
  IFS= read -r -s ANSWER; printf '\n'
  case "$ANSWER" in
    '') return ;;
    *[!A-Za-z0-9._~+/=-]*) die "that does not look like a $1 (letters, digits and . _ ~ + / = - only); nothing was stored" ;;
  esac
}
drop_key() {   # drop_key NAME: remove NAME's line from the env file
  [ -f "$ENV_LOCAL" ] || return 0
  { grep -v "^$1=" "$ENV_LOCAL" || true; } > "$ENV_LOCAL.tmp"
  mv -f "$ENV_LOCAL.tmp" "$ENV_LOCAL"
}
put_key() {    # put_key NAME VALUE
  drop_key "$1"
  [ -n "$2" ] || return 0
  printf '%s=%s\n' "$1" "$2" >> "$ENV_LOCAL"
}

ZAI="$(stored ZAI_API_KEY)"
ANTHROPIC="$(stored ANTHROPIC_API_KEY)"
if [ "$RECONFIGURE" = 1 ] || [ -z "$ZAI$ANTHROPIC" ] || [ ! -f "$ENV_LOCAL" ]; then
  log ""
  log "Print-OS reads up to two API keys. Each is asked once and stored in caedo-web/.env.local,"
  log "readable by you only. Enter runs without that key."
  ask_key ZAI_API_KEY "Z.AI API key (the AI features)"
  [ -n "$ANSWER" ] && ZAI="$ANSWER"
  ask_key ANTHROPIC_API_KEY "Anthropic API key (optional; Claude for image requests)"
  [ -n "$ANSWER" ] && ANTHROPIC="$ANSWER"
  if [ ! -f "$ENV_LOCAL" ]; then
    printf '%s\n' "# Written by start.sh: keys are asked once; ./start.sh --reconfigure asks again." > "$ENV_LOCAL"
  fi
  put_key ZAI_API_KEY "$ZAI"
  put_key ANTHROPIC_API_KEY "$ANTHROPIC"
  chmod 600 "$ENV_LOCAL"
else
  log "Keys: reusing the ones stored in caedo-web/.env.local (./start.sh --reconfigure asks again)."
fi
umask 022

# --- ports -------------------------------------------------------------------
port_in_use() { (exec 3<>"/dev/tcp/$1/$2") 2>/dev/null; }
for p in "$PORT" "$BACKEND_PORT"; do
  if port_in_use 127.0.0.1 "$p"; then
    die "port $p is already in use. Stop whatever listens on it, or start with PORT=<other> BACKEND_PORT=<other>."
  fi
done
if ! grep -q "http://localhost:$PORT\"" "$API/api/main.py"; then
  log "Note: port $PORT is not in the API's CORS list (caedo-api/api/main.py); the browser may block calls from the web app."
fi

# --- what each process reads -------------------------------------------------
export_var() { printf -v "$1" '%s' "$2"; export "$1"; }
export_var ZAI_API_KEY "$ZAI"                           # caedoapi/ai/client.py
export_var NEXT_PUBLIC_API_URL "$API_URL"               # components and hooks in caedo-web
export_var NEXT_PUBLIC_BACKEND_WS_URL "ws://localhost:$BACKEND_PORT"
export_var BACKEND_API_URL "$API_URL"                  # app/api/v1/ai/*/route.ts
export_var PRINTFARM_API_URL "$API_URL"                # app/api/v1/printfarm/[...path]/route.ts

# --- start both, each in its own process group so a stop reaches the whole tree
API_PID=""
WEB_PID=""
cleanup() {
  set +e
  trap - INT TERM EXIT
  for pg in "$API_PID" "$WEB_PID"; do [ -n "$pg" ] && kill -TERM -- "-$pg" 2>/dev/null; done
  for pg in "$API_PID" "$WEB_PID"; do [ -n "$pg" ] && wait "$pg" 2>/dev/null; done
  [ -n "$API_PID$WEB_PID" ] && printf '\nStopped: the API and the web app are down.\n'
}
trap cleanup EXIT
trap 'trap - INT; exit 130' INT
trap 'trap - TERM; exit 143' TERM

set -m
( cd "$API" && PYTHONPATH=. exec "$API/.venv/bin/python" -m uvicorn api.main:app --host "$HOST" --port "$BACKEND_PORT" ) &
API_PID=$!
# next is called directly: `npm run dev` first runs scripts/ensure-ollama.js, which starts an
# Ollama server and pulls a multi-gigabyte model that caedo-web's AI provider never calls.
( cd "$WEB" && exec ./node_modules/.bin/next dev --hostname "$HOST" --port "$PORT" ) &
WEB_PID=$!
set +m

ready() {   # ready URL LABEL PID SECONDS
  local i=0
  while [ "$i" -lt "$4" ]; do
    kill -0 "$3" 2>/dev/null || die "$2 exited before answering on $1 (its output is above)"
    if node -e 'fetch(process.argv[1]).then(r => process.exit(r.ok ? 0 : 1), () => process.exit(1))' "$1" 2>/dev/null; then
      log "  $2 answers on $1"
      return 0
    fi
    i=$((i + 1)); sleep 1
  done
  die "$2 did not answer on $1 within $4 s (its output is above)"
}

log ""
log "Starting the API on $API_URL and the web app on $WEB_URL ..."
ready "$API_URL/health" "the API" "$API_PID" 60
ready "$WEB_URL/" "the web app" "$WEB_PID" 300
log ""
log "Print-OS is up."
log "  Web app   $WEB_URL"
log "  API       $API_URL/health"
log "Press Ctrl-C to stop both."

STATUS=0
while kill -0 "$API_PID" 2>/dev/null && kill -0 "$WEB_PID" 2>/dev/null; do sleep 1; done
kill -0 "$API_PID" 2>/dev/null || { log "The API exited on its own; stopping the web app too."; STATUS=1; }
kill -0 "$WEB_PID" 2>/dev/null || { log "The web app exited on its own; stopping the API too."; STATUS=1; }
exit "$STATUS"
