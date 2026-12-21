import 'package:flutter/material.dart';

import 'screens/home_dashboard_screen.dart';
import 'screens/scan_review_screen.dart';
import 'services/api_service.dart';

void main() {
  runApp(const ReceiptTrackerApp());
}

class ReceiptTrackerApp extends StatelessWidget {
  const ReceiptTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final apiService = ApiService();

    return MaterialApp(
      title: 'Receipt Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: Builder(
        builder: (context) => HomeDashboardScreen(
          apiService: apiService,
          onScanPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => ScanReviewScreen(apiService: apiService),
              ),
            );
          },
        ),
      ),
    );
  }
}