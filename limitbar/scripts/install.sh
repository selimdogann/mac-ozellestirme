#!/bin/bash
# LimitBar'ı kurar:
#   - uygulamayı ~/Applications'a kopyalar,
#   - status line script'ini ~/.claude/limitbar-statusline.sh olarak koyar,
#   - ~/.claude/settings.json'da statusLine yoksa ekler (varsa dokunmaz).
set -euo pipefail
cd "$(dirname "$0")/.."

command -v jq >/dev/null || { echo "jq gerekli (brew install jq)"; exit 1; }

./scripts/build-app.sh

mkdir -p "$HOME/Applications"
rm -rf "$HOME/Applications/LimitBar.app"
cp -R build/LimitBar.app "$HOME/Applications/"

hook="$HOME/.claude/limitbar-statusline.sh"
cp scripts/statusline.sh "$hook"
chmod +x "$hook"

settings="$HOME/.claude/settings.json"
[ -f "$settings" ] || echo '{}' > "$settings"
if [ "$(jq -r '.statusLine.command // empty' "$settings")" = "$hook" ]; then
  echo "statusLine zaten LimitBar'a ayarlı."
elif jq -e '.statusLine' "$settings" >/dev/null; then
  echo "Uyarı: settings.json'da zaten bir statusLine var, değiştirmedim."
  echo "Elle eklemek için command alanını şu yap: $hook"
else
  cp "$settings" "$settings.bak"
  jq --arg cmd "$hook" '.statusLine = {type: "command", command: $cmd}' "$settings.bak" > "$settings"
  echo "settings.json'a statusLine eklendi (yedek: settings.json.bak)."
fi

open "$HOME/Applications/LimitBar.app"
echo "LimitBar kuruldu ve açıldı."
