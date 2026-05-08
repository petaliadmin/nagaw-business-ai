import 'package:dio/dio.dart';

import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../domain/models/customer_model.dart';

class CustomersRepository {
  CustomersRepository({Dio? dio}) : _dio = dio ?? DioClient.instance.dio;

  final Dio _dio;

  Future<List<CustomerModel>> getAll({String? search}) async {
    final response = await _dio.get(
      ApiEndpoints.customersBase,
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        'limit': 50,
      },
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
