# DropRush! 1.5.0 • Android fark kılavuzu
1.4.1 rehberindeki koordinatları ve kayıt anahtarlarını koru. iOS 747fd25 ile gelen AAC, ses kesintileri, semboller, rekor paylaşımı, kısa eğitim, doku ve güvenli skor değişiklikleri de bu sürüme dahildir.

## Özel blok
Rastgele sayı üretme. Pozitif kalıcı BlockID tam olarak N katıysa bölüm tek olduğunda ◎, çift olduğunda ↔. N Sınırsız Akış için 14, Blitz için 10. Diğer modlarda kapalı. Devam kaydında aynı kimliği kullan, ayrı alan yok. Renk ve gövde değişmez. 64 birim yüzün sağ üstünde merkezden (+17,+17) ofset, yarıçap 13, siyah rozet, 2 birim camgöbeği veya sarı kenar. İlk iki yeni rozet için 2 saniye ipucu, 200 ms solma.

Üçlü veya daha büyük grupları ve normal artı patlamalarını önce hesapla. 5+ tahta temizliğinde ek dalga yok. Aynı fizik anındaki merkezleri kullan. İlk kaynaklar eşleşen ve artı tarafından vurulan bloklar. Artan ID sırasıyla her özel kaynak henüz vurulmamış en yakın 3 hedefi seçer. ◎ için dx²+dy² ≤ 10000, ↔ için |dy| ≤ 32. Eşit uzaklıkta küçük ID önce. 6 veya üzeri hedefte dur, en küçük 6 ID'yi al. İkinci dalgada yalnız yeni hedefleri kaynak yap ve önceki tüm isabetleri dışla. Sonlandır. Gövdeleri tek işlemde kaldır, ek parçacıkları 90 ms geciktir (azaltılmış harekette 0). Her ek benzersiz blok mevcut bonus hesabına +100, sonra mevcut güç çarpanı. Ek isabetler yeni kombo veya süre üretmez.

Vektör: Endless 14@(0,0), 15@(30,0), 16@(60,0), 17@(90,0), 18@(120,0). Kaynak 14 → 15,16,17 ve +300. Blitz 20@(0,0) → 21@(240,32) dahil, 22@(0,33) hariç.
