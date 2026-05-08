import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../domain/models/invoice_model.dart';

class InvoicesPage {
  final List<InvoiceModel> invoices;
  final int total;
  final int page;
  final int totalPages;

  const InvoicesPage({
    required this.invoices,
    required this.total,
    required this.page,
    required this.totalPages,
  });
}

class InvoicesRepository {
  InvoicesRepository({Dio? dio}) : _dio = dio ?? DioClient.instance.dio;

  final Dio _dio;

  Future<InvoicesPage> getAll({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.invoicesBase,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null) 'status': status,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final list = (data['data'] as List<dynamic>? ?? [])
        .map((e) => InvoiceModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return InvoicesPage(
      invoices: list,
      total: (data['total'] as num?)?.toInt() ?? list.length,
      page: (data['page'] as num?)?.toInt() ?? 1,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  Future<InvoiceModel> getById(String id) async {
    final response = await _dio.get(ApiEndpoints.invoiceById(id));
    return InvoiceModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<InvoiceModel> markPaid(String id) async {
    final response = await _dio.post(ApiEndpoints.invoiceMarkPaid(id));
    return InvoiceModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> sendWhatsApp(String id) async {
    await _dio.post(ApiEndpoints.invoiceSend(id));
  }

  Future<Uint8List> downloadPdf(String id) async {
    final response = await _dio.get<List<int>>(
      ApiEndpoints.invoicePdf(id),
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? []);
  }

  Future<void> cancelInvoice(String id) async {
    await _dio.post(ApiEndpoints.invoiceCancel(id));
  }
}
