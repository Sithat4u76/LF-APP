import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nubb_lost_found/app/app.dart';
import 'package:nubb_lost_found/app/state.dart';
import 'package:nubb_lost_found/data/mock.dart';
import 'package:nubb_lost_found/data/services/auth_api.dart';
import 'package:nubb_lost_found/data/services/campus_api.dart';

class FakeAuthApi implements AuthApi {
  bool fail = false;
  int logouts = 0;
  final user = <String, dynamic>{
    'name': 'Student',
    'student_id': 'S1',
    'email': 'student@example.com',
    'email_verified_at': '2026-01-01T00:00:00Z',
  };
  @override
  Future<Map<String, dynamic>> login(String email, String password) async {
    if (fail) throw const ApiFailure('invalid');
    return {'token': 'test-token', 'user': user};
  }

  @override
  Future<Map<String, dynamic>> register(
    String name,
    String id,
    String email,
    String password,
  ) => login(email, password);
  @override
  Future<Map<String, dynamic>> me(String token) async => user;
  @override
  Future<void> forgot(String email) async {}
  @override
  Future<void> resend(String token) async {}
  @override
  Future<void> logout(String token) async {
    logouts++;
  }
}

class FakeStore implements TokenStore {
  String? token;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async {
    token = value;
  }

  @override
  Future<void> delete() async {
    token = null;
  }
}

class FakeCampus extends CampusApi {
  FakeCampus() : super(() => 'test-token');
  final List<String> deletedPaths = [];
  final List<Map<String, dynamic>> patchedBodies = [];
  @override
  Future<List<dynamic>> list(String path) async => [];
  @override
  Future<Map<String, dynamic>> getMap(String path) async => {
    'categories': ['electronics'],
    'locations': ['library'],
  };
  @override
  Future<void> delete(String path) async {
    deletedPaths.add(path);
  }

  @override
  Future<Map<String, dynamic>> patch(String path, dynamic body) async {
    patchedBodies.add(Map<String, dynamic>.from(body as Map));
    return patchedBodies.last;
  }
}

void main() {
  test('search, type, category and sort operate locally on loaded items', () {
    final s = SearchProvider();
    s.setQuery('wallet');
    expect(s.filter(sampleItems).single.name, 'Black Wallet');
    s.setQuery('');
    s.setType('lost');
    s.setCategory('keys');
    expect(s.filter(sampleItems).single.name, 'House Keys');
    s.reset();
    s.apply(
      newType: 'all',
      newCategory: 'all',
      newLocation: 'all',
      newSort: 'oldest',
    );
    expect(s.filter(sampleItems).first.name, 'Laptop Charger');
  });
  test(
    'authentication persists only when selected and revokes on logout',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final api = FakeAuthApi(), store = FakeStore();
      final auth = AuthProvider(prefs, api: api, tokenStore: store);
      api.fail = true;
      expect(() => auth.login('bad', 'bad', true), throwsA(isA<ApiFailure>()));
      await Future<void>.delayed(Duration.zero);
      expect(auth.authenticated, false);
      api.fail = false;
      await auth.login('student@example.com', 'password123', true);
      expect(store.token, 'test-token');
      expect(auth.authenticated, true);
      await auth.logout();
      expect(store.token, isNull);
      expect(api.logouts, 1);
      expect(auth.authenticated, false);
      await auth.login('student@example.com', 'password123', false);
      expect(store.token, isNull);
    },
  );
  testWidgets('onboarding and API sign in reach home', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final auth = AuthProvider(
      prefs,
      api: FakeAuthApi(),
      tokenStore: FakeStore(),
    );
    await tester.pumpWidget(
      App(
        key: UniqueKey(),
        prefs: prefs,
        authOverride: auth,
        campusOverride: FakeCampus(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.ensureVisible(find.text('Sign In').first);
    await tester.tap(find.text('Sign In').first);
    await tester.pumpAndSettle();
    expect(find.text('Quick actions'), findsOneWidget);
  });
  test('language preference persists', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = FakeCampus();
    final locale = LocaleProvider(prefs, api: api);
    await locale.setLocale('km');
    expect(locale.locale.languageCode, 'km');
    expect(prefs.getString('locale'), 'km');
    expect(api.patchedBodies.single['locale'], 'km');
  });
  test('API helpers parse evidence, userId, reviewMessage, errors and deletion', () async {
    expect(
      extractApiErrorMessage({
        'message': 'Validation failed',
        'errors': {
          'email': ['The email has already been taken.'],
        },
      }),
      'The email has already been taken.',
    );
    final item = itemFromApi({
      'id': 7,
      'user_id': 42,
      'name': 'Blue Backpack',
      'category': 'bags',
      'location': 'library',
      'event_date': '2026-01-10',
      'description': 'Found near reading area',
      'type': 'found',
      'review_status': 'rejected',
      'review_message': 'Please add clearer details.',
      'item_status': 'available',
      'images': [
        {'id': 11},
      ],
    });
    expect(item.userId, '42');
    expect(item.reviewMessage, 'Please add clearer details.');
    expect(item.images, ['/items/7/images/11']);

    final claim = claimFromApi({
      'id': 9,
      'item': {
        'id': 7,
        'name': 'Blue Backpack',
        'category': 'bags',
        'location': 'library',
        'event_date': '2026-01-10',
        'description': 'Found near reading area',
        'type': 'found',
      },
      'created_at': '2026-01-11T10:00:00Z',
      'explanation': 'Has my student tag inside',
      'status': 'pending',
      'evidence': [
        {'id': 21},
      ],
    });
    expect(claim.evidence, ['/claims/9/evidence/21']);

    final api = FakeCampus();
    final reports = ReportProvider(api);
    reports.reports.add(item);
    await reports.delete('7');
    expect(api.deletedPaths, ['/reports/7']);
    expect(reports.reports, isEmpty);
  });
}
