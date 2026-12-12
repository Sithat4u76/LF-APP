import 'dart:async';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models.dart';
import '../data/services/campus_api.dart';
import '../data/services/auth_api.dart';
import '../data/services/push_notifications.dart';

class AuthProvider extends ChangeNotifier {
  AuthProvider(this.prefs, {AuthApi? api, TokenStore? tokenStore})
    : api = api ?? LaravelAuthApi(),
      tokenStore = tokenStore ?? const SecureTokenStore(),
      onboarded = prefs.getBool('onboarded') ?? false;
  final SharedPreferences prefs;
  final AuthApi api;
  final TokenStore tokenStore;
  bool authenticated = false, onboarded;
  String? token;
  Map<String, dynamic>? user;
  String? restoreError;
  bool verificationSent = true;
  bool get verified => user?['email_verified_at'] != null;
  String? get currentUserId => user?['id']?.toString();
  void updateUserFields(Map<String, dynamic> fields) {
    if (user == null) {
      return;
    }
    user = {...user!, ...fields};
    notifyListeners();
  }
  Future<void> refreshUser() async {
    user = await api.me(token!);
    notifyListeners();
  }

  Future<void> resendVerification() async {
    await api.resend(token!);
    verificationSent = true;
    notifyListeners();
  }

  Future<void> restore() async {
    try {
      final saved = await tokenStore.read();
      if (saved == null) return;
      user = await api.me(saved);
      token = saved;
      authenticated = true;
      _registerPushToken(saved);
    } on ApiFailure catch (e) {
      if (e.kind == 'unauthorized') {
        await tokenStore.delete();
      } else {
        restoreError = e.kind;
      }
    } catch (_) {
      restoreError = 'network';
    }
    notifyListeners();
  }

  Future<void> finishOnboarding() async {
    onboarded = true;
    await prefs.setBool('onboarded', true);
    notifyListeners();
  }

  Future<void> login(String email, String password, bool remember) async {
    final response = await api.login(email, password);
    await _accept(response, remember);
  }

  Future<void> register(
    String name,
    String studentId,
    String email,
    String password,
  ) async {
    final response = await api.register(name, studentId, email, password);
    await _accept(response, false);
  }

  Future<void> _accept(Map<String, dynamic> response, bool remember) async {
    verificationSent = response['verification_sent'] != false;
    final newToken = response['token'] as String;
    final newUser = Map<String, dynamic>.from(response['user'] as Map);
    if (remember) {
      await tokenStore.write(newToken);
    } else {
      await tokenStore.delete();
    }
    token = newToken;
    user = newUser;
    authenticated = true;
    restoreError = null;
    await prefs.remove('auth'); // remove obsolete demo flag
    notifyListeners();
    _registerPushToken(newToken);
  }

  Future<void> logout() async {
    final currentToken = token;
    if (currentToken != null) {
      try {
        await PushNotifications.instance.unregisterDevice(currentToken);
      } on Exception catch (error) {
        debugPrint('Could not unregister FCM device token: $error');
      }
    }
    if (currentToken != null) await api.logout(currentToken);
    await tokenStore.delete();
    token = null;
    user = null;
    authenticated = false;
    notifyListeners();
  }

  void _registerPushToken(String authToken) {
    unawaited(_registerPushTokenSafely(authToken));
  }

  Future<void> _registerPushTokenSafely(String authToken) async {
    try {
      await PushNotifications.instance.registerDevice(authToken);
    } on Exception catch (error) {
      debugPrint('Could not register FCM device token: $error');
    }
  }
}

class LocaleProvider extends ChangeNotifier {
  LocaleProvider(this.prefs, {this.api})
    : locale = Locale(prefs.getString('locale') ?? 'en');
  final SharedPreferences prefs;
  final CampusApi? api;
  Locale locale;
  Future<void> setLocale(String lang) async {
    locale = Locale(lang);
    notifyListeners();
    await prefs.setString('locale', lang);
    final currentApi = api;
    if (currentApi != null && (currentApi.token()?.isNotEmpty ?? false)) {
      try {
        await currentApi.patch('/me', {'locale': lang});
      } catch (_) {}
    }
  }
}

class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this.api);
  final CampusApi api;
  String name = '', studentId = '', email = '';
  Uint8List? photoBytes;
  void update(String n, String id, String? p) {
    name = n;
    studentId = id;
    photoBytes = null;
    notifyListeners();
  }

  void setEmail(String value) {
    email = value;
    notifyListeners();
  }

  Future<void> loadPhoto(bool hasPhoto) async {
    if (!hasPhoto) {
      photoBytes = null;
      notifyListeners();
      return;
    }
    try {
      photoBytes = Uint8List.fromList(await api.image('/me/photo'));
    } catch (_) {
      photoBytes = null;
    }
    notifyListeners();
  }

  Future<void> uploadPhoto(String path) async {
    final form = await api.form({}, 'unused', []);
    final file = XFile(path);
    form.files.add(
      MapEntry(
        'photo',
        MultipartFile.fromBytes(await file.readAsBytes(), filename: file.name),
      ),
    );
    await api.post('/me/photo', form);
    await loadPhoto(true);
  }

  Future<void> save(String n, String id) async {
    final result = await api.patch('/me', {'name': n, 'student_id': id});
    name = result['name'] as String;
    studentId = result['student_id'] as String;
    notifyListeners();
  }
}

