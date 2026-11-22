import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nubb_lost_found/app/app.dart';
import 'package:nubb_lost_found/app/state.dart';
import 'widget_test.dart' show FakeAuthApi, FakeStore, FakeCampus;

void main() {
  testWidgets('unverified users must verify before reaching home', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarded', true);
    final fake = FakeAuthApi();
    fake.user['email_verified_at'] = null;
    final auth = AuthProvider(prefs, api: fake, tokenStore: FakeStore());
    await tester.pumpWidget(
      App(
        key: UniqueKey(),
        prefs: prefs,
        authOverride: auth,
        campusOverride: FakeCampus(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'student@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'password123');
    await tester.ensureVisible(find.text('Sign In').first);
    await tester.tap(find.text('Sign In').first);
    await tester.pumpAndSettle();
    expect(find.text('Verify your email'), findsOneWidget);
    expect(find.text('Quick actions'), findsNothing);
    fake.user['email_verified_at'] = '2026-01-01T00:00:00Z';
    await tester.tap(find.text('I have verified my email'));
    await tester.pumpAndSettle();
    expect(find.text('Quick actions'), findsOneWidget);
  });
}
