import 'package:flutter/foundation.dart';

import '../config/constants.dart';
import '../models/post.dart';

/// Indeks tab navigasi bawah.
class AppTabs {
  static const int home = 0;
  static const int archive = 1;
  static const int buddy = 2;
  static const int notifications = 3;
  static const int profile = 4;
}

/// State UI global: bahasa target terjemahan, filter feed, tab aktif.
class AppState extends ChangeNotifier {
  String _targetLang = AppConstants.defaultTargetLang;
  int _tabIndex = 0;

  final Set<String> selectedCategories = {};
  final Set<String> selectedMajors = {};
  final Set<String> selectedCountries = {};

  // ---------- Bahasa target ----------
  String get targetLang => _targetLang;

  void setTargetLang(String code) {
    if (code == _targetLang || !AppConstants.languages.containsKey(code)) {
      return;
    }
    _targetLang = code;
    notifyListeners();
  }

  // ---------- Tab ----------
  int get tabIndex => _tabIndex;

  void setTab(int i) {
    if (i == _tabIndex) return;
    _tabIndex = i;
    notifyListeners();
  }

  // ---------- Filter feed ----------
  bool get hasFilter =>
      selectedCategories.isNotEmpty ||
      selectedMajors.isNotEmpty ||
      selectedCountries.isNotEmpty;

  void toggleCategory(String v) => _toggle(selectedCategories, v);
  void toggleMajor(String v) => _toggle(selectedMajors, v);
  void toggleCountry(String v) => _toggle(selectedCountries, v);

  void clearFilters() {
    selectedCategories.clear();
    selectedMajors.clear();
    selectedCountries.clear();
    notifyListeners();
  }

  void _toggle(Set<String> set, String v) {
    if (!set.remove(v)) set.add(v);
    notifyListeners();
  }

  /// Dalam satu grup chip = OR, antar grup = AND.
  List<Post> applyFilter(List<Post> posts) => posts.where((p) {
        final c = selectedCategories.isEmpty ||
            selectedCategories.contains(p.category);
        final m = selectedMajors.isEmpty || selectedMajors.contains(p.majorTag);
        final n = selectedCountries.isEmpty ||
            selectedCountries.contains(p.countryTag);
        return c && m && n;
      }).toList();
}
