#!/bin/bash
# LimitBar status line script'i.
# Claude Code her cevaptan sonra bu script'i çalıştırır ve stdin'e oturum bilgisini
# JSON olarak verir. Biz:
#   1) içindeki rate_limits'i ~/.claude/limitbar.json dosyasına yazarız (LimitBar okur),
#   2) Claude Code'un alt satırına kısa bir özet basarız.
# Belge: https://code.claude.com/docs/en/statusline.md ("Rate limit usage")

input=$(cat)
out="$HOME/.claude/limitbar.json"

# rate_limits sadece Pro/Max/Ultra planlarında ve ilk API cevabından sonra gelir.
snapshot=$(printf '%s' "$input" | jq -c '
  if .rate_limits then
    {five_hour: .rate_limits.five_hour, seven_day: .rate_limits.seven_day, updated_at: now}
  else empty end' 2>/dev/null)

if [ -n "$snapshot" ]; then
  # Atomik yazma: önce geçici dosya, sonra mv. LimitBar yarım dosya okumaz.
  tmp="$out.tmp.$$"
  printf '%s\n' "$snapshot" > "$tmp" && mv "$tmp" "$out"
fi

model=$(printf '%s' "$input" | jq -r '.model.display_name // "Claude"')
# Yuvarlamayı jq yapar: bash printf Türkçe locale'de "42.4"ü sayı saymıyor.
five=$(printf '%s' "$input" | jq -r '.rate_limits.five_hour.used_percentage // empty | round')
week=$(printf '%s' "$input" | jq -r '.rate_limits.seven_day.used_percentage // empty | round')

line="[$model]"
[ -n "$five" ] && line="$line 5s: ${five}%"
[ -n "$week" ] && line="$line 7g: ${week}%"
echo "$line"
