import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nagaw_business_ai/features/customers/data/customers_repository.dart';
import 'package:nagaw_business_ai/features/customers/domain/models/customer_model.dart';

import '../../../helpers/mock_dio.dart';

void main() {
  setUpAll(registerDioFallbacks);

  late MockDio dio;
  late CustomersRepository repo;

  setUp(() {
    dio = MockDio();
    repo = CustomersRepository(dio: dio);
  });

  Response<dynamic> jsonResponse(dynamic data, [int status = 200]) =>
      Response<dynamic>(
        requestOptions: RequestOptions(path: ''),
        statusCode: status,
        data: data,
      );

  group('getAll', () {
    test('retourne une liste vide quand data est vide', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse({'data': []}));

      final result = await repo.getAll();
      expect(result, isEmpty);
    });

    test('parse correctement une liste de clients', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse({
                'data': [
                  {
                    'id': 'c_1',
                    'name': 'Aminata Diallo',
                    'phone': '+221770000001',
                    'invoiceCount': 3,
                    'totalRevenue': 150000.0,
                    'createdAt': '2026-01-01T00:00:00Z',
                  }
                ]
              }));

      final result = await repo.getAll();
      expect(result.length, 1);
      expect(result.first.name, 'Aminata Diallo');
      expect(result.first.invoiceCount, 3);
      expect(result.first.totalRevenue, 150000.0);
    });

    test('passe le paramètre search si fourni', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse({'data': []}));

      await repo.getAll(search: 'Aminata');

      final captured = verify(() => dio.get(
            any(),
            queryParameters: captureAny(named: 'queryParameters'),
          )).captured;

      final params = captured.first as Map<String, dynamic>;
      expect(params['search'], 'Aminata');
    });

    test('ne passe pas search si null ou vide', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse({'data': []}));

      await repo.getAll(search: '');

      final captured = verify(() => dio.get(
            any(),
            queryParameters: captureAny(named: 'queryParameters'),
          )).captured;

      final params = captured.first as Map<String, dynamic>;
      expect(params.containsKey('search'), isFalse);
    });

    test('gère une réponse en liste directe (sans enveloppe data)', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse([
                {
                  'id': 'c_2',
                  'name': 'Moussa Ba',
                  'invoiceCount': 0,
                  'totalRevenue': 0,
                  'createdAt': '2026-01-01T00:00:00Z',
                }
              ]));

      final result = await repo.getAll();
      expect(result.length, 1);
      expect(result.first.name, 'Moussa Ba');
    });
  });

  group('getById', () {
    test('retourne le client correspondant', () async {
      when(() => dio.get(any())).thenAnswer((_) async => jsonResponse({
            'id': 'c_1',
            'name': 'Amadou Fall',
            'phone': '+221776543210',
            'invoiceCount': 5,
            'totalRevenue': 250000.0,
            'createdAt': '2026-02-01T00:00:00Z',
          }));

      final customer = await repo.getById('c_1');
      expect(customer, isA<CustomerModel>());
      expect(customer.id, 'c_1');
      expect(customer.name, 'Amadou Fall');
    });

    test('lève une DioException sur 404', () async {
      when(() => dio.get(any()))
          .thenThrow(notFoundException('/customers/bad_id'));

      expect(repo.getById('bad_id'), throwsA(isA<DioException>()));
    });
  });
}
