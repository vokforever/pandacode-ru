#!/usr/bin/env bash
# DOM smoke test: load a fixture in headless Chromium, let ru.js translate it,
# and assert that chrome is Russian while code/user content is untouched.
set -euo pipefail

PACKAGE="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BROWSER="${BROWSER:-$(command -v chromium || command -v google-chrome || command -v chromium-browser || true)}"
if [[ -z "$BROWSER" ]]; then
  echo "Chromium/Chrome not found; set BROWSER=/path/to/chrome" >&2
  exit 77
fi

TMP="$(mktemp -d)"
PORT="${PORT:-8791}"
SERVER_PID=""
cleanup() {
  [[ -n "$SERVER_PID" ]] && kill "$SERVER_PID" 2>/dev/null || true
  rm -rf "$TMP"
}
trap cleanup EXIT

cp "$PACKAGE/src/ru.js" "$TMP/ru.js"
node - "$PACKAGE/ru/ru.json" "$TMP/index.html" "$PACKAGE/ru/patterns.json" "$PACKAGE/ru/overrides.json" <<'JS'
const fs = require('fs');
const dict = JSON.parse(fs.readFileSync(process.argv[2], 'utf8'));
const patterns = JSON.parse(fs.readFileSync(process.argv[4], 'utf8'));
const overrides = JSON.parse(fs.readFileSync(process.argv[5], 'utf8'));
dict.ui = { ...dict.ui, ...(overrides.ui ?? {}) };
dict.backend = { ...dict.backend, ...(overrides.backend ?? {}) };
fs.writeFileSync(process.argv[3], `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Settings</title></head><body>
<button id="b1" title="New task" aria-label="New task">New task</button>
<input id="i1" placeholder="Search">
<div id="transcript"><p>New task</p></div>
<pre id="code">New task</pre>
<div id="dynamic">Remove foo?</div>
<div id="user">Мой проект</div>
<script>window.__PANDA_RU__=${JSON.stringify(dict)};window.__PANDA_RU_PATTERNS__=${JSON.stringify(patterns)};</script>
<script src="ru.js"></script>
</body></html>`);
JS

( cd "$TMP" && exec python3 -m http.server "$PORT" --bind 127.0.0.1 ) >/dev/null 2>&1 &
SERVER_PID=$!
sleep 1

DOM="$("$BROWSER" --headless=new --disable-gpu --no-sandbox --virtual-time-budget=3000 \
  --dump-dom "http://127.0.0.1:$PORT/" 2>/dev/null)"

check() {
  local needle="$1" label="$2"
  if ! grep -Fq "$needle" <<<"$DOM"; then
    echo "FAIL: $label — missing: $needle" >&2
    exit 1
  fi
  echo "ok: $label"
}

check 'lang="ru"' 'html lang'
check 'title="Новая задача"' 'button title'
check 'aria-label="Новая задача"' 'button aria-label'
check '>Новая задача</button>' 'button text'
check 'placeholder="Поиск"' 'input placeholder'
check '>Убрать foo?</div>' 'placeholder template'
check '<title>Настройки</title>' 'document title'

if grep -Fq '>Новая задача</p>' <<<"$DOM"; then
  echo "FAIL: transcript text was translated" >&2
  exit 1
fi
echo "ok: transcript untouched"

if ! grep -Fq '<pre id="code">New task</pre>' <<<"$DOM"; then
  echo "FAIL: code block was translated" >&2
  exit 1
fi
echo "ok: code untouched"

if ! grep -Fq '<div id="user">Мой проект</div>' <<<"$DOM"; then
  echo "FAIL: user text changed" >&2
  exit 1
fi
echo "ok: user text untouched"
