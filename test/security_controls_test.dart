import 'dart:io';

import 'package:dastresa_mobile/core/network/network_factory.dart';
import 'package:dastresa_mobile/core/network/url_validator.dart';
import 'package:dastresa_mobile/core/security/pdf_file_guard.dart';
import 'package:dastresa_mobile/core/settings/secure_config_store.dart';
import 'package:dastresa_mobile/core/utils/hash_utils.dart';
import 'package:dastresa_mobile/core/utils/persian_text.dart';
import 'package:dastresa_mobile/features/tts/gradio_sse.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UrlValidator & NetworkFactory', () {
    test('accepts strict HTTPS base origins and strips trailing slash', () {
      final parsed = UrlValidator.parseSafeHttpsBaseUrl(
        'https://tts.example.com:8443///',
      );
      expect(parsed, isNotNull);
      expect(parsed.toString(), 'https://tts.example.com:8443');
    });

    test('rejects insecure schemes, userinfo, query/fragment, and metadata IPs',
        () {
      const invalid = [
        '',
        'http://tts.example.com',
        'file:///etc/passwd',
        'javascript:alert(1)',
        'https://user:pass@tts.example.com',
        'https://tts.example.com?redirect=http://evil.com',
        'https://tts.example.com#frag',
        'https://tts.example.com\nX-Injected: 1',
        'https://169.254.169.254',
        'https://metadata.google.internal',
        'https://100.100.100.200',
      ];
      for (final candidate in invalid) {
        expect(
          UrlValidator.parseSafeHttpsBaseUrl(candidate),
          isNull,
          reason: 'Expected rejection for: $candidate',
        );
      }
    });

    test('enforces same-origin HTTPS on SSE asset resolution', () {
      final base = UrlValidator.parseSafeHttpsBaseUrl(
        'https://tts.example.com:8443',
      )!;
      expect(
        UrlValidator.resolveSameOriginHttpsAsset(base, '/gradio_api/file=a.wav')
            .toString(),
        'https://tts.example.com:8443/gradio_api/file=a.wav',
      );
      expect(
        UrlValidator.resolveSameOriginHttpsAsset(base, '//evil.com/a.wav'),
        isNull,
      );
      expect(
        UrlValidator.resolveSameOriginHttpsAsset(
          base,
          'http://tts.example.com:8443/a.wav',
        ),
        isNull,
      );
      expect(
        UrlValidator.resolveSameOriginHttpsAsset(
          base,
          'https://tts.example.com/a.wav',
        ),
        isNull,
      );
      expect(
        UrlValidator.resolveSameOriginHttpsAsset(
          base,
          'https://fake@tts.example.com:8443/a.wav',
        ),
        isNull,
      );
    });

    test('NetworkFactory disables HTTP redirects on both Dio clients', () async {
      final tts = await NetworkFactory.ttsDio('https://tts.example.com');
      final plain = NetworkFactory.plainDio('https://api.example.com');

      expect(tts.options.followRedirects, isFalse);
      expect(tts.options.maxRedirects, 0);
      expect(plain.options.followRedirects, isFalse);
      expect(plain.options.maxRedirects, 0);
    });
  });

  group('PdfFileGuard', () {
    test('sanitizes RTLO and control characters in display titles', () {
      final sanitized = PdfFileGuard.sanitizeDisplayTitle(
        '/tmp/\u202Egpj.pdf\x00\n',
      );
      expect(sanitized.contains('\u202E'), isFalse);
      expect(sanitized.contains('\x00'), isFalse);
      expect(sanitized.contains('\n'), isFalse);
      expect(sanitized, 'gpj.pdf');
    });

    test('rejects internal private paths, missing files, and disguised non-PDFs',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('dastresa_sec_');
      addTearDown(() => tempDir.delete(recursive: true));

      final fakePdf = File('${tempDir.path}${Platform.pathSeparator}fake.pdf');
      await fakePdf.writeAsString('<map><string name="pin">1234</string></map>');
      expect((await PdfFileGuard.validateLocalFile(fakePdf.path)).isValid, isFalse);

      final validPdf = File('${tempDir.path}${Platform.pathSeparator}book.pdf');
      await validPdf.writeAsString('%PDF-1.7\n1 0 obj\n<<>>\nendobj\n');
      final ok = await PdfFileGuard.validateLocalFile(validPdf.path);
      expect(ok.isValid, isTrue);
      expect(ok.sanitizedTitle, 'book.pdf');

      expect(
        PdfFileGuard.isRestrictedInternalPath(
          '/data/user/0/ir.dastresa.dastresa_mobile/shared_prefs/prefs.xml',
        ),
        isTrue,
      );
      expect(
        PdfFileGuard.isRestrictedInternalPath(
          '/data/user/0/ir.dastresa.dastresa_mobile/app_flutter/tts_cache/a.pdf',
        ),
        isTrue,
      );
      expect(
        (await PdfFileGuard.validateLocalFile('${tempDir.path}\x00.pdf')).isValid,
        isFalse,
      );
    });
  });

  group('SecureConfigStore PIN & Lockout', () {
    test('salted PIN verification, legacy migration, and exponential lockout',
        () async {
      final backing = <String, String>{};
      FlutterSecureStorage.setMockInitialValues(backing);
      final store = SecureConfigStore();

      await store.setSettingsPin('2580');
      expect(backing['settings.pinSalt'], isNotEmpty);
      expect(backing['settings.pinHash'], isNot('2580'));
      expect(backing['settings.pinHash'], isNot(sha256Hex('2580')));

      expect(await store.verifySettingsPin('2580'), isTrue);
      expect(await store.verifySettingsPin('0000'), isFalse);

      // Simulate legacy unsalted SHA-256 PIN and ensure transparent upgrade.
      backing['settings.pinHash'] = sha256Hex('1357');
      backing.remove('settings.pinSalt');
      expect(await store.verifySettingsPin('1357'), isTrue);
      expect(backing['settings.pinSalt'], isNotEmpty);

      // Concurrent wrong attempts should serialize cleanly and lock at 30s tier.
      final results = await Future.wait(
        List.generate(
          SecureConfigStore.maxPinAttempts,
          (_) => store.recordFailedPinAttempt(),
        ),
      );
      expect(results.last, 30);
      expect(await store.getPinLockoutRemainingSeconds(), greaterThan(0));
      // Correct PIN is still rejected while locked out.
      expect(await store.verifySettingsPin('1357'), isFalse);

      // Simulate lockout window expiring and failing another 5 tries -> 60s tier.
      backing['settings.pinLockedUntilMs'] =
          DateTime.now().subtract(const Duration(seconds: 1)).millisecondsSinceEpoch.toString();
      expect(await store.getPinLockoutRemainingSeconds(), 0);
      for (var i = 0; i < SecureConfigStore.maxPinAttempts - 1; i++) {
        expect(await store.recordFailedPinAttempt(), 0);
      }
      expect(await store.recordFailedPinAttempt(), 60);

      await store.resetPinLockout();
      expect(await store.getPinLockoutRemainingSeconds(), 0);
      expect(await store.verifySettingsPin('1357'), isTrue);
    });
  });

  group('Parser & Regex DoS protections', () {
    test('repairExtractedPersianText avoids backtracking DoS on long input',
        () {
      final pathological = ')${List.filled(4000, 'word').join(' ')}';
      final sw = Stopwatch()..start();
      final out = repairExtractedPersianText(pathological);
      sw.stop();

      expect(out, isNotEmpty);
      expect(sw.elapsedMilliseconds, lessThan(250));
    });

    test('parseGradioSse clips and strips control chars from error detail', () {
      final longPayload = 'A' * 300;
      expect(
        () => parseGradioSse('event: error\ndata: \x00\n$longPayload\n\n'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message.length,
            'message length',
            lessThan(200),
          ),
        ),
      );
    });
  });
}
