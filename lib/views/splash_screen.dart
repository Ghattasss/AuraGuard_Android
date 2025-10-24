// استيراد المكتبات المطلوبة
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import 'dart:async'; // للتعامل مع العمليات غير المتزامنة والموقتات
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import 'results_screen.dart'; // شاشة النتائج

// شاشة البداية المتحركة - تعرض شعار التطبيق مع تأثيرات بصرية
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

// كلاس إدارة حالة شاشة البداية المتحركة
class _SplashScreenState extends State<SplashScreen>
    with TickerProviderStateMixin {
  late AnimationController _logoController; // متحكم حركة الشعار
  late AnimationController _textController; // متحكم حركة النص
  late Animation<double> _logoFadeAnimation; // حركة اختفاء الشعار
  late Animation<double> _logoScaleAnimation; // حركة تكبير الشعار
  late Animation<double> _textFadeAnimation; // حركة اختفاء النص
  late Animation<Offset> _textSlideAnimation; // حركة انزلاق النص
  
  // متغيرات تأثير الكتابة الآلية
  String _displayText = ''; // النص المعروض حالياً
  final String _fullText = 'AuraGuard'; // النص الكامل
  int _currentIndex = 0; // الفهرس الحالي
  Timer? _typewriterTimer; // مؤقت تأثير الكتابة

  // دالة تهيئة الحالة
  @override
  void initState() {
    super.initState();
    
    // تهيئة متحكمات الحركة
    _logoController = AnimationController(
      duration: const Duration(milliseconds: 1500), // مدة حركة الشعار
      vsync: this,
    );
    
    _textController = AnimationController(
      duration: const Duration(milliseconds: 1000), // مدة حركة النص
      vsync: this,
    );

    // حركات الشعار
    _logoFadeAnimation = Tween<double>(
      begin: 0.0, // شفاف
      end: 1.0, // مرئي
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.easeInOut, // منحنى حركة سلس
    ));

    _logoScaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _logoController,
      curve: Curves.elasticOut,
    ));

    // حركات النص
    _textFadeAnimation = Tween<double>(
      begin: 0.0, // شفاف
      end: 1.0, // مرئي
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeInOut, // منحنى حركة سلس
    ));

    _textSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.3), // بداية من الأسفل
      end: Offset.zero, // نهاية في المركز
    ).animate(CurvedAnimation(
      parent: _textController,
      curve: Curves.easeOutCubic, // منحنى حركة سلس
    ));

    // بدء الحركات
    _startAnimations();
    
    // الانتقال بعد 6 ثوانٍ
    Timer(const Duration(seconds: 6), () {
      _navigateToNextScreen();
    });
  }

  // دالة بدء الحركات
  void _startAnimations() {
    _logoController.forward(); // بدء حركة الشعار
    Future.delayed(const Duration(milliseconds: 500), () {
      _textController.forward(); // بدء حركة النص بعد 500 مللي ثانية
      _startTypewriterEffect(); // بدء تأثير الكتابة الآلية
    });
  }

  // دالة تأثير الكتابة الآلية
  void _startTypewriterEffect() {
    _typewriterTimer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (_currentIndex < _fullText.length) {
        setState(() {
          _displayText += _fullText[_currentIndex]; // إضافة الحرف التالي
          _currentIndex++; // زيادة الفهرس
        });
      } else {
        timer.cancel(); // إيقاف المؤقت عند انتهاء النص
      }
    });
  }

  // دالة الانتقال إلى الشاشة التالية
  void _navigateToNextScreen() {
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/onboarding'); // الانتقال إلى شاشة التعريف
    }
  }

  // دالة تنظيف الموارد
  @override
  void dispose() {
    _logoController.dispose(); // تحرير متحكم حركة الشعار
    _textController.dispose(); // تحرير متحكم حركة النص
    _typewriterTimer?.cancel(); // إلغاء مؤقت الكتابة الآلية
    super.dispose(); // استدعاء دالة التنظيف الأساسية
  }

  // دالة بناء واجهة المستخدم
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // حساب الأبعاد المتجاوبة
          final screenWidth = constraints.maxWidth; // عرض الشاشة
          final screenHeight = constraints.maxHeight; // ارتفاع الشاشة
          final isSmallScreen = screenHeight < 600; // شاشة صغيرة
          final isLargeScreen = screenHeight > 800; // شاشة كبيرة
          
          // حجم الشعار المتجاوب
          final logoSize = isSmallScreen 
              ? screenWidth * 0.525  // 52.5% من عرض الشاشة للشاشات الصغيرة
              : isLargeScreen 
                  ? screenWidth * 0.42  // 42% من عرض الشاشة للشاشات الكبيرة
                  : screenWidth * 0.48; // 48% من عرض الشاشة للشاشات المتوسطة
          
          // حجم الخط المتجاوب
          final fontSize = isSmallScreen 
              ? 24.0  // خط أصغر للشاشات الصغيرة
              : isLargeScreen 
                  ? 36.0  // خط أكبر للشاشات الكبيرة
                  : 32.0; // خط متوسط للشاشات المتوسطة
          
          // المسافات المتجاوبة
          final spacing = isSmallScreen ? 20.0 : 30.0;
          
          return Container(
            width: double.infinity, // عرض كامل
            height: double.infinity, // ارتفاع كامل
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE8F5E9), Color(0xFFFFFFFF)], // تدرج من الأخضر الفاتح إلى الأبيض
                begin: Alignment.topCenter, // بداية من الأعلى
                end: Alignment.bottomCenter, // نهاية في الأسفل
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0), // حشو جانبي
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center, // توسيط عمودي
                      crossAxisAlignment: CrossAxisAlignment.center, // توسيط أفقي
                      children: [
                        // الشعار مع الحركات
                        AnimatedBuilder(
                          animation: _logoController,
                          builder: (context, child) {
                            return FadeTransition(
                              opacity: _logoFadeAnimation, // حركة الاختفاء
                              child: ScaleTransition(
                                scale: _logoScaleAnimation, // حركة التكبير
                                child: Container(
                                  width: logoSize, // عرض الشعار
                                  height: logoSize, // ارتفاع الشعار
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20), // زوايا مدورة
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20), // قص الزوايا
                                    child: Image.asset(
                                      'assets/images/logowithouttext.ico', // مسار صورة الشعار
                                      fit: BoxFit.contain, // احتواء الصورة
                                      errorBuilder: (context, error, stackTrace) {
                                        // بديل في حالة عدم وجود الصورة
                                        return Container(
                                          decoration: BoxDecoration(
                                            color: Theme.of(context).primaryColor, // لون أساسي
                                            borderRadius: BorderRadius.circular(20), // زوايا مدورة
                                          ),
                                          child: Icon(
                                            Icons.security, // أيقونة الأمان
                                            size: logoSize * 0.3, // حجم الأيقونة
                                            color: Colors.white, // لون أبيض
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                        
                        SizedBox(height: spacing), // مسافة بين الشعار والنص
                        
                        // اسم التطبيق مع تأثير الكتابة الآلية
                        AnimatedBuilder(
                          animation: _textController,
                          builder: (context, child) {
                            return FadeTransition(
                              opacity: _textFadeAnimation, // حركة الاختفاء
                              child: SlideTransition(
                                position: _textSlideAnimation, // حركة الانزلاق
                                child: Text(
                                  _displayText, // النص المعروض
                                  textAlign: TextAlign.center, // توسيط النص
                                  style: GoogleFonts.cairo(
                                    fontSize: fontSize, // حجم الخط
                                    fontWeight: FontWeight.bold, // خط عريض
                                    color: Theme.of(context).primaryColor, // اللون الأساسي
                                    letterSpacing: 1.5, // تباعد الحروف
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

// شاشة البداية المتحركة مع البيانات المحفوظة
class SplashScreenWithData extends StatefulWidget {
  final List<AppPermissions>? savedResults; // النتائج المحفوظة
  const SplashScreenWithData({super.key, this.savedResults});

  @override
  State<SplashScreenWithData> createState() => _SplashScreenWithDataState();
}

// كلاس إدارة حالة شاشة البداية مع البيانات المحفوظة
class _SplashScreenWithDataState extends State<SplashScreenWithData>
    with TickerProviderStateMixin {
  late AnimationController _logoController; // متحكم حركة الشعار
  late AnimationController _textController; // متحكم حركة النص
  late Animation<double> _logoFadeAnimation; // حركة اختفاء الشعار
  late Animation<double> _logoScaleAnimation; // حركة تكبير الشعار
  late Animation<double> _textFadeAnimation; // حركة اختفاء النص
  late Animation<Offset> _textSlideAnimation; // حركة انزلاق النص

  final String _fullText = 'AuraGuard'; // النص الكامل
  String _displayText = ''; // النص المعروض حالياً
  int _currentIndex = 0; // الفهرس الحالي
  Timer? _typewriterTimer; // مؤقت تأثير الكتابة
  Timer? _navigationTimer; // مؤقت التنقل

  // دالة تهيئة الحالة
  @override
  void initState() {
    super.initState();

    _logoController = AnimationController(
      duration: const Duration(seconds: 2), // مدة حركة الشعار
      vsync: this,
    );
    _textController = AnimationController(
      duration: const Duration(milliseconds: 800), // مدة حركة النص
      vsync: this,
    );

    _logoFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeIn), // منحنى حركة سلس
    );
    _logoScaleAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(parent: _logoController, curve: Curves.easeOutBack), // منحنى حركة مرن
    );

    _textFadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeIn), // منحنى حركة سلس
    );
    _textSlideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(parent: _textController, curve: Curves.easeOutCubic), // منحنى حركة سلس
    );

    // بدء الحركات
    _startAnimations();

    // الانتقال بعد 6 ثوانٍ
    _navigationTimer = Timer(const Duration(seconds: 6), () {
      _navigateToNextScreen();
    });
  }

  // دالة بدء الحركات
  void _startAnimations() {
    _logoController.forward(); // بدء حركة الشعار
    Future.delayed(const Duration(milliseconds: 500), () {
      _textController.forward(); // بدء حركة النص بعد 500 مللي ثانية
      _startTypewriterEffect(); // بدء تأثير الكتابة الآلية
    });
  }

  // دالة تأثير الكتابة الآلية
  void _startTypewriterEffect() {
    _typewriterTimer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
      if (_currentIndex < _fullText.length) {
        setState(() {
          _displayText += _fullText[_currentIndex]; // إضافة الحرف التالي
          _currentIndex++; // زيادة الفهرس
        });
      } else {
        timer.cancel(); // إيقاف المؤقت عند انتهاء النص
      }
    });
  }

  // دالة الانتقال إلى الشاشة التالية
  void _navigateToNextScreen() {
    if (mounted) {
      if (widget.savedResults != null) {
        // الانتقال إلى شاشة النتائج مع البيانات المحفوظة
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ResultsScreen(results: widget.savedResults!),
          ),
        );
      } else {
        // الانتقال إلى شاشة التعريف
        Navigator.of(context).pushReplacementNamed('/onboarding');
      }
    }
  }

  // دالة تنظيف الموارد
  @override
  void dispose() {
    _logoController.dispose(); // تحرير متحكم حركة الشعار
    _textController.dispose(); // تحرير متحكم حركة النص
    _typewriterTimer?.cancel(); // إلغاء مؤقت الكتابة الآلية
    _navigationTimer?.cancel(); // إلغاء مؤقت التنقل
    super.dispose(); // استدعاء دالة التنظيف الأساسية
  }

  // دالة بناء واجهة المستخدم
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          // حساب الأبعاد المتجاوبة
          final screenWidth = constraints.maxWidth; // عرض الشاشة
          final screenHeight = constraints.maxHeight; // ارتفاع الشاشة
          final isSmallScreen = screenHeight < 600; // شاشة صغيرة
          final isLargeScreen = screenHeight > 800; // شاشة كبيرة

          // حجم الشعار المتجاوب
          final logoSize = isSmallScreen
              ? screenWidth * 0.525 // 52.5% من عرض الشاشة للشاشات الصغيرة
              : isLargeScreen
                  ? screenWidth * 0.42 // 42% من عرض الشاشة للشاشات الكبيرة
                  : screenWidth * 0.48; // 48% من عرض الشاشة للشاشات المتوسطة

          // حجم الخط المتجاوب
          final fontSize = isSmallScreen
              ? 24.0 // خط أصغر للشاشات الصغيرة
              : isLargeScreen
                  ? 36.0 // خط أكبر للشاشات الكبيرة
                  : 32.0; // خط متوسط للشاشات المتوسطة

          // المسافات المتجاوبة
          final spacing = isSmallScreen ? 20.0 : 30.0;

          return Container(
            width: double.infinity, // عرض كامل
            height: double.infinity, // ارتفاع كامل
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFFE8F5E9), Color(0xFFFFFFFF)], // تدرج من الأخضر الفاتح إلى الأبيض
                begin: Alignment.topCenter, // بداية من الأعلى
                end: Alignment.bottomCenter, // نهاية في الأسفل
              ),
            ),
            child: SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0), // حشو جانبي
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center, // توسيط عمودي
                      crossAxisAlignment: CrossAxisAlignment.center, // توسيط أفقي
                      children: [
                        // الشعار مع الحركات
                        AnimatedBuilder(
                          animation: _logoController,
                          builder: (context, child) {
                            return FadeTransition(
                              opacity: _logoFadeAnimation, // حركة الاختفاء
                              child: ScaleTransition(
                                scale: _logoScaleAnimation, // حركة التكبير
                                child: Container(
                                  width: logoSize, // عرض الشعار
                                  height: logoSize, // ارتفاع الشعار
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(20), // زوايا مدورة
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(20), // قص الزوايا
                                    child: Image.asset(
                                      'assets/images/logowithouttext.ico', // مسار صورة الشعار
                                      fit: BoxFit.contain, // احتواء الصورة
                                      errorBuilder: (context, error, stackTrace) {
                                        return Container(
                                          decoration: BoxDecoration(
                                            color: Theme.of(context).primaryColor, // لون أساسي
                                            borderRadius: BorderRadius.circular(20), // زوايا مدورة
                                          ),
                                          child: Icon(
                                            Icons.security, // أيقونة الأمان
                                            size: logoSize * 0.3, // حجم الأيقونة
                                            color: Colors.white, // لون أبيض
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),

                        SizedBox(height: spacing), // مسافة بين الشعار والنص

                        // اسم التطبيق مع تأثير الكتابة الآلية
                        AnimatedBuilder(
                          animation: _textController,
                          builder: (context, child) {
                            return FadeTransition(
                              opacity: _textFadeAnimation, // حركة الاختفاء
                              child: SlideTransition(
                                position: _textSlideAnimation, // حركة الانزلاق
                                child: Text(
                                  _displayText, // النص المعروض
                                  textAlign: TextAlign.center, // توسيط النص
                                  style: GoogleFonts.cairo(
                                    fontSize: fontSize, // حجم الخط
                                    fontWeight: FontWeight.bold, // خط عريض
                                    color: Theme.of(context).primaryColor, // اللون الأساسي
                                    letterSpacing: 1.5, // تباعد الحروف
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
