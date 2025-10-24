// استيراد المكتبات المطلوبة
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../views/initial_screen.dart';
import '../views/onboarding_screen.dart';
import '../services/notification_service.dart';
import '../services/monitoring_service.dart';

// الكلاس الرئيسي للتطبيق - StatefulWidget
// StatefulWidget يعني أن هذا الـ widget يمكن أن يتغير حالته (state)
class App extends StatefulWidget {
  const App({super.key});

  // دالة إنشاء الحالة (State) للـ widget
  // كل StatefulWidget يحتاج إلى State class لإدارة حالته
  @override
  State<App> createState() => _AppState();
}

// كلاس إدارة حالة التطبيق
// هذا الكلاس يدير الحالة الداخلية للتطبيق
class _AppState extends State<App> {
  // دالة تهيئة الحالة - يتم استدعاؤها مرة واحدة عند إنشاء الـ widget
  @override
  void initState() {
    super.initState();
    // تهيئة الخدمات عند بدء التطبيق
    _initializeServices();
  }

  // دالة تهيئة الخدمات - async تعني أنها تعمل بشكل غير متزامن
  Future<void> _initializeServices() async {
    try {
      debugPrint('App: Initializing services...');
      
      // طلب إذن الإشعارات لأندرويد 13 وما فوق
      await _requestNotificationPermission();
      
      // تهيئة خدمة الإشعارات
      await NotificationService.initialize();
      
      // بدء خدمة المراقبة
      MonitoringService.startMonitoring();
      
      debugPrint('App: Services initialized successfully');
    } catch (e) {
      debugPrint('App: Error initializing services: $e');
    }
  }
  
  // دالة طلب إذن الإشعارات
  Future<void> _requestNotificationPermission() async {
    try {
      debugPrint('App: Requesting notification permission...');
      
      // التحقق من حالة إذن الإشعارات
      final status = await Permission.notification.status;
      
      if (status.isGranted) {
        debugPrint('App: Notification permission already granted');
        return;
      }
      
      // طلب إذن الإشعارات من المستخدم
      final result = await Permission.notification.request();
      
      if (result.isGranted) {
        debugPrint('App: Notification permission granted');
      } else {
        debugPrint('App: Notification permission denied: $result');
      }
    } catch (e) {
      debugPrint('App: Error requesting notification permission: $e');
    }
  }

  // دالة التنظيف - يتم استدعاؤها عند تدمير الـ widget
  @override
  void dispose() {
    // إيقاف خدمة المراقبة عند إغلاق التطبيق
    MonitoringService.stopMonitoring();
    super.dispose();
  }

  // دالة بناء واجهة المستخدم - أهم دالة في Flutter
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AuraGuard', // عنوان التطبيق
      debugShowCheckedModeBanner: false, // إخفاء شريط التطوير
      theme: ThemeData(
        // إعدادات المظهر العام للتطبيق
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00A651), // اللون الأساسي الأخضر
          brightness: Brightness.light, // الوضع المضيء
        ),
        useMaterial3: true, // استخدام Material Design 3
        textTheme: GoogleFonts.cairoTextTheme(), // خط القاهرة العربي
      ),
      home: const InitialScreen(), // الشاشة الرئيسية
      routes: {
        // تعريف مسارات التنقل في التطبيق
        '/onboarding': (context) => const OnboardingScreen(), // شاشة التعريف
      },
    );
  }
}
