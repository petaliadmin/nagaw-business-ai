import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/dashboard_repository.dart';
import '../../domain/models/dashboard_stats.dart';

final dashboardRepositoryProvider =
    Provider<DashboardRepository>((ref) => DashboardRepository());

final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) async {
  return ref.read(dashboardRepositoryProvider).getStats();
});

final dashboardSeriesProvider = FutureProvider<DashboardSeries>((ref) async {
  return ref.read(dashboardRepositoryProvider).getSeries();
});

final recentActivityProvider = FutureProvider<List<RecentActivity>>((ref) async {
  return ref.read(dashboardRepositoryProvider).getRecentActivity();
});
