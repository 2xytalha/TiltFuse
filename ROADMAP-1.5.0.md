# DropRush! 1.5.0 • Blok Ritmi ve Zincir
Dal release/1.5.0. Başlangıç 74174aa. TestFlight, main push ve GitHub Release yok. Yalnız testlerden sonra ayrı preview/1.5.0-debug paketine izin var.

- [x] Deneysel ◎ ve ↔ etkileri, rozetler, yardım, ek puan ve görev sayaçları kaldırıldı. Eski kimlikler sıradan blok. Dörtlü artı ve 5+ temizleme korundu.
- [x] Blok Ritmi. Her dağıtımda üç adımlı yerleşim kanıtı ve karışık sıra. Tam, çıkmaz eski el için aynı tahtada düzeltme. 481 puan ve 3000 farklı dağıtım testi. Parmak açıklığı +15–20 pt.
- [x] Blok Ritmi adı, gölgesiz kart yazıları ve 13 ses. İki mod ana menüyle aynı ses, titreşim ve sembol ayarlarını kullanır. Duraklatma, bölüm yolu ve bir sonraki zor seviye simülatör doğrulamasında.
- [x] 60 Zincir bölümü, 12 alevli zor seviye, önceki sonuç ekranında uyarı, etiketlenmemiş kısa veya çok çözümlü ara seviyeler. Eski 18 bölüm ve ödül anahtarları aynı.
- [ ] Otomatik testler, simülatörler, imzasız önizleme ve devir.

## Önceki sürüm kayıtları

# DropRush! 1.5.0 • Zincir ve Blok Diz • release/1.5.0

- [x] Sembol seçimi titreşim satırını ve eski tercihi kullanır. Diğer Oyunlar üst hizası, seviye ve rekor ikonları, Zincir adı yedi dilde hazır.
- [x] Blok Diz. Sabit alan, anında sürükleme, ortak hedef hesabı, duraklatma, seri ve çizgi efektleri. FitChecks ve simülatör senaryosu genişletildi.
- [x] Zincir. Sabit tahta, dalga başına silinen koordinatlar, duraklatma ve sonuç işlemleri hazır. 18 çözüm vektörü ve ilerleme testi güncellendi.
- [x] [Verify, Simulator ve Achievements](https://github.com/2xytalha/TiltFuse/actions/runs/52548762504) başarılı. Son doğrulanmış kod [4cc6e9f](https://github.com/2xytalha/TiltFuse/commit/4cc6e9f18c1614a2c59e7a1130fb85cb5ceebeb3). Swift 6 tür denetimi, Release ve dağıtımda önizleme kodunun bulunmadığı kontrol edildi. iPhone 16 Pro ve iPad Pro 11 simülatörlerinde iki tahta, kayıp, kazanma, yol, ayarlar ve sekme görselleri incelendi.
- [x] [İmzasız test paketi](https://github.com/2xytalha/TiltFuse/actions/runs/52551270980) • `preview/1.5.0-debug` • `40d2fdf3c43928d0bbd314a2e4b57b9f9e243205`. Ayarlar → Debug → Tümünü aç ve uygula. Önizleme geçicidir. Kilitler açıkken Zincir ödül vermez. Gerçek oyun kayıtları yazılabilir. Uygulama 1.5.0 (48). SHA-256 `cc2a7ce58e0e2b1343a72cacc7bd546272ea8ebe468db4c8b163a23fefe210b1`.
- [ ] Cihazda başparmakla dört köşeye yerleştirme, ses ve titreşim eşzamanlaması, düşük güç, büyük metin ve uzun tur ölçümleri. Eski kurulumdan yükseltme ve canlı CloudKit ile Game Center testleri açık. Main dalına push, TestFlight ve GitHub Release için yeni talimat bekle.

Teknik devir • Oyun tahtalarında kaydırma yok. Yalnız bölüm yolu kayar. SideArcade.swift içindeki SideBar, SidePause ve SideBurst iki ekran tarafından kullanılır. Core/BlockFit.swift aynı hedefi önizleme ve yerleştirmede hesaplar. Core/Puzzle.swift her dalgadaki silinen hücreleri bildirir. Ödüller animasyondan önce işlenir. Kayıt şemaları, puanlama ve bölüm kimlikleri değişmedi. Sonraki geliştirmede [port vektörlerini](docs/Android-Port-1.5.0-TR.md) ve ci/simulator.sh içindeki geçici test bağlantılarını birlikte güncelle.

## Önceki doğrulama ve tasarım geçmişi

### Önceki paket • Ödüller ve Diğer Oyunlar
Dal `release/1.5.0`. Önceki kod `1530f8f69a87c92a148eace8534f8f4b25779cb3`. [Üç doğrulama işi](https://github.com/2xytalha/TiltFuse/actions/runs/52442210942) başarılı. Önizleme ayrı `preview/1.5.0-debug` dalında. Main push, TestFlight ve GitHub Release yasak. iOS 17, Swift 6, dış paket yok.

[İmzasız iPhone/iPad test paketi](https://github.com/2xytalha/TiltFuse/actions/runs/52444120393) oluşturuldu. Önizleme kodu `b0e516fd2f7438dbae693e2b9b493d5590be101c`, v1.5.0 (48). Ayarlar → Debug → Tümünü aç ve uygula. IPA içinde önizleme denetimleri ve klasik sesler doğrulandı. Yayın işi atlandı. SHA-256 `50f42468061c84b34f93af2f4aaa309602f9b26df3abad25196de841c310f040`.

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
