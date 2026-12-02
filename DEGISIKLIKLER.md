# Değişiklikler

Bu belge, **Yerel AI Stüdyosu**'nun temel aldığı DD:YZ "Sansürsüz Lokal AI Stüdyosu" (V1, ardından V2) sürümüne göre
neleri değiştirdiğini özetler. Bu çatal leaykan ve Claude (Anthropic) tarafından geliştirildi (Eylül–Kasım 2026); asıl sahip ve ana geliştirici DD:YZ (Tech Jarves)'tir.
Orijinal geliştirici bu değişiklikleri dilediği gibi kullanabilir.

## 1.0.5

Bu sürümdeki düzeltmeler, ana geliştirici DD:YZ (Tech Jarves) ve Gemini Carbon'un güvenlik inceleme notlarına dayanır.

- **Sürüme düşürme koruması:** imzalı özet dosyası, sürüm etiketiyle aynı adlı paketi (YerelAIStudyosu-<sürüm>.zip) içermek
  zorunda. Ele geçirilmiş bir hesap eski ama gerçekten imzalı bir sürümü yeni bir etiketle yayınlayıp kurduramaz
  (Kurulum.bat ve uygulama içi güncelleme).
- **Ağ gözcüsü:** UDP denetimi kaldırıldı (giden istemci soketleri de 0.0.0.0 görünür; kurulum araçları yanlışlıkla
  durdurulabiliyordu). Açık kapı denetimi TCP dinleyicileriyle sürüyor.
- **İzin klasörü:** kalkanın korumalı klasörü her kurulumda ve izin işleminde sahibi Yöneticiler olacak şekilde yeniden
  ayarlanıyor (klasör önceden başka biri tarafından oluşturulmuş olsa bile).
- **Ortak yorumlayıcı uyarısı:** python.exe gibi ortak bir programa izin verirken, iznin onu kullanan bütün motorları
  (ileride kurulacaklar dahil) internete açacağı ayrıca belirtiliyor.
- **Yayın aracı:** imzalı paket klasörüne yeniden dışa aktarımda eski imza siliniyor ve imzalama hatırlatılıyor.
- **İndirmeler:** yavaş disk/USB'ye büyük model inerken veri bellekte birikmiyor (yazma beklemesi); aynı anda yalnızca bir
  indirme yapılıyor; yerel ağ ya da bu bilgisayar adreslerinden indirme yapılmıyor.
