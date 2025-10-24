// استيراد المكتبات المطلوبة
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import 'loading_screen.dart'; // شاشة التحميل
import 'dart:math'; // للعمليات الرياضية

// شاشة التعريف بالتطبيق - تعرض ميزات التطبيق للمستخدم الجديد
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

// كلاس إدارة حالة شاشة التعريف بالتطبيق
class _OnboardingScreenState extends State<OnboardingScreen>
    with TickerProviderStateMixin {
  // ألوان التطبيق
  static const Color primaryGreen = Color(0xFF00A651); // الأخضر الأساسي
  static const Color lightGreen = Color(0xFFE8F5E9); // الأخضر الفاتح
  static const Color darkGrayText = Color(0xFF1F2937); // النص الرمادي الداكن
  static const Color grayText = Color(0xFF374151); // النص الرمادي
  static const Color cardBackground = Color(0xFFF9FAFB); // خلفية البطاقات
  static const Color cardBorder = Color(0xFFE5E7EB); // حدود البطاقات

  // متحكمات الحركة
  late AnimationController _folderController; // متحكم حركة مجلد الأذونات
  late AnimationController _mobileController; // متحكم حركة الهاتف
  late AnimationController _purpleController; // متحكم حركة الأيقونة البنفسجية
  late Animation<double> _folderAnimation; // حركة مجلد الأذونات
  late Animation<double> _mobileAnimation; // حركة الهاتف
  late Animation<double> _purpleAnimation; // حركة الأيقونة البنفسجية

  // حالة للتحكم في البطاقات المرئية، إظهارها بالتسلسل
  int visibleCards = 1;

  // دالة تهيئة الحالة
  @override
  void initState() {
    super.initState();

    // تهيئة متحكمات الحركة
    _folderController =
        AnimationController(duration: const Duration(seconds: 2), vsync: this);
    _mobileController =
        AnimationController(duration: const Duration(seconds: 2), vsync: this);
    _purpleController =
        AnimationController(duration: const Duration(seconds: 2), vsync: this);

    // تهيئة الحركات
    _folderAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _folderController, curve: Curves.easeInOut));
    _mobileAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _mobileController, curve: Curves.easeInOut));
    _purpleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(parent: _purpleController, curve: Curves.easeInOut));

    // بدء الحركات مع تأخير متدرج
    _folderController.forward();
    Future.delayed(const Duration(milliseconds: 500), () {
      _mobileController.forward();
    });
    Future.delayed(const Duration(milliseconds: 1000), () {
      _purpleController.forward();
    });
  }

  @override
  void dispose() {
    _folderController.dispose();
    _mobileController.dispose();
    _purpleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final List<Map<String, dynamic>> cards = [
      {
        'icon': Icons.visibility,
        'iconColor': primaryGreen,
        'title': 'اكتشف',
        'description': 'اعرف الأذونات الخفية لكل تطبيقاتك',
      },
      {
        'icon': Icons.settings,
        'iconColor': Colors.blue,
        'title': 'تحكم',
        'description': 'تساعدك على إدارة الأذونات الخطيرة بسهولة',
      },
      {
        'icon': Icons.lock,
        'iconColor': Colors.orange,
        'title': 'خصوصيتك أولاً',
        'description': 'كل التحليلات تتم على جهازك لحماية بياناتك',
      },
    ];

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, lightGreen],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                // Header + content scrollable
                Expanded(
                  child: SingleChildScrollView(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        // Removed Back button as requested
                        const SizedBox(height: 20), 

                        // Shield icon
                        Align(
                          alignment: Alignment.center,
                          child: Container(
                            width: 45,
                            height: 45,
                            decoration: BoxDecoration(
                              color: primaryGreen.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                              border: Border.all(color: primaryGreen, width: 2),
                            ),
                            child: const Icon(
                              Icons.security,
                              color: primaryGreen,
                              size: 22,
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Title
                        Center(
                          child: Text(
                            'أهلاً بك في حارس الخصوصية',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.cairo(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: darkGrayText,
                            ),
                          ),
                        ),
                        const SizedBox(height: 30),

                        // Illustration
                        Center(
                          child: SizedBox(
                            width: 300,
                            height: 260,
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 50,
                                  top: 20,
                                  child: Container(
                                    width: 200,
                                    height: 220,
                                    decoration: const BoxDecoration(
                                      color: primaryGreen,
                                      borderRadius: BorderRadius.only(
                                        topLeft: Radius.circular(100),
                                        topRight: Radius.circular(100),
                                        bottomLeft: Radius.circular(20),
                                        bottomRight: Radius.circular(20),
                                      ),
                                    ),
                                    child: Center(
                                      child: Container(
                                        width: 60,
                                        height: 60,
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.security,
                                          color: primaryGreen,
                                          size: 30,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                                _buildAnimatedIcon(
                                  animation: _folderAnimation,
                                  color: Colors.orange,
                                  icon: Icons.folder,
                                  left: 20,
                                  top: 60,
                                ),
                                _buildAnimatedIcon(
                                  animation: _mobileAnimation,
                                  color: Colors.blue,
                                  icon: Icons.phone_android,
                                  right: 20,
                                  top: 30,
                                ),
                                _buildAnimatedIcon(
                                  animation: _purpleAnimation,
                                  color: Colors.purple,
                                  icon: Icons.apps,
                                  right: 40,
                                  bottom: 20,
                                  isCircle: true,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Cards
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            for (int i = 0; i < visibleCards; i++) ...[
                              AnimatedOpacity(
                                opacity: 1,
                                duration: const Duration(milliseconds: 500),
                                child: _buildFeatureCard(
                                  icon: cards[i]['icon'],
                                  iconColor: cards[i]['iconColor'],
                                  title: cards[i]['title'],
                                  description: cards[i]['description'],
                                ),
                              ),
                              const SizedBox(height: 16),
                            ],
                          ],
                        ),
                        const SizedBox(height: 80),
                      ],
                    ),
                  ),
                ),

                // Fixed button section
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: SizedBox(
                    width: double.infinity,
                    height: 55,
                      child: ElevatedButton(
                      onPressed: () async {
                        if (visibleCards < cards.length) {
                          setState(() {
                            visibleCards++;
                          });
                          return;
                        }
                        final navigator = Navigator.of(context);
                        final include = await showDialog<bool>(
                          context: context,
                          builder: (ctx) {
                            return AlertDialog(
                              title: Text('تضمين تطبيقات النظام؟', style: GoogleFonts.cairo()),
                              content: Text('هل تريد تضمين تطبيقات النظام في الفحص؟', style: GoogleFonts.cairo(fontSize: 14)),
                              actionsPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              actions: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => Navigator.pop(ctx, true),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Theme.of(context).colorScheme.primary,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: Text('نعم', style: GoogleFonts.cairo()),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: ElevatedButton(
                                        onPressed: () => Navigator.pop(ctx, false),
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Theme.of(context).colorScheme.primary,
                                          foregroundColor: Colors.white,
                                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                        ),
                                        child: Text('لا', style: GoogleFonts.cairo()),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            );
                          },
                        );
                        final choice = include ?? false;
                        if (!mounted) return;
                        // Navigate to loading with selected filter
                        if (mounted) {
                          navigator.push(
                            MaterialPageRoute(builder: (_) => LoadingScreen(includeSystemApps: choice)),
                          );
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryGreen,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        elevation: 5,
                        shadowColor: primaryGreen.withValues(alpha: 0.4),
                      ),
                      child: Text(
                        visibleCards == cards.length
                            ? 'ابدأ المسح الآن'
                            : 'تابع',
                        style: GoogleFonts.cairo(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // دالة بناء أيقونة متحركة مع تأثيرات الحركة
  Widget _buildAnimatedIcon({
    required Animation<double> animation,
    required Color color,
    required IconData icon,
    double? left,
    double? right,
    double? top,
    double? bottom,
    bool isCircle = false,
  }) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return Positioned(
          left: left != null ? left + (animation.value * 10) : null, // حركة أفقية
          right: right != null ? right + (animation.value * 10) : null, // حركة أفقية
          top: top != null ? top + (sin(animation.value * 3.14) * 5) : null, // حركة عمودية مع موجة
          bottom:
              bottom != null ? bottom + (sin(animation.value * 3.14) * 5) : null, // حركة عمودية مع موجة
          child: Transform.scale(
            scale: 0.8 + (animation.value * 0.2), // تأثير التكبير التدريجي
            child: Container(
              width: isCircle ? 40 : 50, // عرض الحاوية
              height: isCircle ? 40 : 50, // ارتفاع الحاوية
            decoration: BoxDecoration(
              color: color, // لون الخلفية
                borderRadius:
                    isCircle ? null : BorderRadius.circular(12), // زوايا مدورة للمربع
                shape: isCircle ? BoxShape.circle : BoxShape.rectangle, // شكل دائري أو مربع
                boxShadow: [
                  BoxShadow(
                  color: color.withValues(alpha: 0.3), // ظل بلون الخلفية
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Icon(icon, color: Colors.white, size: isCircle ? 20 : 24), // الأيقونة البيضاء
            ),
          ),
        );
      },
    );
  }

  // دالة بناء بطاقة الميزة مع تخطيط RTL (النص العربي)
  Widget _buildFeatureCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12), // المسافات الداخلية
      decoration: BoxDecoration(
        color: cardBackground, // خلفية البطاقة
        borderRadius: BorderRadius.circular(12), // زوايا مدورة
        border: Border.all(color: cardBorder, width: 1), // حدود البطاقة
      ),
      // صف RTL: الأيقونة على اليمين، النص على اليسار
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
        children: [
          // حاوية الأيقونة (على اليمين)
          Container(
            width: 55,
            height: 55,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1), // خلفية شفافة بلون الأيقونة
              shape: BoxShape.circle, // شكل دائري
            ),
            child: Icon(icon, color: iconColor, size: 32), // الأيقونة
          ),
          const SizedBox(width: 16),
          // محتوى النص (على اليسار)
          Expanded(
            child: Column(
              // محاذاة المحتوى إلى اليمين للتنسيق العربي
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    title, // عنوان الميزة
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: darkGrayText,
                    ),
                    textAlign: TextAlign.right, // محاذاة النص إلى اليمين
                  ),
                ),
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    description, // وصف الميزة
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: grayText,
                      height: 1.4, // ارتفاع السطر
                    ),
                    textAlign: TextAlign.right, // محاذاة النص إلى اليمين
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
