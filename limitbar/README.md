# LimitBar

Claude planının (Pro / Max / Ultra) **5 saatlik** ve **haftalık** kullanım limitini macOS menü çubuğunda gösteren küçük bir SwiftUI uygulaması.

- Menü çubuğunda 5 saatlik limitin yüzdesi (%80'de ⚠️, %95'te ⛔ ikonu)
- Tıklayınca: iki limit için çubuk, sıfırlanma saati, son güncelleme zamanı
- Dock'ta ikon yok, "Girişte başlat" seçeneği var
- Oturum çerezi, gizli API yok: veri Claude Code'un resmi status line çıktısından gelir

> Ekran görüntüsü: _eklenecek_

## Nasıl çalışır

```
Claude Code ──(her cevapta status line JSON)──▶ scripts/statusline.sh
                                                  │
                                                  ▼
                                    ~/.claude/limitbar.json
                                                  │  (5 sn'de bir değişti mi?)
                                                  ▼
                                         LimitBar.app (menü çubuğu)
```

Claude Code, status line komutuna her cevaptan sonra `rate_limits.five_hour` ve `rate_limits.seven_day` alanlarını verir ([belge](https://code.claude.com/docs/en/statusline.md)). `statusline.sh` bunu bir JSON dosyasına yazar, uygulama da o dosyayı okur.

**Sınırlama:** Değer, Claude Code bir cevap verdiğinde güncellenir. Sadece claude.ai ya da masaüstü uygulamasında sohbet edersen gösterge, Claude Code'daki bir sonraki cevaba kadar eski kalır.

## Kurulum

Gerekenler: macOS 14+, Xcode Command Line Tools (`xcode-select --install`), `jq`.

```bash
git clone https://github.com/selimdogann/mac-ozellestirme.git
cd mac-ozellestirme/limitbar
./scripts/install.sh
```

`install.sh` şunları yapar:
1. `swiftc` ile derler ve `~/Applications/LimitBar.app`'i oluşturur (ad-hoc imzalı)
2. `scripts/statusline.sh` dosyasını `~/.claude/limitbar-statusline.sh` olarak kopyalar
3. `~/.claude/settings.json`'da `statusLine` yoksa ekler (yedeği `settings.json.bak`). Varsa dokunmaz.

Sadece derlemek için: `./scripts/build-app.sh` (çıktı `build/LimitBar.app`).

## Proje yapısı

| Dosya | Görevi |
|---|---|
| `Sources/LimitBar/LimitBarApp.swift` | Uygulama girişi, `MenuBarExtra` ve menü çubuğu etiketi |
| `Sources/LimitBar/UsageModel.swift` | JSON modeli, uyarı seviyeleri |
| `Sources/LimitBar/UsageStore.swift` | Veri dosyasını okuyan ve izleyen katman |
| `Sources/LimitBar/UsagePanel.swift` | Açılan panel ve "Girişte başlat" (`SMAppService`) |
| `scripts/statusline.sh` | Claude Code → `~/.claude/limitbar.json` |

## Teknik notlar

- **Neden SwiftPM / Xcode yok?** Command Line Tools 27'de SwiftPM manifest'i link edilemiyor. Ayrıca macOS 27 SDK'sında `@State` bir macro, eklentisi de sadece Xcode'la geliyor. Bu yüzden derleme doğrudan `swiftc` ile yapılıyor ve state yönetiminde `ObservableObject` + `@StateObject` kullanılıyor.
- **Neden dosya izleyici değil?** Script dosyayı atomik yazıyor (geçici dosya + `mv`), bu da inode'u değiştirdiği için tek dosya izleyicileri kopuyor. 5 saniyede bir değişme tarihine bakmak daha sağlam.
- Bu proje Anthropic ile bağlantılı değildir.
