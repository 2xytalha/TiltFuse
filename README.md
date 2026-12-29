# DropRush!

### 1.5.0 geliştirme dalı
Çalışma dalı `release/1.5.0`. [Plan](ROADMAP-1.5.0.md) · [Devir](HANDOFF.md) · [Android farkları](docs/Android-Port-1.5.0-TR.md) · [Zincir vektörleri](docs/android-puzzles-1.5.0.json).
İlk Sınırsız Akış turu tamamlanınca alt menü açılır. Diğer Oyunlar sekmesinde Zincir, Blok Ritmi ve 2048 bulunur. 2048’de yön tuşlarını kullanarak veya kaydırarak eşit sayıları birleştir. 2048’e ulaştıktan sonra rekora devam edebilirsin. Tahta ve rekor bu cihazda saklanır. Duraklatma ekranında kontrol türünü değiştirebilirsin.

2048 sıralamasına bir turda toplam 2.048 puandan itibaren girebilirsin. Blok Ritmi ayrı sıralanır. Her gün Zincir, Blok Ritmi ve 2048 görevlerinden toplam 3 DC kazanabilirsin. Her yıldız ayrıca 1 DC getirir. [Game Center ekleri](docs/gamecenter-1.5.json) iki yeni tabloyu ve altı başarımı tanımlar.

Blok Ritmi’nde parçaları sürükleyerek veya parça ve hedef hücreye sırayla dokunarak satır ve sütunları doldur. Zincir’de aynı renkteki taşları birleştirmek için bir sütuna dokun. Kuyruk bitmeden tüm tahtayı temizle. 60 bölümün zorluk işaretleri ve Remix kuralları için [sürüm geçmişine](CHANGELOG.md) bak.

![DropRush!](TiltFuse/Resources/Assets.xcassets/DropRushWordmark.imageset/DropRushWordmark.png)

DropRush! iPhone ve iPad için fizik tabanlı bir eşleştirme oyunudur. Bloğu tut, sürükle ve fırlat. Aynı renkten üç bloğu bir araya getir. Dörtlü eşleşmeyle artı şeklinde bir alanı, beşli veya daha büyük bir eşleşmeyle bütün tahtayı temizle. Cihazını eğerek yerçekimini yönlendirebilirsin.

**1.5.0 (geliştirme)** · iOS 17 ve üzeri · Swift 6 · SwiftUI ve SpriteKit · `com.talhaates.droprush`

[Değişiklikler](CHANGELOG.md) · [Geliştirme ve test durumu](DEVELOPMENT_STATUS.md) · [Apple hazırlığı](docs/Apple-1.3.0-TR.md) · [Gizlilik](docs/Privacy-Policy.md) · [Görsel kimlik](docs/DropRush-Brand.md) · [Android portu ve eşdeğerlik testleri](docs/Android-Port-1.4.1-TR.md)

## Oyun

| Mod | Hedef |
| --- | --- |
| Sınırsız Akış | Beş canla olabildiğince uzun oyna. Kaydettiğin tura aynı cihazda devam et. |
| 2 Dakikalık Blitz | İki dakikada en yüksek puanı topla. Kombolar ve Fever ile süre kazan. |
| Günlük Meydan Okuma | Herkes için aynı sıradaki 100 bloğu bitir. Arkadaşlarınla karşılaştır ve o günün mücadelesini paylaş. |

**Haftalık etkinlik** her pazartesi 00.00 UTC’de değişir. Altı temel etkinliğin 12 haftalık döngüsünde üç Remix haftası bulunur. Turlar iki dakikadır. Üç hedef kademesi Bronz, Gümüş ve Altın olarak gösterilir. Ana menüden haftanın rekorunu, ödülü ve kalan süreyi takip edebilirsin.

**Koleksiyon** bölümünde blokları, kuyrukları, patlamaları ve oyun alanlarını ayrı ayrı seçebilirsin. Ömür boyu kazandığın yıldızlar, DC harcadığında azalmaz. Kozmetikler fiziği, puanlamayı veya gelecek blokları etkilemez.

