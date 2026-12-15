# LinearMouse ayarları

[LinearMouse](https://linearmouse.app) ile Logitech Pebble M350s faremin ayarları.

- **Ters scroll sadece farede:** macOS'te "doğal kaydırma" trackpad ve fare için tek ayar. Trackpad'de açık kalsın, farede ters olsun diye LinearMouse'ta sadece bu fareye (vendor `0x46d`, product `0xb036`) kural yazıldı.
- **Menü çubuğu ikonu gizli:** Uygulama arka planda çalışıyor, ikon yer kaplamıyor.

## Kurulum

```bash
brew install --cask linearmouse
./install.sh
```

İlk açılışta macOS **Erişilebilirlik** izni ister (Sistem Ayarları → Gizlilik ve Güvenlik → Erişilebilirlik). İzin vermezsen ayarlar çalışmaz.

Başka bir fare kullanıyorsan `linearmouse.json` içindeki `vendorID` / `productID` değerlerini değiştir. Değerleri şu komutla görebilirsin:

```bash
system_profiler SPBluetoothDataType | grep -B3 "Product ID"
```

## Dosyalar

| Dosya | Görevi |
|---|---|
| `linearmouse.json` | LinearMouse ayarı, `~/.config/linearmouse/` altına kopyalanır |
| `install.sh` | Ayarı kopyalar, menü çubuğu ikonunu gizler, uygulamayı yeniden başlatır |
