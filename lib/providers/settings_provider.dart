import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  bool _isDark = false;
  String _language = 'fr';

  bool get isDark => _isDark;
  String get language => _language;

  // Libellés selon la langue active
  Map<String, String> get labels =>
      _translations[_language] ?? _translations['fr']!;

  SettingsProvider() {
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    _isDark = prefs.getBool('isDark') ?? false;
    _language = prefs.getString('language') ?? 'fr';
    notifyListeners();
  }

  Future<void> toggleTheme() async {
    _isDark = !_isDark;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('isDark', _isDark);
    notifyListeners();
  }

  Future<void> setLanguage(String lang) async {
    _language = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', lang);
    notifyListeners();
  }

  static const Map<String, Map<String, String>> _translations = {
    'fr': {
      'home': 'Accueil',
      'audios': 'Audios',
      'downloads': 'Hors ligne',
      'settings': 'Paramètres',
      'tafsir': 'Tafsir',
      'categories': 'Catégories',
      'search': 'Rechercher...',
      'featured': '✦ En vedette',
      'recent': 'Récents',
      'download_hint': 'Télécharger pour écouter hors ligne',
      'no_downloads': 'Aucun téléchargement',
      'no_downloads_sub': 'Les audios téléchargés apparaîtront ici',
      'dark_mode': 'Mode nuit',
      'language': 'Langue',
      'sheikh_name': 'Cheikh Badamassi',
      'sheikh_sub': 'Savant islamique',
      'plays': 'écoutes',
      'stream_only': 'Tafsir — écoute directe',
      'download_required': 'Téléchargement requis',
      'playing': 'En lecture',
      'see_all': 'Voir tout',
    },
    'ar': {
      'home': 'الرئيسية',
      'audios': 'الصوتيات',
      'downloads': 'بدون إنترنت',
      'settings': 'الإعدادات',
      'tafsir': 'التفسير',
      'categories': 'الأقسام',
      'search': 'بحث...',
      'featured': '✦ مميز',
      'recent': 'الأحدث',
      'download_hint': 'حمّل للاستماع بدون إنترنت',
      'no_downloads': 'لا توجد تنزيلات',
      'no_downloads_sub': 'ستظهر الملفات المحملة هنا',
      'dark_mode': 'الوضع الليلي',
      'language': 'اللغة',
      'sheikh_name': 'الشيخ بدماسي',
      'sheikh_sub': 'عالم إسلامي',
      'plays': 'مشاهدة',
      'stream_only': 'التفسير — استماع مباشر',
      'download_required': 'يتطلب التحميل',
      'playing': 'يُشغَّل الآن',
      'see_all': 'عرض الكل',
    },
    'en': {
      'home': 'Home',
      'audios': 'Audios',
      'downloads': 'Offline',
      'settings': 'Settings',
      'tafsir': 'Tafsir',
      'categories': 'Categories',
      'search': 'Search...',
      'featured': '✦ Featured',
      'recent': 'Recent',
      'download_hint': 'Download to listen offline',
      'no_downloads': 'No downloads yet',
      'no_downloads_sub': 'Downloaded audios will appear here',
      'dark_mode': 'Night mode',
      'language': 'Language',
      'sheikh_name': 'Cheikh Badamassi',
      'sheikh_sub': 'Islamic scholar',
      'plays': 'plays',
      'stream_only': 'Tafsir — direct streaming',
      'download_required': 'Download required',
      'playing': 'Now playing',
      'see_all': 'See all',
    },
    'ha': {
      'home': 'Gida',
      'audios': 'Sauti',
      'downloads': 'Ba internet',
      'settings': 'Saituna',
      'tafsir': 'Tafsiri',
      'categories': 'Rukunoni',
      'search': 'Nema...',
      'featured': '✦ Na Musamman',
      'recent': 'Na Kwanan nan',
      'download_hint': 'Zazzage don sauraro ba tare da intanet ba',
      'no_downloads': 'Babu zazzage',
      'no_downloads_sub': 'Fayilolin da aka zazzage za su bayyana nan',
      'dark_mode': 'Yanayin dare',
      'language': 'Harshe',
      'sheikh_name': 'Cheikh Badamassi',
      'sheikh_sub': 'Malamin Musulunci',
      'plays': 'sauraro',
      'stream_only': 'Tafsiri — sauraro kai tsaye',
      'download_required': 'Ana buƙatar zazzage',
      'playing': 'Ana kunna yanzu',
      'see_all': 'Duba duka',
    },
  };
}
