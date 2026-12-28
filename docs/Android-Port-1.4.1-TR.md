# DropRush! 1.4.1 • Android portu için uygulama rehberi

Görsel ve davranış referansı [onaylanan iOS kaynak kodu](https://github.com/2xytalha/TiltFuse/tree/ae485284fa9e73664b2fbf5ac39b791b8a03ff63) ve [imzasız 53-1 derlemesi](https://github.com/2xytalha/TiltFuse/actions/runs/52202987211). Kaynak sürüm sabittir. IPA geçici bir GitHub çıktısıdır. İmzasız önizlemede görülen geliştirici kontrollerini Android dağıtımına koymayın.

[Karşılaştırma verileri](android-parity-1.4.1.json) günlük 100 renk indeksini, beş puan örneğini, rütbe sınırlarını, altı etkinliği ve örnek navigasyon geometrisini içerir. Bunlar beklenen sonuçlardır. Android testleri çıktıyı kendi uygulamasından hesaplamalıdır. Aşağıdaki Android uygulama önerileri ve kabul adımları henüz çalıştırılmış Android testleri değildir.

## 1. Başlangıç sırası

1. [Core](../TiltFuse/Core) içindeki saf kuralları Kotlin testlerine taşıyın. Zamanı, rastgele sayı kaynaklarını, cihaz sensörlerini ve kayıt deposunu dışarıdan verin. Simülasyonun bir ekran veya Activity nesnesine bağımlılığı olmasın.
2. [GameScene](../TiltFuse/Game/GameScene.swift) ile aynı işlem sırasını kurun. Dokunma, saat, doğuş, fizik, temas, grup çözümü ve ödülleri izlenebilir tutun. Aynı girdiyle kuralları test edin. Farklı fizik motorları için gerçek cihazda ayrıca his ve hız karşılaştırması yapın.
3. [GameRoot](../TiltFuse/App/GameRoot.swift) üzerinden menü, tur, duraklatma, geri dönüş, ekran döndürme ve kayıt akışlarını kurun. Menü durumu ve oyun döngüsünün tek sahibi olsun. Compose kullanılıyorsa yeniden çizim sırasında ikinci bir oyun oturumu açmayın.
4. Onaylanmış kaynak görselleri bağlayın. Önce aşağıdaki beş sekmeyi ve etkinlik penceresini, sonra oyun içi arayüzü karşılaştırın. Başarım, hesap, sıralama ve bulut hizmetlerini ayrı bağdaştırıcılarla ekleyin.

## 2. Ana menü ve alt çubuk

[MenuViews.swift](../TiltFuse/App/MenuViews.swift) içindeki MainMenu, LobbyDock ve DockGlint ile [RushVisuals](../TiltFuse/App/RushVisuals.swift) birlikte okunmalı. Menüde 1 iOS puanını başlangıçta 1 dp olarak alın. Metinler ölçeklenebilir olsun. Sistem çubuklarını bir kez hesaba katın. Fizik birimleri ayrıdır.

| Sıra | Hedef | Görsel | Vurgu RGB, 0–1 | Koşul |
| --- | --- | --- | --- | --- |
| 1 | Koleksiyon | DockCollection | 0.69, 0.16, 0.96 | İlk kazanılan yıldız |
| 2 | Görevler | DockMissions | 1, 0.67, 0.04 | Açık |
| 3 | Oyna | DockPlay | 1, 0.67, 0.04 | Başlangıç |
| 4 | Sıralamalar | DockRankings, kupa | 0.91, 0.42, 0.08 | Açık |
| 5 | Kariyer ve istatistikler | DockCareer, grafik | 0.01, 0.73, 0.68 | İlk açılıştan itibaren açık |

- Sekme isimleri yalnızca erişilebilirlik ağacında yer alır. TalkBack için yerel ad, seçim, kilit ve okunmamış bildirim durumunu verin. Kilitli koleksiyon çubukta kalır, yatay sayfa listesinde yer almaz. Sayfa indeksinden önce sabit hedef kimliğini çözün. Alt sekme değiştiğinde sayfa ve seçili ikon aynı hedefi göstermeli.
- Çubuk yüksekliği 86, büyük erişilebilirlik metninde 112. Dış kenarlar 8, iç kenarlar 5, alt boşluk 4. Kullanılabilir pencere genişliği W için I = min(W − 16, 640) − 10. Oyna genişliği P = 0.242 × I. Diğerlerinin genişliği T = (I − P) / 4. Ortadan uzaklıklar 0, ±(P + T)/2 ve ±((P + T)/2 + T). 390 dp örneği JSON'da. Dokunma alanını ikonla sınırlamayın.
- Seçili plaka tek parçadır. Yatay kaydırma veya dokunmayla hedef değiştiğinde plaka, parıltı ve çizgi beraber hareket eder. Yay süresi 0,30 sn, bounce 0,12. Hareket azaltıldığında geçiş doğrudan yapılır. Dikey listeler, yatay sekmeler ve oyun sürüklemeleri birbirini almamalı.
- Seçili plaka yüksekliği H = çubuk yüksekliği − 12 (Oyna) veya − 20 (diğerleri). Genişlik min(H + 5, hücre genişliği − 4). Köşe 19. Merkez beyazdan %95 beyaza iner. İç beyaz kenar 5, renkli kontur 2, dış gölge %55 opaklık, yarıçap 5, y +1. Alt kapsül genişliği plakanın %46'sı, yükseklik 8, y +3. Renk yalnızca dış hat, yumuşak ışık ve göstergede.
- Seçili ikon ölçeği 1,06 ve y −2. Oyna üçgeni optik merkez için x +2. Seçili Oyna ve Görevler beyaz kalır. Oyna seçili değilken altın düğme görünür. Dört uçlu beyaz pırıltı 15 dp, Oyna üzerinde 1,3 sn aralıkla 0,92–1,16 ölçeğinde hareket eder. Hareket azaltıldığında sabittir. Bildirim noktasını örtmeyin.
- DropRushWordmark kaynağı üstte pembe blok içerir. MainMenu.wordmark maskesini 1080 × 720 koordinatlarından aktarın. Maskenin üst sınırı (0,218), (548,218), (600,233), (650,216), (1080,216). Alt bölümü tutun. Logoyu eğmeden 1,10 kat büyütün. Üst alanın ayrılan yüksekliği 0,47 × kenar olarak kalır. ModeStack üzerindeki mavi düşen blok korunur.
- ModeStack kare görselinin merkezinden Blitz (−0,196, −0,09), Günlük (+0,19, −0,09), Sınırsız (0, +0,208) oranlarında konumlanır. Görselin üzerine gerçek düğmeler, skor ve yerelleştirilmiş metinler bindirilir. Kayıt varsa Sınırsız önce Devam et ve Yeni Oyun seçeneklerini açar. HomeMenuPlacement hesabını [GlossyAssets](../TiltFuse/Core/GlossyAssets.swift) içinden taşıyın. Üst bildirimler yerleşime yükseklik eklemez.
- Açılış görseli sistem alanları arkasına kadar uzanır. Aktif menü kontrolleri güvenli alan içinde kalır. Ayarlar ana sayfada solda, Etkinlikler sağdadır. Üstte genel bakiye yoktur. Hakkında penceresi ortalanır.

## 3. Ekranlar ve görsel kaynaklar

| Ekran | Uygulama ve doğrulama | iOS kaynağı |
| --- | --- | --- |
| Etkinlikler | Üç turdan sonra açılır. Arkayı karartmadan ana menü etkileşimini ve erişilebilirlik odağını kapatın. Başlık ikonu 46, kapatma alanı 44, dış boşluk 14, azami genişlik 550. İçerik sığıyorsa doğal yükseklik, sığmıyorsa yalnızca orta alan kayar. Katıl ve Sıralamalar erişilebilir kalır. Geri önce sıralamadan etkinliğe, sonra ana menüye döner. | [WeeklyView](../TiltFuse/App/WeeklyView.swift) |
| Koleksiyon | Yalnızca harcanabilir bakiye görünür. Bloklar, kuyruklar, patlamalar ve alanlar arasında tekrar tekrar geçin. Önizleme dokunma yakalamaz. Dört seçimi ayrı kaydedin. | [CollectionView](../TiltFuse/App/CollectionView.swift) |
| Görevler | Toplam kazanılan yıldız gösterilir. Bir satın alma bu sayıyı düşürmez. Gün değişiminde görevler ve okunmamış durumları yenilenir. | [DailyMissions](../TiltFuse/Core/DailyMissions.swift) |
| Kariyer | Seviye kalkanı, dört rütbeli ilerleme çubuğu, seri, kazanılan ve kilitli başarımlar, ardından ayarlar ve bulut. Sayfa başına dört başarım. İstatistikler seviye kilidi olmadan açılır. | [CareerView](../TiltFuse/App/CareerView.swift) |
| Sıralamalar | Mod ve kapsam seçimini koruyun. Etkinlik sıralaması aynı haftaya ait olmalı. Oturum yokken yerel skorlar kullanılabilir kalır. | [LeaderboardView](../TiltFuse/App/LeaderboardView.swift) |

[Assets.xcassets](../TiltFuse/Resources/Assets.xcassets) altındaki nihai imageset dosyalarını kullanın. [Atlas manifesti](../Art/GlossyArcade/manifest.tsv) ilk 200 kaynağı kapsar. Güncel katalogda 210 ayrı Glossy adı vardır. Dock, logo ve ModeStack gibi bağımsız kaynakları ayrıca taşıyın. [GlossyAssetChecks](../Tests/GlossyAssetChecks.swift) ve GlossyAssets.allAssetNames listesini karşılaştırın. Android kaynak adı dönüşümlerinde çakışmayı hata sayın. Saydam kenarları koruyun, yoğunluğa göre iki kez ölçeklemeyin. İkonlara otomatik tek renk tint uygulamayın.

- GlossyIconCheck ve GlossyWeeklyButton 144 × 144. Güncel atlaslarda x=432, y=0. İlki ui-tools-0, ikincisi ui-primary-0 içindedir. Alt gölge ve saydam boşluk korunur. Eski eşit hücrelere bölünmüş üretim sayfasına geri dönmeyin.
- Kategori ikonları GlossyCategoryBlocks, GlossyCategoryTrails, GlossyCategoryBursts ve GlossyIconField. Bronz, gümüş ve altın için ayrı GlossyCupBronze, GlossyCupSilver, GlossyCupGold kullanılır. Seviyeler GlossyRank25, 50, 75 ve 100 son eklerini kullanır.
- Klasik ve Saten bloklar prosedüreldir. Diğer 10 tema × 11 renk için 110 ayrı blok görseli vardır. [CosmeticArt](../TiltFuse/Game/CosmeticArt.swift) ve [ArcadeTextures](../TiltFuse/Game/ArcadeTextures.swift) içindeki çalışma zamanı seçimine uyun. Katalogda kuyruk görseli bulunması tek başına sahnede statik bir şerit çizmek için gerekçe değildir. Klasik kuyruk blok rengini alır, ilk temasta sonlanır. FlyByVisuals ayrı çalışır. Alan seçimi çevre renklerine de yansır. [BurstRenderer](../TiltFuse/Game/BurstRenderer.swift) gibi havuzlanmış, kısa ömürlü efektler kullanın.

## 4. Oyun döngüsü ve fizik

- [RoundLayout](../TiltFuse/Core/RoundLayout.swift) sabit 360 × 640 sahne kullanır. Tahta alanı ekranda (left, top, w, h) ise dokunmayı ((x − left) × 360 / w, (top + h − y) × 640 / h) ile sahneye çevirin. Tahta dışındaki arayüz dokunmalarını ayırın. Dönüşte ölçeği yenileyin, blokların konum ve hızlarını koruyun. Genişlik en az 540 ve yükseklikten büyükse yan panelleri kullanın.
- [BlockLayout](../TiltFuse/Core/BlockLayout.swift) kenarı 64, köşe kesimi 0,12. Temas geometrisi için yüz boşluğu 9,5, köşe boşluğu 7,5, asgari yüz örtüşmesi 9,6. Temas bildirimlerini toplayın, fizik adımından sonra [GameScene.didSimulatePhysics](../TiltFuse/Game/GameScene.swift) sırasını izleyin. Duran blokların yeniden taramasını koruyun. Dokunma iptalinde tutulan cismi bırakın. Son 80 ms örneklerinden fırlatma hızı alın, varsayılan kazanç 0,9 ve hız sınırı 960.
- [TiltPhysics](../TiltFuse/Core/TiltPhysics.swift) için ivmeyi g birimine dönüştürün, pencere yönüne göre eksen seçin. Ölü bölge 0,045, doygunluk 0,72. Filtre katsayısı 1 − exp(−13 × clamp(dt, 0, 0.05)). [ColorMagnet](../TiltFuse/Core/ColorMagnet.swift) normal erişim 22, yakalama erişimi 38, süre 0,42 sn, düzeltme sınırı 310. Sensör kapalıyken sürükleme çalışır.
- [PlayClock ve RoundScoring](../TiltFuse/Core/GameplayRules.swift) için monoton saat kullanın. Hazırlık 4,5 sn. activeTime hazırlıktan sonra ilerler, elapsed dondurma süresini, time ise hitstop süresini dışarıda bırakır. Varsayılan hitstop 35 ms. Duraklatma ve arka plandan dönüşte zaman örneğini sıfırlayın. Geçen duvar süresi toplu blok doğurmamalı.
- [MatchFinder](../TiltFuse/Core/MatchFinder.swift) aynı renk komşuları BFS ile sabit kimlik sırasında toplar. Tüm bileşeni gezdikten sonra en az üç üyeyi kabul edin. [ClusterFuse](../TiltFuse/Core/ClusterFuse.swift) 0,30 sn sessiz veya en çok 0,75 sn toplam süre kullanır. Grup büyümesini, parçalanmasını ve birleşmesini canlı kimliklerden izleyin. Eş zamanlı gruplar tek çözümde zinciri bir kez ilerletir.
- [MatchReward](../TiltFuse/Core/MatchReward.swift) dörtlü için artı biçimli temizleme, beş ve üzeri için tahta temizliği uygular. Kesişen artılarda her ek bloğu bir kere sayın. Aynı anlık görüntü üzerinden çözün. Eşleşenleri ek temizliğe tekrar katmayın.
- Her kümenin tabanı boyut × 100 × katsayıdır. Katsayı 3 için 1, 4 için 2, 5 ve üstü için 3. Küme puanı = taban × (10 × zincir + tur seviyesi − 1) / 10. Tamsayı aritmetiğini koruyun. Ek bonus temizlenen her ekstra blok için 100 ve tahta temizliğinde bir kez 5000. Blitz Frenzy toplamı üçle çarpar. JSON içindeki chain o çözümün güncel zinciridir. Sınır süresi tam dolduğunda zincir yeniden 1 olur.
- [RenderBudget](../TiltFuse/Core/RenderBudget.swift) tam ve ekonomik modlarda sırasıyla 120/60 kare, menü arka planında 24/12 güncelleme hedefler. Ekran ve termal sınırları gözetin. Bu tercihler skoru, temas toleransını ve doğuş saatini değiştirmemeli. Uzun turlarda parçacık, ses ve dokuları tekrar kullanın.

## 5. Modlar, süreler ve ödüller

| Mod | Referans davranış | İlgili kod |
| --- | --- | --- |
| Sınırsız | Beş can, 3 başlangıç rengi. Yeni turda her 15 sn bir adım, eski kayıtların özel durumunda 20 sn. Azami tur seviyesi 81. Sıfır tabanlı 2, 5, 10, 20, 32, 42, 56 ve 70. adımlarda renk eklenir. Kombo penceresi 3 sn. | [DifficultyProfile](../TiltFuse/Core/DifficultyProfile.swift), [CeilingHazard](../TiltFuse/Core/CeilingHazard.swift) |
| Blitz | 120 sn, dört renk, zincir penceresi 2,5 sn. Bitişten önce çarpanı en az 2 olan her çözüm +0,5 sn. Beşincide ek +5 sn ve Fever sayacı sıfırlanır. | [GameMode](../TiltFuse/Core/GameMode.swift) |
| Günlük | UTC gününü başlangıçta sabitleyin. Dört başlangıç bloğu, ardından 100 kabul edilmiş düşüş. 1,25 sn aralık, sonrasında 3 sn tamamlama süresi. Dolu koridor sırayı tüketmez. Taşma önceliklidir. Kombo 3 sn. | [DailySequence](../TiltFuse/Core/DailySequence.swift) |
| Etkinlikler | Pazartesi 00.00 UTC başlangıç dahil, sonraki pazartesi hariç. 120 sn ve varsayılan 2,5 sn kombo. Başlangıçtaki hafta ve etkinliği saklayın. Süresi dolmuş turu yeni haftaya yazmayın. | [WeeklyChallenge](../TiltFuse/Core/WeeklyChallenge.swift) |

Günlük v1 için YYYYMMDD sayısını SplitMix64 başlangıç değeri yapın. Kotlin ULong ile 64 bit taşmasını, işaretsiz sağa kaydırmayı ve son iki biti koruyun. Renk sırası mint, coral, violet, honey. Başlangıç düzeni gün değeri XOR 0xE7C4021D56295AE3 ile ayrı akış kullanır. Parçacıklar iki akışı da tüketmez. [DailyChecks](../Tests/DailyChecks.swift) için 20261217 gününde toplam Σ((i + 1) × indeks[i]) = 6552.

[FlyByBonus](../TiltFuse/Core/FlyByBonus.swift) güç havuzunda Sınırsız seviye 5'ten itibaren wipeout, 26'dan itibaren freeze de vardır. Freeze 5 sn. Blitz extraTime +5 sn ve frenzy 7 sn. Günlük ve Etkinlikler güç havuzu boştur. Yıldız toplama akışını ayrı izleyin.

| Kalıcı ID | Etkinlik | Özel kural | Bronz / Gümüş / Altın | İlk altın |
| --- | --- | --- | --- | --- |
| 0 | zeroGravity | 12 sn çevrimin son 3 sn'sinde yalnız serbest cisimler süzülür | 6000 / 8000 / 10000 | field.orbit |
| 1 | rainbowRush | Altı renk, Blitz zaman girdisi 0,45 × t | 4500 / 6000 / 7500 | block.prism |
| 2 | comboMadness | 4 sn kombo penceresi | 13200 / 17600 / 22000 | trail.pulse |
| 3 | oneLife | Anında taşma, 0,65 × t | 5400 / 7200 / 9000 | field.twilight |
| 4 | speedStorm | Blitz zaman girdisi 48 + 1,2 × t | 9600 / 12800 / 16000 | trail.slipstream |
| 5 | bombFestival | Üçlüler de artı oluşturur | 9000 / 12000 / 15000 | burst.fireworks |

21 Aralık 2026 önizleme haftası ID 0, 28 Aralık ilk sıralamalı hafta ID 1. Döngü sonra aynı sırayla devam eder. Bronz toplam 1, gümüş toplam 3 yıldız. Altında ilk kozmetik veya sonraki haftalarda aynı kozmetik için ek 5 yıldız. Aynı hafta aynı ödülü tekrar vermeyin. Sonraki hafta için yeni makbuz oluşturun.

## 6. Kalıcı durum ve platform sınırları

- [CareerProgress](../TiltFuse/Core/CareerProgress.swift) kalıcı kariyer seviyesini tur seviyesinden ayırır. XP = 25 × tur + blok + 4 × artı + 10 × tahta temizleme + 40 × rekor + 30 × görev + 50 × kazanılmış başarım. Seviye L için n = L − 1, eşik n × (120 + 8n). 1–100 aralığında kalın. Beş seviyede bir yıldız, 25/50/75/100'de en yüksek kazanılan rütbe. 100. seviye 90288 XP ve toplam 20 dönüm noktası yıldızı. Gösterge (seviye + kesir) / 100 ile ilerler ve 1'de durur.
- [MenuBadges](../TiltFuse/Core/MenuBadges.swift) kilitleri kalıcıdır. Harcanmış yıldız veya buluttan gelen uygun ilerleme sonradan tekrar kilitlenmemeli. Eski oyuncu geçişinde kazanılmış hakları koruyun. Görüldü kayıtlarını, kazanma koşullarını ve cüzdanı ayrı saklayın.
- [CollectionProgress](../TiltFuse/Core/CollectionProgress.swift) bakiyesi = max(0, toplam yıldız − benzersiz satın alma maliyetleri). [Cosmetics](../TiltFuse/Core/Cosmetics.swift) kazanım, seri, fiyat ve etkinlik koşullarını ayrı tutar. Görevler 1/2/3 yıldız verir. Zor görevde peak 6 kullanılır. Gün değişimi ve çoklu cihaz birleştirmesinde makbuzlar iki kez sayılmamalı.
- [EndlessSave](../TiltFuse/Core/EndlessSave.swift) yerel turu sürümlü ve doğrulanabilir saklar. Kimlikler, hız, dönüş, temas, can, puan, önizleme ve saatleri koruyun. Ekran nesnelerini, sesleri ve dokunma referanslarını kaydetmeyin. Süreç sonlanması, bozuk veri, geçersiz sayılar ve eski şema için test yazın. Kayıt doğrulanmadan son sağlam kopyayı silmeyin.
- [CloudProgress](../TiltFuse/Core/CloudProgress.swift) ve [ProgressCloud](../TiltFuse/Game/ProgressCloud.swift) yalnız ilerleme, kariyer ve izinli rekorları birleştirir. Bağlı ve doğrulanmış hesapta doğrulanmış bağlantı hatası olursa son başarılı eşitlemeden beri cihaz başına toplam 35 yıldızlık ertelenmiş satın alma sınırı vardır. Yeterli bakiye gerekir. Duraklatma, hesap değişimi veya doğrulanamayan kimlikte harcamayı engelleyin. Başarılı eşitleme sınırı sıfırlar. 20 harcandıktan sonra ikinci 20 reddedilmeli.
- [ReminderPolicy](../TiltFuse/Core/ReminderPolicy.swift) günde en fazla iki bildirim ve en az bir saat aralık kullanır. Üç günlük seri riskinde akşam hatırlatmasını önceliklendirin. İlk ön ekranı atlayana yedinci gün dönümünde tek ikinci fırsat verin. Gece Blitz uyarısı eklemeyin.
- Android hizmetlerini ayrıca yapılandırın. Game Center ve CloudKit kimliklerini Android'e kopyalamayın. Platformlar arası hesap aktarımı varsaymayın. Hizmet yoksa yerel oyun çalışmalı ve uygulama sahte eşitleme başarısı göstermemeli. Uygulama içi JSON dışa aktarma ve dağıtımda geliştirici araçları kapalı kalmalı.

## 7. Kabul listesi

- [ ] JSON örneklerini otomatik karşılaştırın. Her rütbeyi eşikten 1 XP önce ve tam eşikte deneyin. Kombo sınırını 2,499 ve 2,500 sn ile test edin. Günlük turda koridoru kapatıp açın. UTC gece yarısı ve pazartesi değişiminde bekleyen turu tamamlayın.
- [ ] 320, 390 ve 430 dp telefonlarda, geniş tablette, yatayda, bölünmüş pencerede ve büyük yazıda beş sekmeyi tek tek görüntüleyin. Türkçe, İngilizce, İspanyolca, Almanca, Fransızca, Japonca ve Portekizceyi kontrol edin. Altta kırpılma, iki kez eklenen sistem boşluğu veya bildirimle kayan menü olmamalı.
- [ ] Yeni kullanıcı, eski kullanıcı, ilk yıldız, sıfırlanmış bakiye, üçüncü tur, yeni etkinlik ve tekrar altın durumlarını sınayın. Koleksiyonda Alanlar → Bloklar → Kuyruklar → Patlamalar dönüşünü doğrulayın.
- [ ] 60 ve 120 Hz'de kısa ve uzun fırlatma, duvar teması, duran üçlü, büyüyen grup, iki artı kesişimi, toplu temizleme ve donma sonrası dönüşü deneyin. Düşük güç, hareket azaltma, ses kapalı, arka plan, süreç ölümü ve kayıt geri yüklemeyi kapsayın.
- [ ] Gerçek iki cihazda bağlantı kesintisi, duraklatılmış hesap, yeniden bağlanma, makbuz çakışması ve tekrar eşitleme deneyin. Test raporuna cihaz, sürüm, ekran boyutu, girdi, beklenen/gerçek sonuç ve karşılaştırmalı ekran görüntüsü ekleyin.
