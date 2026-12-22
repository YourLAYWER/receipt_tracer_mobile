import 'dart:io';
import 'package:dio/dio.dart';

import '../config/api_config.dart';
import '../models/receipt_models.dart';
import '../models/report_summary.dart';
import '../models/receipt_summary.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class ApiService {
  final Dio _dio;

  ApiService({Dio? dio, String? baseUrl})
      : _dio = dio ??
      Dio(
        BaseOptions(
          baseUrl: baseUrl ?? ApiConfig.baseUrl,
          connectTimeout: ApiConfig.connectTimeout,
          receiveTimeout: ApiConfig.receiveTimeout,
          headers: {'Accept': 'application/json'},
        ),
      );

  Map<String, dynamic>? _asJsonMap(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  /// Verifies that the FastAPI backend is reachable.
  Future<bool> checkHealth() async {
    try {
      final response = await _dio.get('/health');
      final map = _asJsonMap(response.data);
      return response.statusCode == 200 && map?['status'] == 'ok';
    } on DioException {
      return false;
    }
  }

  /// Uploads a receipt image for OCR + parsing without persisting to SQLite yet.
  Future<ScanResult> scanReceipt(File imageFile) async {
    try {
      final fileName = imageFile.uri.pathSegments.last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(
          imageFile.path,
          filename: fileName,
        ),
      });

      final response = await _dio.post(
        '/receipts/scan',
        data: formData,
        options: Options(contentType: 'multipart/form-data'),
      );

      final data = _asJsonMap(response.data);
      if (data == null) {
        throw const ApiException('Empty response received from scanner.');
      }
      return ScanResult.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Failed to scan receipt.');
    }
  }

  /// Persists the user-reviewed receipt into SQLite and returns its new ID.
  Future<int> saveReceipt(SaveReceiptPayload payload) async {
    try {
      final response = await _dio.post(
        '/receipts',
        data: payload.toJson(),
      );

      final map = _asJsonMap(response.data);
      final receiptId = map?['receipt_id'];
      if (receiptId == null) {
        throw const ApiException('Server did not return a receipt ID.');
      }
      return (receiptId as num).toInt();
    } on DioException catch (e) {
      if (e.response?.statusCode == 409) {
        throw const ApiException(
          'This receipt has already been saved.',
          statusCode: 409,
        );
      }
      throw _mapDioError(e, fallback: 'Failed to save receipt.');
    }
  }

  /// Fetches aggregated spending metrics for the dashboard.
  Future<ReportSummary> getSummary() async {
    try {
      final response = await _dio.get('/reports/summary');
      final data = _asJsonMap(response.data);
      if (data == null) {
        throw const ApiException('Empty summary response from server.');
      }
      return ReportSummary.fromJson(data);
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Failed to load spending summary.');
    }
  }

  /// Saves a new keyword rule to config/categories.json on the backend.
  Future<void> addCategoryKeyword({
    required String category,
    required String keyword,
  }) async {
    try {
      await _dio.post(
        '/categories/keywords',
        data: {
          'category': category,
          'keyword': keyword.trim(),
        },
      );
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Failed to save category keyword.');
    }
  }

  ApiException _mapDioError(DioException e, {required String fallback}) {
    final statusCode = e.response?.statusCode;
    final bodyMap = _asJsonMap(e.response?.data);
    final detail = bodyMap?['detail']?.toString();

    if (detail != null && detail.isNotEmpty) {
      return ApiException(detail, statusCode: statusCode);
    }

    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return ApiException(
          'Request timed out. Check your Wi-Fi connection and server load.',
          statusCode: statusCode,
        );
      case DioExceptionType.connectionError:
        return ApiException(
          'Cannot reach server at ${_dio.options.baseUrl}. Ensure FastAPI is running.',
          statusCode: statusCode,
        );
      default:
        return ApiException(fallback, statusCode: statusCode);
    }
  }

  /// Fetches available category names from config/categories.json via FastAPI.
  Future<List<String>> getCategories() async {
    try {
      final response = await _dio.get('/categories');
      final map = _asJsonMap(response.data);
      final raw = map?['categories'];
      if (raw is! List) {
        throw const ApiException('Invalid categories response from server.');
      }
      return raw.map((e) => e.toString()).toList();
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Failed to load categories.');
    }
  }

  Future<List<ReceiptSummary>> getReceipts({int limit = 50}) async {
    try {
      final response = await _dio.get(
        '/receipts',
        queryParameters: {'limit': limit},
      );
      final data = response.data;
      if (data is! List) {
        throw const ApiException('Invalid receipts list from server.');
      }
      final items = <ReceiptSummary>[];
      for (final raw in data) {
        final map = _asJsonMap(raw);
        if (map != null) {
          items.add(ReceiptSummary.fromJson(map));
        }
      }
      return items;
    } on DioException catch (e) {
      throw _mapDioError(e, fallback: 'Failed to load receipt history.');
    }
  }
}