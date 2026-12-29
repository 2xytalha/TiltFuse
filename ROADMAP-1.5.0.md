## 1.5.0 • Onaylı ikinci tasarım
Önceki ses paketi hedefi kaldırıldı. Yalnız klasik müzik ve efektler var. Eski test satın alma makbuzları yüklenirken bırakılır, harcanabilir yıldızlar geri gelir. Ödüller altında Koleksiyon ve Günlük Görevler yer alır. Diğer Oyunlar içinde Bulmaca yolu, tam ekran Blok Diz ve Yakında var. Yeni uygulama ve testler eklendi. Birleşik CI bekleniyor. Önceki doğrulamalar aşağıdaki eski kod içindir. Testler geçince sadece preview/1.5.0-debug dalında unsigned IPA üret. Main ve TestFlight yasak.
# DropRush! 1.5.0
Temel 747fd25. 1.4.2 ayrıca yayımlanmayacak. Sırayla ilerle, her adımda ilgili regresyonları çalıştır.
- [x] 1. Core geçti. Fizik ve kayıt uyumlu özel bloklar. Sabit tetik koşulu, sınırlı zincir, farklı sembol ve geri bildirim, eski Endless turu testi.
- [x] 2. 18 çözüm Core ve bağımsız testte geçti. Çevrimdışı hamle bulmacaları. Sabit tahta, çözüm kanıtı, seçim ve tekrar, kalıcı ilerleme ve tek seferlik yıldız.
- [x] 3. Üç Remix, 24 hafta Core geçti. Altı haftayı koruyan UTC kombinasyonları. Çakışma ve tekrar ödül testi, sıralama izolasyonu.
- [x] 4. Dört dosya ve ses mağazası eklendi. Özgün müzik ve efektler. Ücretsiz eski sesler, satın alma, önizleme, seçim, kesinti ve döngü kontrolü.
- [x] 5. Birleşik CI geçti. Cihaz kabulü açık. Ekonomi, görev, kariyer, fizik ve bellek, erişilebilirlik, diller, kayıt geçişi, CloudKit, dağıtım koşulları, Android rehberi ve vektörler.
Kabul için Swift 6, Release, Verify, Simulator ve Achievements geçmeli. Cihaz ve canlı servis sonuçlarını ayrıca kaydet.


[Birleşik doğrulama](https://github.com/2xytalha/TiltFuse/actions/runs/52425428856) · [Açık cihaz kontrolleri](HANDOFF.md)
