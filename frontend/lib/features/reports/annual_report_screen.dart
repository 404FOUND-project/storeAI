import 'package:flutter/material.dart';

import '../../core/network/business_data_service.dart';

const _annualBlue = Color(0xFF3182F6);
const _annualInk = Color(0xFF1B2B45);
const _annualMuted = Color(0xFF697386);
const _annualLine = Color(0xFFE8EBF0);

class AnnualReportScreen extends StatefulWidget {
  final int storeId;
  final int year;
  final BusinessDataService businessService;

  const AnnualReportScreen({
    super.key,
    required this.storeId,
    required this.year,
    required this.businessService,
  });

  @override
  State<AnnualReportScreen> createState() => _AnnualReportScreenState();
}

class _AnnualReportScreenState extends State<AnnualReportScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic> _report = {};

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final result = await widget.businessService.getAnnualReport(
        widget.storeId,
        year: widget.year,
      );

      if (!mounted) return;
      setState(() {
        _report = result;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Map<String, dynamic> _map(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : {};

  List<dynamic> _list(dynamic value) => value is List ? value : [];

  double _num(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) {
    final number = _num(value).round();
    final formatted = number.abs().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );
    return '${number < 0 ? '-' : ''}₩$formatted';
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _annualLine),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: _annualInk,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(color: _annualMuted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {String? detail}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: _annualMuted, fontSize: 12)),
        const SizedBox(height: 7),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: _annualInk,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 5),
          Text(
            detail,
            style: const TextStyle(color: _annualMuted, fontSize: 11),
          ),
        ],
      ],
    );
  }

  Widget _monthlyChart(List<dynamic> rows) {
    if (rows.isEmpty) {
      return const Text(
        '월별 매출 데이터가 없습니다.',
        style: TextStyle(color: _annualMuted, fontSize: 12),
      );
    }

    final values = rows.map((row) => _num(_map(row)['sales'])).toList();
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 205,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: rows.map((item) {
          final row = _map(item);
          final month = _num(row['month']).toInt();
          final sales = _num(row['sales']);
          final orders = _num(row['orders']).toInt();
          final height = maxValue == 0
              ? 2.0
              : (sales / maxValue * 125).clamp(2.0, 125.0).toDouble();

          return Expanded(
            child: Tooltip(
              message: '$month월\n매출 ${_money(sales)}\n주문 $orders건',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      sales == 0 ? '-' : '${(sales / 10000).round()}만',
                      style: const TextStyle(
                        color: _annualMuted,
                        fontSize: 8,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: height,
                      decoration: BoxDecoration(
                        color: sales == 0
                            ? _annualLine
                            : _annualBlue,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '$month월',
                      style: const TextStyle(
                        color: _annualInk,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _monthlyRows(List<dynamic> rows) {
    return Column(
      children: rows.map((item) {
        final row = _map(item);
        final month = _num(row['month']).toInt();
        final sales = _num(row['sales']);
        final orders = _num(row['orders']).toInt();
        final recordedDays = _num(row['recorded_days']).toInt();

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              SizedBox(
                width: 42,
                child: Text(
                  '$month월',
                  style: const TextStyle(
                    color: _annualInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  _money(sales),
                  style: const TextStyle(
                    color: _annualInk,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                '$orders건',
                style: const TextStyle(color: _annualMuted, fontSize: 11),
              ),
              const SizedBox(width: 8),
              Text(
                '$recordedDays일',
                style: const TextStyle(color: _annualMuted, fontSize: 11),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _menuRows(List<dynamic> items, {required bool byQuantity}) {
    if (items.isEmpty) {
      return const Text(
        '집계된 메뉴 데이터가 없습니다.',
        style: TextStyle(color: _annualMuted, fontSize: 12),
      );
    }

    return Column(
      children: List.generate(items.length, (index) {
        final menu = _map(items[index]);
        final name = menu['menu_name']?.toString() ?? '메뉴';
        final quantity = _num(menu['quantity']).toInt();
        final revenue = _num(menu['revenue']);

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 9),
          child: Row(
            children: [
              Container(
                width: 25,
                height: 25,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: index == 0
                      ? const Color(0xFFEAF2FF)
                      : const Color(0xFFF3F5F8),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: _annualBlue,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: _annualInk,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                byQuantity ? '$quantity개' : _money(revenue),
                style: const TextStyle(
                  color: _annualBlue,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _weekdayChart(List<dynamic> rows) {
    if (rows.isEmpty) {
      return const Text(
        '요일별 데이터가 없습니다.',
        style: TextStyle(color: _annualMuted, fontSize: 12),
      );
    }

    final values = rows.map((e) => _num(_map(e)['avg_daily_sales'])).toList();
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);

    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: rows.map((item) {
          final row = _map(item);
          final name = row['weekday']?.toString() ?? '';
          final value = _num(row['avg_daily_sales']);
          final days = _num(row['recorded_days']).toInt();
          final height = maxValue == 0
              ? 2.0
              : (value / maxValue * 110).clamp(2.0, 110.0).toDouble();

          return Expanded(
            child: Tooltip(
              message: '$name\n평균 매출 ${_money(value)}\n기록 $days일',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      value == 0 ? '-' : '${(value / 10000).toStringAsFixed(1)}만',
                      style: const TextStyle(
                        color: _annualMuted,
                        fontSize: 8,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: height,
                      decoration: BoxDecoration(
                        color: _annualBlue,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      name.replaceAll('요일', ''),
                      style: const TextStyle(
                        color: _annualInk,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _hourlyChart(List<dynamic> rows) {
    final activeRows = rows.where((item) {
      return _num(_map(item)['total_sales']) > 0;
    }).toList();

    if (activeRows.isEmpty) {
      return const Text(
        '시간대별 데이터가 없습니다.',
        style: TextStyle(color: _annualMuted, fontSize: 12),
      );
    }

    final values = activeRows
        .map((e) => _num(_map(e)['avg_daily_sales']))
        .toList();
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: activeRows.length * 43.0,
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: activeRows.map((item) {
            final row = _map(item);
            final hour = _num(row['hour']).toInt();
            final value = _num(row['avg_daily_sales']);
            final height = maxValue == 0
                ? 2.0
                : (value / maxValue * 110).clamp(2.0, 110.0).toDouble();

            return SizedBox(
              width: 43,
              child: Tooltip(
                message: '$hour시\n일평균 매출 ${_money(value)}',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        '${(value / 10000).toStringAsFixed(1)}만',
                        style: const TextStyle(
                          color: _annualMuted,
                          fontSize: 8,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        height: height,
                        decoration: BoxDecoration(
                          color: _annualBlue,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '$hour시',
                        style: const TextStyle(
                          color: _annualInk,
                          fontSize: 9,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _insightRows(List<dynamic> insights) {
    if (insights.isEmpty) {
      return const Text(
        '확인된 연간 인사이트가 없습니다.',
        style: TextStyle(color: _annualMuted, fontSize: 12),
      );
    }

    return Column(
      children: insights.map((item) {
        final insight = _map(item);
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.check_circle_outline_rounded,
                color: _annualBlue,
                size: 19,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      insight['title']?.toString() ?? '',
                      style: const TextStyle(
                        color: _annualInk,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      insight['detail']?.toString() ?? '',
                      style: const TextStyle(
                        color: _annualMuted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildContent() {
    if (_report['status'] != 'AVAILABLE') {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.insert_chart_outlined_rounded,
                size: 42,
                color: _annualMuted,
              ),
              const SizedBox(height: 12),
              Text(
                '${widget.year}년 매출 데이터가 없습니다.',
                style: const TextStyle(
                  color: _annualInk,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                '해당 연도에 집계된 매출 기록이 없습니다.',
                style: TextStyle(color: _annualMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      );
    }

    final summary = _map(_report['summary']);
    final monthly = _list(_report['monthly']);
    final menus = _map(_report['menus']);
    final patterns = _map(_report['patterns']);
    final weekday = _list(patterns['weekday']);
    final hourly = _list(patterns['hourly']);
    final insights = _list(_report['insights']);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                '연간 경영 성과 요약',
                subtitle: '${widget.year}년 전체 매출 집계',
              ),
              Row(
                children: [
                  Expanded(
                    child: _metric('연간 총매출', _money(summary['total_sales'])),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metric(
                      '총 주문 수',
                      '${summary['order_count'] ?? 0}건',
                    ),
                  ),
                ],
              ),
              const Divider(height: 28, color: _annualLine),
              Row(
                children: [
                  Expanded(
                    child: _metric('평균 객단가', _money(summary['average_ticket'])),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metric(
                      '매출 기록일',
                      '${summary['recorded_sales_days'] ?? 0}일',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                '월별 매출 추이',
                subtitle: '1월부터 12월까지 월별 매출 · 막대를 누르면 상세 수치를 확인할 수 있습니다.',
              ),
              _monthlyChart(monthly),
              const Divider(height: 24, color: _annualLine),
              Row(
                children: const [
                  Expanded(
                    child: Text(
                      '월',
                      style: TextStyle(color: _annualMuted, fontSize: 11),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '매출',
                      style: TextStyle(color: _annualMuted, fontSize: 11),
                    ),
                  ),
                  Text(
                    '주문 수',
                    style: TextStyle(color: _annualMuted, fontSize: 11),
                  ),
                  SizedBox(width: 8),
                  Text(
                    '기록일',
                    style: TextStyle(color: _annualMuted, fontSize: 11),
                  ),
                ],
              ),
              const Divider(height: 16, color: _annualLine),
              _monthlyRows(monthly),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                '메뉴 판매 성과 TOP 5',
                subtitle: '판매 수량과 매출 기준 순위',
              ),
              const Text(
                '판매 수량 기준',
                style: TextStyle(
                  color: _annualInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              _menuRows(
                _list(menus['top_quantity']),
                byQuantity: true,
              ),
              const Divider(height: 22, color: _annualLine),
              const Text(
                '매출 기준',
                style: TextStyle(
                  color: _annualInk,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 5),
              _menuRows(
                _list(menus['top_revenue']),
                byQuantity: false,
              ),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                '요일별 운영 패턴',
                subtitle: '요일별 평균 일매출',
              ),
              _weekdayChart(weekday),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                '시간대별 운영 패턴',
                subtitle: '연간 매출 기록일 기준 시간대별 일평균 매출',
              ),
              _hourlyChart(hourly),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                '연간 종합 인사이트',
                subtitle: '집계된 매출과 판매 기록에서 확인된 특징',
              ),
              _insightRows(insights),
            ],
          ),
        ),

      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: true,
      child: Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: AppBar(
        toolbarHeight: 90,
        title: Text('${widget.year}년 연간 경영 리포트'),
        backgroundColor: const Color(0xFFFAFAFA),
        foregroundColor: _annualInk,
        elevation: 0,
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          '연간 리포트를 불러오지 못했습니다.',
                          style: TextStyle(
                            color: _annualInk,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: _annualMuted,
                            fontSize: 11,
                          ),
                        ),
                        const SizedBox(height: 14),
                        ElevatedButton(
                          onPressed: _loadReport,
                          child: const Text('다시 시도'),
                        ),
                      ],
                    ),
                  ),
                )
              : _buildContent(),
      ),
    );
  }
}
