class DashboardMetrics {
  final int jobsCompleted;
  final double revenueInvoiced;
  final int quotesSent;
  final int quotesAccepted;
  final double pendingPayments;
  final int jobsPending;
  final int jobsScheduledToday;
  final double paidToday;
  final double overdueAmount;
  final double totalSalesExpected;
  final double upcomingPayments;

  DashboardMetrics({
    this.jobsCompleted = 0,
    this.revenueInvoiced = 0.0,
    this.quotesSent = 0,
    this.quotesAccepted = 0,
    this.pendingPayments = 0.0,
    this.jobsPending = 0,
    this.jobsScheduledToday = 0,
    this.paidToday = 0.0,
    this.overdueAmount = 0.0,
    this.totalSalesExpected = 0.0,
    this.upcomingPayments = 0.0,
  });

  factory DashboardMetrics.empty() => DashboardMetrics();
}

class MetricChange {
  final double change;
  final double previousValue;

  MetricChange({required this.change, required this.previousValue});
}

class DashboardComparison {
  final MetricChange jobsCompleted;
  final MetricChange revenueInvoiced;
  final MetricChange quotesSent;
  final MetricChange quotesAccepted;

  DashboardComparison({
    required this.jobsCompleted,
    required this.revenueInvoiced,
    required this.quotesSent,
    required this.quotesAccepted,
  });

  factory DashboardComparison.empty() {
    final emptyChange = MetricChange(change: 0, previousValue: 0);
    return DashboardComparison(
      jobsCompleted: emptyChange,
      revenueInvoiced: emptyChange,
      quotesSent: emptyChange,
      quotesAccepted: emptyChange,
    );
  }
}
