# DropRush! 1.3.0 · Oyuncu ilerlemesi

## Yerel kayıt ve geçiş

| Veri | Davranış |
| --- | --- |
| Koleksiyon | `tiltfuse.collection.v1` kaydı korunur. Yeni kayıt `tiltfuse.collection.v2` altında tutulur. Gün içinde değişen üç sayaç için küçük bir ara kayıt kullanılır. |
| Eski görevler | Önceden tamamlanan görevler aynı sırada tamamlanmış kalır. Alınmış bir yıldızlık ödül ikinci kez ödenmez. Değişen hedeflerin kısmi ilerlemesi mümkün olduğunda yeni hedefe uyarlanır. |
| Yıldızlar | Eski yıldızlar ömür boyu toplamda ve başlangıç bakiyesinde korunur. Harcama yalnızca bakiyeyi düşürür. Fiyat değişirse geçmişte ödenen tutar değişmez. |
| Sınırsız Akış | `endless-v1.json` ve şema 1 korunur. Eski turlarda 20 saniyelik, yeni turlarda 15 saniyelik seviye adımları kullanılır. Tur içi kariyer sayaçları ve kazanılan yıldızlar devam kaydındadır. |
| Rekorlar | Endless ve Blitz mevcut anahtarları kullanır. Daily Seed günün, etkinlik o haftanın pazartesi tarihinin anahtarını kullanır. |
| Cihaz özeti | Öğretici, modlar, ortalama süre, kayıp seviyeleri, tekrarlar ve ilk kayıttan sonraki 1, 7, 30. UTC günlerinde dönüşler saklanır. Özet dizini yedekleme dışında tutulur. Toplu oyuncu analitiği üretilmez. |

Sahne yalnızca alan değerlerinin kopyasını alır. Periyodik kayıt en sık iki saniyede bir aynı seri kuyruğa iletilir. JSON kodlama ve atomik dosya yazımı kare güncellemesini bekletmez. Duraklatma, dosyayı okuma ve tur sonunda silme aynı kuyrukta önceki işlemlerin bitmesini bekler. Böylece bekleyen eski bir kayıt, bitmiş bir turu geri getiremez.

## Ödüller

Gün başlangıcı 00.00 UTC’dir. Kolay, orta ve zor görevler sırasıyla 1, 2 ve 3 yıldız kazandırır. Günlük giriş ve üç görevi bitirme birer yıldız ekler. Sınırsız Akış’taki uçan yıldız günde en fazla bir kez kazanılır. Üç günlük seri ödülü olan 5 yıldız, seri yeniden başladığında tekrar verilmez. Takvim ayında bir kez, arada tek gün eksikse sonraki girişte seri otomatik korunur. Eksik güne yıldız yazılmaz.

Tamamlanan, puanlı tur 25 XP, her patlayan blok 1 XP, her dörtlü 4 XP, tahta temizliği 10 XP ve kişisel rekor 40 XP getirir. Tamamlanan görev 30 XP, her yeni başarım 50 XP kazandırır. Oyun seviyeleri yeni turla sıfırlanır. Kariyer seviyesi kalıcıdır.

| Seviye | Unvan |
| --- | --- |
| 1–9 | Rookie |
| 10–24 | Matcher |
| 25–49 | Challenger |
| 50–74 | Expert |
| 75–99 | Master |
| 100 | Rush Legend |

## Haftalık takvim

Başlangıç haftası 21 Aralık 2026 Pazartesi 00.00 UTC’dir. Altı haftadan sonra döngü tekrarlanır. Her turun süresi 120 saniyedir. Başlangıçtaki hafta ile bitişteki hafta aynıysa oyuncu aşağıdaki puanı tek turda toplayarak kozmetiği kalıcı olarak açabilir. İkinci kez açma veya yıldız karşılığı yoktur.

| Etkinlik | Özel kural | Hedef | Ödül |
| --- | --- | ---: | --- |
| Zero Gravity | Her 12 saniyenin son 3 saniyesinde serbest bloklar süzülür | 10.000 | Orbit |
| Rainbow Rush | Altı renk ve daha yavaş tempo | 7.500 | Prism |
| Combo Madness | Kombo aralığı 4 saniye | 22.000 | Pulse |
| One Life | Taşma algılandığı anda tur biter | 9.000 | Twilight |
| Speed Storm | Hızlı başlangıç ve 60. saniyede en yüksek Blitz temposu | 16.000 | Slipstream |
| Bomb Festival | Üçlüler de artı patlaması tetikler | 15.000 | Fireworks |

Game Center için başlangıç ve süre eşleşmelidir. Eski gün veya haftanın skoru yeni tabloya aktarılmaz. Yerel rekorun ait olduğu tarih tur başında sabitlenir. Günlük davetler yalnızca desteklenen kural sürümü ve gün için kabul edilir.

## iCloud ve çevrimdışı kullanım

**Kariyer → iCloud eşzamanlama** isteğe bağlıdır. `iCloud.com.talhaates.droprush` içindeki özel veritabanında varsayılan bölgede `RushProgress` türünde `progress-v1` kaydı kullanılır. Tek `payload` alanı Bytes türündedir. JSON dışa aktarma bir inceleme kopyası verir. Uygulamada dosyadan içe aktarma akışı yoktur.

