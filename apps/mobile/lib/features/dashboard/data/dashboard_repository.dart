import '../../../core/network/dio_client.dart';
import '../../../core/constants/api_endpoints.dart';
import '../domain/models/dashboard_stats.dart';

class DashboardRepository {
  final _dio = DioClient.instance.dio;

  Future<DashboardStats> getStats() async {
    final response = await _dio.get(ApiEndpoints.dashboardStats);
    return DashboardStats.fromJson(response.data as Map<String, dynamic>);
  }

  Future<List<RecentActivity>> getRecentActivity() async {
    final response = await _dio.get(ApiEndpoints.dashboardRecent);
    final list = response.data as List<dynamic>;
    return list
        .map((e) => RecentActivity.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
