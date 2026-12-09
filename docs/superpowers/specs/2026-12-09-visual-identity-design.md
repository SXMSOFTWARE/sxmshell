# Tasarım: Görsel kimlik, kedi maskotu ve Kedi Adası yerleşimi

Durum: onay bekliyor · Proje 1/4 (sonrakiler: ayarlar uygulaması, eksik yerleşik özellikler, widget sistemi)

## Amaç ve neden

İlk prototip çalışıyor ama hem Dux'a (ve çoğu Quickshell rice'ına) fazla benziyor hem de
sade: her şey aynı düz kartlardan oluşuyor, kimlik taşıyan bir öğe yok. SxMshell'in
hedefi "bütün shell'lerin iyi yanlarını toplayıp üstüne kendi kimliğini ve fazlasıyla
özelleştirmeyi koyan" bir shell olmak. Bu proje o kimliğin temelini atar:

- SxM'in kedi logosu shell'in logosu, maskotu ve görsel dilinin merkezi olur.
- Kedi belirli anlarda canlanır (ör. bildirim gelince köşeden çıkar, gözünde +1 belirir).
- İlk açılışta görülen yerleşim SxM'e özel **Kedi Adası** olur; diğer shell'lerden
  esinlenen yerleşimler ayarlardan seçilebilen **türevler** olarak gelir.

## Kullanıcının verdiği kararlar

1. **Kimlik yoğunluğu: B, "imza dokunuşlar"**: temiz, modern bir temel; üzerine logonun
   grafiti / damla estetiğinden gelen detaylar. Kapatılabilir.
2. **Maskot varsayılan olarak dock'ta** (uygulama başlatıcı düğmesi). Yeri ve görünürlüğü
   kişiye göre değiştirilebilir.
3. **Bildirim anı**: animasyon açıksa kedi ekranın köşesinden çıkar, gözünde +1 belirir.
4. **Varsayılan yerleşim: A, Kedi Adası.**
5. **Türevler**: belirli bir shell'e bağlı değil; GitHub'daki popüler Hyprland
   dotfile'larından ilhamla seçilecek. Fikir alınır, kod kopyalanmaz (lisanslar).
6. **Tema paylaşımı / dotfile yükleme** istendi → Proje 2 (ayarlar) ve 4'e (widget) ait;
   bu projede sadece yerleşimlerin bir "paket" içinde taşınabilir olmasına göre tasarlanır.

## Hedefler

- Logo: 35×42 px'lik görselden temiz bir **vektör yeniden çizim**; kulaklar, göz akı,
  göz bebekleri, burun ve damlalar ayrı parçalar. Tek renk + vurgu rengi ile çalışır.
- **Maskot bileşeni**: her boyutta keskin, temaya göre renklenen, durumları olan kedi.
- **Kedi anları**: olaylara bağlı kısa animasyonlar, her biri ayrı ayrı kapatılabilir.
- **Kimlik yoğunluğu ayarı**: `off | subtle | full` (varsayılan `subtle`).
- **Yerleşim altyapısı** ve iki yerleşim: **Kedi Adası** (yeni, varsayılan) ve **Adalar**
  (mevcut tasarım, kimlik dokunuşlarıyla).
- **Kedili ikonlar**: kimlik taşıyan ~15–20 yer için özel SVG ikon; geri kalanı Material Symbols.
- Yeni her şey önizleme düzeneğinde ve testlerde kapsanır.

## Hedef dışı (bu projede yok)

- Diğer türevlerin (Çerçeve, Klasik, Dock odaklı, Minimal) kendisi: altyapı onları
  kaldıracak şekilde kurulur, yerleşimler **Proje 1b** olarak hemen ardından gelir.
- Grafik ayarlar uygulaması (Proje 2): bu projedeki ayarlar config.json + kontrol
  merkezinde küçük bir yerleşim/kimlik seçici ile sınırlı.
