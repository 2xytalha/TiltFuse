# DropRush! sürüm geçmişi

## 1.5.0

- Blok Ritmi ve 2048 için ayrı sıralamalar eklendi. 2048'de giriş eşiği tur başına 2.048 puan. İlk üç oyuncunun yanında altın, gümüş ve bronz kupalar görünür.
- 2048 tahtası büyüdü. Puan artışı tahtanın üzerinde görünür. Duraklatma ekranında Tuşlar, Kaydırma veya Her ikisi seçilebilir.
- Altı yeni başarımla toplam 31 başarım var. Üç ek günlük görev, günde 3 DC kazandırabilir. Eski bakiye DC olarak devam eder ve toplam yıldızlar harcamadan etkilenmez.

- İlk tur bitene kadar alt çubuk gizlenir. İlk ziyaret yıldızı ana menüye dönüşte verilir.
- Diğer Oyunlar’a 2048 eklendi. Sabit 4×4 tahtada aynı sayıları kaydırarak birleştirebilir, 2048’e ulaştıktan sonra oynamaya devam edebilirsin. Tur ve rekor cihazda otomatik kaydedilir. Yakında kartı 2048’in altında kalır.
- Sınırsız Akış ve Blitz’ten deneysel özel taşlar kaldırıldı. Dörtlü artı ve beşli temizleme korundu.
- Zincir’de 60 çevrimdışı bölüm, düşüş ve zincirleme eşleşme animasyonları bulunur. Tekrar Dene yalnız kaybedince, Sonraki Bölüm kazanınca görünür. Her bölüm ilk çözümde bir yıldız kazandırıyor.
- Altı haftalık etkinlik türü korunuyor. 12 haftalık döngüde üç hafta iki kural birlikte oynanıyor. Bu haftalarda eski sürümlerle skor karşılaştırması kapalı.
- Ödüller altında Koleksiyon ve Günlük Görevler birleştirildi. Ses paketleri kaldırıldı.
- Blok Ritmi’nde sabit 8×8 tahtaya sürüklenen parçanın yerleşeceği hücreler ve temizlenecek çizgiler önceden görünür. Kombolar, ışık dalgaları ve rekor kutlamaları eklendi.
- Zor bölümler haritada ve önceki zafer ekranında alevle gösterilir. Yeni bölüm dağılımı aralarda daha kısa bulmacalar sunar.
- Blok Ritmi’nin yeni üçlüleri oynanabilir bir dizilime sahip. Taşlar parmağın biraz daha üstünde. 13 özgün etkileşim ve ödül efekti eklendi.
- Üç yan oyunun duraklatma menüsünde ses, titreşim, renk sembolleri ve oyun bilgileri bulunur. Renk sembolleri titreşimle aynı ayar kartında. Diğer Oyunlar başlığı sekmelerle hizalandı ve seviye ile rekora yıldız ve kupa eklendi.
- Aşağıdaki 1.4.2 değişiklikleri bu sürüme dahildir. Ayrı 1.4.2 yayını yok.

## 1.4.2 — Yayın güvenliği ve erişilebilirlik

- Güncel menü açılış kuralları ve inci navigasyonu CI kontrollerine dahil edildi.
- Dağıtım paketinin Production CloudKit yetkisi yükleme öncesi kontrol edilir.
- Mevcut 32 saniyelik müzik AAC olarak paketlenir; düşük gecikmeli efektler WAV olarak korunur. Ses kesintisi ve kulaklık bağlantısı değişiminde oynatma durumu eşitlenir.
- Renk ayırt etme sembolleri, rekor paylaşım kartları, kısa ilk öğretici ve bağlamsal rehberler; bellek uyarısında kullanılmayan doku önbelleği temizlenir. ModeStack 1.6 MB’dan 475 KB’a küçültüldü.
- Skor gönderiminde savunmacı üst sınırlar, HUD yazı ölçeklemesi ve güvenli indeksleme. Mevcut kayıt ve oyun kuralları korunur.

## 1.4.1 — Menü ve performans güncellemesi (sürüm adayı)

- Ana ekran, oyun modları ve ilerleme kısayolları olarak yeniden düzenlendi. Mevcut canlı palet korunarak Blitz'in turuncu görünümü geri getirildi; tüm menü yazıları açık yüzeylerde aynı koyu mürekkep paletini kullanıyor.
- Kademeli açılış, bildirim rozetleri, yedi dil ve kaydedilen Sınırsız Akış turuna devam etme korundu. Dar ekranlarda ve büyük erişilebilirlik yazılarında tek sütun; geniş ekranlarda daha geniş yerleşim.
- Temas geometrisindeki geçici tahsisler azaltıldı, özel güç simgeleri önbelleğe alındı, kuyruk ve patlama kaynaklarının temizliği güçlendirildi. Patlama havuzu yoğun eşleşmeler sırasında yeni tahsis yapmaz.
- Geometri eşdeğerliği, kare-zamanı ve donma/süre davranışı için regresyon kontrolleri genişletildi. Fiziksel iPad ve gerçek cihaz performans ölçümü henüz yapılmadı.
- Oyuncu ekonomisi, kayıtlar, CloudKit davranışı ve gizlilik uygulamaları değişmedi.

## 1.4.0

