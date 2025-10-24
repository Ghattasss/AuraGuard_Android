// استيراد المكتبات المطلوبة
import 'dart:convert'; // لتحويل البيانات إلى JSON والعكس
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:flutter_local_notifications/flutter_local_notifications.dart'; // للإشعارات المحلية
import 'package:shared_preferences/shared_preferences.dart'; // لحفظ البيانات محلياً
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import '../views/app_details_screen.dart'; // شاشة تفاصيل التطبيق
import 'storage_service.dart'; // خدمة التخزين

// خدمة الإشعارات - مسؤولة عن إرسال وإدارة الإشعارات المحلية
class NotificationService {
  // مثيل الإشعارات المحلية
  static final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  // مفاتيح التخزين
  static const String _notificationsKey = 'saved_notifications'; // مفتاح الإشعارات المحفوظة
  static const String _lastScanKey = 'last_scan_data_hash'; // مفتاح آخر فحص
  // مفتاح التنقل للانتقال بين الشاشات
  static GlobalKey<NavigatorState>? _navigatorKey;
  // دالة استدعاء عند تغيير عدد الإشعارات
  static Function()? _onNotificationCountChanged;
  
  // تعيين مفتاح التنقل للانتقال بين الشاشات
  static void setNavigatorKey(GlobalKey<NavigatorState> navigatorKey) {
    _navigatorKey = navigatorKey;
  }
  
  // تعيين دالة استدعاء عند تغيير عدد الإشعارات
  static void setNotificationCountCallback(Function() callback) {
    _onNotificationCountChanged = callback;
  }
  
  // مسح دالة الاستدعاء
  static void clearNotificationCountCallback() {
    _onNotificationCountChanged = null;
  }
  
  // إشعار أن العدد قد تغير
  static void _notifyCountChanged() {
    if (_onNotificationCountChanged != null) {
      _onNotificationCountChanged!();
    }
  }
  
  // تهيئة خدمة الإشعارات
  static Future<void> initialize() async {
    debugPrint('NotificationService: Initializing...');
    
    // إعدادات تهيئة الإشعارات لأندرويد
    const AndroidInitializationSettings initSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings = InitializationSettings(android: initSettingsAndroid);
    
    // تهيئة الإشعارات مع معالج النقر
    await _notifications.initialize(
      initSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );
    
    // إنشاء قناة الإشعارات لأندرويد
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      'privyguard_channel', // معرف القناة
      'AuraGuard Alerts', // اسم القناة
      description: 'Security alerts and app monitoring notifications', // وصف القناة
      importance: Importance.max, // أهمية عالية للإشعارات
    );
    
    // إنشاء القناة في النظام
    await _notifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
        
