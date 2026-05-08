import 'package:flutter_test/flutter_test.dart';
import 'package:nagaw_business_ai/features/auth/domain/models/user_model.dart';

void main() {
  group('UserModel.fromJson', () {
    test('reads `id` field directly', () {
      final u = UserModel.fromJson({
        'id': 'u_1',
        'phone': '+221770000000',
        'role': 'merchant',
      });
      expect(u.id, 'u_1');
      expect(u.isAuthenticated, isTrue);
    });

    test('falls back to `_id` when Mongo-style payloads come back', () {
      final u = UserModel.fromJson({
        '_id': 'u_2',
        'phone': '+221770000001',
      });
      expect(u.id, 'u_2');
      expect(u.role, 'merchant'); // default
    });

    test('isAuthenticated is false when id is empty', () {
      final u = UserModel.fromJson({});
      expect(u.id, isEmpty);
      expect(u.isAuthenticated, isFalse);
    });
  });

  group('AuthStateModel', () {
    test('isAuthenticated mirrors the user state', () {
      const empty = AuthStateModel();
      expect(empty.isAuthenticated, isFalse);

      const logged = AuthStateModel(
        user: UserModel(id: 'u_1', phone: '+221', role: 'merchant'),
      );
      expect(logged.isAuthenticated, isTrue);
    });

    test('copyWith() preserves the user when not overridden', () {
      const base = AuthStateModel(
        user: UserModel(id: 'u_1', phone: '+221', role: 'merchant'),
      );
      final loading = base.copyWith(isLoading: true);
      expect(loading.user?.id, 'u_1');
      expect(loading.isLoading, isTrue);
    });
  });
}
