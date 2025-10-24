// استيراد المكتبات المطلوبة
import 'package:flutter/material.dart'; // مكتبة Flutter الأساسية
import 'package:google_fonts/google_fonts.dart'; // خطوط Google
import '../services/notification_service.dart'; // خدمة الإشعارات
import '../services/storage_service.dart'; // خدمة التخزين
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق
import 'app_details_screen.dart'; // شاشة تفاصيل التطبيق

// شاشة الإشعارات - تعرض قائمة الإشعارات المحفوظة
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

// كلاس إدارة حالة شاشة الإشعارات
class _NotificationsScreenState extends State<NotificationsScreen> {
  List<Map<String, dynamic>> _notifications = []; // قائمة الإشعارات
  bool _isLoading = true; // حالة التحميل

  // دالة تهيئة الحالة
  @override
  void initState() {
    super.initState();
    _loadNotifications(); // تحميل الإشعارات
  }

  // دالة تحميل الإشعارات من التخزين
  Future<void> _loadNotifications() async {
    setState(() {
      _isLoading = true; // تعيين حالة التحميل
    });

    try {
      final notifications = await NotificationService.loadNotifications();
      setState(() {
        _notifications = notifications; // تعيين الإشعارات المحملة
        _isLoading = false; // إنهاء حالة التحميل
      });
    } catch (e) {
      debugPrint('Error loading notifications: $e');
      setState(() {
        _isLoading = false; // إنهاء حالة التحميل حتى في حالة الخطأ
      });
    }
  }

