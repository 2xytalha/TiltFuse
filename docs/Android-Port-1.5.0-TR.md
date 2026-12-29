# DropRush! 1.5.0 • Android fark kılavuzu
1.4.1 rehberindeki koordinatları ve kayıt anahtarlarını koru. iOS 747fd25 ile gelen AAC, ses kesintileri, semboller, rekor paylaşımı, kısa eğitim, doku ve güvenli skor değişiklikleri de bu sürüme dahildir.

## Özel blok
Rastgele sayı üretme. Pozitif kalıcı BlockID tam olarak N katıysa bölüm tek olduğunda ◎, çift olduğunda ↔. N Sınırsız Akış için 14, Blitz için 10. Diğer modlarda kapalı. Devam kaydında aynı kimliği kullan, ayrı alan yok. Renk ve gövde değişmez. 64 birim yüzün sağ üstünde merkezden (+17,+17) ofset, yarıçap 13, siyah rozet, 2 birim camgöbeği veya sarı kenar. İlk iki yeni rozet için 2 saniye ipucu, 200 ms solma.

Üçlü veya daha büyük grupları ve normal artı patlamalarını önce hesapla. 5+ tahta temizliğinde ek dalga yok. Aynı fizik anındaki merkezleri kullan. İlk kaynaklar eşleşen ve artı tarafından vurulan bloklar. Artan ID sırasıyla her özel kaynak henüz vurulmamış en yakın 3 hedefi seçer. ◎ için dx²+dy² ≤ 10000, ↔ için |dy| ≤ 32. Eşit uzaklıkta küçük ID önce. 6 veya üzeri hedefte dur, en küçük 6 ID'yi al. İkinci dalgada yalnız yeni hedefleri kaynak yap ve önceki tüm isabetleri dışla. Sonlandır. Gövdeleri tek işlemde kaldır, ek parçacıkları 90 ms geciktir (azaltılmış harekette 0). Her ek benzersiz blok mevcut bonus hesabına +100, sonra mevcut güç çarpanı. Ek isabetler yeni kombo veya süre üretmez.

Vektör: Endless 14@(0,0), 15@(30,0), 16@(60,0), 17@(90,0), 18@(120,0). Kaynak 14 → 15,16,17 ve +300. Blitz 20@(0,0) → 21@(240,32) dahil, 22@(0,33) hariç.

## Bulmaca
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