| Durum | Oynama ve kazanma | Yıldız harcama |
| --- | --- | --- |
| Hiç bağlanmamış, eşzamanlama kapalı | Çevrimdışı çalışır | Yerel bakiye kullanılır |
| Eşzamanlama açık | Çevrimdışı çalışır | Aynı iCloud hesabında başarılı sunucu işlemi gerekir |
| Daha önce bağlanmış, eşzamanlama duraklatılmış | Çevrimdışı çalışır | Eşzamanlamayı tekrar açmak gerekir |
| Farklı hesap, erişim sorunu veya geçersiz bulut kaydı | Yerel ilerleme kalır | İşlem onaylanana kadar harcama yapılmaz |

1. Menüye veya tur sonuna dönüldüğünde eşzamanlama çalışabilir. Aktif turda yeni istek başlamaz. Önceden başlayan isteğin sonucu tur bitene veya menüye dönülene kadar bekler. Kullanıcı profilinden elle de yenileyebilir.
2. Yerel ve bulut kaydı birleştirilir. Günlük ödeme kayıtları aynı UTC günü ve görev sırası için bir kez sayılır. Kısmi görevlerde iki değerin büyüğü korunur. Örneğin iki cihaz aynı görevde 10 ve 15 blok saydıysa 15 blok görünür. Ortak bir başlangıç kaydını iki kez saymamak için ayrı cihazlardaki kısmi ilerlemeler toplanmaz.
3. Açılan kozmetik ve başarımlar birleştirilir. Aktif görünüm cihazda seçilir. Kayıtlı en yüksek skorlar düşürülmez. Kariyer, her kurulum ve mod için artan sayaçları korur. Aynı tur sonucu ikinci kez XP vermez.
4. Harcama, güncel sunucu bakiyesine karşı `ifServerRecordUnchanged` ile yazılır. Başka cihaz önce yazarsa işlem en fazla dört denemede, güncel kayıt ve orijinal yerel kopyayla yeniden hesaplanır. Onaylanmamış alım sonraki denemeye taşınmaz. Örneğin 35 yıldızlık ortak bakiyeden eşzamanlı iki farklı 20 yıldızlık isteğin yalnızca biri onaylanabilir.
5. İki cihaz **ilk bağlantıdan önce** birbirinden habersiz harcama yapabilir. Bu durumda eski bakiyelerin büyüğü esas alınır. Alınmış ürünler korunur. 35 yıldızla iki farklı 20 yıldızlık görünüm alınmışsa ekranda sıfır görünür ve sonraki 5 yıldız farkı kapatır. Aynı ürün bir kez sayılır. Bu sınırlama önceden bağımsız çalışan yerel cüzdanlara aittir.
6. Geriye çekilen tarih daha önce alınan günlük ödülleri açmaz. Tamamen çevrimdışı bir cihazın saati ileri alınırsa gerçek tarih kesin olarak doğrulanamaz. İleri tarihli kayıttan sonra gerçek gün o tarihe yetişene kadar yeni günlük ödüller bekleyebilir.
7. Tanınmayan şema, bozuk içerik veya 850.000 bayt ve üzeri kayıt, boş profil olarak üzerine yazılmaz. İlerleme yerelde kalır. Bu boyuta yaklaşan bir sonraki sürümde bölünmüş kayıt yapısına geçiş planlanmalıdır.

## Cihaz kontrolleri

Bu liste fiziksel cihaz ve imzalı hesap testi içindir. Otomasyon sonuçları [geliştirme durumunda](../DEVELOPMENT_STATUS.md) ayrı tutulur.

- **Eski kayıt** — Aynı uygulamayı kaldırmadan güncelle. Eski yıldızları, açık temaları, Aurora’yı ve rekorları karşılaştır. Duraklatılmış bir Sınırsız Akış turuna devam et. Uygulamayı arka plana alıp tekrar aç. Skor, can, bloklar, süre ve devam kaydını karşılaştır.
- **İki cihaz** — Aynı test iCloud hesabında iki cihazı eşzamanla. İkisinde çevrimdışı kazanıp bağlan. Tek bakiye yalnızca bir ürüne yettiğinde iki farklı alımı aynı anda dene. Tekrar yenilemede iki cihazda aynı sahiplik ve bakiyeyi doğrula. Farklı hesaba geçişte yerel kayıtların korunduğunu denetle.
- **Game Center** — İmzalı test hesaplarında dört sıralamayı, arkadaş kapsamını, önceki günü, haftayı ve başarımların diğer cihazda görünmesini doğrula. Bildirim iznini kabul ve ret yollarıyla ayrı ayrı dene. Geçmiş günlük davet bağlantısı açık bir turu bozmamalı.
- **iPhone 16** — 30–45 dakika gerçek oyun sırasında Instruments ile kare süresi, uzun kareler, bellek, tahsisler, enerji ve ısı durumunu kaydet. Aynı cihaz ve ayarlarda önceki beta ile karşılaştır. Art arda başlatılan turlardan sonra sahne, efekt ve ses kaynaklarının sürekli büyümediğini kontrol et.
- **iPad ve erişilebilirlik** — Yatay, dikey ve dar pencerelerde uzun çevirileri, büyük metni, Hareketi Azalt’ı ve paylaşım ekranını dene. Fiziksel eğim, ses kesintileri ve desteklenen aygıtlarda haptikleri kontrol et.
