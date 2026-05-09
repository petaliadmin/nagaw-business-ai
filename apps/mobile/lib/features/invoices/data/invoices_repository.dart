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

  /// Two-step send: obtain a confirmation token then post it with the channel.
  Future<void> sendWhatsApp(String id, {String channel = 'whatsapp'}) async {
    final prepareResp = await _dio.post(ApiEndpoints.invoicePrepareSend(id));
    final token = (prepareResp.data as Map<String, dynamic>)['confirmationToken'] as String;
    await _dio.post(
      ApiEndpoints.invoiceSend(id),
      data: {'confirmationToken': token, 'channel': channel},
    );
  }

  // NOTE: The backend does not yet expose GET /invoices/:id/pdf.
  // PDF delivery is currently done server-side via WhatsApp (sendWhatsApp).
  // This method is kept so the UI can handle the 404 gracefully when it arrives.
  Future<Uint8List> downloadPdf(String id) async {
    final response = await _dio.get<List<int>>(
      '/invoices/$id/pdf',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? []);
  }

  Future<void> cancelInvoice(String id) async {
    await _dio.post(ApiEndpoints.invoiceCancel(id));
  }
}
