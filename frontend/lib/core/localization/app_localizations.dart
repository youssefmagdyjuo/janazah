import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/settings_provider.dart';

class AppLocalizations {
  final Locale locale;
  AppLocalizations(this.locale);

  static const Map<String, Map<String, String>> _localizedValues = {
    'ar': {
      'app_title': 'جنازة',
      'home': 'الرئيسية',
      'dashboard': 'لوحتي',
      'add_janazah': 'إضافة جنازة',
      'add': 'إضافة',
      'prayers_attended': 'صلاة حضّرتها',
      'burials_attended': 'دفن حضّرته',
      'qirat_balance': 'رصيد قراريط',
      'member_active': 'عضو نشط',
      'unregistered': 'غير مسجل',
      'settings': 'الإعدادات',
      'dark_mode': 'الوضع الداكن',
      'language': 'اللغة',
      'logout': 'تسجيل الخروج',
      'mosque_nav': 'التوجيه إلى المسجد',
      'attended_prayer': 'حضرت الصلاة',
      'attended_burial': 'حضرت الدفن',
      'attendance_confirmed': 'تم تسجيل الحضور',
      // Form fields
      'deceased_name': 'اسم المتوفى',
      'mosque_name': 'اسم المسجد',
      'burial_place': 'مكان الدفن (المقابر)',
      'prayer_time': 'وقت صلاة الجنازة',
      'notes': 'ملاحظات إضافية',
      'submit': 'نشر الجنازة',
      'language_name': 'العربية',
      'hadith': '«مَنْ شَهِدَ الْجَنَازَةَ حَتَّى يُصَلَّى عَلَيْهَا فَلَهُ قِيرَاطٌ، وَمَنْ شَهِدَهَا حَتَّى تُدْفَنَ فَلَهُ قِيرَاطَانِ»',
      'hadith_narrator': 'رواه البخاري ومسلم',
      'recent_activity': 'النشاط الأخير',
      'contributed_janazahs': 'الجنازات المساهم بها',
      'no_janazahs': 'لم تقم بإضافة جنازات بعد.',
      'cemetery': 'المقابر',
      'success': 'تم بنجاح',
      'success_add': 'تمت إضافة الجنازة بنجاح وحصلت على +1 قيراط!',
      'close': 'إغلاق',
      'all_mosques': 'كل المساجد',
      'janazah_only': 'جنازة فقط',
      'search_placeholder': 'ابحث عن مسجد أو صلاة جنازة...',
      'notes_label': 'ملاحظات',
      'direction_ mosque': 'موقع صلاة الجنازة',
      'direction_burial': 'موقع الدفن',
      'time_prayer_label': 'وقت صلاة الجنازة',
      // Filter chips
      'filter_janazah': 'الجنائز',
      'filter_all': 'كل المساجد',
      'filter_nearest': 'الأقرب',
    },
    'en': {
      'app_title': 'Janazah',
      'home': 'Home',
      'dashboard': 'Dashboard',
      'add_janazah': 'Add Janazah',
      'add': 'Add',
      'prayers_attended': 'Prayers Attended',
      'burials_attended': 'Burials Attended',
      'qirat_balance': 'Qirat Balance',
      'member_active': 'Active Member',
      'unregistered': 'Unregistered',
      'settings': 'Settings',
      'dark_mode': 'Dark Mode',
      'language': 'Language',
      'logout': 'Logout',
      'mosque_nav': 'Directions to Mosque',
      'attended_prayer': 'Attended Prayer',
      'attended_burial': 'Attended Burial',
      'attendance_confirmed': 'Attendance Confirmed',
      // Form fields
      'deceased_name': 'Deceased Name',
      'mosque_name': 'Mosque Name',
      'burial_place': 'Burial Place (Cemetery)',
      'prayer_time': 'Funeral Prayer Time',
      'notes': 'Additional Notes',
      'submit': 'Publish Janazah',
      'language_name': 'English',
      'hadith': '"Whoever attends the funeral until the prayer is offered will have a Qirat, and whoever attends until the burial is completed will have two Qirats."',
      'hadith_narrator': 'Narrated by Al-Bukhari and Muslim',
      'recent_activity': 'Recent Activity',
      'contributed_janazahs': 'Contributed Janazahs',
      'no_janazahs': 'You have not added any janazahs yet.',
      'cemetery': 'Cemetery',
      'success': 'Success',
      'success_add': 'Janazah added successfully and you earned +1 Qirat!',
      'close': 'Close',
      'all_mosques': 'All Mosques',
      'janazah_only': 'Janazah Only',
      'search_placeholder': 'Search mosque or funeral prayer...',
      'notes_label': 'Notes',
      'direction_ mosque': 'Mosque Location',
      'direction_burial': 'Burial Location',
      'time_prayer_label': 'Funeral Prayer Time',
      // Filter chips
      'filter_janazah': 'Janazahs',
      'filter_all': 'All Mosques',
      'filter_nearest': 'Nearest',
    }
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ?? key;
  }
}

final localizationsProvider = Provider<AppLocalizations>((ref) {
  final settings = ref.watch(settingsProvider);
  return AppLocalizations(settings.locale);
});
