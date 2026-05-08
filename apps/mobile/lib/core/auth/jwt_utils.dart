import 'dart:convert';

/// Decoded JWT claims we care about for client-side expiry checks.
///
/// We do **not** validate the signature here — the server is the source of
/// truth. This is only used to know when the locally-stored access token
/// is about to expire so we can refresh proactively.
class JwtPayload {
  final DateTime? expiresAt;
  final DateTime? issuedAt;
  final String? subject;

  const JwtPayload({this.expiresAt, this.issuedAt, this.subject});

  bool get isExpired {
    final exp = expiresAt;
    if (exp == null) return false;
    return DateTime.now().toUtc().isAfter(exp);
  }

  bool isExpiringWithin(Duration window) {
    final exp = expiresAt;
    if (exp == null) return false;
    return DateTime.now().toUtc().add(window).isAfter(exp);
  }
}

class JwtUtils {
  static JwtPayload? tryDecode(String token) {
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final payload = _decodePart(parts[1]);
      final map = jsonDecode(payload);
      if (map is! Map<String, dynamic>) return null;

      DateTime? toDate(Object? v) {
        if (v is int) {
          return DateTime.fromMillisecondsSinceEpoch(v * 1000, isUtc: true);
        }
        if (v is double) {
          return DateTime.fromMillisecondsSinceEpoch(
            (v * 1000).round(),
            isUtc: true,
          );
        }
        return null;
      }

      return JwtPayload(
        expiresAt: toDate(map['exp']),
        issuedAt: toDate(map['iat']),
        subject: map['sub'] as String?,
      );
    } on FormatException {
      return null;
    }
  }

  static String _decodePart(String part) {
    var output = part.replaceAll('-', '+').replaceAll('_', '/');
    switch (output.length % 4) {
      case 0:
        break;
      case 2:
        output += '==';
        break;
      case 3:
        output += '=';
        break;
      default:
        throw const FormatException('Illegal base64url string');
    }
    return utf8.decode(base64.decode(output));
  }
}
