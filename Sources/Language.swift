import Foundation

enum Language: Int, CaseIterable {
  case system = 0
  case turkish = 1
  case english = 2
  case chinese = 3
  case hindi = 4
  case spanish = 5
  case arabic = 6
  case french = 7
  case bengali = 8
  case portuguese = 9
  case indonesian = 10
  case urdu = 11
  case russian = 12
  static var locale: Locale { Locale(identifier: codes[resolved.rawValue]) }
  static let codes = ["", "tr", "en", "zh", "hi", "es", "ar", "fr", "bn", "pt", "id", "ur", "ru"]
  static func preference(_ defaults: UserDefaults) -> Self {
    guard let saved = defaults.object(forKey: "language") as? Int else { return .system }
    return Self(rawValue: saved) ?? .system
  }
  static var current: Self { preference(.standard) }
  static func detect(_ languages: [String]) -> Self {
    for language in languages {
      let code = language.lowercased().prefix(while: { $0 != "-" && $0 != "_" })
      if !code.isEmpty, let i = codes.firstIndex(of: String(code)), let lang = Self(rawValue: i) {
        return lang
      }
    }
    return .english
  }
  static var resolved: Self {
    let lang = current
    return lang == .system ? detect(Locale.preferredLanguages) : lang
  }
  static var rtl: Bool { resolved == .arabic || resolved == .urdu }
  var title: String {
    if self == .system {
      return L("Sistem", "System") + " · " + Self.detect(Locale.preferredLanguages).title
    }
    return [
      "", "Türkçe", "English", "简体中文", "हिन्दी", "Español", "العربية", "Français", "বাংলা", "Português",
      "Bahasa Indonesia", "اردو", "Русский",
    ][rawValue]
  }
  static let table = Dictionary(
    uniqueKeysWithValues: """
      Choose a player|选择播放器|प्लेयर चुनें|Elige un reproductor|اختر مشغلًا|Choisir un lecteur|প্লেয়ার বেছে নিন|Escolha um player|Pilih pemutar|پلیئر منتخب کریں|Выберите плеер
      Playing|正在播放|चल रहा है|En reproducción|قيد التشغيل|En lecture|চলছে|Reproduzindo|Diputar|چل رہا ہے|Воспроизведение
      Play|播放|चलाएँ|Reproducir|تشغيل|Lire|চালান|Reproduzir|Putar|چلائیں|Воспроизвести
      Volume|音量|आवाज़|Volumen|مستوى الصوت|Volume|ভলিউম|Volume|Volume|آواز|Громкость
      Mute|静音|आवाज़ बंद करें|Silenciar|كتم الصوت|Couper le son|শব্দ বন্ধ করুন|Silenciar|Bisukan|آواز بند کریں|Выключить звук
      Unmute|取消静音|आवाज़ चालू करें|Activar sonido|إلغاء كتم الصوت|Rétablir le son|শব্দ চালু করুন|Ativar som|Bunyikan|آواز آن کریں|Включить звук
      Shuffle|随机播放|फेरबदल|Aleatorio|تشغيل عشوائي|Lecture aléatoire|এলোমেলো চালান|Aleatório|Acak|بے ترتیب چلائیں|Перемешать
      Repeat|重复播放|दोहराएँ|Repetir|تكرار|Répéter|পুনরাবৃত্তি|Repetir|Ulangi|دہرائیں|Повторять
      Repeat one|单曲循环|एक गाना दोहराएँ|Repetir pista|تكرار المقطع|Répéter le morceau|একটি গান পুনরাবৃত্তি|Repetir faixa|Ulangi satu|ایک گانا دہرائیں|Повторять трек
      Back 15 seconds|后退 15 秒|15 सेकंड पीछे|Retroceder 15 segundos|رجوع 15 ثانية|Reculer de 15 secondes|১৫ সেকেন্ড পিছনে|Voltar 15 segundos|Mundur 15 detik|15 سیکنڈ پیچھے|На 15 секунд назад
      Forward 15 seconds|前进 15 秒|15 सेकंड आगे|Avanzar 15 segundos|تقديم 15 ثانية|Avancer de 15 secondes|১৫ সেকেন্ড সামনে|Avançar 15 segundos|Maju 15 detik|15 سیکنڈ آگے|На 15 секунд вперёд
      Playback position|播放位置|प्लेबैक स्थिति|Posición de reproducción|موضع التشغيل|Position de lecture|প্লেব্যাক অবস্থান|Posição da reprodução|Posisi pemutaran|پلے بیک کی پوزیشن|Позиция воспроизведения
      Duration|时长|अवधि|Duración|المدة|Durée|সময়কাল|Duração|Durasi|دورانیہ|Длительность
      Time remaining|剩余时间|शेष समय|Tiempo restante|الوقت المتبقي|Temps restant|বাকি সময়|Tempo restante|Sisa waktu|باقی وقت|Оставшееся время
      Player rejected this control.|播放器拒绝了该操作。|प्लेयर ने यह आदेश अस्वीकार किया।|El reproductor rechazó el comando.|رفض المشغل الأمر.|Le lecteur a refusé la commande.|প্লেয়ার এই নির্দেশ গ্রহণ করেনি।|O player recusou o comando.|Pemutar menolak perintah ini.|پلیئر نے حکم مسترد کر دیا۔|Плеер отклонил команду.
      percentage points|个百分点|प्रतिशत अंक|puntos porcentuales|نقطة مئوية|points de pourcentage|শতাংশ পয়েন্ট|pontos percentuais|poin persentase|فیصد پوائنٹس|процентных пункта
      ⌃⇧D unavailable|⌃⇧D 不可用|⌃⇧D उपलब्ध नहीं|⌃⇧D no disponible|⌃⇧D غير متاح|⌃⇧D indisponible|⌃⇧D উপলব্ধ নয়|⌃⇧D indisponível|⌃⇧D tidak tersedia|⌃⇧D دستیاب نہیں|⌃⇧D недоступно
      Suggested|推荐|सुझाए गए|Sugerencias|مقترحات|Suggestions|প্রস্তাবিত|Sugestões|Saran|تجاویز|Предложения
      Added %@|已添加 %@|%@ जोड़ा गया|Se añadió %@|تمت إضافة %@|%@ ajouté|%@ যোগ করা হয়েছে|%@ adicionado|%@ ditambahkan|%@ شامل ہوا|Добавлено %@
      Rounds completed|已完成轮数|पूरे सत्र|Rondas completadas|الجولات المكتملة|Cycles terminés|সম্পন্ন পর্ব|Ciclos concluídos|Putaran selesai|مکمل دور|Завершено циклов
      Close shelf|关闭文件架|शेल्फ़ बंद करें|Cerrar bandeja|إغلاق الرف|Fermer le tiroir|তাক বন্ধ করুন|Fechar bandeja|Tutup rak|شیلف بند کریں|Закрыть полку
      Open app|打开应用|ऐप खोलें|Abrir app|فتح التطبيق|Ouvrir l’app|অ্যাপ খুলুন|Abrir app|Buka aplikasi|ایپ کھولیں|Открыть
      Open in browser|在浏览器打开|ब्राउज़र में खोलें|Abrir en navegador|فتح في المتصفح|Ouvrir sur le Web|ব্রাউজারে খুলুন|Abrir no navegador|Buka di browser|براؤزر میں کھولیں|В браузере
      Player timed out.|播放器未响应。|प्लेयर ने जवाब नहीं दिया।|El reproductor no responde.|المشغل لا يستجيب.|Le lecteur ne répond pas.|প্লেয়ার সাড়া দেয়নি।|O player não respondeu.|Pemutar tidak merespons.|پلیئر نے جواب نہیں دیا۔|Плеер не отвечает.
      Player closed.|播放器已关闭。|प्लेयर बंद हो गया।|El reproductor se cerró.|أُغلق المشغل.|Lecteur fermé.|প্লেয়ার বন্ধ।|O player foi fechado.|Pemutar ditutup.|پلیئر بند ہے۔|Плеер закрыт.
      Nothing playing|未在播放|कुछ नहीं चल रहा|Sin reproducción|لا يتم تشغيل شيء|Aucune lecture|কিছু চলছে না|Nada em reprodução|Tidak ada pemutaran|کچھ نہیں چل رہا|Нет воспроизведения
      Data unavailable|暂无数据|डेटा उपलब्ध नहीं|Datos no disponibles|البيانات غير متاحة|Données indisponibles|তথ্য পাওয়া যায়নি|Dados indisponíveis|Data tidak tersedia|ڈیٹا دستیاب نہیں|Нет данных
      Connect to read track details and control playback.|连接后可查看曲目信息并控制播放。|ट्रैक देखने और प्लेबैक नियंत्रित करने के लिए कनेक्ट करें।|Conecta para ver la pista y controlar la reproducción.|اتصل لعرض تفاصيل المقطع والتحكم في التشغيل.|Connectez-vous pour lire les titres et piloter la lecture.|গানের তথ্য ও প্লেব্যাকের জন্য সংযোগ করুন।|Conecte para ver a faixa e controlar a reprodução.|Hubungkan untuk melihat lagu dan mengatur pemutaran.|ٹریک دیکھنے اور چلانے کے لیے جڑیں۔|Подключитесь для просмотра трека и управления музыкой.
      System|系统|सिस्टम|Sistema|النظام|Système|সিস্টেম|Sistema|Sistem|سسٹم|Система
      Processes|进程|प्रक्रियाएँ|Procesos|العمليات|Processus|প্রক্রিয়া|Processos|Proses|عملیات|Процессы
      Shortcuts|快捷方式|शॉर्टकट|Atajos|الاختصارات|Raccourcis|শর্টকাট|Atalhos|Pintasan|شارٹ کٹ|Ярлыки
      Tools|工具|उपकरण|Herramientas|الأدوات|Outils|সরঞ্জাম|Ferramentas|Alat|اوزار|Инструменты
      Top bar|顶部栏|शीर्ष पट्टी|Barra superior|الشريط العلوي|Barre supérieure|উপরের বার|Barra superior|Bilah atas|اوپری بار|Верхняя панель
      First indicator|第一项|पहला संकेतक|Primer indicador|المؤشر الأول|Premier indicateur|প্রথম সূচক|Primeiro indicador|Indikator pertama|پہلا اشارہ|Первый индикатор
      Second indicator|第二项|दूसरा संकेतक|Segundo indicador|المؤشر الثاني|Deuxième indicateur|দ্বিতীয় সূচক|Segundo indicador|Indikator kedua|دوسرا اشارہ|Второй индикатор
      Memory unit|内存单位|मेमोरी इकाई|Unidad de memoria|وحدة الذاكرة|Unité de mémoire|মেমরির একক|Unidade de memória|Satuan memori|میموری کی اکائی|Единица памяти
      Refresh interval|刷新间隔|अपडेट अंतराल|Intervalo de actualización|فاصل التحديث|Intervalle de mise à jour|আপডেটের বিরতি|Intervalo de atualização|Interval pembaruan|تازہ کاری کا وقفہ|Интервал обновления
      Show focus timer|显示专注计时器|फ़ोकस टाइमर दिखाएँ|Mostrar temporizador|عرض مؤقت التركيز|Afficher le minuteur|ফোকাস টাইমার দেখান|Mostrar temporizador|Tampilkan pewaktu fokus|فوکس ٹائمر دکھائیں|Показывать таймер
      Reset top bar|重置顶部栏|शीर्ष पट्टी रीसेट करें|Restablecer barra superior|إعادة ضبط الشريط|Réinitialiser la barre|বার রিসেট করুন|Redefinir barra superior|Atur ulang bilah|بار ری سیٹ کریں|Сбросить панель
      Off|关闭|बंद|Desactivado|إيقاف|Désactivé|বন্ধ|Desativado|Nonaktif|بند|Выкл.
      Download|下载|डाउनलोड|Descarga|تنزيل|Réception|ডাউনলোড|Download|Unduh|ڈاؤن لوڈ|Загрузка
      Upload|上传|अपलोड|Subida|رفع|Envoi|আপলোড|Envio|Unggah|اپ لوڈ|Отдача
      CPU|处理器|सीपीयू|CPU|المعالج|Processeur|সিপিইউ|CPU|CPU|پروسیسر|ЦП
      Memory|内存|मेमोरी|Memoria|الذاكرة|Mémoire|মেমরি|Memória|Memori|میموری|Память
      Free space|可用空间|खाली जगह|Espacio libre|مساحة حرة|Espace libre|খালি স্থান|Espaço livre|Ruang kosong|خالی جگہ|Свободно
      Swap|交换空间|स्वैप|Intercambio|التبديل|Échange|সোয়াপ|Troca|Swap|سواپ|Подкачка
      Pressure|内存压力|दबाव|Presión|الضغط|Pression|চাপ|Pressão|Tekanan|دباؤ|Нагрузка
      High|高|अधिक|Alta|مرتفع|Élevée|বেশি|Alta|Tinggi|زیادہ|Высокая
      Normal|正常|सामान्य|Normal|عادي|Normale|স্বাভাবিক|Normal|Normal|معمول|Норма
      Critical|严重|गंभीर|Crítica|حرج|Critique|সংকটজনক|Crítica|Kritis|سنگین|Критично
      Search apps or PID|搜索应用或 PID|ऐप या PID खोजें|Buscar app o PID|بحث بالتطبيق أو PID|Chercher app ou PID|অ্যাপ বা PID খুঁজুন|Buscar app ou PID|Cari app atau PID|ایپ یا PID تلاش کریں|Приложение или PID
      No results|无结果|कोई परिणाम नहीं|Sin resultados|لا نتائج|Aucun résultat|ফলাফল নেই|Sem resultados|Tidak ada hasil|کوئی نتیجہ نہیں|Нет результатов
      Activity Monitor|活动监视器|गतिविधि मॉनिटर|Monitor de Actividad|مراقب النشاط|Moniteur d’activité|অ্যাক্টিভিটি মনিটর|Monitor de Atividade|Monitor Aktivitas|سرگرمی مانیٹر|Мониторинг системы
      Settings|设置|सेटिंग्स|Ajustes|الإعدادات|Réglages|সেটিংস|Ajustes|Pengaturan|ترتیبات|Настройки
      Close|关闭|बंद करें|Cerrar|إغلاق|Fermer|বন্ধ করুন|Fechar|Tutup|بند کریں|Закрыть
      Language|语言|भाषा|Idioma|اللغة|Langue|ভাষা|Idioma|Bahasa|زبان|Язык
      Position|位置|स्थान|Posición|الموقع|Position|অবস্থান|Posição|Posisi|مقام|Положение
      Auto|自动|स्वतः|Automático|تلقائي|Auto|স্বয়ংক্রিয়|Automático|Otomatis|خودکار|Авто
      Left|左|बाएँ|Izquierda|يسار|Gauche|বাম|Esquerda|Kiri|بائیں|Слева
      Right|右|दाएँ|Derecha|يمين|Droite|ডান|Direita|Kanan|دائیں|Справа
      Center|居中|बीच में|Centro|وسط|Centre|মাঝে|Centro|Tengah|درمیان|По центру
      Allow left menu measurement…|允许测量左侧菜单…|बायाँ मेनू मापने दें…|Permitir medir el menú izquierdo…|السماح بقياس القائمة اليسرى…|Autoriser la mesure du menu gauche…|বাম মেনু মাপার অনুমতি দিন…|Permitir medir o menu esquerdo…|Izinkan pengukuran menu kiri…|بائیں مینو کی پیمائش کی اجازت دیں…|Разрешить измерение левого меню…
      Compact panel|紧凑面板|कॉम्पैक्ट पैनल|Panel compacto|لوحة مصغرة|Panneau compact|ছোট প্যানেল|Painel compacto|Panel ringkas|مختصر پینل|Компактная панель
      Media|媒体|मीडिया|Multimedia|الوسائط|Médias|মিডিয়া|Mídia|Media|میڈیا|Медиа
      Connect|连接|जोड़ें|Conectar|اتصال|Connecter|সংযোগ করুন|Conectar|Hubungkan|منسلک کریں|Подключить
      Disconnect|断开连接|डिस्कनेक्ट करें|Desconectar|قطع الاتصال|Déconnecter|বিচ্ছিন্ন করুন|Desconectar|Putuskan|منقطع کریں|Отключить
      Previous|上一首|पिछला|Anterior|السابق|Précédent|আগেরটি|Anterior|Sebelumnya|پچھلا|Предыдущий
      Next|下一首|अगला|Siguiente|التالي|Suivant|পরেরটি|Próximo|Berikutnya|اگلا|Следующий
      Check Automation permission and try again.|请检查自动化权限后重试。|ऑटोमेशन अनुमति जाँचकर फिर कोशिश करें।|Revisa el permiso de automatización y vuelve a intentar.|تحقق من إذن الأتمتة وحاول مجددًا.|Vérifiez l’autorisation d’automatisation et réessayez.|অটোমেশনের অনুমতি দেখে আবার চেষ্টা করুন।|Verifique a permissão de automação e tente novamente.|Periksa izin otomatisasi dan coba lagi.|آٹومیشن کی اجازت چیک کر کے دوبارہ کوشش کریں۔|Проверьте разрешение на автоматизацию и повторите попытку.
      Edit home|编辑主页|होम संपादित करें|Editar inicio|تعديل الرئيسية|Modifier l’accueil|হোম সম্পাদনা|Editar início|Edit beranda|ہوم میں ترمیم|Настроить главную
      Network|网络|नेटवर्क|Red|الشبكة|Réseau|নেটওয়ার্ক|Rede|Jaringan|نیٹ ورک|Сеть
      Line|折线|रेखा|Línea|خط|Courbe|রেখা|Linha|Garis|لکیر|Линия
      Bars|柱状|स्तंभ|Barras|أعمدة|Barres|স্তম্ভ|Barras|Batang|ستون|Столбцы
      Theme|主题|थीम|Tema|المظهر|Thème|থিম|Tema|Tema|تھیم|Тема
      Black|黑色|काला|Negro|أسود|Noir|কালো|Preto|Hitam|سیاہ|Чёрная
      Glass|玻璃|काँच|Cristal|زجاجي|Verre|কাচ|Vidro|Kaca|شیشہ|Стекло
      White|白色|सफ़ेद|Blanco|أبيض|Blanc|সাদা|Branco|Putih|سفید|Белая
      Modules|模块|मॉड्यूल|Módulos|الوحدات|Modules|মডিউল|Módulos|Modul|ماڈیول|Модули
      Open on hover|悬停时打开|कर्सर रखने पर खोलें|Abrir al pasar el cursor|فتح عند التمرير|Ouvrir au survol|কার্সর রাখলে খুলুন|Abrir ao passar o cursor|Buka saat disorot|کرسر رکھنے پر کھولیں|Открывать при наведении
      Launch at login|登录时启动|लॉगिन पर खोलें|Abrir al iniciar sesión|تشغيل عند الدخول|Ouvrir à la connexion|লগইনে চালু করুন|Abrir ao iniciar sessão|Buka saat masuk|لاگ ان پر کھولیں|Запускать при входе
      Quit DevIsland|退出 DevIsland|DevIsland बंद करें|Salir de DevIsland|إنهاء DevIsland|Quitter DevIsland|DevIsland বন্ধ করুন|Sair do DevIsland|Keluar dari DevIsland|DevIsland بند کریں|Выйти из DevIsland
      Back|返回|वापस|Volver|رجوع|Retour|ফিরুন|Voltar|Kembali|واپس|Назад
      Focus|专注|फ़ोकस|Enfoque|التركيز|Concentration|ফোকাস|Foco|Fokus|فوکس|Фокус
      File shelf|文件架|फ़ाइल शेल्फ़|Bandeja|رف الملفات|Étagère|ফাইল তাক|Bandeja|Rak berkas|فائل شیلف|Полка файлов
      Enable tools in Settings.|请在设置中启用工具|सेटिंग्स में उपकरण चालू करें|Activa herramientas en Ajustes|فعّل الأدوات في الإعدادات|Activez les outils dans Réglages|সেটিংসে সরঞ্জাম চালু করুন|Ative ferramentas em Ajustes|Aktifkan alat di Pengaturan|ترتیبات میں اوزار فعال کریں|Включите инструменты в настройках
      Timer & Pomodoro|计时器和番茄钟|टाइमर और पोमोडोरो|Temporizador y Pomodoro|مؤقت وبومودورو|Minuteur et Pomodoro|টাইমার ও পোমোডোরো|Temporizador e Pomodoro|Pewaktu dan Pomodoro|ٹائمر اور پومودورو|Таймер и Pomodoro
      Drag files here|将文件拖到此处|फ़ाइलें यहाँ खींचें|Arrastra archivos aquí|اسحب الملفات هنا|Glissez des fichiers ici|ফাইল এখানে টানুন|Arraste arquivos aqui|Seret berkas ke sini|فائلیں یہاں کھینچیں|Перетащите файлы сюда
      Break|休息|ब्रेक|Descanso|استراحة|Pause|বিরতি|Pausa|Istirahat|وقفہ|Перерыв
      Break time|休息时间|ब्रेक का समय|Hora de descansar|وقت الراحة|Temps de pause|বিরতির সময়|Hora da pausa|Waktu istirahat|وقفے کا وقت|Пора отдохнуть
      Focus time|专注时间|फ़ोकस का समय|Hora de concentrarse|وقت التركيز|Temps de concentration|ফোকাসের সময়|Hora de focar|Waktu fokus|فوکس کا وقت|Пора сосредоточиться
      Time is up|时间到|समय पूरा|Se acabó el tiempo|انتهى الوقت|Temps écoulé|সময় শেষ|Tempo esgotado|Waktu habis|وقت ختم|Время вышло
      min|分钟|मि.|min|د|min|মি|min|mnt|منٹ|мин
      Start|开始|शुरू|Iniciar|بدء|Démarrer|শুরু|Iniciar|Mulai|شروع|Старт
      Pause|暂停|रोकें|Pausar|إيقاف مؤقت|Pause|বিরতি|Pausar|Jeda|روکیں|Пауза
      Reset|重置|रीसेट|Reiniciar|إعادة ضبط|Réinitialiser|রিসেট|Redefinir|Atur ulang|ری سیٹ|Сброс
      Notifications disabled|通知已关闭|सूचनाएँ बंद हैं|Avisos desactivados|الإشعارات متوقفة|Notifications désactivées|বিজ্ঞপ্তি বন্ধ|Notificações desativadas|Notifikasi nonaktif|اطلاعات بند ہیں|Уведомления отключены
      Timer alerts on|计时提醒已开启|टाइमर अलर्ट चालू|Avisos activados|تنبيهات المؤقت مفعلة|Alertes activées|টাইমার সতর্কতা চালু|Alertas ativos|Peringatan aktif|ٹائمر الرٹس فعال|Оповещения включены
      Enable timer alerts|开启计时提醒|टाइमर अलर्ट चालू करें|Activar avisos del temporizador|تفعيل تنبيهات المؤقت|Activer les alertes du minuteur|টাইমার সতর্কতা চালু করুন|Ativar alertas do temporizador|Aktifkan peringatan pewaktu|ٹائمر الرٹس فعال کریں|Включить оповещения таймера
      Drop or choose files|拖放或选择文件|फ़ाइलें छोड़ें या चुनें|Suelta o elige archivos|أفلت الملفات أو اخترها|Déposez ou choisissez des fichiers|ফাইল ছাড়ুন বা বাছুন|Solte ou escolha arquivos|Lepas atau pilih berkas|فائلیں چھوڑیں یا چنیں|Перетащите или выберите файлы
      Show in Finder|在访达中显示|Finder में दिखाएँ|Mostrar en Finder|عرض في Finder|Afficher dans le Finder|Finder-এ দেখান|Mostrar no Finder|Tampilkan di Finder|Finder میں دکھائیں|Показать в Finder
      Remove from shelf|从文件架移除|शेल्फ़ से हटाएँ|Quitar de la bandeja|إزالة من الرف|Retirer de l’étagère|তাক থেকে সরান|Remover da bandeja|Hapus dari rak|شیلف سے ہٹائیں|Убрать с полки
      Add|添加|जोड़ें|Añadir|إضافة|Ajouter|যোগ করুন|Adicionar|Tambah|شامل کریں|Добавить
      Added|已添加|जोड़े गए|Añadidas|تمت الإضافة|Ajouts|যোগ হয়েছে|Adicionados|Ditambahkan|شامل ہوئیں|Добавлено
      Add app|添加应用|ऐप जोड़ें|Añadir app|إضافة تطبيق|Ajouter une app|অ্যাপ যোগ করুন|Adicionar app|Tambah app|ایپ شامل کریں|Добавить приложение
      Add your first app|添加第一个应用|पहला ऐप जोड़ें|Añade tu primera app|أضف أول تطبيق|Ajoutez votre première app|প্রথম অ্যাপ যোগ করুন|Adicione seu primeiro app|Tambahkan app pertama|پہلی ایپ شامل کریں|Добавьте первое приложение
      Choose one or more apps.|选择一个或多个应用|एक या अधिक ऐप चुनें|Elige una o más apps.|اختر تطبيقًا أو أكثر|Choisissez une ou plusieurs apps.|এক বা একাধিক অ্যাপ বাছুন|Escolha um ou mais apps.|Pilih satu atau beberapa app.|ایک یا زیادہ ایپس چنیں|Выберите одно или несколько приложений.
      No apps added|未添加应用|कोई ऐप नहीं जोड़ा|No se añadieron apps|لم تتم إضافة تطبيقات|Aucune app ajoutée|অ্যাপ যোগ হয়নি|Nenhum app adicionado|Tidak ada app ditambahkan|کوئی ایپ شامل نہیں ہوئی|Приложения не добавлены
      App not found|未找到应用|ऐप नहीं मिला|App no encontrada|التطبيق غير موجود|App introuvable|অ্যাপ পাওয়া যায়নি|App não encontrado|App tidak ditemukan|ایپ نہیں ملی|Приложение не найдено
      Could not launch app|无法打开应用|ऐप नहीं खुला|No se pudo abrir la app|تعذر فتح التطبيق|Ouverture impossible|অ্যাপ খোলা যায়নি|Não foi possível abrir o app|Gagal membuka app|ایپ نہیں کھلی|Не удалось открыть приложение
      Missing|未找到|नहीं मिला|No disponible|مفقود|Absent|অনুপস্থিত|Ausente|Hilang|غائب|Отсутствует
      Move earlier|前移|पहले ले जाएँ|Mover antes|تقديم|Avancer|আগে নিন|Mover para antes|Majukan|پہلے لے جائیں|Переместить раньше
      Move later|后移|बाद में ले जाएँ|Mover después|تأخير|Reculer|পরে নিন|Mover para depois|Mundurkan|بعد میں لے جائیں|Переместить позже
      Remove shortcut|移除快捷方式|शॉर्टकट हटाएँ|Quitar atajo|إزالة الاختصار|Retirer le raccourci|শর্টকাট সরান|Remover atalho|Hapus pintasan|شارٹ کٹ ہٹائیں|Убрать ярлык
      Edit|编辑|संपादित करें|Editar|تعديل|Modifier|সম্পাদনা|Editar|Edit|ترمیم|Изменить
      Expanded|已展开|विस्तृत|Expandido|موسّع|Développé|প্রসারিত|Expandido|Diperluas|پھیلا ہوا|Развёрнуто
      Collapsed|已折叠|संक्षिप्त|Contraído|مطوي|Réduit|সংকুচিত|Recolhido|Diciutkan|سمٹا ہوا|Свёрнуто
      processes|个进程|प्रक्रियाएँ|procesos|عمليات|processus|প্রক্রিয়া|processos|proses|عملیات|проц.
      Done|完成|हो गया|Listo|تم|Terminé|সম্পন্ন|Concluído|Selesai|مکمل|Готово
      """.split(separator: "\n").map { row -> (String, [String]) in
        let values = row.split(separator: "|").map(String.init)
        return (values[0], values)
      })
}
func L(_ tr: String, _ en: String) -> String {
  let lang = Language.resolved
  if lang == .turkish { return tr }
  if lang == .english { return en }
  return Language.table[en]?[lang.rawValue - 2] ?? en
}
