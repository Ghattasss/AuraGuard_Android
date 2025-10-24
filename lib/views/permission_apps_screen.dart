// استيراد المكتبات المطلوبة
import 'dart:typed_data'; // للتعامل مع البيانات الثنائية
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import 'app_details_screen.dart'; // شاشة تفاصيل التطبيق

// شاشة تطبيقات الأذونات - تعرض التطبيقات التي تستخدم إذن معين
class PermissionAppsScreen extends StatelessWidget {
  final String permissionName; // اسم الإذن
  final List<AppPermissions> apps; // قائمة التطبيقات

  const PermissionAppsScreen({
    super.key,
    required this.permissionName,
    required this.apps,
  });

  // دالة بناء واجهة المستخدم
  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: Colors.transparent, // خلفية شفافة
          elevation: 0, // بدون ظل
          foregroundColor: Colors.black87, // لون النص
          title: Text(
            'تطبيقات $permissionName', // عنوان الشاشة
            style: GoogleFonts.cairo(color: Colors.black87),
          ),
          centerTitle: true, // توسيط العنوان
        ),
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient( // تدرج لوني للخلفية
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.white, Color(0xFFE8F5E9)], // من الأبيض إلى الأخضر الفاتح
            ),
          ),
          child: apps.isEmpty
              ? Center( // إذا لم توجد تطبيقات
                  child: Text(
                    'لا توجد تطبيقات تستخدم $permissionName',
                    style: GoogleFonts.cairo(color: Colors.black45),
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.separated( // قائمة التطبيقات
                  padding: const EdgeInsets.all(16), // المسافات الداخلية
                  itemCount: apps.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final app = apps[index];
                    return _buildAppCard(context, app);
                  },
                ),
        ),
      ),
    );
  }

  // دالة بناء بطاقة التطبيق
  Widget _buildAppCard(BuildContext context, AppPermissions app) {
    return InkWell(
      onTap: () {
        // الانتقال إلى شاشة تفاصيل التطبيق عند النقر
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AppDetailsScreen(app: app),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16), // المسافات الداخلية
        decoration: BoxDecoration(
          color: Colors.white, // خلفية بيضاء
          borderRadius: BorderRadius.circular(12), // زوايا مدورة
          border: Border.all(color: const Color(0xFFE5E7EB)), // حدود رمادية فاتحة
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05), // ظل خفيف
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // أيقونة التطبيق على اليمين (أول عنصر في صف RTL)
            _appIcon(app.iconBytes),
            const SizedBox(width: 16),
            // اسم التطبيق والتفاصيل
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end, // محاذاة النهاية
                children: [
                  Text(
                    app.appName, // اسم التطبيق
                    style: GoogleFonts.cairo(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.right,
                    maxLines: 2, // سطرين كحد أقصى
                    overflow: TextOverflow.ellipsis, // تقصير النص إذا كان طويلاً
                  ),
                  // عرض علامة تطبيق النظام إذا كان كذلك
                  if (app.isSystemApp) ...[
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFEEF2FF), // خلفية زرقاء فاتحة
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: const Color(0xFFCBD5E1)),
                      ),
                      child: Text(
                        'تطبيق خاص بالنظام', // نص العلامة
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: Colors.black87,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // أيقونة السهم
            const Icon(
              Icons.chevron_left,
              color: Color(0xFF00A651), // لون أخضر
            ),
          ],
        ),
      ),
    );
  }

  // دالة بناء أيقونة التطبيق
  Widget _appIcon(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) {
      // عرض أيقونة افتراضية إذا لم توجد أيقونة
      return Container(
        width: 50,
        height: 50,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9), // خلفية خضراء فاتحة
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.apps, // أيقونة التطبيقات
          color: Color(0xFF00A651), // لون أخضر
          size: 24,
        ),
      );
    }
    // عرض أيقونة التطبيق من البيانات الثنائية
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.memory(
        bytes,
        width: 50,
        height: 50,
        fit: BoxFit.cover, // ملء الحاوية مع الحفاظ على النسب
      ),
    );
  }
}
