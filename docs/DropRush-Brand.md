# Drop Rush · Görsel kimlik

Drop Rush, parmakla fırlatma ve fizik tabanlı Match-3+ patlamalarını birleştiren canlı bir arcade bulmaca oyunudur. Logo özgün üretildi; hiçbir mevcut oyun markasının varlıkları kullanılmadı.

## Uygulamadaki varlıklar

| Varlık | Yol | Özellik |
|---|---|---|
| Uygulama ikonu | `TiltFuse/Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png` | 1024 × 1024, opak RGB, kare kenarlar |
| Menü ve marka logosu | `TiltFuse/Resources/Assets.xcassets/DropRushWordmark.imageset/DropRushWordmark.png` | 1080 × 720, şeffaf RGBA, @3x |

## Renkler ve biçim

- Elektrik mavisi ve camgöbeği `#0D5EC7` / `#08BFFF` — Endless Flow, hareket ve akış.
- Altın/turuncu `#FFB324` / `#C24D0D` — Blitz, enerji ve tempo.
- Pembe — çarpışma ve patlama vurgusu.
- Koyu lacivert `#19295C` — okunaklı tipografi.
- Açık mavi ve sıcak krem — aydınlık, rahat arcade arka planı.
- Parlak, pürüzsüz, yuvarlatılmış bloklar ve kısa hareket izleri. Sistem hareketi azaltma tercihi korunur.

Ana ekran uygulama adı **DropRush!**, kalıcı Bundle ID `com.talhaates.droprush`. İç Xcode hedefi ve paylaşılan scheme teknik uyumluluk için TiltFuse olarak kalır. UserDefaults anahtarları korunur; ancak eski Bundle ID ile kurulan test sürümü ayrı uygulama alanında olduğundan kayıtları kendiliğinden taşınmaz. Apple tarafındaki kimlik kaydı ve mağaza adı uygunluğu ayrıca doğrulanmalıdır.

## Arayüz sistemi (0.12.0)

- Ana menüde mevcut özgün logo, mavi Endless Flow ve altın Blitz mod kartları; her modun kendi rekoru ve ayarlar kısayolu.
- Ortak açık renkli, opak menü kartları, yuvarlak tipografi, basılı konumda kısa parıltı/ölçek geri bildirimi. Ana menüdeki kenar blokları yalnızca dekoratif; hareketi azaltma tercihi korunur.
- Ayarlar ve duraklatma menülerinde aynı ses kaydırıcıları ve eğim seçenekleri. Menülerin tek kaydırma alanı ve VoiceOver etiketleri vardır. Duraklatma/sonuç ekranları tüm kullanılabilir ekranı kaplar; SpriteKit sahnesi yerinde kalır ve mevcut duraklatma mantığı korunur.
- Oyun alanı 360:640 oranında kalır. Üst HUD skor, aktif renkler, süre ve duraklatmayı; alt HUD can/Fever, sıradaki blok ve komboyu kendi renk kodlarıyla sunar. Aşama anonsları, tehlike etiketi ve board-clear görselleri aynı paleti kullanır.
- Fizik, skor, eşleşme, kombo süresi, sesler, zorluk ve kayıt anahtarları değiştirilmemiştir.

## Üretim açıklamaları

Görseller yerleşik görüntü üreticisiyle oluşturuldu, boyutları asset catalog gereksinimlerine göre uyarlandı.

### Logo

Use case: logo-brand. Asset type: production-ready mobile game title wordmark, transparent PNG, specifically for the game main menu and marketing. Exact text: "DROP RUSH" (D R O P, R U S H), no other words. The game is a bright physics-based block puzzle with falling glossy colored cubes, finger flicks and chain pops. Create a distinctive original typography mark that evokes a premium approachable arcade puzzle, not any existing game logo. Wide, boldly legible two-word lockup arranged on one line or staggered closely in two lines if necessary, optically centered within a landscape 3:2 image. Custom rounded heavy athletic type, subtle forward momentum, compact proportions, individually clean glyphs. DROP in vivid electric blue-to-cyan, RUSH in sunset amber-to-orange; thin cream highlights, refined deep navy extrusion/outline, glossy chamfered edges recalling toy tiles. Add only one small geometric falling cube or three small abstract motion sparks as an integrated signature accent, not clutter. Flat-on front view, professional game title branding, crisp silhouette, strong contrast on light pastel backgrounds, readable in a 280px-wide header. Real transparent background, clear outer margin, no background plate, no watermark, no mockup, no unrelated text, no resemblance to a particular existing game trademark or logo.

### İkon

Use case: logo-brand. Asset type: single square 1024px iOS App Store icon artwork, full-bleed opaque background with no pre-rounded mask. Brand: DROP RUSH, physics arcade block puzzle. NO text or letters. A memorable original emblem of three thick glossy rounded-square puzzle cubes arranged in an unmistakable diagonal falling and colliding formation: one large electric cyan-blue rounded square cube tilts slightly as it rushes down into two smaller warm amber-orange and coral pink cubes, with one compact cream impact glint and a short tasteful cyan-to-transparent motion streak above the large cube. Friendly premium toy-like bevels, clean stylized 3D, compact and bold silhouette. Full-bleed vibrant royal blue to rich indigo gradient background with a soft circular cyan glow behind emblem, no grid, minimal decoration, strong separation and sharp edges, subtle glossy highlights, simple composition legible at 40px. Keep key contents within central 76%, let background extend all the way to four SQUARE corners. Original game art only; avoid adopting specific existing puzzle game app icons or marks. No text, no watermark, no device mockup, no border or outer rounded icon shape.