- **Kurulumlar:** özellik kurulumu, ilk kurulum sihirbazının EMA kurulumu ve Python paketi güncellemesi ortak bir kilitle
  sırayla çalışıyor (aynı Python'a iki pip aynı anda yazmıyor).
- **Python çalışanları:** zaman aşımına uğrayan işte çalışan kapatılıp bir sonraki istekte temiz açılıyor.
- **windows.bat:** portu kullanan eski süreç kapatılırken yalnızca o portu DİNLEYEN süreç hedefleniyor (ilgisiz bir
  programın kapatılması engellendi).
- **Çoklu kullanıcı:** üretimin sahibi, isteği yapan oturumdan alınıyor; bir kullanıcı başkasının stüdyo işini göremiyor,
  iptal edemiyor, yeniden üretemiyor (kuyrukta yalnızca sırası görünür).
- **Arşiv açma (Linux/macOS kurulumu):** hedef klasör dışına çıkan arşiv girdileri ve bağlantılar reddediliyor.

## 1.0.4

- **Sürüm imzası:** sürümdeki SHA256SUMS.txt geliştiricinin özel anahtarıyla imzalanıyor (SHA256SUMS.txt.sig, RSA-3072).
  Kurulum.bat ve uygulama içi güncelleme imzayı gömülü açık anahtarla doğruluyor: imza geçersizse kurulum duruyor, imza
  yoksa Kurulum.bat uyarıp soruyor (varsayılan: hayır), uygulama içi güncelleme hiç başlamıyor. GitHub hesabı ele geçirilse
  bile sahte bir sürüm sorulmadan kurulamaz. Anahtar parmak izi README'de yayımlanır.

## 1.0.3

- **Kurulum yeri:** Kurulum.bat'ta başka bir sürücüye (D:, E: ...) kurma seçeneği; alt klasör yazılabilir (ör. `Uygulamalar\YerelAIStudyosu`).
  Türkçe karakter uyarısı artık sorunun klasör adında mı yoksa seçilen konumun yolunda mı olduğunu söylüyor; "Hayır" denince yeni ad
  ya da yeni konum soruluyor. Kurulum başlamadan önce seçilen yer gösterilip onay alınıyor.
- **USB kurulumu:** ağ kalkanının bu bilgisayara ve sürücü harfine bağlı olduğu, başka bilgisayarda yeniden kurulacağı açıkça yazılıyor.
- **Asistan adı:** arayüz artık sabit "Vega" yerine kurulumda verilen adı gösteriyor (sohbet başlığı, mesaj etiketi, klon ses metinleri).
- **Sohbet ayarları sunucuda:** sistem mesajı, asistan adı ve model ayarları tarayıcıda değil, bu kurulumda ve kullanıcı başına
  şifreli tutuluyor; aynı tarayıcıdaki başka bir kurulum ya da kullanıcı birbirinin ayarını görmüyor. Eski ayarlardaki kişisel
  ad içeren ifade ("<ad>'in bilgisayarında") genel ifadeye çevriliyor.
- **Python paketi güncellemeleri:** her güncellemede sorumluluk uyarısı ("güncellemezseniz uygulama mevcut sürümle çalışır") ve
  "DENENDİ / DENENMEMİŞ" etiketi. Uygulama içinden kurulamayan paketler (ör. PyTorch) artık işlem beklemiyor, bilgi olarak
  gösteriliyor. Kurulu paketlerle uyumsuz sürümler arka planda denetleniyor; uyumlu hale gelince öneriliyor. Doğrulamayı
  geçemeyen sürüm, kurulu paketler değişene kadar yeniden önerilmiyor.

- **Ağ gözcüsü yanlış alarmı:** Windows süreç numaralarını yeniden kullandığı için kullanıcının tarayıcısı uygulamanın alt
  süreci sanılıp durdurulabiliyordu. Artık süreçlerin başlama sırası denetleniyor; yalnızca uygulamanın gerçekten başlattığı süreçler izleniyor (tanıdık bir programın adını taşısa da).

- **Ağ gözcüsü, ayrıntılı uyarı ve izin:** uyarı artık hangi motorun (ör. Müzik motoru), hangi betiğin ve modelin, hangi
  başlatma zinciriyle (uygulama → python.exe → chrome.exe) nereye (internet / yerel ağ) bağlanmaya çalıştığını gösteriyor.
  "Önce durdur, sonra sor": bağlantı hemen kesiliyor; yönetici isterse "Bu programa izin ver" ile (sorumluluk kendisinde,
  Windows yönetici izniyle) programa izin veriyor. İzin listesi korumalı klasörde tutuluyor, program dosyası değişirse izin
  geçersiz oluyor; Ayarlar'dan geri alınabiliyor.
- **Açık kapı ve dışarıdan giriş:** uygulamaya ait bir süreç ağa açık bir port dinlemeye başlarsa ya da dışarıdan bağlantı
  kabul ederse süreç durduruluyor ve uyarı veriliyor (bunlara izin verilemez). Görsel motorunun deneme çalıştırması da artık
  yalnızca bu bilgisayarı dinliyor.

## 1.0.2

- **Ağ kalkanı ve ağ gözcüsü (Windows):** modelleri çalıştıran motorlar internete çıkamaz (Windows Güvenlik Duvarı; kurulumda bir
  kez yönetici izni, sonra yeni motorları kendiliğinden koruyan sistem görevi). Kalkanı yalnızca yönetici, üst çubuktaki göstergeden
  ve her seferinde Windows yönetici izniyle kapatıp yeniden açabilir; durumu yeniden kurulum gerekmeden doğru gösterilir. Gözcü internete bağlanmaya
  çalışan motoru durdurur ve arayüzde kırmızı bayrakla bildirir. Paket kurulumu ayrı bir Python kopyasıyla yapılır; EMA çalışırken
  çevrimdışıdır. Kurulumda, ilk kurulum sihirbazında ve Model Yöneticisi'nde üçüncü taraf modeller için sorumluluk bilgisi gösterilir.

- **Üst çubuk:** CPU göstergesinin yanında kalkan göstergesi — yeşil KALKAN (devrede) / kırmızı KALKAN KAPALI; engellenen bağlantı varsa
  solunda kırmızı büyük harfli uyarı. Üst çubuktaki tema düğmeleri kaldırıldı.
- **Web araması:** model "bakıyorum / arıyorum" deyip aramayı başlatmadan durursa sunucu aramayı kendisi başlatır; araç çağrısı yanıtın
  ortasında gelse de yakalanır ve sohbete ham etiket sızmaz. Sonuçlar kırpılmadan modele verilir.
- **Sohbet adları:** sohbet geçmişinde kalemle yeniden adlandırma; yerel model ilk yanıttan sonra sohbete konusuna göre kısa bir ad verir
  (elle verilen ad korunur).
- **Ana direktifler (yönetici):** her sohbette kullanıcı tercihlerinden önce modele verilen temel kurallar (doğruluk, güvenlik, hitap,
  dil); kullanıcılar görmez ve değiştiremez, yönetici Ayarlar'dan düzenler.
- **Uygulama güncellemesi (Ayarlar):** GitHub'daki son sürümü kurulu sürümle karşılaştırır; yönetici tek tıkla günceller.
  Kurulum dosyası SHA256SUMS ile, sürüm paketi de kurulum dosyası tarafından doğrulanır; uygulama kapanır, soru sormadan bu klasörü
  günceller ve yeniden açılır. Modeller, sohbetler, kullanıcılar ve ayarlar korunur. (Bu düğme 1.0.2'den sonraki sürümlerde kullanılır.)
- **Model Yöneticisi › "Güncellemeleri denetle":** model ve Python paketi güncellemelerini istendiği an gösterir; kapatılan bildirimler geri açılabilir.
- **Python paketi güncellemesi düzeltmeleri:** doğrulama artık yalnızca bilgisayarda kurulu özelliklerin modülleriyle yapılır (kurulu olmayan
  bir özelliğin modülü yüzünden güncelleme geri alınıyordu); bir özellik kurulumu sürerken güncelleme reddedilmez, bitmesini bekler;
  sonuçlar ve hatalar uygulama günlüğüne yazılır. İlk kurulum sihirbazı indirirken güncelleme penceresi açılmaz; yönetici olmayan
  kullanıcıya kendiliğinden gösterilmez.
- **Açılış:** sunucu hazır olmadan açılan sayfa artık giriş ekranını atlamaz ("açılıyor…" ekranı, sonra giriş); oturum düşerse sayfa
  giriş ekranına döner. Çıkış düğmesi model yüklenince yer değiştirmiyor.
- **Kurulum.bat:** Windows satır sonları (CRLF); bazı bilgisayarlarda pencere açılıp hemen kapanıyordu.
- **Güvenlik:** kullanıcı varken görsel motoruna giden doğrudan vekil uçlar (`/v1`, `/sdapi`) da oturum ister; uygulama güncellemesi
  yalnızca github.com'dan indirir, sürüm sayfası bağlantısı yalnızca GitHub'a gider, GitHub'a sorgu dakikada en çok bir kez yapılır.

## 1.0.1 — güvenlik

İlk sürümü inceleyen geliştiricilerin bildirdiği açıklar kapatıldı:
- **Diskte şifreleme:** sohbetler, kişisel hafıza ve ısınma istemi her kullanıcının kendi şifresinden türetilen anahtarla
  (scrypt + AES-256-GCM) şifrelenir. Disk ya da USB ele geçirilse, `kullanicilar.json` silinse bile bu dosyalar şifre bilinmeden
  okunamaz. Veri anahtarı yalnızca giriş yapılmışken bellekte durur. Eski açık dosyalar ilk girişte otomatik şifrelenir;
  girişsiz dönemden kalan açık sohbetler (`app/chat-history`) yöneticinin şifreli arşivine taşınıp silinir.
  Şifre değişince anahtar yeniden sarılır (veri kaybı yok). Yönetici bir kullanıcının şifresini sıfırlarsa o kullanıcının eski verisi
  açılamaz; silinmez, kilitli klasörde kalır.
- **Ses klonları kullanıcıya özel:** her klon, onu ekleyen kullanıcıya aittir; başka kullanıcı listeleyemez, dinleyemez, düzenleyemez,
  silemez, Vega'nın sesi olarak seçemez. Sesli sohbetten toplanan örnekler ve klon ayarları da kullanıcıya özel. Sahibi bilinmeyen
  eski sesler yalnızca yöneticiye görünür. Klon kayıtları, sesli sohbet örnekleri ve geçici yüklemeler de sahibinin anahtarıyla
  diskte şifreli; ses motoru açık kopyayı yalnızca kullanım anında bu bilgisayarın geçici klasöründen okur (taşınabilir diske açık
  ses yazılmaz), kopyalar çıkışta, kapanışta ve açılışta silinir. Eski açık kayıtlar sahibi giriş yapınca şifrelenir.
- **Yönetici yetkisi:** bulut anahtarları, model indirme/silme/içe aktarma, temizlik, paket/özellik kurulumu, güncelleme, kurulum
  sihirbazı ve motor ayarları artık yalnızca yöneticiye açık. Döküm (sesten metne) silme yalnızca sahibine.

## 1.0.0 — ilk herkese açık sürüm

### Kimlik
- Ad "Yerel AI Stüdyosu" oldu; DD:YZ adı, orijinal telif satırı ve atıflar korundu (`LICENSE`, `ATIFLAR.md`, açılış ekranları).
- Arayüzün tamamı Türkçe; açılış sayfası Metin Sohbeti, sol menüde Görsel Stüdyo sohbetin hemen altında.

### Kullanıcılar, güvenlik ve kişisel hafıza
- İlk açılışta yönetici hesabı zorunlu; yönetici kullanıcı ekler, siler (sohbet, hafıza ve üretimleriyle), şifre sıfırlar, yönetici atar; son yönetici korunur.
- Her açılışta ve 15 dk hareketsizlikte yeniden giriş; oturum çerezi HttpOnly + SameSite=Strict; hatalı giriş sınırı; kullanıcı varken sunucu uç noktaları oturum ister.
- Sohbet geçmişi, üretimler (görsel, müzik, video, ses, döküm) ve kişisel hafıza kullanıcıya özel; başkasının dosyası görülemez, indirilemez, silinemez.
- Kişisel hafıza: tam ad ve hitap şekli ayrı tutulur; "unutma / hatırla" denen bilgi anında not olur; sohbetler yerel modelle kısa notlara özetlenir; notlar Ayarlar'dan düzenlenir; buluta varsayılan olarak gitmez.
- Çıkış düğmesi sohbeti kaydeder ve sohbet modelini bellekten çıkarır. Model yüklenince ve girişte sistem mesajı önceden işlenir (ilk yanıt hızlanır).
- Arka plandaki görsel işi durdurulabilir; uygulama kapanırken yarım kalan iş açılışta sorulur, kendiliğinden başlamaz.

### Vega — sohbet asistanı
- Yerel sohbet asistanının adı **Vega**; sistem mesajı Ayarlar'dan değiştirilebilir (varsayılanı genel bir metin).
- **Araç kullanımı**: Vega yalnızca gerektiğinde kendisi araç çağırır — `web_ara` (Web açıkken), `hesapla`, `saat`; bugünün tarihini bilir.
  Arama türünü (haber/genel), zamanı ve dili model seçer; haberlerde Google Haberler + DuckDuckGo; sabit "ABD/İngilizce" bölge kaldırıldı;
  arama sonuçları kısaltıldı (gündem özeti ~1 dk).
- **Sohbetten üretim**: görsel (istek → model seçimi → tarif → üretim → sohbete getirme), müzik, ses efekti ve video.
  Bellek tek büyük modele yettiği için görselde sıralı çalışma: Vega bellekten çıkar, görsel üretilir, Vega aynı ayarlarla geri yüklenir.
- Önerilen sohbet modeli **Gemma 4 E4B** (Türkçesi Qwen2.5-3B'den belirgin şekilde iyi).

### Sesli sohbet
- Konuşma tanıma sohbete bağlandı: konuşma yazı kutusuna dökülür, düzeltip Enter ile gönderilir.
- **Eller serbest** modu (Enter'sız otomatik gönderim), yanıtların otomatik sesli okunması (kapatılabilir), her yanıtta tekrar okuma düğmesi,
  model konuşurken mikrofonun beklemesi, sesin dile göre otomatik seçimi.
- Varsayılan konuşma tanıma modeli **Whisper small q5_1** (190 MB; Türkçe doğruluğu aynı, belirgin şekilde hızlı).

### Ses motorları
- **EMA Lightning** Türkçe seslendirme (doğru telaffuz); "Ses motoru" seçimi.
- V2'den uyarlanan **Seda** ve **Duyu** (ses tanıma), **Antalia-2 Mini, Supertonic-3, Ahenk Cep, OmniVoice** (seslendirme).
  Bu çatalda: Python paketleri **sabit sürümlerle ve yalnızca hazır paket (wheel)** olarak kurulur, model ağırlıkları sabit commit'lerden iner,
  OmniVoice gereksinimleri özet (hash) doğrulamalıdır; kurulum düğmeleri Model Yöneticisi › Metinden Sese › Türkçe Ses Motorları'nda.
- Model sayfasında "Sesten Metne" / "Metinden Sese" başlıkları, etkin model etiketi ve kalıcı seçim; seçim tüm sayfalarda ortak.

### Görsel
- **Arayüz baştan tasarlandı**: adım, CFG, örnekleyici, çözünürlük, seed, negatif istem gibi ayarlar Ayarlar'dan Görsel Stüdyo'ya taşındı;
  seçili modele göre kendiliğinden gelir, modelde kullanılamayan ayarlar nedeniyle birlikte soluk gösterilir, aralıklar modele göre daralır.
- **Hızlı mod** (yalnızca SD 1.5): LCM (5 adım), Hyper-SD (4/8 adım) — işlemcide görsel başına ~10 dk yerine ~3 dk.
- RealESRGAN büyütme; highres fix ölçüldü ve işlemcide kullanılamaz bulundu (ikinci difüzyon geçişi yerine yalnızca büyütme önerilir).
- "Sansürsüz" model etiketi; tam ekran görsel; ekran kayması düzeltmesi.

### V2'den uyarlanan stüdyolar
- **Müzik ve Ses Efekti Stüdyosu** (MusicGen Small, AudioLDM-S) — hem kendi sayfasından hem Vega'dan (`muzik_uret`, `efekt_uret`).
  Pickle tabanlı büyük modeller (MusicGen Medium/Large) bilerek dışarıda bırakıldı.
- **Video Stüdyosu** (AnimateDiff + kullanıcının SD 1.5 modeli, Wan 2.1 1.3B) — Vega aracı `video_uret`; işler ayrı süreçte çalışır,
  zaman aşımı ya da bellek hatası sunucuyu çökertmez; yetersiz donanımda "önerilmez" uyarısı.
- **Bulut modelleri** — yalnızca resmî API'ler ve kullanıcının kendi anahtarı; anahtar Windows DPAPI ile şifreli, arayüze asla geri gönderilmez;
  Gemini anahtarı adres satırında değil başlıkta; Vega kendiliğinden buluta geçmez; yerel model yüklenince bulut seçimi bırakılır.

### Otomasyon kuyruğu (isteğe bağlı, gelişmiş)
- `app/is-kuyrugu/` — klasöre bırakılan JSON iş dosyalarıyla tarayıcısız görsel üretimi; stil ön ayarları, img2img, LoRA, hızlı mod,
  arka plan silme, kırpma, çoklu boyut ve `.ico` üretimi, önizleme tablosu, indirme işleri. Kullanıcı önceliklidir (arayüz kullanılırken bekler).
  Herhangi bir betik ya da zamanlanmış görev kullanabilir; hiçbir harici araca bağlı değildir, klasöre iş yazan bir şey yoksa boşta bekler.
  Çıktılar `app/outputs/kuyruk-isleri/`. Sohbetten istenen görseller de bu kuyrukta üretilir.
- `scripts/araclar/gorsel-isle.cjs` — sunucusuz PNG son işleme.

### Kurulum ve yayın
- **`Kurulum.bat`** — tek dosyalık Windows kurulumu: bu bilgisayara ya da USB'ye (taşınabilir sürücüleri listeler, boş alanı denetler,
  FAT32 4 GB sınırı için uyarır), son sürümü GitHub'dan indirir, **SHA256** ile doğrular, zip-slip korumalı açar, masaüstü kısayolu ekler,
  `windows.bat`'ı başlatır; aynı klasöre yeniden kurulum güncelleme olur (modeller ve ayarlar korunur).
- **İlk kurulum sihirbazı** — donanım özeti (tümleşik ekran kartının paylaşımlı belleği VRAM sayılmaz); **"Önerilen modeller"** adımında
  denenmiş varsayılan set önceden seçili (Gemma 4 E4B Q4_K_M, Whisper small q5_1, EMA, CyberRealistic V8, MusicGen Small, AudioLDM-S,
  AnimateDiff), alternatifler altında seçilmemiş (Gemma 4 E2B; Seda, Duyu, diğer Whisper boyutları; Antalia, Supertonic, Ahenk, Piper, Kokoro,
  OmniVoice "ağır"; Juggernaut XL Lightning, DreamShaper 8 / XL Lightning; Wan 2.1 "ağır"). Her kartta "Bu bilgisayarda" notu,
  güçlü donanımda "güçlü bilgisayarınız için" vurgusu, toplam indirme ve disk denetimi. Kurulum uygulamanın mevcut indiricileriyle yapılır;
  tek dosyalı modeller sabit commit + SHA256 doğrulamalı. "Yapay zekânız" adımı; Ayarlar'dan yeniden açılabilir.
- **`scripts/yayin/disa-aktar.cjs`** — çalışma kopyasından temiz yayın kopyası ve sürüm zip'i; izin listesi (modeller, motorlar,
  önbellekler, kullanıcı verileri, yedekler, yama klasörleri, günlükler dışarıda), yayın dönüşümleri, gizli bilgi / kişisel yol / e-posta /
  kişisel ad / kişisel veri dosyası / yapay zekâ asistanına özgü kalıntı taraması (dosya adları ve ikili dosyalar dahil; bulguda durur).
  Kişisel adlar betiğe yazılmaz, çalışma anında verilir (`--isim`, `--isimler-dosyasi`, `YAS_OZEL_ISIMLER`); yayın paketi için ad listesi zorunlu.
  GitHub deposu `Kurulum.bat`'taki tek `$Repo` satırında; README göreli bağlantı kullanır. Yer tutucu dururken yalnızca `--deneme` paketi üretilir.
- Uygulama hiçbir yapay zekâ asistanı olmadan kurulur ve çalışır; kurulum asistana özgü hiçbir klasör oluşturmaz, geliştirici notları
  ve asistana özgü dosyalar yayına girmez. Sohbetten görselin varsayılan modeli sihirbazın denenmiş modelidir (dosya adında önek gerekmez).
- `windows.bat` arayüz kaynakları derlemeden yeniyse açılışta kendiliğinden derler; sunucu kendini yeniden başlatabilir.

### Güvenlik
- Orijinal projenin 25 Ekim güvenlik güncellemeleri taşındı (web araması sertleştirme, Node.js v22.23.4, Vite 8.3.5).
- Sunucu yalnızca yerel isteklere yanıt verir; başka sitelerden gelen API istekleri (`Sec-Fetch-Site: cross-site`) ve çerçeveye gömme
  (`X-Frame-Options: DENY`, `frame-ancestors 'none'`) reddedilir; model indirmeleri yalnızca `https://`.
- Taşınabilir Python indirmesi özetle doğrulanır; pip kurulumları sabit sürümlü ve yalnızca hazır paket.

## Bilinen sorunlar ve sıradakiler
- Yarım kalan büyük indirmeler baştan iner (HTTP Range ile kaldığı yerden devam planlandı).
- EMA ses modeli ve Kokoro ağırlıkları kendi kütüphanelerinin ilk çalıştırmasında iner (sabit commit/özet yok); Python paketleri sabit
  sürümlü ama (OmniVoice dışında) özet doğrulamasız.
- Linux ve macOS betikleri Windows kadar denenmedi; EMA ve Python tabanlı ses motorlarının otomatik kurulumu yalnızca Windows'ta.
- Ekran kartı olmadan her şey çalışır ama yavaştır: i5-7200U'da SD 1.5 görsel ~10 dk (hızlı modda ~3 dk), en düşük ayarlarla 1 saniyelik video ~22 dk.
  Video ve OmniVoice ekran kartlı bilgisayarlarda henüz yeterince denenmedi.
- İki dilli arayüz (Türkçe / İngilizce) henüz yok.
