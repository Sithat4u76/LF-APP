import 'package:flutter_test/flutter_test.dart';
import 'package:dio/dio.dart';
import 'package:nubb_lost_found/data/services/auth_api.dart';
import 'package:nubb_lost_found/data/services/campus_api.dart';

void main() {
  const enabled = bool.fromEnvironment('RUN_LIVE_API');
  const adminToken = String.fromEnvironment('LIVE_ADMIN_TOKEN');
  const reporterToken = String.fromEnvironment('LIVE_REPORTER_TOKEN');
  const claimantToken = String.fromEnvironment('LIVE_CLAIMANT_TOKEN');
  test('live registration requires verification', () async {
    final auth = LaravelAuthApi();
    final unique = DateTime.now().microsecondsSinceEpoch.toString();
    final registered = await auth.register(
      'Test Student',
      'T$unique',
      'test$unique@example.com',
      'password123',
    );
    final token = registered['token'] as String;
    expect(registered['user']['email_verified_at'], isNull);
    expect(registered['user']['student_id'], 'T$unique');
    final api = CampusApi(() => token);
    expect(() => api.list('/reports'), throwsA(isA<ApiFailure>()));
    await auth.logout(token);
    expect(() => auth.me(token), throwsA(isA<ApiFailure>()));
  }, skip: enabled ? false : 'Requires disposable Laravel API');

  test(
    'live reports, profile photo, claims, moderation and private evidence',
    () async {
      final reporterApi = CampusApi(() => reporterToken);
      final claimApi = CampusApi(() => claimantToken);
      final admin = CampusApi(() => adminToken);
      final reportForm = await reporterApi.form(
        {
          'name': 'Test found keys',
          'type': 'found',
          'category': 'keys',
          'location': 'library',
          'event_date': '2025-01-01',
          'description': 'Test',
        },
        'images',
        ['android/app/src/main/res/mipmap-mdpi/ic_launcher.png'],
      );
      final report = await reporterApi.post('/reports', reportForm);
      expect(report['review_status'], 'pending');
      expect((report['images'] as List).length, 1);
      expect(
        (await reporterApi.list(
          '/reports',
        )).any((x) => x['id'] == report['id']),
        isTrue,
      );
      final photo = FormData.fromMap({
        'photo': await MultipartFile.fromFile(
          'android/app/src/main/res/mipmap-mdpi/ic_launcher.png',
        ),
      });
      expect((await reporterApi.post('/me/photo', photo))['has_photo'], isTrue);
      expect((await reporterApi.image('/me/photo')).isNotEmpty, isTrue);
      await admin.patch('/admin/reports/${report['id']}', {
        'status': 'approved',
      });
      final evidence = await claimApi.form(
        {'explanation': 'These are my keys'},
        'evidence',
        ['android/app/src/main/res/mipmap-mdpi/ic_launcher.png'],
      );
      final claim = await claimApi.post(
        '/items/${report['id']}/claims',
        evidence,
      );
      final path =
          '/claims/${claim['id']}/evidence/${(claim['evidence'] as List).first['id']}';
      expect((await claimApi.image(path)).isNotEmpty, isTrue);
      expect(() => reporterApi.image(path), throwsA(isA<ApiFailure>()));
      await admin.patch('/admin/claims/${claim['id']}', {'status': 'approved'});
      expect(
        (await claimApi.list(
          '/claims',
        )).firstWhere((c) => c['id'] == claim['id'])['status'],
        'approved',
      );
      expect((await claimApi.list('/notifications')).isNotEmpty, isTrue);
    },
    skip:
        enabled &&
            adminToken.isNotEmpty &&
            reporterToken.isNotEmpty &&
            claimantToken.isNotEmpty
        ? false
        : 'Requires disposable API and verified test tokens',
  );
}
