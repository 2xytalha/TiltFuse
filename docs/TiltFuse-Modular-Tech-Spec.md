# TiltFuse · Modular Tech Spec & Action-Ready Coding Brief

**iPhone için serbest fizik tabanlı Match-3+** · Teknik brif v1.0 · 17 Aralık 2026

İlk oynanabilir sürümde oyuncu havadaki bir bloğu tek parmakla yakalar, aynı renkteki iki bloğa fırlatır ve parlayan kümeye son anda dördüncüyü ekler. Şok dalgası yeni bir üçlü oluşturduğunda ikinci nota yükselir ve puan çarpanı ×2 olur. İlk cihaz testinin başarı ölçütü bu zinciri tek elle, takılmadan ve aynı kümeye iki kez puan yazmadan tamamlayabilmektir.

**Başlangıç noktası.** Sıfırdan bir repo için [P01](#p01) ile başla. Eşlik eden ZIP kullanılıyorsa içeriğini repo köküne yerleştir ve P01 ile mevcut iskeleti doğrula. TestFlight bağımsız son aşamadır. İlk fizik denemesi için Apple hesabı bilgisi gerekmez. İmzasız IPA’yı telefonda açmak için uygun bir imzalama adımı gerekir.

| Aradığın karar | Bölüm |
|---|---|
| Hangi dosyayı ne zaman ekleyeceğim? | [1 · Repo ve kapsam](#repo) |
| SwiftUI, SpriteKit ve Swift 6 nasıl birlikte çalışacak? | [2 · Sahne ve zaman](#sahne) |
| Fırlatma, eğim ve temas nasıl hesaplanacak? | [3 · Fizik](#fizik) |
| Üçlü, dörtlü, zincir ve taşma kuralları nasıl sınanacak? | [4 · Eşleşme](#eslesme) · [5 · Oyun modları](#modlar) |
| Ses, titreşim ve akıcılık nasıl bir arada korunacak? | [6 · Geri bildirim](#his) · [7 · Performans](#performans) |
| GitHub’dan hangi çıktı alınacak? | [8 · CI/CD](#ci) · [9 · Kabul testleri](#test) |
| Sıradaki mesajı nasıl yazacağım? | [10 · Kopyalanabilir komutlar](#komut) · [Teknik kaynaklar](#kaynak) |

<a id="repo"></a>

## 1 · Repo ve kapsam

`TiltFuse` geçici proje, scheme ve ürün adıdır. `com.example.tiltfuse` yer tutucudur. Hiçbir mağaza adı veya kimlik rezerve edilmedi. Oyunun adı, sanatı ve sesleri özgün olacak. Reklam, hesap, ağ zorunluluğu, enerji sınırı, abonelik ve oyun avantajı satan ürün yok.

**Ana briften korunanlar** tek elle oynanış, 180–220 ms kaynaşma, eğim ve sallama, kademeli renk sayısı, üç oyun modu, pentatonik ses ve dokunsal geri bildirim. Aşağıdaki tercihler, uygulamaya başlamak için önerilen varsayımlardır. Ayarlanabilir sayıları `GameTuning` içinde tut.

| Konu | İlk tercih | Neden |
|---|---|---|
| Cihaz | iOS 17+, iPhone, dikey, 360 × 600 sahne birimi | Tek koordinat sistemi ve tutarlı tek el testi |
| Yazılım | Xcode 26.3, iOS 26.2 SDK, Swift 6 dil modu | `macos-15` üzerinde sabit araç zinciri, modern eşzamanlılık denetimi |
| İlk oynanabilir hedef | P01–P06, elle sıfırlanabilen deneme tahtası | Fırlatma ve eşleşme hissini modlardan önce doğrula |
| İlk tam tur | P07 ile Endless Flow | Doğma, zorluk, kaybetme, kurtarma ve tekrar oynama |
| 5+ ödülü | En yakın iki uygun bloğu çek | İlk sürümde joker için ayrı renk ve eşleşme kuralı gerekmez |
| Günlük mod | Sabit dört renk, UTC tarihi, saf Swift üreteç | Beş oyun framework’ü sınırını korur |
| Dağıtım | Her doğrulamada imzasız IPA, ayrı manuel TestFlight | Normal geliştirmede imza anahtarları gerekmez |

**Bağımlılık sınırı.** Uygulamanın oyun katmanları SwiftUI, SpriteKit, CoreMotion, CoreHaptics ve AVFoundation kullanır. Standart Swift ve bu SDK’ların temel veri tipleri serbesttir. Saf `Core/` hiçbir Apple oyun nesnesi veya servis taşımaz. Derleme tarafında yalnızca Xcode, macOS araçları, iki resmî GitHub Action ve imza profili okumak için macOS Foundation kullanan küçük bir Swift betiği vardır. CocoaPods, SPM paketi, XcodeGen, Tuist, gem kurulumu veya ses paketi gerekmez.

Ana analizde geçen GameplayKit yerine bölüm 5’teki sabit algoritma kullanılır. ReplayKit klipleri, StoreKit kozmetikleri ve bahşişler bu kapsamın dışındadır. Günlük kart SwiftUI ile cihazda oluşturulabilir. Bu kararlar günlük oyun, reklamsızlık ve çevrimdışı çalışma hedeflerini korur.

### 1.1 · Hedef dosya ağacı

Her satırdaki numara dosyanın ana geliştirme aşamasını gösterir. `✓` eşlik eden ZIP’te fiziksel olarak mevcut olduğunu belirtir. Kalan yollar ilgili aşamada oluşturulur. Boş klasör veya çalışmayan boş sınıf ekleme.

```text
TiltFuse/                                    repo kökü
  .gitignore                                  ✓ P01
  README.md                                   ✓ P01
  .github/workflows/
    ci.yml                                    ✓ P01
    testflight.yml                            ✓ P13
  ci/
    toolchain.sh                              ✓ P01
    verify.sh                                 ✓ P01
    unsigned.sh                               ✓ P01
    Profile.swift                             ✓ P13
    testflight.sh                             ✓ P13
  Config/
    Base.xcconfig                             ✓ P01
    Info.plist                                ✓ P01
  TiltFuse.xcodeproj/
    project.pbxproj                           ✓ P01
    xcshareddata/xcschemes/TiltFuse.xcscheme  ✓ P01
  TiltFuse/                                   iOS uygulama hedefi
    App/
      TiltFuseApp.swift                       ✓ P01
      GameRoot.swift                          ✓ P01
      GameSession.swift                         P02
      GameHUD.swift                             P06
      ModePicker.swift                          P11
    Game/
      GameScene.swift                         ✓ P01
      BlockNode.swift                           P02
      BlockRegistry.swift                       P02
      ContactRecorder.swift                     P04
      BoardSampler.swift                        P04
      EffectRenderer.swift                      P06
    Core/
      Board.swift                             ✓ P04
      MatchFinder.swift                       ✓ P04
      GameClock.swift                           P02
      GameTuning.swift                          P02
      ThrowModel.swift                          P03
      ContactGeometry.swift                     P04
      FuseResolver.swift                        P05
      CascadeScorer.swift                       P06
      BoardDirector.swift                       P07
      TiltFilter.swift                          P08
      FeedbackEvent.swift                       P09
      GameMode.swift                            P11
      DailySequence.swift                       P11
    Physics/
      BodyFactory.swift                       ✓ P01
      DragController.swift                      P03
      ImpulseDriver.swift                       P03
      MotionController.swift                    P08
      AimAssist.swift                           P08
    Audio/
      ToneBank.swift                            P09
      AudioController.swift                     P09
    Haptics/
      HapticPatterns.swift                      P10
      HapticController.swift                    P10
    Helpers/
      NodePool.swift                            P02
      FeedbackRouter.swift                      P09
      SettingsStore.swift                       P11
      FrameMetrics.swift                        P12
    Resources/
      Board.atlas/                              P12
      Assets.xcassets/AppIcon.appiconset/        P13
      Localizable.xcstrings                     P11
    PrivacyInfo.xcprivacy                     ✓ P01
  Tests/                                      macOS üzerinde saf Swift testleri
    CoreChecks.swift                          ✓ P01
    ThrowChecks.swift                           P03
    ContactChecks.swift                         P04
    FuseChecks.swift                            P05
    CascadeChecks.swift                         P06
    DirectorChecks.swift                        P07
    MotionChecks.swift                          P08
    FeedbackChecks.swift                        P09
    ModeChecks.swift                            P11
  docs/
    TiltFuse-Modular-Tech-Spec.md             ✓ P01
    DeviceChecks.md                             P12
```

**Hedef üyeliği.** `PBXFileSystemSynchronizedRootGroup` yalnızca içteki `TiltFuse/` klasörünü uygulamaya bağlar. Bu klasörün içine eklenen Swift dosyalarını ikinci kez `Compile Sources` listesine elle yazma. `Config/Info.plist` hedefin dışındadır ve `INFOPLIST_FILE` ile bir kez işlenir. `Tests/`, `ci/`, `docs/` uygulama paketine girmez. Ortak scheme’in `BlueprintIdentifier` değeri `PBXNativeTarget` kimliğiyle aynı kalır.

**ZIP’in durumu.** İlk sahne yerçekimi altında düşen 12 düz renkli blok, çerçeve, duraklatma ve yeniden bırakma içerir. Saf BFS çözümleyicisi ile 10 kontrol ayrıca hazırdır. Bu çözümleyici sahneye P04’te bağlanır. Sürükleme, puan, kaynaşma, ses, titreşim, sensör, final atlası ve mağaza ikonu sonraki aşamalardadır. ZIP’i tam oyun veya imzalı sürüm olarak değerlendirme.

<a id="sahne"></a>

## 2 · SwiftUI, SpriteKit ve Swift 6 sözleşmesi

### Sahnenin ömrü

`TiltFuseApp` tek `WindowGroup` açar. `GameRoot` sahneyi oturum başında bir kez oluşturur. ZIP bunu `@State` ile yapar. P02’de aynı sahiplik `@MainActor GameSession` içine taşınır. Puan, karanlık mod, menü veya ses ayarı değiştiğinde sahnenin kimliği korunur. Yeni tur için tek bir `runID` üret. Önceki turun sıra bekleyen olaylarını sil.

```swift
// GameRoot.body içinde, sahne oluşturulduktan sonra
SpriteView(
    scene: scene,
    isPaused: paused,
    preferredFramesPerSecond: paused ? 30 : 120
)
.id(ObjectIdentifier(scene))
.aspectRatio(360.0 / 600.0, contentMode: .fit)
```

Sahne `.aspectFit` ve sol alt köken kullanır. HUD ve alt kontrol şeridi SwiftUI güvenli alanında kalır. Tamamen duraklatılmış `SpriteView` yeni kare üretmeyebilir. 30 hedefi yalnızca görünür ve çizim yapan menüler için anlamlıdır. Çalışma hızını talep edilen kare sayısından çıkartma.

| Bölüm | Sahiplik ve tip sınırı |
|---|---|
| `GameSession` ve SwiftUI | `@MainActor`. Başlat, duraklat, yeniden başlat ve tercih değişikliklerini yönetir. Yalnızca değişen skor, süre ve durum görünür arayüze gider. |
| `GameScene` ve düğümler | Ana aktörde ve SpriteKit kare çağrılarında çalışır. `SKNode`, `SKPhysicsBody`, `SKPhysicsContact` ve `SKTexture` arka görevlerden erişilmez. |
| `Core/` | `struct` ve `enum`, saf fonksiyonlar, açık `Sendable`. Kimlik `UInt64`, zaman `Double` saniye, skor `Int64`, renk `UInt8` tabanlı enum. SpriteKit sınırında `CGFloat` dönüşümü bir kez yapılır. |
| `ContactRecorder` | Ayrı `NSObject, SKPhysicsContactDelegate` uyarlayıcısı. Sahne güçlü referans tutar. Callback içinde sadece gövde kimlikleri, temas türü ve skaler darbe kopyalanır. |
| `MotionController` | Tek `CMMotionManager`. Ana döngü son sensör örneğini okur. Aynı zaman damgası iki kez filtreye girmez. |
| `AudioController` | Tek sahipli bir aktör. Grafik, tamponlar ve ses kanalları bu aktörde kalır. Dışarıdan sadece `Sendable` ses komutları gelir. |
| `HapticController` | `@MainActor` üzerinde tek motor ve önceden hazırlanmış oynatıcılar. Sistem callback’i yalnızca durum/nesil bilgisini sahibine iletir. |

**Swift 6 ayrıntısı.** Varsayılan izolasyonu proje genelinde `MainActor` yapma. Arayüz sahiplerini açıkça işaretle. SDK’nın izole olmayan temas protokolünü ana aktördeki oyun sınıfına doğrudan eklemek yerine yukarıdaki küçük uyarlayıcıyı kullan. Temas kaydı aynı senkron simülasyon adımında tüketilir. Bir kimlik için `ObjectIdentifier(body)` yalnızca o karede geçerlidir. Havuzdan yeniden verilen nesneler yeni `BlockID` alır. Eski gövdenin olayı yeni bloğa taşınmaz. `@unchecked Sendable`, `nonisolated(unsafe)` veya toplu uyarı susturma kullanma.

### Bir karede sıralama

| Aşama | Yapılacak iş | Kesin sınır |
|---|---|---|
| Dokunma / SwiftUI | `begin, move, end, cancel` komutlarını sırala. Aradaki hareket örneklerini sınırlı tamponda birleştir. | `begin` ve `end` aynı karede geldiyse ikisini de koru. |
| `update(_:)` | Saati ilerlet, süresi dolan kümeleri tek grupta çöz, planlanan kilitleri ve kaldırmaları uygula. Sonra girdi, yerçekimi, doğma ve kuvvetleri işle. | Simülasyona girerken aynı blokta tek sahip bulunur. |
| `didBegin / didEnd` | Temas çiftini, aşamayı, normali ve `collisionImpulse` değerini kaydet. | Gövde silme, kuvvet uygulama, puan veya ses başlatma yok. |
| `didSimulatePhysics()` | Temasları eşleştir, o karenin konumlarını oku. Gerekirse grafı kur, kaynaşma/taşma kararlarını kaydet. | Yeni fizik değişiklikleri sonraki `update` başında uygulanır. |
| `didFinishUpdate()` | Ses ve titreşim olaylarını önceliklendir, değişmiş HUD değerlerini ilet, sayaçları güncelle. | Kare başına yeni `Task`, disk yazımı veya grafiği SwiftUI’a kopyalama yok. |

**Zaman modeli.** `GameClock` ilk karede ve arka plandan dönüşte `dt = 0` üretir. Aktif süreyi `update(_:)` zaman farkından al. Her karede ilk olarak Blitz süresinin bitip bitmediğini denetle. Süre bittiyse bekleyen çözüm ve girdileri kapat. Oyun duraklatıldığında giriş iptal edilir, sensör durur, ses ve titreşim kesilir. Devamda sensör tabanı yeniden ölçülür. Yeni bir tur açılmaz.

- `activeTime` yalnızca oyun ön planda ve açıkken ilerler. Blitz süresi ile 35 ms hitstop bitişi bu saati kullanır. Cihaz takılırsa gerçek aktif süreyi kaybetme.
- `playTime` aktif süreden hitstop ile örtüşen kısmı çıkarır. Kaynaşma, doğma, zincir, taşma ve sallama beklemesi bu saattedir. Bir karenin yalnızca 10 ms’si donmuşsa geri kalan süreyi işle.
- Fizik yardım kuvveti için `dtControl = min(dt, 1/30)` kullan. Uzun bir kareden sonra birden çok blok veya tarama üretme. Fizik motorunu ayrıca elle adımlama.
- `×3+` çözümünde `physicsWorld.speed = 0` yap. `activeTime` bitişi aşınca eski hızı geri yükle. Efekt katmanı çalışmaya devam eder. Bu amaçla `sleep`, `Timer` veya `scene.isPaused` kullanmak, donmayı kaldıracak döngüyü de durdurabilir.

<a id="fizik"></a>

## 3 · Fizik ve tek parmakla kontrol

### 3.1 · Gövde ve sınırlar

`BlockNode` bir `SKNode` kökünden ve `face` adlı `SKSpriteNode` çocuğundan oluşur. Gövde kökte kalır. Gölge, vurgulama, büyütme ve esneme yalnızca görsel çocuğa uygulanır. Blok kenarı `B = 40` sahne birimi ile başlar. `BodyFactory` merkez etrafında her köşeden `0.12 B` kırpar ve sekiz köşeyi saat yönünün tersine bağlar. İçbükeylik, eğri veya kendiyle kesişme yoktur.

| Alan | Değer / kural |
|---|---|
| Gövde | `SKPhysicsBody(polygonFrom:)`, `isDynamic = true`, `allowsRotation = true`, `affectedByGravity = true` |
| Malzeme | `friction = 0.18`, `restitution = 0.32`, `linearDamping = 0.35` |
| Dinlenme | SpriteKit’in `isResting` durumunu oku. `allowsResting` adlı bir Swift özelliği atama. Sürekli sıfır kuvvet göndererek uyuyan gövdeleri uyandırma. |
| Blok | `category = 1 << 0`, `collision = block \| wall`, `contactTest = block \| wall` |
| Çerçeve | `category = 1 << 1`, `collision = block`, `contactTest = 0`. Blok tarafının maskesi bildirimi ister. |
| Taşma | `y = 520` çizgisi görseldir. Fiziksel duvar veya çarpışma üretmez. |
| Hassas çarpışma | Yalnızca en son hızlı fırlatılan blokta etkinleştir. Hız 7 B/s altına indiğinde, ikinci sert temasta, yeni atışta veya 0.6 sn sonunda kapat. |

### 3.2 · Yakala, sürükle, bırak

1. **Tek giriş kaynağı seç.** Tahtanın gerçek görüntü alanında `DragGesture(minimumDistance: 0, coordinateSpace: .local)` kullan. Başlangıç noktasını ilk örnek olarak sakla. Jest kesilmesini `@GestureState` sıfırlanmasıyla ele al. SpriteKit dokunma işleyicisi ekleyerek aynı hareketi iki kez işleme.
2. **Koordinat dönüştür.** Kapsayıcı boyutu `w × h` ise `s = min(w/360, h/600)`, `ox = (w−360s)/2`, `oy = (h−600s)/2`. Sahne noktası `((x−ox)/s, 600−(y−oy)/s)` olur. Tahta dışında başlayan dokunuşu atla. Sahne içinden çıkmış sürüklemeyi güvenli sınıra sıkıştır. SpriteKit’in kendi sahne koordinatlarını kullanırsan ikinci kez Y tersleme.
3. **Kimliği kilitle.** Dokunulan fizik çokgenine göre en öndeki uygun bloğu seç. Çakışmada önce merkeze uzaklık, sonra küçük `BlockID` kazanır. Havada da seçilebilir. `held`, `fusing` ve `retiring` durumlarını başka bir tutuşa açma. Parmağın başlangıç ofsetini koru. Görsel `1.12×`, yüksek `zPosition` ve yumuşak gölge alır.
4. **Takip et.** Tutulan gövde dinamik ve çarpışabilir kalır. Yalnızca yerçekimini kapat. Hedefi parmağın 0.65 B yukarısına yumuşakça taşı. Kökü her karede ışınlamadan, hedef konum hatasını sınırlı hedef hıza dönüştür. İşaretçi altındaki duvar ve bloklar geçilemez. `held` gövdeyi eşleşme ve taşma kararından çıkar.
5. **Bırak.** Son 80 ms’deki en fazla 8 farklı zamanlı örnekten hızı hesapla. En eski ve en yeni örnek arasında en az 12 ms yoksa veya parmak 80 ms sabit kaldıysa hız sıfırdır. Toplam sürükleme mesafesi hızı belirlemez. Önce tutulma ayarlarını geri al, sonra yalnızca bir kez impuls uygula. Değerleri fizik sınırında CGVector’a dönüştür ve kök gövdede `body.applyImpulse(impulse)` çağır.
6. **İptal et.** Arama, uygulama değişimi ve yarım kalan jest durumunda hızı söndür. Yerçekimi, görsel ölçek, gölge ve dokunma sahipliğini geri yükle. Ek impuls veya puan üretme.

```text
vFinger   = (pLast − pFirst) / dt                         [sahne birimi/sn]
vThrow    = clampLength(0.90 × vFinger, 24 × B)           [sahne birimi/sn]
vTarget   = vThrow / K                                    [fizik hız birimi]
deltaV    = vTarget − body.velocity
impulse   = body.mass × deltaV
```

`K`, `ImpulseDriver` içindeki kalibrasyon katsayısıdır. Ekran noktası ile fiziksel metreyi bire bir varsayma. İlk denemede kontrollü, boş bir tahtada yerçekimi ve sönümlemeyi kapat. Bilinen `Δv` için `J = m × Δv` uygula. 100 ms’deki konum değişiminden `K = |Δp| / (Δt × |Δv|)` ölç. Sonucu aynı sahne ölçeğinde sabit ayar olarak kullan. Uçuş hızı ve durulma kontrollerini konum değişiminden ölçerek ayrı cihazlarda karşılaştır. Ölçüm düzeneğini dağıtım derlemesine ekleme.

**Örnek.** Son 60 ms’de parmak 24 birim sağa, 48 birim yukarı giderse ham hız `(400, 800)`, hedef sahne hızı `(360, 720)` olur. Önceki takip hızı çıkarıldığı için fırlatma iki kez hızlanmaz. `|vThrow| > 8 B/s` olduğunda atlas noktalarıyla kısa yön çizgisi göster.

### 3.3 · Son %15 ve hareket sensörü

**Yumuşak nişan yardımı.** Atış sırasında mevcut hız ve yerçekimiyle 0.6 sn’ye kadar 12 örnek içeren bir yol tahmini yap. İlk olası temas zamanını `T` kabul et. Güvenilir hedef yoksa yardım kapalıdır. `0.85T ≤ t < T` aralığında, tahmini temas noktasının 1.25 B çevresindeki aynı renkli bitişik ikilileri ara. En yakın çiftin erişilebilir yüzüne yönel. Duvarın arkasına çekme. Toplam yön değişimi 4° ile sınırlı olsun. Hız büyüklüğünü artırma. İlk gerçek temasta, yeni tutuşta veya hedef kaybolduğunda bitir. Son %15, tahmini uçuşun son dilimidir. Bu yardım eşleşme kenarı oluşturamaz.

**Eğim.** `CMMotionManager` için `deviceMotionUpdateInterval = 1.0 / 60.0` seç. `isDeviceMotionAvailable` ise `startDeviceMotionUpdates()` başlat ve `deviceMotion` değerini `update` içinde çek. Her yeni `timestamp` için `gravity` vektörünü işle. İlk geçerli örnek filtreyi başlatır. 12 kararlı örneğin ortalaması, telefon yatay tutulurken de geçerli başlangıç tabanıdır. Hareketliyse kısa süre aşağı yerçekiminde kal. Kullanıcıya yeniden merkezleme seçeneği ver.

```text
filtered = 0.85 × previous + 0.15 × raw
tilt     = asin(clamp(filtered.x, −1, 1)) − asin(clamp(baseline.x, −1, 1))
q        = sign(tilt) × clamp((abs(tiltDegrees) − 7) / (30 − 7), 0, 1)
angle    = q × 32 × π / 180
gravity  = (9.8 × sin(angle), −9.8 × cos(angle))
```

`asin` çıktısını `tiltDegrees` için `180/π` ile dönüştür. Dönüşün yönünü gerçek cihazda kontrol et. Telefon sağa eğildiğinde bloklar sağa akmalıdır. Değişim küçükse aynı `physicsWorld.gravity` değerini tekrar yazma. Geçerli ölçümü `physicsWorld.gravity = CGVector(dx: gx, dy: gy)` ile uygula. Ölçüm 250 ms’den eskiyse, sensör kapalıysa veya veri yoksa yumuşakça `(0, −9.8)` değerine dön. Sensör olmadan tüm temel oyun oynanabilir.

**Sallama.** Yerçekiminden ayrıştırılmış `userAcceleration` büyüklüğünü izle. İlk ayar olarak 350 ms içinde 1.35 g üstünde iki tepe ve aralarında 0.45 g altına iniş ara. Tetiklenirse uygun serbest bloklara tek seferlik yukarı `4–7 B/s` ve yatay `±1.5 B/s` hız değişimi uygula. Aynı 8 sn içinde yeniden tetikleme. Sallama ile doğan rastgelelik günlük blok sırasının üretecine dokunmaz. Kullanıcı eğimi kapatırsa aynı bekleme süresine bağlı erişilebilir bir “Karıştır” düğmesi sun.

<a id="eslesme"></a>

## 4 · Temas grafı, kaynaşma ve puan

### 4.1 · Hangi bloklar bağlı?

`BoardSnapshot` yalnızca uygun `[BlockID: BlockColor]` ve `Set<ContactEdge>` taşır. `ContactEdge(a,b)` daima `(min(a,b), max(a,b))` saklar. Dönen fizik gövdesini, `frame` dikdörtgenini veya görselin büyütülmüş ölçüsünü saf çekirdeğe taşıma.

1. `didBegin` ve `didEnd` değişen kimlikleri işaretler. Aynı karede kaydedilen bir başlama ve ayrılma, o karede gerçekten temas eden üçlünün kaçmaması için en fazla bir tarama boyunca tutulur. Önceki karelerin ayrılmış çiftlerini biriktirme.
2. `update` içinde her 50 ms’de bir tam tarama iste. Yeni temas veya aktif kaynaşmaya komşu değişikliği varsa sonraki periyodu beklemeden o karenin fizik sonu örneğini kullan. Kare başına en fazla bir çözüm yap. Dinlenen bir tahta da kontrol edilir.
3. `didSimulatePhysics` içinde `allContactedBodies()` ve o karenin gerçek temaslarını birleştir. Duvarlar, kendisiyle kenarlar, bilinmeyen veya emekli kimlikler, eldeki blok ve farklı renkler elenir. Dinlenirken oluşan dar boşluklar için bir uzamsal kova tablosu kullan. Kova kenarı `1.5 B`, arama aynı kova ve sekiz komşusudur. Bu tablo oyunu ızgaraya bağlamaz.
4. Yakınlık yedeğinde yalnızca durulmuş çiftler geçerlidir. Merkezler arası uzaklık iki çevrel yarıçapın toplamı artı 2.5 birimden büyükse çifti ele. Kalanlarda döndürülmüş sekizgenlerin kenarları arasındaki en kısa mesafeyi hesapla. Kesişen çokgenler sıfır boşluk sayılır. Ardışık iki örnekte de yüzey boşluğu `≤ 2.5` sahne birimi ise bağla. Merkezlerin 2.5 birim yakın olmasını istemek normal bir 40 birimlik blok çiftini kaçırır.
5. `MatchFinder.components(in:minimum:)` ile aynı renkli bağlı bileşenleri BFS üzerinden bul. Başlangıçları ID’ye göre sırala. Gördüğün düğümü kuyruğa eklerken işaretle. `removeFirst()` yerine ilerleyen indeks kullan. Üyeleri küçükten büyüğe döndür. Tarama `O(V+E)`, standart çıktı sıralaması ayrıca `O(V log V)` maliyetlidir. İkili yardımında `minimum: 2` sonucundan sadece `count == 2` seç.

**Örnek tahta.** Aynı renkte `1–2, 2–3, 2–4` temasları tek bir dört üyeli bileşen üretir. Farklı renkteki `5`, `4` ve `6` ile temas etse de iki renk arasında köprü kuramaz. Aynı renkli iki ayrı üçlü yalnızca ortak bir geçerli kenarla birleşir.

### 4.2 · 200 ms’lik pencere

`FuseResolver` saf bir durum makinesidir. Girdi `playTime` ve sıralı bileşenlerdir. Çıktı kilitleme, büyüme, birleşme ve bir kez çözülen `PopBatch` olaylarıdır. Kimlik başına tek sahip kaydı tut. Zamanı testlerde tam sayı mikrosaniyeye dönüştürerek sınır değerlerini doğrula.

| Durum / olay | Karar |
|---|---|
| Serbest üçlü ilk kez oluştu | `fuseID`, üye kümesi ve `deadline = now + 0.200` sakla. Aynı karede mantıksal olarak kilitle. Işık, kısa titreşim ve görsel salınım başlar. |
| Kilit sahneye uygulanıyor | Hız ile darbe normalini kaydet. Bir sonraki `update` içinde yüzleri sabit tutmak için gövdeleri geçici statik yap. İç bağlantıları sakla. Statik gövdelerin birbirine temas bildirmesine güvenme. |
| Bir üye kümeden koptu | Kısa manyetik kilit süresince kayıtlı üye korunur. Yeni eşleşme oluşturamaz. Kaynaşan blok tekrar tutulamaz. |
| Dördüncü veya beşinci üye geldi | `now < deadline` ise aynı renkteki yeni üyeleri sadece bir kez ekle. İlk bitiş saati değişmez. Başlangıç sesini tekrar çalma. |
| İki aktif küme aynı renkte köprüyle birleşti | Daha küçük `fuseID` ve en erken bitiş kazanır. Üyeleri birleştir, eski olayları ve iptal edilen titreşimi temizle. |
| `now ≥ deadline` | Önce dolan kümeleri çöz. Eşikte gelen blok önceki ödüle katılmaz. `retiring` üyeleri graf ve kayıttan atomik çıkar. Sonra efekt ve havuza iade işle. |
| Yeni oyun / duraklatma | Yeniden başlatmada tüm kayıtları sil. Duraklatmada kalan süreyi dondur ve titreşimi kes. Devamda ikinci kez başlangıç üretme. |

### 4.3 · Ödüller ve zincir

| Küme | Puanın tabanı | Tek fizik sonucu |
|---|---:|---|
| 3 | 300 | Temiz patlama. Yakındaki bloklar boşluğa serbestçe düşer. |
| 4 | 400 | Merkezden `R = 3 B` içinde dışarı şok dalgası. `Δv = 6 B/s × max(0, 1−d/R)²`. Sıfır uzunlukta vektörü normalize etme. |
| 5+ | `100 × n` | Aynı renkli en yakın iki serbest bloğa merkeze doğru tek, sınırlı çekim. Uygun aday sayısı daha azsa mevcutları kullan. Çekilenler otomatik puan kazanmaz. |

Tüm aynı kare patlamalarını bir `PopBatch` altında topla. Önce emekli olacak bütün kimlikleri ayır, sonra komşu etkilerini kalanlara uygula. Aynı adayın iki kez ödüle sayılmasını engelle. Aynı karede iki bağımsız üçlü `600 × 1` verir. Sıralamadan dolayı ikinci üçlüye ×2 yazılmaz.

**Çarpan önerisi.** Bir önceki dolu çözümden itibaren `0 < Δt < 2.5 sn` ise yeni dalga bir kademe yükselir. Aksi halde ×1’e döner. Oyuncunun seri eşleşmesiyle fiziksel zincir aynı pencereden yararlanır. Sonraki nota da aynı sayaçtan türetilir. `×3+` dalga başına yalnızca bir 35 ms hitstop üret. Fiziksel darbeyi patlama başına bir kez uygula. Ekran kare hızına göre ikinci puan üretme.

| Oyun zamanı | Olay | Biriken puan | Duyulan sonuç |
|---|---|---:|---|
| 0.000 sn | Üçlü başladı | 0 | 180 ms yükselen kaynaşma hissi |
| 0.170 sn | Dördüncü blok temas etti | 0 | İlk bitiş hâlâ 0.200 sn |
| 0.200 sn | Dörtlü çözüldü | 400 | Do, 65 Hz ve şok |
| 0.750 sn | Düşen üçlü çözüldü | 1.000 | Re, ×2 |
| 1.200 sn | Yeni üçlü çözüldü | 1.900 | Mi, ×3, bas ve 35 ms donma |
| 3.700 sn | Tam 2.5 sn sonra başka üçlü | 2.200 | Do, ×1 |

Tablodaki zamanlar mantıksal sınırları gösterir. Görüntü, eşik aşıldıktan sonraki ilk uygun karede güncellenir.

<a id="modlar"></a>

## 5 · Doğma, zorluk ve üç oyun modu

**Endless Flow.** Dört renkle başla. Puan `≥ 2.500` olunca beşinci, `≥ 8.000` olunca altıncı rengi aç. İlk doğma aralığı önerisi `max(0.55, 1.65 − 0.26 × ln(1 + score / 1000))` saniyedir. Bölmeyi kayan noktayla yap. Yeni bloğun merkezini `y = 568` düzeyinde tut. Önce çakışmayan bir X konumu seç. Uygun boşluk yoksa yeni kimlik ve renk tüketmeden kısa süre ertele. Birikmiş doğmaları tek karede boşaltma.

**Kurtarma ağırlığı.** Doluluk ölçümü, çizgi altındaki blok yüzeylerinin alanını `360 × 520` alanına bölerek yaklaşık hesaplanır. Her blok için çizgi altına düşen payı kullan. Elde tutulan tek blok, yardım sistemini tetiklemek için doluluğu değiştirmesin. Oran aşağıdan `%70` üzerine geçtiğinde geçerli ikililerin renklerini bir kez kaydet. Sonraki iki başarılı doğma için bu renklere `1.275`, diğer renklere `1.0` ağırlığı ver ve toplamla normalize et. Bu, ham ağırlıkta %27.5 artıştır. Dört renk ve tek adayda gerçek olasılık `1.275 / 4.275 ≈ %29.82` olur. Eşik üstünde kaldıkça sayacı sıfırlama. Yeniden kurulma eşiği %65’tir. İkili yoksa normal dağılımı sürdür.

**Taşma.** Her blok için döndürülmüş gövdenin en yüksek köşesini ölç. Çizgiyi geçmiş, tutulmayan ve kaynaşmayan blokta `isResting` veya en az 150 ms boyunca hız `< 0.12 B/s` ve açısal hız `< 0.15 rad/s` koşulu sağlanırsa 3 sn geri say. HUD en erken bitişi gösterir. Tutulan, çözülen ya da çizgi altına geri dönen blok kendi sayacını iptal eder. Başka bir riskli bloğun süresi korunur. Aynı anda son geçerli kurtarma girdisi ve süre sonu varsa o karede kaldırma ve tutma işlemleri taşma kararından önce gelir.

**2-Minute Blitz.** Tur 120 aktif saniyeyle başlar. Fever kuralı her `×2+` çözümünde tek puan ve `+0,5 sn`, beş puanda ek `+5 sn` ve sayaç sıfırlamadır. Tam döngü `+7,5 sn` kazandırır. Süre bittiğinde yeni temas ve giriş kabul edilmez. Önceden oluşmuş fakat bitmemiş kaynaşmalar ek süre veya puan vermez. Duraklatma süresi sayılmaz. Taşma bu modda da turu bitirir.

**Daily Seed.** Tur başında UTC Gregoryen tarihi sayısal `YYYYMMDD` olarak bir kez oku. Aynı gün ve `rulesVersion = 1` için aynı renk sırasını üret. Bu modda renk havuzu ve doğma aralığı puandan bağımsızdır. Öneri dört renk ve 1.25 sn aralıktır. Yardım ağırlığı devre dışıdır. İlk 100 başarılı doğma veya taşma turu sonlandırır. Son bloktan sonra mevcut eşleşmelerin tamamlanması için en çok 3 oyun saniyesi tanı. Skor kartında tarih, puan, en yüksek kombo ve kuralların sürümü görünür. Gelecek renkler veya çözüm görüntüsü bulunmaz.

```swift
// TiltFuse/Core/DailySequence.swift · P11
struct DailySequence: Sendable {
    private var state: UInt64

    init(dayUTC: UInt64) { state = dayUTC }

    mutating func nextColorIndex() -> Int {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return Int((z ^ (z >> 31)) & 3)
    }
}
```

Bu SplitMix64 örneğinde `20261217` için ilk 12 indeks `[0, 1, 1, 0, 0, 0, 3, 3, 0, 2, 2, 3]` olmalıdır. İndeksler sabit `[mint, coral, violet, honey]` dizisine karşılık gelir. Gece yarısı devam eden tur değişmez. Rastgele parçacık, sallama ve doğma konumu kendi ayrı dizilerini kullanır. Günlük mod aynı renk sırasını garanti eder. Farklı sensörler ve kare süreleri altında SpriteKit fiziğinin bire bir aynı sonucu vereceği varsayılmaz.

<a id="his"></a>

## 6 · Dosyasız ses ve dokunsal geri bildirim

### 6.1 · Tek olay, iki bağımsız çıkış

`GameScene`, `FeedbackEvent` değerlerini üretir. `FeedbackRouter` aynı `runID + eventID` çiftini ikinci kez oynatmaz. Ses ve titreşim ayrı ayrı kapatılabilir. Hata veya donanım eksikliği skoru ve fiziği etkilemez. Aynı karede basit çarpışma, kaynaşma ve büyük ödül yarışırsa en güçlü dokunsal deseni seç. Tekrarlayan fizik temasları müzikal notayı bastırmasın.

| Olay | Ses kararı | Core Haptics deseni |
|---|---|---|
| Yakalama | Tek, kısa ve kuru tık | Transient, yoğunluk 0.40, keskinlik 0.70 |
| Blok / duvar | Darbeyle artan düşük seviyeli 30 ms ses | Transient, yoğunluk 0.15–0.50, keskinlik 0.40 |
| Kaynaşma | İsteğe bağlı hafif yükseliş, üyeler eklendikçe yeniden başlatılmaz | 180 ms continuous, yoğunluk 0.15’ten 0.45’e yükselir, keskinlik 0.30 |
| Standart üçlü | Malzeme sesi ve zincir notası | 0 ve 25 ms’de iki transient, yoğunluk 0.75, keskinlik 0.85 |
| Dörtlü veya ×3+ | Nota ve 65 Hz bas | 1.00 / 0.90 transient, ardından 120 ms sönümlü continuous |
| 5+ | Nota ve kısa üst harmonik. Bas yalnızca ×3+ koşulu da sağlanıyorsa eklenir. | Güçlü tek vurgu ve 120 ms kuyruk, yeni çekilen adaylar için tekrar yok |

### 6.2 · AVFoundation tasarımı

`AVAudioEngine` için bir `mainMixerNode`, dört çarpışma kanalı ve dört müzikal `AVAudioPlayerNode` önceden bağla. Aktif çıkış biçimine uygun `AVAudioPCMBuffer` üret. Örnekleme hızı geçersizse oturumu sessiz başlat, uygun rota geldiğinde yeniden hazırla. Kanal formatı ile tampon örnekleme hızı eşleşsin. `AVAudioSession.Category.ambient` ile sessiz anahtarına ve diğer uygulamaların sesine uy. Mikrofon, arka plan sesi, ağ veya harici ses dosyası gerekmez.

| Katman | Üretim kuralı |
|---|---|
| Malzeme | 30 ms deterministik geçici sinyal. Mat ahşap için sönümlü alçak kısmi ton, buzlu cam için yüksek ve kısa harmonikler, seramik için daha orta frekanslar kullan. |
| Nota | MIDI `[60, 62, 64, 67, 69, 72, 74, 76]`, yani Do–Re–Mi–Sol–La–Do–Re–Mi. `f = 440 × 2^((midi−69)/12)`. İlk nota Do4 ≈ 261.63 Hz. 8’den yüksek zincirde son notayı koru. |
| Gövde | `sin(2πft) + 0.22 sin(2π × 2.01ft)`. Yaklaşık 3 ms giriş, 220 ms sönüm ve kısa sıfıra dönüş ile marimba benzeri tını. |
| Bas | Yalnızca `n == 4 \|\| multiplier >= 3` için 65 Hz, 110 ms sönümlü sinüs. Aynı anda iki koşul sağlandığında tek bas çal. |

Örneğin 48 kHz’de 30 ms tık `1.440`, 110 ms bas `5.280` örnektir. Üretimi tur açılmadan yap. Ses işleme sırasında dosya okuma, bellek tahsisi, kilit, bekleme veya yeni motor oluşturma yoktur. Kanal toplamına pay bırak. En yoğun senaryoda karışım tepesi `0.95` altında kalsın. Müzikal kanallar doluysa en eski kuyruğu kısa söndür. Dört çarpışma kanalı doluysa sessiz darbeyi düşür.

**Darbe eşleme.** `u = clamp((J−Jmin)/(Jstrong−Jmin), 0, 1)` kullan. `J` ölçülen `collisionImpulse` değeridir. `Jmin` ve `Jstrong` gerçek cihazda kaydedilen darbelerin alt ve üst örneklerinden, `Jstrong > Jmin` olacak şekilde seçilir. Eşik altı olay sessizdir. Ses kazancı `0.16 × sqrt(u)`, dokunsal yoğunluk `0.15 + 0.35u` olur. Aynı bloğun iki kabul edilen çarpışması arasında en az 50 ms bırak. Çiftteki iki kimliğin sayacını da güncelle. Duvarın tüm tahtayı susturan ortak sayacı olmasın.

### 6.3 · Core Haptics ve kesintiler

- `CHHapticEngine.capabilitiesForHardware().supportsHaptics` kontrol et. Destek yoksa sessiz bir uygulama kullan. Cihazda açılış ve ilk vuruş gecikmesini ayrı değerlendir.
- `CHHapticPattern` ve oynatıcıları başlangıçta hazırla. Kaynaşma taban yoğunluğunu `0.45` ayarla. `.hapticIntensityControl` eğrisi çarpan olduğundan `1/3 → 1` kullan. Böylece gerçek hedef `0.15 → 0.45` olur. Erken iptal edilen kümenin sürekli sesini ve titreşimini durdur.
- `resetHandler` eski oynatıcıları geçersiz kılar. Sahip aktöre dön. Oyun aktifse motoru yeniden başlat ve oynatıcıları kur. Aksi halde bu işlemi dönüşe ertele. `stoppedHandler` durum değiştirir. Yalnızca uygulama aktif ve tercih açıkken tekrar başlat. Sürekli yeniden deneme döngüsü kurma.
- Kulaklık veya Bluetooth değişimi ve ses kesintisi sonrasında ses formatını tekrar oku. Gerekiyorsa tamponları yenile. Oyun arka plana gidince kanalları kes, eski olayları dönüşte biriktirip çalma. Gecikmiş callback’lerde `runID` eşleşmesini kontrol et.

<a id="performans"></a>

## 7 · Akıcılık, pil ve görsel dil

ZIP’teki düz renkli yüzler yalnızca ilk fizik denemesidir. Finalde tek `Board.atlas` içinde `@3x` yüzler, desenler, yön noktası, gölge ve parçacık dokusu bulunur. `SKTextureAtlas` tur öncesinde yüklenir. `SKSpriteNode` ve `SKEmitterNode` havuzlanır. Oyun döngüsünde `SKShapeNode`, yeniden doku üretimi veya SwiftUI ile kare başına çizim yoktur.

- Başlangıç kapasitesi olarak 64 blok ve 12 yayıcı hazırla. Kapasiteyi gerçek tepe sayısına göre artır. Görsel efekt yoğunluğunu önce azalt. Dolu havuzdan aktif bir bloğu çalma veya oyunu sessizce bitirme.
- İadede aksiyon, ebeveyn, `zPosition`, gölge, ölçek, hız, açısal hız, dinamiklik, hassas çarpışma, renk, eşleşme sahibi ve temas kaydını temizle. Yeniden kullanımda yeni kimlik üret. Parçacıklarda hedef düğümü ve simülasyonu sıfırla.
- Sert zemin temasında sadece `face` üzerinde 60 ms boyunca `1.12 × 0.88` esneme uygula ve normale dön. Parçacıklar kaydedilen hız ve darbe normalini miras alır. Hareketi Azalt etkinse sallanma ve yoğun parçacıkları azalt. Renkleri şekil/desenle de ayırt et.
- `Info.plist` içindeki doğru anahtar `CADisableMinimumFrameDurationOnPhone = true`. 120 Hz destekleyen cihazda 120 FPS iste. 60 Hz cihazı ve sistemin hız sınırlamalarını destekle. 120 FPS bütçesi 8.33 ms, 60 FPS bütçesi 16.67 ms’dir. Bu istek fizik motorunun sabit 120 Hz adımladığı anlamına gelmez.
- Fizik önceliklidir. Tıkanmada önce yayıcı sayısını ve yön noktalarını azalt. Gerekirse 60 FPS hedefine geç. Kaynaşma veya taşma sürelerini kare sayısıyla değiştirme. Arka planda sensör, ses ve titreşim çalışmasın.

**Yerel Mac olmadan ölçüm.** `FrameMetrics` geliştirme yapısında son 600 `update` aralığını halka tamponda tutsun. Saniyede bir p50/p95, 33 ms üstü kare adedi, aktif blok, tarama süresi, kanal ve havuz sayısı gösterilsin. İstenirse ayrı bir dahili IPA yapılandırmasında derlensin. Mağaza sürümünde görünmesin. Bu veriler GPU sunum zamanı veya enerji ölçümü yerine geçmez. Gerçek cihazda 60 ve 120 Hz sonuçlarını ayrı kaydet.

<a id="ci"></a>

## 8 · GitHub Actions ile Mac’siz derleme

### 8.1 · Araç zincirini sabitle

17 Aralık 2026 tarihli hedef `runs-on: macos-15`. İncelenen imajda varsayılan Xcode 16.4’tür. App Store Connect, 28 Nisan 2026’dan itibaren iOS yüklemelerinde en az Xcode 26 ve iOS 26 SDK ister. Bu nedenle iki iş de `ci/toolchain.sh` içinden `/Applications/Xcode_26.3.app/Contents/Developer` seçer. Xcode 26.3, iOS 26.2 SDK ve Swift 6.2.x sürümü doğrulanır. Derleyicinin yama sürümünü çalışma günlüğünden oku. `SWIFT_VERSION` dil modudur ve `6.0` kalır. SDK sürümüyle minimum iOS sürümü farklı ayarlardır.

| Yapı ayarı | Değer |
|---|---|
| `IPHONEOS_DEPLOYMENT_TARGET`, `TARGETED_DEVICE_FAMILY` | `17.0`, `1` |
| `SUPPORTED_PLATFORMS` / hedef | `iphoneos` / `generic/platform=iOS` |
| `SWIFT_VERSION`, `SWIFT_STRICT_CONCURRENCY` | `6.0`, `complete` |
| `SWIFT_TREAT_WARNINGS_AS_ERRORS`, `GCC_TREAT_WARNINGS_AS_ERRORS` | Her ikisi `YES` |
| `GENERATE_INFOPLIST_FILE`, `INFOPLIST_FILE` | `YES`, `Config/Info.plist`. Xcode bu girdiyi oluşturulan anahtarlarla birleştirir. |
| `MARKETING_VERSION`, `CURRENT_PROJECT_VERSION` | `0.1.0` ve başlangıçta `1`. Yüklemede ikinci değer ayrı verilir. |

Derleyici uyarıları derlemeyi durdurur. Derleme araçlarının başka uyarıları varsa imzasız iş çalışma günlüğüne ve GitHub uyarılarına işaret düşer. Temiz kabul için bu satırları ayrıca incele. Hiçbir sürüm kombinasyonu denenmeden uyarısız kabul edilmez. Araç zinciri değiştiğinde varsayılana sessiz geçiş yapma. İmaj envanterini, Apple’ın güncel yükleme eşiğini ve derleyici sürümünü birlikte güncelle.

### 8.2 · İmzasız IPA

`ci.yml` PR’da, `main` push’unda veya elle çalışır. Özel anahtar, sertifika ya da Apple hesabı kullanmaz. `actions/checkout` ve `actions/upload-artifact` gözden geçirilmiş tam commit SHA’larına bağlanır. Repo erişimi `contents: read` ile sınırlıdır. Simülatör açılmaz.

```bash
# Repo kökünde macos-15 job adımları
bash ci/verify.sh
bash ci/unsigned.sh
```

`verify.sh` plist’leri ve paylaşılan scheme’i denetler. `xcrun --sdk macosx swiftc -parse-as-library -swift-version 6 -strict-concurrency=complete -warnings-as-errors` ile `TiltFuse/Core/*.swift` ve `Tests/*.swift` tek bir komut satırı programına derlenir. `Tests/CoreChecks.swift` tek test girişidir. Yeni dosyaların `run()` işlevlerini buradan çağır. `precondition` kontrolleri başarısız olursa job da başarısız olur. Bu yol sadece saf mantığı çalıştırır. `xcodebuild` ayrıca gerçek iPhone hedefini derler.

```bash
# ci/unsigned.sh içindeki iki derlemenin Release karşılığı
export DEVELOPER_DIR=/Applications/Xcode_26.3.app/Contents/Developer
xcodebuild -project TiltFuse.xcodeproj -scheme TiltFuse \
  -configuration Release -sdk iphoneos -destination 'generic/platform=iOS' \
  -derivedDataPath "$RUNNER_TEMP/dd" \
  CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build
```

Betik hem Debug hem Release’i doğrular. Üründe `arm64`, `iPhoneOS`, ana çalıştırılabilir dosya, doğru ProMotion anahtarı ve `PrivacyInfo.xcprivacy` denetlenir. Yalnızca Release paketi `Payload/TiltFuse.app` altında sıkıştırılır. `dist/TiltFuse-unsigned.ipa` ve SHA-256 özeti 7 gün saklanır. GitHub Actions’taki **Artifacts** çıktısı dış ZIP olabilir. İçindeki IPA’yı uygun sertifikayla imzala. Bu paket App Store Connect’e yüklenmez.

### 8.3 · TestFlight

`testflight.yml` yalnızca `workflow_dispatch` ile `main` üzerinde çalışır. Tek iş seçildiğinde doğrulama, arşiv, dışa aktarma ve yükleme aynı çalışmada ilerler. İkinci onay kutusu yoktur. GitHub’daki `testflight` ortamını dağıtım için `main` ile sınırla. Listeye yalnızca oyuna ait değerleri gir. Anahtarları sohbete, repoya, `.xcconfig` içine veya çalışma günlüklerine koyma.

| GitHub alanı | Tür | Beklenen içerik |
|---|---|---|
| `APP_BUNDLE_ID` | Variable | App Store Connect’teki oyuna ait kayıtlı, açık bundle ID |
| `APPLE_TEAM_ID` | Variable | 10 karakterli geliştirici takımı kimliği |
| `APPLE_APP_ID` | Variable | Uygulama kaydının sayısal Apple ID’si |
| `ASC_PROVIDER_PUBLIC_ID` | Gerekiyorsa variable | Birden fazla sağlayıcı varsa ilgili public ID |
| `DISTRIBUTION_P12_BASE64` | Secret | Apple Distribution sertifikası ve özel anahtarı içeren tek .p12, Base64 |
| `P12_PASSWORD` | Secret | Yukarıdaki .p12 parolası |
| `APPSTORE_PROFILE_BASE64` | Secret | Aynı takım, bundle ID ve dağıtım sertifikasıyla oluşturulan App Store Connect profili |
| `ASC_KEY_ID`, `ASC_ISSUER_ID` | İki ayrı secret | Yükleme yetkili App Store Connect takım API anahtarının kimlikleri |
| `ASC_PRIVATE_KEY_BASE64` | Secret | O anahtara ait .p8 dosyasının Base64 karşılığı |
| `build_number` | Çalıştırma girdisi | Daha önce kullanılmamış, artan tam sayı. Şablon 1–9999 kabul eder. |

**Yükleme önkoşulları.** Uygulama kaydı ve gerçek bundle ID ile birlikte tamamlanmış `Assets.xcassets/AppIcon.appiconset` gerekir. 1024 × 1024 opak iOS ikonunu ve `Contents.json` dosyasını P13’te ekle. Örnek projedeki `com.example` değerini kalıcı kimlikle değiştir. Bu aşamaya kadar normal işin çalışması için ikon veya imza bilgisi gerekmez.

1. `ci/testflight.sh` girdileri denetler. Geçici keychain oluşturur. `security cms` ile profili çözer. `ci/Profile.swift` geçerlilik, takım, uygulama kimliği, profil türü ve sertifika eşleşmesini doğrular.
2. Profili Xcode’un `~/Library/Developer/Xcode/UserData/Provisioning Profiles` dizinine UUID ile yerleştirir. `xcodebuild archive` ile gerçek iPhone için Release arşivi alır. İmzalı işte `CODE_SIGNING_ALLOWED=NO` bulunmaz.
3. Üretilen `ExportOptions.plist` değerleri `method = app-store-connect`, `destination = export`, `signingStyle = manual`, `signingCertificate = Apple Distribution`, doğru `teamID` ve bundle ID → profil UUID eşlemesidir. `manageAppVersionAndBuildNumber = false` verilen numarayı korur.
4. `xcodebuild -exportArchive` tek imzalı IPA üretir. `codesign --verify --strict`, paket kimliği, build değeri ve gömülü profil denetlenir. `xcrun altool --validate-app` sonrasında `--upload-package` ile yüklenir. Anahtar dizini yalnızca geçici çalışma alanında bulunur.
5. Çıkışta geçici anahtarlar, profil ve arşiv temizlenir. İmzalı IPA herkese açık artifact olarak yayımlanmaz. Kalıcı hata analizi gerekiyorsa dağıtımdan önce dSYM’ler için özel ve erişimi kısıtlı saklama ekle.

**Başarı durumları.** `archive` başarısı yalnızca arşivi doğrular. `export` IPA üretildiğini, `upload` aktarımın tamamlandığını gösterir. Apple işlemeyi bitirip build’i TestFlight’ta kullanılabilir gösterdiğinde test dağıtımına hazırdır. Harici beta incelemesi ve tester grupları ayrı işlemlerdir. Bağlantı kesildiğinde aynı numarayla yeniden yüklemeden önce App Store Connect durumunu kontrol et.

Fastlane zorunlu değildir. Mevcut bir Fastlane hattına geçilirse tek bir `build_app` çağrısı aynı project, shared scheme, Release ve export seçeneklerini kullanır. Ardından aynı imzalı IPA `upload_to_testflight` ile gönderilir. Aynı çalışmada ikinci bir yükleyici başlatma. ZIP, ek araç kurulumu gerektirmeyen Xcode yolunu kullanır.

### 8.4 · Gizlilik ve hata teşhisi

`PrivacyInfo.xcprivacy` başlangıç uygulamasında boş veri ve API listeleriyle gelir. P08’de hareketin oyun içi amacını anlatan `NSMotionUsageDescription` ekle. Önerilen metin “Telefonu eğdiğinde blokların yönünü değiştirmek ve salladığında sıkışan blokları hareket ettirmek için kullanılır.” Hareket verisini kaydetme ve gönderme. P11’de `UserDefaults` veya `@AppStorage` ile yalnızca uygulamanın kendi tercihlerini tuttuğunda `NSPrivacyAccessedAPICategoryUserDefaults` için `CA92.1` gerekçesini ekle. Son arşivden önce kullanılan API’lerle manifesti tekrar karşılaştır.

| Belirti | İlk kontrol ve çözüm |
|---|---|
| Scheme görülmüyor veya uygulama kaynağı eksik | `xcodebuild -list`, ortak scheme yolu, hedef kimliği, iç `TiltFuse/` grubunun hedef üyeliği |
| `Multiple commands produce Info.plist` | Plist’in yalnızca `Config/` altında kaldığını ve kaynaklara kopyalanmadığını kontrol et. |
| `Main actor-isolated … nonisolated` | Temas protokolünü saf kayıt uyarlayıcısına ayır. Ana aktör verisini geri çağrıya taşıma. |
| `No signing certificate` veya profil bulunamadı | Özel anahtar içeren .p12, takım, App Store profili, bitiş tarihi ve sertifika parmak izini karşılaştır. |
| `Missing App Icon` | Gerçek katalog, doğru hedef üyeliği ve `ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon` ayarını denetle. |
| Aktarım yeşil, TestFlight’ta build yok | `upload-package` çıktısı, doğru Apple ID, sürüm, build numarası, işleme durumu ve Apple’ın doğrulama e-postalarını kontrol et. |

<a id="test"></a>

## 9 · Bitirme ölçütleri

| Kontrol | Girdi | Beklenen sonuç | Nerede |
|---|---|---|---|
| T01 | Boş tahta, ikili, üçlü, renk engeli, geçersiz kimlik, döngü, T, iki küme, ikili tarama, beşli | 10 BFS örneği geçer | ZIP’teki `CoreChecks` |
| T02 | 60 ms’de `(+24,+48)`, ardından 80 ms hareketsiz bırakma | Hızlı senaryoda `(+360,+720)`, sabitte sıfır | `ThrowChecks` |
| T03 | 2.4 ve 2.6 birim durgun yüzey aralığı, çerçeve, yalnızca bir karelik yakın geçiş | Sadece ilk çift iki kararlı örnekten sonra bağlanır | `ContactChecks` |
| T04 | 199 ms ve 200 ms’de iki ayrı koşuda gelen dördüncü blok | İlkinde 4, ikincisinde 3 çözülür. Çift ödeme olmaz. | `FuseChecks` |
| T05 | İki aktif üçlüye ortak köprü, eski ID’ye ait gecikmiş temas | Tek 7’li ödül, en erken bitiş, yeni bloğa sızma yok | `FuseChecks` |
| T06 | Bölüm 4’teki altı zaman noktası ve aynı karede iki üçlü | Nihai 2.200 puan, ayrı örnekte 600 puan, ×3’te bir hitstop | `CascadeChecks` |
| T07 | `2.499 / 2.500 / 7.999 / 8.000` puan, %71 doluluk ve üç doğma | `4 / 5 / 5 / 6` renk. Yalnızca ilk iki doğmada yardım var. | `DirectorChecks` |
| T08 | Çizgi üzerinde iki bloktan birini 2.95 sn’de tut | Tuttuğun kurtulur, diğerinin süresi değişmez | Saf çekirdek + iPhone |
| T09 | 6° ve 20° eğim, aynı timestamp, 7.99 ve 8.00 sn’de tekrar sallama | 6° nötr, 20° yönlü, kopya yok, ikinci sallama ancak 8 sn’de | `MotionChecks` + iPhone |
| T10 | 8 eşzamanlı darbe, 4’lü ×3, ses kapalı, motor reset | En fazla dört tık, tek bas, titreşim bağımsız, resetten sonra yeni olay çalışır | `FeedbackChecks` + iPhone |
| T11 | UTC gece yarısı, aynı seed, farklı sayıda parçacık | İlk 12 indeks sabit, açık tur değişmez | `ModeChecks` |
| T12 | Blitz içinde arka planda 30 sn, çağrı kesintisi ve aynı turdan devam | Süre korunur, ikinci motor yok, eski sesler çalmaz | iPhone |
| T13 | 10 dakika yoğun oyun ve 20 yeniden başlatma | Sürekli büyüyen düğüm, yayıcı veya sensör aboneliği yok. 60/120 Hz ölçümleri ayrı yazılır. | iPhone |
| T14 | Temiz checkout, Debug ve Release, imzasız IPA, isteğe bağlı imzalı yükleme | Çekirdek testleri ve hedef derlemeleri geçer. Kayıtlar doğru build ve commit’i gösterir. | GitHub Actions + App Store Connect |

T01’in test kodu pakette bulunur. T02–T14 geliştirme ve kabul planıdır. Her komutta yalnız ilgili testleri ekle, önceki kontrolleri koru. İmzalama ve gerçek cihaz sonuçlarını çalıştırılmadan “geçti” diye işaretleme.

<a id="komut"></a>

## 10 · ChatGPT ile dosya dosya kodlama

Bu dosyayı repo içinde `docs/TiltFuse-Modular-Tech-Spec.md` olarak sakla. İlk mesajda aşağıdaki ortak talimatı ve istediğin tek aşamayı birlikte gönder. Aynı sohbette sonraki aşamayı tek başına kullanabilirsin. Yeni sohbette brifi ve o anki repo sürümünü erişilebilir kıl.

### Ortak talimat

```text
Ekli veya repodaki TiltFuse-Modular-Tech-Spec.md dosyasını ve mevcut kaynakları oku. Sadece istediğim P aşamasını uygula. Önce mevcut davranışı ve CI durumunu kontrol et. Çalışan özellikleri, paylaşılan scheme’i ve imzasız IPA yolunu koru. Swift 6 sıkı eşzamanlılık kullan. Yeni paket, proje üreticisi veya üçüncü taraf SDK ekleme. Testler için simülatör açma.

Yetkili repo erişimin varsa dosyaları doğrudan düzenle. Erişim yoksa dizin yapısı korunmuş ZIP veya tam dosya içerikleri sun. Her yeni Core testi Tests/CoreChecks.swift girişinden çalışsın. İlgili kontrolleri çalıştır. Çalışmayan testleri ve ilk gerçek hatayı açıkça bildir. Teslimde değişen yolları, test sonucunu, varsa commit ve Actions bağlantısını, iPhone’da deneyeceğim kısa hareketi yaz. Sonraki aşamaya kendiliğinden geçme. TestFlight’a yalnız açık yükleme talimatımla gönder.
```

<a id="p01"></a>

### P01 · Repo ve ilk imzasız IPA

```text
P01’i uygula. ZIP veya repo varsa onu doğrula ve düzelt. Boşsa brifin birinci ve sekizinci bölümlerindeki TiltFuse.xcodeproj, ortak scheme, Config, SwiftUI giriş, GameRoot, GameScene, BodyFactory, gizlilik manifesti ve imzasız Actions hattını kur. Board ve MatchFinder saf çekirdeğini T01 ile ekle. 12 blok düşsün, duraklatma ve yeniden bırakma çalışsın. macos-15 üzerinde Xcode 26.3 seç. Simülatörsüz çekirdek testleri, Debug ve Release cihaz derlemesi ile imzasız IPA ve SHA-256 üretimini doğrula. İmzalama veya yükleme yapma.
```

### P02 · Kalıcı oturum, saat ve blok havuzu

```text
P02’yi uygula. GameSession, GameClock, GameTuning, BlockNode, BlockRegistry ve NodePool dosyalarını ekle. GameRoot ile GameScene’i bağla. 360 × 600 tahtada gövdeyi görsel çocuktan ayır. Her kiralamada yeni BlockID üret. Duraklatma, arka plan ve 20 yeniden başlatmada tek sahne ve temiz kayıt tablosu kalmasını doğrula. Saati sahte zaman girdileriyle test et. Fırlatmayı sonraki aşamaya bırak.
```

### P03 · Fırlatma ve iptal

```text
P03’ü uygula. ThrowModel, DragController, ImpulseDriver ve ThrowChecks dosyalarını yaz. Bölüm 3.2’deki koordinat dönüşümü, havada yakalama, 1.12× görsel, parmak ofseti, son 80 ms hız örneği ve kütleye göre tek impulsu bağla. Tutulan blok duvardan geçmesin. İkinci parmak, sıfır dt, uzun bekleme ve arka plan iptalini denetle. Hızlı blok için hassas çarpışmayı süreli aç. T02’yi çalıştır ve fizik hız kalibrasyonunu raporla.
```

### P04 · Gerçek temaslardan Match-3+ üretimi

```text
P04’ü uygula. Mevcut Board ve MatchFinder kodunu incele. ContactRecorder, BoardSampler, ContactGeometry ve ContactChecks ekle. Delegate yalnız kayıt alsın. Fizik sonrasında anlık değişiklikleri ve 20 Hz tam taramayı birleştir. Durgun sekizgenler için 2.5 birim yüzey toleransı kullan. Eşleşen bileşenleri geliştirme görünümünde vurgula. Henüz silme veya puan verme. T01 ve T03 geçsin. Tek karelik temasla eski temasın farkını test et.
```

### P05 · Kaynaşma, büyüme ve birleşme

```text
P05’i uygula. FuseResolver ve FuseChecks yaz. Üçlüye 200 ms’lik tek bir kilit ver. Dördüncü ve beşinci üyeleri bitişi uzatmadan al. Köprüyle birleşen kümelerde önceki en erken bitişi koru. Kilitli üye tutulamasın. Silmeleri sonraki update içinde bir kez işle. Puan yerine tek PopBatch olayı üret. T04 ve T05’e duraklatma, yeniden başlatma ve havuzdan dönen eski kimlik testlerini ekle.
```

### P06 · İlk oynanabilir zincir

```text
P06’yı uygula. CascadeScorer, EffectRenderer, GameHUD ve CascadeChecks ekle. Bölüm 4.3’teki puan, 4’lü şok, 5+ için en yakın iki uygun bloğu çekme, 2.5 sn zincir ve ×3+ için 35 ms hitstop kurallarını bağla. Şok sırasında oyun döngüsü kilitlenmesin. Aynı karede iki gruba tek kombo kademesi ver. T06’yı çalıştır. Dördüncü bloğun elle yetiştirilebildiği sabit bir cihaz deneme dizilimi sun.
```

### P07 · Endless Flow ve kurtarma

```text
P07’yi uygula. BoardDirector ve DirectorChecks ile sürekli doğma, logaritmik tempo, 4/5/6 renk, %70 üstünde iki doğmalık kurtarma ağırlığı ve blok başına 3 sn taşma kuralını ekle. Dolu doğma alanında üst üste blok üretme. Tutma ve kaynaşma aynı karede kurtarabilsin. Oyun sonu ve tek dokunmayla yeni tur çalışsın. T07, T08 ve arka plandan dönüşü doğrula.
```

### P08 · Eğim, sallama ve ince nişan yardımı

```text
P08’i uygula. TiltFilter, MotionController, AimAssist ve MotionChecks yaz. Info.plist’e hareket açıklamasını ekle. Tek CoreMotion kaynağı, 60 Hz örnek, otomatik taban, 0.15 filtre, 7° ölü bölge ve 8 sn sallama aralığı kullan. Sensör kapalıyken oynanabilirliği koru. Son %15 yardımını sadece uygun aynı renk çiftine ve 4° toplam sınıra uygula. T09’u örnek verilerle çalıştır. Sağ-sol yönü ve yatarak kullanım için cihaz adımlarını yaz.
```

### P09 · Ses dosyasız ilk müzikal kombo

```text
P09’u uygula. FeedbackEvent, FeedbackRouter, ToneBank, AudioController ve FeedbackChecks ekle. Bölüm 6’daki sekiz pentatonik sesi, 30 ms malzeme tıkını ve koşullu 65 Hz bası PCM olarak önceden üret. Çarpışma sesleri için dört kanal ve blok başına 50 ms sınır koy. Menü, sessiz anahtarı, kulaklık değişimi ve kesintileri ele al. T10’un ses bölümünde nota sırası, örnek sayısı, tepe değerleri, eşzamanlı iki basın önlenmesi ve 2.5 sn sıfırlamayı doğrula.
```

### P10 · Dokunsal geri bildirim

```text
P10’u uygula. HapticPatterns ve HapticController dosyalarını ortak FeedbackRouter’a bağla. Yakalama, darbe, 180 ms kaynaşma, 25 ms aralıklı çift patlama ve güçlü kombo desenlerini bölüm 6’daki değerlerle kur. Destek olmayan cihazda oyun kesilmesin. Ayarlar, reset, arka plan ve eski turdan geciken callback’leri ele al. T10’un titreşim kararlarını saf testle, gerçek hissi cihaz kontrol listesiyle doğrula.
```

### P11 · Blitz, Daily ve tercihler

```text
P11’i uygula. GameMode, DailySequence, ModePicker, SettingsStore, Localizable.xcstrings ve ModeChecks ekle. Endless davranışını koru. 120 sn Blitz, puan başına +0,5 sn ve beşte ek +5 sn Fever ve UTC tabanlı Daily modunu bölüm 5’e göre kur. Aynı günlük renk dizisini sağla. Çevrimdışı, çözümü göstermeyen skor kartı hazırla. Ses, titreşim ve hareket tercihlerini sakla. Kullanılan API’lere göre PrivacyInfo.xcprivacy dosyasını güncelle. T11 ve T12’yi uygula.
```

### P12 · Görsel sonlandırma ve cihaz performansı

```text
P12’yi uygula. Board.atlas, FrameMetrics ve docs/DeviceChecks.md ekle. Yer tutucu blok yüzlerini özgün @3x dokular ve renk dışı desenlerle değiştir. Havuzlanmış yönlü parçacıklar, darbe esnemesi ve Hareketi Azalt desteğini ekle. SKShapeNode kullanma. T13 için geliştirme IPA’sında 600 karelik yerel ölçüm ve 60/120 Hz ayrı kayıt tablosu hazırla. Ölçülmemiş sonuçları boş bırak. Normal Release içinde sayaç veya hata ayıklama menüsü gösterme.
```

### P13 · TestFlight hazırlığı ve isteğe bağlı yükleme

```text
P13 dağıtım hazırlığını yap. Mevcut testflight.yml, ci/Profile.swift ve ci/testflight.sh dosyalarını incele. Yoklarsa bölüm 8’e göre oluştur. Kalıcı uygulama kimliği, AppIcon, gizlilik, derleme numarası, profil, sertifika ve aktarım aşamalarını doğrula. PR ve normal CI imzalama sırlarına erişmesin. T14 durumunu raporla. Bu mesajda TestFlight workflow’unu başlatma.
```

**Yalnızca gerçekten yükleme istediğinde kullanılacak komut**

```text
P13 yüklemesini çalıştır. Doğrulanmış main commit’i için App Store Connect’te kullanılmamış sıradaki build numarasını doğrula. testflight.yml işini bir kez başlat. Archive, export, validate ve upload sonucunu ayrı ayrı kontrol et. Erişimin varsa Apple işleme sonucunu da doğrula. Belirsiz aktarımı otomatik tekrarlama. Public beta dağıtımı veya App Store yayını yapma.
```

### Herhangi bir aşamada derleme kırılırsa

```text
Yeni özellik ekleme. Başarısız Actions çalışmasının ilk gerçek hata satırını ve hangi adımda oluştuğunu bul. Compiler, scheme, kaynak üyeliği, SDK, imza, export ve upload sorunlarını ayır. En küçük düzeltmeyi uygula. Swift 6 denetimini ve warnings-as-errors ayarını gevşetme. Etkilenen testleri ve imzasız iPhone derlemesini tekrar doğrula. Yükleme sonucu belirsizse ikinci kez gönderme. Sonucu commit, hata nedeni ve doğrulanan çıktıyla bildir.
```

<a id="kaynak"></a>

## 11 · Teknik kaynaklar ve kararların kökeni

Oyun kuralları ve his hedefleri, sağlanan **iOS Fizik Bulmaca Oyunu – Master Brif** belgesinin 1–5 ve 7. bölümlerine dayanır. Ürün adı, sahne ölçüsü, puan formülü, örnek hızlar, test sınırları, mod ayrıntıları ve dağıtım varsayımları bu teknik planda seçilmiştir. Aşağıdaki belgeler platform davranışını ve araç zincirini doğrulamak içindir.

| Başlık | Başvuru |
|---|---|
| Runner ve Xcode | [GitHub macos-15 imajı](https://github.com/actions/runner-images/blob/main/images/macos/macos-15-Readme.md) · [Apple Xcode sistem ve SDK tablosu](https://developer.apple.com/xcode/system-requirements/) · [Apple minimum yükleme gereksinimi](https://developer.apple.com/support/upcoming-requirements/requirement-20260428a) |
| Derleme ve yalıtım | [Xcode build settings](https://developer.apple.com/documentation/xcode/build-settings-reference) · [Swift isolated conformances](https://docs.swift.org/latest/documentation/diagnostics/isolated-conformances/) |
| Sahne | [SpriteView](https://developer.apple.com/documentation/spritekit/spriteview) · [SpriteKit zamanlama güvenliği](https://developer.apple.com/documentation/spritekit/use-spritekit-objects-within-scene-delegate-callbacks) · [SKPhysicsContactDelegate](https://developer.apple.com/documentation/spritekit/skphysicscontactdelegate) |
| Fizik | [Çokgen gövde](https://developer.apple.com/documentation/spritekit/skphysicsbody/init%28polygonfrom%3A%29) · [isResting](https://developer.apple.com/documentation/spritekit/skphysicsbody/isresting) · [allContactedBodies](https://developer.apple.com/documentation/spritekit/skphysicsbody/allcontactedbodies%28%29) · [collisionImpulse](https://developer.apple.com/documentation/spritekit/skphysicscontact/collisionimpulse) |
| Hareket ve ekran | [Core Motion örnekleri](https://developer.apple.com/documentation/coremotion/getting-processed-device-motion-data) · [ProMotion anahtarı](https://developer.apple.com/documentation/bundleresources/information-property-list/cadisableminimumframedurationonphone) · [SKView hız tercihi](https://developer.apple.com/documentation/spritekit/skview/preferredframespersecond) |
| Ses ve titreşim | [AVAudioPlayerNode](https://developer.apple.com/documentation/avfaudio/avaudioplayernode) · [Core Haptics parametreleri](https://developer.apple.com/documentation/corehaptics/updating-continuous-and-transient-haptic-parameters-in-real-time) · [Motorun sıfırlanması](https://developer.apple.com/documentation/corehaptics/chhapticengine/resethandler-swift.property) |
| Dağıtım | [GitHub macOS imzalama](https://docs.github.com/en/actions/how-tos/deploy/deploy-to-third-party-platforms/sign-xcode-applications) · [Xcode profil konumu](https://developer.apple.com/documentation/xcode-release-notes/xcode-16-release-notes) · [Apple altool seçenekleri](https://help.apple.com/asc/appsaltool/en.lproj/static.html) · [Build aktarımı](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds/) |
| Gizlilik | [Gerekçeli API kategorileri](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitype) · [Hareket açıklaması](https://developer.apple.com/documentation/bundleresources/information-property-list/nsmotionusagedescription) |

