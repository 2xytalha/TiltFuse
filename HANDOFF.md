## 1.5.0 (55) • TestFlight yüklemesi tamamlandı
Dal `release/1.5.0`. Kullanıcı doğrulamalardan sonra debug içermeyen TestFlight yüklemesini onayladı. App Store Connect tanımları tarayıcı üzerinden tamamlandı. GitHub Release ve unsigned IPA bu aşamanın dışında.

- [x] Android 1.4.1 → 1.5.0 (55) için [uygulama rehberi](docs/Android-Port-1.5.0-TR.md) ve [JSON test paketi](docs/android-parity-1.5.0.json) hazır. Kaynak 396e4ae. 60 bölüm, Android eşlik verileri, kontrast ve iOS yetki kontrolleri geçti. Android uygulaması ve Play Games doğrulaması ayrı iş.

- [x] Altı yeni başarım, yedi dil, D★C ve kontrol dokuları, Game Center çizim kodu. 31 başarım ve 990 puan. Yeni tanımlar `docs/gamecenter-1.5.json`.
- [x] Blok Ritmi ve 2048 tabloları, toplam 2048 puan eşiği, ilk üç kupası.
- [x] 2048 kontrolleri ve büyük tahta, ayrı coin gösterimi, üç ek günlük görev.
- [x] [Verify, Simulator ve Achievements](https://github.com/2xytalha/TiltFuse/actions/runs/52619438849) geçti. Doğrulanan kod d0170484a45158f24255a92191d03517b55b1630. Swift 6, iOS 17, iPhone ve iPad Release, çevrimdışı simülatör akışları, kayıt geçişleri ve görseller kontrol edildi. İlk derlemede unvan metinlerinde yanlış eşleme düzeltildi. iPad testinde Zincir animasyonu için sabit süre yerine görev bitişi bekleniyor. Oyun hızı değişmedi.
- [x] 30 Aralık 2026 • [TestFlight 1.5.0 (55)](https://github.com/2xytalha/TiltFuse/actions/runs/52622078395) için main 396e4aeeab6dabab0aa8d782dcf72c91d6f510ff. Release arşivi ve dışa aktarılan imzalı uygulama debug kontrolünden geçti. Apple doğrulaması ve aktarım başarılı. Bu yükleme için verilen izin kullanıldı. Yeni yükleme veya mağaza yayını başlatma.
- [x] [Main üzerinde tekrarlanan üç kontrol](https://github.com/2xytalha/TiltFuse/actions/runs/52622078546) geçti. iOS 26.2 üzerinde iPhone 16 Pro ve iPad Pro 11 simülatörleri. Dağıtılan kod d017048 ile aynı.
- [ ] Apple aktarım uyarısı 90725. Build 55 iOS 26.2 SDK ile kabul edildi. Nisan 2027 öncesinde Xcode 27 ve iOS 27 SDK'ya geçişi planla. Minimum iOS 17 hedefini koru. Apple işleme durumu ve beta erişimi doğrulanmadı.
- [x] 30 Aralık 2026 • [App Store Connect Game Center](https://appstoreconnect.apple.com/apps/6849346929/distribution/gamecenter) içinde iki yeni klasik sıralama (droprush.beat.v1, droprush.merge.v1) ve altı başarım, docs/gamecenter-1.5.json ile eşleşen yedi dilde kaydedildi. 14 sıralama yerelleştirmesi, 42 başarım yerelleştirmesi ve işlenmiş PNG kaydı, altı sıralama, 31 başarım ve 990 puan doğrulandı. Eski kayıtlar korundu. Yeni kayıtlar Prepare for Submission durumunda. İncelemeye gönderilmedi ve mağaza yayını başlatılmadı. Canlı Game Center ve fiziksel cihaz doğrulaması bekliyor.
- [ ] Fiziksel cihazda 1.4.1 yükseltmesi, tahta ve kontrol hissi, gerçek hesap değişimi, çevrimdışından dönüş, iCloud ve eşzamanlı harcama testi. Simülatör sıralama oyuncuları yalnız test kopyasında üretilir.

### Uygulama notları

- MergeView ve MergeControls kontrol tercihini cihazda saklar. GameRoot içindeki checkpoint, GameCenterService ve LeaderboardRules bekleyen puanları yönetir. 2048 için toplam puan eşiği uygulanır. En yüksek taş ayrı kariyer verisidir.
- CollectionProgress, DailyMissions, CollectionStore ve CareerProgress alanları eski kayıtlarda boş kabul edilir. DC görevleri gün başına üç bit ile tutulur. Yıldız, eski satın alma ve görevleri yeniden hesaplamak için eski makbuzları silme. Ayrıntılar docs/Android-Port-1.5.0-TR.md sonunda.
- ci/simulator.sh geçici kaynak kopyasına kancaları ekler. İmzalı arşivde UNSIGNED_PREVIEW kullanma. Ana dala yeni bir push otomatik yükleme yapar. Aşağıdaki sürüm notları geçmiş çalışmalardır.

## 2048 ve ilk tur navigasyonu
- [x] İlk tamamlanmış normal tura kadar navigasyon tamamen gizli. Önceki oyuncular ve yalnız önizlemedeki geçici Debug kilit açma korunur.
- [x] Diğer Oyunlar sırası Zincir, Blok Ritmi, 2048, Yakında. 2048 kendi sabit tahtası, mevcut blok dokusuyla özgün sayı ikonları, puan/rekor, dört yön, birleşme/çıkış animasyonu, ses, haptik ve tam ayarlı duraklatma.
- [x] 2048 ayrı çevrimdışı kayıt ve rekor; mevcut ekonomi, CloudKit, Game Center ve kariyer kayıtlarına yazmaz. Android portu kuralları ve test vektörleri güncellendi.
- [x] [İlk çalıştırmada](https://github.com/2xytalha/TiltFuse/actions/runs/52592526023) Verify ve Achievements geçti. Simulator ilk menüden sonra durdu. Test artık giriş animasyonu tamamlanmış GameRoot ile başlıyor. Tek düğmeli eski alt çubuk kaldırıldı.
- [x] Hızlı ikinci kaydırma animasyon sonuna kadar bekletilir. Duraklatma bunu iptal eder. Birleşme puanı, çoklu birleşme sesi ve kaydı tekrar açma kontrolü eklendi.
- [x] Çalışma dalı `release/1.5.0`. Doğrulanan oyun kodu `78b6c60289a91a04de1732a67b0237e21b2b9eae`. [Verify, Simulator ve Achievements](https://github.com/2xytalha/TiltFuse/actions/runs/52600843591) geçti. Swift 6 denetimi, Release, 64 × 180 deterministik 2048 hamle denemesi ve Game Center görselleri doğrulandı. iOS 26.2 üzerinde iPhone 16 Pro ve iPad Pro 11 simülatörlerinde menünün ilk turdan sonra açılması, 2048 birleşmesi, duraklatma, kayıt, yeniden açma ve Blok Ritmi kaydı kontrol edildi.
- [x] [Debug menülü imzasız IPA](https://github.com/2xytalha/TiltFuse/actions/runs/52600915739) 1.5.0 (48) için `preview/1.5.0-debug` commit `992beb6c5c62909d495a9e99f46b5f3ce3bd916a`. SHA-256 `2cde346c9e1bb67dfa06f9cc0be1cf70ee8f822a5d643ed88e522a238498e7bb`. ARM64, imza yokluğu, debug denetimi, kayıt anahtarları ve test kancalarının yokluğu pakette kontrol edildi. Main, TestFlight ve GitHub Release kullanılmadı.
- [ ] Sonraki adım fiziksel iPhone ve iPad üzerinde hızlı kaydırma, ses ve haptik zamanlaması ile eski kurulumdan yükseltme. Canlı Apple servisleri doğrulanmadı. Yalnız bu test paketine verilen izin tamamlandı.
- Kod: `TiltFuse/Core/NumberMerge.swift`, `TiltFuse/App/MergeView.swift`, `GameRoot.swift`, `GamesHub.swift`, `SideArcade.swift`. Yeni kurallar `Tests/MergeChecks.swift`, geçici simülatör senaryoları `ci/simulator.sh` ve `ci/SimulatorExercise.swift`.
- Son önceki doğrulama: [ilk tur önizleme](https://github.com/2xytalha/TiltFuse/actions/runs/52579222096), sürüm dalı `release/1.5.0` (önceki HEAD `3cc86affac324f239eeac107c36cf17098b774bc`).

## İlk tur ve ses revizyonu
İlk tamamlanan tura kadar yalnız Oyna ve Sınırsız. İlk ziyaret ödülü menüye dönüşte. Navigasyon çerçevesindeki yıldız kaldırıldı. Zincir ilk zor bölüm 10, girişte yol tekrarı. Blok Ritmi ek kaldırma 27–34 pt. Oyun kodu release/1.5.0 • f7d6dc8929fe61d14ac6d125934d8b323840f5fd. [Doğrudan imzasız paket](https://github.com/2xytalha/TiltFuse/actions/runs/52579222096) • preview/1.5.0-debug • 99e12ca60665497997bd0bdaa162e41b0891bc9c. SHA-256 16f31a8520c9dde5252611a6da52e9f048090e332e1c8ae4ca9b1130451310fb. 13 Blok Ritmi efekti değişti, Zincir için 7 yeni efekt var. Swift çekirdek testleri ve önizleme derlemesi geçti. Bu değişikliklerde simülatör ve canlı servis testi yapılmadı. İlk kurulum, ilk tur dönüşü, 9 → 10, parmak konumu ve ses dengesi cihaz kabulünde açık. Main ve TestFlight kapalı.

## Önceki sürüm kayıtları

# DropRush! 1.5.0 • Blok Ritmi ve Zincir
Dal `release/1.5.0`. Son doğrulanmış oyun kodu [f64e3c4](https://github.com/2xytalha/TiltFuse/commit/f64e3c401183fa1187fb4cf60189f06bfa14409e). Main, TestFlight ve GitHub Release için kullanıcı talimatı bekle. iOS 17+, Swift 6 ve harici paket yok.

- [x] Deneysel ◎ ve ↔ etkileri, rozetler, yardım, ek puan ve görev sayaçları kaldırıldı. Eski kimlikler sıradan blok. Dörtlü artı ve 5+ temizleme korundu.
- [x] Blok Ritmi. Her dağıtımda üç adımlı yerleşim kanıtı ve karışık sıra. Tam, çıkmaz eski el için aynı tahtada düzeltme. 481 puan ve 3000 farklı dağıtım testi. Parmak açıklığı +15–20 pt.
- [x] Blok Ritmi adı, gölgesiz kart yazıları ve 13 ses. İki mod ana menüyle aynı ses, titreşim ve sembol ayarlarını kullanır. Duraklatma, bölüm yolu ve bir sonraki zor seviye iki simülatörde doğrulandı.
- [x] 60 Zincir bölümü, 12 alevli zor seviye, önceki sonuç ekranında uyarı, etiketlenmemiş kısa veya çok çözümlü ara seviyeler. Eski 18 bölüm ve ödül anahtarları aynı.
- [x] [Verify, Simulator ve Achievements](https://github.com/2xytalha/TiltFuse/actions/runs/52567027825) başarılı. Swift testleri, iOS tür denetimi, Release, 42 PCM efektin benzersizliği ve tepe sınırı, 60 çözüm ve eski makbuzlar kontrol edildi. iPhone ve iPad görüntülerinde 4. bölümün sonu, 5. bölümün rozeti, iki duraklatma ekranı ve oyun kartları incelendi.
- [x] [İmzasız test derlemesi](https://github.com/2xytalha/TiltFuse/actions/runs/52569698165) • `preview/1.5.0-debug` • `3419b59bd13fcebf041ad80732c841d5ab93a55f` • 1.5.0 (48) • SHA-256 `e41b1dcac4f8e0ca43d9b660c2e0b00d26cd1f69e2cfd4033d168cf2102da0ac`. Ayarlar → Debug → Tümünü aç ve uygula. Test değerleri geçicidir. Kilit açma açıkken Zincir yıldız yazmaz. Normal oynanış ve Blok Ritmi kaydı kalıcı olabilir. Bu paketi imzalamadan yükleme.
- [ ] Sıradaki kontrol gerçek cihazda sürükleme erişimi, hızlı kombolarda ses ve haptik eşleşmesi, büyük yazı, uzun oyun, eski kurulumdan yükseltme ve canlı Game Center ile CloudKit. Zorluk sırası otomatik çözüm analiziyle belirlendi. Gerçek oyuncu verisi yok.

## Kod ve kayıtlar

- Core/BlockFit.swift her dağıtım için geçerli bir yol kurar. Eski ellerde yalnız üç yuva da dolu ve çıkmaz ise yeni el kurar. Aynı kayıt anahtarları, puan ve tahta korunur. Ayrıntılı örnekler [Android rehberinde](docs/Android-Port-1.5.0-TR.md).
- Core/Puzzle.swift içinde zorluk numaraları bir tabanlıdır. Cüzdan kayıtları sıfır tabanlıdır. Yeni bölümleri sona ekle. [Port verisi](docs/android-puzzles-1.5.0.json) ile Tests/PuzzleChecks.swift ve ci/check-puzzles.py birlikte güncellenir. İlk 18 bölümün kimliklerini ve tahtalarını değiştirme. Önceki test paketleri 18 sonrasındaki makbuzları tanımaz. Aynı iCloud hesabında eski test sürümüyle geriye dönmeyi ayrıca doğrula.
- App/SideArcade.swift ana ayar bağlarını GameRoot üzerinden alır. Ana oyunlardaki 4+ ve Remix etkileri korunur. Core/ArcadeCue.swift sesleri, Audio/ArcadeCueBank.swift mod açılışında hazırlanan oynatıcıları içerir. Simülatör kancaları yalnız ci/simulator.sh içindeki geçici kopyaya eklenir.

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

## Kod haritası
- Swift 6, iOS 17, paket yok. Core dosyaları macOS testleriyle paylaşılır. App SwiftUI, Game SpriteKit. Pearl alt menü, logo ve turuncu Blitz korunmalı. Android ayrı ekipte.
- Dosya düzeyinde `Relay` (Core/MatchReward.swift) kullanılır. GameScene tek anlık görüntüde özel dalgaları çözer. GameManager görev ve kariyer olayını bir kere yazar. EndlessSave şeması aynı kalır.
- Core/Puzzle.swift sütunlar ve kuyrukla MatchFinder kullanır. App/PuzzleView.swift geçiş animasyonlarını yönetir. Çözüm ve ödül animasyondan bağımsızdır. Sadece bölüm tamamlamaları kaydedilir. Bölüm indekslerini yeniden sıralama.
- WeeklyChallenge.Remix izinli çiftleri ve UTC döngüsünü belirler. Haftalık makbuzun ana etkinlik numarasını değiştirme. Remix haftalarında v1 tablosuna skor gönderilmez.
- CollectionProgress, RewardJournal, CollectionStore ve ProgressCloud mevcut cüzdanı kullanır. Bulmaca kümesi birleşir, cihazın Blok Diz kaydı yerel kalır.
- [Android kılavuzu](docs/Android-Port-1.5.0-TR.md) ve [test verisi](docs/android-puzzles-1.5.0.json). Linux için `python3 ci/check-puzzles.py`, `python3 ci/check-capabilities.py` ve `python3 ci/check-dashboard-contrast.py`. Xcode sürümü ve macOS komutları README'de. Test koşulları .github/workflows/progression-checks.yml içinde.

## Yayın öncesi gerçek cihaz listesi
- 1.4.1 build 54 yüklü iPhone ve iPad üzerinde yükselt. Önce ve sonra bakiye, kozmetik, XP, seri, görev, rekor ve kayıtlı turu karşılaştır. Eski istemcinin 1.5 makbuzlarını okumasına güvenme.
- İki cihazda aynı bölümü çevrimdışı bitir. Production CloudKit birleşiminde tek ödül, aynı anda harcamada bakiye ve cihaz bazlı seçimleri denetle. Canlı Game Center sıralamaları ve 25 başarım için yetkili hesap kullan.
- iPhone’da 30–45 dk Instruments ile yoğun tahta, kare süreleri, bellek, enerji ve ısıyı ölç. Küçük ekran, iPad çoklu görev, büyük metin, VoiceOver, semboller ve azaltılmış hareketi dene.
- Hoparlör ve Bluetooth ile klasik müziği birkaç döngü dinle. Görüşme, kulaklık çıkarma, kilit, oyuna dönme ve oyunu duraklatma sırasında sesin geri dönüşünü denetle.
- İlk iki özel blokta öğretimi, 18 bölümün zorluk eğrisini ve üç Remix hedefini oyuncu testiyle değerlendir. Eşikler tasarım kararıdır, canlı oyuncu ölçümü yoktur.
