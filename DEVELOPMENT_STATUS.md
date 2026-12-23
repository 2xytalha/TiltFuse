# DropRush! 1.3.0 · Geliştirme durumu

**Dal** `release/1.3.0` · **Uygulama** `com.talhaates.droprush` · **Hedef** iOS 17 ve üzeri, iPhone ve iPad

[Güncel dal ve son commit](https://github.com/2xytalha/TiltFuse/commits/release/1.3.0) · [GitHub Actions](https://github.com/2xytalha/TiltFuse/actions/workflows/progression-checks.yml) · [Sürüm notları](CHANGELOG.md) · [Apple kurulum rehberi](docs/Apple-1.3.0-TR.md)

## Şu anki durum

Dört fazın oyun kodu sürüm dalında. Son doğrulanmış kaynak `307d1f1`. En son commit kimliğini ve doğrulamasını yukarıdaki dal geçmişinden kontrol et. `main` kontrol edildiğinde `f537d59` üzerindeydi. Bu dalın her güncellemesi otomatik TestFlight yüklemesini tetikler. 1.3.0 ana dala aktarılmadı. İmzalama, TestFlight yüklemesi, bağımsız IPA veya GitHub Release başlatılmadı.

## Tamamlanan işler

| Faz | Uygulama | Doğrulama |
| --- | --- | --- |
| 1 | Canlı rekor, tur hedefi, erken bonus, 150 ve 600 saniye geçişleri, ödül sonrası hatırlatma | `27ab536` içindeki parametre sırası `b1e453d` ile düzeldi. [51295980113](https://github.com/2xytalha/TiltFuse/actions/runs/51295980113) geçti. |
| 2 | Dört kozmetik kategorisi, eski kayıtların taşınması, harcanabilir bakiye, 8 günlük yıldız ve seri koruması | `f4173a0` için [51298013738](https://github.com/2xytalha/TiltFuse/actions/runs/51298013738) geçti. |
| 3 | Kariyer, 25 başarım, arkadaşlar, önceki günün sıralaması, günlük seri, davet ve paylaşım | `1850366` için [51352202546](https://github.com/2xytalha/TiltFuse/actions/runs/51352202546) geçti. Haftalık kurallar ve cihaz istatistikleri de bu aşamada bağlandı. |
| 4 | Altı etkinlik, kişisel rekorlar, CloudKit, cihaz özeti, sahne kaynakları ve sıralı kayıt işlemleri | `b07b398` ile [51353305807](https://github.com/2xytalha/TiltFuse/actions/runs/51353305807) geçti. Ayrıntılı son koşu aşağıda. |

## Mimari kararlar

- [Kayıt ve ekonomi](docs/Progress-1.3.0.md) eski yıldızları ve kilitleri korur. Sınırsız Akış kaydı aynı şemada kalır. Periyodik yazma ayrı kuyruktadır. Duraklatma ve silme aynı sırayı bekler.
- Uçan yıldız ile üç gün ödülü normal 8 yıldızdan ayrıdır. Her görevin günlük ödeme kaydı vardır. Sıfır yerçekimi yalnızca haftalık etkinliktedir. Ana menüde üç ana mod kalır.
- CloudKit isteğe bağlıdır. `RushProgress` türünde `progress-v1` kaydının `payload` alanı Bytes türündedir. İlk bağlantıdan sonra harcama, aynı hesaptaki güncel sunucu kaydına bağlıdır. Çevrimdışı oyun ve kazanım devam eder. Önceden ayrı harcanmış iki yerel bakiye birleşirse edinilmiş kozmetikler korunur ve aşım sonraki kazanımlardan düşer.
- Mod, kurulum ve sıra numarası biten turların ikinci kez XP vermesini önler. Devam kaydı, ham sensör verisi, Game Center hesap kimliği ve cihaz istatistikleri bulut ilerlemesine eklenmez.

## Test kanıtı

`c676d90` sonrasında Swift 6.2.4 derleyicisinin Release optimizasyonunda ürettiği hata açık SwiftUI bağlama ifadeleriyle giderildi. Simülatör desteği geçici bir kaynak kopyasıyla sınırlı tutuldu. `72bec4c` koşusunda iki test hatası saptandı. Değişmez ikinci kayıt örneği kuruldu. Ayarlar’a geçiş sırasında yeni bir eşleşme olabildiği için test artık kaydedilen değerleri tam duraklama anındaki skor, can ve süreyle karşılaştırıyor.

[757cffb için üç iş de geçti](https://github.com/2xytalha/TiltFuse/actions/runs/51355880740). Toplam 76 doğrulama iletisi, Swift 6 katı eşzamanlılık kontrolü, iOS 17 hedefli optimize Release derlemesi ve paket içeriği doğrulandı. 45 dakikalık benzetim oyun saati ve durağan tahta taramasına aittir.

- iOS 26.2 ile iPhone 16 Pro ve iPad Pro 11 simülatörlerinde menüler, dört kozmetik kategorisi, profil, Ayarlar’a gidip dönme, otomatik ve elle duraklatma, kayıttan devam, üç mod ve etkinlik tur sonları, yeniden başlatma ve sahne bırakma geçti.
- [307d1f1 doğrulaması](https://github.com/2xytalha/TiltFuse/actions/runs/51357034082) üç işte de başarılı. [48 ekran görüntüsü](https://github.com/2xytalha/TiltFuse/actions/runs/51357034082/artifacts/17672447870) üretildi. Türkçe, İspanyolca ve Almanca kategori başlıklarının iPad’de tek satıra sığdığı görüldü. Uzun kozmetik adları için hücreler genişletildi, görev sekmesinin adı kısaltıldı ve erişilebilirlik boyutlarında sekmeler alt alta yerleştirildi. Bu son düzenlemenin koşusuna [dal geçmişinden](https://github.com/2xytalha/TiltFuse/actions/workflows/progression-checks.yml?query=branch%3Arelease%2F1.3.0) ulaşılabilir.
- [Game Center paketi](https://github.com/2xytalha/TiltFuse/actions/runs/51355880740/artifacts/17671737677) indirildi. 25 farklı 1024 × 1024 RGB PNG, 890 puan ve yedi dilde toplam 175 başarım kaydı doğrulandı. Çıktıların saklama süreleri sınırlı. Daha yeni koşuda aynı isimli çıktılar üretilir.

## Doğrulanmamış işler

- iPhone 16’da fiziksel 30–45 dakikalık tur, kare süreleri, ısı, pil ve Instruments bellek ölçümü. Fiziksel eğim, haptik, bildirim teslimi, gerçek eski beta üzerinden güncelleme ve iPad çoklu pencere davranışı [cihaz listesinde](docs/Progress-1.3.0.md#cihaz-kontrolleri).
- Yeni imzalama profili ve gerçek iki cihazdaki bulut çakışması. App ID’de Game Center, CloudKit ve tek konteyner (`iCloud.com.talhaates.droprush`) doğrulandı. `RushProgress.payload` alanı Production’da BYTES olarak doğrulandı. Yeni türde `_world` okuma ve `_icloud` genel oluşturma izinleri kapalı. Eski provisioning profilleri geçersiz olduğundan otomatik imzalama kullanılmalı.
- Game Center’da oyun içi doğrulama, imzalı hesaplarla arkadaşlar, dünkü tablo ve başarımların geri alınması. Apple’da `droprush.weekly.v1` ve [25 kalıcı başarım kimliği](docs/GameCenter-1.3.md) kaydedildi. 25 başarımda 175 dil/görsel kaydı (yedi dil) doğrulandı. Apple listesindeki toplam 890 puan ile her bir ID ve puan katalogla eşleşiyor. Apple durumları Prepare for Submission; mağaza incelemesine gönderilmedi. Mevcut üç tablo ve sertifikalar korunmalı.
- [Gizlilik metni](docs/Privacy-Policy.md) depoda ve kullanıcının onayıyla herkese açık `my-webpage/droprush/privacy/index.html` ile `README.md` dosyalarında güncellendi. Önceki başarılı TestFlight koşusunun logunda `PRIVACY_POLICY_URL` olarak görünen [herkese açık README adresi](https://github.com/2xytalha/my-webpage/blob/main/droprush/privacy/README.md) güncel ve App Store Connect App Privacy ekranında aynı URL kaydedildi. Özel alan adı talhaates.qd.je tarayıcıda HTTP 403 döndürdü; canlı HTML erişimi doğrulanamadı. Mağaza yayınına ait veri toplama beyanı henüz doldurulmadı ve TestFlight yüklemesinden ayrı tutuldu.

## Sıradaki işlem

Mevcut DropRush! kaydını aynı Apple takımıyla aç. [Kurulum rehberindeki](docs/Apple-1.3.0-TR.md) öğeleri tek tek kontrol et ve yalnızca eksikleri tamamla. Apple hesabında `droprush.weekly.v1` yedi dilde kaydedildi. İlk dönem 28 Aralık 2026 saat 00.00 UTC’de başlıyor ve yedi günde bir yenileniyor. 25 başarımın tüm dil ve görsel kayıtları tamamlandı. App Store Connect yapılandırması ve CloudKit Production şeması hazır. Gizlilik metni ve App Privacy URL tamamlandı. Otomatik imzalama yeni profili oluşturacak. İmzalı cihaz üzerinden fiziksel ve Apple servis testleri TestFlight paketi hazır olduğunda yapılacak. Yeniden plan onayı gerekmiyor. İmza ve hesap doğrulamasında gizli anahtarları kaydetme. Son üç iş [51378828296](https://github.com/2xytalha/TiltFuse/actions/runs/51378828296) koşusunda başarılı. Zorunlu Apple ayarları tamamlandı. `main` dalını tekrar karşılaştır. Yalnızca bir kez güncelle, otomatik TestFlight iş akışını ve ardından App Store Connect’te işlem durumunu doğrula. İkinci bir elle yükleme başlatma.


## TestFlight denemesi (23 Aralık 2026)

`main` tek fast-forward ile `f69da8a0` commit'ine taşındı. [İş akışı 51387248833](https://github.com/2xytalha/TiltFuse/actions/runs/51387248833), build 46, temel testleri geçti; Apple sertifika sınırı nedeniyle arşiv oluşturamadı ve hiçbir paket yüklenmedi. Developer hesabında 10 API Development, bir kişisel iOS Development ve bir Distribution Managed sertifikası görüldü. Kullanıcı açıkça onayladı ve yalnızca en eski API Development sertifikası 9FJ24N832P (bitiş 2027-12-14) iptal edildi. Dağıtım ve kişisel sertifikalar korunarak listede doğrulandı. Aynı workflow ikinci denemede başarılı oldu. iOS 1.3.0 (46) Apple Build Uploads listesinde 23 Aralık 2026 19:59 TSİ, Processing olarak doğrulandı. Yeni bir yükleme başlatma. Apple işleme tamamlandı. Kullanıcının açık onayıyla App Encryption Documentation formunda “None of the algorithms mentioned above” kaydedildi. Build 1.3.0 (46) mevcut DropRush Internal (3 tester) grubunda otomatik dağıtım ile Testing (90 gün) durumunda doğrulandı. [Build sayfası](https://appstoreconnect.apple.com/teams/532b71ca-1e21-4322-ae7c-e602a6d931a3/apps/6849346929/testflight/ios/2b32fbd7-f3c1-417d-bf8c-a8203d8fb54d). İmzalı fiziksel cihaz testleri, iki cihaz arası iCloud, Game Center oyuncu etkileşimleri ve eski beta veri geçişini doğrula. Harici beta veya Store review gönderilmedi. Apple yükleme uyarısı: Nisan 2027 itibarıyla yeni yüklemeler için iOS 27 SDK/Xcode 27 gerekiyor. Mevcut build iOS 26.2 SDK ile kabul edildi.