    debugPrint('NotificationService: Initialized successfully');
  }
  
  // معالج النقر على الإشعار
  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('NotificationService: Notification tapped with payload: ${response.payload}');
    
    // التحقق من وجود مفتاح التنقل
    if (_navigatorKey?.currentState == null) {
      debugPrint('NotificationService: Navigator key not set, cannot navigate');
      return;
    }
    
    final payload = response.payload; // البيانات المرسلة مع الإشعار
    if (payload == null) {
      debugPrint('NotificationService: No payload found');
      return;
    }
    
    try {
      // تحليل البيانات للحصول على معلومات التطبيق
      final parts = payload.split('|'); // تقسيم البيانات
      if (parts.length < 2) {
        debugPrint('NotificationService: Invalid payload format: $payload');
        return;
      }
      
      final packageName = parts[1]; // اسم حزمة التطبيق
      debugPrint('NotificationService: Navigating to app: $packageName');
      
      // الانتقال إلى تفاصيل التطبيق
      _navigateToAppDetails(packageName);
    } catch (e) {
      debugPrint('NotificationService: Error handling notification tap: $e');
    }
  }
  
  // الانتقال إلى شاشة تفاصيل التطبيق
  static void _navigateToAppDetails(String packageName) async {
    try {
      debugPrint('NotificationService: Loading stored results for navigation...');
      
      // تحميل نتائج الفحص المحفوظة للعثور على التطبيق
      final storedResults = await _loadStoredScanResults();
      if (storedResults == null) {
        debugPrint('NotificationService: No stored results found');
        return;
      }
      
      debugPrint('NotificationService: Found ${storedResults.length} stored apps');
      
      // البحث عن التطبيق بواسطة اسم الحزمة
      final app = storedResults.firstWhere(
        (app) => app.packageName == packageName,
        orElse: () => AppPermissions( // إنشاء تطبيق افتراضي إذا لم يتم العثور عليه
          appName: packageName,
          packageName: packageName,
          grantedPermissions: [],
          allGrantedPermissions: [],
          isSystemApp: false,
        ),
      );
      
      // التحقق من وجود التطبيق في النتائج المحفوظة
      if (app.appName == packageName && app.grantedPermissions.isEmpty) {
        debugPrint('NotificationService: App not found in stored results: $packageName');
        return;
      }
      
      debugPrint('NotificationService: Found app: ${app.appName} (${app.packageName})');
      
      // الانتقال إلى شاشة تفاصيل التطبيق
      _navigatorKey?.currentState?.push(
        MaterialPageRoute(
          builder: (context) => AppDetailsScreen(app: app),
        ),
      );
      
      debugPrint('NotificationService: Navigation completed');
    } catch (e) {
      debugPrint('NotificationService: Error navigating to app details: $e');
    }
  }
  
  // دالة مساعدة لتحميل نتائج الفحص المحفوظة
  static Future<List<AppPermissions>?> _loadStoredScanResults() async {
    try {
      return await StorageService.loadScanResults();
    } catch (e) {
      debugPrint('Error loading stored scan results: $e');
      return null;
    }
  }
  
  // دالة عرض الإشعار
  static Future<void> showNotification({
    required String title, // عنوان الإشعار
    required String body, // نص الإشعار
    String? payload, // البيانات الإضافية
  }) async {
    // إعدادات الإشعار لأندرويد
    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'privyguard_channel', // معرف القناة
      'AuraGuard Alerts', // اسم القناة
      importance: Importance.max, // أهمية عالية
      showWhen: true, // إظهار الوقت
      icon: '@mipmap/ic_launcher', // أيقونة الإشعار
      color: Color(0xFF00A651), // اللون الأخضر الأساسي للتطبيق
      largeIcon: DrawableResourceAndroidBitmap('@mipmap/ic_launcher'), // الأيقونة الكبيرة
    );
    
    const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);
    
    // عرض الإشعار
    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000, // معرف فريد للإشعار
      title,
      body,
      platformDetails,
      payload: payload,
    );
  }
  
  // دالة حفظ الإشعار في التخزين المحلي
  static Future<void> saveNotification(String title, String body, String? payload) async {
    try {
      final prefs = await SharedPreferences.getInstance(); // الحصول على مثيل SharedPreferences
      final List<String> existing = prefs.getStringList(_notificationsKey) ?? []; // الإشعارات الموجودة
      
      // إنشاء إدخال الإشعار مع الطابع الزمني والرسالة
      final notification = {
        'id': DateTime.now().millisecondsSinceEpoch, // معرف فريد للإشعار
        'timestamp': DateTime.now().toIso8601String(), // الطابع الزمني
        'title': title, // عنوان الإشعار
        'body': body, // نص الإشعار
        'payload': payload, // البيانات الإضافية
        'read': false, // حالة القراءة
      };
      
      // إضافة إلى بداية القائمة (الأحدث أولاً)
      existing.insert(0, jsonEncode(notification));
      
      // الاحتفاظ بآخر 100 إشعار فقط لمنع تضخم التخزين
      if (existing.length > 100) {
        existing.removeRange(100, existing.length);
      }
      
      await prefs.setStringList(_notificationsKey, existing); // حفظ القائمة المحدثة
      debugPrint('NotificationService: Saved notification to storage');
    } catch (e) {
      debugPrint('NotificationService: Error saving notification: $e');
    }
  }
  
  // تحميل جميع الإشعارات
  static Future<List<Map<String, dynamic>>> loadNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance(); // الحصول على مثيل SharedPreferences
      final List<String> rawNotifications = prefs.getStringList(_notificationsKey) ?? []; // الإشعارات الخام
      
      return rawNotifications.map((json) {
        try {
          return Map<String, dynamic>.from(jsonDecode(json)); // تحويل JSON إلى Map
        } catch (e) {
          debugPrint('Error parsing notification: $e');
          return <String, dynamic>{}; // إرجاع Map فارغ في حالة الخطأ
        }
      }).where((notification) => notification.isNotEmpty).toList(); // تصفية الإشعارات الفارغة
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      return []; // إرجاع قائمة فارغة في حالة الخطأ
    }
  }
  
  // مسح جميع الإشعارات
  static Future<void> clearAllNotifications() async {
    try {
      final prefs = await SharedPreferences.getInstance(); // الحصول على مثيل SharedPreferences
      await prefs.remove(_notificationsKey); // حذف مفتاح الإشعارات
      debugPrint('All notifications cleared');
    } catch (e) {
      debugPrint('Error clearing notifications: $e');
    }
  }
  
  // تعيين إشعار كمقروء
  static Future<void> markAsRead(int notificationId) async {
    try {
      final notifications = await loadNotifications(); // تحميل جميع الإشعارات
      final prefs = await SharedPreferences.getInstance(); // الحصول على مثيل SharedPreferences
      
      // تحديث الإشعار المحدد
      for (int i = 0; i < notifications.length; i++) {
        if (notifications[i]['id'] == notificationId) {
          notifications[i]['read'] = true; // تعيين كمقروء
          break;
        }
      }
      
      // حفظ التحديثات في التخزين
      final List<String> rawNotifications = notifications.map((n) => jsonEncode(n)).toList();
      await prefs.setStringList(_notificationsKey, rawNotifications);
      
      // إشعار أن العدد قد تغير
      _notifyCountChanged();
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }
  
  // تعيين جميع الإشعارات كمقروءة
  static Future<void> markAllAsRead() async {
    try {
      final notifications = await loadNotifications(); // تحميل جميع الإشعارات
      final prefs = await SharedPreferences.getInstance(); // الحصول على مثيل SharedPreferences
      
      // تحديث جميع الإشعارات كمقروءة
      for (int i = 0; i < notifications.length; i++) {
        notifications[i]['read'] = true; // تعيين كمقروء
      }
      
      // حفظ التحديثات في التخزين
      final List<String> rawNotifications = notifications.map((n) => jsonEncode(n)).toList();
      await prefs.setStringList(_notificationsKey, rawNotifications);
      
      // إشعار أن العدد قد تغير
      _notifyCountChanged();
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
    }
  }
  
  // الحصول على عدد الإشعارات غير المقروءة
  static Future<int> getUnreadCount() async {
    try {
      final notifications = await loadNotifications(); // تحميل جميع الإشعارات
      return notifications.where((n) => n['read'] == false).length; // عد الإشعارات غير المقروءة
    } catch (e) {
      debugPrint('Error getting unread count: $e');
      return 0; // إرجاع 0 في حالة الخطأ
    }
  }
  
  // حفظ تجزئة آخر فحص للمقارنة
  static Future<void> saveLastScanHash(String hash) async {
    try {
      final prefs = await SharedPreferences.getInstance(); // الحصول على مثيل SharedPreferences
      await prefs.setString(_lastScanKey, hash); // حفظ التجزئة
    } catch (e) {
      debugPrint('Error saving last scan hash: $e');
    }
  }
  
  // الحصول على تجزئة آخر فحص
  static Future<String?> getLastScanHash() async {
    try {
      final prefs = await SharedPreferences.getInstance(); // الحصول على مثيل SharedPreferences
      return prefs.getString(_lastScanKey); // استرجاع التجزئة
    } catch (e) {
      debugPrint('Error getting last scan hash: $e');
      return null; // إرجاع null في حالة الخطأ
    }
  }
  
  // التحقق من إرسال إشعار لهذا التغيير مسبقاً
  static Future<bool> wasNotificationSent(String changeType, String identifier) async {
    try {
      final notifications = await loadNotifications(); // تحميل جميع الإشعارات
      final recentTime = DateTime.now().subtract(const Duration(minutes: 10)); // نافذة 10 دقائق
      
      for (final notification in notifications) {
        final timestamp = DateTime.parse(notification['timestamp']); // الطابع الزمني
        final message = notification['message'] as String? ?? notification['body'] as String? ?? ''; // الرسالة
        final payload = notification['payload'] as String? ?? ''; // البيانات الإضافية
        
        // التحقق من أن هذا إشعار حديث لنفس التطبيق/التغيير
        if (timestamp.isAfter(recentTime)) {
          // فحص بالبيانات الإضافية (أكثر موثوقية)
          if (payload.contains(identifier)) {
            debugPrint('NotificationService: Found recent notification for $identifier');
            return true;
          }
          // احتياطي: فحص بمحتوى الرسالة
          if (message.contains(identifier) && message.contains(changeType)) {
            debugPrint('NotificationService: Found recent notification by message for $identifier');
            return true;
          }
        }
      }
      return false; // لم يتم العثور على إشعار حديث
    } catch (e) {
      debugPrint('Error checking if notification was sent: $e');
      return false; // إرجاع false في حالة الخطأ
    }
  }
}
