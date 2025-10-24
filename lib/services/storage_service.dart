// استيراد المكتبات المطلوبة
import 'dart:convert'; // لتحويل البيانات إلى JSON والعكس
import 'dart:io'; // للتعامل مع الملفات
import 'package:flutter/foundation.dart'; // لطباعة رسائل التطوير
import 'package:shared_preferences/shared_preferences.dart'; // لحفظ البيانات محلياً
import 'package:path_provider/path_provider.dart'; // للحصول على مسارات الملفات
import '../models/app_permissions.dart'; // نموذج بيانات أذونات التطبيق

// خدمة التخزين المحلي - مسؤولة عن حفظ واسترجاع نتائج الفحص
class StorageService {
  // مفاتيح التخزين في SharedPreferences
  static const String _scanDataKey = 'last_scan_data'; // مفتاح بيانات الفحص
  static const String _hasScanDataKey = 'has_scan_data'; // مفتاح وجود بيانات
  static const String _fileName = 'scan_results.json'; // اسم ملف النسخ الاحتياطي

  // دالة حفظ نتائج الفحص في التخزين المحلي
  // async تعني أن هذه الدالة تعمل بشكل غير متزامن
  static Future<void> saveScanResults(List<AppPermissions> results) async {
    try {
      debugPrint('StorageService: Starting to save ${results.length} scan results');
      
      // الحصول على مثيل SharedPreferences لحفظ البيانات
      final prefs = await SharedPreferences.getInstance();
      debugPrint('StorageService: SharedPreferences instance obtained');
      
      // تحويل بيانات AppPermissions إلى تنسيق JSON قابل للحفظ
      final List<Map<String, dynamic>> serializedResults = results.map((app) {
        return {
          'appName': app.appName, // اسم التطبيق
          'packageName': app.packageName, // اسم الحزمة
          'iconBytes': app.iconBytes?.toList(), // تحويل Uint8List إلى List<int>
          'grantedPermissions': app.grantedPermissions, // الأذونات الخطيرة
          'allGrantedPermissions': app.allGrantedPermissions, // جميع الأذونات
          'isSystemApp': app.isSystemApp, // هل هو تطبيق نظام
        };
      }).toList();

      debugPrint('StorageService: Serialized ${serializedResults.length} results');

      // حفظ البيانات كسلسلة JSON
      final jsonString = jsonEncode(serializedResults);
      debugPrint('StorageService: JSON string created, length: ${jsonString.length}');
      
      // حفظ البيانات في SharedPreferences
      final stringResult = await prefs.setString(_scanDataKey, jsonString);
      debugPrint('StorageService: String saved result: $stringResult');
      
      // تعيين علامة وجود البيانات
      final boolResult = await prefs.setBool(_hasScanDataKey, true);
      debugPrint('StorageService: Bool saved result: $boolResult');
      
      debugPrint('StorageService: Successfully saved scan results');
    } catch (e, stackTrace) {
      debugPrint('StorageService: SharedPreferences failed, trying file fallback: $e');
      debugPrint('StorageService: Stack trace: $stackTrace');
      
      // في حالة فشل SharedPreferences، استخدم حفظ الملفات كبديل
      await _saveToFile(results);
    }
  }

  // دالة تحميل نتائج الفحص من التخزين المحلي
  static Future<List<AppPermissions>?> loadScanResults() async {
    try {
      debugPrint('StorageService: Starting to load scan results');
      
      // الحصول على مثيل SharedPreferences لقراءة البيانات
      final prefs = await SharedPreferences.getInstance();
      debugPrint('StorageService: SharedPreferences instance obtained for loading');
      
      // التحقق من وجود مفتاح البيانات
      if (!prefs.containsKey(_scanDataKey)) {
        debugPrint('StorageService: No scan data key found');
        return null;
      }

      debugPrint('StorageService: Scan data key exists, getting string');
      // قراءة البيانات المحفوظة
      final jsonString = prefs.getString(_scanDataKey);
      if (jsonString == null) {
        debugPrint('StorageService: JSON string is null');
        return null;
      }

      debugPrint('StorageService: JSON string length: ${jsonString.length}');
      // تحويل JSON إلى قائمة من الكائنات
      final List<dynamic> jsonList = jsonDecode(jsonString);
      debugPrint('StorageService: Decoded ${jsonList.length} items from JSON');
      
      // تحويل البيانات إلى كائنات AppPermissions
      final results = jsonList.map((json) {
        return AppPermissions(
          appName: json['appName'] as String, // اسم التطبيق
          packageName: json['packageName'] as String, // اسم الحزمة
          iconBytes: json['iconBytes'] != null 
            ? Uint8List.fromList(List<int>.from(json['iconBytes'])) // تحويل أيقونة التطبيق
            : null,
          grantedPermissions: List<String>.from(json['grantedPermissions']), // الأذونات الخطيرة
          allGrantedPermissions: List<String>.from(json['allGrantedPermissions']), // جميع الأذونات
          isSystemApp: json['isSystemApp'] as bool? ?? false, // هل هو تطبيق نظام
        );
      }).toList();
      
      debugPrint('StorageService: Successfully loaded ${results.length} scan results');
      return results;
    } catch (e, stackTrace) {
      debugPrint('StorageService: SharedPreferences failed, trying file fallback: $e');
      debugPrint('StorageService: Stack trace: $stackTrace');
      
      // في حالة فشل SharedPreferences، استخدم تحميل الملفات كبديل
      return await _loadFromFile();
    }
  }

