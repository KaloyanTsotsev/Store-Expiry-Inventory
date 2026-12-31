import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:pocketbase/pocketbase.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/expiry_batch.dart';

class PocketBaseService {
  static const String defaultServerUrl = String.fromEnvironment(
    'POCKETBASE_URL',
    defaultValue: 'https://oneplus-enchilada.tailb36676.ts.net',
  );

  static PocketBase pb = PocketBase(defaultServerUrl);

  static String serverSettingsErrorMessage(Object error) {
    if (error is PlatformException || error is MissingPluginException) {
      return 'Настройките не могат да бъдат записани. Обновете приложението и опитайте отново.';
    }
    if (error is TimeoutException) {
      return 'Сървърът не отговори навреме. Проверете връзката и опитайте отново.';
    }
    if (error is SocketException || error is http.ClientException) {
      return 'Няма връзка със сървъра. Проверете адреса, мрежата и Tailscale.';
    }
    return 'Неуспешна проверка или запис. Проверете адреса и опитайте отново.';
  }

  static void logServerSettingsError(Object error, StackTrace stack) {
    // Native plugin diagnostics belong in adb logcat, never in the form.
    // No credentials or auth headers are passed to the health-check client.
    debugPrint('storeflow.server_settings: $error');
    debugPrintStack(stackTrace: stack);
  }

  static const serverUrlPreferenceKey = 'pocketbase_server_url';
  static Future<void>? _serverUpdate;

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();