- Kilit ekranı, duvar kağıdından renk, takvim/hava paneli (Proje 3). (İstisna: ses /
  parlaklık değişimi Kedi Adası'nın doğal bir durumu olduğu için burada yapılır.)
- Widget host'u, kütüphane, içe aktarma (Proje 4).

## Anti-hedefler (çalışsa bile başarısızlık sayılır)

- Kedinin sürekli hareket edip dikkat dağıtması ya da "oyuncak" gibi durması.
- Boşta CPU/GPU tüketiminin artması (sürekli dönen animasyonlar → sürekli yeniden çizim).
- Yerleşimler arası geçişte ayarların / bildirimlerin kaybolması.
- Logonun bozulması (oranlar, asimetri ve damla karakteri korunmalı).
- Başka bir shell'in imza tasarımının birebir kopyası.

## Kısıtlar

- Quickshell ≥ 0.2, Qt ≥ 6.9 (Arch). Özel shader (qsb derleme adımı) yok: efektler QML
  Shape, clip, MultiEffect ve animasyonlarla.
- **Performans**: ortam animasyonları seyrek ve kısa (ör. göz kırpma 8–20 sn'de bir,
  ~180 ms); görünmeyen / tam ekran uygulama varken maskot animasyonları durur;
  `theme.animationSpeed: 0` ve kimlik `off` → hiçbir maskot animasyonu çalışmaz.
- Önceki prototipten öğrenilenler geçerli: `onX` adlı QML özellikleri yok, `short/long`
  gibi ayrılmış kelimeler yok, bölümler `shown` ile gizlenir.

## Yaklaşımlar

### Yerleşim (türev) sistemi
1. **Her yerleşim ayrı bir modül seti**: tamamen farklı yerleşimler (dikey panel, çerçeve)
   mümkün; ama panel/dock kodu her yerleşimde kopyalanır.
2. **Tek, bayraklarla ayarlanan panel**: az kod; ama "Çerçeve" gibi kökten farklı
   yerleşimler bayrak yığınına dönüşür, kaldıramaz.
3. **Karma (seçilen)**: yerleşim = hangi "kabukların" (üst şerit, Kedi Adası, dikey ray,
   çerçeve, dock) nerede ve hangi stille kullanılacağını söyleyen bir **tanım**; içerik
   (bölümler, servisler, popup'lar) her yerleşimde ortak. Yeni bir yerleşim çoğu zaman
   sadece bir tanım dosyası; gerçekten yeni bir kabuk gerekiyorsa bir bileşen.
   Neden: türevlerin kökten farklı olabilmesini kod kopyalamadan sağlar ve yerleşimleri
   ileride tema paketlerinin içinde taşınabilir yapar.

### Maskot çizimi
1. Her parça ayrı SVG resim + dönüşümler: basit, ama renk temaya bağlanamaz, şekil değişimi yok.
2. **QML Shape + SVG path'leri (seçilen)**: her parça bir `ShapePath`; temaya göre
   renklenir, her boyutta keskin, göz kapağı / göz bebeği / damla gibi şekil animasyonları
   mümkün, ek bağımlılık yok.
3. Lottie: zengin animasyon ama ek modül ve Qt 6'da belirsiz destek.

## Tasarım

### Logo ve varlıklar
- `assets/logo/sxm-cat.svg` (tam), `sxm-cat-mono.svg`, parça path'leri `components/mascot/CatPaths.js`.
- Oranlar ve asimetri orijinaldeki gibi: sol kulak biraz daha uzun, sol göz biraz daha
  büyük, ortada uzun + solda kısa damla + küçük bir damla.
- Uygulama ikonu PNG'leri (32–512 px) önizleme düzeneğiyle üretilir.

### Maskot bileşeni (`components/mascot/Mascot.qml`)
- Özellikler: `size`, `mood` (`idle | curious | sleepy | tired | happy | alert`), `count`
  (gözdeki +N), `lookAt` (göz bebeği yönü), `dripping`, `interactive`.
- Fonksiyonlar: `blink()`, `twitchEar(left|right)`, `peekCount(n)`, `drip()`.
- Renk: gövde `onSurface` (koyu modda beyaz kedi), gözler `surface`, göz bebekleri ve
  +N `accent`; kimlik `off` iken statik logo.

### Kedi anları (`services/Mascot.qml` olay → animasyon eşlemesi)
| An | Tetik | Varsayılan |
|---|---|---|
| Göz kırpma / bakınma | 8–20 sn'de bir, rastgele, sadece maskot görünürken | açık |
| Fare üstünde: göz bebekleri büyür, kulak seğirir | hover | açık |
| Bildirim: köşeden kafa uzatır, gözde +N | yeni bildirim (DND kapalı) | açık |
| Rahatsız Etme: uyur (kapalı göz, "z") | DND | açık |
| Pil < %15: yorgun | Power | açık |
| Yükleniyor / taranıyor: damla akar | ağ taraması, uygulama açılışı | açık |
| Başlatıcı mürekkep yayılarak açılır | launcher | `full` modda |

Ayarlar: `mascot.enabled`, `mascot.placement` (`dock | bar | island | none`),
`mascot.moments.<ad>: bool`, `identity.intensity`.

### Kimlik dokunuşları
- `subtle`: maskot anları, popup'ların üst kenarında ince damla silüeti, damla yükleme
  göstergesi, kedi ikonları.
- `full`: ek olarak mürekkep yayılması açılış geçişleri, panel kenarlarında belirgin
  damlalar, sprey dokulu vurgu çizgileri.
- `off`: temiz arayüz, statik logo.

### Yerleşim altyapısı
- `config.json → layout.id` (`catisland | islands`), `layout.overrides` (tanımın
  üzerine kullanıcı değişiklikleri).
- `layouts/<id>.json`: kullanılan kabuklar, konumları, stil parametreleri, varsayılan
  bölüm listeleri. Kod `layouts/LayoutManager.qml` ile okur; kabuklar `modules/shells/`.
- Yerleşim değişimi canlı (yeniden başlatma yok); ayarlar ve bildirim geçmişi korunur.

### Kedi Adası (varsayılan)
- Üst ortada tek bir ada; üstünden iki kedi kulağı çıkar (adanın siluetinin parçası).
- Sol / sağ ince şeritlerde: workspace'ler, aktif pencere | sistem durumu, tepsi, kontrol merkezi.
- Ada durumları (genişleyip daralarak morf olur, yay animasyonu):
  - **boşta**: saat + tarih
  - **medya**: kapak, şarkı, ilerleme; tıklayınca kontroller
  - **bildirim**: birkaç saniye özet, sonra boşta durumuna döner
  - **ses / parlaklık**: değişince çubuk gösterir (OSD)
- Altta dock; dock'un başında maskot (başlatıcı).

### Kedili ikonlar (~15–20)
Başlatıcı, bildirim (boş / dolu / DND), yükleniyor, "bildirim yok" boş durumu, "sonuç yok",
ağ yok, pil düşük, kilit, uyku, güç menüsü, ayarlar, hata. SVG, `assets/icons/cat/`,
tek renkli (temaya göre boyanır).

## Doğrulama
- Önizleme düzeneği: maskotun durumları, Kedi Adası'nın her durumu, iki yerleşim, üç
  kimlik yoğunluğu için ekran görüntüleri; QML uyarısı = başarısızlık.
- Birim testleri: yerleşim tanımlarının doğrulanması, ayar birleştirme.
- Boşta yük: maskot görünürken pencerenin saniyede kaç kez yeniden çizildiği ölçülür
  (önizlemede `frameSwapped` sayacı); hedef boşta ~0, göz kırpmada kısa bir patlama.

## Builder'a bırakılanlar (benim kararlarım, uygulamada netleşecek)
- Animasyon süreleri, yay sertliği, damla şekillerinin detayı.
- Kedi Adası durumlarının öncelik sırası (benim önerim: OSD > bildirim > medya > boşta).
- Kedi ikonlarının çizim detayları.
- Maskotun bildirimde hangi köşeden çıkacağı: bildirim konumunu takip eder.
- Kedi Adası'nda bildirimler: ada kısa özeti gösterir; ayrı açılır bildirim kartları bu
  yerleşimde varsayılan olarak kapalı (`notifications.popups: auto`, ayarla açılabilir).
  Adalar yerleşiminde kartlar eskisi gibi.
- Gözdeki +N: kontrol merkezi en son açıldığından beri okunmamış bildirim sayısı; 9'dan
  sonra "9+".
- Maskot dock'tayken bildirim anı ayrı, geçici bir köşe penceresinde oynar; dock'taki
  kedi de aynı anda kulak seğirtir.
- Yerleşimi olmayan / bozuk bir `layout.id` → Kedi Adası'na düşülür ve log'a yazılır.
