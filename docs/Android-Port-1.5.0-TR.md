# DropRush! 1.5.0 • Android fark kılavuzu
1.4.1 rehberindeki koordinatları ve kayıt anahtarlarını koru. iOS 747fd25 ile gelen AAC, ses kesintileri, semboller, rekor paylaşımı, kısa eğitim, doku ve güvenli skor değişiklikleri de bu sürüme dahildir.

## Özel blok
Rastgele sayı üretme. Pozitif kalıcı BlockID tam olarak N katıysa bölüm tek olduğunda ◎, çift olduğunda ↔. N Sınırsız Akış için 14, Blitz için 10. Diğer modlarda kapalı. Devam kaydında aynı kimliği kullan, ayrı alan yok. Renk ve gövde değişmez. 64 birim yüzün sağ üstünde merkezden (+17,+17) ofset, yarıçap 13, siyah rozet, 2 birim camgöbeği veya sarı kenar. İlk iki yeni rozet için 2 saniye ipucu, 200 ms solma.

Üçlü veya daha büyük grupları ve normal artı patlamalarını önce hesapla. 5+ tahta temizliğinde ek dalga yok. Aynı fizik anındaki merkezleri kullan. İlk kaynaklar eşleşen ve artı tarafından vurulan bloklar. Artan ID sırasıyla her özel kaynak henüz vurulmamış en yakın 3 hedefi seçer. ◎ için dx²+dy² ≤ 10000, ↔ için |dy| ≤ 32. Eşit uzaklıkta küçük ID önce. 6 veya üzeri hedefte dur, en küçük 6 ID'yi al. İkinci dalgada yalnız yeni hedefleri kaynak yap ve önceki tüm isabetleri dışla. Sonlandır. Gövdeleri tek işlemde kaldır, ek parçacıkları 90 ms geciktir (azaltılmış harekette 0). Her ek benzersiz blok mevcut bonus hesabına +100, sonra mevcut güç çarpanı. Ek isabetler yeni kombo veya süre üretmez.

Vektör: Endless 14@(0,0), 15@(30,0), 16@(60,0), 17@(90,0), 18@(120,0). Kaynak 14 → 15,16,17 ve +300. Blitz 20@(0,0) → 21@(240,32) dahil, 22@(0,33) hariç.

## Zincir / Chain Rush
Yalnızca bölüm yolu kayar. Seviye, sıradaki taşlar ve tahta yerinde kalır. Sütun basılıyken hayalî taşı göster. Kazanç ve makbuz hesaplamasını hamlede yap, animasyon iptali sonucu değiştirmez. Hamleyi bir kez uygula. Patlama öncesi (sütun, alttan sıra) kümesini kaydet. Her dalgada yanıp sönen blokları kaldır ve kalanları aynı kimlikle indir. İlk bölümde sütun 2 iki dalga üretir. Sütun 1 kaybettirir. Düşüş 185 ms, oturma 45 ms, dalga başına parlama 110 ms ve düşüş 245 ms. Hareket azaltmada sonuca doğrudan geç. Yeniden başlatma duraklatmadadır. Kaybedince Tekrar Dene, kazanınca açıksa Sonraki Bölüm veya Bitti göster. Yeni açılan bölüm yolu 420 ms aydınlanır.

android-puzzles-1.5.0.json dizisinde sıralama kalıcı kimliktir (0…17), yeni bölüm sona eklenir. columns soldan sağa sütunlar, her dize alttan üste renkler. 0 mint, 1 coral, 2 violet, 3 honey, 4 blue. queue soldan sağa tüketilir, uzunluğu kalan hamledir. solution sıfır tabanlı sütun indeksleri, yalnızca test içindir.
Geçerli sütunun üstüne sıradaki taşı koy. Dört yönde bağlı aynı renkli en az 3 üyeli bütün bileşenleri birlikte sil. Her sütunu sırasını koruyarak aşağı sıkıştır, yeni bileşen kalmayana kadar tekrarla. Çapraz temas, fizik sapması, artı patlaması ve özel blok yok. Tahta boşsa kazan, değilse kuyruk bittiğinde kaybet. Yeniden denemede başlangıç verisini kopyala.
CollectionProgress.journal.puzzles isteğe bağlı Int kümesi, yoksa boş. Bir önceki çözülmüşse veya ilk bölümse erişilebilir. İlk tamamlamada +1 yıldız, toplam hesapta küme boyutu. Bulutta birleşim, tekrarda 0. Sıralama, süre, kariyer ve görev istatistiklerine yazma. Sınırsız Akış kaydı bağımsız.

## UTC Remix
n = floor((UTC saniyesi − 1797811200) / 604800), başlangıç 21 Aralık 2026 Pazartesi. Negatif veya n < 6 ise eski rotasyon. Ana etkinlik kimliği floorMod(n,6). n mod 12 için sadece aşağıdaki eşler izinli. Ek kural, ana etkinliğin paletini, hızını veya ödül kimliğini değiştirmez.

| n mod 12 | İlk UTC | Ana + ek kural | Bronz / Gümüş / Altın |
|---|---|---|---|
| 6 | 20270201 | Yerçekimsiz + üçlüde artı | 8400 / 11200 / 14000 |
| 9 | 20270222 | Tek can + 4 s kombo | 6600 / 8800 / 11000 |
| 10 | 20270301 | Hız fırtınası + her 12 s son 3 s serbest cisimlerde sıfır yerçekimi | 8400 / 11200 / 14000 |

