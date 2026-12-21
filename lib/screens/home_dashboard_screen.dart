import 'package:flutter/material.dart';

import '../models/report_summary.dart';
import '../services/api_service.dart';

class HomeDashboardScreen extends StatefulWidget {
  final ApiService apiService;
  final VoidCallback? onScanPressed;

  const HomeDashboardScreen({
    super.key,
    required this.apiService,
    this.onScanPressed,
  });

  @override
  State<HomeDashboardScreen> createState() => _HomeDashboardScreenState();
}

class _HomeDashboardScreenState extends State<HomeDashboardScreen> {
  Future<void> refresh() => _loadSummary();
  ReportSummary? _summary;
  String? _errorMessage;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final summary = await widget.apiService.getSummary();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Unexpected error loading dashboard summary.';
        _isLoading = false;
      });
    }
  }

  String _formatRand(double value) => 'R${value.toStringAsFixed(2)}';

  List<MapEntry<String, double>> _sortedEntries(Map<String, double> map) {
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return entries;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Dashboard'),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadSummary,
            tooltip: 'Refresh summary',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: widget.onScanPressed,
        icon: const Icon(Icons.document_scanner_outlined),
        label: const Text('Scan Slip'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadSummary,
        child: _buildBody(colorScheme),
      ),
    );
  }

  Widget _buildBody(ColorScheme colorScheme) {
    if (_isLoading && _summary == null) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null && _summary == null) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 64),
          Icon(Icons.cloud_off, size: 48, color: colorScheme.error),
          const SizedBox(height: 16),
          Text(
            _errorMessage!,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge,
          ),
          const SizedBox(height: 20),
          Center(
            child: FilledButton.icon(
              onPressed: _loadSummary,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ),
        ],
      );
    }

    final summary = _summary;
    if (summary == null || summary.receiptsCount == 0) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: [
          const SizedBox(height: 64),
          Icon(
            Icons.receipt_long_outlined,
            size: 56,
            color: colorScheme.primary,
          ),
          const SizedBox(height: 16),
          Text(
            'No receipts recorded yet',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            'Scan a grocery slip to see store, category, and monthly totals.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      );
    }

    final categoryEntries = _sortedEntries(summary.byCategory);
    final storeEntries = _sortedEntries(summary.byStore);
    final monthEntries = summary.byMonth.entries.toList()
      ..sort((a, b) => b.key.compareTo(a.key));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: MaterialBanner(
              content: Text(_errorMessage!),
              actions: [
                TextButton(
                  onPressed: _loadSummary,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        _KpiGrid(
          receiptsCount: summary.receiptsCount,
          totalSpentText: _formatRand(summary.totalSpent),
          totalDiscountsText: _formatRand(summary.totalDiscounts),
        ),
        const SizedBox(height: 20),
        _BreakdownSection(
          title: 'Spend by Category',
          entries: categoryEntries,
          formatAmount: _formatRand,
          barColor: colorScheme.primary,
        ),
        const SizedBox(height: 20),
        _BreakdownSection(
          title: 'Spend by Store',
          entries: storeEntries,
          formatAmount: _formatRand,
          barColor: colorScheme.secondary,
        ),
        const SizedBox(height: 20),
        _BreakdownSection(
          title: 'Monthly Spend',
          entries: monthEntries,
          formatAmount: _formatRand,
          barColor: colorScheme.tertiary,
        ),
      ],
    );
  }
}

class _KpiGrid extends StatelessWidget {
  final int receiptsCount;
  final String totalSpentText;
  final String totalDiscountsText;

  const _KpiGrid({
    required this.receiptsCount,
    required this.totalSpentText,
    required this.totalDiscountsText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricCard(
            label: 'Total Spent',
            value: totalSpentText,
            icon: Icons.payments_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            label: 'Discounts Saved',
            value: totalDiscountsText,
            icon: Icons.savings_outlined,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricCard(
            label: 'Receipts',
            value: '$receiptsCount',
            icon: Icons.receipt_outlined,
          ),
        ),
      ],
    );
  }
}

class _MetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text(
              value,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BreakdownSection extends StatelessWidget {
  final String title;
  final List<MapEntry<String, double>> entries;
  final String Function(double) formatAmount;
  final Color barColor;

  const _BreakdownSection({
    required this.title,
    required this.entries,
    required this.formatAmount,
    required this.barColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxVal = entries.isEmpty
        ? 1.0
        : entries
        .map((e) => e.value)
        .reduce((a, b) => a > b ? a : b)
        .clamp(0.01, double.infinity);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 12),
            if (entries.isEmpty)
              Text(
                'No breakdown data available.',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              )
            else
              ...entries.map((entry) {
                final ratio = (entry.value / maxVal).clamp(0.0, 1.0);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              entry.key,
                              style: theme.textTheme.bodyMedium,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            formatAmount(entry.value),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 7,
                          color: barColor,
                          backgroundColor: barColor.withValues(alpha: 0.14),
                        ),
                      ),
                    ],
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}
