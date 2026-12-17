# TiltFuse

iPhone için serbest fizik tabanlı Match-3+ projesi. **TiltFuse geçici kod adıdır.** Bu paket planlanan oyunun ilk sahnesini ve dağıtım altyapısını içerir.

[Modüler teknik brif](docs/TiltFuse-Modular-Tech-Spec.md) · [Dosya ağacı](docs/TiltFuse-Modular-Tech-Spec.md#repo) · [Dağıtım ayarları](docs/TiltFuse-Modular-Tech-Spec.md#ci) · [Kopyalanabilir komutlar](docs/TiltFuse-Modular-Tech-Spec.md#komut)

## İlk doğrulama

1. ZIP içeriğini, gizli `.github` klasörü dahil, repo köküne koy. `TiltFuse.xcodeproj`, `TiltFuse/`, `ci/` ve `.github/` aynı seviyede olmalı.
2. `main` push’unda, PR açıldığında veya **Actions → TiltFuse · Verify and unsigned IPA** üzerinden doğrulamayı çalıştır. Normal iş için Apple anahtarı gerekmez.
3. Günlükte Xcode 26.3, iOS 26.2 SDK, Swift 6.2.x, on BFS kontrolü ve iki iPhone derlemesini kontrol et. Çıktı **Artifacts** altında imzasız IPA ve SHA-256 özetidir. Telefonda açmadan önce IPA’yı uygun sertifikayla imzala.
4. Cihazda 12 blok düşer. **Duraklat** konumları korur, **Yeniden bırak** sahneyi sıfırlar. İlk derleme geçince teknik brifteki P02 ile devam et.

## Paketin sınırı

- SwiftUI ve SpriteKit başlangıcı hazırdır. Temas grafını çözen saf Swift kodu bağımsızdır. Sahne bağlantısı P04’tedir.
- Sürükleme P03’te, kaynaşma P05’te, puan ve zincir P06’da eklenir. Oynanabilir hedef için P01–P06’yı sırayla tamamla.
- `Tests/` yalnızca macOS komut satırı testleridir. Simülatör ve paket yöneticisi kullanılmaz.
- TestFlight, yalnızca `main` üzerinde elle çalıştırılan ikinci bir iş akışıdır. Mağaza ikonu ve gerçek kimlik bilgileri bu pakette yoktur. P13 öncesinde yükleme başlatma.
- Bu şablonun hazırlandığı ortamda Xcode yoktu. Gerçek iOS derlemesi, cihaz testi ve yükleme durumu ancak ilgili çalışma sonuçlarıyla doğrulanabilir.

## Katkı ve dosya üyeliği

Swift uygulama dosyalarını içteki `TiltFuse/` klasörüne ekle. Xcode bu klasörü hedefle eşleştirir. `Config/Info.plist` tek plist girdisidir. `Tests/` ve `ci/` betiklerini uygulama klasörünün dışında tut. Uygulamada paket bağımlılığı yoktur. Kimlik bilgileri veya imzalama dosyaları repoya girmez.