**Kariyer** bölümünde kalıcı seviyeni, 31 başarımı ve yalnızca bu cihazdaki oyun istatistiklerini görebilirsin. Türkçe, İngilizce, Almanca, Fransızca, İspanyolca, Japonca ve Portekizce desteklenir. Reklam, gerçek parayla satın alma veya harici analiz SDK’sı yoktur.

## Kayıtlar ve iCloud

**Kariyer → iCloud eşzamanlama** başlangıçta kapalıdır. iCloud’u açtığında yıldızlar, açılan kozmetikler, kariyer, başarımlar, görevler, seriler ve rekorlar aynı hesabın cihazları arasında birleştirilir. Yarım kalan Sınırsız Akış turu, etkin görünüm, ayarlar ve istatistikler cihazda kalır.

İlk bağlantıdan önce yerel bakiyeni harcayabilirsin. Hesap bağlandıktan sonra normal satın alımlar eşzamanlamayla doğrulanır; doğrulanmış hesapta bağlantı kesintisi olursa sınırlı küçük satın alımlar daha sonra eşzamanlanabilir. [Ekonomi ve kayıt kuralları](docs/Integration-1.4.0-TR.md) birleştirme sınırlarını açıklar.

## Derleme ve test

1. `TiltFuse.xcodeproj` dosyasını Xcode’da aç. Projenin ve şemanın teknik adı `TiltFuse` olarak korunur. Kaynak klasörü `TiltFuse/`, giriş ayarları `Config/` içindedir. Harici paket kurulumu gerekmez.
2. macOS üzerinde Xcode 26.3, iOS 26.2 SDK ve Swift 6.2.x ile proje kökünde `RUNNER_TEMP="$(mktemp -d)" bash ci/verify.sh` çalıştır. Bu adım çekirdek testlerini, dağıtım betiklerinin sözdizimini, kimlikleri, ses dosyasını ve gizlilik bildirimini denetler.
3. `release/1.5.0` dalındaki [Progression checks](.github/workflows/progression-checks.yml) ayrıca iOS hedefini katı eşzamanlılık kontrolleriyle derler, Release bağlantısını sınar ve Game Center görsellerini üretir. Simülatör adımı iPhone ve iPad’de geçici kaynak kopyasını kullanır. Test kodu dağıtım hedefine girmez.
4. Fiziksel cihaz, iCloud ve Game Center kontrolleri için [test listesini](docs/Progress-1.3.0.md#cihaz-kontrolleri) kullan. Gerçek koşu sonuçları ve açık maddeler [durum dosyasında](DEVELOPMENT_STATUS.md) tutulur.

## Dağıtım

`main` dalına her gönderim [TestFlight iş akışını](.github/workflows/testflight.yml) otomatik başlatır. Bu dalı yalnızca sürüm kontrolleri ile [Apple ayarları](docs/Apple-1.3.0-TR.md) doğrulandıktan sonra güncelle. Sürüm dalının testleri uygulamayı imzalamaz, IPA üretmez ve Apple’a göndermez. Yapı numarası TestFlight iş akışının koşu numarasından otomatik hesaplanır. İmzalama anahtarlarını ve profilleri depoya ekleme.

## Önceki sürümler

Aşağıdaki kayıtlar ilgili sürümlerin yayımlandığı dönemdeki davranışı anlatır. [İlk teknik brif](docs/TiltFuse-Modular-Tech-Spec.md) projenin başlangıç tasarımını içerir.

## v1.0.0 · İlk final sürüm

- iPhone ana ekran adı **DropRush!**; kalıcı Bundle ID `com.talhaates.droprush`; sürüm 1.0.0, build 40. Eski geçici Bundle ID'li test sürümünün kayıtları otomatik aktarılmaz.
- Üç oyun modu, Game Center istemcisi, günlük görevler, beş blok teması, ses/titreşim ayarları ve adaptif performans korunur.
- İmzasız IPA, SHA-256 özeti ve sürüm notları [Releases](https://github.com/2xytalha/TiltFuse/releases) alanında yayımlanmak üzere CI tarafından hazırlanır. Apple tarafında imzalama ve Game Center kurulumu ayrıca gereklidir.
- Sistem çalışma süresi API'si için gerekli gizlilik manifesti gerekçesi eklendi; Hakkında menüsünde yedi dilde gizlilik açıklaması ve imzalı build için yapılandırılabilir politika bağlantısı bulunur. [Gizlilik politikası](docs/Privacy-Policy.md) ve [Apple kurulum kılavuzu](docs/AppStore-Setup.md).

## v0.20.0 · Performans, pil ve uzun oturum dayanıklılığı

- Normal koşullarda 120 FPS hedefi, mevcut physics/score kuralları ve görsel efektler korunur. iOS Düşük Güç Modu veya ciddi/kritik ısı durumunda 60 FPS hedefi, daha az cam parçacığı ve daha seyrek arka plan güncellemesi uygulanır; düşüş şeridi, sesler ve titreşimler korunur. Sistem normale döndüğünde tam kalite geri gelir.
- Eşleşme taramasında yalnız aynı renkli yakın adayların geometrisi hesaplanır. Tamamen aynı konum/açı/temas verisinde önceki graf tekrar kullanılır; 60 Hz tarama, anlık temaslar, fuse süresi ve tüm eşleşme eşikleri değişmez.
- Poligon hesaplamasındaki geçici diziler ve tekrarlanan karekökler azaltıldı. Zorluk profili yalnız oyun saniyesi değişince hesaplanır; puan, kombo, tilt ve süre kuralları değişmez.
- Pause olaylarında aynı başarılı Endless kaydı tekrar diske yazılmaz; 2 saniyelik aktif checkpoint korunur. Bozuk ve büyük kayıt dosyaları sınırlı okunur. Çıkış/yeniden başlatmada eski sahne, temaslar, aksiyonlar ve parçacıklar temizlenir. Uygulama pasifken ses oturumu bırakılır.
- Saf Swift testlerinde önceki algoritmaya karşı 800 döndürülmüş geometri ve 120 tahta grafı karşılaştırması, 45 dakika simüle edilen saat/sabit tahta taraması, pause ve güç politikası kontrolleri eklendi. Fiziksel cihazda gerçek FPS/pil/ısı ölçümü yapılmadı.

## v0.19.0 · Blok koleksiyonu ve günlük görevler

- Beş sembolsüz blok teması: Klasik (ücretsiz), Saten (2 yıldız), Kristal (5), Neon (9), Jöle (15). Temalar aynı renk kimliklerini ve fizik ölçülerini korur. Oyun, sıradaki blok, eğitim ve koleksiyon aynı önbelleğe alınmış görselleri kullanır.
- Her UTC gününde üç mini görev: eşleşme/blok temizleme, özel patlama/kombo ve skor kazanılan bitmiş tur. Hedefler güne göre dönüşür; tüm oyun modlarındaki gerçek skor olayları sayılır. Tamamlanan her görev bir yıldızı otomatik kazandırır; yıldızlar harcanmaz.
- Görev ilerlemesi, yıldızlar ve seçili tema cihazda ayrı bir kayıt olarak saklanır. Günlük sayaç 00:00 UTC'de yenilenir; eski günlere geri dönülmesi tekrar ödül vermez. Öğretici, aşama temizliği ve yarıda bırakılan turlar tamamlanmış tur sayılmaz.
- Blok sembolleri, SpriteKit sembol katmanı, HUD/öğretici sembolleri ve sembol ayarı kaldırıldı. Titreşim ayarı korunur. Game Center sıralamaları ve oyun ekonomisi değişmedi.
- Koleksiyon çevrimdışı, cihaz bazlı ve kozmetiktir; Game Center cihazlar arası tema/görev senkronizasyonu yapmaz.

## v0.18.0 · Game Center ve global sıralamalar

- Ana menüden Endless Flow, 2-Minute Blitz ve Daily Seed için ayrı global/arkadaş sıralamaları, kişisel sıra ve cihaz rekoru.
- Tamamlanan turların pozitif skorları Game Center oturumu açıkken otomatik gönderilir; bağlantı hatalarında hesap bazlı bekleyen skor kuyruğu kullanılır.
- Daily Seed günlük sıralaması UTC 00:00'da yenilenen recurring leaderboard kullanır; önceki güne ait skorlar yeni güne taşınmaz.
- Yedi dil, mevcut çevrimdışı oyun ve yerel rekorlar korunur. Game Center capability, imzalama entitlements ve CI kontrolleri eklendi.
- Canlı sıralamalar için Apple tarafında [Game Center kurulumu](docs/GameCenter-Setup.md) gereklidir. İmzasız IPA tek başına Game Center erişimini doğrulamaz.

## v0.17.0 · Endless devam etme ve oyun cilası

- Endless Flow, her iki oyun saniyesinde ve duraklatma/arka plan/ana menü geçişlerinde atomik bir cihaz kaydı oluşturur. Skor, canlar, kombo, zaman, sıradaki renk, blok konumları/hızları, aşama ve bonus takvimleri korunur. Uygulama zorla kapatılırsa en son başarılı kayıt kullanılır. Tutulan blok tekrar açılışta serbest bırakılır. Yeni oyun veya oyun sonu önceki kaydı değiştirir/siler; Blitz ve Daily Seed kaydı etkilemez.
- İlk aşamada 45–60 saniyede Freeze, orta aşamada 25–40 ve zor aşamada 20–30 saniyede Freeze veya Renk Bombası. Anti-Gravity artık yok. Blitz ve Daily Seed mekanikleri korunur.
- On bir renge özgü semboller, sonraki blok önizlemesi ve öğreticiye yansır. Ana menü ve Pause ayarlarından semboller ve tüm uygulama titreşimleri kapatılabilir.
- Game Over ekranında final skor ve en iyi kombo korunur; eski süre kartı yerine modun rekoru gösterilir. Rekor kırıldığında kısa, hareketi azalt tercihine uyumlu kutlama oynar.

## v0.16.1 · Bonus Fly-by ve aşama cilası

Oyun süresiyle ilerleyen fırsatlar 25–40 saniye aralıklarla belirir. Canlı, opak bonus ikonları 3,4 saniyelik bir yay çizerek arkalarında incelen bir renk şeridi bırakır. Duraklatma bütün bonus sürelerini ve ikon konumunu korur. Hareketi azalt ayarında ikon kenara sabitlenir ve kuyruk gizlenir.

- **Endless Flow:** Orta aşamadan (seviye 11, 03:20) itibaren Renk Bombası tüm mevcut blokları tek renge çevirir; doğrudan skor vermez veya tahta silmez. Mevcut kümeler oyuncunun blok hamlesini veya yeni bir fiziksel birleşmeyi bekler, ardından normal eşleşme kuralları işler. Freeze 7 saniye yeni blokları, yönlendirilmiş düşüşleri ve zorluk sayacını bekletir. Anti-Gravity 6 saniye yerçekimini %25'e indirir, mevcut blokları dalgalandırır ve yeni blok üretimini durdurur.
- **2-Minute Blitz:** +5 saniye değişmedi. Frenzy 10 saniye boyunca eşleşme ve özel patlama puanlarını üçe katlar. Fever kuralları korunur.
- **Daily Seed:** Bonus yoktur. Günlük renk sırası, rekor anahtarı ve V1 kuralları korunur.
- **Aşama geçişleri:** Yalnızca Kolay → Orta ve Orta → Zor geçişlerinde puan/can değiştirmeden tahta parçacıklar ve şok dalgasıyla temizlenir. 4,5 saniyelik hazırlık süresince yeni aşama ve çarpan gösterilir. Normal seviyeler sessizce ilerler.
- **Pause:** Skor ve süre bilgisi eski dil satırının yerini aldı. Dil seçimi yalnız ana menü ayarlarında bulunur.

Cihaz testi için Blitz'te ilk 40 saniye içinde fırsat ikonunu yakala veya kaçır. Aktif güç sırasında duraklatıp devam et. Endless'te 03:20 geçişinden sonra ilk fırsatı bekle. Bir güç aktifken menüye dön ve yeni turda sıfırlandığını doğrula.

## v0.13.0 · Daily Seed

Günün 100 bloğuyla en yüksek skoru hedefle. Günlük oyun çevrimdışı çalışır, sınırsız tekrar oynanabilir ve 00.00 UTC’de yenilenir. Gün değişirken açık olan tur başladığı güne aittir. Yeniden başlatılan tur güncel tarihi kullanır.

- Başlangıçta dört renkli dört sabit blok vardır. Aynı günün açılış düzeni ve sonraki 100 rengin sırası herkes için aynıdır. Fırlatma ve eğim hareketleri, açık şeritler ve fizik sonuçları oyuncuya bağlıdır.
- Her 1,25 oyun saniyesinde bir yeni blok gelir. Şeritler doluysa veya özel bir patlama sürüyorsa sıra kaybolmadan bekler. Yardım ağırlıkları, aşama geçişleri, canlar ve Fever bu modda kullanılmaz.
- Kombo penceresi 3 saniyedir. Dörtlüde Cross Blast, beş ve üstünde Board Clear geçerlidir. Çizginin üzerinde kalan blokları kurtarmak için 3 saniye vardır. Yüzüncü bloktan sonra son eşleşmelere 3 oyun saniyesi tanınır.
- Tur bittiğinde tamamlanan ve taşma ile sona eren oyunların en iyi skoru, tarih ve kural sürümüne göre cihazda saklanır. Erken çıkış ve yeniden başlatma günlük rekoru değiştirmez.
- **Skoru Paylaş**, ekran görüntüsü almadan tarih, skor, en iyi kombo, blok sayısı, sonuç ve kural sürümünden bir kart üretir. Paylaşım yalnızca oyuncunun seçimiyle yapılır.

Cihaz kontrolü için Daily Seed’i iki kez açıp ilk renklerle açılış düzenini karşılaştır. Duraklatıp devam ettiğinde sıradaki renk ve sayaç korunmalı. Tur sonunda **Skoru Paylaş** ile kartı ve cihazın paylaşım ekranını kontrol et.

## v0.2.0 · Oynanış prototipi

Blokları tek parmakla tutup herhangi bir yöne fırlat. Aynı renkli üç veya daha fazla temas eden blok birlikte patlar ve puan kazanılır. 4.2 saniye içinde yeni bir eşleşme kombo çarpanını yükseltir. Her patlama kısa bir 35 ms fizik duruşu üretir. Yukarıdan tek yeni blok iner; hedef aralık 1.65 saniyeden 1.0 saniyeye kademeli düşer. Bu test yapısında Fuse Window ve tam Endless oyun sonu sistemi henüz yoktur.

## v0.3.0 · Oyun hissiyatı

- Core Haptics ile hafif yakalama, fırlatma gücüne bağlı altı transient seviyesi ve kombo büyüklüğüne bağlı patlama desenleri.
- 12 yeniden kullanılabilir renkli parçacık yayıcısı. Blok görseli kısa bir süre küçülerek parçalanır, fiziksel gövde ve puan işlemi hemen tamamlanır.
- Kamera sarsıntısı normal patlamada hafif, ×2 ve ×3 üstünde daha güçlüdür. Fırlatma örnekleri kamera hareketinden arındırılır. Sistem hareketi azalt tercihi sarsıntıyı kapatır.
- Yerçekimi 9.8'den 7.056'ya (−%28) indi. Üstten bırakılan ve henüz temas etmemiş blokların uzun düşüş hızı ayrıca önceki teorik hızın %72'sinde sınırlandırılır. Atış ve şok impulsları korunur.

Gerçek dokunsal hissiyat ve düşüş süresi fiziksel iPhone testinde değerlendirilmelidir. Ses sentezi, Fuse Window ve zorluk sistemi sonraki aşamalardadır.

## v0.3.1 · Duran bloklarda eşleşme

- 40 → 47 sahne birimli fizik gövdesi (+%17.5), 38 → 45 görsel yüz.
- 4.5 birim gerçek çokgen yüzey toleransı ve 20 Hz yeniden kurulan temas grafı. Duran kümeler çarpışma bildirimi olmadan da bulunur. Hareketli veya uykuya geçmemiş yakın çiftler için 45 ms kalıcılık kontrol edilir.
- Yeni gerçek temaslar düzenli taramayı beklemeden mevcut geometriyle birleştirilir. Ayrılmış çiftler, eldeki blok ve emekli blok kimlikleri eşleşme oluşturmaz.
- Başlangıç konumları, spawn alanı ve parmak sınırları yeni boyuta uyarlandı. Yerçekimi, atış, titreşim ve kombo kuralları korunur.


## v0.4.0 · Kontrollü tempo
- Dört farklı renkte, rastgele dağılmış zemin bloğuyla başlangıç.
- 2.6 saniyelik tekil spawn takvimi; patlama, duraklama veya dolu bir şerit toplu telafi spawn'ı oluşturmaz.
- Yeni blokların hedef iniş hızı 240 sahne birimi/s; temas öncesi yumuşak frenleme. Tutulan ve fırlatılan bloklar normal fiziklerini korur.
- 7.5 birim çokgen yüzey toleransı, 30 Hz tarama ve 30 ms yakınlık doğrulaması.
- 4.2 saniyelik kombo penceresi. Prototip güvenlik sınırı: 36 canlı blok; yer açılamazsa spawn atlanır.


## v0.4.1 · Arcade tempo kalibrasyonu
- 1.65 saniye hedef tekil spawn aralığı. Önceki blok hâlâ kontrollü inişteyse sıradaki spawn iniş tamamlanana kadar ertelenir.
- İniş 220 sahne birimi/s ile başlar, 260 birim/s² ivmeyle 430 birim/s üst sınırına kadar hızlanır. Temas öncesi kısa frenleme korunur.
- Yan yana ve alt alta bloklar için 9.5 birim yüzey toleransı, köşelerde 7.5 birim. 60 Hz tarama, yakınlık bekleme süresi kaldırıldı.

 
## v0.5.0 · Dinamik zorluk ve kristal ses
- Seviye = 1 + max(skor / 2.500, aktif oyun süresi / 30 saniye), tam sayıya aşağı yuvarlanır ve 12 ile sınırlandırılır. Duraklatma ve hitstop ömrü ilerletmez.
- Tekil spawn hedefi 1.65 → 1.0 sn, iniş başlangıç hızı 220 → 352, ivme 260 → 502, azami hız 430 → 694 sahne birimi/s (ivme için /s²). Yeni gelen bloklar seviyelerini spawn anında alır; eldeki ve atılan blokların fizik değerleri korunur.
- Dört başlangıç bloğunda üç renk (mint, coral, violet); 5.000 puanda honey, 12.500 puanda blue açılır. Üst panel mevcut seviyeyi ve renkleri gösterir.
- Harici dosya gerektirmeyen üç kısa PCM kristal patlama sesi, AVAudioPlayer ile önceden hazırlanmış iki seslik eşzamanlı çalma sınırı. iOS sessiz moduna uyar, duraklatıldığında ses kesilir.

 
## v0.6.0 · Tilt kimliği
- Blok fizik kenarı 47 → 64 (+%36,2), görsel kenar 45 → 62 (+%37,8). Dört başlangıç bloğu, tutma sınırları ve spawn şeritleri yeniden düzenlendi.
- CoreMotion 60 Hz portre eğimi: sağa/sola yatırma yerçekiminin yönünü değiştirir. Duran bloklar uyandırılır; kontrollü inen bloklar aynı eğimle yana sürüklenir. Sensör yoksa dikey yerçekimi korunur; duraklama ve arka planda sensör durur.
- 20.000 puanda pembe, 30.000 puanda lime yeşili, 45.000 puanda turuncu açılır. Mevcut renkler daha güçlü kontrast için kalibre edildi.
- 44,1 kHz kristal patlama sentezi: güçlü kısa gövde, çoklu kırılma darbeleri, parlak rezonanslar, kontrollü dijital pik ve iki seslik karışım sınırı. Sessiz mod davranışı korunur.

 
## v0.7.0 · Agresif arcade ölçeklendirmesi
- Skor/aktif süre seviyesi 81'e kadar yükselir. Hedef spawn aralığı 1.65 → 0.22 saniye; 150.000 puanda seviye 61, 1.120 pt/sn başlangıç hızı, 2.540 pt/sn² ivme, 2.350 pt/sn nominal azami hız.
- Seviye 13 ve 33'te aynı anda kontrollü inebilen blok sayısı sırasıyla iki ve üç olur; her spawn aralığında yalnızca bir blok yaratılır. Dolu şeritler ve 36 canlı blok güvenlik sınırı korunur.
- Renk açılışları: 5.000 sarı, 12.500 mavi, 25.000 pembe, 50.000 yeşil, 80.000 turuncu. Böylece renk ilerlemesi daha uzun sürer.
- Kullanıcı tarafından sağlanan özgün 44,1 kHz stereo, 1,48 saniyelik glass.wav doğrudan AVAudioPlayer üzerinden çalınır. Sentez kaldırıldı; kontrollü ses karışımı ve sessiz mod korunur.
- CI kaynak WAV'ın SHA-256 değerini ve IPA içerisindeki sesin aynı dosya olduğunu kontrol eder.

## v0.8.0 · Hayatta kalma döngüsü ve HUD
- Beş can, üst kırmızı tehlike bandı, fiziksel tavan teması ve yeni temas başına hasar. Aynı anda temas eden bloklar tek hasar üretir; 0.9 sn dokunulmazlık ve bölgede kalıcı yığılma için 3 sn tekrar hasar süresi. Yeni doğan bloklar bandı terk edene, yukarı fırlatılana ya da üstte yığılıp durana kadar korunur.
- Beşinci hasarda fizik ve spawn durur. Final skor, cihazda saklanan en yüksek skor, yeniden oyna ve duraklatma katmanları. Alt test kontrolleri kaldırıldı; oyun sahnesi telefonun kullanılabilir portre alanına uyarlanır.
- Üç parçalı smoothstep zorluk eğrisi: 0–50k sakin, 50–150k orta, 150–200k ileri. Hedef spawn 1.65 → 0.62 sn; başlangıç hızı 220 → 520, ivme 260 → 900, nominal azami hız 430 → 1050. En fazla iki eşzamanlı kontrollü iniş.
- Sekiz renk açılışı, CoreMotion, fırlatma, kombo süresi ve özgün glass.wav korunur.

### v0.8.1 — Full-cluster matches

Connected same-color blocks remain eligible during a brief fusion window. A cluster detonates after 300 ms without membership changes, or after 750 ms at most, with all currently connected members. A broken cluster below three cancels its fuse. A subtle outline marks the active fuse.

Cluster scoring is 100 points per block, multiplied by 1 for three, 2 for four, and 3 for five or more. Existing cascade combo multipliers apply on top. Four-block bursts display `+Combo!`; larger clusters display `×3!`. Separate clusters are scored independently, even if detonated on the same frame.

## v0.9.0 · Endless Flow controls and recovery

- Pause settings save tilt on/off and one of three sensitivity levels. Recenter samples the next stable device pose after resuming.
- A double shake or the Karıştır button lifts eligible blocks and starts a shared eight-second cooldown in active gameplay time.
- At 70% board occupancy, the next two successful spawns give colors of existing isolated pairs a 1.275 weighted chance. Falling to 65% rearms the trigger.
- A throw aimed at an unobstructed same-color pair can receive a single correction in the final 15% of its predicted approach, capped at 4° without increasing its speed.

## v0.9.1 · Phase 1 balance

- Speed now follows the displayed level, advancing every 20 active seconds or 2,500 points. Spawn intervals taper from 1.65 to 0.46 seconds.
- The shake gesture and Karıştır button are temporarily inactive.
- Nearby blocks of the same color attract. A recent same-color collision briefly damps any separation, giving a real three-block match time to settle. Two blocks do not score.
