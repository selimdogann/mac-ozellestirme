# LimitBar

Claude planının (Pro / Max / Team …) **5 saatlik** ve **haftalık** kullanım limitini macOS menü çubuğunda gösteren küçük bir SwiftUI uygulaması.

- Menü çubuğunda 5 saatlik limitin yüzdesi (%80'de ⚠️, %95'te ⛔ ikonu)
- Tıklayınca: iki limit için çubuk, sıfırlanma saati, son güncelleme zamanı
- Dock'ta ikon yok, "Girişte başlat" seçeneği var
- Hesabın gerçek değeri: VS Code, terminal ya da claude.ai fark etmez, dakikada bir yenilenir
- Tarayıcı çerezi kullanılmaz: Claude Code'un Anahtar Zinciri'ndeki kendi girişi okunur

<img src="docs/ekran.png" alt="LimitBar paneli: 5 saatlik ve haftalık limit" width="370">

## Nasıl çalışır

Veri iki kaynaktan gelir, panel hangisinin kullanıldığını yazar. İkisinden hangisi daha yeniyse o gösterilir.

```
1) Hesap (ana kaynak, dakikada bir)
   Anahtar Zinciri: "Claude Code-credentials" ──token──▶ api.anthropic.com/api/oauth/usage
                                                              │
2) Yedek (terminalde Claude Code her cevap verdiğinde)        │
   Claude Code ──status line JSON──▶ statusline.sh ──▶ ~/.claude/limitbar.json
                                                              │
                                                              ▼
                                                  LimitBar.app (menü çubuğu)
```

**1) Hesap verisi.** Claude Code girişte token'ını macOS Anahtar Zinciri'ne kaydeder. LimitBar bu token'ı okur ve VS Code eklentisinin "Account & Usage" panelinin kullandığı `/api/oauth/usage` endpoint'ine sadece okuma amaçlı istek atar. Böylece VS Code'da, terminalde ya da claude.ai'de yaptığın tüm kullanım görünür.

- **Belgelenmemiş endpoint:** Anthropic değiştirirse bu kaynak çalışmaz, uygulama yedek kaynağa düşer ve panelde sebebini yazar.
- **Token yenilenmez:** Süresi dolarsa LimitBar yenilemeye çalışmaz (yenilerse Claude Code'un girişi bozulabilir). Claude Code yenileyene kadar yedek kaynak kullanılır.
- **Token hiçbir yere yazılmaz, loglanmaz;** sadece `api.anthropic.com`'a gider.
- İlk açılışta macOS Anahtar Zinciri izni sorar: "Her Zaman İzin Ver". Uygulama ad-hoc imzalı olduğu için her yeniden derlemede bir kez daha sorar.

**2) Status line dosyası.** Claude Code, status line komutuna her cevaptan sonra `rate_limits.five_hour` ve `rate_limits.seven_day` alanlarını verir ([belge](https://code.claude.com/docs/en/statusline.md)). `statusline.sh` bunu bir JSON dosyasına yazar. Bu sadece terminaldeki Claude Code'da çalışır; VS Code eklentisindeki kullanım dosyayı güncellemez. O yüzden yedek kaynak.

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
| `Sources/LimitBar/UsageStore.swift` | İki kaynağı izleyen, daha yeni olanı seçen katman |
| `Sources/LimitBar/AccountUsageClient.swift` | Anahtar Zinciri'nden token okuyup hesap verisini çeken istemci |
| `Sources/LimitBar/UsagePanel.swift` | Açılan panel ve "Girişte başlat" (`SMAppService`) |
| `scripts/statusline.sh` | Claude Code → `~/.claude/limitbar.json` |

## Teknik notlar

- **Neden SwiftPM / Xcode yok?** Command Line Tools 27'de SwiftPM manifest'i link edilemiyor. Ayrıca macOS 27 SDK'sında `@State` bir macro, eklentisi de sadece Xcode'la geliyor. Bu yüzden derleme doğrudan `swiftc` ile yapılıyor ve state yönetiminde `ObservableObject` + `@StateObject` kullanılıyor.
- **Neden dosya izleyici değil?** Script dosyayı atomik yazıyor (geçici dosya + `mv`), bu da inode'u değiştirdiği için tek dosya izleyicileri kopuyor. 5 saniyede bir değişme tarihine bakmak daha sağlam.
- Bu proje Anthropic ile bağlantılı değildir.
