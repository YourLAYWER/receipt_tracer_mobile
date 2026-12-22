
import 'package:flutter/material.dart';

import '../models/receipt_summary.dart';
import '../services/api_service.dart';

class ReceiptHistoryScreen extends StatefulWidget {
  final ApiService apiService;

  const ReceiptHistoryScreen({super.key, required this.apiService});

  @override
  State<ReceiptHistoryScreen> createState() => _ReceiptHistoryScreenState();
}

class _ReceiptHistoryScreenState extends State<ReceiptHistoryScreen> {
  List<ReceiptSummary> _receipts = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadReceipts();
  }

  Future<void> _loadReceipts() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final receipts = await widget.apiService.getReceipts();
      if (!mounted) return;
      setState(() {
        _receipts = receipts;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Receipt History')),
      body: RefreshIndicator(
        onRefresh: _loadReceipts,
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Text(_error!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _loadReceipts,
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }
    if (_receipts.isEmpty) {
      return ListView(
        children: const [
          Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('No saved receipts yet.')),
          ),
        ],
      );
    }
    return ListView.separated(
      itemCount: _receipts.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final r = _receipts[index];
        return ListTile(
          title: Text(r.store),
          subtitle: Text(
            '${r.receiptDate ?? 'No date'} · ${r.itemCount} items',
          ),
          trailing: Text(
            'R ${r.totalAmount.toStringAsFixed(2)}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        );
      },
    );
  }
}