# DropRush! 1.4.0 — ekonomi ve ilerleme entegrasyonu

## Kurallar

- Kariyer: her 5 seviyede 1 yıldız, 25/50/75/100 seviyelerinde otomatik yükselen profil çerçevesi. Eski kariyer seviyeleri geriye dönük ve bir kez ödüllendirilir.
- Haftalık: Bronz = mevcut hedefin %60'ı (+1 yıldız), Gümüş = %80'i (+2 ek yıldız), Altın = eski hedef (kozmetik veya önceki altınlarda edinilmişse +5 ek yıldız). En yüksek kademe UTC haftasıyla işaretlenir; aynı haftanın tekrarları ikinci kez ödemez. Birden fazla cihazın farklı haftalardaki altınları birleştiğinde ilk altın kozmetik, sonraki altınlar yıldız verir.
- 21 Aralık 2026 yerel ön etkinlik; 28 Aralık 2026 00:00 UTC ilk Game Center sıralaması. Var olan rotasyon dizisi ve kişisel rekor anahtarları korunur. 28 Aralık etkinliği Gökkuşağı olarak kalır.
- Peak 7 hedefi 6 olur. Önceden kaydedilmiş 6'lık zincir, ilgili günün ödül kaydı yoksa tamamlanır.
- CloudKit şema 2, şema 1 kayıtlarını okur. Eski uygulama şema 2 kaydını değiştiremez; iki cihaz kullanılıyorsa ikisi de 1.4'e güncellenmelidir.
- Bağlı hesabın kimliği CloudKit tarafından doğrulandıktan sonra ağ erişimi kesilirse 35 yıldızlık toplam ertelenmiş satın alma bütçesi vardır. Başarılı eşzamanlamadan sonra sıfırlanır. Farklı hesap, ilk bağlantı, duraklatılmış eşzamanlama, bozuk kayıt ve doğrulanamayan hesap için bu yol kapalıdır. Başka cihazdaki eşzamanlı satın alım nedeniyle toplam harcama bakiye üstüne çıkarsa kalıcı kozmetikler korunur, sonraki kazanımlar önce bu farkı karşılar. Gerçek cihazda uçak modu ve iki cihazlı test gereklidir.

## İki dalın birleştirilmesi

- Antigravity: menü, bildirimler, eğitim, iPad efektleri ve dışa aktarma arayüzünü kaldırma.
- Codex: kariyer, koleksiyon, haftalık, CloudKit, GameManager tur sonu ve ödül içeriği.
- CareerView.swift / WeeklyView.swift içinde Codex sadece ödül ve profil içeriğini değiştirdi. Navigasyon değişikliği varsa çatışmayı elle çöz; ödül görüntülerini ve sabit geri düğmesini birlikte koru.
- Antigravity CloudSettings.swift içindeki FileDocument, fileExporter ve export çağrısını kaldırınca ProgressCloud.export(), CloudCopy.export ve CloudCopy.exportFailure kaldırılmalı.
- GameLanguage.swift ve web gizlilik sayfasında dışa aktarma ile ilgili artık geçerli olmayan metinleri temizle. Gerçek bağlantı/hesap/gizlilik bilgilerini koru.
- Antigravity rozetleri için mevcut CollectionProgress.stars, balance, owns(_:), weeklyTier(for:) ve CareerStore.summary.earned erişilebilir. Kariyer ve genel yıldız ödülleri otomatik olarak yayınlanır.
- CI doğrulamaları için yalnız özellik dalı progression-checks tetikleyicisine eklenmiştir. Main/TestFlight tetikleyicisi değişmemiştir.
- GitHub Actions doğrulaması, iPhone/iPad simülatör, eski kayıt yükseltmesi, CloudKit iki cihaz ve uçak modu kontrolleri tamamlanmadan main'e birleştirme veya TestFlight yükleme yapılmamalı.
