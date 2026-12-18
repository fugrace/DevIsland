# DevIsland 1.0 · Mac App Store ve ürün planı

**Hedef** Kullanıcı çentiği açtığında sistemin durumunu görsün, uygulamasına geçsin ve bir odak turu başlatabilsin. Daha uzun işler için isteğe bağlı bir çalışma alanı açabilsin.

**Durum** Yerel SwiftUI ve AppKit sürümü çalışıyor. Mağaza için imzalanmış bir Sandbox derlemesi henüz denenmedi. İşaretli kutular yalnızca yerel sürümde tamamlanan işleri gösterir. P0 yayın hazırlığı, P1 tasarım ve kullanım öncelikleri, P2 isteğe bağlı modüllerdir. Ürün önerileri Apple zorunluluğu değildir.

## 1 · Mevcut özellikler

- [x] Geniş görünümde üç sütun, kompakt görünümde tek sütun ve küçük ekranda otomatik daralma.
- [x] SF Symbols ile simgeli sekmeler, gerçek uygulama simgeleri, siyah, cam ve beyaz temalar.
- [x] CPU ve bellek grafikleri, açılır işlem grupları, üst çubukta iki seçilebilir gösterge.
- [x] Boş başlayan kısayollar, oturumluk dosya rafı, odak süresi ve Pomodoro.
- [x] Sistem dilini izleme, 12 dil, Arapça ve Urduca için sağdan sola panel düzeni.
- [x] Yerel derlemede grup toplamları, eşikler, yerleşim, kapanma ve kısayol testleri.

## 2 · P0 — Mağaza sürümünün teknik temeli

