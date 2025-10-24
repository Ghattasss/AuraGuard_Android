// استيراد المكتبات المطلوبة
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import '../services/storage_service.dart'; // خدمة التخزين
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import 'splash_screen.dart'; // شاشة البداية

// شاشة البداية - تحدد الشاشة الأولى التي يجب عرضها
class InitialScreen extends StatefulWidget {
  const InitialScreen({super.key});

  @override
  State<InitialScreen> createState() => _InitialScreenState();
}

// كلاس إدارة حالة شاشة البداية
class _InitialScreenState extends State<InitialScreen> {
  bool _isLoading = true; // حالة التحميل
  List<AppPermissions>? _savedResults; // النتائج المحفوظة

  // دالة تهيئة الحالة - يتم استدعاؤها مرة واحدة عند إنشاء الـ widget
  @override
  void initState() {
    super.initState();
    _checkForSavedData(); // التحقق من البيانات المحفوظة
  }

  // دالة التحقق من وجود بيانات محفوظة
  Future<void> _checkForSavedData() async {
    try {
      debugPrint('InitialScreen: Starting to check for saved data');
      // التحقق من وجود بيانات فحص محفوظة
      final hasData = await StorageService.hasScanData();
      debugPrint('InitialScreen: Has data result: $hasData');
      
      if (hasData) {
        debugPrint('InitialScreen: Data exists, loading results');
        final results = await StorageService.loadScanResults();
        debugPrint('InitialScreen: Loaded results: ${results?.length ?? 0} items');
        
        // Check if saved data includes system apps using the storage service method
        final hasSystemApps = await StorageService.hasSystemAppsInData();
        debugPrint('InitialScreen: Saved data has system apps: $hasSystemApps');
        
        if (results != null && results.isNotEmpty && hasSystemApps) {
          debugPrint('InitialScreen: Setting saved results with system apps and stopping loading');
          setState(() {
            _savedResults = results;
            _isLoading = false;
          });
          return;
        } else {
          debugPrint('InitialScreen: Results are null, empty, or missing system apps - clearing old data and performing fresh scan');
          // Clear old data that doesn't include system apps
          await StorageService.clearScanData();
        }
      } else {
        debugPrint('InitialScreen: No saved data found');
      }
      
      // No saved data or missing system apps, show splash screen for fresh scan
      debugPrint('InitialScreen: No valid saved data, showing splash screen for fresh scan');
      setState(() {
        _isLoading = false;
      });
    } catch (e, stackTrace) {
      debugPrint('InitialScreen: Error checking saved data: $e');
      debugPrint('InitialScreen: Stack trace: $stackTrace');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // دالة بناء واجهة المستخدم الرئيسية
  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      // عرض شاشة التحميل أثناء التحقق من البيانات
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient( // تدرج لوني للخلفية
              colors: [Colors.white, Color(0xFFE8F5E9)], // من الأبيض إلى الأخضر الفاتح
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center, // توسيط المحتوى
              children: [
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00A651)), // مؤشر التحميل الأخضر
                ),
                const SizedBox(height: 20), // مسافة بين المؤشر والنص
                Text(
                  'جاري التحميل...', // نص التحميل
                  style: GoogleFonts.cairo(
                    fontSize: 16,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // عرض شاشة البداية أولاً، ثم التنقل حسب البيانات
    return SplashScreenWithData(savedResults: _savedResults);
  }
}
