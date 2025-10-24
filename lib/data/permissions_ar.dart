// قاموس ترجمة الأذونات الخطيرة إلى العربية
// يحتوي على الأذونات التي تشكل خطراً على خصوصية المستخدم
const Map<String, String> dangerousPermissionTranslations = {
  // أذونات التقويم
  'READ_CALENDAR': 'قراءة التقويم',
  'WRITE_CALENDAR': 'تعديل التقويم أو إضافة أحداث جديدة',

  // أذونات الكاميرا
  'CAMERA': 'فتح الكاميرا والتقاط الصور أو الفيديو',

  // أذونات جهات الاتصال
  'READ_CONTACTS': 'قراءة جهات الاتصال',
  'WRITE_CONTACTS': 'تعديل أو حذف جهات الاتصال',
  'GET_ACCOUNTS': 'الوصول إلى حسابات المستخدم مثل Google',

  // أذونات الموقع
  'ACCESS_FINE_LOCATION': 'الوصول إلى موقعك الدقيق (GPS)',
  'ACCESS_COARSE_LOCATION': 'الوصول إلى موقعك التقريبي (الشبكة)',
  'ACCESS_BACKGROUND_LOCATION': 'الوصول إلى موقعك أثناء عدم استخدام التطبيق',

  // أذونات الميكروفون
  'RECORD_AUDIO': 'تسجيل الصوت عبر الميكروفون',

  // أذونات الهاتف
  'READ_PHONE_STATE': 'معرفة حالة الهاتف والمكالمات',
  'CALL_PHONE': 'إجراء مكالمات هاتفية مباشرة',
  'READ_CALL_LOG': 'قراءة سجل المكالمات',
  'WRITE_CALL_LOG': 'تعديل أو حذف سجل المكالمات',
  'ADD_VOICEMAIL': 'إضافة بريد صوتي جديد',
  'USE_SIP': 'استخدام المكالمات عبر الإنترنت (SIP)',
  'PROCESS_OUTGOING_CALLS': 'التحكم في المكالمات الصادرة',
  'ANSWER_PHONE_CALLS': 'الرد على المكالمات الهاتفية الواردة',

  // أذونات الحساسات
  'BODY_SENSORS': 'الوصول إلى بيانات الحساسات الجسدية (مثل الخطوات أو نبض القلب)',
  'BODY_SENSORS_BACKGROUND': 'الوصول إلى الحساسات الجسدية في الخلفية',

  // أذونات الرسائل النصية
  'SEND_SMS': 'إرسال رسائل نصية (SMS)',
  'RECEIVE_SMS': 'استقبال رسائل نصية (SMS)',
  'READ_SMS': 'قراءة الرسائل النصية الواردة',
  'RECEIVE_WAP_PUSH': 'استقبال إشعارات من الإنترنت (WAP)',
  'RECEIVE_MMS': 'استقبال رسائل وسائط (MMS)',

  // أذونات التخزين والوسائط
  'READ_EXTERNAL_STORAGE': 'قراءة الملفات من الذاكرة',
  'WRITE_EXTERNAL_STORAGE': 'تعديل أو حذف الملفات من الذاكرة',
  'MANAGE_EXTERNAL_STORAGE': 'التحكم الكامل في جميع ملفات الجهاز',
  'READ_MEDIA_AUDIO': 'الوصول إلى ملفات الصوت في الذاكرة',
  'READ_MEDIA_VIDEO': 'الوصول إلى مقاطع الفيديو في الذاكرة',
  'READ_MEDIA_IMAGES': 'الوصول إلى الصور في الذاكرة',

  // أذونات النظام الحساسة
  'SYSTEM_ALERT_WINDOW': 'عرض نوافذ فوق التطبيقات الأخرى',
  'REQUEST_INSTALL_PACKAGES': 'تثبيت تطبيقات من خارج المتجر',
  'PACKAGE_USAGE_STATS': 'معرفة استخدام التطبيقات والوقت المستغرق فيها',
  'FOREGROUND_SERVICE_CAMERA': 'تشغيل خدمة الكاميرا في الواجهة الأمامية',
  'READ_PHONE_NUMBERS': 'الوصول إلى رقم الهاتف الخاص بالمستخدم',
  'ACTIVITY_RECOGNITION': 'تتبع النشاط البدني (مثل المشي أو الجري)',
  'NEARBY_WIFI_DEVICES': 'الوصول إلى الأجهزة القريبة عبر الواي فاي المباشر',
  'BLUETOOTH_CONNECT': 'الاتصال بأجهزة البلوتوث',
  'BLUETOOTH_SCAN': 'فحص الأجهزة القريبة عبر البلوتوث',
  'BLUETOOTH_ADVERTISE': 'بث إشارات البلوتوث القريبة',
  'POST_NOTIFICATIONS': 'إرسال إشعارات إلى المستخدم',
  'USE_FULL_SCREEN_INTENT': 'عرض إشعارات على كامل الشاشة',
  'NEARBY_DEVICES': 'الاتصال بالأجهزة المجاورة (بلوتوث أو واي فاي مباشر)',
  'WRITE_SETTINGS': 'تعديل إعدادات النظام (خطير)',
};

