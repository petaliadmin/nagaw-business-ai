import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../domain/models/customer_model.dart';

class CustomersRepository {
  CustomersRepository({Dio? dio}) : _dio = dio ?? DioClient.instance.dio;

  final Dio _dio;

  Future<List<CustomerModel>> getAll({String? search}) async {
    // Backend exposes a dedicated search endpoint (GET /customers/search?q=)
    // separate from the paginated list (GET /customers?page=&limit=).
    if (search != null && search.isNotEmpty) {
      final response = await _dio.get(
        '${ApiEndpoints.customersBase}/search',
        queryParameters: {'q': search},
      );
      final data = response.data;
      final list = (data is List ? data : (data as Map?)?['data'] as List?) ?? <dynamic>[];
      return list
          .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    final response = await _dio.get(
      ApiEndpoints.customersBase,
      queryParameters: {'limit': 50},
    );
    final data = response.data;
    final list = (data is Map ? data['data'] as List<dynamic>? : data as List<dynamic>?) ?? [];
    return list
        .map((e) => CustomerModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<CustomerModel> getById(String id) async {
    final response = await _dio.get(ApiEndpoints.customerById(id));
    return CustomerModel.fromJson(response.data as Map<String, dynamic>);
  }
}
