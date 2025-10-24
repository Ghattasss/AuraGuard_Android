// استيراد المكتبات المطلوبة
import 'dart:async'; // للتعامل مع العمليات غير المتزامنة والموقتات
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import '../controllers/scan_service.dart'; // ماسح الأذونات
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import '../services/storage_service.dart'; // خدمة التخزين
import 'results_screen.dart'; // شاشة النتائج

// شاشة التحميل - تعرض تقدم عملية فحص التطبيقات
class LoadingScreen extends StatefulWidget {
  final bool includeSystemApps; // هل يتم تضمين تطبيقات النظام
  const LoadingScreen({super.key, required this.includeSystemApps});

  @override
  State<LoadingScreen> createState() => _LoadingScreenState();
}

// كلاس إدارة حالة شاشة التحميل
class _LoadingScreenState extends State<LoadingScreen> with TickerProviderStateMixin {
  double _progress = 0.0; // مستوى التقدم (0.0 إلى 1.0)
  String _stage = 'فحص تطبيقات النظام...'; // المرحلة الحالية
  late final AnimationController _bgController; // متحكم حركة الخلفية
  Timer? _progressTimer; // مؤقت تحديث التقدم

  // دالة تهيئة الحالة
  @override
  void initState() {
    super.initState();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4), // مدة حركة الخلفية
    )..repeat(reverse: true); // تكرار الحركة مع عكس الاتجاه
    _startScan(); // بدء عملية الفحص
  }

  // دالة بدء عملية الفحص
  Future<void> _startScan() async {
    // تقدم وهمي متدرج أثناء الفحص غير المتزامن
    _progressTimer = Timer.periodic(const Duration(milliseconds: 300), (t) {
      if (!mounted) return; // التحقق من أن الـ widget لا يزال موجوداً
      setState(() {
        _progress = (_progress + 0.03).clamp(0, 0.95); // زيادة التقدم تدريجياً
        if (_progress > 0.4) _stage = 'التحقق من أذونات الكاميرا...'; // تغيير المرحلة
        if (_progress > 0.7) _stage = 'تحليل التطبيقات المثبتة...'; // تغيير المرحلة
      });
    });

    // فحص التطبيقات المثبتة
    final List<AppPermissions> results = await PermissionScanner.scanInstalledApps(includeSystemApps: widget.includeSystemApps);

    if (!mounted) return;
    setState(() {
      _progress = 1.0;
      _stage = 'حفظ النتائج...';
    });

    // Save scan results to local storage
    try {
      debugPrint('LoadingScreen: Starting to save scan results');
      await StorageService.saveScanResults(results);
      debugPrint('LoadingScreen: Successfully saved scan results');
    } catch (e, stackTrace) {
      debugPrint('LoadingScreen: Error saving scan results: $e');
      debugPrint('LoadingScreen: Stack trace: $stackTrace');
    }

    await Future.delayed(const Duration(milliseconds: 600));

    if (!mounted) return;
    _progressTimer?.cancel();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => ResultsScreen(results: results)),
    );
  }

  // دالة بناء واجهة المستخدم الرئيسية
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient( // تدرج لوني للخلفية
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE8F5E9)], // من الأبيض إلى الأخضر الفاتح
          ),
        ),
        child: Directionality(
          textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
          child: SafeArea(
          child: Stack(
            children: [
              // أيقونات متحركة خفيفة في الخلفية
              AnimatedBuilder(
                animation: _bgController, // متحكم الحركة
                builder: (context, _) {
                  final t = _bgController.value; // قيمة الحركة
                  return IgnorePointer(
                    ignoring: true, // تجاهل النقرات
                    child: Stack(
                      children: [
                        Positioned(
                          left: 24 + 6 * (t - 0.5), // حركة أفقية للأيقونة الأولى
                          top: 140 + 8 * (t - 0.5), // حركة عمودية للأيقونة الأولى
                          child: Icon(Icons.shield_outlined, color: Colors.black12, size: 22), // أيقونة الدرع
                        ),
                        Positioned(
                          right: 36 + 6 * (0.5 - t), // حركة أفقية للأيقونة الثانية
                          top: 80 + 10 * (t - 0.5), // حركة عمودية للأيقونة الثانية
                          child: Icon(Icons.smartphone, color: Colors.black12, size: 20), // أيقونة الهاتف
                        ),
                      ],
                    ),
                  );
                },
              ),

              // رأس الصفحة + المحتوى المركزي + زر القاع
              Column(
                crossAxisAlignment: CrossAxisAlignment.center, // توسيط المحتوى
                children: [
                  const SizedBox(height: 16), // مسافة علوية
                  // صف الرأس الصغير
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center, // توسيط الصف
                    children: [
                      const Icon(Icons.lock_outline, size: 18, color: Colors.black38), // أيقونة القفل
                      const SizedBox(width: 6), // مسافة صغيرة
                      Text('جاري فحص تطبيقاتك...', // نص الفحص
                          style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w700)),
                    ],
                  ),
                  // كتلة المحتوى المركزي
                  Expanded(
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min, // أصغر حجم ممكن
                        children: [
                          const SizedBox(height: 10), // مسافة صغيرة
                          Text(
                            _stage, // المرحلة الحالية
                            style: GoogleFonts.cairo(fontSize: 14, color: Colors.black45),
                            textAlign: TextAlign.center, // توسيط النص
                          ),
                          const SizedBox(height: 18), // مسافة متوسطة
                          Stack( // تراكب العناصر
                            alignment: Alignment.center, // توسيط التراكب
                            children: [
                              SizedBox(
                                width: 128,
                                height: 128,
                                child: CircularProgressIndicator(
                                  value: _progress, // قيمة التقدم
                                  strokeWidth: 10, // سمك الخط
                                  color: const Color(0xFF00A651), // لون التقدم الأخضر
                                  backgroundColor: const Color(0xFFE6E7EB), // لون الخلفية الرمادي
                                ),
                              ),
                              Column( // محتوى داخل دائرة التقدم
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.security, color: Color(0xFF00A651), size: 34), // أيقونة الأمان
                                  const SizedBox(height: 4), // مسافة صغيرة
                                  Text('${(_progress * 100).toInt()}%', // نسبة التقدم
                                      style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 16), // مسافة متوسطة
                          Text('العملية تستغرق بضع ثوانٍ فقط.', // رسالة التوقيت
                              style: GoogleFonts.cairo(fontSize: 12, color: Colors.black38)),
                        ],
                      ),
                    ),
                  ),
                  // زر القاع
                  TextButton(
                    onPressed: () => Navigator.pop(context), // العودة للشاشة السابقة
                    child: Text('إيقاف الفحص', style: GoogleFonts.cairo(color: Colors.black54)), // نص الزر
                  ),
                  const SizedBox(height: 12), // مسافة سفلية
                ],
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  // دالة تنظيف الموارد عند إزالة الـ widget
  @override
  void dispose() {
    _progressTimer?.cancel(); // إلغاء المؤقت
    _bgController.dispose(); // تنظيف متحكم الحركة
    super.dispose(); // استدعاء دالة التنظيف الأساسية
  }
}
