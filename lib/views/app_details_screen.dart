// استيراد المكتبات المطلوبة
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:flutter/foundation.dart'; // لطباعة رسائل التطوير
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import '../data/permissions_ar.dart'; // ترجمات الأذونات العربية
import '../controllers/scan_service.dart'; // ماسح الأذونات
import '../services/storage_service.dart'; // خدمة التخزين
import '../services/monitoring_service.dart'; // خدمة المراقبة

// شاشة تفاصيل التطبيق - تعرض معلومات مفصلة عن تطبيق واحد
class AppDetailsScreen extends StatefulWidget {
  final AppPermissions app; // بيانات التطبيق
  final Function(AppPermissions)? onAppUpdated; // دالة استدعاء عند تحديث التطبيق
  const AppDetailsScreen({super.key, required this.app, this.onAppUpdated});

  @override
  State<AppDetailsScreen> createState() => _AppDetailsScreenState();
}

// كلاس إدارة حالة شاشة تفاصيل التطبيق
class _AppDetailsScreenState extends State<AppDetailsScreen> with WidgetsBindingObserver {
  late AppPermissions _currentApp; // التطبيق الحالي
  bool _isRescanning = false; // هل يتم إعادة الفحص حالياً

  // دالة تهيئة الحالة
  @override
  void initState() {
    super.initState();
    _currentApp = widget.app; // تعيين التطبيق الحالي
    WidgetsBinding.instance.addObserver(this); // إضافة مراقب دورة حياة التطبيق
  }

