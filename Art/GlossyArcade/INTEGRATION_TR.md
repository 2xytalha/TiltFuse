# DropRush! — Glossy Arcade asset paketi
Kullanıcının 27 Aralık 2026'da onayladığı özgün AI görsellerinin raster paketidir. Bu dal yalnızca görsel varlıkları, kesin isimleri ve çevrimdışı ayırma aracını içerir. Oyun kodu, mevcut veriler, imzalama ve dağıtım ayarları değiştirilmemiştir.

## Paket
- 43 menü/etkinlik görseli (Blitz, Daily, Endless, Weekly dahil)
- 25 başarım rozeti (CareerBadge.allCases)
- 10 blok materyali × 11 mevcut renk = 110 blok rasterı
- 8 kuyruk, 7 patlama, 7 alan
- Toplam 200 bireysel asset. Klasik ve Saten blokları değiştirilmez.
- Atlaslar kaynak/taşıma biçimidir; oyun içinde atlası her kare kırpma veya görüntü üretme yapılmaz.
- Klasik patlama 144×144, diğer patlamalar 160×160; kuyruklar 64×256 (parlak baş üstte); alanlar 540×960 JPEG. Bloklar 160×160 PNG. İkonlar 144×144 alpha.
- Renkler önceden raster dosyalara işlenmiştir. Crown blokları renkli merkez + sabit altın çerçeve taşır.

## Kullanım
ImageMagick 7 yalnız geliştirme sırasında gerekir. iOS uygulamasına herhangi bir kütüphane eklenmez.
```bash
bash Art/GlossyArcade/install-assets.sh
```
Araç manifestteki 200 bağımsız görüntüyü `TiltFuse/Resources/Assets.xcassets` içine yeni, benzersiz isimli imageset olarak hazırlar. Mevcut imageset'lere dokunmaz. Aynı çıktı varsa tekrar çalıştırmak güvenlidir. Sonuçları git'e ekle; kaynak atlasları build bundle'ına kopyalama (Art/ klasörü target dışıdır).

## Ad eşleştirmeleri
- Blok: `GlossyBlock{Theme}{Color}`, ör. `GlossyBlockCrystalMint`. Theme = Crystal Neon Jelly Aurora Obsidian Pearl Hologram Opal Prism Crown. Color = Mint Coral Violet Honey Blue Rose Green Orange Lime Indigo Ice. `BlockColor` UInt8 rawValue kullandığından açık switch ile eşleştir. İlk harfi büyük yaparken camelCase'in kalan harflerini koru.
- Kuyruk: `GlossyTrail{Classic|Rainbow|Comet|Electric|Borealis|Pulse|Slipstream|Solar}`
- Patlama: `GlossyBurst{Classic|Confetti|Supernova|Crystal|Lotus|Fireworks|Corona}`
- Alan: `GlossyField{Classic|Ocean|Sunset|Sakura|Orbit|Twilight|Palace}`
- Başarım: `GlossyBadge` + CareerBadge.rawValue ilk harfi büyük, ör. `GlossyBadgeFirstRush`, `GlossyBadgePersonalBest`. Kilitli ve kazanılmış hali aynı sanatı kullanır; durum metni ve opaklık ayrı.
- Etkinlik: `GlossyWeeklyButton` etiket yazısız özel buton yüzeyi. `GlossyEventZeroGravity`, `GlossyEventRainbowRush`, `GlossyEventComboMadness`, `GlossyIconHeart` (One Life), `GlossyEventSpeedStorm`, `GlossyEventBombFestival`.
- Menü: `GlossyIconBlitz`, `GlossyIconDaily`, `GlossyIconEndless`, `GlossyIconGear`, `GlossyIconFlame`, `GlossyIconStar`, `GlossyIconGift`, `GlossyIconCloudSync`, `GlossyIconStats`, `GlossyIconLock`, `GlossyIconShield`, `GlossyIconTrophy`, `GlossyIconPlay`, `GlossyIconPause`, `GlossyIconCheck`, `GlossyIconPlus`, `GlossyIconHome`, `GlossyIconRefresh`, `GlossyIconClose`, `GlossyIconBack`, `GlossyIconNext`, `GlossyIconMusic`, `GlossyIconSpeaker`, `GlossyIconBell`, `GlossyIconGlobe`, `GlossyIconInfo`, `GlossyIconTutorial`, `GlossyIconGyroscope`, `GlossyIconHeart`, `GlossyIconClock`, `GlossyIconCollection`, `GlossyIconSparkles`, `GlossyIconPrivacy`, `GlossyIconScope`, `GlossyIconProfile`, `GlossyIconFriends`, `GlossyIconField`. Mevcut beş Dock görselini yeniden üretme.
- Kaynak adlarının otoritesi manifest.tsv; scriptin ürettiği isimleri aynen kullan.

