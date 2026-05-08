import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nagaw_business_ai/features/invoices/data/invoices_repository.dart';
import 'package:nagaw_business_ai/features/invoices/domain/models/invoice_model.dart';

import '../../../helpers/mock_dio.dart';

void main() {
  setUpAll(registerDioFallbacks);

  late MockDio dio;
  late InvoicesRepository repo;

  setUp(() {
    dio = MockDio();
    repo = InvoicesRepository(dio: dio);
  });

  Response<dynamic> jsonResponse(dynamic data, [int status = 200]) =>
      Response<dynamic>(
        requestOptions: RequestOptions(path: ''),
        statusCode: status,
        data: data,
      );

  Map<String, dynamic> _invoiceJson({
    String id = 'inv_1',
    String number = 'INV-0001',
    String status = 'draft',
  }) =>
      {
        'id': id,
        'number': number,
        'customerId': 'c_1',
        'customerName': 'Aminata',
        'lineItems': [
          {'name': 'Service', 'quantity': 1, 'unitPrice': 50000, 'total': 50000}
        ],
        'subtotal': 50000,
        'tax': 0,
        'total': 50000,
        'currency': 'XOF',
        'status': status,
        'language': 'fr',
        'createdAt': '2026-01-15T10:00:00Z',
      };

  group('getAll', () {
    test('retourne une page vide', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse({'data': [], 'total': 0, 'page': 1, 'totalPages': 1}));

      final page = await repo.getAll();
      expect(page.invoices, isEmpty);
      expect(page.total, 0);
      expect(page.totalPages, 1);
    });

    test('parse les invoices et métadonnées de pagination', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse({
                'data': [_invoiceJson()],
                'total': 42,
                'page': 2,
                'totalPages': 3,
              }));

      final page = await repo.getAll(page: 2);
      expect(page.invoices.length, 1);
      expect(page.invoices.first.number, 'INV-0001');
      expect(page.total, 42);
      expect(page.page, 2);
      expect(page.totalPages, 3);
    });

    test('filtre par statut si fourni', () async {
      when(() => dio.get(any(), queryParameters: any(named: 'queryParameters')))
          .thenAnswer((_) async => jsonResponse({'data': [], 'total': 0, 'page': 1, 'totalPages': 1}));

      await repo.getAll(status: 'paid');

      final captured = verify(() => dio.get(
            any(),
            queryParameters: captureAny(named: 'queryParameters'),
          )).captured;
      final params = captured.first as Map<String, dynamic>;
      expect(params['status'], 'paid');
    });
  });

  group('getById', () {
    test('retourne une InvoiceModel', () async {
      when(() => dio.get(any())).thenAnswer((_) async => jsonResponse(_invoiceJson()));

      final invoice = await repo.getById('inv_1');
      expect(invoice, isA<InvoiceModel>());
      expect(invoice.id, 'inv_1');
      expect(invoice.status, InvoiceStatus.draft);
    });

    test('lève DioException sur 404', () async {
      when(() => dio.get(any())).thenThrow(notFoundException('/invoices/bad'));

      expect(repo.getById('bad'), throwsA(isA<DioException>()));
    });
  });

  group('markPaid', () {
    test('retourne la facture mise à jour', () async {
      when(() => dio.post(any(), data: any(named: 'data')))
          .thenAnswer((_) async => jsonResponse(_invoiceJson(status: 'paid')));

      final invoice = await repo.markPaid('inv_1');
      expect(invoice.status, InvoiceStatus.paid);
    });
  });
}
