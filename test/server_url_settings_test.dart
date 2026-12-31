import 'dart:async';
import 'dart:io';

import 'package:expiry_tracker/screens/server_settings_screen.dart';
import 'package:expiry_tracker/services/pocketbase_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

const oldUrl = 'http://192.168.100.46:8090';
const funnel = 'https://oneplus-enchilada.tailb36676.ts.net';

class _FailingPreferences extends Fake implements SharedPreferences {
  final bool throwInstead;
  final values = <String, String>{'pocketbase_server_url': oldUrl};
  var writes = 0;
  _FailingPreferences(this.throwInstead);
  @override
  String? getString(String key) => values[key];
  @override
  Future<bool> setString(String key, String value) async {
    values[key] = value;
    writes++;
    if (writes == 1) {
      if (throwInstead) throw const FileSystemException('test-only disk error');
      return false;
    }
    return true;
  }
}

void main() {
  test('Platform and connectivity errors are short Bulgarian messages without native diagnostics', () {
    for (final error in [
      PlatformException(
        code: 'native_error',
        message:
            'java.lang.NoSuchMethodError SharedPreferencesApiRegistrar.getAll',
      ),
      TimeoutException('network timeout'),
      const SocketException('test network offline'),
    ]) {
      final message = PocketBaseService.serverSettingsErrorMessage(error);
      expect(message.length, lessThan(150));
      expect(message, isNot(contains('java.lang')));
      expect(message, isNot(contains('PlatformException')));
      expect(message, isNot(contains('getAll')));
    }
  });
  testWidgets(
    'Native plugin error shows friendly text and keeps settings editable',
    (tester) async {
      final previous = PocketBaseService.pb;
      await tester.pumpWidget(
        MaterialApp(
          home: ServerSettingsScreen(
            saveServerUrl: (_) async {
              throw PlatformException(
                code: 'native_error',
                message: 'java.lang.NoSuchMethodError SharedPreferencesApiRegistrar.getAll',
              );
            },
          ),
        ),
      );
      await tester.ensureVisible(find.text('Провери и запази'));
      await tester.tap(find.text('Провери и запази'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Настройките не могат да бъдат записани'),
        findsOneWidget,
      );
      expect(find.textContaining('java.lang'), findsNothing);
      expect(find.textContaining('Връзката е успешна'), findsNothing);
      expect(PocketBaseService.pb, same(previous));
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  late PocketBase original;
  setUp(() {
    original = PocketBaseService.pb;
    SharedPreferences.setMockInitialValues({
      'pocketbase_server_url': oldUrl,
      'local_draft_evidence': 'keep me',
    });
    PocketBaseService.pb = PocketBase(oldUrl);
    PocketBaseService.pb.authStore.save(
      'previous-session',
      RecordModel.fromJson({'id': 'employee'}),
    );
  });
  tearDown(() => PocketBaseService.pb = original);

  for (final throwing in [false, true]) {
    test(
      'Storage failure $throwing restores preference without changing auth',
      () async {
        final preferences = _FailingPreferences(throwing);
        final previous = PocketBaseService.pb;
        final client = MockClient(
          (_) async => http.Response('{"code":200}', 200),
        );
        await expectLater(
          PocketBaseService.saveServerUrl(
            funnel,
            preferences: preferences,
            healthClient: client,
          ),
          throwsA(anyOf(isA<StateError>(), isA<FileSystemException>())),
        );
        expect(preferences.getString('pocketbase_server_url'), oldUrl);
        expect(PocketBaseService.pb, same(previous));
        expect(previous.authStore.token, 'previous-session');
        client.close();
      },
    );
  }

  test(
    'Equivalent HTTPS origin with explicit default port retains session',
    () async {
      final previous = PocketBase(funnel);
      previous.authStore.save('previous-session', null);
      PocketBaseService.pb = previous;
      final client = MockClient(
        (_) async => http.Response('{"code":200}', 200),
      );
      await PocketBaseService.saveServerUrl(
        '$funnel:443/',
        healthClient: client,
      );
      expect(PocketBaseService.pb, same(previous));
      expect(previous.authStore.token, 'previous-session');
      expect(
        (await SharedPreferences.getInstance()).getString(
          'pocketbase_server_url',
        ),
        '$funnel:443',
      );
      client.close();
    },
  );

  for (final entry in {
    '192.168.100.46': oldUrl,
    oldUrl: oldUrl,
    'http://100.64.12.34:8090': 'http://100.64.12.34:8090',
    funnel: funnel,
    '$funnel:8443': '$funnel:8443',
    '$funnel:443': '$funnel:443',
    '$funnel/': funnel,
    '  $funnel  ': funnel,
    'http://localhost:12345': 'http://localhost:12345',
  }.entries) {
    test('Normalize ${entry.key}', () {
      expect(PocketBaseService.normalizeServerUrl(entry.key), entry.value);
    });
  }
  for (final invalid in [
    '',
    ' ',
    'not-a-url',
    'example.com',
    '192.168.1.999',
    '192.168.1.01',
    'ftp://example.com',
    'javascript:alert(1)',
    'file:///tmp/db',
    'https://user:password@example.com',
    'https://@example.com',
    '$funnel?x=1',
    '$funnel?',
    '$funnel#x',
    '$funnel#',
    '$funnel/path',
    '$funnel/..',
    '$funnel/%2e%2e',
    '$funnel//',
    '$funnel:0',
    '$funnel:65536',
    '$funnel:',
    '$funnel:abc',
    'https://exa mple.com',
    'https://example.com\\evil',
    'https://%65xample.com',
    'http://127.1',
    'http://999.0.0.1',
  ]) {
    test('Reject unsafe/invalid URL: $invalid', () {
      expect(
        () => PocketBaseService.normalizeServerUrl(invalid),
        throwsFormatException,
      );
    });
  }

  for (final input in [
    '192.168.100.46',
    oldUrl,
    funnel,
    '$funnel:8443',
    '$funnel:443',
  ]) {
    test(
      'Health before save; persistence, session and restart: $input',
      () async {
        final normalized = PocketBaseService.normalizeServerUrl(input);
        final previous = PocketBaseService.pb;
        final ready = Completer<http.Response>();
        var requests = 0;
        final client = MockClient((request) async {
          requests++;
          expect(request.method, 'GET');
          expect(request.url, Uri.parse('$normalized/api/health'));
          expect(request.followRedirects, isFalse);
          expect(request.headers.containsKey('authorization'), isFalse);
          return ready.future;
        });
        final saving = PocketBaseService.saveServerUrl(
          input,
          healthClient: client,
        );
        await Future<void>.delayed(Duration.zero);
        expect(PocketBaseService.pb, same(previous));
        expect(PocketBaseService.pb.authStore.token, 'previous-session');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('pocketbase_server_url'), oldUrl);
        ready.complete(http.Response('{"code":200}', 200));
        await saving;
        expect(requests, 1);
        expect(prefs.getString('pocketbase_server_url'), normalized);
        expect(prefs.getString('local_draft_evidence'), 'keep me');
        expect(PocketBaseService.pb.baseURL, normalized);
        if (normalized == oldUrl) {
          expect(PocketBaseService.pb, same(previous));
          expect(previous.authStore.token, 'previous-session');
        } else {
          expect(previous.authStore.token, isEmpty);
          expect(PocketBaseService.pb.authStore.token, isEmpty);
        }
        await PocketBaseService.initialize();
        expect(PocketBaseService.pb.baseURL, normalized);
        client.close();
      },
    );
  }

  for (final failure in [
    'http',
    'redirect',
    'json',
    'code',
    'network',
    'timeout',
  ]) {
    test(
      'Failed health $failure retains active URL, stored URL and auth',
      () async {
        final previous = PocketBaseService.pb;
        final client = MockClient((request) async {
          switch (failure) {
            case 'http':
              return http.Response('{"code":503}', 503);
            case 'redirect':
              return http.Response(
                '',
                302,
                headers: {'location': '$funnel/other'},
              );
            case 'json':
              return http.Response('<html>not PocketBase</html>', 200);
            case 'code':
              return http.Response('{"code":500}', 200);
            case 'network':
              throw const SocketException('offline');
            default:
              return Completer<http.Response>().future;
          }
        });
        await expectLater(
          PocketBaseService.saveServerUrl(
            funnel,
            healthClient: client,
            healthTimeout: const Duration(milliseconds: 20),
          ),
          throwsA(anyOf(isA<Exception>(), isA<StateError>())),
        );
        expect(PocketBaseService.pb, same(previous));
        expect(previous.authStore.token, 'previous-session');
        final prefs = await SharedPreferences.getInstance();
        expect(prefs.getString('pocketbase_server_url'), oldUrl);
        expect(prefs.getString('local_draft_evidence'), 'keep me');
        client.close();
      },
    );
  }

  test(
    'Invalid input does not issue health request or modify settings',
    () async {
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response('{"code":200}', 200);
      });
      await expectLater(
        PocketBaseService.saveServerUrl(
          'https://user:secret@example.com',
          healthClient: client,
        ),
        throwsFormatException,
      );
      expect(requests, 0);
      expect(
        (await SharedPreferences.getInstance()).getString(
          'pocketbase_server_url',
        ),
        oldUrl,
      );
      client.close();
    },
  );

  test(
    'Legacy override wins over build default; startup preserves all saved data',
    () async {
      await PocketBaseService.initialize();
      expect(PocketBaseService.pb.baseURL, oldUrl);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('pocketbase_server_url'), oldUrl);
      expect(prefs.getString('local_draft_evidence'), 'keep me');
    },
  );
  test('Without saved override startup uses POCKETBASE_URL', () async {
    SharedPreferences.setMockInitialValues({'local_draft_evidence': 'keep me'});
    await PocketBaseService.initialize();
    expect(
      PocketBaseService.pb.baseURL,
      PocketBaseService.normalizeServerUrl(PocketBaseService.defaultServerUrl),
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('pocketbase_server_url'), isFalse);
    expect(prefs.getString('local_draft_evidence'), 'keep me');
  });
  test(
    'Invalid legacy override is retained for correction but never activated',
    () async {
      SharedPreferences.setMockInitialValues({
        'pocketbase_server_url': 'https://user:secret@example.com',
      });
      await PocketBaseService.initialize();
      expect(
        PocketBaseService.pb.baseURL,
        PocketBaseService.normalizeServerUrl(
          PocketBaseService.defaultServerUrl,
        ),
      );
      expect(
        (await SharedPreferences.getInstance()).getString(
          'pocketbase_server_url',
        ),
        'https://user:secret@example.com',
      );
    },
  );

  testWidgets(
    'Settings show full HTTPS URL/port and reject invalid input without losing active URL',
    (tester) async {
      PocketBaseService.pb = PocketBase('$funnel:8443');
      await tester.pumpWidget(const MaterialApp(home: ServerSettingsScreen()));
      final field = find.byType(TextField);
      expect(tester.widget<TextField>(field).controller!.text, '$funnel:8443');
      expect(find.text('Адрес на сървъра'), findsOneWidget);
      expect(find.text('Портът е 8090'), findsNothing);
      await tester.enterText(field, '$funnel/unsafe');
      await tester.ensureVisible(find.text('Провери и запази'));
      await tester.tap(find.text('Провери и запази'));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Неуспешна проверка или запис'),
        findsOneWidget,
      );
      expect(PocketBaseService.pb.baseURL, '$funnel:8443');
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