// قاموس ترجمة الأذونات العادية إلى العربية
// يحتوي على الأذونات التي لا تشكل خطراً على الخصوصية
const Map<String, String> normalPermissionTranslations = {
  'ACCESS_NETWORK_STATE': 'معرفة حالة الاتصال بالإنترنت',
  'ACCESS_WIFI_STATE': 'معرفة حالة شبكة الواي فاي',
  'INTERNET': 'الوصول إلى الإنترنت',
  'BLUETOOTH': 'استخدام البلوتوث',
  'BLUETOOTH_ADMIN': 'إدارة إعدادات البلوتوث',
  'VIBRATE': 'التحكم في الاهتزاز',
  'WAKE_LOCK': 'منع الجهاز من الدخول في وضع السكون',
  'RECEIVE_BOOT_COMPLETED': 'تشغيل التطبيق تلقائيًا بعد إعادة التشغيل',
  'FOREGROUND_SERVICE': 'تشغيل الخدمة في الواجهة الأمامية',
  'SET_WALLPAPER': 'تغيير خلفية الشاشة',
  'SET_ALARM': 'إعداد منبهات أو تذكيرات',
  'CHANGE_NETWORK_STATE': 'تغيير إعدادات الشبكة',
  'ACCESS_NOTIFICATION_POLICY': 'التحكم في إشعارات الجهاز',
  'REQUEST_IGNORE_BATTERY_OPTIMIZATIONS': 'تجاوز قيود توفير البطارية',
  'NFC': 'استخدام تقنية الاتصال قريب المدى (NFC)',
  'INSTALL_SHORTCUT': 'إضافة اختصارات إلى الشاشة الرئيسية',
  'UNINSTALL_SHORTCUT': 'إزالة اختصارات من الشاشة الرئيسية',
  'USE_BIOMETRIC': 'استخدام بصمة الإصبع أو الوجه لتسجيل الدخول',
  'SCHEDULE_EXACT_ALARM': 'جدولة منبهات دقيقة في الوقت',
  'QUERY_ALL_PACKAGES': 'معرفة جميع التطبيقات المثبتة على الجهاز (للتوافق فقط)',
  'ACCESS_MEDIA_LOCATION': 'الوصول إلى بيانات الموقع في الصور والفيديوهات',
  'EXPAND_STATUS_BAR': 'فتح أو إغلاق شريط الإشعارات',
  'CHANGE_WIFI_STATE': 'تشغيل أو إيقاف الواي فاي',
  'READ_SYNC_SETTINGS': 'قراءة إعدادات المزامنة',
  'WRITE_SYNC_SETTINGS': 'تعديل إعدادات المزامنة',
  'USE_FINGERPRINT': 'استخدام بصمة الإصبع للمصادقة',
  'BIND_NOTIFICATION_LISTENER_SERVICE': 'التحكم في الإشعارات المرسلة من التطبيقات الأخرى',
  'NEARBY_DEVICES': 'الاتصال بالأجهزة المجاورة',
};

// دالة للحصول على اسم الإذن باللغة العربية
String getPermissionNameAr(String permission) {
  // استخراج اسم الإذن من النص الكامل
  final key = permission.toUpperCase().split('.').last;
  // البحث في الأذونات الخطيرة أولاً، ثم العادية، وإلا أرجع الاسم الأصلي
  return dangerousPermissionTranslations[key] ?? normalPermissionTranslations[key] ?? key;
}
