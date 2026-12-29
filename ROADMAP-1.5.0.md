# DropRush! 1.5.0 • Ödüller ve Diğer Oyunlar
Dal `release/1.5.0`. Son kod `1530f8f69a87c92a148eace8534f8f4b25779cb3`. [Üç doğrulama işi](https://github.com/2xytalha/TiltFuse/actions/runs/52442210942) başarılı. Önizleme ayrı `preview/1.5.0-debug` dalında. Yalnızca Debug menülü unsigned IPA isteniyor. Main push, TestFlight ve GitHub Release yasak. iOS 17, Swift 6, dış paket yok.

- Ödüller koleksiyon ve görevleri aynı üst kontrolde toplar. Menü kilidi ödemeyi veya kayıtları sıfırlamaz. Eski ses paketi makbuzları yüklemede ayıklanır. Yalnız klasik sesler kullanılır.
- GamesHub, PuzzleView ve FitView tam ekran akışı sağlar. 18 bölüm, yerel 8×8 tahta, sürükleme ve dokunma, ayrı rekor. Yeni şekil, puan ve kayıt vektörleri [port rehberinde](docs/Android-Port-1.5.0-TR.md).
- Ayarlar içinde özel sembol seçici. Altı yeni PNG assets kataloğunda bulunur. Test aracı sadece simülatör kaynak kopyasına eklenir. UNSIGNED_PREVIEW yalnız ci/unsigned.sh içinde. Geçici kilit açma açıkken bulmaca ödülü yazılmaz. Diğer gerçek turlar kaydedilir.
- Sonraki adım fiziksel cihazda sürükleme, küçük ekran, yüksek metin boyutu, uzun oyun, CloudKit ve Game Center doğrulaması. Canlı servis testi yapılmadı.

# DropRush! 1.5.0
Temel 747fd25. 1.4.2 ayrıca yayımlanmayacak. Sırayla ilerle, her adımda ilgili regresyonları çalıştır.
- [x] 1. Core geçti. Fizik ve kayıt uyumlu özel bloklar. Sabit tetik koşulu, sınırlı zincir, farklı sembol ve geri bildirim, eski Endless turu testi.
- [x] 2. 18 çözüm Core ve bağımsız testte geçti. Çevrimdışı hamle bulmacaları. Sabit tahta, çözüm kanıtı, seçim ve tekrar, kalıcı ilerleme ve tek seferlik yıldız.
- [x] 3. Üç Remix, 24 hafta Core geçti. Altı haftayı koruyan UTC kombinasyonları. Çakışma ve tekrar ödül testi, sıralama izolasyonu.
- [x] 4. Güncel kararla ses paketleri kaldırıldı. Eski test bakiyeleri korundu.
- [x] 5. Birleşik CI geçti. Cihaz kabulü açık. Ekonomi, görev, kariyer, fizik ve bellek, erişilebilirlik, diller, kayıt geçişi, CloudKit, dağıtım koşulları, Android rehberi ve vektörler.
Kabul için Swift 6, Release, Verify, Simulator ve Achievements geçmeli. Cihaz ve canlı servis sonuçlarını ayrıca kaydet.