**Apple koşulları.** [İnceleme kuralları 2.4.5 ve 2.5](https://developer.apple.com/app-store/review/guidelines/) ile [App Sandbox yapılandırması](https://developer.apple.com/documentation/xcode/configuring-the-macos-app-sandbox) temel alınır.

- [ ] **Mağaza hedefi.** Aynı kaynaklardan Xcode’da ayrı bir Mac App Store hedefi oluştur. Kayıtlı uygulama kimliğini, geliştirici ekibini ve dağıtım imzasını doğrula. Yerel build.sh geçici imza kullanıyor. Mağaza arşivinde App Sandbox etkin olmalı.
- [ ] **En az yetki.** Her yetkiyi kullanan özelliği ve gerekçesini kaydet. İlk açılışta gereksiz erişim isteme. Reddedilen isteği açılışta tekrar gösterme.
- [ ] **Menüyle çakışma.** Placement.swift içindeki başka uygulamaların menülerini ölçen AXUIElement kodunu ve izin düğmesini mağaza hedefinden çıkar. Çentik güvenli alanlarını kullan. Çakışmada kullanıcıya sol, sağ veya kompakt görünüm sun. Menü öğelerine tıklanabildiğini doğrula. [Apple teknik yanıtı](https://developer.apple.com/forums/thread/794253)
- [ ] **Sürüm ve dağıtım.** App Store Connect kaydıyla sürümü eşleştir. Her yeni yüklemede derleme numarasını artır. Mağaza hedefinde harici güncelleyici çalıştırma. [Gönderim koşulları](https://developer.apple.com/app-store/submitting/)

### DevIsland’a özgü deneyler

Aşağıdakiler risk testleridir. Bir işlevin normal yerel sürümde çalışması mağaza sürümünde çalışacağını garanti etmez.

| Sınanacak işlev | Geçme ölçütü | Sorun çıkarsa |
|---|---|---|
| [ ] Uygulama bazında CPU ve RAM | Metrics.h ve Model.swift içinde süreç listeleme, süreç yolu ve kullanım ölçümü Sandbox açıkken ayrı ayrı çalışıyor. Erişilebilen grupların toplamları doğru. | Eksik ölçümleri sıfır göstermeden işaretle. Veriler kullanışsızsa sekmeyi kaldır, sistem toplamlarını koru. |
| [ ] GPU | IOAccelerator sayaçlarının erişimini ve belgelenmiş API kullanımını doğrula. Farklı Mac modellerinde tutarlı veri al. | Desteklenmeyen GPU seçeneğini ayarlardan ve özetten gizle. |
| [ ] Dosya rafı | Finder’dan bırakma, çoklu seçim, dışarı sürükleme, kaldırma ve erişim iptalini gerçek Sandbox derlemesinde dene. | Önce kullanıcı seçimli salt okunur erişim dene. Gerekiyorsa otomatik açılma yerine doğrudan bırakma alanı kullan. |
| [ ] Hızlı erişim | Uygulama seçimi, yeniden açılış, taşınmış uygulama ve simge yüklemeyi test et. | Mümkünse paket kimliği kullan. Kalıcı dosya erişimi gerekiyorsa güvenlik kapsamlı yer imi kullan. |
| [ ] Çentik ve üst katman | Tam ekran, Spaces, tıklama, otomatik gizlenen menü ve harici ekranda macOS kontrolleri erişilebilir kalıyor. | Menünün altında aç, sabit bir konum veya kompakt panel sun. |
| [ ] Zamanlayıcı | Uyku sonrası geçen süre doğru. Bildirim izni yoksa panel içi uyarı çalışıyor. | Sistem bildirimini yalnızca kullanıcı açarsa iste. |
| [ ] Oturum açılışı | Temiz kurulumda kapalı. Kullanıcı açıp kapatabiliyor. Sistem onayı bekleniyorsa durum doğru yazıyor. | Sistem ayarlarına bağlantı sun. |
| [ ] Enerji kullanımı | Kapalı, açık ve işlemler sekmesinde CPU, bellek ve uyanma sayısını kaydet. | Kapalı panelde gereksiz örneklemeyi durdur, görünmeyen grafikleri yenileme. |

Dosya erişimi için [Apple’ın Sandbox dosya rehberi](https://developer.apple.com/documentation/security/accessing-files-from-the-macos-app-sandbox) kullanılmalı.

## 3 · P0 — Gizlilik ve mağaza sayfası

- [ ] **Gizlilik politikası.** Uygulama içindeki Ayarlar ve mağaza sayfasından erişilen bir bağlantı ekle. İşlem adları, dosya yolları, kısayollar ve tercihler için kullanım, saklama, paylaşım ve silme davranışlarını açıkla. [Kural 5.1.1](https://developer.apple.com/app-store/review/guidelines/)
- [ ] **Gizlilik bildirimi.** Uygulamanın ve bağımlılıkların cihaz dışına gönderdiği verileri denetle. App Store Connect yanıtlarını bu sonuca göre doldur. Yerelde kullanılan verilerle dışarı aktarılanları ayır. [App Privacy](https://developer.apple.com/app-store/app-privacy-details/)
- [ ] **PrivacyInfo.xcprivacy.** UserDefaults, sistem çalışma süresi ve boş disk alanı sorgularını hedef platformun güncel gerekçe listesiyle karşılaştır. Kapsamdaki kullanımları geçerli gerekçeyle beyan et. Kütüphane eklenirse [SDK koşullarını](https://developer.apple.com/support/third-party-SDK-requirements/) tekrar incele. [API gerekçeleri](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api)
- [ ] **İzin ve veri denetimi.** Ayarlara “Yerel verileri temizle” ekle. Silinecek tercihleri açıkla. Kullanıcının gerçek dosyalarına dokunma. Bu, ürün önerisidir.
- [ ] **Ürün kaydı.** Geliştirici üyeliğini, uygulama adı uygunluğunu, paket kimliğini, destek URL’sini, yaş derecelendirmesini, içerik haklarını, ihracat sorularını ve dağıtım bölgelerini tamamla. Kategori önerisi Yardımcı Programlar.
- [ ] **Görseller.** Özgün uygulama simgesi ve gerçek mağaza derlemesinden örnek ekranlar hazırla. Kişisel adları, gerçek dosya yollarını ve özel görevleri kullanma. Önerilen sıra genel bakış, işlemler, kısayollar, odak, tema seçenekleri. [Mac ekran görüntüsü ölçüleri](https://developer.apple.com/help/app-store-connect/reference/app-information/screenshot-specifications/)
- [ ] **İnceleme notu.** Dock simgesi bulunmadığını, panelin konumunu, çentiksiz Mac’te nasıl açılacağını, dosya bırakma adımlarını, izinleri, kapatma ve çıkış yolunu anlat. İnceleme iletişim bilgilerini yalnızca App Store Connect’e gir.
- [ ] **Yükleme.** Archive ve Validate App adımlarından sonra dağıtım derlemesini yükle. Mümkünse TestFlight ile temiz kurulum ve yükseltme dene. Onaydan önce özellik açıklamalarını son derlemeyle karşılaştır. [Başvuru akışı](https://developer.apple.com/help/app-store-connect/manage-submissions-to-app-review/submit-an-app/)

## 4 · P1 — İki referansa göre tasarım

**Üç görünüm önerisi.** Kapalı çentikte iki gösterge kalır. Tek tıklama bugünkü geniş özeti açar. İsteğe bağlı genişletme düğmesi ikinci görseldeki gibi daha derin bir çalışma alanı açar. Fareyle üzerine gelmek büyük çalışma alanını açmaz.

| Öncelik | Eklenecek öğe | Davranış ve kabul ölçütü |
|---|---|---|
| 1 | [ ] Genel Bakış | Genişletilmiş panelde üstte gün ve tarih, altta görevler ve odak kartı. İsim yalnızca elle girildiyse görünür. |
| 2 | [ ] Sol gezinme | Genel Bakış, Raf, Görevler, Kısayollar, Sistem ve Araçlar. Devre dışı modüller gizlenir. Dar görünümde mevcut üst sekmeler korunur. |
| 3 | [ ] Komut arama | “Odak başlat”, “Rafı aç”, “Uygulama ekle” gibi uygulama içi eylemler ve kaydedilmiş kısayollar aranır. Return çalıştırır, Esc geri döner. Serbest kabuk komutu çalıştırılmaz. |
| 4 | [ ] Hızlı eylem çubuğu | En fazla beş seçili eylem, diğerleri üç nokta menüsünde. Araç ipuçlarında eylem adı ve atanmış tuş gösterilir. |
| 5 | [ ] Görev kartı | Yerel ekleme, tamamlama, geri alma, tarih, kalan sayısı ve boş durum. İlk sürümde Takvim izni gerektirmez. |
| 6 | [ ] Odak kartı | İlerleme halkası, kalan süre, tur ve mola göstergesi. Başlat, duraklat ve sıfırla aynı sayacı kullanır. |
| 7 | [ ] Kişiselleştirme | Kartları sürükle bırak ile sırala. Klavyeden taşıma, gizleme, vurgu rengi ve düzeni sıfırlama ekle. Tercihleri yerelde sakla. |
| 8 | [ ] Dosya rafı | Finder benzeri küçük resimler, tür, boyut ve Quick Look önizlemesi. Erişilemeyen dosya için yeniden seçme sun. |
| 9 | [ ] Görsel tutarlılık | Ana eyleme tek vurgu rengi, isteğe bağlı sıcak amber. CPU ve RAM renkleri sabit. Kritik durumlarda renk yanında simge ve metin. |
| 10 | [ ] Erişilebilirlik | SF Symbols için VoiceOver etiketleri, klavye odağı, yüksek kontrast, Hareketi Azalt ve Saydamlığı Azalt. Simgelerin macOS 14 karşılıklarını kontrol et. |

**Simge önerileri** Genel Bakış için square.grid.2x2.fill, raf için tray.full.fill, görevler için checklist, odak için timer, arama için magnifyingglass, düzen için slider.horizontal.3. [Apple SF Symbols rehberi](https://developer.apple.com/design/human-interface-guidelines/sf-symbols)

## 5 · P2 — İsteğe bağlı modüller

| Modül | İlk kapsam | İzin ve veri sınırı |
|---|---|---|
| [ ] Takvim | Bir sonraki toplantı, kalan süre, takvimde açma | [EventKit](https://developer.apple.com/documentation/eventkit/accessing-the-event-store) okuma erişimini yalnızca kart açıldığında iste. Reddedilirse takvimi gizle. |
| [ ] Anımsatıcılar | Yerel görevlerden ayrı, kullanıcı seçimiyle eşleme | İzin olmadan yerel görevler çalışır. Mevcut görevleri otomatik aktarma. |
| [ ] Hava durumu | Elle seçilen şehir ve günlük tahmin | [WeatherKit](https://developer.apple.com/weatherkit/) atıf koşullarını uygula. Konum iznini yalnızca “Konumumu kullan” seçilirse iste. |
| [ ] Saatler | İkinci şehir, saat farkı ve tarih | Saat dilini elle seçtir. Konum gerekmez. |
| [ ] Metin parçaları | Kullanıcının kaydettiği metni ara ve kopyala | Panoyu arka planda tarama. İlk sürümde bulut eşitlemesi kapalı kalsın. |
| [ ] Renk seçici | NSColorSampler ile renk al, HEX ve RGB kopyala | Kullanıcı başlatsın. İptalde önceki değer korunsun. |
| [ ] Ekran görüntüsü | [ScreenCaptureKit](https://developer.apple.com/documentation/screencapturekit) üzerinden seçili içerik | Açık kullanıcı eylemi, görünür durum, iptal ve izin reddi akışı gerekir. |
| [ ] Yapay zekâ | Kullanıcının seçtiği metni özetle | İlk tercih cihaz içinde işlem. Harici hizmete kişisel veri aktarılacaksa alıcıyı ve kapsamı açıkla, aktarım öncesi açık izin al. |
| [ ] Sahneler | Kısayol grubunu aç ve panel düzenini değiştir | Diğer uygulamaların pencerelerini zorla yönetme. Kullanıcının açık belgelerini kapatma. |

## 6 · Yayın öncesi kabul testi

- [ ] İlk kurulumda boş kısayollar, önceden doldurulmamış görevler, otomatik dil ve kapalı otomatik başlatma.
- [ ] Çentikli MacBook, çentiksiz masaüstü Mac, harici ekran, ölçekleme değişikliği ve uyku dönüşü.
- [ ] Siyah, beyaz ve cam temalarda aydınlık ve karanlık masaüstü. Dar panel ve geniş panelde kesilmeyen metin.
- [ ] Türkçe, İngilizce, uzun Rusça başlıklar, Arapça ve Urduca yerleşimi. Saat ve sayı biçimleri.
- [ ] Kullanıcı her izni reddettiğinde panel açılıyor, kapanıyor ve izin gerektirmeyen işlevler çalışıyor.
- [ ] Finder sürüklemesi iptal edildiğinde önceki sayfa geri geliyor. Bırakıldığında raf açık kalıyor.
- [ ] App Store paketine kişisel ekran görüntüsü, test verisi, anahtar veya geliştirme yolunun girmediği doğrulanıyor.
- [ ] Kaynak kodu açık yayımlanacaksa lisans seçimi ve üçüncü taraf hakları ayrıca kontrol ediliyor. Bu, mağaza başvurusundan ayrı bir karardır.

**Önerilen sıra** Önce Sandbox deneyi, ardından çalışacağı doğrulanan modüllerle genişletilmiş tasarım, sonra gizlilik ve mağaza paketi. Ek izin isteyen modülleri ilk sürümün ön koşulu yapma.
