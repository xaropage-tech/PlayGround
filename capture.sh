#!/usr/bin/env bash
set -euo pipefail
CAPTURE_URL="${CAPTURE_URL:?Set CAPTURE_URL to the exact public preview URL.}"
CAPTURE_DIR="${CAPTURE_DIR:?Set CAPTURE_DIR to the evidence output directory.}"
SESSION="capture-${BASHPID}"

/usr/bin/time -p mkdir -p "$CAPTURE_DIR"
run_cli() { /usr/bin/time -p playwright-cli -s="$SESSION" "$@"; }
close_own_browser() {
  /usr/bin/time -p playwright-cli -s="$SESSION" close >/dev/null 2>&1 || true
}
trap close_own_browser EXIT

# Browser startup and navigation can fail temporarily when preview infrastructure is warming up.
if ! run_cli open "$CAPTURE_URL"; then
  echo "Could not open capture URL: $CAPTURE_URL" >&2
  exit 75
fi
/usr/bin/time -p sleep 2
if ! run_cli resize 1280 900; then
  echo "Browser viewport setup failed." >&2
  exit 75
fi
if ! rendered="$(run_cli find "Mercado Vale Verde")"; then
  echo "Could not inspect rendered page in browser." >&2
  exit 75
fi
if [[ "$rendered" != *"Mercado Vale Verde"* ]]; then
  echo "Application did not render the expected market UI." >&2
  exit 1
fi
if ! run_cli screenshot --filename="$CAPTURE_DIR/final-desktop.png"; then
  echo "Desktop screenshot capture failed." >&2
  exit 75
fi
if ! run_cli resize 390 844; then
  echo "Mobile viewport setup failed." >&2
  exit 75
fi
/usr/bin/time -p sleep 1
if ! run_cli screenshot --filename="$CAPTURE_DIR/final-mobile.png"; then
  echo "Mobile screenshot capture failed." >&2
  exit 75
fi
close_own_browser
trap - EXIT
echo "Captured desktop and mobile views in $CAPTURE_DIR"
