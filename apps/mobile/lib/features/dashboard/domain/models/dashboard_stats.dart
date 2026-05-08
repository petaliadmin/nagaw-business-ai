class DashboardStats {
  final double totalRevenue;
  final int totalInvoices;
  final int paidInvoices;
  final int pendingInvoices;
  final int overdueInvoices;
  final int totalCustomers;
  final double revenueThisMonth;
  final double revenueLastMonth;

  const DashboardStats({
    required this.totalRevenue,
    required this.totalInvoices,
    required this.paidInvoices,
    required this.pendingInvoices,
    required this.overdueInvoices,
    required this.totalCustomers,
    required this.revenueThisMonth,
    required this.revenueLastMonth,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    return DashboardStats(
      totalRevenue: (json['totalRevenue'] as num?)?.toDouble() ?? 0,
      totalInvoices: (json['totalInvoices'] as num?)?.toInt() ?? 0,
      paidInvoices: (json['paidInvoices'] as num?)?.toInt() ?? 0,
      pendingInvoices: (json['pendingInvoices'] as num?)?.toInt() ?? 0,
      overdueInvoices: (json['overdueInvoices'] as num?)?.toInt() ?? 0,
      totalCustomers: (json['totalCustomers'] as num?)?.toInt() ?? 0,
      revenueThisMonth: (json['revenueThisMonth'] as num?)?.toDouble() ?? 0,
      revenueLastMonth: (json['revenueLastMonth'] as num?)?.toDouble() ?? 0,
    );
  }

  double get growthPercent {
    if (revenueLastMonth == 0) return 0;
    return ((revenueThisMonth - revenueLastMonth) / revenueLastMonth) * 100;
  }
}

class RevenueDataPoint {
  final String month; // 'YYYY-MM'
  final double revenue;

  const RevenueDataPoint({required this.month, required this.revenue});

  factory RevenueDataPoint.fromJson(Map<String, dynamic> json) => RevenueDataPoint(
        month: json['month'] as String? ?? '',
        revenue: (json['revenue'] as num?)?.toDouble() ?? 0,
      );
}

class TopClientData {
  final String name;
  final double totalPaid;
  final int invoiceCount;

  const TopClientData({
    required this.name,
    required this.totalPaid,
    required this.invoiceCount,
  });

  factory TopClientData.fromJson(Map<String, dynamic> json) => TopClientData(
        name: json['name'] as String? ?? '',
        totalPaid: (json['totalPaid'] as num?)?.toDouble() ?? 0,
        invoiceCount: (json['invoiceCount'] as num?)?.toInt() ?? 0,
      );
}

class DashboardSeries {
  final List<RevenueDataPoint> revenueByMonth;
  final Map<String, int> invoiceStatusBreakdown;
  final List<TopClientData> topClients;
  final String currency;

  const DashboardSeries({
    required this.revenueByMonth,
    required this.invoiceStatusBreakdown,
    required this.topClients,
    required this.currency,
  });

  factory DashboardSeries.fromJson(Map<String, dynamic> json) => DashboardSeries(
        revenueByMonth: (json['revenueByMonth'] as List<dynamic>? ?? [])
            .map((e) => RevenueDataPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
        invoiceStatusBreakdown:
            (json['invoiceStatusBreakdown'] as Map<String, dynamic>? ?? {})
                .map((k, v) => MapEntry(k, (v as num).toInt())),
        topClients: (json['topClients'] as List<dynamic>? ?? [])
            .map((e) => TopClientData.fromJson(e as Map<String, dynamic>))
            .toList(),
        currency: json['currency'] as String? ?? 'XOF',
      );
}

class RecentActivity {
  final String id;
  final String type;
  final String description;
  final double? amount;
  final DateTime createdAt;

  const RecentActivity({
    required this.id,
    required this.type,
    required this.description,
    this.amount,
    required this.createdAt,
  });

  factory RecentActivity.fromJson(Map<String, dynamic> json) {
    return RecentActivity(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      description: json['description'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble(),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    );
  }
}
