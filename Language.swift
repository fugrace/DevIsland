import Foundation

enum Language: Int, CaseIterable {
  case system, turkish, english, chinese, hindi, spanish, arabic, french, bengali, portuguese,
    indonesian, urdu, russian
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
      App / process|应用 / 进程|ऐप / प्रक्रिया|App / proceso|تطبيق / عملية|App / processus|অ্যাপ / প্রক্রিয়া|App / processo|App / proses|ایپ / عمل|Приложение / процесс
      Activity Monitor ↗|活动监视器 ↗|गतिविधि मॉनिटर ↗|Monitor de Actividad ↗|مراقب النشاط ↗|Moniteur d’activité ↗|অ্যাক্টিভিটি মনিটর ↗|Monitor de Atividade ↗|Monitor Aktivitas ↗|سرگرمی مانیٹر ↗|Мониторинг системы ↗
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
      Open|打开|खोलें|Abrir|فتح|Ouvrir|খুলুন|Abrir|Buka|کھولیں|Открыть
      Open in browser|在浏览器中打开|ब्राउज़र में खोलें|Abrir en el navegador|فتح في المتصفح|Ouvrir dans le navigateur|ব্রাউজারে খুলুন|Abrir no navegador|Buka di peramban|براؤزر میں کھولیں|Открыть в браузере
      Previous|上一首|पिछला|Anterior|السابق|Précédent|আগেরটি|Anterior|Sebelumnya|پچھلا|Предыдущий
      Next|下一首|अगला|Siguiente|التالي|Suivant|পরেরটি|Próximo|Berikutnya|اگلا|Следующий
      Playback controls require the desktop app.|播放控制需要桌面应用。|नियंत्रण के लिए डेस्कटॉप ऐप चाहिए।|Los controles requieren la app de escritorio.|يتطلب التحكم بالتشغيل تطبيق سطح المكتب.|Les commandes nécessitent l’app de bureau.|নিয়ন্ত্রণের জন্য ডেস্কটপ অ্যাপ প্রয়োজন।|Os controles exigem o app de desktop.|Kontrol memerlukan aplikasi desktop.|کنٹرول کے لیے ڈیسک ٹاپ ایپ درکار ہے۔|Для управления нужно настольное приложение.
      Check Automation permission and try again.|请检查自动化权限后重试。|ऑटोमेशन अनुमति जाँचकर फिर कोशिश करें।|Revisa el permiso de automatización y vuelve a intentar.|تحقق من إذن الأتمتة وحاول مجددًا.|Vérifiez l’autorisation d’automatisation et réessayez.|অটোমেশনের অনুমতি দেখে আবার চেষ্টা করুন।|Verifique a permissão de automação e tente novamente.|Periksa izin otomatisasi dan coba lagi.|آٹومیشن کی اجازت چیک کر کے دوبارہ کوشش کریں۔|Проверьте разрешение на автоматизацию и повторите попытку.
      Edit home|编辑主页|होम संपादित करें|Editar inicio|تعديل الرئيسية|Modifier l’accueil|হোম সম্পাদনা|Editar início|Edit beranda|ہوم میں ترمیم|Настроить главную
      Network|网络|नेटवर्क|Red|الشبكة|Réseau|নেটওয়ার্ক|Rede|Jaringan|نیٹ ورک|Сеть
      Line|折线|रेखा|Línea|خط|Courbe|রেখা|Linha|Garis|لکیر|Линия
      Bars|柱状|स्तंभ|Barras|أعمدة|Barres|স্তম্ভ|Barras|Batang|ستون|Столбцы
      Use the arrows to reorder cards. Changes are saved automatically.|用箭头调整卡片顺序。更改会自动保存。|तीरों से कार्ड का क्रम बदलें। बदलाव अपने आप सहेजे जाते हैं।|Usa las flechas para ordenar. Los cambios se guardan automáticamente.|رتّب البطاقات بالأسهم. تُحفظ التغييرات تلقائيًا.|Utilisez les flèches pour réorganiser les cartes. Enregistrement automatique.|তীর দিয়ে কার্ড সাজান। পরিবর্তন স্বয়ংক্রিয়ভাবে সংরক্ষিত হয়।|Use as setas para ordenar os cartões. As mudanças são salvas automaticamente.|Gunakan panah untuk mengatur kartu. Perubahan disimpan otomatis.|تیروں سے کارڈ ترتیب دیں۔ تبدیلیاں خود محفوظ ہوتی ہیں۔|Меняйте порядок стрелками. Изменения сохраняются автоматически.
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
       rounds done| 轮完成| सत्र पूरे| rondas completadas| جولات مكتملة| cycles terminés| পর্ব শেষ| ciclos concluídos| putaran selesai| دور مکمل| циклов завершено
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
      Shelf stays open · Close with the red button|文件架将保持打开，点红色按钮关闭|शेल्फ़ खुला रहेगा · लाल बटन से बंद करें|La bandeja sigue abierta · Ciérrala con el botón rojo|يبقى الرف مفتوحًا · أغلقه بالزر الأحمر|L’étagère reste ouverte · Fermez avec le bouton rouge|তাক খোলা থাকবে · লাল বোতামে বন্ধ করুন|A bandeja fica aberta · Feche com o botão vermelho|Rak tetap terbuka · Tutup dengan tombol merah|شیلف کھلا رہے گا · سرخ بٹن سے بند کریں|Полка останется открытой · Закройте красной кнопкой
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
