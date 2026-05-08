import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../domain/models/quote_model.dart';

class QuotesPage {
  final List<QuoteModel> quotes;
  final int total;
  final int page;
  final int totalPages;

  const QuotesPage({
    required this.quotes,
    required this.total,
    required this.page,
    required this.totalPages,
  });
}

class QuotesRepository {
  final _dio = DioClient.instance.dio;

  Future<QuotesPage> getAll({
    int page = 1,
    int limit = 20,
    String? status,
    String? search,
  }) async {
    final response = await _dio.get(
      ApiEndpoints.quotesBase,
      queryParameters: {
        'page': page,
        'limit': limit,
        if (status != null) 'status': status,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    final data = response.data as Map<String, dynamic>;
    final list = (data['data'] as List<dynamic>? ?? [])
        .map((e) => QuoteModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return QuotesPage(
      quotes: list,
      total: (data['total'] as num?)?.toInt() ?? list.length,
      page: (data['page'] as num?)?.toInt() ?? 1,
      totalPages: (data['totalPages'] as num?)?.toInt() ?? 1,
    );
  }

  Future<QuoteModel> getById(String id) async {
    final response = await _dio.get(ApiEndpoints.quoteById(id));
    return QuoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<String> prepareSend(String id) async {
    final response = await _dio.post(ApiEndpoints.quotePrepareSend(id));
    final data = response.data as Map<String, dynamic>;
    return data['confirmationToken'] as String;
  }

  Future<QuoteModel> send(String id, {String channel = 'whatsapp'}) async {
    final token = await prepareSend(id);
    final response = await _dio.post(
      ApiEndpoints.quoteSend(id),
      data: {'channel': channel, 'confirmationToken': token},
    );
    return QuoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<QuoteModel> accept(String id) async {
    final response = await _dio.post(ApiEndpoints.quoteAccept(id));
    return QuoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<QuoteModel> reject(String id) async {
    final response = await _dio.post(ApiEndpoints.quoteReject(id));
    return QuoteModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<Map<String, dynamic>> convertToInvoice(String id) async {
    final response = await _dio.post(ApiEndpoints.quoteConvertToInvoice(id));
    return response.data as Map<String, dynamic>;
  }
}
