#!/usr/bin/env bash
set -euo pipefail
PROJECT_DIR="$(/usr/bin/time -p realpath "$(dirname "$0")")"
cd "$PROJECT_DIR"
PORT="${PORT:-3000}"
DIST_DIR="$PROJECT_DIR/dist"

# Install and build only when this project actually defines those steps.
if [[ -f package.json ]]; then
  if [[ -f package-lock.json ]]; then
    /usr/bin/time -p npm ci
  elif [[ -f pnpm-lock.yaml ]]; then
    /usr/bin/time -p pnpm install --frozen-lockfile
  elif [[ -f yarn.lock ]]; then
    /usr/bin/time -p yarn install --frozen-lockfile
  else
    /usr/bin/time -p npm install
  fi
  if /usr/bin/time -p node -e 'const p=require("./package.json");process.exit(p.scripts&&p.scripts.build?0:1)' 2>/dev/null; then
    /usr/bin/time -p npm run build
    if [[ ! -f "$DIST_DIR/index.html" ]]; then
      echo "Build completed but dist/index.html is missing." >&2
      exit 1
    fi
  else
    echo "No build script found; static application will be staged from app/."
    /usr/bin/time -p rm -rf "$DIST_DIR"
    /usr/bin/time -p mkdir -p "$DIST_DIR"
    /usr/bin/time -p cp -a "$PROJECT_DIR/app/." "$DIST_DIR/"
  fi
else
  /usr/bin/time -p rm -rf "$DIST_DIR"
  /usr/bin/time -p mkdir -p "$DIST_DIR"
  /usr/bin/time -p cp -a "$PROJECT_DIR/app/." "$DIST_DIR/"
fi

[[ -f "$DIST_DIR/index.html" ]] || { echo "No generated index.html in $DIST_DIR." >&2; exit 1; }
DEPLOYMENT_DIR="/home/runner/work/_temp/omgithub-web"
/usr/bin/time -p mkdir -p "$DEPLOYMENT_DIR"
/usr/bin/time -p env PROJECT_DIR="$PROJECT_DIR" DIST_DIR="$DIST_DIR" DEPLOYMENT_FILE="$DEPLOYMENT_DIR/deployment-output.json" node -e 'const fs=require("fs");const out={project:process.env.PROJECT_DIR,directory:process.env.DIST_DIR};fs.writeFileSync(process.env.DEPLOYMENT_FILE,JSON.stringify(out)+"\n")' \

printf 'Serving %s on port %s\n' "$DIST_DIR" "$PORT"
cd "$DIST_DIR"
exec /usr/bin/time -p python3 -m http.server "$PORT" --bind 0.0.0.0