    final savedUrl = prefs.getString(serverUrlPreferenceKey);
    // Retain valid legacy overrides. The build default applies only when no
    // usable override exists; never rewrite/delete local settings on startup.
    var url = normalizeServerUrl(defaultServerUrl);
    if (savedUrl != null) {
      try {
        url = normalizeServerUrl(savedUrl);
      } on FormatException {
        debugPrint(
          'Invalid saved server URL; using the configured build default.',
        );
      }
    }
    _activateServerUrl(url);
  }

  static bool _isIpv4(String host) {
    final parts = host.split('.');
    return parts.length == 4 &&
        parts.every((part) {
          final value = int.tryParse(part);
          return value != null &&
              value >= 0 &&
              value <= 255 &&
              value.toString() == part;
        });
  }

  static String normalizeServerUrl(String input) {
    const invalid = FormatException(
      'Въведете IPv4 адрес или пълен HTTP/HTTPS адрес без потребител, път, query или fragment.',
    );
    var text = input.trim();
    if (text.isEmpty || RegExp(r'[\s\\\x00-\x1f\x7f]').hasMatch(text)) {
      throw invalid;
    }
    if (_isIpv4(text)) text = 'http://$text:8090';
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !['http', 'https'].contains(uri.scheme) ||
        !uri.hasAuthority ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        uri.authority.contains('@') ||
        uri.authority.contains('%') ||
        uri.hasQuery ||
        uri.hasFragment) {
      throw invalid;
    }
    // Check the raw suffix as Uri can normalize /.. into an apparently safe /.
    final authorityStart = text.indexOf('://') + 3;
    if (authorityStart < 3) throw invalid;
    final slash = text.indexOf('/', authorityStart);
    if (slash >= 0 && text.substring(slash) != '/') throw invalid;
    final authority = slash < 0
        ? text.substring(authorityStart)
        : text.substring(authorityStart, slash);
    if (authority.contains('@') || authority.contains('%')) throw invalid;
    final port = RegExp(r':([0-9]+)$').firstMatch(authority);
    if (authority.endsWith(':') ||
        (port != null &&
            (int.tryParse(port.group(1)!) == null ||
                int.parse(port.group(1)!) < 1 ||
                int.parse(port.group(1)!) > 65535))) {
      throw invalid;
    }
    if (uri.port < 1 || uri.port > 65535) throw invalid;
    final host = uri.host.replaceAll('[', '').replaceAll(']', '');
    if (host.contains(':')) {
      if (InternetAddress.tryParse(host)?.type != InternetAddressType.IPv6) {
        throw invalid;
      }
    } else if (RegExp(r'^[0-9.]+$').hasMatch(host)) {
      if (!_isIpv4(host)) throw invalid;
    } else {
      final labels = host.split('.');
      if (host.length > 253 ||
          labels.any(
            (label) =>
                !RegExp(r'^[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$')
                    .hasMatch(label),
          )) {
        throw invalid;
      }
    }
    // Preserve an explicitly supplied port, including :443, instead of using
    // Uri.origin (which canonicalizes default ports away).
    return slash < 0 ? text : text.substring(0, slash);
  }

  static Future<void> saveServerUrl(
    String input, {
    @visibleForTesting http.Client? healthClient,
    @visibleForTesting Duration healthTimeout = const Duration(seconds: 8),
    @visibleForTesting SharedPreferences? preferences,
  }) async {
    final newUrl = normalizeServerUrl(input);
    final operation = (_serverUpdate ?? Future<void>.value())
        .catchError((Object _) {})
        .then<void>((_) async {
          final client = healthClient ?? http.Client();
          try {
            await (() async {
              final request = http.Request(
                'GET',
                Uri.parse('$newUrl/api/health'),
              )..followRedirects = false;
              // A separate client sends no existing PocketBase auth to the candidate.
              final response = await http.Response.fromStream(
                await client.send(request),
              );
              if (response.statusCode != 200) {
                throw StateError('Сървърът не потвърди успешна връзка.');
              }
              final body = jsonDecode(response.body);
              if (body is! Map || body['code'] != 200) {
                throw StateError(
                  'Адресът не върна валиден PocketBase health отговор.',
                );
              }
            })().timeout(healthTimeout);
          } finally {
            if (healthClient == null) client.close();
          }
          final prefs = preferences ?? await SharedPreferences.getInstance();
          final previous = prefs.getString(serverUrlPreferenceKey);
          try {
            if (!await prefs.setString(serverUrlPreferenceKey, newUrl)) {
              throw StateError('Адресът на сървъра не можа да бъде запазен.');
            }
          } catch (error, stack) {
            // Legacy SharedPreferences optimistically changes its memory cache
            // before the platform write completes. Restore that value as well.
            final restored = previous == null
                ? await prefs.remove(serverUrlPreferenceKey)
                : await prefs.setString(serverUrlPreferenceKey, previous);
            if (!restored) {
              throw StateError(
                'Записът на настройката не е потвърден. Активната връзка и сесията не са променени.',
              );
            }
            Error.throwWithStackTrace(error, stack);
          }
          _activateServerUrl(newUrl);
        });
    _serverUpdate = operation;
    try {
      await operation;
    } finally {
      if (identical(_serverUpdate, operation)) _serverUpdate = null;
    }
  }

  static void _activateServerUrl(String url) {
    final current = Uri.parse(pb.baseURL), next = Uri.parse(url);
    if (current.scheme != next.scheme ||
        current.host != next.host ||
        current.port != next.port) {
      pb.authStore.clear();
      pb = PocketBase(url);
    } else {
      pb.baseURL = url;
    }
  }

  static Future<void> login(String username, String password) async {
    await pb.collection('employees').authWithPassword(username, password);
  }

  static void logout() => pb.authStore.clear();

  static void _requireEmployee() {
    if (!pb.authStore.isValid ||
        pb.authStore.record?.collectionName != 'employees') {
      throw StateError('Сесията е невалидна или е изтекла. Влезте отново.');
    }
  }

  static Future<List<RecordModel>> getProducts() async {
    _requireEmployee();
    final records = await pb.collection('products').getFullList(sort: 'name');
    if (kDebugMode) {
      debugPrint(
        'products.getFullList: ${records.length} records; '
        '${_authContext()}',
      );
    }
    return records;
  }

  static Future<RecordModel?> findProductByBarcode(String barcode) async {
    _requireEmployee();
    final code = barcode.trim();
    if (code.isEmpty) throw ArgumentError('Въведете баркод.');
    final matches = await pb
        .collection('products')
        .getList(
          perPage: 2,
          filter: pb.filter('barcode = {:barcode}', {'barcode': code}),
        );
    if (matches.items.length > 1) {
      throw StateError('Баркодът е свързан с повече от един продукт.');
    }
    return matches.items.firstOrNull;
  }

  static Future<void> discardDeliveryDraft(
    String owner,
    String clientId,
  ) async {
    _requireEmployee();
    if (pb.authStore.record?.id != owner) {
      throw StateError('Черновата е на друг служител.');
    }
    final receipt = await pb
        .send<Map<String, dynamic>>(
          '/api/store/drafts/discard',
          method: 'POST',
          body: {'client_id': clientId},
        )
        .timeout(const Duration(seconds: 15));
    if (receipt['status'] != 'discarded' || receipt['client_id'] != clientId) {
      throw const FormatException(
        'Сървърът не потвърди изтриването на черновата.',
      );
    }
  }

  static Future<void> sendExpiryHandling(
    String owner,
    Map<String, dynamic> command,
  ) async {
    _requireEmployee();
    if (pb.authStore.record?.id != owner ||
        command['employee'] != owner ||
        command['kind'] != 'delete_batch') {
      throw StateError('Заявката не е за текущия служител.');
    }
    final id = command['batch'] as String;
    final capabilities = await pb
        .send<Map<String, dynamic>>('/api/store/capabilities')
        .timeout(const Duration(seconds: 10));
    if (capabilities['batch_deletion'] != true) {
      throw StateError(
        'Сървърът все още приключва партидите вместо да ги изтрива. Необходим е пакетът за окончателно изтриване; заявката не е изпратена.',
      );
    }
    final receipt = await pb
        .send<Map<String, dynamic>>(
          '/api/store/batches/${Uri.encodeComponent(id)}/handle',
          method: 'POST',
          body: {
            'action': 'delete_batch',
            'expected_revision': command['expected_revision'],
            'expiry_date': command['expiry_date'],
          },
        )
        .timeout(const Duration(seconds: 15));
    if (receipt['batch_id'] != id ||
        receipt['status'] != 'deleted' ||
        receipt['deleted'] != true) {
      throw const FormatException(
        'PocketBase не потвърди окончателното изтриване.',
      );
    }
  }

  static Future<List<ExpiryBatch>> getExpiryBatches({
    DateTime? now,
    bool includeClosed = false,
  }) async {
    _requireEmployee();
    final records = await pb
        .collection('batches')
        .getFullList(expand: 'product')
        .timeout(const Duration(seconds: 15));
    final date = now ?? DateTime.now();
    final batches = records
        .map((r) => ExpiryBatch.fromRecord(r, now: date))
        .where((b) => includeClosed || !b.closed)
        .toList();
    batches.sort((a, b) {
      final comparison = (a.days ?? 0x7fffffff).compareTo(b.days ?? 0x7fffffff);
      return comparison != 0 ? comparison : a.id.compareTo(b.id);
    });
    return batches;
  }

  static Future<RecordModel> createProduct({
    required String name,
    required String barcode,
    required String category,
  }) async {
    _requireEmployee();
    return pb
        .collection('products')
        .create(
          body: {
            'name': name.trim(),
            'barcode': barcode.trim(),
            'category': category.trim(),
          },
        );
  }

  static String _authContext() =>
      'collection=${pb.authStore.record?.collectionName}, '
      'employee=${pb.authStore.record?.id}, '
      'role=${jsonEncode(pb.authStore.record?.data['role'])}, '
      'valid=${pb.authStore.isValid}';

  /// Log server errors and auth metadata, never passwords or bearer tokens.
  static void logError(String operation, Object error) {
    if (!kDebugMode) return;
    debugPrint('$operation: ${_authContext()}');
    if (error is ClientException) {
      debugPrint(
        'HTTP ${error.statusCode}; path=${error.url?.path}; '
        'aborted=${error.isAbort}',
      );
      debugPrint(
        'Response: ${const JsonEncoder.withIndent('  ').convert(error.response)}',
      );
    } else {
      debugPrint('$operation: $error');
    }
  }

  static String errorMessage(Object error) {
    if (error is! ClientException) return error.toString();
    if (error.statusCode == 0) {
      return 'Няма връзка със сървъра (${pb.baseURL}). '
          'Проверете мрежата и дали PocketBase работи.\n'
          'HTTP: 0 (няма получен отговор).';
    }
    final details = const JsonEncoder.withIndent('  ').convert(error.response);
    final hint = switch (error.statusCode) {
      401 => 'Сесията е невалидна или е изтекла. Влезте отново.',
      403 => 'Сървърът отказва достъп до операцията.',
      400 =>
        'Проверете полетата и API Rules. Ако data е празно, '
            'отговорът не посочва конкретно поле; проверете и PocketBase Logs.',
      _ => 'Сървърът върна грешка.',
    };
    return 'HTTP ${error.statusCode}\n$hint\n$details';
  }
}
