import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/stat_card.dart';
import '../widgets/recent_activity_item.dart';
import '../widgets/revenue_line_chart.dart';
import '../widgets/invoice_status_pie_chart.dart';
import '../widgets/top_clients_bar_chart.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statsAsync = ref.watch(dashboardStatsProvider);
    final seriesAsync = ref.watch(dashboardSeriesProvider);
    final activityAsync = ref.watch(recentActivityProvider);
    final authState = ref.watch(authStateProvider);
    final merchantName = authState.valueOrNull?.user?.businessName ??
        authState.valueOrNull?.user?.name ?? 'Marchand';

    return Scaffold(
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(dashboardStatsProvider);
          ref.invalidate(dashboardSeriesProvider);
          ref.invalidate(recentActivityProvider);
        },
        child: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 120,
              pinned: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: const BoxDecoration(
                    gradient: AppColors.backgroundGradient,
                  ),
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.screenPaddingH,
                    60,
                    AppSpacing.screenPaddingH,
                    AppSpacing.md,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Bonjour 👋',
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textSecondaryDark,
                            ),
                          ),
                          Text(
                            merchantName,
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                        ],
                      ),
                      _NotifBell(),
                    ],
                  ),
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.screenPaddingH),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── AI Chat Banner ────────────────────────────────────────
                    _AIChatBanner(),
                    const SizedBox(height: AppSpacing.lg),

                    // ── Stats Grid ────────────────────────────────────────────
                    Text(
                      'Vue d\'ensemble',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    statsAsync.when(
                      loading: () => const _StatsPlaceholder(),
                      error: (e, _) => _ErrorCard(message: e.toString()),
                      data: (stats) => Column(
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  label: 'Chiffre d\'affaires',
                                  value: AppFormatters.formatXOFCompact(stats.totalRevenue),
                                  icon: Icons.trending_up,
                                  color: AppColors.primary,
                                  subtitle: stats.growthPercent >= 0
                                      ? '+${stats.growthPercent.toStringAsFixed(1)}% ce mois'
                                      : '${stats.growthPercent.toStringAsFixed(1)}% ce mois',
                                  subtitleColor: stats.growthPercent >= 0
                                      ? AppColors.success
                                      : AppColors.error,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: StatCard(
                                  label: 'Factures',
                                  value: stats.totalInvoices.toString(),
                                  icon: Icons.receipt_long,
                                  color: AppColors.info,
                                  subtitle: '${stats.paidInvoices} payées',
                                  subtitleColor: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Row(
                            children: [
                              Expanded(
                                child: StatCard(
                                  label: 'En attente',
                                  value: stats.pendingInvoices.toString(),
                                  icon: Icons.hourglass_empty,
                                  color: AppColors.warning,
                                  subtitle: 'factures',
                                  subtitleColor: AppColors.textMutedDark,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: StatCard(
                                  label: 'Clients',
                                  value: stats.totalCustomers.toString(),
                                  icon: Icons.people,
                                  color: AppColors.success,
                                  subtitle: 'total',
                                  subtitleColor: AppColors.textMutedDark,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: AppSpacing.xl),

                    // ── Charts ────────────────────────────────────────────────
                    Text(
                      'Revenus mensuels',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.textSecondaryDark,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    seriesAsync.when(
                      loading: () => _ChartShimmer(height: 200),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (s) => RevenueLineChart(data: s.revenueByMonth),
                    ),

                    const SizedBox(height: AppSpacing.lg),
                    Text(
                      'Répartition des factures',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: AppColors.textSecondaryDark,
                          ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    seriesAsync.when(
                      loading: () => _ChartShimmer(height: 170),
                      error: (_, __) => const SizedBox.shrink(),
                      data: (s) => InvoiceStatusPieChart(
                            breakdown: s.invoiceStatusBreakdown,
                          ),
                    ),

                    if (seriesAsync.valueOrNull?.topClients.isNotEmpty == true) ...[
                      const SizedBox(height: AppSpacing.lg),
                      Text(
                        'Top 5 clients',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              color: AppColors.textSecondaryDark,
                            ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TopClientsBarChart(
                        clients: seriesAsync.valueOrNull!.topClients,
                      ),
                    ],

                    const SizedBox(height: AppSpacing.xl),

                    // ── Recent Activity ───────────────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Activité récente',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        TextButton(
                          onPressed: () => context.go('/invoices'),
                          child: const Text('Voir tout'),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    activityAsync.when(
                      loading: () => const Center(
                        child: Padding(
                          padding: EdgeInsets.all(AppSpacing.lg),
                          child: CircularProgressIndicator(color: AppColors.primary),
                        ),
                      ),
                      error: (e, _) => _ErrorCard(message: 'Impossible de charger l\'activité'),
                      data: (activities) => activities.isEmpty
                          ? const _EmptyActivity()
                          : Column(
                              children: activities
                                  .take(5)
                                  .map((a) => RecentActivityItem(activity: a))
                                  .toList(),
                            ),
                    ),
                    const SizedBox(height: AppSpacing.xxxl),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifBell extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {},
      icon: Stack(
        children: [
          const Icon(Icons.notifications_outlined, color: AppColors.textPrimaryDark),
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AIChatBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.go('/chat'),
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          gradient: AppColors.primaryGradient,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
              ),
              child: const Icon(Icons.auto_awesome, color: Colors.white, size: 22),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Parlez à votre assistant IA',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Créez des factures, cherchez des clients...',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }
}

class _StatsPlaceholder extends StatelessWidget {
  const _StatsPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(child: _ShimmerCard()),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: _ShimmerCard()),
          ],
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            Expanded(child: _ShimmerCard()),
            const SizedBox(width: AppSpacing.md),
            Expanded(child: _ShimmerCard()),
          ],
        ),
      ],
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceDark,
      highlightColor: AppColors.elevatedDark,
      child: Container(
        height: 100,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
      ),
    );
  }
}

class _ChartShimmer extends StatelessWidget {
  final double height;
  const _ChartShimmer({required this.height});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: AppColors.surfaceDark,
      highlightColor: AppColors.elevatedDark,
      child: Container(
        height: height,
        decoration: BoxDecoration(
          color: AppColors.surfaceDark,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  final String message;
  const _ErrorCard({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorLight.withOpacity(0.1),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.error.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline, color: AppColors.error, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(color: AppColors.error, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyActivity extends StatelessWidget {
  const _EmptyActivity();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, color: AppColors.textMutedDark, size: 48),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Aucune activité récente',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.textMutedDark,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