  // دالة التحقق من وجود بيانات الفحص
  static Future<bool> hasScanData() async {
    try {
      debugPrint('StorageService: Checking if scan data exists');
      final prefs = await SharedPreferences.getInstance();
      // التحقق من وجود البيانات (افتراضي: false)
      final hasData = prefs.getBool(_hasScanDataKey) ?? false;
      debugPrint('StorageService: Has scan data: $hasData');
      return hasData;
    } catch (e, stackTrace) {
      debugPrint('StorageService: SharedPreferences failed, trying file fallback: $e');
      debugPrint('StorageService: Stack trace: $stackTrace');
      
      // في حالة فشل SharedPreferences، تحقق من وجود الملف
      try {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$_fileName');
        final exists = await file.exists();
        debugPrint('StorageService: File exists check: $exists');
        return exists;
      } catch (fileError) {
        debugPrint('StorageService: File fallback also failed: $fileError');
        return false;
      }
    }
  }

  // دالة التحقق من وجود تطبيقات النظام في البيانات المحفوظة
  static Future<bool> hasSystemAppsInData() async {
    try {
      debugPrint('StorageService: Checking if saved data includes system apps');
      final results = await loadScanResults();
      if (results == null || results.isEmpty) {
        debugPrint('StorageService: No saved data found');
        return false;
      }
      
      final hasSystemApps = results.any((app) => app.isSystemApp);
      debugPrint('StorageService: Saved data has system apps: $hasSystemApps');
      return hasSystemApps;
    } catch (e) {
      debugPrint('StorageService: Error checking for system apps: $e');
      return false;
    }
  }

  // دالة مسح بيانات الفحص المحفوظة
  static Future<void> clearScanData() async {
    try {
      debugPrint('StorageService: Clearing scan data');
      final prefs = await SharedPreferences.getInstance();
      // حذف بيانات الفحص
      await prefs.remove(_scanDataKey);
      // حذف علامة وجود البيانات
      await prefs.remove(_hasScanDataKey);
      debugPrint('StorageService: Successfully cleared scan data');
    } catch (e, stackTrace) {
      debugPrint('StorageService: SharedPreferences clear failed, trying file fallback: $e');
      debugPrint('StorageService: Stack trace: $stackTrace');
      
      // في حالة فشل SharedPreferences، احذف الملف
      try {
        final directory = await getApplicationDocumentsDirectory();
        final file = File('${directory.path}/$_fileName');
        if (await file.exists()) {
          await file.delete();
          debugPrint('StorageService: Successfully deleted file');
        }
      } catch (fileError) {
        debugPrint('StorageService: File clear also failed: $fileError');
      }
    }
  }

  // دوال النسخ الاحتياطي لحفظ البيانات في الملفات
  static Future<void> _saveToFile(List<AppPermissions> results) async {
    try {
      debugPrint('StorageService: Saving to file as fallback');
      // الحصول على مجلد المستندات
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$_fileName');
      
      // تحويل البيانات إلى تنسيق JSON
      final List<Map<String, dynamic>> serializedResults = results.map((app) {
        return {
          'appName': app.appName,
          'packageName': app.packageName,
          'iconBytes': app.iconBytes?.toList(),
          'grantedPermissions': app.grantedPermissions,
          'allGrantedPermissions': app.allGrantedPermissions,
          'isSystemApp': app.isSystemApp,
        };
      }).toList();

      // كتابة البيانات في الملف
      final jsonString = jsonEncode(serializedResults);
      await file.writeAsString(jsonString);
      debugPrint('StorageService: Successfully saved to file');
    } catch (e, stackTrace) {
      debugPrint('StorageService: Error saving to file: $e');
      debugPrint('StorageService: Stack trace: $stackTrace');
    }
  }

  static Future<List<AppPermissions>?> _loadFromFile() async {
    try {
      debugPrint('StorageService: Loading from file as fallback');
      // الحصول على مجلد المستندات
      final directory = await getApplicationDocumentsDirectory();
      final file = File('${directory.path}/$_fileName');
      
      // التحقق من وجود الملف
      if (!await file.exists()) {
        debugPrint('StorageService: File does not exist');
        return null;
      }

      // قراءة البيانات من الملف
      final jsonString = await file.readAsString();
      final List<dynamic> jsonList = jsonDecode(jsonString);
      
      // تحويل البيانات إلى كائنات AppPermissions
      final results = jsonList.map((json) {
        return AppPermissions(
          appName: json['appName'] as String,
          packageName: json['packageName'] as String,
          iconBytes: json['iconBytes'] != null 
            ? Uint8List.fromList(List<int>.from(json['iconBytes']))
            : null,
          grantedPermissions: List<String>.from(json['grantedPermissions']),
          allGrantedPermissions: List<String>.from(json['allGrantedPermissions']),
          isSystemApp: json['isSystemApp'] as bool? ?? false,
        );
      }).toList();
      
      debugPrint('StorageService: Successfully loaded ${results.length} results from file');
      return results;
    } catch (e, stackTrace) {
      debugPrint('StorageService: Error loading from file: $e');
      debugPrint('StorageService: Stack trace: $stackTrace');
      return null;
    }
  }
}
