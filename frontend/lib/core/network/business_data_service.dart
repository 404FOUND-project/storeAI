import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';

class BusinessDataService {
  final String token;

  BusinessDataService({required this.token});

  static const Duration _timeout = Duration(seconds: 20);

  Future<dynamic> get(String path) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');

    final response = await http
        .get(
          uri,
          headers: {
            'Authorization': 'Token $token',
            'Content-Type': 'application/json',
          },
        )
        .timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        'API 요청 실패 (${response.statusCode}): ${utf8.decode(response.bodyBytes)}',
      );
    }

    return jsonDecode(utf8.decode(response.bodyBytes));
  }

  Future<List<Map<String, dynamic>>> getStores() async {
    final data = await get('/store/');

    final List<dynamic> items;

    if (data is List) {
      items = data;
    } else if (data is Map && data['results'] is List) {
      items = data['results'] as List;
    } else {
      throw Exception('매장 목록 응답 형식이 올바르지 않습니다.');
    }

    return items
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // 매장 상세 정보 조회
  Future<Map<String, dynamic>> getStore(int storeId) async {
    final data = await get('/store/$storeId/');
    return Map<String, dynamic>.from(data);
  }

  // 매장 정보 수정
  Future<Map<String, dynamic>> updateStore(
    int storeId,
    Map<String, dynamic> values,
  ) async {
    final data = await _write('PATCH', '/store/$storeId/', body: values);
    return Map<String, dynamic>.from(data);
  }

  // 매장 메뉴 목록 조회
  Future<List<Map<String, dynamic>>> getMenus(int storeId) async {
    final data = await get('/store/$storeId/menus/');

    final results = data is Map ? data['results'] : data;

    if (results is! List) {
      throw Exception('메뉴 목록 응답 형식이 올바르지 않습니다.');
    }

    return results
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
  }

  // 신규 메뉴 등록
  Future<Map<String, dynamic>> createMenu(
    int storeId,
    Map<String, dynamic> values,
  ) async {
    final data = await _write('POST', '/store/$storeId/menus/', body: values);
    return Map<String, dynamic>.from(data);
  }

  // 기존 메뉴 수정
  Future<Map<String, dynamic>> updateMenu(
    int storeId,
    int menuId,
    Map<String, dynamic> values,
  ) async {
    final data = await _write(
      'PATCH',
      '/store/$storeId/menus/$menuId/',
      body: values,
    );
    return Map<String, dynamic>.from(data);
  }

  // POST / PATCH 요청 처리
  Future<dynamic> _write(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}$path');

    final request = http.Request(method, uri);
    request.headers.addAll({
      'Authorization': 'Token $token',
      'Content-Type': 'application/json',
    });

    if (body != null) {
      request.body = jsonEncode(body);
    }

    final streamed = await request.send().timeout(_timeout);
    final response = await http.Response.fromStream(streamed).timeout(_timeout);

    final responseBody = utf8.decode(response.bodyBytes);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('저장 실패 (${response.statusCode}): $responseBody');
    }

    return responseBody.isEmpty ? null : jsonDecode(responseBody);
  }

  Future<Map<String, dynamic>> getHome(int storeId) async {
    final data = await get('/sales/stores/$storeId/home/');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getSales(
    int storeId, {
    String granularity = 'day',
  }) async {
    final data = await get(
      '/sales/stores/$storeId/analysis/sales/?granularity=$granularity',
    );
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getPatterns(int storeId) async {
    final data = await get('/sales/stores/$storeId/analysis/patterns/');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getReviewAnalysis(int storeId) async {
    final data = await get('/store/$storeId/reviews/analysis/');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getReviewReport(
    int storeId, {
    required String period,
    DateTime? date,
    DateTime? startDate,
    int? year,
    int? month,
  }) async {
    final query = <String, String>{'period': period};

    String formatDate(DateTime value) {
      final y = value.year.toString().padLeft(4, '0');
      final m = value.month.toString().padLeft(2, '0');
      final d = value.day.toString().padLeft(2, '0');
      return '$y-$m-$d';
    }

    switch (period) {
      case 'daily':
        if (date == null) {
          throw ArgumentError('일간 조회에는 date가 필요합니다.');
        }
        query['date'] = formatDate(date);
        break;

      case 'weekly':
        if (startDate == null) {
          throw ArgumentError('주간 조회에는 startDate가 필요합니다.');
        }
        query['start_date'] = formatDate(startDate);
        break;

      case 'monthly':
        if (year == null || month == null) {
          throw ArgumentError('월간 조회에는 year와 month가 필요합니다.');
        }
        query['year'] = year.toString();
        query['month'] = month.toString();
        break;

      default:
        throw ArgumentError('지원하지 않는 리포트 기간입니다.');
    }

    final queryString = Uri(queryParameters: query).query;
    final data = await get('/store/$storeId/reviews/report/?$queryString');

    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getDailyReport(
    int storeId, {
    required DateTime date,
  }) async {
    final dateString =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final data = await get(
      '/sales/stores/$storeId/analysis/daily-report/?date=$dateString',
    );

    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getWeeklyReport(
    int storeId, {
    required DateTime date,
  }) async {
    final dateString =
        '${date.year.toString().padLeft(4, '0')}-'
        '${date.month.toString().padLeft(2, '0')}-'
        '${date.day.toString().padLeft(2, '0')}';

    final data = await get(
      '/sales/stores/$storeId/analysis/weekly-report/?date=$dateString',
    );

    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getSavedForecast(int storeId) async {
    final data = await get('/sales/stores/$storeId/forecast/7-days/');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getMonthlyReport(int storeId) async {
    final data = await get('/sales/stores/$storeId/analysis/monthly-report/');
    return Map<String, dynamic>.from(data);
  }

  Future<Map<String, dynamic>> getAnnualReport(
    int storeId, {
    required int year,
  }) async {
    final data = await get(
      '/sales/stores/$storeId/analysis/annual-report/?year=$year',
    );
    return Map<String, dynamic>.from(data);
  }

  // 매출 비교 조회
  Future<Map<String, dynamic>> getSalesComparison(int storeId) async {
    final data = await get('/sales/stores/$storeId/analysis/comparison/');
    return Map<String, dynamic>.from(data);
  }

  // 메뉴별 예상 판매량 조회
  Future<Map<String, dynamic>> getMenuQuantityForecast(int storeId) async {
    final data = await get('/sales/stores/$storeId/forecast/menu-quantity/');
    return Map<String, dynamic>.from(data);
  }

  // 메뉴별 실제 판매 분석 조회
  Future<Map<String, dynamic>> getMenuSalesAnalysis(int storeId) async {
    final data = await get('/sales/stores/$storeId/analysis/menu-sales/');
    return Map<String, dynamic>.from(data);
  }

  // 재고 목록 조회
  Future<Map<String, dynamic>> getInventory(int storeId) async {
    final data = await get(ApiConstants.inventory(storeId));
    return Map<String, dynamic>.from(data);
  }

  // 발주 추천 조회
  Future<Map<String, dynamic>> getReorderRecommendation(
    int storeId, {
    int targetDays = 7,
  }) async {
    final data = await get(
      ApiConstants.inventoryReorder(storeId, targetDays: targetDays),
    );
    return Map<String, dynamic>.from(data);
  }

  // 실제 주문 기반 세트 메뉴 추천 조회
  Future<Map<String, dynamic>> getSetMenuRecommendation(
    int storeId, {
    int top = 10,
  }) async {
    final data = await get(ApiConstants.setMenuRecommend(storeId, top: top));
    return Map<String, dynamic>.from(data);
  }

  // 서버에서 챗봇 FAQ 카테고리와 질문 목록 조회
  Future<Map<String, dynamic>> getFaq() async {
    final data = await get('/api/chatbot/faq/');
    return Map<String, dynamic>.from(data);
  }

  // 선택한 FAQ 질문의 실제 답변 조회
  Future<Map<String, dynamic>> getFaqAnswer(
    String questionId, {
    int? storeId,
  }) async {
    final encodedId = Uri.encodeQueryComponent(questionId);

    final storeQuery = storeId == null ? '' : '&store_id=$storeId';

    final data = await get('/api/chatbot/faq/answer/?id=$encodedId$storeQuery');

    return Map<String, dynamic>.from(data);
  }

  Future<String> askChatbot(String question, {int? storeId}) async {
    final uri = Uri.parse('${ApiConstants.baseUrl}/api/chatbot/');
    final response = await http
        .post(
          uri,
          headers: {
            'Authorization': 'Token $token',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({
            'question': question,
            if (storeId != null) 'store_id': storeId,
          }),
        )
        .timeout(_timeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception(
        '챗봇 요청 실패 (${response.statusCode}): '
        '${utf8.decode(response.bodyBytes)}',
      );
    }

    final result = jsonDecode(utf8.decode(response.bodyBytes));
    if (result is! Map) {
      throw Exception('챗봇 응답 형식이 올바르지 않습니다.');
    }

    return result['answer']?.toString() ?? '답변을 받지 못했습니다.';
  }
}