120 saniye. Diğer haftalar klasik. Remix haftasında eski istemciler farklı oynadığı için droprush.weekly.v1 gönderimi ve sıralama kapalı. Bronz toplam 1, gümüş toplam 3, altın toplam 3 ve ana kozmetik. Aynı kozmetiğin farklı haftadaki altını +5. YYYYMMDD anahtarında yalnızca en yüksek kademe tutulur. Aynı haftayı tekrar veya bulut birleştirme ek ödül sağlamaz. Bitiş anı hariçtir.

## İkinci tasarım • Ödüller ve Diğer Oyunlar
Alt sıra Ödüller, Diğer Oyunlar, Oyna, Sıralama, Kariyer. Ödüller içindeki iki sayfa kariyer kontrolünü kullanır. Kilitli koleksiyon günlük görevlere erişimi kesmez. Görev ve koleksiyon rozetleri ilk sekmede birleşir. Yeni dokular DockRewards, DockGames, PuzzlePieces, FitTiles, FutureLock ve ColorMarks. Bulmaca ana ekrandan taşındı. Yolun altından başla, bitenler mint, sıradaki turuncu, kapalı düğümler mavi. İki oyunda da ana sayfanın alt çubuğu yok.
Ses paketi kataloğu kaldırıldı. Yalnız klasik bgm-32s.m4a ve özgün ses efektleri kalır. Önizleme sürümünün music ve sound makbuzlarını okuduktan sonra satın alma listesinden ayıkla. Ömür boyu yıldızları değiştirme. 37 yıldız + 25 ve 12 yıldızlık eski ses makbuzları yükleme ve yeniden birleşim sonrası 37 bakiye verir.

## Blok Diz / Block Fit
8×8, satır öncelikli 0…63. Boş kare null, dolu kare BlockColor. İlk üç parça turuncu [0,8,9], mint [0,1,8,9], mor [0,1,2]. Döndürme yok. Tepsiden sürükle veya seçip sol üst başlangıç karesine dokun. Her hücre tahtada ve boş olmalı. Dolu satır ve sütunları aynı karede say, kesişimleri bir kez sil. k çizgide seri k>0 ise min(8,önceki+1), yoksa 0. Artış = yerleşen hücre + 10 × k × (k + seri − 1). Puan tavanı 1.000.000.000. Kalan parçalardan hiçbiri sığmazsa oyun biter. Ayrı yerel rekor, yıldız ve Game Center gönderimi yok.
Üç yuva boşalınca 64 bit taşmalı seed = seed × 6364136223846793005 + 1442695040888963407. Her çekimde üst 32 bit mod liste uzunluğu. Her yuva için sırayla şekil ve renk çek. Palet mint, coral, violet, honey, blue, orange. Şekiller
```
[[0],[0,1],[0,8],[0,1,2],[0,8,16],[0,1,8,9],[0,8,9],[0,1,8],[0,1,9],[1,8,9],[0,1,2,9],[0,1,2,3],[0,8,16,24],[0,8,16,17,18],[0,1,2,8,9,10],[0,1,2,8,9,10,16,17,18],[0,1,9,10],[0,1,2,3,4]]
```
Yeni çekimde hiçbiri sığmazsa ilk yuvaya honey [0] koy. droprush.fit.round.v1 içinde board, rack (null veya cells ve color), score, combo ve seed. droprush.fit.best.v1 ayrı rekor. Her hamlede sakla.
Vektör A. Boş tahtada yuva 0 → 0, 1 → 2, 2 → 4. Skor 10 ve yeni tepsi. Vektör B. 3…7 ve 8,16,24,32,40,48,56 doluyken yatay üçlü → 0. İki çizgi, boş tahta ve 43 puan.

## Görev ve performans
Üçlü veya üzeri bir çözümde tetiklenen özel blok, specials sayacını çözüm başına bire çıkarır. Aynı anda dörtlü veya tam temizlik varsa çift sayma. blocks toplamı eşleşen + benzersiz ek isabet, crosses yalnız gerçek dörtlüler. Kariyer aynı olayı alır. Bulmaca seri, görev veya Game Center skoru üretmez. Bir dalgada en çok iki özel kaynağın görselini çiz, ekonomik bütçede bir. Skor bütçeden bağımsız. Bulmaca zincirinde ara kare aralığı 170 ms, azaltılmış hareket açıkken doğrudan sonucu göster.

## Blok Diz dokunma ve efekt eşliği
- Tahta 8×8 ve sabit. Bir hücrenin genişliği u. Sürükleme eşiği 0, son konumun ilk dokunuşa uzaklığı 4 pt altındaysa seç. Parça merkezi x = parmakX + 0,09 × (parmakX − tahtaMerkeziX), y = parmakY − max(36 pt, u × (yükseklik / 2 + 0,38)). Tahta başlangıcını çıkar, u ile böl ve parçanın yarı genişlik ve yüksekliğini çıkar.
- Kesirli sol üst köşenin taban ve tavan koordinatları arasından en yakın geçerli noktayı seç. Yarıçap 0,85 hücre, sınır hariç. Eşitlikte küçük satır sonra küçük sütun. İlk L için (6,6 / 6) → indeks 54, yatay üçlü için (6,1 / 4) → geçersiz. Dolu hedefleri atla. Önizleme ile gerçek hamlede aynı çizgileri yak.
- Kesişim testinde ilk satırın son beş hücresi ve ilk sütunun alttaki yedi hücresi dolu. Yatay üçlü (0,55 / 0) → 0. Satır ve sütun 0, toplam 15 eşsiz hücre silinir, 43 puan.
- Işık ve parça ömrü 520 ms. En çok 24 kaynak, her biri 6 parçacık, düşük güçte 2. Azaltılmış hareket açıksa parçacık yok. Yeni kayıt alanı yok.
