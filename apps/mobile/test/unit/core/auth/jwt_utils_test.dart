import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:nagaw_business_ai/core/auth/jwt_utils.dart';

void main() {
  String makeToken(Map<String, dynamic> payload) {
    String b64(Object o) => base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
    final header = b64({'alg': 'none', 'typ': 'JWT'});
    final body = b64(payload);
    return '$header.$body.sig';
  }

  group('JwtUtils.tryDecode', () {
    test('returns null for malformed tokens', () {
      expect(JwtUtils.tryDecode(''), isNull);
      expect(JwtUtils.tryDecode('only.two'), isNull);
      expect(JwtUtils.tryDecode('not-base64.@@@.sig'), isNull);
    });

    test('extracts exp / iat / sub when present', () {
      final exp = DateTime.utc(2030, 1, 1).millisecondsSinceEpoch ~/ 1000;
      final iat = DateTime.utc(2026, 5, 9).millisecondsSinceEpoch ~/ 1000;
      final token = makeToken({'exp': exp, 'iat': iat, 'sub': 'user_1'});

      final payload = JwtUtils.tryDecode(token);
      expect(payload, isNotNull);
      expect(payload!.subject, 'user_1');
      expect(payload.expiresAt!.year, 2030);
      expect(payload.issuedAt!.year, 2026);
      expect(payload.isExpired, isFalse);
      expect(payload.isExpiringWithin(const Duration(days: 1)), isFalse);
    });

    test('isExpired is true when exp is in the past', () {
      final past = DateTime.utc(2000, 1, 1).millisecondsSinceEpoch ~/ 1000;
      final token = makeToken({'exp': past});
      final payload = JwtUtils.tryDecode(token)!;
      expect(payload.isExpired, isTrue);
    });

    test('isExpiringWithin catches near-expiry tokens', () {
      final soon = DateTime.now().toUtc().add(const Duration(seconds: 30));
      final token = makeToken({'exp': soon.millisecondsSinceEpoch ~/ 1000});
      final payload = JwtUtils.tryDecode(token)!;
      expect(payload.isExpiringWithin(const Duration(minutes: 1)), isTrue);
      expect(payload.isExpiringWithin(const Duration(seconds: 5)), isFalse);
    });

    test('survives missing exp / iat fields gracefully', () {
      final token = makeToken({'sub': 'u'});
      final payload = JwtUtils.tryDecode(token)!;
      expect(payload.expiresAt, isNull);
      expect(payload.isExpired, isFalse);
      expect(payload.isExpiringWithin(const Duration(days: 365)), isFalse);
    });
  });
}
