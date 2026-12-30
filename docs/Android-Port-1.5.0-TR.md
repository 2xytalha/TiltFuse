# DropRush! 1.5.0 • Android fark kılavuzu
1.4.1 rehberindeki koordinatları ve kayıt anahtarlarını koru. iOS 747fd25 ile gelen AAC, ses kesintileri, semboller, rekor paylaşımı, kısa eğitim, doku ve güvenli skor değişiklikleri de bu sürüme dahildir.


## Android ajanına teslim • 1.4.1 (54) → 1.5.0 (55)

Bu metin ve [tek dosyalık veri paketi](android-parity-1.5.0.json) aynı sürümü tarif eder. [1.4.1 kuralları](Android-Port-1.4.1-TR.md) ve [eski vektörler](android-parity-1.4.1.json) değişmeyen fizik, puan, ekonomi ve kayıt alanları için geçerli. Android'in daha önce aldığı 1.4.2 düzeltmelerini karşılaştır, eşleşenleri ikinci kez uygulama. Özellikle check-in, bulut birleşimi ve sonuç ekranındaki olayları iki defa bağlama.

- [Kaynak farkı](https://github.com/2xytalha/TiltFuse/compare/eea88493e7ca56e1781e302b42fe60f0cd8cbe59...396e4aeeab6dabab0aa8d782dcf72c91d6f510ff) 72 uygulama dosyasını kapsar. Paketteki iosChanges listesinde A ekleme, M değişiklik, D silmedir. Yollar iOS depo köküne göredir. Dosyaları iosCommit revizyonundan al. TestFlight 55 sürüm numarası Android versionCode değildir.
- Paket salt okunur geliştirme girdisidir. chain.levels dizisinden üretim içeriği çıkarırken solution alanını at. Hücre, yuva ve bölüm kimliklerini sıfır tabanlı tut. seed ve büyük sabitler JSON aktarımında ondalık dizgelerdir. Kaydı okurken Double üzerinden dönüştürme. Aynı başlangıç, sıra ve seed için Android testlerinde aynı sonuçları bekle.
- Uygulama sırası önerisi: kayıt okuyucuları ve eski kayıt testleri → oyun motorları ve UTC takvimi → görev/ödül işlemleri → sabit oyun alanları, menü, ses → hizmet eşlemesi ve cihaz denemeleri. Oyun ve kayıt işlemleri ağ olmadan sonuçlanmalı.
- Bu teslimde 385a556 ve 5dd84eb özel taş denemeleri 8b5fc71 ile geri alındı. c139350 ses mağazası 44e6862 ve 56c4f4d ile kaldırıldı. Eski Bulmaca ve Blok Diz adları menüde kullanılmaz. Sadece Oyna gösteren ara sürümün alt çubuğu da kaldırıldı. Yakında kartı 2048'in altında kalır, tıklama almaz.

| Kaynak geçmişi | Android'de alınacak son davranış |
|---|---|
| de50ede, 747fd25 | Erişilebilirlik, doku, ses, eğitim, paylaşım ve sürüm güvenliği |
| 028558a | Altı esas etkinlik ve izinli üç Remix |
| 0858885, 44e6862, 46841e4, e429b1c, 982ce3c, d28b33e | Zincir yol haritası, 60 bölüm, dalgalar, zorluk ve giriş animasyonu |
| 250b5aa, 21fa8f0, 018e748, f64e3c4, f7d6dc8 | Blok Ritmi sürükleme, dağıtım, ortak duraklatma ve son sesler |
| fa4998c, 78b6c60, a39c073 | 2048, giriş kuyruğu, kontrol seçimi, ilk açılış, DC ve günlük görevler |
| b82818f, 5d6c0d5, aa8dc42, d017048 | Başarımlar, puan aktarımı, çeviriler ve yavaş cihazlarda animasyon testi |
| 396e4ae, 28099c3, 3d98fbc | Dağıtılan iOS kodu, doğrulama kayıtları ve Apple yapılandırma durumu |

## 1.4.2'den taşınan deneyim ve erişilebilirlik

- İlk çalıştırmada kısa eğitimi göster. Sol üstten başlayan 7×6 örnek alanında yönlendirme (1,1) → (5,5), üçlü/dörtlü/beşli için (3,1) → (3,5), tavan için (3,5) → (3,0). Eşleşme örneklerinde alt sıradaki sabit x koordinatları [2,4], [2,4,5], [1,2,4,5]. Tavan için y ≤ 0,7, diğerleri için |x−hedefX| ≤ 0,65 ve y ≥ 4,3. Yıldız, görev ve koleksiyon açıklamalarını tam rehberde tut.
- Tamamlanan normal tur sayısını kurulum tarihiyle belirleme. İlk turdan önce Günlük, Blitz ve diğer sayfalara kaydırma, geri dönüş veya erişilebilirlik kısayoluyla da girilmemeli. İlk sonuçtan sonra ana sayfaya dönünce günlük giriş ödülünü bir kez işle, ardından kozmetik ipucunu aç. Haftalık erişim 3 tamamlanmış turda. Önceden açılan koleksiyonu koru. Toplam yıldız, harcanabilir bakiye, sahip olunan ürün, tamamlanan görev veya en iyi seri değerlerinden herhangi biri pozitifse eski ilerlemeyi tanı.
- Logo, beyaz inci dolgulu seçili sekme, sekme renginde çerçeve/parlama ve alt çizgi korunur. Ortadaki Oyna daha büyük, Blitz turuncu. Sayfa geçişleri yatay. Sağ üst dekoratif yıldız hiçbir sekmede görünmez. Diğer Oyunlar başlığı diğer sayfalarla aynı hizada. Bölüm ve rekor etiketleri oyun fontunda, ikonlu ve gölgesiz. Oyun alanı tam ekran ve sabit, üstte ikinci bir mod adı veya kapak görseli yok.
- Renk sembolleri için titreşim satırındaki aç/kapat bileşenini ve ColorMarks ikonunu kullan. droprush.colorSymbols değerleri −1 sistem, 0 kapalı, 1 açık. Android'de eşdeğer sistem sinyali bulunmuyorsa seçilen yerel tercihi koru. Renk → şekil tablosu pakette symbols alanında. Merkezde kenarın %22'si yarıçapında, dışı siyah içi beyaz işaret. Temayı veya işaret seçimini değiştirince mevcut ve sıradaki blokları yenile. Önbellek anahtarı tema, renk ve sembol durumu. Bellek baskısında etkin seti tut, eski setleri bırak.
- Rekor kartı 360×450 tasarım biriminden 1080×1350 piksele çıkar. Logo, mod, kupa, skor ve kombo bilgilerini kullan. Paylaşım kullanıcı eylemiyle sistem paylaşım ekranını açar. Görsel üretilemezse metne dön. Hesap, bulut kaydı ve oyuncu kimliğini karta ekleme.
- Android'de pt değerlerini yoğunluktan bağımsız ölçüye eşle. Sabit oyun fontlarını paketle, açık/koyu sistem temasıyla otomatik renk değişimini önle. Küçük telefon, uzun ekran, tablet ve ekran kesiklerinde güvenli alanı bir kez hesaba kat. HUD, devre dışı düğmeler ve sayıların kontrastını her temada kontrol et.

## Ana oyun kuralları
Deneysel ◎ ve ↔ kaldırıldı. Eski kayıtları olduğu gibi yükle. ID 10, 14, 20, 28 veya katları sıradan taşlardır. Eşleşen üçlü diğer renkten komşuyu silmez. Dörtlü artı ve beşli tam temizlik eskisi gibi çalışır. Remix üçlü artı istisnası yalnız ilgili haftalarda kalır. Özel taşa bağlı ekstra puan veya görev yok.

## Zincir / Chain Rush
İlk 18 bölümün verisi ve sırası aynı. 42 yeni bölüm sona eklendi. Görünen numara dizin + 1. 10, 13, 17, 23, 29, 34, 40, 45, 51, 56 ve 60 numaraları JSON içinde hard=true. Bu alan yalnız sunumu değiştirir. Kilitli olsa da bu bölümün yol düğmesinin üstüne alev ikonu ve Zor seviye yazısı koy. Yalnız zafer ekranında bir sonraki bölüm varsa ve hard=true ise Sonraki Bölüm · Zor seviye göster. Mevcut bölümün bayrağını kullanma. 60 bitince Bitti ile yola dön. Diğer bölümlerde zorluk yazma. 23. bölümün 4096 olası sütun dizisinin ikisi, 24. bölümün 64 dizisinin sekizi kazanır. Bu oranlar oyuncu başarı istatistiği değildir.

Düğüm merkezi y = (59 − dizin) × 102 + 68. Yolu 54 pt, tamamlanmış kısmını 24 pt çiz. 3–5 sütun, en fazla 8 hamle ve geçici olarak en fazla 12 hücre yüksekliği destekle. Çözümler ve sıra için android-puzzles-1.5.0.json dosyasını kullan. Kazanma ekranı vektörleri için 9 → 10 uyarı, 10 → 11 uyarısız, 60 → yol.
Yalnızca bölüm yolu kayar. Seviye, sıradaki taşlar ve tahta yerinde kalır. Sütun basılıyken hayalî taşı göster. Kazanç ve makbuz hesaplamasını hamlede yap, animasyon iptali sonucu değiştirmez. Hamleyi bir kez uygula. Patlama öncesi (sütun, alttan sıra) kümesini kaydet. Her dalgada yanıp sönen blokları kaldır ve kalanları aynı kimlikle indir. İlk bölümde sütun 2 iki dalga üretir. Sütun 1 kaybettirir. Düşüş 185 ms, oturma 45 ms, dalga başına parlama 110 ms ve düşüş 245 ms. Hareket azaltmada sonuca doğrudan geç. Yeniden başlatma duraklatmadadır. Kaybedince Tekrar Dene, kazanınca açıksa Sonraki Bölüm veya Bitti göster. Yeni açılan bölüm yolu 420 ms aydınlanır.

android-puzzles-1.5.0.json dizisinde sıralama kalıcı kimliktir (0…59), yeni bölüm sona eklenir. columns soldan sağa sütunlar, her dize alttan üste renkler. 0 mint, 1 coral, 2 violet, 3 honey, 4 blue. queue soldan sağa tüketilir, uzunluğu kalan hamledir. solution sıfır tabanlı sütun indeksleri, yalnızca test içindir.
Geçerli sütunun üstüne sıradaki taşı koy. Dört yönde bağlı aynı renkli en az 3 üyeli bütün bileşenleri birlikte sil. Her sütunu sırasını koruyarak aşağı sıkıştır, yeni bileşen kalmayana kadar tekrarla. Çapraz temas, fizik sapması, artı patlaması ve özel blok yok. Tahta boşsa kazan, değilse kuyruk bittiğinde kaybet. Yeniden denemede başlangıç verisini kopyala.
CollectionProgress.journal.puzzles isteğe bağlı Int kümesi, yoksa boş. Bir önceki çözülmüşse veya ilk bölümse erişilebilir. İlk tamamlamada +1 yıldız, toplam hesapta küme boyutu. Bulutta birleşim, tekrarda 0. Zincir skor tablosu veya ana tur süresi üretmez. Farklı bölüm sayısı kariyerin 10/60 başarımlarına, tekrarlar dahil her galibiyet günlük Zincir DC görevine gider. Sınırsız Akış kaydı bağımsız.

## UTC Remix
n = floor((UTC saniyesi − 1797811200) / 604800), başlangıç 21 Aralık 2026 Pazartesi. Negatif veya n < 6 ise eski rotasyon. Ana etkinlik kimliği floorMod(n,6). n mod 12 için sadece aşağıdaki eşler izinli. Ek kural, ana etkinliğin paletini, hızını veya ödül kimliğini değiştirmez.

| n mod 12 | İlk UTC | Ana + ek kural | Bronz / Gümüş / Altın |
|---|---|---|---|
| 6 | 20270201 | Yerçekimsiz + üçlüde artı | 8400 / 11200 / 14000 |
| 9 | 20270222 | Tek can + 4 s kombo | 6600 / 8800 / 11000 |
| 10 | 20270301 | Hız fırtınası + her 12 s son 3 s serbest cisimlerde sıfır yerçekimi | 8400 / 11200 / 14000 |

120 saniye. Diğer haftalar klasik. Remix haftasında eski istemciler farklı oynadığı için droprush.weekly.v1 gönderimi ve sıralama kapalı. Bronz toplam 1, gümüş toplam 3, altın toplam 3 ve ana kozmetik. Aynı kozmetiğin farklı haftadaki altını +5. YYYYMMDD anahtarında yalnızca en yüksek kademe tutulur. Aynı haftayı tekrar veya bulut birleştirme ek ödül sağlamaz. Bitiş anı hariçtir.

## İkinci tasarım • Ödüller ve Diğer Oyunlar
Alt sıra Ödüller, Diğer Oyunlar, Oyna, Sıralama, Kariyer. Ödüller içindeki iki sayfa kariyer kontrolünü kullanır. Kilitli koleksiyon günlük görevlere erişimi kesmez. Görev ve koleksiyon rozetleri ilk sekmede birleşir. Yeni dokular DockRewards, DockGames, PuzzlePieces, FitTiles, FutureLock ve ColorMarks. Bulmaca ana ekrandan taşındı. Yolun altından başla, bitenler mint, sıradaki turuncu, kapalı düğümler mavi. Üç yan oyunda da ana sayfanın alt çubuğu yok.
Ses paketi kataloğu kaldırıldı. Yalnız klasik bgm-32s.m4a ve özgün ses efektleri kalır. Önizleme sürümünün music ve sound makbuzlarını okuduktan sonra satın alma listesinden ayıkla. Ömür boyu yıldızları değiştirme. 37 yıldız + 25 ve 12 yıldızlık eski ses makbuzları yükleme ve yeniden birleşim sonrası 37 bakiye verir.

## Blok Ritmi / Block Beat
8×8, satır öncelikli 0…63. Boş kare null, dolu kare BlockColor. İlk üç parça turuncu [0,8,9], mint [0,1,8,9], mor [0,1,2]. Döndürme yok. Tepsiden sürükle veya seçip sol üst başlangıç karesine dokun. Her hücre tahtada ve boş olmalı. Dolu satır ve sütunları aynı karede say, kesişimleri bir kez sil. k çizgide seri k>0 ise min(8,önceki+1), yoksa 0. Artış = yerleşen hücre + 10 × k × (k + seri − 1). Puan tavanı 1.000.000.000. Kalan parçalardan hiçbiri sığmazsa oyun biter. Yerel rekor ve ayrı Blok Ritmi sıralaması kullanılır.
Üç yuva boşalınca 64 bit taşmalı seed = seed × 6364136223846793005 + 1442695040888963407. Her çekimde üst 32 bit mod liste uzunluğu. Hesap işaretsiz yürür. Şekillerin ve renklerin dizinleri sıfırdan başlar. Palet mint, coral, violet, honey, blue, orange. Şekiller
```
[[0],[0,1],[0,8],[0,1,2],[0,8,16],[0,1,8,9],[0,8,9],[0,1,8],[0,1,9],[1,8,9],[0,1,2,9],[0,1,2,3],[0,8,16,24],[0,8,16,17,18],[0,1,2,8,9,10],[0,1,2,8,9,10,16,17,18],[0,1,9,10],[0,1,2,3,4]]
```
Tahta doluluğunu 64 bit maskeye kopyala. Sırasıyla üç kez aşağıdakileri gerçekleştir.

1. Geçerli konumu olan şekilleri dizin sırasıyla bul. Simülasyonda dolu hücre sayısı en az 34 ise o adım yoğun kabul edilir.
2. Bu elde seçilmiş şekilleri dışla. Yoğunda boyutu 5 üzeri, gerçek puan 200 altındayken boyutu 6 üzeri olanları da dışla. Liste boşaldıysa o adımdaki ilk listeye dön. Yoğun olmayan adımda 3'ten fazla aday varsa tekliyi listeden çıkar.
3. Sırayla şekil, geçerli başlangıç konumu (0…63 artan sıra) ve renk çek. Tek seçenek varsa da çekimi tüket. Simülasyona şekli koy, bütün dolu satır ve sütunların birleşimini aynı anda kaldır. Gerçek tahtayı ve skoru değiştirme.
4. Üç seçimden sonra sıra=[0,1,2] dizisinde i=2 ve i=1 için i ile çek(i+1) konumlarını takas et. n. seçimi sıra[n] yuvasına koy. Toplam 11 çekim. Oyuncuya bu sırayı gösterme.

Önceki sürümden tam bir el yüklenince her sıra ve konumu çizgi silmeleriyle sınayıp ancak hiç çözüm yoksa kayıtlı seed ile yukarıdaki dağıtımı yap. Kısmen oynanmış elleri değiştirme. Yeni elden sonra oyuncu çözüm yolundan ayrılıp kaybedebilir.

`droprush.fit.round.v1` içinde board, rack (null veya cells ve color), score, combo ve seed. droprush.fit.best.v1 ayrı rekor. Her hamlede sakla.
Vektör A. Boş tahtada yuva 0 → 0, 1 → 2, 2 → 4. Skor 10 ve yeni tepsi. Vektör B. 3…7 ve 8,16,24,32,40,48,56 doluyken yatay üçlü → 0. İki çizgi, boş tahta ve 43 puan.

Vektör C. Dolu kareler #, satır sırası yukarıdan aşağıya. `.#..#... / .#..#### / .##.###. / .##..#.. / .##.#... / .##.##.. / .##.##.. / ..#.##..`. Skor 481, seed 481 (test için), eski şekil dizinleri [13,13,9]. Son şekil 2,22,29,30,38,46,54 konumlarına girse de büyük L hiç yerleşmez. Onarım sonrası şekil dizinleri [2,16,12], renk dizinleri [4,5,3], seed 13430025546847403990. Çözüm yuva 1 → 37, 2 → 8, 0 → 40.

## Görev ve performans
Dörtlü veya tam temizlik varsa specials çözüm başına bir kez artar. blocks toplamı eşleşen + benzersiz ek isabet, crosses yalnız gerçek dörtlüler. Kariyer aynı olayı alır. Yan oyunlar ana modların görev ve seri sayaçlarını artırmaz.

## Blok Ritmi dokunma ve efekt eşliği
- Tahta 8×8 ve sabit. Bir hücrenin genişliği u. Sürükleme eşiği 0, son konumun ilk dokunuşa uzaklığı 4 pt altındaysa seç. Parça merkezi x = parmakX + 0,09 × (parmakX − tahtaMerkeziX), y = parmakY − max(36 pt, u × (yükseklik / 2 + 0,38)) − clamp(0,65 × u, 27 pt, 34 pt). Tahta başlangıcını çıkar, u ile böl ve parçanın yarı genişlik ve yüksekliğini çıkar.
- Kesirli sol üst köşenin taban ve tavan koordinatları arasından en yakın geçerli noktayı seç. Yarıçap 0,85 hücre, sınır hariç. Eşitlikte küçük satır sonra küçük sütun. İlk L için (6,6 / 6) → indeks 54, yatay üçlü için (6,1 / 4) → geçersiz. Dolu hedefleri atla. Önizleme ile gerçek hamlede aynı çizgileri yak.
- Kesişim testinde ilk satırın son beş hücresi ve ilk sütunun alttaki yedi hücresi dolu. Yatay üçlü (0,55 / 0) → 0. Satır ve sütun 0, toplam 15 eşsiz hücre silinir, 43 puan.
- Işık ve parça ömrü 520 ms. En çok 24 kaynak, her biri 6 parçacık, düşük güçte 2. Azaltılmış hareket açıksa parçacık yok. Yeni kayıt alanı yok.

## Ses ve duraklatma
Blok Ritmi ilk girişinde 13 kısa efekt hazırlanır. Dört etkileşim sesi alma, yerleştirme, geri dönüş ve dağıtım içindir. Temizleme sesi tek, çift veya üç ve üzeri çizgiye göre değişir. Bir hamlede yalnız bir vurgu sesi eklenir. Öncelik oyun sonu, tam temizleme, rekor, seri (2, 3, 4+), yeni el sırasıdır. Aynı efekt kendi kuyruğunu kesmez. Genel efekt sesini ve kesintileri uygula. Ana müzik değişmedi.

Üç yan oyun da ana duraklatma ekranıyla aynı ses ve titreşim ayarlarını paylaşır. Renk sembolleri de değiştirilebilir. Duraklatırken müziği duraklat, turun durumunu koru ve girişleri engelle. Blok Ritmi puan ve rekoru, Zincir bölüm ve kalan hamleyi gösterir. Zincir’den bölüm haritasına veya menüye, Blok Ritmi’nden menüye dönülebilir. İki modda da yeniden başlat ve devam et vardır.

## İlk tur revizyonu
Tamamlanan tur sayısı yerel, istatistik ve kariyer değerlerinin en büyüğüdür. Sıfır ise alt çubuk gizlenir ve yalnız Sınırsız seçilebilir. İlk giriş yıldızını ilk tamamlanan turun ardından ana menüye dönünce ver. Kozmetik açıklaması ödülün ardından gelir. Seçili sekmenin yıldızını çizme. Haritaya girişte önceki düğümden açık düğüme yol animasyonunu tekrarla. Hareket azaltmada doğrudan son durumu göster. Blok Ritmi için 13 ahşap vuruş ve temizleme efekti, Zincir için düşme, temas, 3 dalga, zafer ve yenilgi sesleri kullan.

## 2048 ve ilk tur navigasyonu

İlk normal tur tamamlanana kadar alt navigasyon görünmez, yeri de ayrılmaz. Daha önce tamamlanmış turları olan oyuncular bu koşula girmez. Diğer Oyunlar kart sırası: Zincir, Blok Ritmi, 2048, Yakında. 2048 tahtası yereldir. Ayrı puan sıralaması ve günlük DC görevi vardır.

- `NumberMerge`: 4×4, row-major, sıfır boş hücre; yeni tur 2 rastgele hücre ile başlar. Yön sırası left/right/up/down. Her satır/sütun hedef kenara doğru taranır, sıfırlar atlanır. Eşit komşular bir kez birleşir; sonuç aynı hamlede tekrar birleşmez. Puan, oluşturulan değerlerin toplamıdır. Hareket yoksa tahta, skor ve RNG aynen kalır. Her geçerli hamleden sonra boş indekslerin artan sıralı listesinden bir hücre seçilir; 2 (%90), 4 (%10). 2048'e ilk erişim kutlanır fakat oyun devam eder. Dört yönde hiçbir değişiklik mümkün değilse oyun biter.
- RNG: unsigned 64-bit wraparound `seed = seed * 6364136223846793005 + 1442695040888963407`; `draw(n) = (seed >> 32) % n`. Önce boş hücre indeksi, sonra draw(10) sıfırsa 4, aksi halde 2.
- Örnek (spawn öncesi): [2,2,2,2] sola → [4,4,0,0], +8; [2,2,4,0] sola → [4,4,0,0], +4; [2,2,2,0] sağa → [0,0,2,4], +4. Diğer satırlar boşsa sonuçta yalnız bir yeni 2/4 eklenir. Dolu satranç deseni 2/4 (çapraz eşleşmeler hariç) kayıptır. Hamlede toplam hücre değerinin artışı sadece spawn değeridir.
- Yerel JSON `droprush.merge.round.v1`: board (16 tamsayı), score (negatif olmayan 64-bit signed), seed (64-bit unsigned). Kayıt en fazla 4095 bayt; değerler sıfır veya 2'nin 2...2^50 arasındaki kuvvetleri, tahta tamamen boş olamaz. `droprush.merge.best.v1`: yerel rekor. Her geçerli hamle ve reset anında kaydedilir. Rekor sıfırlanmaz. JSON/RNG kesinliği için Android'de ULong kullan.
- Arayüz: seçili mevcut blok teması, sayılar yüksek kontrastlı inci zemin üstünde. Tahta kaydırma yönü baskın eksen ve 12 pt eşik; hareket 105 ms, sonuç 115 ms sonra görünür. Animasyon sırasında bir ek kaydırmayı sakla, duraklamada sil. Birleşme ve yeni taş 80 ms içinde %111 boyuta çıkar ve yaylanarak döner. Puan artışı 630 ms görünür. Hedef, kayıp, çoklu birleşme, 128+ puan, tek birleşme ve kaydırma için öncelik sırasıyla chainWin, chainMiss, chainBloom, chainRipple, chainPop ve chainTouch kullanılır. Büyük duraklatma ekranı ortak ayarlara bağlı. Hareket azaltma etkinse kayma ve parçacık yok. Tam ekran tahta scroll değildir.
- Test: `Tests/MergeChecks.swift` 64 seed × 180 yön adımında deterministik devam, değer koruma, puan, tek birleşme, kayıt, başarısız hamle ve bitiş. Simülatör kancaları yalnız geçici kaynak kopyasında.

Sabit test vektörü için seed 7, skor 0, ilk satır [2,2,2,2] ve kalan hücreler boş olsun. Sola kaydırınca 0 ve 1 numaralı hücreler 4 olur. Yeni 2 taşı 8 numaralı hücreye gelir. Son skor 8, sonraki seed 17628806926561717905.

## 1.5.0 • Sıralama, kariyer ve DC

- `droprush.merge.controls.v1` cihaz tercihi. Sıra buttons, swipe, both (varsayılan). 4×4 tahta kenarı min(700, genişlik−24, yükseklik−194) pt. Üstte puan artışı, altta sol, yukarı, aşağı, sağ tuşları (en az 52 pt). Tuşlar ve kaydırma aynı hamle işlevini çağırır. Tek seçimde diğer giriş kapalıdır. Tur bitince tuşların yerini yeniden deneme alır.
- İki kalıcı, büyükten küçüğe, en iyi tek tur tablosu. Android hizmet kimliklerini [iOS eşlemesine](gamecenter-1.5.json) bağla. Blok Ritmi 1…10⁹. 2048 toplam puanı 2048…10⁹ ve 4'ün katı. 2044 ve 2050 reddedilir, 2048 ve 2052 kabul edilir. Taş değeri sıralamayı etkilemez. Genel ve arkadaş kapsamlarında kupayı listedeki konuma göre değil servisteki gerçek sıra 1, 2, 3 için adın önüne yerleştir.
- Skor kuyruğunda eski mode veya yeni arcade (beat/merge) alanlarından tekini kullan. arcade günlük bir dilime ait değildir. Giriş yapan kariyer sahibi ve tablo başına en iyi bekleyen skoru sakla. Ağ gönderimini 30 sn aralıkla dene. Eşik, duraklatma, çıkış ve bitişte bekleme. Eski cihaz rekorlarını başka bir hesaba topluca gönderme.
- Kariyer kayıtlarında isteğe bağlı beatBest, mergeBest, mergeTile alanları. Cihazları en büyük değerle birleştir. Tekil çözülmüş bölüm sayısı 10/60, tek tur Blok Ritmi puanı 1000/5000, 2048 toplam puanı 2048 ve taş değeri 2048 ayrı başarım eşikleridir. Eksik alan sıfır kabul edilir. Mevcut 25 kimliği koru.
- 1 yıldız = 1 DC. Bakiye = max(0, toplam yıldız + tüm günlük DC haklarının açık bit sayısı − kayıtlı satın alma bedelleri). Satın alımlar, geçmiş fiyatlar ve toplam yıldızlar korunur. Ek görevler eski üçlü set bonusu için şart değildir.
- UTC gün anahtarı sayısal YYYYMMDD. Dizinin sıfır tabanlı indeksi gün % 3. Görevler sırayla Zincir galibiyetleri [1,2,1] (tekrar sayılır), Blok Ritmi tamamlanan satır ve sütun toplamı [3,4,5], 2048 birleşen çiftler [16,20,24]. Zincir ilk çözüm yıldızı ayrıca korunur. Görev başına 1 DC otomatik verilir.
- İsteğe bağlı arcadeCounts alanında görev 0/1/2 sayaçları aynı gün için max ile birleşir. Yeni günde sayaçlar boşalır. journal.arcadeClaims gün → UInt8 bit maskesi 1/2/4, cihazlar arası bit düzeyinde OR. Eski güne geri dönme. Test için 20261230 % 3 = 1, hedefler 2/4/20. İki cihazda maskeler 3 ve 6 ise sonuç 7 ve ek bakiye 3 DC olur. 10 yıldız ve 4 DC harcama ile bakiye 9 DC'dir.

## Ayrıntılı uyumluluk notları

### Haftalık kurallar ve puanlar

Etkinliği tahtayı kurmadan bir kez belirle. Cihaz dili, saat dilimi ve yaz saati değiştirmesin. Hafta pazartesi 00.00 UTC başlar. n=0 önizleme, ilk sıralamalı hafta n=1. Kayıtta geçerli bir pazartesi YYYYMMDD olmalı. Bronz ve gümüş eşikleri altının sırasıyla 3/5 ve 4/5'i. Paket ilk 12 haftayı ve sonraki döngünün ilk haftasını içerir.

| Kalıcı ID | Kural | Klasik altın | Blitz profiline verilecek saniye |
|---|---|---:|---|
| 0 zeroGravity | Her 12 saniyenin [9,12) aralığında serbest cisimlerde yerçekimi sıfır. Yönlendirilen taş hareket eder. | 10000 | t |
| 1 rainbowRush | mint, coral, violet, honey, blue, rose | 7500 | 0,45t |
| 2 comboMadness | Kombo penceresi 2,5 yerine 4 saniye | 22000 | t |
| 3 oneLife | Taşmada kurtarma sayacı beklemeden bitir | 9000 | 0,65t |
| 4 speedStorm | Hızlı başlar, 60. saniyede tam hız | 16000 | 48 + 1,2t |
| 5 bombFestival | Üçlü eşleşmede de artı patlaması | 15000 | t |

t sonluysa [0,120] aralığına sıkıştır, diğer durumda 0 al. İkincil kural sadece üçlü patlama, kombo süresi veya serbest yerçekimini değiştirir. Ana etkinlik kimliğini kozmetik makbuzunda koru. Hafta değişiminde önceki sonucu yeni haftaya yollama. Klasik günlük tavan 100000000000, haftalık 1000000000000, Sınırsız ve Blitz için floor(Int64.max / 4) − 1. Negatif, kaynağı belirsiz veya yanlış döneme ait puanları gönderme.

### Yan oyunlarda kayıt ve giriş

- Blok Ritmi kayıt sınırı 8191 bayt. Tam 64 hücre, üç yuva, en az bir dolu yuva, bilinen şekiller, geçerli renkler, 0…8 kombo ve 0…10⁹ puan doğrula. Renklerin kalıcı ham sırası mint, coral, violet, honey, blue, rose, green, orange, lime, indigo, ice. Dağıtım paletindeki orange indeksi 5, kayıtta 7. Şekil ofsetleri satır atlamasını meşru kılmaz. Örneğin 7 numaralı kareye sağa uzayan ikili konulamaz. Eski el onarılırken tahtayı ve puanı koru. Aynı düzeltilmiş kaydı tekrar açmak RNG tüketmemeli.
- 2048'de sürüklemeyi 10 pt'de algıla, baskın eksen 12 pt olmadan hamle üretme. Eşitlikte yatay yön seç. Erişilebilirlik için dört yön eylemini adlandır. Renk indeksi (log2(değer) − 1) mod 11, sıra pakette merge.tilePalette. 2^50 taşlarını birleştirme. Toplam puan Int64.max'ta doyar. 2048 taşına ulaşan hamlede kutlama 1700 ms. Kalıcı amaç yazısı yok. Toplam puan 2048 olunca tabloya girmek, tek bir 2048 taşı oluşturmakla aynı koşul değildir.
- Her yan oyunda sonucu ve görev artışını hamle başına bir kez kaydet. Animasyon bitişi, yeniden çizim, duraklatma veya arka plandan dönüş ödül üretemez. Hatalı bir yan oyun kaydı yalnız o tahtayı etkiler. Rekor, cüzdan, kariyer ve Sınırsız Akış kaydına toplu sıfırlama uygulama.

### Varlıklar, ses ve performans

Pakette assets altında 15 PNG ve 4 ses varlığının depo yolu, bayt sayısı ve SHA-256 özeti, PNG'lerin ayrıca piksel ölçüleri bulunur. DockRewards ve DockGames alt sekmelere, PuzzlePieces, FitTiles, ModeStack ve FutureLock oyun kartlarına, GlossyIconControls kontrol seçimine, GlossyIconCoin harcanabilir bakiyeye aittir. Başarım adları gameCenterDelta.achievements[].gameIcon ile eşleşir. Toplam kazanılan yıldızlarda yıldız ikonunu koru. PNG'leri yoğunluğa göre ölçekle, saydam kenarları kesme. Android'e xcassets klasörünü olduğu gibi kopyalama.

- 32 saniyelik AAC müziği döngüye al. Arka plan, ses odağı kaybı ve kulaklık çıkarma durumlarında sesi kes. Odağı geri alırken kullanıcı ayarını, etkin ekranı ve duraklamayı tekrar değerlendir. Oyun sonunda müziği durdur, yalnız sonuç efektinin tamamlanmasına izin ver. Çalan efektleri her dokunuşta diskten okuma.
- 20 kısa ses ayrı WAV dosyası olarak depoda yok. Özgün PCM üretimi TiltFuse/Core/ArcadeCue.swift, ön hazırlık TiltFuse/Audio/ArcadeCueBank.swift içindedir. Dalga şekillerini önceden üretip kısa ses havuzuna yükle. Zincir ve 2048 aynı bankayı kullanır. İlk kullanımda ilgili grubu hazırla. Ses ve titreşim tercihlerini bağımsız uygula.
- Kazançlar: chainFall 0,23, chainTouch 0,34, chainPop/Ripple/Bloom 0,43, chainWin/Miss 0,40. beatLift 0,21, beatSet 0,49, beatReturn 0,30, beatDeal 0,29, beatLine/Double/Burst 0,48, beatCombo2/3/4 0,36, beatPerfect/Record/End 0,43.
- Ana oyunda tam/ekonomik görüntü hedefleri cihazın desteklediği ölçüde 120/60 FPS, arka plan 24/12 Hz, iz parıltısı 6/0, blok başına parça 8/4, azaltılmış harekette 3. Pil tasarrufu veya ciddi ısınmada ekonomik çizime geç. Fizik zamanı, eşleşme toleransı, giriş örneklemesi ve doğma takvimi değişmez.

### Play Games ve bulut geçişi

Apple kimlikleri mantıksal eşleme için verilmiştir. Android'deki mevcut hizmet kimliklerini koru. Yeni Play Games kimliklerini ayrı yapılandırmadan al. iCloud ve Android arasında ortak sunucu veya otomatik kayıt aktarımı varsayma. Kimliği değişen hesabın puan kuyruğunu yeni hesaba taşıma. Hizmetler çevrimdışı olsa da yerel kazanımları sakla. Yükseltme öncesi kaydı güvenle oku ve dönüşümü doğruladıktan sonra atomik yaz.

| Başarım anahtarı | Ölçüt | iOS puanı |
|---|---|---:|
| chainTen | 10 farklı bölüm | 10 |
| chainMaster | 60 farklı bölüm | 25 |
| beatThousand | Blok Ritmi tek tur 1000 | 10 |
| beatMaster | Blok Ritmi tek tur 5000 | 20 |
| mergeRank | 2048 tek tur toplam 2048 puan | 10 |
| mergeCrown | 2048 değerinde tek taş | 25 |

Eski 25 başarıma eklenen 6 tanımla iOS toplamı 31 başarım ve 990 puan. [Yedi dilde metinler](gamecenter-1.5.json) ve ci/achievement-art.swift çizimleri iOS referansıdır. Android servisinin puan ve görsel sınırlarını ayrıca denetle. Başarım çevirilerini kariyer unvanlarına uygulama. Uygulama içi metinler için Core dizinindeki GameLanguage, CareerCopy, CollectionCopy, WeeklyCopy ve DailyMissions dosyalarını karşılaştır. Diller en-US, tr, es-ES, de-DE, fr-FR, ja ve pt-BR.

## Teslim ve kabul kontrolü

iOS deposu kökünde Python 3 ile çalıştır. İlk kontrol 60 çözümü yeniden oynatır. İkincisi veri kopyalarını, dosya özetlerini, çevirileri, kesişim puanını, 481 elinin dağıtımını, 2048 üretimini, takvimi ve DC örneğini sınar.

```sh
python3 ci/check-puzzles.py
python3 ci/check-android-parity.py
python3 ci/check-dashboard-contrast.py
python3 ci/check-capabilities.py
```

Android tarafında ayrıca yapılacaklar:

1. Temiz kurulum ve ilerlemesi olan 1.4.1 kaydında açılışı ayrı dene. İlk tur, ödül, uygulamayı kapatıp açma ve çevrimdışı geri dönüş sonrası çift ödeme olmadığını göster.
2. Tests/FitChecks.swift, PuzzleChecks.swift ve MergeChecks.swift senaryolarını yerel testlere aktar. 3000 tepsi, 64 başlangıç × 180 yön, 60 çözüm, zor seviye uyarısı ve kısmen oynanmış el kontrollerini çalıştır. Yavaş cihazda sabit süre beklemek yerine dalganın tamamlandığını gözle.
3. UTC gece yarısı ve pazartesi sınırı, Remix sıralama engeli, 2044/2048/2050/2052 puanları, arkadaşlar listesindeki gerçek sıra, hesap değişimi ve iki cihazın aynı ödülü çevrimdışı kazanması için test yaz.
4. Telefon ve tablette kaydırma, geri tuşu, sürüklerken kesinti, ses odağı, kayıt geri yükleme, büyük yazı, semboller, düşük güç ve yoğun tahtayı kontrol et. Dağıtım paketinde kilit açma, test puanı, simülatör kancası ve geliştirici menüsü bulunmamalı.
5. iOS [kaynak kontrolleri](https://github.com/2xytalha/TiltFuse/actions/runs/52622078546) ve [build 55 aktarımı](https://github.com/2xytalha/TiltFuse/actions/runs/52622078395) geçmiş referanslardır. Android cihaz, Play Games, bulut, yayın ve mağaza testleri bu teslim kapsamında yapılmadı.