  // دالة تنظيف الموارد
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this); // إزالة مراقب دورة حياة التطبيق
    super.dispose();
  }

  // اكتشاف متى يعود المستخدم إلى التطبيق
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // المستخدم عاد من الإعدادات، تعيينه كنشط وإعادة فحص الأذونات
        MonitoringService.setUserActive(true);
        _recheckPermissions();
        debugPrint('AppDetailsScreen: User returned to app, monitoring paused');
        break;
      case AppLifecycleState.paused:
        // المستخدم غادر التطبيق، تعيينه كغير نشط
        MonitoringService.setUserActive(false);
        debugPrint('AppDetailsScreen: User left app, monitoring resumed');
        break;
      case AppLifecycleState.detached:
        // App is being closed
        MonitoringService.setUserActive(false);
        debugPrint('AppDetailsScreen: App detached, monitoring resumed');
        break;
      default:
        break;
    }
  }

  // دالة إعادة فحص أذونات التطبيق
  Future<void> _recheckPermissions() async {
    if (_isRescanning) return; // منع الفحص المتعدد المتزامن
    
    setState(() {
      _isRescanning = true; // تعيين حالة إعادة الفحص
    });

    try {
      // إعادة فحص أذونات هذا التطبيق المحدد
      final updatedPermissions = await PermissionScanner.getAppPermissions(_currentApp.packageName);
      
      if (updatedPermissions != null && mounted) {
        setState(() {
          _currentApp = AppPermissions(
            appName: _currentApp.appName,
            packageName: _currentApp.packageName,
            iconBytes: _currentApp.iconBytes,
            grantedPermissions: updatedPermissions, // الأذونات المحدثة
            allGrantedPermissions: updatedPermissions,
            isSystemApp: _currentApp.isSystemApp,
          );
        });

        // تحديث بيانات الفحص المحفوظة بالأذونات الجديدة
        await _updateStoredScanData();

        // إجبار تحديث واجهة المستخدم لإظهار البيانات المحدثة
        if (mounted) {
          setState(() {
            // إثارة إعادة البناء بالبيانات المحدثة
          });
        }

        // إشعار الشاشة الأم بالتحديث
        if (widget.onAppUpdated != null) {
          widget.onAppUpdated!(_currentApp);
        }
        
        // تشغيل فحص مراقبة يدوي للكشف عن التغييرات فوراً
        MonitoringService.performManualCheck();

        // عرض رسالة نجاح
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم تحديث حالة الأذونات بعد عودتك من الإعدادات ✅',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: const Color(0xFF00A651),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('Error rechecking permissions: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء تحديث الأذونات',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isRescanning = false; // إنهاء حالة إعادة الفحص
        });
      }
    }
  }

  // دالة تحديث بيانات الفحص المحفوظة بأذونات التطبيق الجديدة
  Future<void> _updateStoredScanData() async {
    try {
      // تحميل النتائج المحفوظة الحالية
      final storedResults = await StorageService.loadScanResults();
      if (storedResults == null) return;

      // البحث عن التطبيق الحالي وتحديثه في النتائج المحفوظة
      final updatedResults = storedResults.map((app) {
        if (app.packageName == _currentApp.packageName) {
          return _currentApp; // استخدام بيانات التطبيق المحدثة
        }
        return app;
      }).toList();

      // حفظ النتائج المحدثة مرة أخرى في التخزين
      await StorageService.saveScanResults(updatedResults);
      debugPrint('AppDetailsScreen: Updated stored scan data for ${_currentApp.appName}');
    } catch (e) {
      debugPrint('AppDetailsScreen: Error updating stored scan data: $e');
    }
  }

  // دالة بناء واجهة المستخدم الرئيسية
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_currentApp.appName, style: GoogleFonts.cairo()), // عنوان الشاشة
      ),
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
          child: _isRescanning 
            ? Center( // شاشة التحميل أثناء إعادة الفحص
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00A651)),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'جاري تحديث الأذونات...', // نص التحميل
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              )
            : ListView( // المحتوى الرئيسي
          padding: const EdgeInsets.all(16), // المسافات الداخلية
          children: [
            // صف معلومات التطبيق
            Row(
              children: [
                _appIcon(_currentApp.iconBytes), // أيقونة التطبيق
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _currentApp.appName, // اسم التطبيق
                    style: GoogleFonts.cairo(fontSize: 18, fontWeight: FontWeight.w700),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _buildSecurityScore(_currentApp), // بطاقة نقاط الأمان
            const SizedBox(height: 24),
            // قسم الأذونات الخطيرة
            Text('الأذونات الخطيرة', style: GoogleFonts.cairo(fontWeight: FontWeight.w700), textAlign: TextAlign.right),
            const SizedBox(height: 8),
            ..._permissionChips(_dangerousOnly(_currentApp.allGrantedPermissions), maxItems: 3, expandableKey: 'danger'),
            const SizedBox(height: 16),
            // قسم الأذونات العادية
            Text('الأذونات العادية', style: GoogleFonts.cairo(fontWeight: FontWeight.w700), textAlign: TextAlign.right),
            const SizedBox(height: 8),
            ..._permissionChips(_normalOnly(_currentApp.allGrantedPermissions), maxItems: 3, expandableKey: 'normal'),
            const SizedBox(height: 24),
            // زر فتح إعدادات التطبيق
            ElevatedButton.icon(
              onPressed: () => PermissionScanner.openAppSettings(_currentApp.packageName),
              icon: const Icon(Icons.settings),
              label: Text('فتح إعدادات التطبيق', style: GoogleFonts.cairo()),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF00A651),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }

  // دالة بناء رقائق الأذونات
  List<Widget> _permissionChips(List<String> perms, {int maxItems = 9999, String? expandableKey}) {
    if (perms.isEmpty) {
      return [Text('لا توجد أذونات', style: GoogleFonts.cairo(color: Colors.black54))];
    }
    final items = perms.take(maxItems).toList(); // أخذ العدد المحدد من الأذونات
    final List<Widget> widgets = items.map<Widget>((p) {
      final info = _iconForPermission(p); // الحصول على معلومات الأيقونة للإذن
      return Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Row(
          children: [
            // أيقونة الإذن
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: info.bgColor, // لون خلفية الأيقونة
                shape: BoxShape.circle,
              ),
              child: Icon(info.icon, color: Colors.white, size: 16),
            ),
            const SizedBox(width: 10),
            // اسم الإذن
            Expanded(
              child: Text(getPermissionNameAr(p), style: GoogleFonts.cairo(fontSize: 13)),
            ),
          ],
        ),
      );
    }).toList();
    
    // إضافة زر التوسيع إذا كان هناك أذونات أكثر من العدد المحدد
    if (perms.length > maxItems && expandableKey != null) {
      widgets.add(
        Row(
          mainAxisAlignment: MainAxisAlignment.start,
          children: [
            IconButton(
              icon: const Icon(Icons.expand_more),
              onPressed: () {
                // عرض حوار مع جميع الأذونات
                showDialog(
                  context: context,
                  builder: (ctx) {
                    return Directionality(
                      textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
                      child: AlertDialog(
                        title: Text(
                          expandableKey == 'danger' ? 'كل الأذونات الخطيرة' : 'كل الأذونات العادية',
                          style: GoogleFonts.cairo(),
                          textAlign: TextAlign.right,
                        ),
                        content: SizedBox(
                          width: double.maxFinite,
                          child: SingleChildScrollView(child: Column(children: _permissionChips(perms))),
                        ),
                        actionsAlignment: MainAxisAlignment.start,
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إغلاق')),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
      );
    }
    return widgets;
  }

  // دالة بناء أيقونة التطبيق
  Widget _appIcon(Uint8List? bytes) {
    if (bytes == null || bytes.isEmpty) {
      // عرض أيقونة افتراضية إذا لم توجد أيقونة
      return Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9), // خلفية خضراء فاتحة
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(Icons.apps, color: Color(0xFF00A651)), // أيقونة التطبيقات
      );
    }
    // عرض أيقونة التطبيق من البيانات الثنائية
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.memory(bytes, width: 48, height: 48, fit: BoxFit.cover),
    );
  }
}

// كلاس معلومات أيقونة الإذن
class _PermIconInfo {
  final IconData icon; // الأيقونة
  final Color bgColor; // لون الخلفية
  const _PermIconInfo(this.icon, this.bgColor);
}

// دالة الحصول على أيقونة ولون الإذن
_PermIconInfo _iconForPermission(String permission) {
  final p = permission.toUpperCase(); // تحويل إلى أحرف كبيرة
  if (p.contains('CAMERA')) return const _PermIconInfo(Icons.photo_camera, Color(0xFF00A651)); // كاميرا
  if (p.contains('RECORD_AUDIO') || p.contains('MICROPHONE')) return const _PermIconInfo(Icons.mic, Color(0xFFE53935)); // ميكروفون
  if (p.contains('ACCESS_FINE_LOCATION') || p.contains('ACCESS_COARSE_LOCATION')) return const _PermIconInfo(Icons.location_on, Color(0xFF1E88E5)); // موقع
  if (p.contains('READ_CONTACTS') || p.contains('WRITE_CONTACTS') || p.contains('GET_ACCOUNTS')) return const _PermIconInfo(Icons.contacts, Color(0xFF6A1B9A)); // جهات اتصال
  if (p.contains('READ_PHONE_STATE') || p.contains('CALL_PHONE') || p.contains('READ_CALL_LOG') || p.contains('WRITE_CALL_LOG')) return const _PermIconInfo(Icons.phone, Color(0xFF00897B)); // هاتف
  if (p.contains('BODY_SENSORS')) return const _PermIconInfo(Icons.monitor_heart, Color(0xFFD81B60)); // أجهزة استشعار الجسم
  if (p.contains('SMS')) return const _PermIconInfo(Icons.sms, Color(0xFF5E35B1)); // رسائل نصية
  if (p.contains('READ_EXTERNAL_STORAGE') || p.contains('WRITE_EXTERNAL_STORAGE') || p.contains('MANAGE_EXTERNAL_STORAGE')) return const _PermIconInfo(Icons.sd_storage, Color(0xFF8D6E63)); // تخزين خارجي
  if (p.contains('READ_CALENDAR') || p.contains('WRITE_CALENDAR')) return const _PermIconInfo(Icons.calendar_today, Color(0xFF3949AB)); // تقويم
  return const _PermIconInfo(Icons.shield, Color(0xFF90A4AE)); // أيقونة افتراضية
}

  // دالة التحقق من كون الإذن خطير
  bool _isDanger(String permission) {
    final p = permission.toUpperCase(); // تحويل إلى أحرف كبيرة
    const danger = [
      'CAMERA','READ_CONTACTS','WRITE_CONTACTS','GET_ACCOUNTS','ACCESS_FINE_LOCATION','ACCESS_COARSE_LOCATION','RECORD_AUDIO','READ_PHONE_STATE','CALL_PHONE','READ_CALL_LOG','WRITE_CALL_LOG','ADD_VOICEMAIL','USE_SIP','PROCESS_OUTGOING_CALLS','BODY_SENSORS','SEND_SMS','RECEIVE_SMS','READ_SMS','RECEIVE_WAP_PUSH','RECEIVE_MMS','READ_EXTERNAL_STORAGE','WRITE_EXTERNAL_STORAGE','MANAGE_EXTERNAL_STORAGE'
    ]; // قائمة الأذونات الخطيرة
    return danger.any((k)=> p.contains(k)); // التحقق من وجود الإذن في القائمة
  }

  // دالة استخراج الأذونات الخطيرة فقط
  List<String> _dangerousOnly(List<String> all) => all.where(_isDanger).toList();
  // دالة استخراج الأذونات العادية فقط
  List<String> _normalOnly(List<String> all) => all.where((p)=> !_isDanger(p)).toList();

  // دالة حساب نقاط الأمان بناءً على الأذونات الخطيرة
  int _calculateSecurityScore(AppPermissions app) {
    final dangerousCount = _dangerousOnly(app.allGrantedPermissions).length; // عدد الأذونات الخطيرة
    
    // إذا كان هناك أكثر من 5 أذونات خطيرة، النقاط 0%
    if (dangerousCount > 5) return 0;
    
    // كل إذن خطير يقلل النقاط بنسبة 20%
    final score = 100 - (dangerousCount * 20);
    return score.clamp(0, 100); // التأكد من أن النقاط بين 0 و 100
  }

  // دالة الحصول على نص حالة الأمان بناءً على النقاط
  String _getSecurityStatus(int score) {
    if (score >= 100) return 'آمن';
    if (score >= 80) return 'جيد';
    if (score >= 60) return 'متوسط';
    if (score >= 40) return 'ضعيف';
    if (score >= 20) return 'خطير';
    return 'خطر جداً';
  }

  // دالة الحصول على لون حالة الأمان بناءً على النقاط
  Color _getSecurityColor(int score) {
    if (score >= 80) return const Color(0xFF00A651); // أخضر
    if (score >= 60) return const Color(0xFF4CAF50); // أخضر فاتح
    if (score >= 40) return const Color(0xFFFF9800); // برتقالي
    if (score >= 20) return const Color(0xFFFF5722); // برتقالي داكن
    return const Color(0xFFE53935); // أحمر
  }

  // دالة بناء بطاقة نقاط الأمان مع 5 نقاط
  Widget _buildSecurityScore(AppPermissions app) {
    final score = _calculateSecurityScore(app); // حساب النقاط
    final status = _getSecurityStatus(score); // الحصول على حالة الأمان
    final color = _getSecurityColor(score); // الحصول على لون الحالة
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5E7EB)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // دائرة النقاط
          Stack(
            alignment: Alignment.center,
            children: [
              SizedBox(
                width: 120,
                height: 120,
                child: CircularProgressIndicator(
                  value: score / 100, // قيمة التقدم
                  strokeWidth: 8,
                  backgroundColor: const Color(0xFFE5E7EB),
                  valueColor: AlwaysStoppedAnimation<Color>(color),
                ),
              ),
              Column(
                children: [
                  Text(
                    '$score', // عرض النقاط
                    style: GoogleFonts.cairo(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    '/100', // النقاط من 100
                    style: GoogleFonts.cairo(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          // نص الحالة
          Text(
            status,
            style: GoogleFonts.cairo(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          const SizedBox(height: 8),
          // مؤشر 5 نقاط
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (index) {
              final dotScore = (index + 1) * 20; // 20, 40, 60, 80, 100
              final isActive = score >= dotScore; // هل النقطة نشطة
              return Container(
                margin: const EdgeInsets.symmetric(horizontal: 4),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: isActive ? color : const Color(0xFFE5E7EB), // لون النقطة
                  shape: BoxShape.circle,
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          // الوصف
          Text(
            'نقاط الأمان بناءً على الأذونات الخطيرة',
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