## Antigravity entegrasyon görevi — ChatGPT tarafından
Bu görevi Talha'nın ana geliştirici ajanı ChatGPT veriyor. Önce repo durumunu ve bu paketin commit'ini doğrula. Main'e push etme, TestFlight veya release başlatma. Bu asset dalından yeni `work/glossy-arcade-integration` dalı aç; mevcut main'deki başkasına ait commit'i ezme. Aşağıdaki geliştirmeleri tek entegre değişiklikte tamamla, kendi dalına commit et, SHA ve kısa raporu Talha'ya ver.

1. **Asset hazırlığı ve menüler:** Import aracını çalıştırıp 200 görüntüyü Assets.xcassets'e ekle. SwiftUI'da tek merkezi renkli resim bileşeni geliştir; sistem fonu/emoji/SF Symbols yerine bu özgün dosyalarla mümkün olan tüm menü ve oyun modu ikonlarını değiştir. Mevcut beş alt bar ikonunu, DropRush wordmark ve ModeStack'i koru. Dinamik metin, skor, erişilebilirlik label/hint, tap target ve durum davranışları değişmesin. Nadir sistem-bağlamlı kontroller için gerekli ise mevcut güvenli sistem sembolü fallback olarak kalabilir, ancak görünür normal menü ikonlarında kullanılmasın. 25 başarıma tam eşleştirme, günlük seri alevi, ödül, kilit, yıldız, ayarlar, yenileme ve benzerlerini unutma. Haftalık butonu `GlossyWeeklyButton` ile ayrı yüzey olarak kullan, yerelleştirilmiş yazıyı alt boşluğa canlı bindir; mevcut açılma koşulları, rozetler, popup ve weekly Game Center davranışını koru. Popup başlık simgesinde dönmekte olan etkinliğe bağlı özgün görsel kullan.
2. **Gerçek oyun rasterları:** `ArcadeTextures` içinde Classic/Satin'ı olduğu gibi bırak, diğer 10 tema için hazırlanan 110 dosyayı cache üzerinden hem SpriteKit hem UIKit/SwiftUI önizlemede ortak yükle. BlockNode fizik ölçüsü, match renk kimliği ve temas kutusuna dokunma, runtime renklendirme veya yeni rastgelelik yok. Tema dosyası eksikliğinin sessizce gizlenmesini engelle (geliştirme/CI asset doğrulaması; release'te güvenli bir fallback). Bir theme'nin bütün renkleri birbirinden anlaşılır olmalı. Oyun, koleksiyon ve tutorial önizlemeleri aynı rasterı kullanmalı.
3. **Kuyruk/patlama/alan:** `CosmeticArt` ve `ArcadeTextures` üzerinden tüm ilgili style'lar gerçek asset'lere bağlansın. Kuyruk animasyonunda mevcut yön, doğma/solma, hız/ömür korunmalı; patlama resmi uygun ölçekte kısa radial flash olarak gösterilebilir, aynı sprite'ı yüzlerce kez kullanarak GPU overdraw oluşturma. Efektlerde AI resmi kullanılmalı, yeni CoreGraphics prosedürel çizim yazılmamalı. Field görünümü aynı resimden önizleme ve gameplay; aspect-fill/crop ile iPad/iPhone oranlarını koru. Classic field dahil, baked grid'in üzerine ikinci güçlü grid çizme; gerekiyorsa ince oyun referans çizgileri ayrı kalabilir. Oyun mekaniği ve özel güçlerin/iPad efektlerinin hareketi değişmesin.
4. **Ana ekran konumu:** Kullanıcının güncel ekran görüntüsü ve mevcut oranları referans. Logo düz, artwork ve buton boyutları/kompozisyon aynı. Sadece ana menü grubunu dikeyde biraz aşağı kaydır. Endless devam/yeni oyun açıldığında alt bar üst kenarıyla seçenekler arasında yaklaşık 8–12 pt doğal boşluk bırak; cihaz/safe-area/landscape farklarında negatif taşma ve tıklama kesilmesi yaratma. Mevcut kısa cihaz ve Dynamic Type zorunlu scroll fallback'lerini koru. Ana menüyü yeniden ortalama, küçültme veya radikal yerleştirme yapma.
5. **Kanıt/kalite:** 200 isim/dosya eşleşmesinin tamlığı ve her enum case'i için test; tüm 11 renk, klasik/saten unchanged, tüm kuyruk/patlama/alan; cache anahtarı ve trim/padding boyutları. Menü ekranları, farklı telefon boyutları/iPad, accessibility/reduce motion, localization ve oyun içi performans özellikle kontrol edilmeli. Ekran görüntüsü ve sonuçları kaydet; mümkün olmayan gerçek cihaz testini yapılmış gibi sunma. Core tests ve build doğrulamaları korunmalı, testleri atlama/maskeleme. Harici runtime bağımlılık, network download, yeni SDK/secret, entitlements, privacy, CloudKit, ödül/ekonomi, save formatı, bundle ID, Game Center veya sürüm konfigürasyonuna dokunma. Üretim branch ve TestFlight yüklemesi ChatGPT tarafından Talha'nın onayından sonra yapılacak.
