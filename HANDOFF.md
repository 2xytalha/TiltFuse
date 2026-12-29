## 1.5.0 • Onaylı ikinci tasarım
Önceki ses paketi hedefi kaldırıldı. Yalnız klasik müzik ve efektler var. Eski test satın alma makbuzları yüklenirken bırakılır, harcanabilir yıldızlar geri gelir. Ödüller altında Koleksiyon ve Günlük Görevler yer alır. Diğer Oyunlar içinde Bulmaca yolu, tam ekran Blok Diz ve Yakında var. Yeni uygulama ve testler eklendi. Birleşik CI bekleniyor. Önceki doğrulamalar aşağıdaki eski kod içindir. Testler geçince sadece preview/1.5.0-debug dalında unsigned IPA üret. Main ve TestFlight yasak.
# DropRush! 1.5.0 · iOS ve iPadOS
Dal `release/1.5.0`. Son doğrulanan uygulama [`47b6ce7`](https://github.com/2xytalha/TiltFuse/commit/47b6ce79337ab8c165da9e9c5755b85efa44619e). [Verify, Simulator, Achievements](https://github.com/2xytalha/TiltFuse/actions/runs/52425428856) başarılı. Bu belge güncellemesi uygulama kaynaklarını değiştirmez.

İlk bütünleşik koşu [e069c6a](https://github.com/2xytalha/TiltFuse/actions/runs/52423259439) başarılıydı. 47b6ce7 simülatör kopyasında saklanan sekme odağını da doğruladı. iOS 26.2 iPhone 16 Pro ve iPad Pro 11 M5 görüntülerinde bölüm seçimi, ilk tahta, Marimba ve Ahşap sekmeleri kontrol edildi. Fiziksel cihaz ve canlı servis kabulü açık.

## Nereden devam edilir
Beş fazın geliştirmesi tamamlandı. Sıradaki iş aşağıdaki gerçek cihaz doğrulamaları. Önce uzak dal ucunu kontrol et, çalışan kodu baştan yazma. 747fd25 üzerinden gelen P0 ve P1 dahildir. Main push otomatik TestFlight başlatır. Kullanıcı ayrıca istemeden merge, main push, unsigned IPA, GitHub Release veya TestFlight yok. Sertifika ve hesap değişikliği önce kullanıcıya sorulmalı. Son bildirilen TestFlight 1.4.1 build 54. 1.5 için dağıtım numarası ayrılmadı.

## Kod haritası
- Swift 6, iOS 17, paket yok. Core dosyaları macOS testleriyle paylaşılır. App SwiftUI, Game SpriteKit. Pearl alt menü, logo ve turuncu Blitz korunmalı. Android ayrı ekipte.
- Dosya düzeyinde `Relay` (Core/MatchReward.swift) kullanılır. GameScene tek anlık görüntüde özel dalgaları çözer. GameManager görev ve kariyer olayını bir kere yazar. EndlessSave şeması aynı kalır.
- Core/Puzzle.swift sütunlar ve kuyrukla MatchFinder kullanır. App/PuzzleView.swift geçiş animasyonlarını yönetir. Çözüm ve ödül animasyondan bağımsızdır. Sadece bölüm tamamlamaları kaydedilir. Bölüm indekslerini yeniden sıralama.
- WeeklyChallenge.Remix izinli çiftleri ve UTC döngüsünü belirler. Haftalık makbuzun ana etkinlik numarasını değiştirme. Remix haftalarında v1 tablosuna skor gönderilmez.
- CollectionProgress, RewardJournal, CollectionStore ve ProgressCloud mevcut cüzdanı kullanır. Bulmaca kümesi birleşir, cihazın musicPack ve soundPack seçimi yerel kalır. AudioManager seri komut kanalında tek önizleme ve efekt havuzu kullanır.
- [Android kılavuzu](docs/Android-Port-1.5.0-TR.md) ve [test verisi](docs/android-puzzles-1.5.0.json). Linux için `python3 ci/check-puzzles.py`, `python3 ci/check-capabilities.py` ve `python3 ci/check-dashboard-contrast.py`. Xcode sürümü ve macOS komutları README'de. Test koşulları .github/workflows/progression-checks.yml içinde.

## Yayın öncesi gerçek cihaz listesi
- 1.4.1 build 54 yüklü iPhone ve iPad üzerinde yükselt. Önce ve sonra bakiye, kozmetik, XP, seri, görev, rekor ve kayıtlı turu karşılaştır. Eski istemcinin 1.5 makbuzlarını okumasına güvenme.
- İki cihazda aynı bölümü çevrimdışı bitir. Production CloudKit birleşiminde tek ödül, aynı anda harcamada bakiye ve cihaz bazlı seçimleri denetle. Canlı Game Center sıralamaları ve 25 başarım için yetkili hesap kullan.
- iPhone’da 30–45 dk Instruments ile yoğun tahta, kare süreleri, bellek, enerji ve ısıyı ölç. Küçük ekran, iPad çoklu görev, büyük metin, VoiceOver, semboller ve azaltılmış hareketi dene.
- Hoparlör ve Bluetooth ile her paketi birkaç döngü dinle. Görüşme, kulaklık çıkarma, kilit, menü önizleme ve oyunu duraklatma sırasında sesin geri dönüşünü denetle.
- İlk iki özel blokta öğretimi, 18 bölümün zorluk eğrisini ve üç Remix hedefini oyuncu testiyle değerlendir. Eşikler tasarım kararıdır, canlı oyuncu ölçümü yoktur.