- Daha sade ana menü, sabit geri dönüş düğmeleri, mevcut paletten daha canlı butonlar ve dört bildirim rozeti.
- Kariyer başlangıçtan itibaren açık; ilk yıldızla Koleksiyon, üç tamamlanan turla Haftalık etkinlik açılır. Mevcut oyuncular erişimlerini korur. Eğitimde yıldız, görev ve koleksiyon tanıtılır.
- Akşam seri hatırlatması, azaltılmış bildirim sıklığı ve uygun bir anda ikinci izin ön ekranı; gece Blitz hatırlatması kaldırıldı.
- Her beş kariyer seviyesinde bir yıldız, 25/50/75/100. seviyelerde profil çerçevesi; haftalık Bronz/Gümüş/Altın kademeleri ve tekrar ödülü.
- Zor zincir görevi 7 yerine 6; ilk sıralamalı haftalık dönem 28 Aralık 2026 00.00 UTC.
- iPad kuyruk ve özel güç izleri için ölçeğe uyumlu çizim; profil veri dışa aktarma kaldırıldı.
- İsteğe bağlı iCloud için doğrulanmış hesaba ait sınırlı ertelenmiş satın alımlar ve eski kayıtların okunması. Aynı hesabın tüm cihazlarında 1.4.0 kullanılması önerilir.

Fiziksel cihaz ve Apple servisleri doğrulaması bekliyor. [Geliştirme durumu](DEVELOPMENT_STATUS.md).

## 1.3.0

Sürümün test ve dağıtım durumu [DEVELOPMENT_STATUS.md](DEVELOPMENT_STATUS.md) dosyasında izlenir.

### Bir tur daha

- Sınırsız Akış ve Blitz’te kişisel rekora yaklaşırken ilerleme çubuğu renk değiştirir. Rekoru geçtiğinde kısa bir kutlama ve ses çalar. Oyun devam eder.
- Tur sonunda skor, rekor ve en iyi kombo ile birlikte bir sonraki hedefi, kazanılan yıldızları, görev ilerlemesini ve yakınındaki kozmetik ödülü görebilirsin. **Yeniden oyna** düğmesi ilerleme kartlarının üstündedir.
- Yeni Sınırsız Akış turlarında ilk bonus yaklaşık 60–80 saniyede gelir. Renk Bombası 5. seviyede açılır. Dondurma en erken 26. seviyede gelir. Orta aşama 150, zor aşama 600 saniyede başlar. Sıradan seviye artışları tahtayı kesintiye uğratmaz.
- Eski sürümden devam eden tur kendi seviye süresini korur. Bildirim izni için anlamlı bir ödül, tamamlanan günlük mücadele veya mevcut rekorun geçilmesi beklenir. Gece hatırlatmaları ve uygulama içi yönlendirmeler korunur.

### Koleksiyon ve yıldızlar

| Kategori | Yeni görünümler |
| --- | --- |
| Bloklar | Obsidian, Pearl, Hologram |
| Kuyruklar | Rainbow, Comet, Electric |
| Patlamalar | Confetti, Supernova, Crystal |
| Oyun alanları | Ocean, Sunset, Sakura |

- Dört bölümde hareketli önizlemeler bulunur. Yeni görünümler 20, 35, 60 veya 100 yıldızdır. Daha önce açılan temalar ve kazanılan yıldızlar korunur.
- Kolay, orta ve zor görevler 1, 2 ve 3 yıldız verir. Günlük giriş ve üç görevi birlikte tamamlama birer yıldız daha kazandırır. Standart toplam **8 yıldız**. Uçan yıldız ve tek seferlik seri ödülleri ayrıdır.
- Üçüncü günde 5 yıldız, yedinci günde Aurora, 14. günde özel kuyruk, 30. günde özel blok, 60. günde özel patlama ve 100. günde dört parçalı set açılır. Ayda bir kez kaçırılan tek günü seri koruması karşılar.

### Kariyer ve arkadaşlar

- Geçici oyun seviyelerinden bağımsız 100 kariyer seviyesi, altı unvan ve 25 başarım eklendi. Başarımlar yerel olarak ilerler ve Game Center’a eşzamanlanabilir.
- Günlük Meydan Okuma’da aynı 100 blokluk sıra korunur. Tamamlama serisi, arkadaş karşılaştırması, dünkü dünya sıralaması, paylaşım kartı ve aynı güne davet bağlantısı eklendi.
- Profilde öğretici durumu, ortalama tur süresi, mod tercihleri, Sınırsız Akış kayıpları, tekrar oynama ve 1, 7, 30. gün dönüşleri görünür. Bu özet yalnızca o cihazdaki oyunları kapsar.

### Haftalık etkinlikler ve kayıtlar

- Pazartesi 00.00 UTC’de yenilenen altı etkinlik eklendi. Zero Gravity, Rainbow Rush, Combo Madness, One Life, Speed Storm ve Bomb Festival çevrimdışı da oynanabilir. Her etkinliğin bir kozmetik ödülü vardır. Haftalık global sıralama Game Center kullanır.
- Sıfır yerçekimi yalnızca ilgili haftanın kuralıdır. Ana modların bonus havuzu ve Daily Seed dizisi korunur.
- İsteğe bağlı özel iCloud eşzamanlaması, çakışma denetimli yıldız harcamaları ve JSON dışa aktarma eklendi.
- Periyodik Sınırsız Akış kayıtlarının kodlanması ve yazılması oyun döngüsünden ayrıldı. Duraklatma, devam etme ve silme aynı sırayı izler. Parçacık ve kuyruk kullanımı sınırlandırıldı. Görev ilerlemesi her eşleşmede tüm geçmişi yeniden yazmaz.
- Yeni ekranlar ve içerikler yedi dilde hazırlandı. Uygulama adı, simgesi, logo, Bundle ID ve üç ana mod korundu.

## 1.0.0 ve öncesi

[1.0.0 sürüm notları](docs/releases/v1.0.0.md) · [Önceki değişiklikler](README.md#önceki-sürümler)
