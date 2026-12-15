#!/bin/bash
# LinearMouse ayarlarını kurar:
#   - linearmouse.json'u ~/.config/linearmouse/ altına kopyalar (eskisini yedekler),
#   - menü çubuğu ikonunu gizler,
#   - uygulamayı yeniden başlatır.
set -euo pipefail
cd "$(dirname "$0")"

app="/Applications/LinearMouse.app"
[ -d "$app" ] || { echo "LinearMouse yok. Kur: brew install --cask linearmouse"; exit 1; }

dir="$HOME/.config/linearmouse"
mkdir -p "$dir"
if [ -f "$dir/linearmouse.json" ]; then
  cp "$dir/linearmouse.json" "$dir/linearmouse.json.bak"
  echo "Eski ayar yedeklendi: $dir/linearmouse.json.bak"
fi
cp linearmouse.json "$dir/linearmouse.json"

# Uygulama bu değeri JSON string olarak saklıyor, o yüzden tırnaklar da değerin parçası.
# Seçenekler: "always", "whenAttentionNeeded", "never".
osascript -e 'quit app "LinearMouse"' 2>/dev/null || true
sleep 1
defaults write com.lujjjh.LinearMouse menuBarVisibilityMode -string '"never"'

open -g -a LinearMouse
echo "LinearMouse ayarlandı. Ayar penceresi için uygulamayı Spotlight'tan tekrar aç."
