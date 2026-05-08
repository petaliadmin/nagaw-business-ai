import 'package:flutter_test/flutter_test.dart';
import 'package:nagaw_business_ai/core/result.dart';

void main() {
  group('Result', () {
    test('Ok carries the value and reports isOk', () {
      const r = Ok<int>(42);
      expect(r.isOk, isTrue);
      expect(r.isErr, isFalse);
      expect(r.valueOrNull, 42);
      expect(r.errorOrNull, isNull);
    });

    test('Err carries the error and reports isErr', () {
      const err = AppError(kind: AppErrorKind.network, message: 'boom');
      const r = Err<int>(err);
      expect(r.isErr, isTrue);
      expect(r.isOk, isFalse);
      expect(r.valueOrNull, isNull);
      expect(r.errorOrNull, same(err));
    });

    test('when() dispatches to the matching branch', () {
      const ok = Ok<int>(1);
      const er = Err<int>(AppError(kind: AppErrorKind.unknown, message: 'x'));

      final okSide = ok.when(ok: (v) => 'ok:$v', err: (_) => 'err');
      final errSide = er.when(ok: (_) => 'ok', err: (e) => 'err:${e.kind.name}');

      expect(okSide, 'ok:1');
      expect(errSide, 'err:unknown');
    });
  });
}
