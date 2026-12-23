# DropRush! 1.3.0 · Apple hazırlığı

Bu sürüm mevcut **DropRush!** uygulamasına güncelleme olarak gider. Bu belge kurulum rehberidir. Tamamlanmış hesap işlemleri için [geliştirme durumuna](../DEVELOPMENT_STATUS.md) bak. Yeni uygulama, Bundle ID, sertifika veya App Store sürüm kaydı oluşturmaya gerek yok. Uygulama kimliği `com.talhaates.droprush`. Aşağıdaki adımlarda aynı takımı kullan. Daha önce oluşturulmuş bir öğe varsa önce kimliği ve ayarları karşılaştır.

## 1 · Apple Developer

1. [Certificates, Identifiers & Profiles → Identifiers](https://developer.apple.com/account/resources/identifiers/list) ekranında **iCloud Containers** filtresini seç. Aşağıdaki kayıt yoksa **+ → iCloud Containers → Continue** ile oluştur. Açıklama olarak **DropRush Progress**, kimlik olarak **iCloud.com.talhaates.droprush** kullan. Arayüz öneki kendisi ekliyorsa `iCloud.` kısmını iki kez yazma. Son özette tam kimliği kontrol edip **Register** seç.
2. **Identifiers → App IDs** altında **com.talhaates.droprush** kaydını aç. **Game Center** açık kalsın. **iCloud** kutusunu işaretle. **Compatibility → Include CloudKit support → Edit** seç.
3. **iCloud.com.talhaates.droprush** kutusunu işaretle. **Continue → Save → Confirm** ile kaydet. Tekrar açıp atamayı kontrol et. Hesapta bu işlemi yapmaya yetkin yoksa Account Holder veya Admin gerekir.
4. Veri alışverişi özel CloudKit veritabanındaki tek kayıt üzerinden yapılır. iCloud Documents, Key-value storage, Sign in with Apple, Game Center multiplayer ve uzaktan bildirim aboneliği kullanılmaz. Xcode otomatik yetkilendirmede gerektirdiği ilişkili ayarları yönetebilir.

## 2 · CloudKit Console

1. [CloudKit Console](https://icloud.developer.apple.com/) → **CloudKit Database** içinde doğru takımı ve **iCloud.com.talhaates.droprush** konteynerini seç. Ortamı **Development** yap.
2. **Schema → Record Types → +** yolunda `RushProgress` türünü oluştur. **Add Field** ile `payload` adında **Bytes** türünde tek değer ekle. Liste, Asset ya da String seçme. Şemayı kaydet. Kullanıcılar birbirlerinin kayıtlarına erişmemeli. Public Database üzerinde veri oluşturma veya genel okuma/yazma izni verme.
3. Kod, **Private Database** içinde varsayılan bölgede `progress-v1` kaydını ilk eşzamanlamada oluşturur. Elle örnek kayıt ekleme. Sorgu veya özel indeks gerekmez.
4. **Deploy Schema Changes** ile farkı incele. Sadece beklediğin eklemeler varsa **Deploy to Production** işlemini tamamla. Production ortamına geçip **RushProgress → payload → Bytes** alanını doğrula. Bu adım şemayı yayımlar. Test kayıtlarını kopyalamaz. Üretime aktarılmış alanları daha sonra silmek mümkün olmayabileceği için adları dikkatle kontrol et.

## 3 · Haftalık Game Center sıralaması

[App Store Connect → Apps](https://appstoreconnect.apple.com/apps) → **DropRush! → Game Center → Leaderboards → +** yolunda yeni tablo aç. Mevcut `droprush.endless.v1`, `droprush.blitz.v1` ve `droprush.daily.v1` tablolarının ayarlarını koru.

| Alan | Girilecek değer |
| --- | --- |
| Reference Name | DropRush Weekly Event |
| Leaderboard ID | `droprush.weekly.v1` |
| Type | Recurring Leaderboard |
| Start Date and Time | Pazartesi 00.00 UTC. Türkiye saati ile pazartesi 03.00. Örnek başlangıç 28 Aralık 2026. Ekranda gösterilen saat dilimini kontrol et. |
| Duration | 7 gün veya 168 saat |
| Restarts Interval | Her 7 gün, ara süresi sıfır |
| Score Submission | Best Score |
| Sort Order | High to Low |
| Score Format | Integer |
| Score Range | İsteğe bağlı alanı boş bırak |

**Leaderboard Localization → Add Localization** altında yedi dil için [katalogdaki](gamecenter-1.3.json) `weekly.localizations` adlarını kullan. Puan birimini ilgili dilde yerelleştir. Uygulama başlamamış veya farklı bir haftaya ait tabloya puan göndermez. Haftalık ödüller çevrimdışı da kazanılır.

## 4 · Başarımlar

**Game Center → Achievements → +** ile aşağıdaki kayıtları oluştur. Referans adı ve Achievement ID girildikten sonra **Create** seç. Kimlikler büyük ve küçük harfe duyarlıdır. Tanımlandıktan sonra değiştirilemeyecekleri için kopyalarken boşluk ekleme. **Hidden** ve **Earnable More Than Once** tüm kayıtlar için kapalı. Puan toplamı **890**. Bunlar Game Center puanıdır. Oyun içi yıldız veya XP değerlerini bu alana yazma.

**Achievement Localization → Add Localization** ile her başarımın başlığını, henüz kazanılmadığında gösterilecek açıklamayı, kazanıldığında gösterilecek açıklamayı ve resmini gir. [Game Center paketi](https://github.com/2xytalha/TiltFuse/actions/runs/51352202546/artifacts/17670801636) aynı adlı JSON dosyası ile 25 farklı 1024 × 1024 RGB PNG içerir. Bağlantı için GitHub oturumu gerekir. Süresi dolarsa sürüm dalındaki bir sonraki başarılı **Progression checks → Artifacts → DropRush-1.3.0-GameCenter** çıktısını kullan. Dosya adı tam kimliğe `.png` eklenerek oluşturulur. İkonlarda dile bağlı metin yoktur. Aynı başarımın farklı dillerinde aynı ikonu kullanabilirsin.

| Apple alanı | Katalog alanı |
| --- | --- |
| Display Name | `name` |
| Before Earned Description | `beforeEarnedDescription` |
| Earned Description | `afterEarnedDescription` |
| Image | `image` |

[Katalog](gamecenter-1.3.json) ve [kopyalanabilir yedi dil tablosu](GameCenter-1.3.md) İngilizce, Türkçe, İspanyolca, Almanca, Fransızca, Japonca ve Brezilya Portekizcesi içerir.

| Reference Name | Achievement ID | Points |
| --- | --- | ---: |
| First Rush | `droprush.achievement.firstRush.v1` | 10 |
| Chain Reaction | `droprush.achievement.chainReaction.v1` | 15 |
| Unstoppable | `droprush.achievement.unstoppable.v1` | 35 |
| Blast Off | `droprush.achievement.blastOff.v1` | 10 |
| Crossfire | `droprush.achievement.crossfire.v1` | 40 |
| Clean Sweep | `droprush.achievement.cleanSweep.v1` | 15 |
| Starfall | `droprush.achievement.starfall.v1` | 40 |
| Block Breaker | `droprush.achievement.breaker.v1` | 20 |
| Demolition | `droprush.achievement.demolition.v1` | 50 |
| Six Figures | `droprush.achievement.highRoller.v1` | 25 |
| Millionaire | `droprush.achievement.millionaire.v1` | 70 |
| Survivor | `droprush.achievement.survivor.v1` | 40 |
| Overdrive | `droprush.achievement.overdrive.v1` | 50 |
| Speed Demon | `droprush.achievement.speedDemon.v1` | 35 |
| Overtime | `droprush.achievement.extraTime.v1` | 30 |
| Perfect Day | `droprush.achievement.perfectDay.v1` | 20 |
| Dedicated | `droprush.achievement.dedicated.v1` | 50 |
| All-Rounder | `droprush.achievement.allRounder.v1` | 20 |
| Collector | `droprush.achievement.collector.v1` | 30 |
| Trendsetter | `droprush.achievement.trendsetter.v1` | 55 |
| Regular | `droprush.achievement.regular.v1` | 35 |
| Taskmaster | `droprush.achievement.taskmaster.v1` | 35 |
| Seven Stars | `droprush.achievement.sevenStars.v1` | 35 |
| Record Chaser | `droprush.achievement.personalBest.v1` | 25 |
| Rush Legend | `droprush.achievement.rushLegend.v1` | 100 |

## 5 · İmzalama ve gizlilik

1. Otomatik imzalamayı koru. Yetki değişikliği sonrası Xcode yeni profili oluşturabilir. Mevcut sertifikaları iptal etme. Mevcut P8, takım kimliği veya diğer gizli değerleri sohbete ya da repoya ekleme.
2. Yalnızca manuel imzalama kullanılırsa **Developer → Profiles → + → App Store Connect** ile aynı App ID ve geçerli dağıtım sertifikası için yeni profil al. **GitHub → Settings → Environments → testflight** içinde `APPSTORE_PROFILE_BASE64` değerini yeni profille güncelle. Otomatik yöntemde bu adım gerekmez.
3. [Gizlilik metnini](Privacy-Policy.md) uygulamanın mevcut herkese açık HTTPS gizlilik sayfasında güncelle. Sayfanın [kaynak klasörü](https://github.com/2xytalha/my-webpage/tree/main/droprush/privacy) içinde `index.html` ve `README.md` birbiriyle uyumlu olmalı. Yayımlanan sayfanın giriş gerekmeden erişilebildiğini kontrol et. **App Store Connect → App Privacy** ve **GitHub → Settings → Environments → testflight → PRIVACY_POLICY_URL** aynı sayfayı göstermeli. Özel repo bağlantısı kullanma. Apple’ın veri açıklamaları formunu gerçek yapılandırmaya göre gözden geçir. Yerel özetler sadece cihazdadır. İsteğe bağlı iCloud ve Game Center kullanımı sayfada açıklanır.
4. Otomatik hattın önce kaynak manifestini ve sürümü, sonra imzalı arşivde Game Center, CloudKit ve doğru konteyneri doğrulaması gerekir. Dağıtım ortamı **Production**. Mevcut TestFlight iş akışı build numarasını otomatik atar.

## 6 · Gönderim sırası

- Yukarıdaki App ID, Production şeması, Game Center kayıtları, profil ve gizlilik sayfası doğrulanmadan `main` dalına gönderme. Apple üzerinde aynı ID farklı bir tanıma bağlıysa yeni kimlik uydurmadan önce çakışmayı çöz.
- Hazır olunca son dal kontrolünü ve `main` durumunu yeniden doğrula. Tek bir `main` güncellemesi otomatik TestFlight yüklemesini başlatır. Aynı sürüm için ikinci kez elle tetikleme.
- İş akışı bittiğinde TestFlight işlem durumunu, dağıtım uyarılarını ve Apple servislerini imzalı cihazda doğrula. Dış beta incelemesi, Game Center bileşenlerinin mağaza incelemesi ve App Store yayını ayrı süreçlerdir. Bu çalışma otomatik mağaza yayını yapmaz.

## Apple kaynakları

[App ID yetkileri](https://developer.apple.com/help/account/identifiers/enable-app-capabilities/) · [CloudKit şemasını yayımlama](https://developer.apple.com/documentation/cloudkit/deploying-an-icloud-container-s-schema) · [Sıralamalar](https://developer.apple.com/help/app-store-connect/configure-game-center/manage-leaderboards/) · [Başarım alanları](https://developer.apple.com/help/app-store-connect/reference/game-center/achievements/) · [Gizlilik beyanı](https://developer.apple.com/app-store/app-privacy-details/)
