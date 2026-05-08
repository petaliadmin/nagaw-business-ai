import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../domain/models/product_model.dart';

class ProductsRepository {
  final _dio = DioClient.instance.dio;

  Future<List<ProductModel>> getAll({String? search, int limit = 100}) async {
    final response = await _dio.get(
      ApiEndpoints.productsBase,
      queryParameters: {
        if (search != null && search.isNotEmpty) 'search': search,
        'limit': limit,
      },
    );
    final data = response.data;
    final list =
        (data is Map ? data['data'] as List<dynamic>? : data as List<dynamic>?) ?? [];
    return list
        .map((e) => ProductModel.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<ProductModel> getById(String id) async {
    final response = await _dio.get(ApiEndpoints.productById(id));
    return ProductModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ProductModel> create(ProductModel product) async {
    final response = await _dio.post(
      ApiEndpoints.productsBase,
      data: product.toJson(),
    );
    return ProductModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<ProductModel> update(String id, Map<String, dynamic> changes) async {
    final response =
        await _dio.patch(ApiEndpoints.productById(id), data: changes);
    return ProductModel.fromJson(response.data as Map<String, dynamic>);
  }

  Future<void> delete(String id) async {
    await _dio.delete(ApiEndpoints.productById(id));
  }
}