  // دالة مسح جميع الإشعارات
  Future<void> _clearAllNotifications() async {
    try {
      await NotificationService.clearAllNotifications();
      setState(() {
        _notifications.clear(); // مسح قائمة الإشعارات
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم حذف جميع الإشعارات',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: const Color(0xFF00A651),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error clearing notifications: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'حدث خطأ أثناء حذف الإشعارات',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }


  // دالة تعيين جميع الإشعارات كمقروءة
  Future<void> _markAllAsRead() async {
    try {
      // تعيين جميع الإشعارات كمقروءة باستخدام الطريقة الجديدة
      await NotificationService.markAllAsRead();
      await _loadNotifications(); // تحديث القائمة
      debugPrint('All notifications marked as read');
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
    }
  }

  // دالة الانتقال إلى تفاصيل التطبيق من الإشعار
  Future<void> _navigateToAppDetails(Map<String, dynamic> notification) async {
    try {
      final payload = notification['payload'] as String? ?? '';
      debugPrint('NotificationService: Navigating to app details with payload: $payload');
      
      if (payload.isNotEmpty) {
        // تحليل البيانات للحصول على اسم الحزمة
        final parts = payload.split('|');
        if (parts.length >= 2) {
          final packageName = parts[1];
          
          // تحميل نتائج الفحص للعثور على التطبيق
          final scanResults = await StorageService.loadScanResults();
          if (scanResults != null) {
            final app = scanResults.firstWhere(
              (app) => app.packageName == packageName,
              orElse: () => AppPermissions(
                appName: '',
                packageName: packageName,
                grantedPermissions: [],
                allGrantedPermissions: [],
                isSystemApp: false,
              ),
            );
            
            if (app.appName.isNotEmpty && mounted) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => AppDetailsScreen(
                    app: app,
                    onAppUpdated: (updatedApp) {
                      // التعامل مع تحديثات التطبيق إذا لزم الأمر
                      debugPrint('App updated: ${updatedApp.appName}');
                    },
                  ),
                ),
              );
            } else {
              debugPrint('App not found for package: $packageName');
            }
          }
        }
      }
    } catch (e) {
      debugPrint('Error navigating to app details: $e');
    }
  }

  // دالة تنسيق التاريخ والوقت للعرض باللغة العربية
  String _formatDateTime(String isoString) {
    try {
      if (isoString.isEmpty) return 'وقت غير محدد';
      final dateTime = DateTime.parse(isoString).toLocal(); // تحويل إلى التوقيت المحلي
      final now = DateTime.now().toLocal(); // الوقت الحالي
      final difference = now.difference(dateTime); // حساب الفرق

      if (difference.inDays > 0) {
        return 'منذ ${difference.inDays} يوم'; // منذ X يوم
      } else if (difference.inHours > 0) {
        return 'منذ ${difference.inHours} ساعة'; // منذ X ساعة
      } else if (difference.inMinutes > 0) {
        return 'منذ ${difference.inMinutes} دقيقة'; // منذ X دقيقة
      } else {
        return 'الآن'; // الآن
      }
    } catch (e) {
      debugPrint('Error formatting date: $e');
      return 'وقت غير محدد'; // وقت غير محدد في حالة الخطأ
    }
  }

  // دالة الحصول على أيقونة الإشعار حسب نوع الرسالة
  IconData _getNotificationIcon(String message) {
    if (message.isEmpty) return Icons.notifications;
    
    if (message.contains('تطبيق جديد')) {
      return Icons.install_mobile; // أيقونة تثبيت تطبيق جديد
    } else if (message.contains('صلاحيات خطيرة جديدة')) {
      return Icons.warning; // أيقونة تحذير للصلاحيات الخطيرة
    } else if (message.contains('تم إزالة صلاحيات خطيرة')) {
      return Icons.security; // أيقونة أمان لإزالة الصلاحيات
    } else if (message.contains('تم إزالة تطبيق')) {
      return Icons.delete; // أيقونة حذف لإزالة التطبيق
    }
    return Icons.notifications; // أيقونة افتراضية للإشعارات
  }

  // دالة الحصول على لون الإشعار حسب نوع الرسالة
  Color _getNotificationColor(String message) {
    if (message.isEmpty) return const Color(0xFF00A651);
    
    if (message.contains('تطبيق جديد')) {
      return const Color(0xFF2196F3); // أزرق للتطبيقات الجديدة
    } else if (message.contains('صلاحيات خطيرة جديدة')) {
      return const Color(0xFFE53935); // أحمر للصلاحيات الخطيرة
    } else if (message.contains('تم إزالة صلاحيات خطيرة')) {
      return const Color(0xFF00A651); // أخضر لإزالة الصلاحيات
    } else if (message.contains('تم إزالة تطبيق')) {
      return const Color(0xFF9E9E9E); // رمادي لإزالة التطبيقات
    }
    return const Color(0xFF00A651); // أخضر افتراضي
  }

  // دالة بناء واجهة المستخدم الرئيسية
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Directionality(
          textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
          child: Text(
            'الإشعارات', // عنوان الشاشة
            style: GoogleFonts.cairo(),
          ),
        ),
        centerTitle: true, // توسيط العنوان
        actions: [
          // زر حذف جميع الإشعارات (يظهر فقط إذا كانت هناك إشعارات)
          if (_notifications.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_forever), // أيقونة الحذف
              onPressed: _clearAllNotifications, // دالة حذف جميع الإشعارات
              tooltip: 'حذف جميع الإشعارات', // نص التوضيح
            ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient( // تدرج لوني للخلفية
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE8F5E9)], // من الأبيض إلى الأخضر الفاتح
          ),
        ),
        child: _isLoading
            ? Center( // شاشة التحميل
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF00A651)), // مؤشر التحميل الأخضر
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'جاري تحميل الإشعارات...', // نص التحميل
                      style: GoogleFonts.cairo(
                        fontSize: 16,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              )
            : _notifications.isEmpty
                ? Center( // شاشة عدم وجود إشعارات
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.notifications_none, // أيقونة عدم وجود إشعارات
                          size: 80,
                          color: Colors.grey[400],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'لا توجد إشعارات حالياً', // رسالة عدم وجود إشعارات
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'ستظهر هنا الإشعارات المتعلقة بالأمان', // وصف الإشعارات
                          style: GoogleFonts.cairo(
                            fontSize: 14,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  )
                : Directionality( // قائمة الإشعارات
                    textDirection: TextDirection.rtl, // اتجاه النص من اليمين لليسار
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16), // المسافات الداخلية
                      itemCount: _notifications.length, // عدد الإشعارات
                      itemBuilder: (context, index) {
                        final notification = _notifications[index];
                        // التعامل مع تنسيقات الإشعارات القديمة والجديدة
                        final message = notification['message'] as String? ?? 
                                      notification['body'] as String? ?? 
                                      notification['title'] as String? ?? 
                                      'إشعار'; // رسالة الإشعار
                        final timestamp = notification['timestamp'] as String? ?? 
                                        DateTime.now().toIso8601String(); // وقت الإشعار
                        final isRead = notification['read'] as bool? ?? false; // حالة القراءة

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12), // المسافة السفلية
                          decoration: BoxDecoration(
                            color: Colors.white, // خلفية بيضاء
                            borderRadius: BorderRadius.circular(12), // زوايا مدورة
                            border: Border.all(
                              color: isRead ? const Color(0xFFE5E7EB) : _getNotificationColor(message), // لون الحدود
                              width: isRead ? 1 : 2, // سمك الحدود
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.05), // ظل خفيف
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16), // المسافات الداخلية
                            leading: Container( // حاوية الأيقونة
                              width: 48,
                              height: 48,
                              decoration: BoxDecoration(
                                color: _getNotificationColor(message).withValues(alpha: 0.1), // خلفية شفافة
                                borderRadius: BorderRadius.circular(24), // شكل دائري
                              ),
                              child: Icon(
                                _getNotificationIcon(message), // أيقونة الإشعار
                                color: _getNotificationColor(message), // لون الأيقونة
                                size: 24,
                              ),
                            ),
                            title: Text(
                              message, // نص الإشعار
                              style: GoogleFonts.cairo(
                                fontSize: 14,
                                fontWeight: isRead ? FontWeight.normal : FontWeight.w600, // وزن الخط حسب حالة القراءة
                                color: isRead ? Colors.grey[600] : Colors.black87, // لون النص حسب حالة القراءة
                              ),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Text(
                                _formatDateTime(timestamp), // وقت الإشعار المنسق
                                style: GoogleFonts.cairo(
                                  fontSize: 12,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ),
                            trailing: isRead
                                ? null // لا توجد علامة للمقروء
                                : Container( // نقطة خضراء للإشعارات غير المقروءة
                                    width: 8,
                                    height: 8,
                                    decoration: const BoxDecoration(
                                      color: Color(0xFF00A651), // لون أخضر
                                      shape: BoxShape.circle, // شكل دائري
                                    ),
                                  ),
                            onTap: () async {
                              if (!isRead) {
                                // النقر الأول: تعيين جميع الإشعارات كمقروءة
                                await _markAllAsRead();
                              } else {
                                // النقر الثاني: الانتقال إلى تفاصيل التطبيق
                                await _navigateToAppDetails(notification);
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ),
      ),
    );
  }
}
