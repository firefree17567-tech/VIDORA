import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../models.dart';
import 'settings_service.dart';

class HistoryService extends ChangeNotifier {
  HistoryService._();
  static final HistoryService i = HistoryService._();

  List<String> searches = [];
  List<VisitEntry> visits = [];

  Future<void> load() async {
    final p = Settings.i.prefs;
    searches = p.getStringList('searches') ?? [];
    try {
      final raw = p.getString('visits');
      if (raw != null) {
        visits = (jsonDecode(raw) as List).map((e) => VisitEntry.fromJson(e)).toList();
      }
    } catch (_) {
      visits = [];
    }
  }

  Future<void> addSearch(String q) async {
    searches.removeWhere((e) => e.toLowerCase() == q.toLowerCase());
    searches.insert(0, q);
    if (searches.length > 30) searches = searches.sublist(0, 30);
    await Settings.i.prefs.setStringList('searches', searches);
    notifyListeners();
  }

  Future<void> removeSearch(String q) async {
    searches.remove(q);
    await Settings.i.prefs.setStringList('searches', searches);
    notifyListeners();
  }

  Future<void> clearSearches() async {
    searches = [];
    await Settings.i.prefs.remove('searches');
    notifyListeners();
  }

  Future<void> addVisit(String title, String url, Plat p) async {
    if (url.isEmpty || url == 'about:blank') return;
    visits.removeWhere((e) => e.url == url);
    visits.insert(0, VisitEntry(title.isEmpty ? url : title, url, p, DateTime.now()));
    if (visits.length > 100) visits = visits.sublist(0, 100);
    await Settings.i.prefs.setString('visits', jsonEncode(visits.map((e) => e.toJson()).toList()));
    notifyListeners();
  }

  Future<void> clearVisits() async {
    visits = [];
    await Settings.i.prefs.remove('visits');
    notifyListeners();
  }
}