class ItemProvider extends ChangeNotifier {
  ItemProvider(this.api);
  final CampusApi api;
  final List<CampusItem> items = [];
  Future<void> load() async {
    final data = await api.list('/items');
    items
      ..clear()
      ..addAll(
        data.map((v) => itemFromApi(Map<String, dynamic>.from(v as Map))),
      );
    notifyListeners();
  }

  CampusItem? byId(String id) {
    for (final i in items) {
      if (i.id == id) return i;
    }
    return null;
  }
}

class LookupProvider extends ChangeNotifier {
  LookupProvider(this.api);
  final CampusApi api;
  List<String> categories = [];
  List<String> locations = [];

  Future<void> load() async {
    final data = await api.getMap('/lookups');
    categories = (data['categories'] as List).cast<String>();
    locations = (data['locations'] as List).cast<String>();
    notifyListeners();
  }
}

class SearchProvider extends ChangeNotifier {
  String query = '',
      type = 'all',
      category = 'all',
      location = 'all',
      sort = 'newest';
  DateTime? start, end;
  void setQuery(String v) {
    query = v;
    notifyListeners();
  }

  void setType(String v) {
    type = v;
    notifyListeners();
  }

  void setCategory(String v) {
    category = v;
    notifyListeners();
  }

  void apply({
    required String newType,
    required String newCategory,
    required String newLocation,
    required String newSort,
    DateTime? from,
    DateTime? to,
  }) {
    type = newType;
    category = newCategory;
    location = newLocation;
    sort = newSort;
    start = from;
    end = to;
    notifyListeners();
  }

  void reset() {
    query = '';
    type = 'all';
    category = 'all';
    location = 'all';
    sort = 'newest';
    start = null;
    end = null;
    notifyListeners();
  }

  List<CampusItem> filter(List<CampusItem> source) {
    final q = query.toLowerCase().trim();
    final result = source
        .where(
          (i) =>
              (q.isEmpty ||
                  '${i.name} ${i.description}'.toLowerCase().contains(q)) &&
              (type == 'all' || i.type == type) &&
              (category == 'all' || i.category == category) &&
              (location == 'all' || i.location == location) &&
              (start == null || !i.date.isBefore(start!)) &&
              (end == null ||
                  i.date.isBefore(end!.add(const Duration(days: 1)))),
        )
        .toList();
    result.sort(
      (a, b) => sort == 'az'
          ? a.name.compareTo(b.name)
          : sort == 'oldest'
          ? a.date.compareTo(b.date)
          : b.date.compareTo(a.date),
    );
    return result;
  }
}

class ReportProvider extends ChangeNotifier {
  ReportProvider(this.api);
  final CampusApi api;
  final List<CampusItem> reports = [];
  Future<void> load() async {
    final data = await api.list('/reports');
    reports
      ..clear()
      ..addAll(
        data.map((v) => itemFromApi(Map<String, dynamic>.from(v as Map))),
      );
    notifyListeners();
  }

  Future<void> submit(CampusItem item) async {
    final d = item.date;
    final form = await api.form(
      {
        'name': item.name,
        'type': item.type,
        'category': item.category,
        'location': item.location,
        'event_date':
            '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}',
        'description': item.description,
      },
      'images',
      item.images,
    );
    final result = await api.post('/reports', form);
    reports.insert(0, itemFromApi(result));
    notifyListeners();
  }

  Future<void> delete(String id) async {
    await api.delete('/reports/$id');
    reports.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  CampusItem? byId(String id) {
    for (final i in reports) {
      if (i.id == id) return i;
    }
    return null;
  }
}

class ClaimProvider extends ChangeNotifier {
  ClaimProvider(this.api);
  final CampusApi api;
  final List<Claim> claims = [];
  Future<void> load() async {
    final data = await api.list('/claims');
    claims
      ..clear()
      ..addAll(
        data.map((v) => claimFromApi(Map<String, dynamic>.from(v as Map))),
      );
    notifyListeners();
  }

  Future<void> submit(
    CampusItem item,
    String explanation,
    String extra,
    List<String> images,
  ) async {
    final form = await api.form(
      {'explanation': explanation, 'additional_details': extra},
      'evidence',
      images,
    );
    final result = await api.post('/items/${item.id}/claims', form);
    claims.insert(0, claimFromApi(result));
    notifyListeners();
  }

  Claim? byId(String id) {
    for (final claim in claims) {
      if (claim.id == id) return claim;
    }
    return null;
  }
}

class NotificationProvider extends ChangeNotifier {
  NotificationProvider(this.api);
  final CampusApi api;
  final List<AppNotice> notices = [];
  Future<void> load() async {
    final data = await api.list('/notifications');
    notices
      ..clear()
      ..addAll(
        data.map(
          (v) => AppNotice(
            v['message'] as String,
            (v['created_at'] as String).substring(0, 10),
            read: v['read_at'] != null,
            id: v['id'].toString(),
          ),
        ),
      );
    notifyListeners();
  }

  Future<void> markAll() async {
    await api.action('/notifications/read-all');
    for (final n in notices) {
      n.read = true;
    }
    notifyListeners();
  }

  Future<void> mark(AppNotice n) async {
    await api.action('/notifications/${n.id}/read');
    n.read = true;
    notifyListeners();
  }
}

class HomeProvider extends ChangeNotifier {}
