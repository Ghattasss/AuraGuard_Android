// استيراد المكتبات المطلوبة
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:flutter/foundation.dart'; // لطباعة رسائل التطوير
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import '../data/permissions_ar.dart'; // ترجمات الأذونات العربية
import '../services/storage_service.dart'; // خدمة التخزين
import '../services/notification_service.dart'; // خدمة الإشعارات
import '../services/monitoring_service.dart'; // خدمة المراقبة
import 'app_details_screen.dart'; // شاشة تفاصيل التطبيق
import 'permission_apps_screen.dart'; // شاشة تطبيقات الأذونات
import 'loading_screen.dart'; // شاشة التحميل
import 'notifications_screen.dart'; // شاشة الإشعارات

// شاشة النتائج - تعرض قائمة التطبيقات وأذوناتها
class ResultsScreen extends StatefulWidget {
  final List<AppPermissions> results; // نتائج الفحص
  const ResultsScreen({super.key, required this.results});

  @override
  State<ResultsScreen> createState() => _ResultsScreenState();
}

// كلاس إدارة حالة شاشة النتائج
class _ResultsScreenState extends State<ResultsScreen> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late TabController _tabController; // متحكم التبويبات
  bool _showAllHighRisk = false; // هل يتم عرض جميع التطبيقات عالية الخطورة
  List<AppPermissions> _currentResults = []; // النتائج الحالية

  // دالة ترجمة الأذونات إلى العربية
  String _translatePerm(String perm) => getPermissionNameAr(perm);

  // دالة تهيئة الحالة - يتم استدعاؤها مرة واحدة عند إنشاء الـ widget
  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this); // إنشاء متحكم التبويبات
    _currentResults = widget.results; // تعيين النتائج الحالية
    WidgetsBinding.instance.addObserver(this); // إضافة مراقب دورة حياة التطبيق
    
    // تعيين دالة استدعاء لتحديثات خدمة المراقبة
    MonitoringService.setResultsUpdateCallback(_onMonitoringResultsUpdated);
    
    // تعيين دالة استدعاء لتغييرات عدد الإشعارات
    NotificationService.setNotificationCountCallback(_onNotificationCountChanged);
  }

  // دالة تنظيف الموارد - يتم استدعاؤها عند تدمير الـ widget
  @override
  void dispose() {
    _tabController.dispose(); // تحرير متحكم التبويبات
    WidgetsBinding.instance.removeObserver(this); // إزالة مراقب دورة حياة التطبيق
    
    // Clear monitoring callback
    MonitoringService.clearResultsUpdateCallback();
    
    super.dispose();
  }

  // اكتشاف متى يعود المستخدم إلى التطبيق
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        // المستخدم عاد إلى التطبيق، تعيينه كنشط وتحديث البيانات
        MonitoringService.setUserActive(true);
        _refreshData();
        debugPrint('ResultsScreen: User returned to app, monitoring paused');
        break;
      case AppLifecycleState.paused:
        // المستخدم غادر التطبيق، تعيينه كغير نشط
        MonitoringService.setUserActive(false);
        debugPrint('ResultsScreen: User left app, monitoring resumed');
        break;
      case AppLifecycleState.detached:
        // التطبيق يتم إغلاقه
        MonitoringService.setUserActive(false);
        debugPrint('ResultsScreen: App detached, monitoring resumed');
        break;
      default:
        break;
    }
  }

  // دالة تحديث البيانات من التخزين
  Future<void> _refreshData() async {
    try {
      // تشغيل فحص مراقبة يدوي أولاً
      await MonitoringService.performManualCheck();
      
      // ثم تحميل البيانات المحدثة
      final storedResults = await StorageService.loadScanResults();
      if (storedResults != null && mounted) {
        setState(() {
          _currentResults = storedResults;
        });
        debugPrint('ResultsScreen: Data refreshed with ${storedResults.length} apps');
      }
    } catch (e) {
      debugPrint('Error refreshing data: $e');
    }
  }

  // دالة التعامل مع تحديثات التطبيق من شاشة التفاصيل
  void _onAppUpdated(AppPermissions updatedApp) {
    setState(() {
      // البحث عن التطبيق وتحديثه في النتائج الحالية
      final index = _currentResults.indexWhere((app) => app.packageName == updatedApp.packageName);
      if (index != -1) {
        _currentResults[index] = updatedApp;
      }
    });
  }
  
  // دالة التعامل مع تحديثات خدمة المراقبة
  void _onMonitoringResultsUpdated(List<AppPermissions> updatedResults) {
    if (mounted) {
      setState(() {
        _currentResults = updatedResults;
      });
      debugPrint('ResultsScreen: Updated from monitoring service with ${updatedResults.length} apps');
    }
  }
  
  // دالة استدعاء لتغييرات عدد الإشعارات
  void _onNotificationCountChanged() {
    if (mounted) {
      setState(() {
        // هذا سيؤدي إلى إعادة بناء FutureBuilder لعدد الإشعارات
      });
      debugPrint('ResultsScreen: Notification count changed, refreshing badge');
    }
  }

  // دالة بناء واجهة المستخدم الرئيسية
  @override
  Widget build(BuildContext context) {
    final all = _currentResults; // جميع النتائج
    final highRisk = all.where((r) => r.isHighRisk).toList(); // التطبيقات عالية الخطورة

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent, // خلفية شفافة
        elevation: 0, // بدون ظل
        foregroundColor: Colors.black87, // لون النص
        title: Directionality(
          textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
          child: Text(
            'نتائج الفحص', // عنوان الشاشة
            style: GoogleFonts.cairo(color: Colors.black87),
            textAlign: TextAlign.right,
          ),
        ),
        centerTitle: true, // توسيط العنوان
        actions: [
          // زر الإشعارات مع عداد الإشعارات غير المقروءة
          FutureBuilder<int>(
            future: NotificationService.getUnreadCount(),
            builder: (context, snapshot) {
              final unreadCount = snapshot.data ?? 0; // عدد الإشعارات غير المقروءة
              return Stack(
                children: [
                  IconButton(
                    icon: const Icon(Icons.notifications),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const NotificationsScreen(),
                        ),
                      );
                    },
                    tooltip: 'الإشعارات',
                  ),
                  // شارة العداد إذا كان هناك إشعارات غير مقروءة
                  if (unreadCount > 0)
                    Positioned(
                      right: 8,
                      top: 8,
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: const BoxDecoration(
                          color: Color(0xFFE53935), // لون أحمر للعداد
                          shape: BoxShape.circle,
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16,
                          minHeight: 16,
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : unreadCount.toString(),
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
        // شريط التبويبات
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(kToolbarHeight),
          child: Directionality(
            textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
            child: TabBar(
              controller: _tabController, // متحكم التبويبات
              labelColor: const Color(0xFF00A651), // لون التبويب النشط
              unselectedLabelColor: Colors.black54, // لون التبويب غير النشط
              indicatorColor: const Color(0xFF00A651), // لون المؤشر
              tabs: const [
                Tab(text: 'عالية الخطورة'), // تبويب التطبيقات عالية الخطورة
                Tab(text: 'كل التطبيقات'), // تبويب جميع التطبيقات
              ],
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient( // تدرج لوني للخلفية
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE8F5E9)], // من الأبيض إلى الأخضر الفاتح
          ),
        ),
        child: RefreshIndicator( // مؤشر السحب للتحديث
          onRefresh: _refreshData, // دالة التحديث
          color: const Color(0xFF00A651), // لون المؤشر
          child: TabBarView( // محتوى التبويبات
            controller: _tabController,
            children: [
              // تبويب التطبيقات عالية الخطورة مع الملخص
              _appsListWithSummary(highRisk, all),
              // تبويب جميع التطبيقات بدون ملخص
              _appsList(all),
            ],
          ),
        ),
      ),
      floatingActionButton: _buildNewScanButton(), // زر الفحص الجديد
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat, // موقع الزر
    );
  }

  // دالة بناء قائمة التطبيقات مع الملخص
  Widget _appsListWithSummary(List<AppPermissions> apps, List<AppPermissions> allApps) {
    if (apps.isEmpty) {
      return Center(
        child: Text('لا توجد بيانات', style: GoogleFonts.cairo(color: Colors.black45)),
      );
    }
    
    // عرض أول 3 تطبيقات فقط في البداية، أو جميعها إذا تم التوسيع
    final appsToShow = _showAllHighRisk ? apps : apps.take(3).toList();
    final hasMoreApps = apps.length > 3; // هل يوجد تطبيقات إضافية
    
    return Directionality(
      textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
      child: ListView(
        padding: const EdgeInsets.all(16), // المسافات الداخلية
        children: [
          // لافتة التنبيه
          _buildAlertBanner(apps.length),
          const SizedBox(height: 16),
          // قسم ملخص الأذونات
          _buildPermissionsSummary(allApps),
          const SizedBox(height: 20),
          // قائمة التطبيقات
          ...appsToShow.asMap().entries.map((entry) {
            final index = entry.key; // فهرس التطبيق
            final app = entry.value; // بيانات التطبيق
            return Padding(
              padding: EdgeInsets.only(bottom: index < appsToShow.length - 1 ? 10 : 0),
              child: _buildAppCard(app),
            );
          }),
          // زر التوسيع/الطي إذا كان هناك أكثر من 3 تطبيقات
          if (hasMoreApps) ...[
            const SizedBox(height: 16),
            _buildExpandButton(apps.length),
          ],
        ],
      ),
    );
  }

  // دالة بناء قائمة التطبيقات العادية
  Widget _appsList(List<AppPermissions> apps) {
    if (apps.isEmpty) {
      return Center(
        child: Text('لا توجد بيانات', style: GoogleFonts.cairo(color: Colors.black45)),
      );
    }
    return Directionality(
      textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
      child: ListView.separated( // قائمة مع فواصل
        padding: const EdgeInsets.all(16), // المسافات الداخلية
        itemCount: apps.length, // عدد العناصر
        separatorBuilder: (_, __) => const SizedBox(height: 10), // فاصل بين العناصر
        itemBuilder: (context, index) {
          final app = apps[index]; // بيانات التطبيق
          return _buildAppCard(app); // بناء بطاقة التطبيق
        },
      ),
    );
  }

  // دالة بناء ملخص الأذونات
  Widget _buildPermissionsSummary(List<AppPermissions> apps) {
    // الحصول على التطبيقات التي لديها أذونات محددة
    final locationApps = apps.where((app) => 
      app.grantedPermissions.any((p) => p.contains('LOCATION'))).toList(); // تطبيقات الموقع
    final micApps = apps.where((app) => 
      app.grantedPermissions.any((p) => p.contains('RECORD_AUDIO'))).toList(); // تطبيقات الميكروفون
    final cameraApps = apps.where((app) => 
      app.grantedPermissions.any((p) => p.contains('CAMERA'))).toList(); // تطبيقات الكاميرا
    final contactsApps = apps.where((app) => 
      app.grantedPermissions.any((p) => p.contains('CONTACTS'))).toList(); // تطبيقات جهات الاتصال

    return Directionality(
      textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end, // محاذاة النهاية
        children: [
          // العنوان محاذي إلى اليمين
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'ملخص الأذونات', // عنوان القسم
              style: GoogleFonts.cairo(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(height: 16),
          // شبكة بتخطيط RTL - جميع البطاقات الأربع
          Row(
            children: [
              // بطاقة الموقع (أعلى اليمين في RTL)
              Expanded(
                flex: 19, // 95% من العرض (مخفض بنسبة 5%)
                child: _buildSummaryCard(
                  count: locationApps.length,
                  title: 'الموقع',
                  icon: Icons.location_on,
                  color: const Color(0xFFE53935),
                  appsWithPermission: locationApps,
                ),
              ),
              const SizedBox(width: 8), // مسافة مخفضة
              // بطاقة الميكروفون (أعلى اليسار في RTL)
              Expanded(
                flex: 19, // 95% من العرض (مخفض بنسبة 5%)
                child: _buildSummaryCard(
                  count: micApps.length,
                  title: 'الميكروفون',
                  icon: Icons.mic,
                  color: const Color(0xFFFF9800),
                  appsWithPermission: micApps,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // بطاقة الكاميرا (أسفل اليمين في RTL)
              Expanded(
                flex: 19, // 95% من العرض (مخفض بنسبة 5%)
                child: _buildSummaryCard(
                  count: cameraApps.length,
                  title: 'الكاميرا',
                  icon: Icons.camera_alt,
                  color: const Color(0xFFFFC107),
                  appsWithPermission: cameraApps,
                ),
              ),
              const SizedBox(width: 8), // مسافة مخفضة
              // بطاقة جهات الاتصال (أسفل اليسار في RTL)
              Expanded(
                flex: 19, // 95% من العرض (مخفض بنسبة 5%)
                child: _buildSummaryCard(
                  count: contactsApps.length,
                  title: 'جهات الاتصال',
                  icon: Icons.contacts,
                  color: const Color(0xFF2196F3),
                  appsWithPermission: contactsApps,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // دالة بناء بطاقة ملخص الأذونات
  Widget _buildSummaryCard({
    required int count, // عدد التطبيقات
    required String title, // عنوان الإذن
    required IconData icon, // أيقونة الإذن
    required Color color, // لون الإذن
    required List<AppPermissions> appsWithPermission, // التطبيقات التي لديها هذا الإذن
  }) {
    return InkWell(
      onTap: () {
        // الانتقال إلى شاشة تطبيقات الأذونات عند النقر
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => PermissionAppsScreen(
              permissionName: title,
              apps: appsWithPermission,
            ),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF00A651).withValues(alpha: 0.2), width: 1.5),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF00A651).withValues(alpha: 0.1),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: SizedBox(
          height: 120, // Fixed height
          width: double.infinity,
          child: Column(
            children: [
              // Top section with icon, count, and تطبيقات text
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(12), // Reduced padding
                  child: Row(
                    children: [
                      // Icon on the right (first in RTL row)
                      Container(
                        width: 45, // Slightly smaller
                        height: 45, // Slightly smaller
                        decoration: BoxDecoration(
                          color: const Color(0xFF00A651).withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          color: const Color(0xFF00A651),
                          size: 22, // Slightly smaller
                        ),
                      ),
                      const SizedBox(width: 12), // Reduced spacing
                      // Count number and تطبيقات text
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '$count',
                                style: GoogleFonts.cairo(
                                  fontSize: 28, // Reduced size
                                  fontWeight: FontWeight.w700,
                                  color: Colors.black87,
                                  height: 1.2, // Reduced line height
                                ),
                                textAlign: TextAlign.right,
                              ),
                              const SizedBox(height: 2), // Reduced spacing
                              Text(
                                'تطبيقات',
                                style: GoogleFonts.cairo(
                                  fontSize: 11, // Slightly smaller
                                  fontWeight: FontWeight.w500,
                                  color: Colors.black54,
                                  height: 1.2, // Reduced line height
                                ),
                                textAlign: TextAlign.right,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // Bottom section with green background and permission name
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 10), // Reduced padding
                decoration: const BoxDecoration(
                  color: Color(0xFF00A651),
                  borderRadius: BorderRadius.only(
                    bottomLeft: Radius.circular(12),
                    bottomRight: Radius.circular(12),
                  ),
                ),
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 14, // Reduced size
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                    height: 1.2, // Reduced line height
                  ),
                  textAlign: TextAlign.center,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // دالة بناء بطاقة التطبيق
  Widget _buildAppCard(AppPermissions app) {
    final top3 = app.topDangerous(3); // أهم 3 أذونات خطيرة
    final int dangerCount = app.grantedPermissions.length; // عدد الأذونات الخطيرة
    final int filledDots = dangerCount > 5 ? 5 : dangerCount; // عدد النقاط المملوءة
    return InkWell(
      onTap: () async {
        // الانتقال إلى شاشة تفاصيل التطبيق عند النقر
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AppDetailsScreen(
              app: app,
              onAppUpdated: _onAppUpdated,
            ),
          ),
        );
        
        // تحديث البيانات دائماً عند العودة من شاشة التفاصيل
        await _refreshData();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5E7EB)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (app.isSystemApp)
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEEF2FF),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  child: Text('تطبيق خاص بالنظام', style: GoogleFonts.cairo(fontSize: 10, color: Colors.black87)),
                ),
              ),
            Row(
              children: [
                // App icon on the right (first in RTL row)
                _appIcon(app.iconBytes),
                const SizedBox(width: 12),
                // Name and overview next to icon (stick to the right)
                Directionality(
                  textDirection: TextDirection.rtl,
                  child: Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          app.appName,
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.w600,
                            fontSize: 14, // Smaller font size
                          ),
                          textAlign: TextAlign.right,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          softWrap: false,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          top3.isEmpty ? 'لا توجد أذونات خطرة' : top3.map(_translatePerm).join('، '),
                          style: GoogleFonts.cairo(
                            color: Colors.black54, 
                            fontSize: 10, // Smaller font size
                            height: 1.2,
                          ),
                          textAlign: TextAlign.right,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // risk dots to the far left
                Row(
                  children: List.generate(5, (i) {
                    final filled = i < filledDots;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 2),
                      child: Container(
                        width: 5, // Smaller dots
                        height: 5,
                        decoration: BoxDecoration(
                          color: filled ? const Color(0xFFE53935) : const Color(0x33E53935),
                          shape: BoxShape.circle,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.chevron_left, size: 18), // Smaller chevron
              ],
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
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: const Color(0xFFE8F5E9), // خلفية خضراء فاتحة
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Icon(Icons.apps, color: Color(0xFF00A651)), // أيقونة التطبيقات
      );
    }
    // عرض أيقونة التطبيق من البيانات الثنائية
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Image.memory(bytes, width: 40, height: 40, fit: BoxFit.cover),
    );
  }

  // دالة بناء زر التوسيع/الطي
  Widget _buildExpandButton(int totalApps) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE5E7EB)),
      ),
      child: InkWell(
        onTap: () {
          // تبديل حالة عرض جميع التطبيقات
          setState(() {
            _showAllHighRisk = !_showAllHighRisk;
          });
        },
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              _showAllHighRisk 
                ? 'إخفاء التطبيقات الإضافية' 
                : 'عرض جميع التطبيقات ($totalApps)',
              style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF00A651),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(width: 8),
            Icon(
              _showAllHighRisk ? Icons.expand_less : Icons.expand_more,
              color: const Color(0xFF00A651),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }

  // دالة بناء لافتة التنبيه
  Widget _buildAlertBanner(int highRiskCount) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3CD), // خلفية صفراء فاتحة
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFFC107).withValues(alpha: 0.3)),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFC107).withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
        children: [
          // أيقونة الجرس
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: const Color(0xFFFFC107), // دائرة صفراء
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.notifications,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          // نص التنبيه
          Expanded(
            child: Text(
              'تنبيه: تم العثور على $highRiskCount تطبيقاً لديه صلاحية الوصول إلى الأذونات الخطيرة.',
              style: GoogleFonts.cairo(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: const Color(0xFF8B4513), // نص بني داكن
                height: 1.4,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }

  // دالة بناء زر الفحص الجديد
  Widget _buildNewScanButton() {
    return FloatingActionButton.extended(
      onPressed: () async {
        // عرض حوار لتضمين تطبيقات النظام (نفس منطق شاشة التعريف)
        final bool? include = await showDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return Directionality(
              textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
              child: AlertDialog(
                title: Text('تضمين تطبيقات النظام؟', style: GoogleFonts.cairo()),
                content: Text('هل تريد تضمين تطبيقات النظام في الفحص؟', style: GoogleFonts.cairo()),
                actions: <Widget>[
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop(true); // نعم
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00A651),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('نعم', style: GoogleFonts.cairo()),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            Navigator.of(dialogContext).pop(false); // لا
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF00A651),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                          child: Text('لا', style: GoogleFonts.cairo()),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );

        if (!mounted) return;
        final choice = include ?? false; // الاختيار الافتراضي: لا
        
        // مسح بيانات الفحص القديمة قبل بدء فحص جديد
        try {
          await StorageService.clearScanData();
        } catch (e) {
          debugPrint('Error clearing old scan data: $e');
        }
        
        // الانتقال إلى شاشة التحميل مع الفلتر المحدد
        if (mounted) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => LoadingScreen(includeSystemApps: choice),
            ),
          );
        }
      },
      backgroundColor: const Color(0xFF00A651), // اللون الأساسي للتطبيق
      foregroundColor: Colors.white,
      icon: const Icon(Icons.refresh), // أيقونة التحديث
      label: Text(
        'فحص جديد', // نص الزر
        style: GoogleFonts.cairo(
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
