## Zincir ve Blok Diz • release/1.5.0

- [x] Sembol seçimi titreşim satırını ve eski tercihi kullanır. Diğer Oyunlar üst hizası, seviye ve rekor ikonları, Zincir adı yedi dilde hazır.
- [x] Blok Diz. Sabit alan, anında sürükleme, ortak hedef hesabı, duraklatma, seri ve çizgi efektleri. FitChecks ve simülatör senaryosu genişletildi, Xcode doğrulaması sırada.
- [x] Zincir. Sabit tahta, dalga başına silinen koordinatlar, duraklatma ve sonuç işlemleri hazır. 18 çözüm vektörü ve ilerleme testi güncellendi. Birleşik CI sonucu bekleniyor.
- [ ] Verify, Simulator ve Achievements geçince ayrı önizleme dalında imzasız debug paketi. Main, TestFlight ve Release kapalı.

## Önceki doğrulama ve tasarım geçmişi

# DropRush! 1.5.0 • Ödüller ve Diğer Oyunlar
Dal `release/1.5.0`. Son kod `1530f8f69a87c92a148eace8534f8f4b25779cb3`. [Üç doğrulama işi](https://github.com/2xytalha/TiltFuse/actions/runs/52442210942) başarılı. Önizleme ayrı `preview/1.5.0-debug` dalında. Main push, TestFlight ve GitHub Release yasak. iOS 17, Swift 6, dış paket yok.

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
