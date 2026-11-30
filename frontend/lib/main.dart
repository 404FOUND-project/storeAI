import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';

import 'core/network/auth_service.dart';
import 'core/network/business_data_service.dart';
import 'features/auth/login_screen.dart';
import 'features/reports/annual_report_screen.dart';

void main() => runApp(const CafeOnApp());

const blue = Color(0xFF3182F6);
const ink = Color(0xFF1B2B45);
const muted = Color(0xFF697386);
const line = Color(0xFFE8EBF0);
const bg = Color(0xFFF4F7FB);
const green = Color(0xFF15956F);

class CafeOnApp extends StatefulWidget {
  const CafeOnApp({super.key});

  @override
  State<CafeOnApp> createState() => _CafeOnAppState();
}

class _CafeOnAppState extends State<CafeOnApp> {
  Map<String, dynamic>? _user;
  String? _token;
  bool _isCheckingLogin = true;

  @override
  void initState() {
    super.initState();
    _checkLogin();
  }

  // 앱 실행 시 저장된 토큰 확인
  Future<void> _checkLogin() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString('auth_token');

    if (savedToken != null) {
      try {
        final user = await AuthService().getMe(savedToken);

        if (!mounted) return;

        setState(() {
          _token = savedToken;
          _user = user;
        });
      } catch (_) {
        await prefs.remove('auth_token');
      }
    }

    if (!mounted) return;

    setState(() {
      _isCheckingLogin = false;
    });
  }

  // 로그인 성공 처리
  Future<void> _handleLoginSuccess(Map<String, dynamic> result) async {
    final token = result['token'];
    final user = result['user'];

    if (token is! String || user is! Map) {
      throw Exception('로그인 응답 형식이 올바르지 않습니다.');
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);

    if (!mounted) return;

    setState(() {
      _token = token;
      _user = Map<String, dynamic>.from(user);
    });
  }

  // 로그아웃 처리
  Future<void> _handleLogout() async {
    final token = _token;

    if (token != null) {
      try {
        await AuthService().logout(token);
      } catch (_) {
        // 서버 연결에 실패해도 앱에서는 로그아웃 처리
      }
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');

    if (!mounted) return;

    setState(() {
      _user = null;
      _token = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '카페온',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFF1E232A),
        colorScheme: ColorScheme.fromSeed(seedColor: blue),
      ),
      home: _isCheckingLogin
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : _user == null || _token == null
          ? LoginPhoneFrameScreen(
              child: LoginScreen(onLoginSuccess: _handleLoginSuccess),
            )
          : PhoneFrameScreen(
              user: _user!,
              token: _token!,
              onLogout: _handleLogout,
            ),
    );
  }
}

class PhoneFrameScreen extends StatelessWidget {
  final Map<String, dynamic> user;
  final String token;
  final Future<void> Function() onLogout;

  const PhoneFrameScreen({
    super.key,
    required this.user,
    required this.token,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF181C24),
      body: Center(
        child: Container(
          width: 390,
          height: 800,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: const Color(0xFF3A4252), width: 10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(
              children: [
                // 휴대폰 프레임 내부에서 화면을 전환하도록 중첩 Navigator 사용
                Navigator(
                  onGenerateRoute: (settings) => MaterialPageRoute<void>(
                    settings: settings,
                    builder: (_) =>
                        CafeHome(user: user, token: token, onLogout: onLogout),
                  ),
                ),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 30,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 110,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Color(0xFF111418),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginPhoneFrameScreen extends StatelessWidget {
  final Widget child;

  const LoginPhoneFrameScreen({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF181C24),
      body: Center(
        child: Container(
          width: 390,
          height: 800,
          decoration: BoxDecoration(
            color: Colors.black,
            borderRadius: BorderRadius.circular(40),
            border: Border.all(color: const Color(0xFF3A4252), width: 10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 30,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(30),
            child: Stack(
              children: [
                Positioned.fill(child: child),
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: 30,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        width: 110,
                        height: 22,
                        decoration: const BoxDecoration(
                          color: Colors.black,
                          borderRadius: BorderRadius.vertical(
                            bottom: Radius.circular(14),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: const BoxDecoration(
                                color: Color(0xFF111418),
                                shape: BoxShape.circle,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CafeHome extends StatefulWidget {
  final Map<String, dynamic> user;
  final String token;
  final Future<void> Function() onLogout;

  const CafeHome({
    super.key,
    required this.user,
    required this.token,
    required this.onLogout,
  });

  @override
  State<CafeHome> createState() => _CafeHomeState();
}

class _CafeHomeState extends State<CafeHome> {
  int tab = 0;
  int _aiAnalysisSection = 0;
  bool showNotifications = false;
  bool notificationsRead = false;
  final Set<int> readNotifications = {};

  late final BusinessDataService _businessService;
  bool _isBusinessLoading = true;
  String? _businessError;
  int? _storeId;
  String? _storeName;
  Map<String, dynamic>? _homeData;

  int _salesPeriodIndex = 1;
  bool _isSalesLoading = false;
  String? _salesError;
  Map<String, dynamic>? _salesData;
  Map<String, dynamic>? _patternsData;
  Map<String, dynamic>? _dailySalesData;
  int? _hoveredWeekIndex;
  Map<String, dynamic>? _forecastData;
  bool _isForecastLoading = false;
  String? _forecastError;
  Map<String, dynamic>? _salesComparisonData;
  bool _isSalesComparisonLoading = false;
  String? _salesComparisonError;

  Map<String, dynamic>? _menuSalesAnalysisData;
  Map<String, dynamic>? _dailyWeatherReportData;
  bool _isMenuSalesAnalysisLoading = false;
  String? _menuSalesAnalysisError;
  Map<String, dynamic>? _reviewData;
  bool _isReviewLoading = false;
  String? _reviewError;

  Map<String, dynamic>? _inventoryData;
  Map<String, dynamic>? _reorderData;
  bool _isInventoryLoading = false;
  String? _inventoryError;

  Map<String, dynamic>? _setRecommendationData;
  bool _isSetRecommendationLoading = false;
  String? _setRecommendationError;

  String get _salesGranularity {
    if (_salesPeriodIndex == 0) return 'day';
    if (_salesPeriodIndex == 1) return 'week';
    return 'month';
  }

  Future<void> _loadSalesData() async {
    if (_storeId == null) return;

    setState(() {
      _isSalesLoading = true;
      _salesError = null;
    });

    try {
      final results = await Future.wait([
        _businessService.getSales(_storeId!, granularity: 'day'),
        _businessService.getPatterns(_storeId!),
      ]);

      final patternsDebug = results[1];

      debugPrint('===== PATTERNS DEBUG =====');
      debugPrint('PATTERNS KEYS: ${patternsDebug.keys.toList()}');

      final weekdayHourlyDebug = patternsDebug['weekday_hourly'];

      debugPrint('WEEKDAY HOURLY TYPE: ${weekdayHourlyDebug.runtimeType}');
      debugPrint('WEEKDAY HOURLY DATA: $weekdayHourlyDebug');

      if (weekdayHourlyDebug is Map) {
        final hoursDebug = weekdayHourlyDebug['hours'];
        debugPrint('HOURS TYPE: ${hoursDebug.runtimeType}');
        debugPrint(
          'HOURS COUNT: ${hoursDebug is List ? hoursDebug.length : "NOT LIST"}',
        );
        debugPrint('HOURS DATA: $hoursDebug');
      }

      debugPrint('===== END PATTERNS DEBUG =====');

      if (!mounted) return;

      setState(() {
        _salesData = results[0];
        _dailySalesData = results[0];
        _patternsData = results[1];
        _hoveredWeekIndex = null;
        _isSalesLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _salesError = error.toString();
        _isSalesLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _businessService = BusinessDataService(token: widget.token);
    _loadBusinessData();
  }

  Future<void> _loadInventoryData(int storeId) async {
    if (!mounted) return;

    setState(() {
      _isInventoryLoading = true;
      _inventoryError = null;
    });

    try {
      final results = await Future.wait([
        _businessService.getInventory(storeId),
        _businessService.getReorderRecommendation(storeId),
      ]);

      if (!mounted) return;

      setState(() {
        _inventoryData = results[0];
        _reorderData = results[1];
        _isInventoryLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _inventoryError = error.toString();
        _isInventoryLoading = false;
      });
    }
  }

  Future<void> _loadSetRecommendationData(int storeId) async {
    if (!mounted) return;

    setState(() {
      _isSetRecommendationLoading = true;
      _setRecommendationError = null;
    });

    try {
      final result = await _businessService.getSetMenuRecommendation(storeId);

      if (!mounted) return;

      setState(() {
        _setRecommendationData = result;
        _isSetRecommendationLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _setRecommendationError = error.toString();
        _isSetRecommendationLoading = false;
      });
    }
  }

  Future<void> _loadBusinessData() async {
    try {
      final stores = await _businessService.getStores();

      if (stores.isEmpty) {
        throw Exception('???? ??? ??? ??? ????.');
      }

      final store = stores.first;
      final storeId = int.parse(store['id'].toString());
      final homeData = await _businessService.getHome(storeId);

      if (!mounted) return;

      setState(() {
        _storeId = storeId;
        _storeName = store['name']?.toString();
        _homeData = homeData;
        _isBusinessLoading = false;
        _businessError = null;
      });

      _loadInventoryData(storeId);
      _loadSetRecommendationData(storeId);
      () async {
        try {
          final raw = await _businessService.get('/sales/daily-report/?store_id=$storeId');
          if (!mounted) return;
          if (raw is Map) {
            setState(() {
              _dailyWeatherReportData = Map<String, dynamic>.from(raw);
            });
          }
        } catch (_) {}
      }();
      () async {
        try {
          final rawMenus = await _businessService.getMenuSalesAnalysis(storeId);
          if (!mounted) return;
          setState(() {
            _menuSalesAnalysisData = rawMenus;
          });
        } catch (_) {}
      }();
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isBusinessLoading = false;
        _businessError = error.toString();
      });
    }
  }

  Future<void> _loadSavedForecast() async {
    if (_storeId == null) return;

    setState(() {
      _isForecastLoading = true;
      _forecastError = null;
    });

    try {
      final result = await _businessService.getSavedForecast(_storeId!);

      debugPrint('===== FORECAST DEBUG =====');
      debugPrint('result keys: ${result.keys.toList()}');
      debugPrint('forecast as_of: ${result['as_of']}');
      debugPrint('forecast_run_id: ${result['forecast_run_id']}');
      debugPrint('forecast target_dates: ${result['target_dates']}');

      final values = result['values'];
      if (values is List) {
        debugPrint('forecast values count: ${values.length}');
        for (final item in values.take(10)) {
          debugPrint('forecast item: $item');
        }
      } else {
        debugPrint('forecast values is not a List: ${values.runtimeType}');
      }

      if (!mounted) return;

      setState(() {
        _forecastData = result;
        _isForecastLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _forecastError = error.toString();
        _isForecastLoading = false;
      });
    }
  }

  Future<void> _loadSalesComparison() async {
    if (_storeId == null) return;

    setState(() {
      _isSalesComparisonLoading = true;
      _salesComparisonError = null;
    });

    try {
      final result = await _businessService.getSalesComparison(_storeId!);

      if (!mounted) return;

      setState(() {
        _salesComparisonData = result;
        _isSalesComparisonLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _salesComparisonError = error.toString();
        _isSalesComparisonLoading = false;
      });
    }
  }

  Future<void> _loadMenuSalesAnalysis() async {
    if (_storeId == null) return;

    setState(() {
      _isMenuSalesAnalysisLoading = true;
      _menuSalesAnalysisError = null;
    });

    try {
      final result = await _businessService.getMenuSalesAnalysis(_storeId!);

      if (!mounted) return;

      setState(() {
        _menuSalesAnalysisData = result;
        _isMenuSalesAnalysisLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _menuSalesAnalysisError = error.toString();
        _isMenuSalesAnalysisLoading = false;
      });
    }
  }

  Future<void> _loadReviewAnalysis() async {
    if (_storeId == null) return;

    setState(() {
      _isReviewLoading = true;
      _reviewError = null;
    });

    try {
      final result = await _businessService.getReviewAnalysis(_storeId!);
      if (!mounted) return;

      setState(() {
        _reviewData = result;
        _isReviewLoading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _reviewError = error.toString();
        _isReviewLoading = false;
      });
    }
  }

  void _changeTab(int destination) {
    setState(() {
      tab = destination;
    });

    if (destination == 1 && _storeId != null) {
      if (_salesData == null && !_isSalesLoading) {
        _loadSalesData();
      }
      if (!_isForecastLoading) {
        _loadSavedForecast();
      }
      if (_salesComparisonData == null && !_isSalesComparisonLoading) {
        _loadSalesComparison();
      }

      if (_menuSalesAnalysisData == null && !_isMenuSalesAnalysisLoading) {
        _loadMenuSalesAnalysis();
      }
    }
    if (destination == 2 &&
        _storeId != null &&
        _reviewData == null &&
        !_isReviewLoading) {
      _loadReviewAnalysis();
    }
  }

  // 챗봇 아이콘 위치 초기값 (오른쪽, 아래쪽 기준)
  Offset chatbotOffset = const Offset(20, 80);

  final labels = ['홈', '매출 분석', 'AI 분석', '재고 및 발주', '마이'];
  final icons = [
    Icons.home_rounded,
    Icons.bar_chart_rounded,
    Icons.auto_awesome_rounded,
    Icons.inventory_2_rounded,
    Icons.person_outline_rounded,
  ];

  void openChatbot() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x990B1728),
      builder: (context) => ChatbotSheet(
        onNavigate: (destination) => _changeTab(destination),
        storeId: _storeId,
        token: widget.token,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              children: [
                // 기본 앱 화면 레이아웃
                Column(
                  children: [
                    const SizedBox(height: 15),
                    header(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
                        child: showNotifications
                            ? notificationPage()
                            : (tab == 0 ? home() : otherPage()),
                      ),
                    ),
                    bottomNav(),
                  ],
                ),

                // 드래그 가능한 챗봇 플로팅 버튼
                Positioned(
                  right: chatbotOffset.dx,
                  bottom: chatbotOffset.dy,
                  child: GestureDetector(
                    onPanUpdate: (details) {
                      setState(() {
                        chatbotOffset = Offset(
                          (chatbotOffset.dx - details.delta.dx).clamp(
                            10.0,
                            constraints.maxWidth - 70.0,
                          ),
                          (chatbotOffset.dy - details.delta.dy).clamp(
                            10.0,
                            constraints.maxHeight - 140.0,
                          ),
                        );
                      });
                    },
                    child: FloatingActionButton(
                      onPressed: openChatbot,
                      backgroundColor: blue,
                      foregroundColor: Colors.white,
                      elevation: 5,
                      shape: const CircleBorder(),
                      child: const Icon(
                        Icons.chat_bubble_outline_rounded,
                        size: 25,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget header() => Padding(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
    child: Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(
            'assets/icon.png',
            width: 50,
            height: 50,
            fit: BoxFit.cover,
          ),
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '카페온',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              Text(
                'AI 카페 운영 매니저',
                style: TextStyle(fontSize: 12, color: muted),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {
            setState(() {
              showNotifications = true;
            });
          },
          icon: const Icon(Icons.notifications_none_rounded, color: ink),
          style: IconButton.styleFrom(backgroundColor: Colors.white),
        ),
        const SizedBox(width: 6),
        const CircleAvatar(
          backgroundColor: Color(0xFFE3EEFF),
          child: Icon(Icons.person_rounded, color: blue),
        ),
      ],
    ),
  );

  String _formatWon(dynamic value) {
    if (value == null) return '데이터 없음';
    final number = num.tryParse(value.toString());
    if (number == null) return '데이터 없음';
    return '${number.toStringAsFixed(0).replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (match) => '${match[1]},')}원';
  }

  String _formatPercent(dynamic value) {
    if (value == null) return '비교 데이터 없음';
    final number = num.tryParse(value.toString());
    if (number == null) return '비교 데이터 없음';
    final sign = number > 0 ? '+' : '';
    return '$sign${number.toStringAsFixed(1)}%';
  }

  Widget home() {
    final data = _homeData;
    final daily = data?['daily_insights'] is Map
        ? Map<String, dynamic>.from(data!['daily_insights'])
        : <String, dynamic>{};
    final metrics = daily['metrics'] is Map
        ? Map<String, dynamic>.from(daily['metrics'])
        : <String, dynamic>{};

    final reviewRating = metrics['review_average_rating'];
    final reviewCount = metrics['review_count'];
    final forecast = data?['today_predicted_sales'];
    final change = data?['sales_change_percent'];

    final salesChangeForCondition = metrics['sales_change_percent'] is num
        ? (metrics['sales_change_percent'] as num).toDouble()
        : null;
    final reviewForCondition = reviewRating is num
        ? (reviewRating as num).toDouble()
        : null;
    final hasDailySales =
        metrics['sales'] != null && daily['status'] != 'INSUFFICIENT_DATA';

    final conditionBad =
        hasDailySales &&
        (salesChangeForCondition != null && salesChangeForCondition <= -10 ||
            reviewForCondition != null && reviewForCondition <= 2.5);
    final conditionCaution =
        hasDailySales &&
        !conditionBad &&
        (salesChangeForCondition == null ||
            salesChangeForCondition < 0 ||
            reviewForCondition != null && reviewForCondition < 3.5);

    final conditionColor = !hasDailySales
        ? const Color(0xFF718096)
        : conditionBad
        ? const Color(0xFFD94343)
        : conditionCaution
        ? const Color(0xFFE98A22)
        : const Color(0xFF287FF0);

    final conditionTitle = !hasDailySales
        ? '오늘의 가게 컨디션은 진단 불가예요.'
        : conditionBad
        ? '오늘의 가게 컨디션은 나쁨이에요.'
        : conditionCaution
        ? '오늘의 가게 컨디션은 주의예요.'
        : '오늘의 가게 컨디션은 좋음이에요!';

    final conditionDescription = !hasDailySales
        ? '운영 데이터를 더 모으면 진단할 수 있어요.'
        : conditionBad
        ? '매출과 리뷰 등 주요 운영 지표를 점검해 보세요.'
        : conditionCaution
        ? '일부 운영 지표를 확인해 보세요.'
        : '매출과 리뷰 흐름이 양호해요.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '안녕하세요, 사장님',
          style: const TextStyle(
            fontSize: 23,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          _storeName ?? '매장 운영 현황을 확인해 보세요',
          style: const TextStyle(fontSize: 13, color: muted),
        ),
        const SizedBox(height: 12),
        Builder(
          builder: (context) {
            final report = _dailyWeatherReportData;
            final w = report?['weather'] is Map
                ? Map<String, dynamic>.from(report!['weather'])
                : <String, dynamic>{};
            final cond = (w['condition'] ?? '맑음').toString().trim();
            final loc = (w['location_name'] ?? '서울').toString().trim();
            final popRaw = w['precipitation_probability'];
            final popText = popRaw == null ? '10%' : '${popRaw.toString().replaceAll('%', '')}%';
            final tMax = w['temperature_max'];
            final tMin = w['temperature_min'];
            final tempNum = tMax is num
                ? tMax.round()
                : (tMin is num ? tMin.round() : 12);
            final isRainy = cond.contains('비') || cond.contains('소나기') || cond.contains('눈');
            final guideText = isRainy
                ? '비·눈 예보가 있어요. 따뜻한 음료와 우산·매장 동선 정리를 미리 준비해 보세요.'
                : (cond.contains('맑')
                    ? '맑은 날씨예요. 시원한 음료와 창가·홀 좌석 컨디션을 미리 챙겨두세요.'
                    : '오늘 날씨 흐름에 맞춰 인기 음료와 디저트 준비량을 점검해 보세요.');

            return Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(
                            isRainy ? Icons.umbrella_rounded : Icons.wb_sunny_rounded,
                            color: isRainy ? blue : const Color(0xFFF59E0B),
                            size: 26,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '$tempNum°',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cond.isEmpty ? '맑음' : cond,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: ink,
                                ),
                              ),
                              Text(
                                '$loc · 오늘 날씨',
                                style: const TextStyle(fontSize: 11, color: muted),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text(
                            '강수확률',
                            style: TextStyle(fontSize: 11, color: muted),
                          ),
                          Text(
                            popText,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: ink,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Divider(height: 1, color: line),
                  const SizedBox(height: 7),
                  Text(
                    guideText,
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 14),

        if (_isBusinessLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(30),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_businessError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '매장 데이터를 불러오지 못했습니다.',
                  style: TextStyle(fontWeight: FontWeight.w700, color: ink),
                ),
                const SizedBox(height: 8),
                Text(
                  _businessError!,
                  style: const TextStyle(fontSize: 12, color: muted),
                ),
                const SizedBox(height: 10),
                TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _isBusinessLoading = true;
                      _businessError = null;
                    });
                    _loadBusinessData();
                  },
                  icon: const Icon(Icons.refresh),
                  label: const Text('다시 불러오기'),
                ),
              ],
            ),
          )
        else ...[
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  conditionColor,
                  Color.lerp(conditionColor, Colors.black, 0.12)!,
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: conditionColor.withValues(alpha: 0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(30),
                      ),
                      child: const Text(
                        'AI DAILY REPORT',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 22,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text(
                  '오늘의 가게 컨디션은',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  conditionTitle.replaceFirst('오늘의 가게 컨디션은 ', ''),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  conditionDescription,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: _storeId == null
                        ? null
                        : () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ReportScreen(
                                  storeId: _storeId!,
                                  businessService: _businessService,
                                ),
                              ),
                            );
                          },
                    icon: const Icon(
                      Icons.arrow_forward,
                      color: Colors.white,
                      size: 18,
                    ),
                    label: const Text(
                      '리포트 확인',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: TextButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.22),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 17,
                        vertical: 10,
                      ),
                      shape: const StadiumBorder(),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Builder(
            builder: (context) {
              bool isDessertMenu(Map<String, dynamic> item) {
                final cat = (item['category'] ?? item['menu_category'] ?? '').toString().toLowerCase();
                final name = (item['menu_name'] ?? item['name'] ?? item['title'] ?? '').toString().toLowerCase();
                const keywords = [
                  'dessert', 'cake', 'bread', 'cookie', 'croissant', 'macaron', 'tart', 'waffle', 'scone', 'pie', 'muffin', 'brownie', 'tiramisu', 'cheesecake', 'gelato', 'ice cream',
                  '디저트', '케이크', '빵', '쿠키', '크로와상', '크루아상', '마카롱', '타르트', '와플', '스콘', '파이', '머핀', '브라우니', '티라미수', '치즈케이크', '아이스크림', '베이커리', '샌드위치', '토스트', '휘낭시에', '까눌레',
                ];
                return keywords.any((k) => cat.contains(k) || name.contains(k));
              }

              num? extractQty(Map<String, dynamic> item) {
                for (final k in [
                  'expected_quantity',
                  'predicted_quantity',
                  'quantity',
                  'total_quantity',
                  'sales_count',
                  'count',
                ]) {
                  final v = item[k];
                  if (v is num) return v;
                  if (v != null) {
                    final parsed = num.tryParse(v.toString());
                    if (parsed != null) return parsed;
                  }
                }
                return null;
              }

              String formatMenuTitle(Map<String, dynamic> item, String fallback) {
                final name = (item['menu_name'] ?? item['name'] ?? item['title'] ?? '').toString().trim();
                if (name.isEmpty) return fallback;
                final qty = extractQty(item);
                if (qty != null && qty > 0) {
                  final qtyStr = qty % 1 == 0 ? qty.toInt().toString() : qty.toStringAsFixed(1);
                  return '$name ($qtyStr개)';
                }
                return name;
              }

              final categoryByName = <String, String>{};
              final analysisList = <Map<String, dynamic>>[];

              final rawAnalysisMenus = _menuSalesAnalysisData?['menus'];
              if (rawAnalysisMenus is List) {
                for (final m in rawAnalysisMenus) {
                  if (m is Map) {
                    final item = Map<String, dynamic>.from(m);
                    analysisList.add(item);
                    final mName = (item['menu_name'] ?? item['name'] ?? '').toString().trim().toLowerCase();
                    final mCat = (item['category'] ?? item['menu_category'] ?? '').toString().trim();
                    if (mName.isNotEmpty && mCat.isNotEmpty) {
                      categoryByName[mName] = mCat;
                    }
                  }
                }
              }

              final recommendedList = <Map<String, dynamic>>[];
              for (final src in [
                _dailyWeatherReportData?['recommended_menus'],
                data?['recommended_menus'],
                data?['top_menus'],
                daily['recommended_menus'],
                daily['top_menus'],
              ]) {
                if (src is List) {
                  for (final e in src) {
                    if (e is Map) {
                      final item = Map<String, dynamic>.from(e);
                      final keyName = (item['menu_name'] ?? item['name'] ?? item['title'] ?? '').toString().trim().toLowerCase();
                      if ((item['category'] == null || item['category'].toString().trim().isEmpty) &&
                          categoryByName.containsKey(keyName)) {
                        item['category'] = categoryByName[keyName];
                      }
                      recommendedList.add(item);
                    } else if (e != null && e.toString().trim().isNotEmpty) {
                      final rawStr = e.toString().trim();
                      final item = <String, dynamic>{'menu_name': rawStr};
                      final catMatch = categoryByName[rawStr.toLowerCase()];
                      if (catMatch != null) item['category'] = catMatch;
                      recommendedList.add(item);
                    }
                  }
                }
              }

              final candidates = <Map<String, dynamic>>[
                ...recommendedList,
                ...analysisList,
              ];

              Map<String, dynamic>? pickedDrink;
              Map<String, dynamic>? pickedDessert;
              for (final item in candidates) {
                if (isDessertMenu(item)) {
                  pickedDessert ??= item;
                } else {
                  pickedDrink ??= item;
                }
                if (pickedDrink != null && pickedDessert != null) break;
              }

              final weatherCondText = [
                _dailyWeatherReportData?['condition'],
                _dailyWeatherReportData?['weather_condition'],
                _dailyWeatherReportData?['sky'],
                data?['condition'],
                data?['weather_condition'],
                daily['condition'],
                daily['weather_condition'],
              ].map((v) => (v ?? '').toString().toLowerCase()).join(' ');
              final localIsRainy = weatherCondText.contains('비') ||
                  weatherCondText.contains('눈') ||
                  weatherCondText.contains('rain') ||
                  weatherCondText.contains('snow');

              final drinkLabel = pickedDrink != null
                  ? formatMenuTitle(pickedDrink, localIsRainy ? '따뜻한 카페라떼' : '아이스 아메리카노')
                  : (localIsRainy ? '따뜻한 카페라떼' : '아이스 아메리카노');
              final dessertLabel = pickedDessert != null
                  ? formatMenuTitle(pickedDessert, '바스크 치즈케이크')
                  : '바스크 치즈케이크';

              return Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '오늘 잘 팔릴 메뉴',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: ink),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      '음료 · 디저트 분류별 추천',
                      style: TextStyle(fontSize: 11, color: muted),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFEAF2FF),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.local_cafe_rounded, color: blue, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '음료',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: blue),
                              ),
                              Text(
                                drinkLabel,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ink),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '음료 추천',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: blue),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    const Divider(height: 1, color: line),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF3E4),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(Icons.bakery_dining_rounded, color: Color(0xFFB46C08), size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                '디저트',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFB46C08)),
                              ),
                              Text(
                                dessertLabel,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: ink),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFB46C08).withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text(
                            '디저트 추천',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Color(0xFFB46C08)),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          section('매출 현황', '상세 보기', () => _changeTab(1)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: metric(
                  '전일 매출',
                  _formatWon(data?['yesterday_sales']),
                  '실제 매출 데이터',
                  Icons.payments_rounded,
                  green,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: metric(
                  '오늘 예상 매출',
                  _formatWon(forecast),
                  forecast == null ? '저장된 예측 없음' : '저장된 예측 결과',
                  Icons.trending_up_rounded,
                  blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: metric(
                  '전일 매출 증감률',
                  _formatPercent(change),
                  '전전일 대비',
                  Icons.show_chart_rounded,
                  const Color(0xFFB46C08),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: metric(
                  '리뷰 평균 평점',
                  reviewRating == null ? '데이터 없음' : '${reviewRating}점',
                  '${reviewCount ?? 0}개 · 테스트 리뷰 기준',
                  Icons.star_rounded,
                  blue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          section('운영 인사이트', null, null),
          const SizedBox(height: 10),
          _insightList('잘된 점', daily['strengths'], green),
          _insightList('주의할 점', daily['cautions'], const Color(0xFFB46C08)),
          _insightList('운영 제안', daily['recommendations'], blue),
        ],
      ],
    );
  }

  Widget _insightList(String title, dynamic items, Color color) {
    final values = items is List
        ? items.map((item) => item.toString()).toList()
        : <String>[];

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w800,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 8),
          if (values.isEmpty)
            const Text(
              '해당 데이터가 없습니다.',
              style: TextStyle(color: muted, fontSize: 12),
            )
          else
            ...values.map(
              (value) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  '• $value',
                  style: const TextStyle(color: ink, fontSize: 12, height: 1.5),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget metric(
    String title,
    String value,
    String caption,
    IconData icon,
    Color color,
  ) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontSize: 11, color: muted),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 13),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          caption,
          style: TextStyle(
            fontSize: 10,
            color: caption.startsWith('+') ? green : muted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    ),
  );

  Widget section(String title, String? action, VoidCallback? onTap) => Row(
    children: [
      Expanded(
        child: Text(
          title,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
      ),
      if (action != null)
        TextButton(
          onPressed: onTap,
          style: TextButton.styleFrom(
            foregroundColor: blue,
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
          child: Text(
            action,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
          ),
        ),
    ],
  );

  Widget insight(
    IconData icon,
    Color color,
    Color background,
    String title,
    String body,
    String tag,
  ) => Container(
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: line),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 21),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tag,
                style: TextStyle(
                  color: color,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: ink,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                body,
                style: const TextStyle(fontSize: 11, color: muted, height: 1.5),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget averageBarChart({
    required String title,
    required String subtitle,
    required List<Map<String, dynamic>> items,
    required String labelKey,
    required String valueKey,
    required Color barColor,
    required bool horizontalScroll,
    int labelInterval = 1,
  }) {
    final values = items.map((item) {
      final raw = item[valueKey];
      return raw is num ? raw.toDouble() : 0.0;
    }).toList();

    final maxValue = values.isEmpty
        ? 0.0
        : values.reduce((a, b) => a > b ? a : b);

    final bestIndex = values.isEmpty ? -1 : values.indexOf(maxValue);

    debugPrint('===== AVERAGE BAR CHART DEBUG =====');
    debugPrint('TITLE: $title');
    debugPrint('ITEM COUNT: ${items.length}');
    debugPrint('VALUES: $values');
    debugPrint('MAX VALUE: $maxValue');
    debugPrint('HORIZONTAL SCROLL: $horizontalScroll');
    debugPrint('BEST INDEX: $bestIndex');
    debugPrint('===== END CHART DEBUG =====');

    String compactWon(double value) {
      if (value == 0) return '0원';
      if (value >= 10000) {
        return '${(value / 10000).toStringAsFixed(1)}만';
      }
      if (value >= 1000) {
        return '${(value / 1000).toStringAsFixed(0)}천';
      }
      return '${value.toStringAsFixed(0)}원';
    }

    final bars = Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(items.length, (index) {
        final value = values[index];
        final isBest = index == bestIndex && maxValue > 0;
        final ratio = maxValue > 0 ? value / maxValue : 0.0;
        final label = items[index][labelKey]?.toString() ?? '';

        return SizedBox(
          width: horizontalScroll ? 48 : null,
          height: horizontalScroll ? 155 : null,
          child: horizontalScroll
              ? Tooltip(
                  message: '$label\n평균 매출: ${value.toStringAsFixed(0)}원',
                  waitDuration: const Duration(milliseconds: 300),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      SizedBox(
                        height: 18,
                        child: Text(
                          value > 0 ? compactWon(value) : '',
                          style: TextStyle(
                            fontSize: 9,
                            color: isBest ? barColor : muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),
                      Container(
                        width: 22,
                        height: 105 * ratio < 4 && value > 0 ? 4 : 105 * ratio,
                        decoration: BoxDecoration(
                          color: isBest
                              ? barColor
                              : barColor.withValues(alpha: 0.28),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(5),
                          ),
                        ),
                      ),
                      const SizedBox(height: 7),
                      SizedBox(
                        height: 15,
                        child: Text(
                          index % labelInterval == 0 ? label : '',
                          style: const TextStyle(fontSize: 9, color: muted),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    SizedBox(
                      height: 18,
                      child: FittedBox(
                        child: Text(
                          value > 0 ? compactWon(value) : '',
                          style: TextStyle(
                            fontSize: 9,
                            color: isBest ? barColor : muted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      width: 24,
                      height: 105 * ratio < 4 && value > 0 ? 4 : 105 * ratio,
                      decoration: BoxDecoration(
                        color: isBest
                            ? barColor
                            : barColor.withValues(alpha: 0.28),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(5),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: 10,
                        color: isBest ? barColor : muted,
                        fontWeight: isBest ? FontWeight.w800 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
        );
      }),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(subtitle, style: const TextStyle(fontSize: 10, color: muted)),
          const SizedBox(height: 18),
          if (items.isEmpty)
            const SizedBox(
              height: 130,
              child: Center(
                child: Text(
                  '분석할 매출 데이터가 없습니다.',
                  style: TextStyle(fontSize: 12, color: muted),
                ),
              ),
            )
          else
            SizedBox(
              height: 155,
              child: horizontalScroll
                  ? SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: bars,
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: List.generate(items.length, (index) {
                        return Expanded(
                          child: SizedBox(
                            height: 155,
                            child: bars.children[index],
                          ),
                        );
                      }),
                    ),
            ),
        ],
      ),
    );
  }

  Widget chart() {
    return weeklyComparisonChart();
  }

  Widget weeklyComparisonChart() {
    final today = DateUtils.dateOnly(DateTime.now());
    final monday = today.subtract(
      Duration(days: today.weekday - DateTime.monday),
    );

    final dates = List.generate(
      7,
      (index) => monday.add(Duration(days: index)),
    );

    String dateKey(DateTime date) {
      final year = date.year.toString().padLeft(4, '0');
      final month = date.month.toString().padLeft(2, '0');
      final day = date.day.toString().padLeft(2, '0');
      return '$year-$month-$day';
    }

    final actualMap = <String, double>{};
    final actualOrderMap = <String, int>{};
    final rawDailySeries = _dailySalesData?['series'];

    if (rawDailySeries is List) {
      for (final item in rawDailySeries.whereType<Map>()) {
        final data = Map<String, dynamic>.from(item);
        final rawDate = data['period_start']?.toString();
        final date = rawDate == null ? null : DateTime.tryParse(rawDate);

        if (date != null) {
          final key = dateKey(date);

          actualMap[key] = (data['sales'] as num?)?.toDouble() ?? 0;
          actualOrderMap[key] = (data['order_count'] as num?)?.toInt() ?? 0;
        }
      }
    }

    final forecastMap = <String, double>{};
    final rawForecastValues = _forecastData?['values'];

    if (rawForecastValues is List) {
      for (final item in rawForecastValues.whereType<Map>()) {
        final data = Map<String, dynamic>.from(item);

        if (data['metric'] != 'SALES' || data['granularity'] != 'DAILY') {
          continue;
        }

        final rawDate = data['target_date']?.toString();
        final date = rawDate == null ? null : DateTime.tryParse(rawDate);

        if (date != null && data['predicted_value'] is num) {
          forecastMap[dateKey(date)] = (data['predicted_value'] as num)
              .toDouble();
        }
      }
    }

    final actualValues = dates.map((date) {
      if (!date.isBefore(today)) return null;
      return actualMap[dateKey(date)];
    }).toList();

    final weeklyActualTotal = actualValues.fold<double>(
      0,
      (total, value) => total + (value ?? 0),
    );

    final weeklyActualOrderTotal = dates
        .where((date) => date.isBefore(today))
        .fold<int>(
          0,
          (total, date) => total + (actualOrderMap[dateKey(date)] ?? 0),
        );

    final weeklyAverageTicket = weeklyActualOrderTotal == 0
        ? null
        : (weeklyActualTotal / weeklyActualOrderTotal).round();

    final forecastValues = dates.map((date) {
      return forecastMap[dateKey(date)];
    }).toList();

    final labels = ['월', '화', '수', '목', '금', '토', '일'];

    final hoveredIndex = _hoveredWeekIndex;
    final hoveredDate = hoveredIndex == null ? null : dates[hoveredIndex];

    String actualDescription(int index) {
      final date = dates[index];

      if (!date.isBefore(today)) return '집계 전';

      final value = actualValues[index];
      return value == null ? '매출 기록 없음' : _formatWon(value);
    }

    String forecastDescription(int index) {
      final value = forecastValues[index];
      return value == null ? '예측 데이터 없음' : _formatWon(value);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(17, 17, 17, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '이번 주 매출 합계',
            style: TextStyle(color: muted, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            _formatWon(weeklyActualTotal),
            style: const TextStyle(
              color: ink,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _salesSummaryItem(
                  '총 주문 건수',
                  '${weeklyActualOrderTotal}건',
                ),
              ),
              Expanded(
                child: _salesSummaryItem(
                  '평균 객단가',
                  weeklyAverageTicket == null
                      ? '데이터 없음'
                      : _formatWon(weeklyAverageTicket.toDouble()),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _chartLegend(blue, '실제 매출', dashed: false),
              const SizedBox(width: 18),
              _chartLegend(const Color(0xFFF59E0B), '예측 매출', dashed: true),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              return MouseRegion(
                onHover: (event) {
                  final index =
                      ((event.localPosition.dx / constraints.maxWidth) * 7)
                          .floor()
                          .clamp(0, 6);

                  if (_hoveredWeekIndex != index) {
                    setState(() {
                      _hoveredWeekIndex = index;
                    });
                  }
                },
                onExit: (_) {
                  setState(() {
                    _hoveredWeekIndex = null;
                  });
                },
                child: SizedBox(
                  height: 170,
                  width: double.infinity,
                  child: CustomPaint(
                    painter: WeeklySalesPainter(
                      actual: actualValues,
                      forecast: forecastValues,
                      todayIndex: today.difference(monday).inDays,
                      hoveredIndex: hoveredIndex ?? -1,
                    ),
                  ),
                ),
              );
            },
          ),
          Row(
            children: List.generate(7, (index) {
              return Expanded(
                child: Text(
                  '${labels[index]}\n${dates[index].month}/${dates[index].day}',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 10,
                    color: hoveredIndex == index ? blue : muted,
                    fontWeight: hoveredIndex == index
                        ? FontWeight.w800
                        : FontWeight.normal,
                  ),
                ),
              );
            }),
          ),
          if (hoveredDate != null) ...[
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF5F8FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${hoveredDate.month}월 ${hoveredDate.day}일 (${labels[hoveredIndex!]})',
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('실제 매출: ${actualDescription(hoveredIndex)}'),
                  Text('예측 매출: ${forecastDescription(hoveredIndex)}'),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _salesSummaryItem(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 11,
            color: muted,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            color: ink,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _salesComparisonCard() {
    final data = _salesComparisonData;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '매출 비교',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            '기간별 매출 증감액과 증감률',
            style: TextStyle(fontSize: 11, color: muted),
          ),
          const SizedBox(height: 16),

          if (_isSalesComparisonLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(15),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_salesComparisonError != null)
            Text(
              '매출 비교 데이터를 불러오지 못했습니다.',
              style: const TextStyle(fontSize: 12, color: muted),
            )
          else if (data == null)
            const Text(
              '매출 비교 데이터가 없습니다.',
              style: TextStyle(fontSize: 12, color: muted),
            )
          else ...[
            _salesComparisonRow(
              '전일 대비',
              '기준일과 전일 비교',
              data['day_vs_previous_day'],
            ),
            const Divider(height: 22, color: line),
            _salesComparisonRow(
              '전주 대비',
              '최근 7일과 직전 7일 비교',
              data['week_vs_previous_week'],
            ),
            const Divider(height: 22, color: line),
            _salesComparisonRow(
              '전월 대비',
              '이번 달 누적과 전월 동일 기간 비교',
              data['month_to_date_vs_previous_month'],
            ),
          ],
        ],
      ),
    );
  }

  Widget _menuSalesAnalysisCard() {
    final data = _menuSalesAnalysisData;

    if (_isMenuSalesAnalysisLoading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (_menuSalesAnalysisError != null || data == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: line),
        ),
        child: const Text(
          '메뉴별 실제 판매 분석 데이터를 불러오지 못했습니다.',
          style: TextStyle(fontSize: 12, color: muted),
        ),
      );
    }

    final rawMenus = data['menus'];

    if (rawMenus is! List || rawMenus.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(19),
          border: Border.all(color: line),
        ),
        child: const Text(
          '해당 기간의 메뉴 판매 데이터가 없습니다.',
          style: TextStyle(fontSize: 12, color: muted),
        ),
      );
    }

    final menus = rawMenus
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    num quantityOf(Map<String, dynamic> item) {
      return num.tryParse(item['quantity']?.toString() ?? '') ?? 0;
    }

    String formatNumber(dynamic value) {
      final number = num.tryParse(value?.toString() ?? '') ?? 0;
      return number.round().toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+$)'),
        (match) => '${match[1]},',
      );
    }

    final beverages = menus.where((item) {
      final category = item['category']?.toString();
      return category == '커피' || category == '음료';
    }).toList()..sort((a, b) => quantityOf(b).compareTo(quantityOf(a)));

    final desserts =
        menus.where((item) => item['category']?.toString() == '디저트').toList()
          ..sort((a, b) => quantityOf(b).compareTo(quantityOf(a)));

    final topBeverages = beverages.take(3).toList();
    final topDesserts = desserts.take(3).toList();

    final startDate = data['start_date']?.toString() ?? '';
    final endDate = data['end_date']?.toString() ?? '';

    Widget buildRanking(String title, List<Map<String, dynamic>> items) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            const Text(
              '해당 카테고리의 판매 데이터가 없습니다.',
              style: TextStyle(fontSize: 11, color: muted),
            )
          else
            ...items.asMap().entries.map((entry) {
              final index = entry.key;
              final item = entry.value;

              final name = item['menu_name']?.toString() ?? '메뉴';
              final quantity = formatNumber(item['quantity']);
              final revenue = formatNumber(item['revenue']);
              final share =
                  num.tryParse(item['revenue_share']?.toString() ?? '') ?? 0;

              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 25,
                      child: Text(
                        '${index + 1}.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: green,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '판매 $quantity개 · 매출 ${revenue}원',
                            style: const TextStyle(fontSize: 11, color: muted),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${share.toStringAsFixed(1)}%',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: ink,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      );
    }

    final insights = <String>[];

    if (topBeverages.isNotEmpty) {
      final best = topBeverages.first;
      insights.add(
        '음료 부문에서는 ${best['menu_name']}이(가) '
        '${formatNumber(best['quantity'])}개로 가장 많이 판매됐습니다.',
      );
    }

    if (topDesserts.isNotEmpty) {
      final best = topDesserts.first;
      insights.add(
        '디저트 부문에서는 ${best['menu_name']}이(가) '
        '${formatNumber(best['quantity'])}개로 가장 많이 판매됐습니다.',
      );
    }

    if (topBeverages.isNotEmpty && topDesserts.isNotEmpty) {
      final beverageQuantity = quantityOf(topBeverages.first);
      final dessertQuantity = quantityOf(topDesserts.first);

      if (beverageQuantity > dessertQuantity) {
        insights.add(
          '부문별 1위 판매량은 음료가 디저트보다 '
          '${formatNumber(beverageQuantity - dessertQuantity)}개 많습니다.',
        );
      } else if (dessertQuantity > beverageQuantity) {
        insights.add(
          '부문별 1위 판매량은 디저트가 음료보다 '
          '${formatNumber(dessertQuantity - beverageQuantity)}개 많습니다.',
        );
      } else {
        insights.add('음료와 디저트 부문 1위의 판매량이 같습니다.');
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '메뉴별 실제 판매 분석',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$startDate ~ $endDate 기준 · 판매 수량 상위 메뉴',
            style: const TextStyle(fontSize: 11, color: muted),
          ),
          const SizedBox(height: 16),
          buildRanking('음료 TOP 3', topBeverages),
          const SizedBox(height: 8),
          const Divider(color: line),
          const SizedBox(height: 8),
          buildRanking('디저트 TOP 3', topDesserts),
          const SizedBox(height: 8),
          const Divider(color: line),
          const SizedBox(height: 12),
          const Text(
            '운영 인사이트',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 10),
          if (insights.isEmpty)
            const Text(
              '분석할 판매 데이터가 부족합니다.',
              style: TextStyle(fontSize: 11, color: muted),
            )
          else
            ...insights.asMap().entries.map(
              (entry) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 20,
                      child: Text(
                        '${entry.key + 1}.',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: green,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        entry.value,
                        style: const TextStyle(
                          fontSize: 11,
                          color: muted,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _salesComparisonRow(String title, String subtitle, dynamic rawData) {
    if (rawData is! Map) {
      return Text('$title: 비교 데이터 없음');
    }

    final item = Map<String, dynamic>.from(rawData);
    final salesRaw = item['sales'];

    if (salesRaw is! Map) {
      return Text('$title: 비교 데이터 없음');
    }

    final sales = Map<String, dynamic>.from(salesRaw);
    final note = item['note']?.toString();

    if (note != null && note.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(note, style: const TextStyle(fontSize: 11, color: muted)),
        ],
      );
    }

    final change = num.tryParse(sales['change']?.toString() ?? '');

    final changePct = num.tryParse(sales['change_pct']?.toString() ?? '');

    if (change == null) {
      return Text('$title: 비교 데이터 없음');
    }

    final color = change > 0
        ? green
        : change < 0
        ? Colors.red
        : muted;

    final sign = change > 0
        ? '+'
        : change < 0
        ? '-'
        : '';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(fontSize: 10, color: muted),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '$sign${_formatWon(change.abs())}',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  changePct == null ? '증감률 계산 불가' : _formatPercent(changePct),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: changePct == null ? muted : color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _chartLegend(Color color, String label, {required bool dashed}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CustomPaint(
          size: const Size(24, 10),
          painter: LegendLinePainter(color: color, dashed: dashed),
        ),
        const SizedBox(width: 6),
        Text(label, style: const TextStyle(fontSize: 11, color: muted)),
      ],
    );
  }

  Widget otherPage() {
    if (tab == 1) return salesPage();
    if (tab == 2) return aiAnalysisPage();
    if (tab == 3) return inventoryPage();
    return myPage();
  }

  Widget notificationPage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          IconButton(
            onPressed: () {
              setState(() {
                showNotifications = false;
              });
            },
            icon: const Icon(Icons.chevron_left_rounded, size: 27),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              '알림',
              style: TextStyle(
                fontSize: 25,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                notificationsRead = true;
              });
            },
            child: const Text(
              '모두 읽음',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: blue,
              ),
            ),
          ),
        ],
      ),
      const SizedBox(height: 25),
      const Text(
        '오늘',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: muted,
        ),
      ),
      const SizedBox(height: 8),

      notificationItem(
        icon: Icons.warning_amber_rounded,
        iconColor: const Color(0xFFE58A00),
        iconBg: const Color(0xFFFFF5E5),
        title: '매출 이상 징후를 확인해 주세요',
        description: '목요일 오후 매출이 최근 평균보다 18% 낮아요.',
        time: '10분 전',
        index: 0,
      ),
      notificationItem(
        icon: Icons.inventory_2_outlined,
        iconColor: const Color(0xFFFF5B66),
        iconBg: const Color(0xFFFFF0F1),
        title: '우유 재고가 곧 부족해요',
        description: '현재 판매 속도라면 내일 오후 소진될 수 있어요.',
        time: '1시간 전',
        index: 1,
      ),
      notificationItem(
        icon: Icons.description_outlined,
        iconColor: const Color(0xFF438EFF),
        iconBg: const Color(0xFFEDF5FF),
        title: '주간 AI 보고서가 완성됐어요',
        description: '이번 주 우선 실행 항목 3개를 확인해 보세요.',
        time: '어제',
        index: 2,
      ),
      notificationItem(
        icon: Icons.storefront_outlined,
        iconColor: const Color(0xFF438EFF),
        iconBg: const Color(0xFFEDF5FF),
        title: '새로운 세트 조합을 찾았어요',
        description: '함께 주문되는 메뉴를 분석해 세트 구성을 제안했어요.',
        time: '어제',
        index: 3,
      ),
    ],
  );

  Widget notificationItem({
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String title,
    required String description,
    required String time,
    required int index,
  }) {
    return InkWell(
      onTap: () {
        setState(() {
          readNotifications.add(index);
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: Color(0xFFE5E9F0))),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, size: 17, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    description,
                    style: const TextStyle(
                      fontSize: 10,
                      color: muted,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Text(
                    time,
                    style: const TextStyle(
                      fontSize: 9,
                      color: Color(0xFF9AA5B5),
                    ),
                  ),
                ],
              ),
            ),
            if (!notificationsRead && !readNotifications.contains(index))
              Container(
                margin: const EdgeInsets.only(top: 4, left: 8),
                width: 5,
                height: 5,
                decoration: const BoxDecoration(
                  color: Color(0xFF438EFF),
                  shape: BoxShape.circle,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget savedForecastCard() {
    final rawValues = _forecastData?['values'];
    final values = rawValues is List
        ? rawValues
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .where(
                (item) =>
                    item['metric'] == 'SALES' && item['granularity'] == 'day',
              )
              .toList()
        : <Map<String, dynamic>>[];

    values.sort(
      (a, b) => (a['target_date']?.toString() ?? '').compareTo(
        b['target_date']?.toString() ?? '',
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '저장된 7일 매출 예측',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 5),
          const Text(
            '마지막으로 성공적으로 저장된 예측 결과',
            style: TextStyle(fontSize: 11, color: muted),
          ),
          const SizedBox(height: 14),
          if (_isForecastLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            )
          else if (_forecastError != null)
            Text(
              '예측 데이터를 불러오지 못했어요: $_forecastError',
              style: const TextStyle(fontSize: 12, color: muted),
            )
          else if (values.isEmpty)
            const Text(
              '저장된 일별 매출 예측 데이터가 없습니다.',
              style: TextStyle(fontSize: 12, color: muted),
            )
          else
            ...values.map((item) {
              final date = DateTime.tryParse(
                item['target_date']?.toString() ?? '',
              );
              final dateLabel = date == null
                  ? item['target_date']?.toString() ?? '-'
                  : '${date.month}월 ${date.day}일';

              final predicted = item['predicted_value'];
              final lower = item['lower_bound'];
              final upper = item['upper_bound'];
              final hasBounds = lower is num && upper is num;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    SizedBox(
                      width: 75,
                      child: Text(
                        dateLabel,
                        style: const TextStyle(
                          fontSize: 12,
                          color: muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        _formatWon(predicted),
                        style: const TextStyle(
                          fontSize: 13,
                          color: ink,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (hasBounds)
                      Text(
                        '${_formatWon(lower)} ~ ${_formatWon(upper)}',
                        style: const TextStyle(fontSize: 10, color: muted),
                      ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget salesPage() {
    final patterns = _patternsData ?? <String, dynamic>{};

    final weekdayItems = patterns['weekday'] is List
        ? (patterns['weekday'] as List)
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .where((item) => item['avg_daily_sales'] is num)
              .toList()
        : <Map<String, dynamic>>[];

    final weekdayHourly = patterns['weekday_hourly'] is Map
        ? Map<String, dynamic>.from(patterns['weekday_hourly'])
        : <String, dynamic>{};

    final weekdayHourlyDays = (weekdayHourly['days'] as num?)?.toInt() ?? 0;

    final hourlyItems = weekdayHourly['hours'] is List
        ? (weekdayHourly['hours'] as List)
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .map(
                (item) => {
                  'hour': item['hour'],
                  'label': '${item['hour']}시',
                  'avg_sales': item['avg_sales'],
                },
              )
              .where(
                (item) =>
                    item['avg_sales'] is num && (item['avg_sales'] as num) > 0,
              )
              .toList()
        : <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '매출 분석',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          '매장 실적과 변화를 한눈에',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 18),

        if (_isSalesLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_salesError != null)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '매출 데이터를 불러오지 못했어요.',
                  style: TextStyle(fontWeight: FontWeight.w700, color: ink),
                ),
                const SizedBox(height: 8),
                Text(
                  _salesError!,
                  style: const TextStyle(fontSize: 11, color: muted),
                ),
                const SizedBox(height: 10),
                TextButton(
                  onPressed: _loadSalesData,
                  child: const Text('다시 시도'),
                ),
              ],
            ),
          )
        else if (_salesData == null)
          const Center(child: Text('매출 데이터를 불러오는 중입니다.'))
        else ...[
          chart(),

          const SizedBox(height: 14),

          _salesComparisonCard(),

          const SizedBox(height: 14),

          _menuSalesAnalysisCard(),

          const SizedBox(height: 22),

          section('매출 패턴 분석', null, null),
          const SizedBox(height: 10),

          averageBarChart(
            title: '\uC694\uC77C\uBCC4 \uD3C9\uADE0 \uB9E4\uCD9C',
            subtitle: '\uCD5C\uADFC 30\uC77C \u00B7 \uC694\uC77C\uBCC4 \uD558\uB8E8 \uD3C9\uADE0 \uB9E4\uCD9C',
            items: weekdayItems,
            labelKey: 'weekday_name',
            valueKey: 'avg_daily_sales',
            barColor: green,
            horizontalScroll: false,
          ),

          const SizedBox(height: 12),

          averageBarChart(
            title: '\uC624\uB298\uACFC \uAC19\uC740 \uC694\uC77C\uC758 \uC2DC\uAC04\uB300\uBCC4 \uD3C9\uADE0 \uB9E4\uCD9C',
            subtitle:
                '\uCD5C\uADFC 30\uC77C \uC911 \uAC19\uC740 \uC694\uC77C $weekdayHourlyDays\uC77C \uAE30\uC900',
            items: hourlyItems,
            labelKey: 'label',
            valueKey: 'avg_sales',
            barColor: blue,
            horizontalScroll: true,
            labelInterval: 3,
          ),
        ],
      ],
    );
  }

  Widget aiAnalysisPage() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 16),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF4F7FB),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              _aiAnalysisTabButton('AI 리뷰 분석', 0),
              _aiAnalysisTabButton('세트메뉴 추천', 1),
            ],
          ),
        ),
        if (_aiAnalysisSection == 0)
          aiReviewAnalysisContent()
        else
          setRecommendationPage(),
      ],
    );
  }

  Widget _aiAnalysisTabButton(String label, int index) {
    final selected = _aiAnalysisSection == index;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _aiAnalysisSection = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 6),
          decoration: BoxDecoration(
            color: selected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: selected ? blue : muted,
            ),
          ),
        ),
      ),
    );
  }

  Widget aiReviewAnalysisContent() {
    final rawMenus = _reviewData?['menus'];
    final menus = rawMenus is List
        ? rawMenus
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];

    final rawCategories = _reviewData?['negative_categories'];
    final categories = rawCategories is List
        ? rawCategories
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];
    final totalReviews = menus.fold<int>(
      0,
      (sum, item) => sum + ((item['review_count'] as num?)?.toInt() ?? 0),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'AI 운영 진단',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          '실제 분석 데이터에서 매장 운영의 점검 항목을 찾아요',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 18),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '리뷰 분석 현황',
                style: TextStyle(fontSize: 12, color: muted),
              ),
              const SizedBox(height: 8),
              if (_isReviewLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_reviewError != null)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '리뷰 분석 데이터를 불러오지 못했어요.',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _reviewError!,
                      style: const TextStyle(fontSize: 11, color: muted),
                    ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: _isReviewLoading ? null : _loadReviewAnalysis,
                      child: const Text('다시 불러오기'),
                    ),
                  ],
                )
              else if (_reviewData == null)
                const Text(
                  '리뷰 분석 데이터를 아직 불러오지 않았어요.',
                  style: TextStyle(fontSize: 13, color: muted),
                )
              else ...[
                Text(
                  menus.isEmpty
                      ? '분석 가능한 메뉴가 없어요.'
                      : '분석 기준을 충족한 메뉴 ${menus.length}개',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: ink,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: _metricCell('분석 메뉴', '${menus.length}개')),
                    Expanded(child: _metricCell('메뉴별 리뷰 합계', '$totalReviews건')),
                  ],
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 22),
        section('메뉴별 고객 반응', null, null),
        const SizedBox(height: 10),

        if (_isReviewLoading)
          const Text(
            '리뷰 데이터를 불러오는 중이에요.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else if (_reviewError != null)
          const Text(
            '리뷰 데이터를 확인할 수 없어요.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else if (_reviewData != null && menus.isEmpty)
          const Text(
            '메뉴별 리뷰가 최소 ${3}건 이상 쌓인 데이터가 없어 분석할 수 없습니다.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else
          ...menus.map((item) {
            final name = item['name']?.toString() ?? '이름 없는 메뉴';
            final count = (item['review_count'] as num?)?.toInt() ?? 0;
            final positive = (item['positive_ratio'] as num?)?.toDouble() ?? 0;
            final negative = (item['negative_ratio'] as num?)?.toDouble() ?? 0;
            final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
            final flag = item['flag']?.toString();

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: ink,
                          ),
                        ),
                      ),
                      if (flag == 'check_quality')
                        const Text(
                          '품질 점검 후보',
                          style: TextStyle(
                            fontSize: 10,
                            color: Color(0xFFE58A00),
                            fontWeight: FontWeight.w700,
                          ),
                        )
                      else if (flag == 'promote')
                        const Text(
                          '홍보 검토 후보',
                          style: TextStyle(
                            fontSize: 10,
                            color: blue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '판매 ${quantity}개 · 리뷰 $count건',
                    style: const TextStyle(fontSize: 11, color: muted),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '긍정 ${(positive * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF29966A),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Expanded(
                        child: Text(
                          '부정 ${(negative * 100).round()}%',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFE36B6B),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Row(
                      children: [
                        Expanded(
                          flex: (positive * 1000).round().clamp(1, 1000),
                          child: Container(
                            height: 7,
                            color: const Color(0xFF55B88B),
                          ),
                        ),
                        Expanded(
                          flex: (negative * 1000).round().clamp(1, 1000),
                          child: Container(
                            height: 7,
                            color: const Color(0xFFE58A8A),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          }),

        const SizedBox(height: 22),
        section('주요 부정 리뷰 유형', null, null),
        const SizedBox(height: 10),

        if (_isReviewLoading)
          const Text('분석 중이에요.', style: TextStyle(fontSize: 12, color: muted))
        else if (_reviewData == null ||
            _reviewError != null ||
            categories.isEmpty)
          const Text(
            '확인할 부정 리뷰 유형이 없습니다.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else
          ...categories.map((item) {
            final label =
                item['label']?.toString() ??
                item['category']?.toString() ??
                '기타';
            final count = (item['count'] as num?)?.toInt() ?? 0;

            return Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      label,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: ink,
                      ),
                    ),
                  ),
                  Text(
                    '$count건',
                    style: const TextStyle(fontSize: 12, color: muted),
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget inventoryPage() {
    final inventory = List<dynamic>.from(
      (_inventoryData?['results'] as List?) ?? [],
    );
    final reorder = List<dynamic>.from(
      (_reorderData?['results'] as List?) ?? [],
    );

    int stockPriority(dynamic raw) {
      if (raw is! Map) return 4;
      final status = (raw['stock_status'] ?? raw['status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      final expiry = (raw['expiry_status'] ?? '')
          .toString()
          .trim()
          .toLowerCase();
      if (status == 'danger' ||
          status == 'critical' ||
          status.contains('위험') ||
          expiry == 'expired')
        return 0;
      if (status == 'low' ||
          status == 'warning' ||
          status.contains('부족') ||
          expiry == 'expiring')
        return 1;
      final days = double.tryParse(raw['days_left']?.toString() ?? '');
      if (days != null && days <= 1) return 0;
      if (days != null && days <= 3) return 1;
      if (status == 'ok' || status == 'normal' || status == '정상') return 2;
      return 3;
    }

    double daysLeft(dynamic raw) {
      if (raw is! Map) return double.infinity;
      return double.tryParse(raw['days_left']?.toString() ?? '') ??
          double.infinity;
    }

    inventory.sort((a, b) {
      final priority = stockPriority(a).compareTo(stockPriority(b));
      if (priority != 0) return priority;
      return daysLeft(a).compareTo(daysLeft(b));
    });

    reorder.sort((a, b) {
      final priority = stockPriority(a).compareTo(stockPriority(b));
      if (priority != 0) return priority;
      return daysLeft(a).compareTo(daysLeft(b));
    });
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text(
          '재고 및 발주 관리',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          '재료별 재고와 예상 소진 시점을 확인해요',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 18),
        if (_isInventoryLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_inventoryError != null)
          Text(
            '재고 데이터를 불러오지 못했어요: $_inventoryError',
            style: const TextStyle(fontSize: 12, color: muted),
          )
        else if (inventory.isEmpty)
          const Text(
            '등록된 재고 데이터가 없습니다.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else
          ...inventory.map((raw) {
            final item = Map<String, dynamic>.from(raw as Map);
            final name = item['ingredient_name']?.toString() ?? '재료';
            final quantity = item['quantity']?.toString() ?? '-';
            final unit = item['unit']?.toString() ?? '';
            final days = item['days_left']?.toString() ?? '-';
            final status = (item['stock_status'] ?? item['status'] ?? '')
                .toString()
                .trim()
                .toLowerCase();
            final priority = stockPriority(item);
            final statusLabel = priority == 0
                ? '재고 위험'
                : priority == 1
                ? '재고 부족'
                : priority == 2
                ? '정상'
                : status.isEmpty
                ? '상태 확인'
                : status;
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          '현재 재고 $quantity$unit',
                          style: const TextStyle(fontSize: 12, color: muted),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: priority <= 1 ? Colors.red : blue,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '소진 예상 ${days}일',
                        style: const TextStyle(fontSize: 11, color: muted),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        const SizedBox(height: 22),
        const Text(
          'AI 발주 추천',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          '앞으로 필요한 재료 발주량을 확인해요',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 12),
        if (_inventoryError != null)
          const Text(
            '발주 추천 데이터를 확인할 수 없습니다.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else if (reorder.isEmpty)
          const Text(
            '현재 추천할 발주 항목이 없습니다.',
            style: TextStyle(fontSize: 12, color: muted),
          )
        else
          ...reorder.map((raw) {
            final item = Map<String, dynamic>.from(raw as Map);
            final name = item['ingredient_name']?.toString() ?? '재료';
            final amount = item['recommended_order_qty']?.toString() ?? '-';
            final unit = item['unit']?.toString() ?? '';
            final note = item['note']?.toString() ?? '';
            return Container(
              margin: const EdgeInsets.only(bottom: 9),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFF4F7FB),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '추천 발주량 $amount$unit',
                    style: const TextStyle(
                      fontSize: 13,
                      color: blue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (note.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      note,
                      style: const TextStyle(fontSize: 11, color: muted),
                    ),
                  ],
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _metricCell(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: muted)),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
      ],
    );
  }

  Widget setRecommendationPage() {
    String formatPrice(dynamic raw) {
      final text = (raw ?? '').toString().replaceAll(',', '').trim();
      if (text.isEmpty || text == '-') return '-';
      final number = num.tryParse(text);
      if (number == null) return text;
      return number
          .toStringAsFixed(0)
          .replaceAllMapped(
            RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
            (match) => '${match[1]},',
          );
    }

    final sets = (_setRecommendationData?['sets'] as List?) ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          '세트메뉴 추천',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 5),
        const Text(
          '실제 주문 조합을 분석해 함께 판매하기 좋은 메뉴를 추천해요',
          style: TextStyle(fontSize: 12, color: muted),
        ),
        const SizedBox(height: 18),
        if (_isSetRecommendationLoading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            ),
          )
        else if (_setRecommendationError != null)
          Text(
            '추천 데이터를 불러오지 못했어요: $_setRecommendationError',
            style: const TextStyle(fontSize: 12, color: muted),
          )
        else if (sets.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: line),
            ),
            child: const Text(
              '아직 추천할 세트 조합이 없습니다.\n주문 데이터가 쌓이면 함께 주문된 메뉴를 분석해 추천해 드려요.',
              style: TextStyle(fontSize: 13, color: muted, height: 1.6),
            ),
          )
        else
          ...sets.asMap().entries.map((entry) {
            final index = entry.key;
            final item = Map<String, dynamic>.from(entry.value as Map);
            final menus = (item['menus'] as List?) ?? [];
            final names = menus
                .map((menu) {
                  return menu is Map ? (menu['name']?.toString() ?? '') : '';
                })
                .where((name) => name.isNotEmpty)
                .join(' + ');
            final support = item['support']?.toString() ?? '-';
            final confidence = item['confidence']?.toString() ?? '-';
            final price = formatPrice(item['total_price']);
            final setPrice = formatPrice(item['set_price']);
            final together = item['orders_together']?.toString() ?? '-';

            return Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '추천 조합 ${index + 1}',
                    style: const TextStyle(
                      fontSize: 11,
                      color: blue,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    names.isEmpty ? '메뉴 정보 없음' : names,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: ink,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _metricCell('함께 주문', '$together건'),
                      _metricCell('연관도', '$support%'),
                      _metricCell('신뢰도', '$confidence%'),
                    ],
                  ),
                  const Divider(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '기존 합계 ${price}원',
                        style: const TextStyle(fontSize: 12, color: muted),
                      ),
                      Text(
                        '세트 제안 ${setPrice}원',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: blue,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget myPage() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const Text(
        '마이',
        style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: ink),
      ),
      const SizedBox(height: 18),
      Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF4A96FF), Color(0xFF2676E8)],
          ),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: Colors.white,
              child: Text(
                ((widget.user['nickname'] ?? widget.user['username'] ?? '사')
                        .toString()
                        .isNotEmpty)
                    ? (widget.user['nickname'] ?? widget.user['username'])
                          .toString()
                          .substring(0, 1)
                    : '사',
                style: const TextStyle(
                  color: blue,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${widget.user['nickname'] ?? widget.user['username'] ?? '사장님'} 사장님',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '아이디: ${widget.user['username'] ?? ''}',
                    style: const TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: Colors.white),
          ],
        ),
      ),
      const SizedBox(height: 22),
      section('데이터 연결', null, null),
      const SizedBox(height: 10),
      _settingsTile(
        Icons.link_rounded,
        '연결 상태',
        '4개 중 4개 연결됨',
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ConnectionStatusScreen()),
          );
        },
      ),
      const SizedBox(height: 12),
      InkWell(
        onTap: () async {
          await widget.onLogout();
        },
        borderRadius: BorderRadius.circular(15),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: line),
          ),
          child: const Row(
            children: [
              Icon(Icons.logout_rounded, color: Colors.red, size: 20),
              SizedBox(width: 12),
              Text(
                '로그아웃',
                style: TextStyle(
                  color: Colors.red,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
      const SizedBox(height: 20),
      section('매장 관리', null, null),
      const SizedBox(height: 10),
      _settingsTile(
        Icons.store_outlined,
        '매장 정보 수정',
        '주소, 영업시간, 메뉴',
        onTap: _storeId == null
            ? null
            : () async {
                final result = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => StoreEditScreen(
                      storeId: _storeId!,
                      businessService: _businessService,
                    ),
                  ),
                );

                if (result is Map<String, dynamic> && mounted) {
                  setState(() {
                    _storeName = result['name']?.toString();
                  });
                }
              },
      ),
      _settingsTile(
        Icons.upload_file_rounded,
        '데이터 연결 및 업로드',
        'POS, 리뷰, 재고 데이터',
        onTap: _storeId == null
            ? null
            : () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => DataUploadScreen(storeId: _storeId!),
                  ),
                );
              },
      ),
      _settingsTile(
        Icons.notifications_none_rounded,
        '알림 설정',
        '매출 및 재고 알림',
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AlertSettingsScreen()),
          );
        },
      ),

      _settingsTile(
        Icons.description_outlined,
        '보고서 설정',
        '주간 AI 운영 보고서',
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ReportSettingsScreen()),
          );
        },
      ),

      _settingsTile(
        Icons.description_rounded,
        '보고서 보기',
        '주간 · 월간 · 연간 매장 운영 리포트',
        onTap: _storeId == null
            ? null
            : () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => ReportArchiveScreen(
                      storeId: _storeId!,
                      businessService: _businessService,
                    ),
                  ),
                );
              },
      ),

      const SizedBox(height: 20),
      section('서비스', null, null),
      _settingsTile(
        Icons.help_outline_rounded,
        '문의하기',
        '도움이 필요하신가요?',
        onTap: () {
          Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const InquiryScreen()));
        },
      ),
    ],
  );

  Widget _progress(String label, double value, String percent) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: ink),
              ),
            ),
            Text(
              percent,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                color: ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 6,
            color: blue,
            backgroundColor: line,
          ),
        ),
      ],
    ),
  );

  Widget _recommendCard(
    String title,
    String tag,
    String percent,
    String body,
    String price,
  ) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: line),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          tag,
          style: const TextStyle(
            fontSize: 10,
            color: blue,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        const SizedBox(height: 7),
        Text(
          body,
          style: const TextStyle(fontSize: 11, color: muted, height: 1.5),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              percent,
              style: const TextStyle(
                fontSize: 21,
                color: blue,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(price, style: const TextStyle(fontSize: 11, color: muted)),
          ],
        ),
      ],
    ),
  );

  Widget _settingsTile(
    IconData icon,
    String title,
    String subtitle, {
    VoidCallback? onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(15),
    child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          Icon(icon, color: muted, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: ink,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 10, color: muted),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: muted),
        ],
      ),
    ),
  );

  Widget bottomNav() => Container(
    padding: const EdgeInsets.fromLTRB(7, 9, 7, 8),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border(top: BorderSide(color: line)),
    ),
    child: Row(
      children: List.generate(labels.length, (i) {
        final selected = tab == i;
        return Expanded(
          child: InkWell(
            onTap: () => _changeTab(i),
            borderRadius: BorderRadius.circular(13),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    icons[i],
                    color: selected ? blue : const Color(0xFF9AA4B2),
                    size: 22,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 10,
                      color: selected ? blue : muted,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    ),
  );

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

class DataUploadScreen extends StatefulWidget {
  final int storeId;

  const DataUploadScreen({super.key, required this.storeId});

  @override
  State<DataUploadScreen> createState() => _DataUploadScreenState();
}

class _DataUploadScreenState extends State<DataUploadScreen> {
  final Map<String, PlatformFile?> _selectedFiles = {};
  final Map<String, int?> _selectedFileSizes = {};

  Future<void> _pickFile(String key) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['csv'],
      );

      if (file == null) return;

      final size = file.lengthSync() ?? await file.length();

      if (!mounted) return;

      setState(() {
        _selectedFiles[key] = file;
        _selectedFileSizes[key] = size;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('파일 선택 실패: $e')));
    }
  }

  String _fileSize(int? bytes) {
    if (bytes == null) return '파일 크기 확인 불가';
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  Widget _uploadCard({
    required String keyName,
    required String title,
    required String description,
    required IconData icon,
  }) {
    final file = _selectedFiles[keyName];

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: const Color(0xFF3182F6)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF1B2B45),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF697386),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFF7F9FC),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: const Color(0xFFE8EBF0)),
            ),
            child: Row(
              children: [
                Icon(
                  file == null
                      ? Icons.insert_drive_file_outlined
                      : Icons.description_outlined,
                  color: const Color(0xFF3182F6),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file?.name ?? '선택된 파일이 없습니다.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF1B2B45),
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        file == null
                            ? 'CSV 파일을 선택해 주세요.'
                            : _fileSize(_selectedFileSizes[keyName]),
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF697386),
                        ),
                      ),
                    ],
                  ),
                ),
                if (file != null)
                  const Icon(
                    Icons.check_circle,
                    color: Color(0xFF15956F),
                    size: 19,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 43,
            child: OutlinedButton.icon(
              onPressed: () => _pickFile(keyName),
              icon: const Icon(Icons.folder_open, size: 17),
              label: Text(
                file == null ? 'CSV 파일 선택' : '파일 변경',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF3182F6),
                side: const BorderSide(color: Color(0xFF3182F6)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '지원 형식: CSV',
            style: TextStyle(fontSize: 10, color: Color(0xFF9AA4B2)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Column(
          children: [
            const SizedBox(height: 30),
            SizedBox(
              height: 56,
              child: AppBar(
                backgroundColor: const Color(0xFFF4F7FB),
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1B2B45)),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  '데이터 연결 및 업로드',
                  style: TextStyle(
                    color: Color(0xFF1B2B45),
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            '데이터 관리',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B2B45),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '매장 운영에 필요한 데이터를 선택해 주세요.',
            style: TextStyle(fontSize: 11, color: Color(0xFF697386)),
          ),
          const SizedBox(height: 22),
          _uploadCard(
            keyName: 'pos',
            title: 'POS 매출 데이터',
            description: '주문 및 매출 내역 데이터',
            icon: Icons.point_of_sale,
          ),
          _uploadCard(
            keyName: 'review',
            title: '고객 리뷰 데이터',
            description: '고객 리뷰 및 평가 데이터',
            icon: Icons.rate_review_outlined,
          ),
          _uploadCard(
            keyName: 'inventory',
            title: '재고 데이터',
            description: '원재료 및 현재 재고 현황',
            icon: Icons.inventory_2_outlined,
          ),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Color(0xFF3182F6), size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '현재는 CSV 파일 선택 기능이 구현되어 있습니다. '
                    '실제 서버 저장을 위해서는 데이터별 업로드 API 연결이 필요합니다. '
                    '파일 선택만으로 서버에 저장되지는 않습니다.',
                    style: TextStyle(
                      fontSize: 11,
                      height: 1.6,
                      color: Color(0xFF1B2B45),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }
}

class AlertSettingsScreen extends StatefulWidget {
  const AlertSettingsScreen({super.key});

  @override
  State<AlertSettingsScreen> createState() => _AlertSettingsScreenState();
}

class _AlertSettingsScreenState extends State<AlertSettingsScreen> {
  static const _storageKey = 'cafeon_alert_settings';

  final Map<String, bool> _settings = {
    '매출 목표 달성 알림': true,
    '매출 감소 알림': true,
    '재고 부족 알림': true,
    '발주 필요 알림': true,
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList(_storageKey);

    if (saved == null || !mounted) return;

    setState(() {
      for (final entry in _settings.keys.toList()) {
        _settings[entry] = saved.contains(entry);
      }
    });
  }

  Future<void> _saveSettings(String key, bool value) async {
    setState(() {
      _settings[key] = value;
    });

    final prefs = await SharedPreferences.getInstance();
    final enabled = _settings.entries
        .where((entry) => entry.value)
        .map((entry) => entry.key)
        .toList();

    await prefs.setStringList(_storageKey, enabled);
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1B2B45);
    const muted = Color(0xFF697386);
    const line = Color(0xFFE8EDF4);
    const bg = Color(0xFFF4F7FB);

    return Scaffold(
      backgroundColor: bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Column(
          children: [
            const SizedBox(height: 30),
            SizedBox(
              height: 56,
              child: AppBar(
                backgroundColor: bg,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: ink),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  '알림 설정',
                  style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            '운영 알림',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '매장 운영에 필요한 알림을 설정할 수 있어요.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Column(
              children: [
                _alertSwitch(
                  '매출 목표 달성 알림',
                  '일일 매출 목표를 달성했을 때',
                  Icons.trending_up_rounded,
                ),
                const Divider(height: 1, color: line),
                _alertSwitch(
                  '매출 감소 알림',
                  '평소보다 매출이 크게 감소했을 때',
                  Icons.trending_down_rounded,
                ),
                const Divider(height: 1, color: line),
                _alertSwitch(
                  '재고 부족 알림',
                  '상품 재고가 부족해졌을 때',
                  Icons.inventory_2_outlined,
                ),
                const Divider(height: 1, color: line),
                _alertSwitch(
                  '발주 필요 알림',
                  '상품 발주가 필요한 시점에',
                  Icons.shopping_cart_outlined,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Color(0xFF3182F6), size: 18),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '설정은 이 기기에 저장됩니다. 실제 푸시 알림을 받으려면 별도의 알림 발송 기능이 필요합니다.',
                    style: TextStyle(fontSize: 11, height: 1.5, color: ink),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _alertSwitch(String title, String subtitle, IconData icon) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF697386), size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1B2B45),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Color(0xFF697386),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _settings[title] ?? false,
            activeThumbColor: const Color(0xFF3182F6),
            onChanged: (value) => _saveSettings(title, value),
          ),
        ],
      ),
    );
  }
}

class ReportSettingsScreen extends StatefulWidget {
  const ReportSettingsScreen({super.key});

  @override
  State<ReportSettingsScreen> createState() => _ReportSettingsScreenState();
}

class _ReportSettingsScreenState extends State<ReportSettingsScreen> {
  static const _enabledKey = 'cafeon_report_enabled';
  static const _periodKey = 'cafeon_report_period';
  static const _dayKey = 'cafeon_report_day';
  static const _itemsKey = 'cafeon_report_items';

  bool _enabled = true;
  String _period = '매주';
  String _day = '월요일';

  final Map<String, bool> _items = {
    '매출 분석': true,
    '인기 메뉴 분석': true,
    '재고 및 발주 분석': true,
    'AI 운영 제안': true,
  };

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    if (!mounted) return;

    setState(() {
      _enabled = prefs.getBool(_enabledKey) ?? true;
      _period = prefs.getString(_periodKey) ?? '매주';
      _day = prefs.getString(_dayKey) ?? '월요일';

      final savedItems = prefs.getStringList(_itemsKey);
      if (savedItems != null) {
        for (final key in _items.keys.toList()) {
          _items[key] = savedItems.contains(key);
        }
      }
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_enabledKey, _enabled);
    await prefs.setString(_periodKey, _period);
    await prefs.setString(_dayKey, _day);
    await prefs.setStringList(
      _itemsKey,
      _items.entries
          .where((entry) => entry.value)
          .map((entry) => entry.key)
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1B2B45);
    const muted = Color(0xFF697386);
    const line = Color(0xFFE8EDF4);
    const bg = Color(0xFFF4F7FB);

    return Scaffold(
      backgroundColor: bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Column(
          children: [
            const SizedBox(height: 30),
            SizedBox(
              height: 56,
              child: AppBar(
                backgroundColor: bg,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: ink),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  '보고서 설정',
                  style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEAF2FF),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.description_outlined,
                    color: Color(0xFF3182F6),
                  ),
                ),
                const SizedBox(width: 13),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI 운영 보고서',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: ink,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        '매장 운영 데이터를 한눈에 확인하세요.',
                        style: TextStyle(fontSize: 11, color: muted),
                      ),
                    ],
                  ),
                ),
                Switch(
                  value: _enabled,
                  activeThumbColor: const Color(0xFF3182F6),
                  onChanged: (value) {
                    setState(() => _enabled = value);
                    _saveSettings();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '보고서 생성 주기',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '생성 주기',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: muted,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: ['매일', '매주', '매월'].map((value) {
                    final selected = _period == value;
                    return ChoiceChip(
                      label: Text(value),
                      selected: selected,
                      selectedColor: const Color(0xFFEAF2FF),
                      labelStyle: TextStyle(
                        color: selected ? const Color(0xFF3182F6) : muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) {
                        setState(() => _period = value);
                        _saveSettings();
                      },
                    );
                  }).toList(),
                ),
                if (_period == '매주') ...[
                  const SizedBox(height: 20),
                  const Text(
                    '발송 요일',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: muted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    value: _day,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: bg,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                    ),
                    items: ['월요일', '화요일', '수요일', '목요일', '금요일', '토요일', '일요일']
                        .map((day) {
                          return DropdownMenuItem(value: day, child: Text(day));
                        })
                        .toList(),
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() => _day = value);
                      _saveSettings();
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            '보고서 포함 항목',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '보고서에 포함할 분석 내용을 선택하세요.',
            style: TextStyle(fontSize: 11, color: muted),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: line),
            ),
            child: Column(
              children: _items.keys.map((key) {
                return CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.trailing,
                  activeColor: const Color(0xFF3182F6),
                  title: Text(
                    key,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                  value: _items[key],
                  onChanged: (value) {
                    setState(() => _items[key] = value ?? false);
                    _saveSettings();
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: Color(0xFF3182F6), size: 18),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    '현재 설정은 기기에 저장됩니다. 실제 보고서 자동 생성 및 발송 기능은 별도 서버 연동이 필요합니다.',
                    style: TextStyle(fontSize: 11, height: 1.5, color: ink),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class InquiryScreen extends StatefulWidget {
  const InquiryScreen({super.key});

  @override
  State<InquiryScreen> createState() => _InquiryScreenState();
}

class _InquiryScreenState extends State<InquiryScreen> {
  String _category = '서비스 이용 문의';
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _contentController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  void _submitInquiry() {
    if (_titleController.text.trim().isEmpty ||
        _contentController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('제목과 문의 내용을 입력해 주세요.')));
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('문의 내용이 작성되었습니다. 실제 전송 기능은 준비 중입니다.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFF1B2B45);
    const muted = Color(0xFF697386);
    const line = Color(0xFFE8EDF4);
    const bg = Color(0xFFF4F7FB);

    return Scaffold(
      backgroundColor: bg,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Column(
          children: [
            const SizedBox(height: 30),
            SizedBox(
              height: 56,
              child: AppBar(
                backgroundColor: bg,
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: ink),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  '문의하기',
                  style: TextStyle(color: ink, fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Text(
            '무엇을 도와드릴까요?',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: ink,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            '서비스 이용 중 궁금한 점이나 불편한 점을 남겨주세요.',
            style: TextStyle(fontSize: 12, color: muted),
          ),
          const SizedBox(height: 24),
          const Text(
            '문의 유형',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: InputDecoration(
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: line),
              ),
            ),
            items: ['서비스 이용 문의', '데이터 오류 문의', '기능 개선 제안', '기타 문의'].map((value) {
              return DropdownMenuItem(value: value, child: Text(value));
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _category = value);
              }
            },
          ),
          const SizedBox(height: 20),
          const Text(
            '제목',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            decoration: InputDecoration(
              hintText: '문의 제목을 입력해 주세요.',
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: line),
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            '문의 내용',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: ink,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _contentController,
            maxLines: 7,
            decoration: InputDecoration(
              hintText: '문의하실 내용을 자세히 작성해 주세요.',
              alignLabelWithHint: true,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: line),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(13),
                borderSide: const BorderSide(color: line),
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 50,
            child: ElevatedButton(
              onPressed: _submitInquiry,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF3182F6),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
                elevation: 0,
              ),
              child: const Text(
                '문의 작성',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          const SizedBox(height: 14),
          const Center(
            child: Text(
              '현재 문의 내용 작성 화면입니다. 실제 전송 기능은 준비 중입니다.',
              style: TextStyle(fontSize: 10, color: muted),
            ),
          ),
        ],
      ),
    );
  }
}

class ConnectionStatusScreen extends StatelessWidget {
  const ConnectionStatusScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = [
      ('POS 데이터', '매출 및 주문 데이터 연동', Icons.point_of_sale),
      ('리뷰 데이터', '고객 리뷰 데이터 연동', Icons.rate_review_outlined),
      ('재고 데이터', '재고 및 발주 데이터 연동', Icons.inventory_2_outlined),
      ('외부 데이터', '날씨·주소·학사일정·공휴일 데이터 연동', Icons.cloud_outlined),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Column(
          children: [
            const SizedBox(height: 30),
            SizedBox(
              height: 56,
              child: AppBar(
                backgroundColor: const Color(0xFFF4F7FB),
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1B2B45)),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  '연결 상태',
                  style: TextStyle(
                    color: Color(0xFF1B2B45),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '데이터 연결 현황',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF1B2B45),
                  ),
                ),
                SizedBox(height: 12),
                Text(
                  '4개 중 4개 연결됨',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF3182F6),
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '연결된 데이터 서비스를 확인할 수 있습니다.',
                  style: TextStyle(fontSize: 12, color: Color(0xFF697386)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            '연결 서비스',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1B2B45),
            ),
          ),
          const SizedBox(height: 12),
          ...items.map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: [
                  Icon(item.$3, color: const Color(0xFF697386), size: 23),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.$1,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1B2B45),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          item.$2,
                          style: const TextStyle(
                            fontSize: 11,
                            color: Color(0xFF697386),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Text(
                    '연결됨',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF697386),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ReportScreen extends StatefulWidget {
  final int storeId;
  final BusinessDataService businessService;

  const ReportScreen({
    super.key,
    required this.storeId,
    required this.businessService,
  });

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class StoreEditScreen extends StatefulWidget {
  final int storeId;
  final BusinessDataService businessService;

  const StoreEditScreen({
    super.key,
    required this.storeId,
    required this.businessService,
  });

  @override
  State<StoreEditScreen> createState() => _StoreEditScreenState();
}

class _StoreEditScreenState extends State<StoreEditScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _phoneController = TextEditingController();
  final _businessNumberController = TextEditingController();

  bool _isLoading = true;
  bool _isSaving = false;
  String? _error;
  List<Map<String, dynamic>> _menus = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _phoneController.dispose();
    _businessNumberController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final store = await widget.businessService.getStore(widget.storeId);
      final menus = await widget.businessService.getMenus(widget.storeId);

      if (!mounted) return;

      setState(() {
        _nameController.text = store['name']?.toString() ?? '';
        _addressController.text = store['address']?.toString() ?? '';
        _phoneController.text = store['phone']?.toString() ?? '';
        _businessNumberController.text =
            store['business_number']?.toString() ?? '';
        _menus = menus;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _saveStore() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final result = await widget.businessService.updateStore(widget.storeId, {
        'name': _nameController.text.trim(),
        'address': _addressController.text.trim(),
        'phone': _phoneController.text.trim(),
        'business_number': _businessNumberController.text.trim(),
      });

      if (!mounted) return;

      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('매장 정보가 저장되었습니다.')));

      // 매장명 변경 결과를 마이 페이지로 전달
      Navigator.pop(context, result);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('저장 실패: $e')));
    }
  }

  Future<void> _reloadMenus() async {
    final menus = await widget.businessService.getMenus(widget.storeId);

    if (!mounted) return;

    setState(() => _menus = menus);
  }

  Future<void> _saveMenu(
    Map<String, dynamic> values, {
    Map<String, dynamic>? menu,
  }) async {
    try {
      if (menu == null) {
        await widget.businessService.createMenu(widget.storeId, values);
      } else {
        await widget.businessService.updateMenu(
          widget.storeId,
          int.parse(menu['id'].toString()),
          values,
        );
      }

      await _reloadMenus();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(menu == null ? '메뉴가 추가되었습니다.' : '메뉴가 수정되었습니다.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('메뉴 저장 실패: $e')));
    }
  }

  Future<void> _showMenuDialog({Map<String, dynamic>? menu}) async {
    final formKey = GlobalKey<FormState>();

    String name = menu?['name']?.toString() ?? '';
    String category = menu?['category']?.toString() ?? '';
    String priceText = menu?['price']?.toString() ?? '';

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(menu == null ? '메뉴 추가' : '메뉴 수정'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: const InputDecoration(labelText: '메뉴명'),
                  onSaved: (value) {
                    name = value?.trim() ?? '';
                  },
                  validator: (value) => value == null || value.trim().isEmpty
                      ? '메뉴명을 입력해 주세요.'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: category,
                  decoration: const InputDecoration(
                    labelText: '카테고리',
                    hintText: '예: 커피, 음료, 디저트',
                  ),
                  onSaved: (value) {
                    category = value?.trim() ?? '';
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  initialValue: priceText,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: '판매 가격',
                    suffixText: '원',
                  ),
                  onSaved: (value) {
                    priceText = value?.trim() ?? '';
                  },
                  validator: (value) {
                    final price = int.tryParse(value ?? '');

                    if (price == null || price <= 0) {
                      return '올바른 가격을 입력해 주세요.';
                    }

                    return null;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('취소'),
          ),
          ElevatedButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;

              formKey.currentState!.save();

              final values = {
                'name': name,
                'category': category,
                'price': int.parse(priceText),
              };

              Navigator.pop(dialogContext);
              _saveMenu(values, menu: menu);
            },
            child: const Text('저장'),
          ),
        ],
      ),
    );
  }

  Widget _inputField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFF8FAFC),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
        ),
        validator: required
            ? (value) => value == null || value.trim().isEmpty
                  ? '$label을(를) 입력해 주세요.'
                  : null
            : null,
      ),
    );
  }

  Widget _sectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Column(
          children: [
            const SizedBox(height: 30),
            SizedBox(
              height: 56,
              child: AppBar(
                backgroundColor: const Color(0xFFF4F7FB),
                elevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1B2B45)),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  '매장 정보 수정',
                  style: TextStyle(
                    color: Color(0xFF1B2B45),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 40,
                      color: Colors.redAccent,
                    ),
                    const SizedBox(height: 12),
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: _loadData,
                      child: const Text('다시 불러오기'),
                    ),
                  ],
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  const Text(
                    '매장 기본 정보',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF1B2B45),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _sectionCard(
                    child: Column(
                      children: [
                        _inputField('매장명', _nameController, required: true),
                        _inputField('매장 주소', _addressController),
                        _inputField(
                          '전화번호',
                          _phoneController,
                          keyboardType: TextInputType.phone,
                        ),
                        _inputField(
                          '사업자등록번호',
                          _businessNumberController,
                          keyboardType: TextInputType.number,
                        ),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: ElevatedButton(
                            onPressed: _isSaving ? null : _saveStore,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF3182F6),
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text(
                                    '매장 정보 저장',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 25),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        '메뉴 관리',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1B2B45),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _showMenuDialog(),
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('메뉴 추가'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_menus.isEmpty)
                    _sectionCard(
                      child: const Center(
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: Text(
                            '등록된 메뉴가 없습니다.',
                            style: TextStyle(color: Color(0xFF697386)),
                          ),
                        ),
                      ),
                    )
                  else
                    ..._menus.map((menu) {
                      final active = menu['is_active'] != false;

                      return Container(
                        margin: const EdgeInsets.only(bottom: 9),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 15,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.local_cafe_outlined,
                              color: Color(0xFF697386),
                              size: 22,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    menu['name']?.toString() ?? '',
                                    style: const TextStyle(
                                      color: Color(0xFF1B2B45),
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${menu['category'] ?? '미분류'} · '
                                    '${menu['price'] ?? 0}원',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: Color(0xFF697386),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              active ? '판매 중' : '판매 중지',
                              style: TextStyle(
                                fontSize: 10,
                                color: active
                                    ? const Color(0xFF15956F)
                                    : Colors.grey,
                              ),
                            ),
                            IconButton(
                              onPressed: () => _showMenuDialog(menu: menu),
                              icon: const Icon(
                                Icons.edit_outlined,
                                size: 19,
                                color: Color(0xFF697386),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  const SizedBox(height: 20),
                ],
              ),
            ),
    );
  }
}

class _ReportScreenState extends State<ReportScreen> {
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  Map<String, dynamic> _report = {};

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    final hasReport = _report.isNotEmpty;

    setState(() {
      _loading = !hasReport;
      _refreshing = hasReport;
      _error = null;
    });

    try {
      final now = DateTime.now();
      final result = await widget.businessService.getDailyReport(
        widget.storeId,
        date: DateTime(now.year, now.month, now.day),
      );

      if (!mounted) return;

      setState(() {
        _report = result;
        _loading = false;
        _refreshing = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _refreshing = false;

        if (!hasReport) {
          _error = e.toString();
        }
      });
    }
  }

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  List<dynamic> _list(dynamic value) {
    return value is List ? value : [];
  }

  double _number(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) {
    final number = _number(value).round();
    final formatted = number.abs().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '${number < 0 ? '-' : ''}₩$formatted';
  }

  String _quantity(dynamic value) {
    return _number(value).toStringAsFixed(_number(value) % 1 == 0 ? 0 : 1);
  }

  String _dateText(String? value) {
    if (value == null || value.isEmpty) return '';
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    return '${date.year}년 ${date.month}월 ${date.day}일';
  }

  Widget _sectionTitle({required String title, String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _card({
    required Widget child,
    EdgeInsets padding = const EdgeInsets.all(17),
  }) {
    return Container(
      width: double.infinity,
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: line),
      ),
      child: child,
    );
  }

  Widget _metric(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F8FD),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: blue, size: 20),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(color: muted, fontSize: 11)),
            const SizedBox(height: 5),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: const TextStyle(
                  color: ink,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _hourlyChart(List<dynamic> items) {
    if (items.isEmpty) {
      return const Text(
        '시간대별 매출 데이터가 없습니다.',
        style: TextStyle(color: muted, fontSize: 13),
      );
    }

    final maxSales = items.fold<double>(
      0,
      (maxValue, item) => _number(_map(item)['sales']) > maxValue
          ? _number(_map(item)['sales'])
          : maxValue,
    );

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        height: 155,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          mainAxisSize: MainAxisSize.min,
          children: items.map((item) {
            final data = _map(item);
            final hour = data['hour'];
            final sales = _number(data['sales']);
            final ratio = maxSales == 0 ? 0.0 : sales / maxSales;

            return SizedBox(
              width: 38,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (ratio >= 0.85)
                      Text(
                        '${(sales / 10000).toStringAsFixed(1)}만',
                        maxLines: 1,
                        style: const TextStyle(
                          color: blue,
                          fontSize: 8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: Tooltip(
                          message: '${hour}시 · ${_money(sales)}원',
                          waitDuration: const Duration(milliseconds: 250),
                          child: FractionallySizedBox(
                            heightFactor: ratio.clamp(0.03, 1.0),
                            child: Container(
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: ratio >= 0.85
                                    ? blue
                                    : const Color(0xFFB9D6FF),
                                borderRadius: BorderRadius.circular(5),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      '${hour}시',
                      maxLines: 1,
                      softWrap: false,
                      overflow: TextOverflow.visible,
                      style: const TextStyle(color: muted, fontSize: 9),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _menuList(List<dynamic> items, {bool forecast = false}) {
    if (items.isEmpty) {
      return const Text(
        '표시할 메뉴 데이터가 없습니다.',
        style: TextStyle(color: muted, fontSize: 13),
      );
    }

    return Column(
      children: items.map((item) {
        final data = _map(item);
        final name = data['menu_name']?.toString() ?? '메뉴';
        final quantity = data['quantity'];

        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                forecast
                    ? '약 ${_quantity(quantity)}개 예상'
                    : '${_quantity(quantity)}개',
                style: const TextStyle(
                  color: blue,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (!forecast) ...[
                const SizedBox(width: 12),
                Text(
                  _money(data['revenue']),
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _bulletList(List<dynamic> values, Color color) {
    if (values.isEmpty) {
      return const Text(
        '해당 내용이 없습니다.',
        style: TextStyle(color: muted, fontSize: 13),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: values.map((value) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 7,
                height: 7,
                margin: const EdgeInsets.only(top: 5, right: 9),
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              Expanded(
                child: Text(
                  value.toString(),
                  style: const TextStyle(color: ink, fontSize: 13, height: 1.5),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _inventorySection(Map<String, dynamic> inventory) {
    final summary = _map(inventory['summary']);
    final items = _list(inventory['items']);

    final attentionItems = items
        .where((item) {
          final data = _map(item);
          return data['stock_status'] != 'ok' ||
              data['expiration_status'] == 'expired' ||
              data['expiration_status'] == 'expiring';
        })
        .take(8)
        .toList();

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _metric(
                  '전체 재고',
                  '${summary['total'] ?? 0}개',
                  Icons.inventory_2_outlined,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  '부족 재고',
                  '${summary['low'] ?? 0}개',
                  Icons.warning_amber_rounded,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _metric(
                  '기한 경과',
                  '${summary['expired'] ?? 0}개',
                  Icons.event_busy_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 17),
          Text(
            '발주 추천 ${summary['recommended_order_count'] ?? 0}개',
            style: const TextStyle(
              color: blue,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          if (attentionItems.isEmpty)
            const Text(
              '주의가 필요한 재고가 없습니다.',
              style: TextStyle(color: muted, fontSize: 13),
            )
          else
            ...attentionItems.map((item) {
              final data = _map(item);
              final expired =
                  data['stock_status'] == 'expired' ||
                  data['expiration_status'] == 'expired';

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            data['ingredient_name']?.toString() ?? '',
                            style: const TextStyle(
                              color: ink,
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            expired
                                ? '폐기 대상 · 기존 재고 사용 불가'
                                : '현재 재고 ${_quantity(data['quantity'])} ${data['unit'] ?? ''}',
                            style: TextStyle(
                              color: expired ? Colors.redAccent : muted,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      expired
                          ? '신규 확보 권장 ${_quantity(data['recommended_order_qty'])} ${data['unit'] ?? ''}'
                          : '발주 권장 ${_quantity(data['recommended_order_qty'])} ${data['unit'] ?? ''}',
                      style: const TextStyle(
                        color: blue,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  String _weatherText(Map<String, dynamic> weather) {
    final items = _map(weather['items']);
    final temperatures = _list(items['temperature']);
    final probabilities = _list(items['precipitation_probability']);

    if (weather['status'] != 'AVAILABLE') {
      return '내일 날씨 예보를 확인할 수 없습니다.';
    }

    final temps = temperatures.map((e) => _number(_map(e)['value'])).toList();

    final probs = probabilities.map((e) => _number(_map(e)['value'])).toList();

    final tempText = temps.isEmpty
        ? '기온 정보 없음'
        : '최저 ${temps.reduce((a, b) => a < b ? a : b).toStringAsFixed(0)}°C'
              ' · 최고 ${temps.reduce((a, b) => a > b ? a : b).toStringAsFixed(0)}°C';

    final rainText = probs.isEmpty
        ? '강수확률 정보 없음'
        : '강수확률 최대 ${probs.reduce((a, b) => a > b ? a : b).toStringAsFixed(0)}%';

    return '$tempText · $rainText';
  }

  Widget _reportButton(String label, IconData icon) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () {
          if (label == '주간 리포트 확인하기') {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => WeeklyReportScreen(
                  storeId: widget.storeId,
                  businessService: widget.businessService,
                ),
              ),
            );
          } else if (label == '월간 리포트 확인하기') {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => MonthlyReportScreen(
                  storeId: widget.storeId,
                  businessService: widget.businessService,
                ),
              ),
            );
          } else if (label == '전체 리포트 보기') {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ReportArchiveScreen(
                  storeId: widget.storeId,
                  businessService: widget.businessService,
                ),
              ),
            );
          } else {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text('$label 화면은 준비 중입니다.')));
          }
        },
        icon: Icon(icon, size: 19),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          foregroundColor: blue,
          side: const BorderSide(color: line),
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }

  Widget _buildReport() {
    final sales = _map(_report['sales']);
    final flow = _map(_report['sales_flow']);
    final operations = _map(_report['operations']);
    final metrics = _map(operations['metrics']);
    final reviews = _map(_report['reviews']);
    final inventory = _map(_report['inventory']);
    final tomorrow = _map(_report['tomorrow']);
    final forecast = _map(tomorrow['forecast']);
    final weather = _map(tomorrow['weather']);

    final comparison = _map(sales['comparison']);
    final hourly = _list(_report['hourly_sales']);

    final allMenus = _list(_report['menus']);

    List<dynamic> sortMenus(List<dynamic> items, {bool descending = true}) {
      final result = List<dynamic>.from(items);
      result.sort((a, b) {
        final aQuantity = _number(_map(a)['quantity']);
        final bQuantity = _number(_map(b)['quantity']);
        return descending
            ? bQuantity.compareTo(aQuantity)
            : aQuantity.compareTo(bQuantity);
      });
      return result;
    }

    final beverageMenus = sortMenus(
      allMenus.where((item) {
        final category = _map(item)['category']?.toString();
        return category == '커피' || category == '음료';
      }).toList(),
    );

    final dessertMenus = sortMenus(
      allMenus
          .where((item) => _map(item)['category']?.toString() == '디저트')
          .toList(),
    );

    final beverageTopMenus = beverageMenus.take(3).toList();
    final beverageLowMenus = sortMenus(
      beverageMenus,
      descending: false,
    ).take(3).toList();

    final dessertTopMenus = dessertMenus.take(3).toList();
    final dessertLowMenus = sortMenus(
      dessertMenus,
      descending: false,
    ).take(3).toList();

    final forecastMenus = _list(forecast['menus']);

    final positive = _list(operations['strengths']);
    final cautions = _list(operations['cautions']);
    final recommendations = _list(operations['recommendations']);

    final reviewCount = _number(metrics['review_count']).round();
    final averageRating = _number(metrics['review_average_rating']);

    final peak = _map(flow['peak_hour']);
    final low = _map(flow['low_hour']);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _dateText(_report['report_date']?.toString()),
          style: const TextStyle(color: muted, fontSize: 12),
        ),
        const SizedBox(height: 18),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '오늘의 매출 요약',
                style: TextStyle(
                  color: ink,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  _metric('매출액', _money(sales['amount']), Icons.payments),
                  const SizedBox(width: 8),
                  _metric(
                    '주문 건수',
                    '${sales['orders'] ?? 0}건',
                    Icons.shopping_bag,
                  ),
                  const SizedBox(width: 8),
                  _metric(
                    '객단가',
                    _money(sales['average_ticket']),
                    Icons.receipt_long,
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  const Icon(Icons.trending_up, color: green, size: 19),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '전주 같은 요일 대비 ${_number(comparison['percent']).toStringAsFixed(1)}% '
                      '${_number(comparison['amount']) >= 0 ? '증가' : '감소'} '
                      '(${_money(comparison['amount'])})',
                      style: const TextStyle(
                        color: ink,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        _sectionTitle(title: '시간대별 매출', subtitle: '시간대별 매출 흐름'),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _hourlyChart(hourly),
              const Divider(height: 25, color: line),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '최고 매출 ${peak['hour'] ?? '-'}시 · ${_money(peak['sales'])}',
                      style: const TextStyle(
                        color: blue,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '최저 매출 ${low['hour'] ?? '-'}시 · ${_money(low['sales'])}',
                      textAlign: TextAlign.end,
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        _sectionTitle(title: '메뉴 판매 분석', subtitle: '음료·디저트별 판매량 상위 및 하위 메뉴'),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '음료',
                style: TextStyle(
                  color: blue,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '판매 상위 메뉴',
                style: TextStyle(
                  color: green,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              _menuList(beverageTopMenus),
              const Divider(height: 24, color: line),
              const Text(
                '판매 하위 메뉴',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              _menuList(beverageLowMenus),

              const Divider(height: 32, color: line),

              const Text(
                '디저트',
                style: TextStyle(
                  color: blue,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                '판매 상위 메뉴',
                style: TextStyle(
                  color: green,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              _menuList(dessertTopMenus),
              const Divider(height: 24, color: line),
              const Text(
                '판매 하위 메뉴',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              _menuList(dessertLowMenus),
            ],
          ),
        ),

        const SizedBox(height: 24),

        _sectionTitle(title: '고객 반응'),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '최근 30일 고객 리뷰',
                style: TextStyle(
                  color: blue,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _metric(
                      '평균 평점',
                      reviewCount == 0
                          ? '—'
                          : '${averageRating.toStringAsFixed(1)}점',
                      Icons.star_rounded,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _metric(
                      '리뷰 수',
                      '$reviewCount건',
                      Icons.rate_review_outlined,
                    ),
                  ),
                ],
              ),
              const Divider(height: 30, color: line),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    '오늘 등록된 리뷰',
                    style: TextStyle(
                      color: ink,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '${_number(reviews['count']).round()}건',
                    style: const TextStyle(
                      color: blue,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (_list(reviews['comments']).isEmpty)
                const Text(
                  '오늘 작성된 리뷰가 없습니다.',
                  style: TextStyle(color: muted, fontSize: 12),
                )
              else
                ..._list(reviews['comments']).map((item) {
                  final review = _map(item);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF7F9FC),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        review['content']?.toString() ?? '',
                        style: const TextStyle(
                          color: ink,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),

        const SizedBox(height: 24),
        _sectionTitle(title: 'AI 운영 진단'),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                operations['summary']?.toString() ?? '운영 진단 정보가 없습니다.',
                style: const TextStyle(
                  color: ink,
                  fontSize: 14,
                  height: 1.6,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Divider(height: 25, color: line),
              const Text(
                '잘한 점',
                style: TextStyle(
                  color: green,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _bulletList(positive, green),
              const SizedBox(height: 10),
              const Text(
                '주의할 점',
                style: TextStyle(
                  color: Colors.deepOrange,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _bulletList(cautions, Colors.deepOrange),
              const SizedBox(height: 10),
              const Text(
                '추천 행동',
                style: TextStyle(
                  color: blue,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              _bulletList(recommendations, blue),
            ],
          ),
        ),

        const SizedBox(height: 24),
        _sectionTitle(
          title: '내일 영업 준비',
          subtitle: _dateText(tomorrow['date']?.toString()),
        ),
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '내일 예상 매출',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 5),
              Text(
                forecast['status'] == 'AVAILABLE'
                    ? _money(forecast['sales'])
                    : '예측 데이터 없음',
                style: const TextStyle(
                  color: blue,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                '내일 날씨 예보',
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                _weatherText(weather),
                style: const TextStyle(color: muted, fontSize: 13, height: 1.5),
              ),
              const Divider(height: 25, color: line),
              const Text(
                '예상 판매 메뉴',
                style: TextStyle(
                  color: ink,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              _menuList(forecastMenus.take(8).toList(), forecast: true),
            ],
          ),
        ),

        const SizedBox(height: 28),
        _sectionTitle(title: '다른 리포트 확인'),
        _reportButton('주간 리포트 확인하기', Icons.calendar_view_week),
        const SizedBox(height: 9),
        _reportButton('월간 리포트 확인하기', Icons.calendar_month),
        const SizedBox(height: 9),
        _reportButton('전체 리포트 보기', Icons.description_outlined),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Text(
                    '오늘의 운영 리포트',
                    style: TextStyle(
                      color: ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(
                        Icons.chevron_left_rounded,
                        color: ink,
                        size: 30,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: IconButton(
                      onPressed: _refreshing ? null : _loadReport,
                      icon: _refreshing
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh_rounded, color: ink),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading && _report.isEmpty
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null && _report.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Colors.redAccent,
                              size: 38,
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              '운영 리포트를 불러오지 못했습니다.',
                              style: TextStyle(color: ink),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _error!,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                              textAlign: TextAlign.center,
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
                  : SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(18, 15, 18, 30),
                      child: _buildReport(),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class WeeklyReportScreen extends StatefulWidget {
  final int storeId;
  final BusinessDataService businessService;

  const WeeklyReportScreen({
    super.key,
    required this.storeId,
    required this.businessService,
  });

  @override
  State<WeeklyReportScreen> createState() => _WeeklyReportScreenState();
}

class _WeeklyReportScreenState extends State<WeeklyReportScreen> {
  bool _loading = true;
  bool _refreshing = false;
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
      final now = DateTime.now();
      final result = await widget.businessService.getWeeklyReport(
        widget.storeId,
        date: DateTime(now.year, now.month, now.day),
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

  Map<String, dynamic> _map(dynamic value) {
    if (value is Map) return Map<String, dynamic>.from(value);
    return {};
  }

  List<dynamic> _list(dynamic value) {
    return value is List ? value : [];
  }

  double _num(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  String _money(dynamic value) {
    final number = _num(value).round();
    final formatted = number.abs().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (m) => '${m[1]},',
    );
    return '${number < 0 ? '-' : ''}₩$formatted';
  }

  String _date(String? value) {
    if (value == null || value.isEmpty) return '';
    final d = DateTime.tryParse(value);
    if (d == null) return value;
    return '${d.year}.${d.month}.${d.day}';
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {String? detail}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 7),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 5),
          Text(detail, style: const TextStyle(color: muted, fontSize: 11)),
        ],
      ],
    );
  }

  Widget _changeText(dynamic amount, dynamic percent) {
    final value = _num(amount);
    final rate = percent == null ? null : _num(percent);
    final positive = value >= 0;
    final color = positive ? const Color(0xFF15966A) : Colors.redAccent;
    final sign = positive ? '+' : '';

    return Text(
      '$sign${_money(value)}${rate == null ? '' : ' ($sign${rate.toStringAsFixed(1)}%)'}',
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    );
  }

  Widget _dailyChart(List<dynamic> rows) {
    if (rows.isEmpty) {
      return const Text('일별 매출 데이터가 없습니다.', style: TextStyle(color: muted));
    }

    final values = rows.map((e) => _num(_map(e)['sales'])).toList();
    final maxValue = values.reduce((a, b) => a > b ? a : b);
    const days = ['월', '화', '수', '목', '금', '토', '일'];

    return SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(rows.length, (index) {
          final row = _map(rows[index]);
          final sales = _num(row['sales']);
          final orders = row['orders'] ?? 0;
          final height = maxValue == 0
              ? 2.0
              : (sales / maxValue * 115).clamp(2.0, 115.0);

          return Expanded(
            child: Tooltip(
              message: '${days[index]}요일\n매출: ${_money(sales)}\n주문 수: $orders건',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${(sales / 10000).toStringAsFixed(0)}만',
                      style: const TextStyle(color: muted, fontSize: 9),
                    ),
                    const SizedBox(height: 5),
                    Container(
                      height: height,
                      decoration: BoxDecoration(
                        color: blue,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      days[index],
                      style: const TextStyle(
                        color: ink,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _menuRows(List<dynamic> items) {
    if (items.isEmpty) {
      return const Text(
        '분석할 메뉴 데이터가 없습니다.',
        style: TextStyle(color: muted, fontSize: 12),
      );
    }

    return Column(
      children: items.map((item) {
        final menu = _map(item);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  menu['menu_name']?.toString() ?? '-',
                  style: const TextStyle(
                    color: ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${menu['quantity'] ?? 0}개',
                style: const TextStyle(
                  color: blue,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 90,
                child: Text(
                  _money(menu['revenue']),
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _hourlyRows(List<dynamic> items) {
    if (items.isEmpty) {
      return const Text(
        '시간대별 데이터가 없습니다.',
        style: TextStyle(color: muted, fontSize: 12),
      );
    }

    final maxValue = items
        .map((e) => _num(_map(e)['sales']))
        .fold<double>(0, (a, b) => a > b ? a : b);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: items.length * 48.0,
        height: 190,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: items.map((item) {
            final row = _map(item);
            final sales = _num(row['sales']);
            final orders = row['orders'] ?? 0;
            final height = maxValue == 0
                ? 2.0
                : (sales / maxValue * 115).clamp(2.0, 115.0);

            return Expanded(
              child: Tooltip(
                message:
                    '${row['hour'] ?? '-'}시\n매출: ${_money(sales)}\n주문 수: $orders건',
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        height: height,
                        decoration: BoxDecoration(
                          color: blue,
                          borderRadius: BorderRadius.circular(5),
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        '${row['hour'] ?? '-'}시',
                        style: const TextStyle(color: muted, fontSize: 10),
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

  Widget _insightItem(int number, String content) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF2FF),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: blue,
                fontSize: 11,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                content,
                style: const TextStyle(color: ink, fontSize: 13, height: 1.6),
              ),
            ),
          ),
        ],
      ),
    );
  }


  Widget _buildContent() {
    final sales = _map(_report['sales']);
    final menus = _map(_report['menus']);
    final patterns = _map(_report['patterns']);
    final reviews = _map(_report['reviews']);

    final daily = _list(sales['daily']);
    final top = _list(menus['top']);
    final low = _list(menus['low']);
    final hourly = _list(patterns['hourly']);
    final sentiment = _map(reviews['sentiment_counts']);

    final peakDay = daily.isEmpty
        ? <String, dynamic>{}
        : daily
              .map((e) => _map(e))
              .reduce((a, b) => _num(a['sales']) >= _num(b['sales']) ? a : b);

    final peakHour = hourly.isEmpty
        ? <String, dynamic>{}
        : hourly
              .map((e) => _map(e))
              .reduce((a, b) => _num(a['sales']) >= _num(b['sales']) ? a : b);

    final salesChange = _num(sales['sales_change_percent']);
    final negativeReviews = _num(sentiment['negative']).toInt();

    final start = _date(_report['period_start']?.toString());
    final end = _date(_report['period_end']?.toString());

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        // 주간 매출 요약
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('주간 매출 요약', subtitle: '$start ~ $end'),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _metric('주간 총매출', _money(sales['total_sales'])),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metric('총 주문 수', '${sales['order_count'] ?? 0}건'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _metric('객단가', _money(sales['average_ticket'])),
              const Divider(height: 26, color: line),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '전주 대비 매출',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                        const SizedBox(height: 5),
                        _changeText(
                          sales['sales_change_amount'],
                          sales['sales_change_percent'],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          '전주 대비 주문',
                          style: TextStyle(color: muted, fontSize: 12),
                        ),
                        const SizedBox(height: 5),
                        _changeText(
                          sales['order_change_amount'],
                          sales['order_change_percent'],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // 월요일~일요일 매출 및 주문 그래프
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('요일별 매출 및 주문', subtitle: '월요일부터 일요일까지'),
              if (daily.isEmpty)
                const Text('일별 매출 데이터가 없습니다.', style: TextStyle(color: muted))
              else
                _dailyChart(daily),
            ],
          ),
        ),

        // 메뉴 판매 분석
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle(
                '메뉴 판매 분석',
                subtitle: '판매 수량 기준 상위 5개 메뉴와 하위 5개 메뉴',
              ),
              const Text(
                '많이 팔린 메뉴',
                style: TextStyle(color: Colors.green, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              _menuRows(top),
              const Divider(height: 22, color: line),
              const Text(
                '적게 팔린 메뉴',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              _menuRows(low),
            ],
          ),
        ),

        // 시간대별 매출 및 주문 그래프
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('시간대별 매출 및 주문', subtitle: '시간대에 따른 매출 및 주문 현황'),
              _hourlyRows(hourly),
            ],
          ),
        ),

        // 고객 리뷰 요약
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('고객 리뷰 요약'),
              Row(
                children: [
                  Expanded(
                    child: _metric(
                      '누적 평균 평점',
                      reviews['cumulative_average_rating'] == null
                          ? '-'
                          : '${_num(reviews['cumulative_average_rating']).toStringAsFixed(1)}점',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metric(
                      '누적 리뷰 수',
                      '${reviews['cumulative_review_count'] ?? 0}건',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Expanded(
                    child: _metric(
                      '이번 주 신규 리뷰',
                      '${reviews['weekly_review_count'] ?? 0}건',
                    ),
                  ),
                ],
              ),
              if (_num(reviews['weekly_review_count']).toInt() == 0)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: Text(
                    '해당 기간에 새로 등록된 리뷰가 없습니다.',
                    style: TextStyle(color: muted, fontSize: 12),
                  ),
                )
              else ...[
                const Divider(height: 26, color: line),
                Row(
                  children: [
                    Expanded(
                      child: _metric('긍정', '${sentiment['positive'] ?? 0}건'),
                    ),
                    Expanded(
                      child: _metric('중립', '${sentiment['neutral'] ?? 0}건'),
                    ),
                    Expanded(
                      child: _metric('부정', '${sentiment['negative'] ?? 0}건'),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        // 주간 요약 인사이트
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('주간 요약 인사이트'),
              _insightItem(
                1,
                salesChange > 0
                    ? '전주보다 매출이 ${salesChange.toStringAsFixed(1)}% 증가했습니다.'
                    : salesChange < 0
                    ? '전주보다 매출이 ${salesChange.abs().toStringAsFixed(1)}% 감소했습니다.'
                    : '전주와 매출이 비슷한 수준입니다.',
              ),
              if (peakDay.isNotEmpty)
                _insightItem(
                  2,
                  '매출이 가장 높았던 날은 ${_date(peakDay['date']?.toString())}이며, ${_money(peakDay['sales'])}의 매출을 기록했습니다.',
                ),
              if (peakHour.isNotEmpty)
                _insightItem(
                  3,
                  '매출이 가장 높았던 시간대는 ${peakHour['hour']}시입니다. 해당 시간대 매출은 ${_money(peakHour['sales'])}, 주문은 ${peakHour['orders'] ?? 0}건입니다.',
                ),
            ],
          ),
        ),

        // 다음 주를 위한 인사이트
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('다음 주를 위한 인사이트'),
              _insightItem(
                1,
                salesChange > 0
                    ? '매출이 전주보다 증가했습니다. 다음 주에도 매출 흐름을 확인해 보세요.'
                    : salesChange < 0
                    ? '매출이 전주보다 감소했습니다. 요일별·시간대별 매출 변화를 살펴보고 운영 상황을 점검해 보세요.'
                    : '전주와 매출이 비슷합니다. 요일별·시간대별 판매 흐름을 지속적으로 확인해 보세요.',
              ),
              if (peakHour.isNotEmpty)
                _insightItem(
                  2,
                  '매출이 집중된 ${peakHour['hour']}시 시간대에 맞춰 주요 메뉴 재료와 사전 준비 상태를 점검해 보세요.',
                ),
              if (reviews['status']?.toString() == 'AVAILABLE' &&
                  negativeReviews > 0)
                _insightItem(
                  3,
                  '이번 주 부정 리뷰가 ${negativeReviews}건 있습니다. 리뷰 내용을 확인해 개선이 필요한 부분을 점검해 보세요.',
                ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      '주간 운영 리포트',
                      style: TextStyle(
                        color: ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(-1, 0.25),
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.chevron_left, color: ink),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(1, 0.25),
                    child: IconButton(
                      tooltip: '리포트 새로고침',
                      onPressed: (_loading || _refreshing) ? null : _loadReport,
                      icon: _refreshing
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh, color: ink),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              '주간 리포트를 불러오지 못했습니다.',
                              style: TextStyle(color: ink),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 12),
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
          ],
        ),
      ),
    );
  }
}

class MonthlyReportScreen extends StatefulWidget {
  final int storeId;
  final BusinessDataService businessService;

  const MonthlyReportScreen({
    super.key,
    required this.storeId,
    required this.businessService,
  });

  @override
  State<MonthlyReportScreen> createState() => _MonthlyReportScreenState();
}

class _MonthlyReportScreenState extends State<MonthlyReportScreen> {
  bool _loading = true;
  bool _refreshing = false;
  String? _error;
  Map<String, dynamic> _report = {};

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  Future<void> _loadReport() async {
    final hasReport = _report.isNotEmpty;

    setState(() {
      _loading = !hasReport;
      _refreshing = hasReport;
      _error = null;
    });

    try {
      final result = await widget.businessService.getMonthlyReport(
        widget.storeId,
      );

      if (!mounted) return;
      setState(() {
        _report = result;
        _loading = false;
        _refreshing = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _refreshing = false;
        if (!hasReport) _error = e.toString();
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
      (m) => '${m[1]},',
    );
    return '${number < 0 ? '-' : ''}₩$formatted';
  }

  String _date(String? value) {
    if (value == null || value.isEmpty) return '-';
    final d = DateTime.tryParse(value);
    if (d == null) return value;
    return '${d.month}.${d.day}';
  }

  Widget _card({required Widget child}) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: child,
    );
  }

  Widget _sectionTitle(String title, {String? subtitle}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: ink,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle, style: const TextStyle(color: muted, fontSize: 12)),
          ],
        ],
      ),
    );
  }

  Widget _metric(String label, String value, {String? detail}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: muted, fontSize: 12)),
        const SizedBox(height: 7),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (detail != null) ...[
          const SizedBox(height: 5),
          Text(detail, style: const TextStyle(color: muted, fontSize: 11)),
        ],
      ],
    );
  }

  Widget _changeText(dynamic amount, dynamic percent) {
    final value = _num(amount);
    final rate = percent == null ? null : _num(percent);
    final positive = value >= 0;
    final color = positive ? const Color(0xFF15966A) : Colors.redAccent;
    final sign = positive ? '+' : '';

    return Text(
      '$sign${_money(value)}${rate == null ? '' : ' ($sign${rate.toStringAsFixed(1)}%)'}',
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
    );
  }

  Widget _barChart(
    List<dynamic> rows, {
    required String valueKey,
    required String labelKey,
    required String orderKey,
    required String unit,
    bool scroll = false,
  }) {
    if (rows.isEmpty) {
      return const Text(
        '분석할 데이터가 없습니다.',
        style: TextStyle(color: muted, fontSize: 12),
      );
    }

    final values = rows.map((e) => _num(_map(e)[valueKey])).toList();
    final maxValue = values.fold<double>(0, (a, b) => a > b ? a : b);

    final chart = SizedBox(
      height: 190,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(rows.length, (index) {
          final row = _map(rows[index]);
          final value = _num(row[valueKey]);
          final orders = row[orderKey] ?? 0;
          final rawLabel = row[labelKey]?.toString() ?? '-';
          final label = labelKey == 'date' ? _date(rawLabel) : rawLabel;

          final height = maxValue == 0
              ? 2.0
              : (value / maxValue * 115).clamp(2.0, 115.0).toDouble();

          return Expanded(
            child: Tooltip(
              message: '$rawLabel\n매출: ${_money(value)}\n주문 수: $orders건',
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 2),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (!scroll)
                      Text(
                        '${(value / 10000).toStringAsFixed(0)}만',
                        style: const TextStyle(color: muted, fontSize: 9),
                      ),
                    const SizedBox(height: 5),
                    Container(
                      height: height,
                      decoration: BoxDecoration(
                        color: blue,
                        borderRadius: BorderRadius.circular(5),
                      ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      label,
                      style: const TextStyle(
                        color: ink,
                        fontSize: 9,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );

    if (!scroll) return chart;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(width: rows.length * 38.0, child: chart),
    );
  }

  Widget _menuRows(List<dynamic> items) {
    if (items.isEmpty) {
      return const Text(
        '분석할 메뉴 데이터가 없습니다.',
        style: TextStyle(color: muted, fontSize: 12),
      );
    }

    return Column(
      children: items.map((item) {
        final menu = _map(item);
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  menu['menu_name']?.toString() ?? '-',
                  style: const TextStyle(
                    color: ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${menu['quantity'] ?? 0}개',
                style: const TextStyle(
                  color: blue,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                width: 90,
                child: Text(
                  _money(menu['revenue']),
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: muted, fontSize: 12),
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _insightItem(int index, String title, String detail) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EDF3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 25,
                height: 25,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF2FF),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '$index',
                  style: const TextStyle(
                    color: blue,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          Text(
            detail,
            style: const TextStyle(
              color: muted,
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _comparisonPanel(
    String title,
    String leftLabel,
    Map<String, dynamic> left,
    String rightLabel,
    Map<String, dynamic> right, {
    String? note,
  }) {
    Widget group(String label, Map<String, dynamic> data) {
      final ratio = _map(data['temperature_ratio']);
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(
              color: ink, fontSize: 12, fontWeight: FontWeight.w700,
            )),
            const SizedBox(height: 8),
            Text(_money(data['avg_daily_sales']), style: const TextStyle(
              color: blue, fontSize: 16, fontWeight: FontWeight.w800,
            )),
            Text('일평균 매출 · ${data['sample_days'] ?? 0}일',
              style: const TextStyle(color: muted, fontSize: 10)),
            const SizedBox(height: 5),
            Text('주문 ${_num(data['avg_daily_orders']).toStringAsFixed(1)}건',
              style: const TextStyle(color: muted, fontSize: 11)),
            Text('판매 ${_num(data['avg_daily_quantity']).toStringAsFixed(1)}개',
              style: const TextStyle(color: muted, fontSize: 11)),
            if (ratio.isNotEmpty) ...[
              const SizedBox(height: 5),
              Text('HOT ${ratio['HOT'] ?? 0}% · ICE ${ratio['ICE'] ?? 0}%',
                style: const TextStyle(color: muted, fontSize: 11)),
            ],
          ],
        ),
      );
    }

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionTitle(title),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              group(leftLabel, left),
              const SizedBox(width: 12),
              group(rightLabel, right),
            ],
          ),
          if (note != null) ...[
            const Divider(height: 22, color: line),
            Text(note, style: const TextStyle(
              color: muted, fontSize: 11, height: 1.5,
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildContent() {
    final sales = _map(_report['sales']);
    final menus = _map(_report['menus']);
    final patterns = _map(sales['patterns'] ?? _report['patterns']);
    final reviews = _map(_report['reviews']);
    final sentiment = _map(reviews['sentiment_counts']);
    final weather = _map(_report['weather']);
    final calendar = _map(_report['calendar']);
    final forecast = _map(_report['forecast']);

    final daily = _list(sales['daily']);
    final weekday = _list(patterns['weekday']);
    final hourly = _list(patterns['hourly']);
    final top = _list(menus['top']);
    final low = _list(menus['low']);
    final insights = _list(_report['insights']).where((item) {
      final title = _map(item)['title']?.toString() ?? '';
      return !title.contains('기간 매출') && !title.contains('공휴일 매출');
    }).toList();
    final academicComparisons = _map(calendar['academic_comparisons']);
    final holidayComparison = _map(calendar['holiday_comparison']);
    final hasAcademicAnalysis = academicComparisons.entries.any((entry) {
      final type = entry.key.toString();
      final status = _map(entry.value)['status'];
      return (type == 'exam' || type == 'vacation') && status == 'AVAILABLE';
    });
    final hasCalendarAnalysis = hasAcademicAnalysis ||
        holidayComparison['status'] == 'AVAILABLE';
    final temperature = _map(weather['temperature_comparison']);
    final highTemp = _map(temperature['high_temperature']);
    final lowTemp = _map(temperature['low_temperature']);


    final year = _report['year'] ?? '';
    final month = _report['month'] ?? '';
    final reviewCount = _num(reviews['review_count']).toInt();

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
      children: [
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('월간 매출 요약', subtitle: '$year년 $month월'),
              Row(
                children: [
                  Expanded(
                    child: _metric('월간 총매출', _money(sales['total_sales'])),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _metric('총 주문 수', '${sales['order_count'] ?? 0}건'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _metric('객단가', _money(sales['average_ticket'])),
              const Divider(height: 26, color: line),
              const Text(
                '전월 대비 매출',
                style: TextStyle(color: muted, fontSize: 12),
              ),
              const SizedBox(height: 5),
              _changeText(
                _num(sales['total_sales']) -
                    _num(sales['previous_month_sales']),
                sales['sales_change_percent'],
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '전월 대비 주문 수',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  ),
                  Text(
                    '${_num(sales['order_change_percent']) >= 0 ? '+' : ''}${_num(sales['order_change_percent']).toStringAsFixed(1)}%',
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                '매출 집계일 ${sales['recorded_sales_days'] ?? 0}일',
                style: const TextStyle(color: muted, fontSize: 11),
              ),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('일별 매출 추이', subtitle: '날짜별 매출과 주문 수'),
              _barChart(
                daily,
                valueKey: 'sales',
                labelKey: 'date',
                orderKey: 'orders',
                unit: '일',
                scroll: true,
              ),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('메뉴 판매 분석', subtitle: '판매 수량 기준 상위 5개와 하위 5개'),
              const Text(
                '많이 팔린 메뉴',
                style: TextStyle(color: Colors.green, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              _menuRows(top),
              const Divider(height: 22, color: line),
              const Text(
                '적게 팔린 메뉴',
                style: TextStyle(color: Colors.red, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 5),
              _menuRows(low),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('요일별 매출', subtitle: '요일별 매출과 주문 수'),
              _barChart(
                weekday,
                valueKey: 'sales',
                labelKey: 'weekday',
                orderKey: 'orders',
                unit: '요일',
              ),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('시간대별 매출', subtitle: '오전 8시부터 오후 9시까지'),
              _barChart(
                hourly,
                valueKey: 'sales',
                labelKey: 'hour',
                orderKey: 'orders',
                unit: '시',
                scroll: true,
              ),
            ],
          ),
        ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('고객 리뷰 분석'),
              Row(
                children: [
                  Expanded(child: _metric('월간 리뷰 수', '$reviewCount건')),
                  Expanded(
                    child: _metric(
                      '평균 평점',
                      reviews['average_rating'] == null
                          ? '-'
                          : '${_num(reviews['average_rating']).toStringAsFixed(1)}점',
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: line),
              Row(
                children: [
                  Expanded(
                    child: _metric('긍정', '${sentiment['positive'] ?? 0}건'),
                  ),
                  Expanded(
                    child: _metric('중립', '${sentiment['neutral'] ?? 0}건'),
                  ),
                  Expanded(
                    child: _metric('부정', '${sentiment['negative'] ?? 0}건'),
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
              _sectionTitle('기온별 인기 메뉴'),
              if (weather['status']?.toString() != 'AVAILABLE')
                const Text(
                  '분석 가능한 날씨 데이터가 없습니다.',
                  style: TextStyle(color: muted, fontSize: 12),
                )
              else ...[
                Text(
                  '고온일 · 기준 ${_num(temperature['threshold_celsius']).toStringAsFixed(1)}℃ 이상',
                  style: const TextStyle(
                    color: ink, fontSize: 13, fontWeight: FontWeight.w700,
                  ),
                ),
                if (highTemp['status'] != 'AVAILABLE' ||
                    _list(highTemp['top_menus']).isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 7),
                    child: Text(
                      '고온일 메뉴 판매 데이터가 부족합니다.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      '관측 ${highTemp['sample_days']}일 · 일평균 판매량',
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ),
                  ..._list(highTemp['top_menus']).map((item) {
                    final menu = _map(item);
                    return Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        '${menu['name'] ?? '-'} · ${_num(menu['avg_daily_quantity']).toStringAsFixed(1)}개/일',
                        style: const TextStyle(color: ink, fontSize: 12),
                      ),
                    );
                  }),
                ],
                const Divider(height: 24, color: line),
                const Text(
                  '저온일',
                  style: TextStyle(
                    color: ink, fontSize: 13, fontWeight: FontWeight.w700,
                  ),
                ),
                if (lowTemp['status'] != 'AVAILABLE' ||
                    _list(lowTemp['top_menus']).isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 7),
                    child: Text(
                      '저온일 메뉴 판매 데이터가 부족합니다.',
                      style: TextStyle(color: muted, fontSize: 12),
                    ),
                  )
                else ...[
                  Padding(
                    padding: const EdgeInsets.only(top: 7),
                    child: Text(
                      '관측 ${lowTemp['sample_days']}일 · 일평균 판매량',
                      style: const TextStyle(color: muted, fontSize: 11),
                    ),
                  ),
                  ..._list(lowTemp['top_menus']).map((item) {
                    final menu = _map(item);
                    return Padding(
                      padding: const EdgeInsets.only(top: 7),
                      child: Text(
                        '${menu['name'] ?? '-'} · ${_num(menu['avg_daily_quantity']).toStringAsFixed(1)}개/일',
                        style: const TextStyle(color: ink, fontSize: 12),
                      ),
                    );
                  }),
                ],
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text(
                    '기온 구분은 해당 월 관측 평균기온의 중앙값을 기준으로 합니다.',
                    style: TextStyle(color: muted, fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
        ),

        if (hasCalendarAnalysis)
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _sectionTitle('일정 기반 매출 분석'),

                if (hasAcademicAnalysis ||
                    holidayComparison['status'] == 'AVAILABLE') ...[
                  const Text(
                    '이번 달 실제 분석',
                    style: TextStyle(
                      color: ink,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 9),
                ],

                ...academicComparisons.entries
                    .where((entry) {
                      final type = entry.key.toString();
                      final status = _map(entry.value)['status'];
                      return (type == 'exam' || type == 'vacation') &&
                          status == 'AVAILABLE';
                    })
                    .map((entry) {
                      final type = entry.key.toString();
                      final result = _map(entry.value);
                      final event = _map(result['event']);
                      final menus = _list(event['top_menus']);
                      final label = type == 'exam' ? '시험 기간' : '방학 기간';

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 13),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              label,
                              style: const TextStyle(
                                color: ink,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '일평균 매출 ${_money(event['avg_daily_sales'])} · '
                              '일반 영업일 대비 '
                              '${_num(event['sales_change_percent']).toStringAsFixed(1)}% · '
                              '${event['sample_days'] ?? 0}일 분석',
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                            if (menus.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              ...menus.take(3).map((menu) {
                                final row = _map(menu);
                                return Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                    '· ${row['name'] ?? '-'} '
                                    '${_num(row['avg_daily_quantity']).toStringAsFixed(1)}개/일',
                                    style: const TextStyle(
                                      color: ink,
                                      fontSize: 11,
                                    ),
                                  ),
                                );
                              }),
                            ],
                          ],
                        ),
                      );
                    }),

                if (holidayComparison['status'] == 'AVAILABLE') ...[
                  Builder(
                    builder: (context) {
                      final event = _map(holidayComparison['event']);
                      final menus = _list(event['top_menus']);
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '공휴일',
                            style: TextStyle(
                              color: ink,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '일평균 매출 ${_money(event['avg_daily_sales'])} · '
                            '일반 영업일 대비 '
                            '${_num(event['sales_change_percent']).toStringAsFixed(1)}% · '
                            '${event['sample_days'] ?? 0}일 분석',
                            style: const TextStyle(
                              color: muted,
                              fontSize: 11,
                            ),
                          ),
                          ...menus.take(3).map((menu) {
                            final row = _map(menu);
                            return Padding(
                              padding: const EdgeInsets.only(top: 3),
                              child: Text(
                                '· ${row['name'] ?? '-'} '
                                '${_num(row['avg_daily_quantity']).toStringAsFixed(1)}개/일',
                                style: const TextStyle(
                                  color: ink,
                                  fontSize: 11,
                                ),
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),
                ],

              ],
            ),
          ),

        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _sectionTitle('월간 종합 인사이트'),
              if (insights.isEmpty)
                const Text(
                  '제공된 종합 인사이트가 없습니다.',
                  style: TextStyle(color: muted, fontSize: 12),
                )
              else
                ...List.generate(insights.length, (index) {
                  final item = _map(insights[index]);
                  return _insightItem(
                    index + 1,
                    item['title']?.toString() ?? '-',
                    item['detail']?.toString() ?? '-',
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 76,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 10),
                    child: Text(
                      '월간 운영 리포트',
                      style: TextStyle(
                        color: ink,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.arrow_back_ios_new, color: ink),
                    ),
                  ),
                  Align(
                    alignment: const Alignment(1, 0.25),
                    child: IconButton(
                      tooltip: '리포트 새로고침',
                      onPressed: _refreshing ? null : _loadReport,
                      icon: _refreshing
                          ? const SizedBox(
                              width: 19,
                              height: 19,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.refresh, color: ink),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '월간 리포트를 불러오지 못했습니다.\n$_error',
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: muted),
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
          ],
        ),
      ),
    );
  }
}

class ChatbotSheet extends StatefulWidget {
  final ValueChanged<int> onNavigate;
  final int? storeId;
  final String token;

  const ChatbotSheet({
    super.key,
    required this.onNavigate,
    required this.token,
    this.storeId,
  });

  @override
  State<ChatbotSheet> createState() => _ChatbotSheetState();
}

class _ChatbotSheetState extends State<ChatbotSheet> {
  late final BusinessDataService _dataService;

  final TextEditingController _questionController = TextEditingController();

  String? selectedCategory;
  String? selectedQuestion;
  String? selectedQuestionId;

  Future<Map<String, dynamic>>? _answerFuture;

  List<Map<String, dynamic>> _faqCategories = [];

  bool _faqLoading = true;
  String? _faqError;

  @override
  void initState() {
    super.initState();
    _dataService = BusinessDataService(token: widget.token);
    _loadFaqCategories();
  }

  // 서버에서 FAQ 카테고리와 질문 목록 가져오기
  Future<void> _loadFaqCategories() async {
    setState(() {
      _faqLoading = true;
      _faqError = null;
    });

    try {
      final result = await _dataService.getFaq();
      final rawCategories = result['categories'];

      if (rawCategories is! List) {
        throw Exception('FAQ 응답 형식이 올바르지 않습니다.');
      }

      final categories = rawCategories
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (!mounted) return;

      setState(() {
        _faqCategories = categories;
        _faqLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _faqError = e.toString();
        _faqLoading = false;
      });
    }
  }

  // 서버의 실제 FAQ 답변 가져오기
  Future<Map<String, dynamic>> _loadFaqAnswer(String questionId) async {
    return await _dataService.getFaqAnswer(questionId, storeId: widget.storeId);
  }

  // 기존 자유 질문 기능 유지
  Future<Map<String, dynamic>> _loadFreeformAnswer(String question) async {
    final answer = await _dataService.askChatbot(
      question,
      storeId: widget.storeId,
    );

    return {'answer': answer};
  }

  // 카테고리별 아이콘
  IconData _categoryIcon(String category) {
    switch (category) {
      case '이번 달 매출':
        return Icons.bar_chart_rounded;
      case '매출 예측':
        return Icons.auto_awesome_rounded;
      case '메뉴 분석':
        return Icons.storefront_outlined;
      case '재고 관리':
        return Icons.inventory_2_outlined;
      case '고객 리뷰':
        return Icons.rate_review_outlined;
      case '주변 상권 분석':
        return Icons.location_on_outlined;
      default:
        return Icons.help_outline_rounded;
    }
  }

  Map<String, dynamic>? _selectedCategoryData() {
    for (final category in _faqCategories) {
      if (category['category']?.toString() == selectedCategory) {
        return category;
      }
    }
    return null;
  }

  // FAQ 질문 선택
  void _selectFaqQuestion(Map<String, dynamic> question) {
    final questionId = question['id']?.toString() ?? '';
    final questionText = question['question']?.toString() ?? '';

    if (questionId.isEmpty || questionText.isEmpty) return;

    setState(() {
      selectedQuestion = questionText;
      selectedQuestionId = questionId;
      _answerFuture = _loadFaqAnswer(questionId);
    });
  }

  // 자유 질문 전송
  void _sendFreeformQuestion() {
    final question = _questionController.text.trim();

    if (question.isEmpty) return;

    setState(() {
      selectedQuestion = question;
      selectedQuestionId = null;
      _answerFuture = _loadFreeformAnswer(question);
    });

    _questionController.clear();
  }

  @override
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final height = MediaQuery.of(context).size.height;

    return Container(
      height: height * 0.84,
      decoration: const BoxDecoration(
        color: Color(0xFFF6F9FE),
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          const SizedBox(height: 8),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFCDD5E0),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 12, 12, 13),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(bottom: BorderSide(color: line)),
            ),
            child: Row(
              children: [
                Container(
                  width: 35,
                  height: 35,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF4A96FF), Color(0xFF2676E8)],
                    ),
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI 경영비서',
                        style: TextStyle(
                          color: ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        '매장 운영에 필요한 정보를 빠르게 확인해 보세요.',
                        style: TextStyle(color: muted, fontSize: 9),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                  style: IconButton.styleFrom(
                    backgroundColor: const Color(0xFFF0F3F7),
                    foregroundColor: muted,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(14, 15, 14, 24),
              child: selectedQuestion == null
                  ? _buildQuestionView()
                  : _buildAnswerView(),
            ),
          ),
        ],
      ),
    );
  }

  // 카테고리 목록
  Widget _buildCategoryList() {
    if (_faqLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }

    if (_faqError != null) {
      return Column(
        children: [
          Text(
            '질문 목록을 불러오지 못했습니다.\n$_faqError',
            style: const TextStyle(color: muted, fontSize: 11, height: 1.6),
          ),
          TextButton(
            onPressed: _loadFaqCategories,
            child: const Text('다시 불러오기'),
          ),
        ],
      );
    }

    if (_faqCategories.isEmpty) {
      return const Text(
        '등록된 질문이 없습니다.',
        style: TextStyle(color: muted, fontSize: 11),
      );
    }

    return Column(
      children: _faqCategories.map((category) {
        final name = category['category']?.toString() ?? '';

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                setState(() {
                  selectedCategory = name;
                });
              },
              style: OutlinedButton.styleFrom(
                alignment: Alignment.centerLeft,
                backgroundColor: Colors.white,
                foregroundColor: ink,
                side: const BorderSide(color: Color(0xFFDDE7F5)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 15,
                ),
              ),
              child: Row(
                children: [
                  Icon(_categoryIcon(name), color: blue, size: 19),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      name,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right_rounded,
                    color: muted,
                    size: 18,
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  // 선택한 카테고리의 실제 서버 질문 목록
  Widget _buildFaqQuestionList() {
    final category = _selectedCategoryData();
    final rawQuestions = category?['questions'];

    final questionItems = rawQuestions is List
        ? rawQuestions
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];

    if (questionItems.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 15),
        child: Text(
          '등록된 질문이 없습니다.',
          style: TextStyle(color: muted, fontSize: 11),
        ),
      );
    }

    return Column(
      children: questionItems.map((question) {
        final questionText = question['question']?.toString() ?? '';

        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(13),
            child: InkWell(
              onTap: () => _selectFaqQuestion(question),
              borderRadius: BorderRadius.circular(13),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: line),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        questionText,
                        style: const TextStyle(
                          fontSize: 11,
                          color: ink,
                          height: 1.4,
                        ),
                      ),
                    ),
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Color(0xFFADB8C8),
                      size: 18,
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuestionView() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bubble('안녕하세요! 매출, 메뉴, 재고 등 궁금한 내용을 선택해 주세요.', isBot: true),
        const SizedBox(height: 18),

        if (selectedCategory == null) ...[
          const Text(
            '무엇이 궁금하세요?',
            style: TextStyle(
              color: muted,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          _buildCategoryList(),
        ] else ...[
          Row(
            children: [
              const Text(
                '자주 묻는 질문',
                style: TextStyle(
                  color: ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () {
                  setState(() {
                    selectedCategory = null;
                  });
                },
                child: const Text('카테고리 변경', style: TextStyle(fontSize: 10)),
              ),
            ],
          ),
          const SizedBox(height: 5),
          _buildFaqQuestionList(),
        ],

        const SizedBox(height: 18),
        const Divider(color: line),
        const SizedBox(height: 10),
        const Text(
          '다른 질문도 직접 물어보세요',
          style: TextStyle(
            color: ink,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),

        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: TextField(
                controller: _questionController,
                minLines: 1,
                maxLines: 3,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendFreeformQuestion(),
                decoration: InputDecoration(
                  hintText: '궁금한 내용을 입력해 주세요',
                  filled: true,
                  fillColor: Colors.white,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: line),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: const BorderSide(color: line),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            IconButton.filled(
              onPressed: _sendFreeformQuestion,
              icon: const Icon(Icons.send_rounded),
              style: IconButton.styleFrom(
                backgroundColor: blue,
                foregroundColor: Colors.white,
              ),
              tooltip: '질문 보내기',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAnswerView() {
    final question = selectedQuestion!;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bubble('안녕하세요! 매출, 메뉴, 재고 등 궁금한 내용을 선택해 주세요.', isBot: true),
        const SizedBox(height: 14),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            constraints: const BoxConstraints(maxWidth: 300),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: blue,
              borderRadius: BorderRadius.circular(16)
                  .copyWith(bottomRight: const Radius.circular(5)),
            ),
            child: Text(
              question,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                height: 1.4,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 25,
              height: 25,
              decoration: BoxDecoration(
                color: blue,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.auto_awesome_rounded,
                color: Colors.white,
                size: 15,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: line),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: FutureBuilder<Map<String, dynamic>>(
                  future: _answerFuture,
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Padding(
                        padding: EdgeInsets.all(8),
                        child: Center(
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return Text(
                        '답변을 불러오지 못했습니다.\n${snapshot.error}',
                        style: const TextStyle(
                          color: muted,
                          fontSize: 12,
                          height: 1.7,
                        ),
                      );
                    }

                    final result = snapshot.data ?? {};
                    final answer =
                        result['answer']?.toString() ?? '답변을 받지 못했습니다.';

                    final rawDestination = result['destination'];
                    final destination = rawDestination is int
                        ? rawDestination
                        : int.tryParse(rawDestination?.toString() ?? '');

                    final destinationName = result['destination_name']
                        ?.toString();

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          answer,
                          style: const TextStyle(
                            color: ink,
                            fontSize: 12,
                            height: 1.7,
                          ),
                        ),

                        if (destination != null &&
                            destination >= 0 &&
                            destination <= 4) ...[
                          const SizedBox(height: 13),
                          const Divider(height: 1, color: line),
                          const SizedBox(height: 8),
                          InkWell(
                            onTap: () {
                              Navigator.pop(context);
                              widget.onNavigate(destination);
                            },
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    destinationName == null
                                        ? '관련 분석 확인하기'
                                        : '$destinationName 화면 확인하기',
                                    style: const TextStyle(
                                      color: blue,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const Icon(
                                  Icons.arrow_forward_rounded,
                                  color: blue,
                                  size: 17,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Center(
          child: Wrap(
            spacing: 8,
            children: [
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    selectedQuestion = null;
                    selectedQuestionId = null;
                    _answerFuture = null;
                  });
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: line),
                  foregroundColor: muted,
                  shape: const StadiumBorder(),
                ),
                child: const Text('다른 질문 보기', style: TextStyle(fontSize: 10)),
              ),
              OutlinedButton(
                onPressed: () {
                  setState(() {
                    selectedQuestion = null;
                    selectedQuestionId = null;
                    _answerFuture = null;
                    selectedCategory = null;
                  });
                },
                style: OutlinedButton.styleFrom(
                  backgroundColor: Colors.white,
                  side: const BorderSide(color: line),
                  foregroundColor: muted,
                  shape: const StadiumBorder(),
                ),
                child: const Text('처음으로', style: TextStyle(fontSize: 10)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bubble(String text, {required bool isBot}) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      constraints: const BoxConstraints(maxWidth: 310),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: line),
        borderRadius: BorderRadius.circular(15)
            .copyWith(bottomLeft: const Radius.circular(5)),
      ),
      child: Text(
        text,
        style: const TextStyle(color: muted, fontSize: 11, height: 1.6),
      ),
    ),
  );
}

class LegendLinePainter extends CustomPainter {
  final Color color;
  final bool dashed;

  LegendLinePainter({required this.color, required this.dashed});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    if (dashed) {
      const dashWidth = 4.0;
      const gap = 3.0;
      double x = 0;

      while (x < size.width) {
        canvas.drawLine(
          Offset(x, size.height / 2),
          Offset((x + dashWidth).clamp(0.0, size.width), size.height / 2),
          paint,
        );
        x += dashWidth + gap;
      }
    } else {
      canvas.drawLine(
        Offset(0, size.height / 2),
        Offset(size.width, size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant LegendLinePainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.dashed != dashed;
  }
}

class WeeklySalesPainter extends CustomPainter {
  final List<double?> actual;
  final List<double?> forecast;
  final int todayIndex;
  final int hoveredIndex;

  WeeklySalesPainter({
    required this.actual,
    required this.forecast,
    required this.todayIndex,
    required this.hoveredIndex,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const actualColor = Color(0xFF3978D5);
    const forecastColor = Color(0xFFF59E0B);

    const left = 8.0;
    const right = 8.0;
    const top = 12.0;
    const bottom = 12.0;

    final chartWidth = size.width - left - right;
    final chartHeight = size.height - top - bottom;

    if (chartWidth <= 0 || chartHeight <= 0) return;

    final allValues = [
      ...actual.whereType<double>(),
      ...forecast.whereType<double>(),
    ];

    final maxValue = allValues.isEmpty
        ? 1.0
        : allValues.reduce((a, b) => a > b ? a : b);

    final scaleMax = maxValue <= 0 ? 1.0 : maxValue * 1.15;

    Offset pointAt(int index, double value) {
      final x = left + chartWidth * index / 6;
      final y = top + chartHeight * (1 - value / scaleMax);
      return Offset(x, y);
    }

    final gridPaint = Paint()
      ..color = const Color(0xFFEAEFF5)
      ..strokeWidth = 1;

    for (var i = 0; i < 4; i++) {
      final y = top + chartHeight * i / 3;
      canvas.drawLine(
        Offset(left, y),
        Offset(size.width - right, y),
        gridPaint,
      );
    }

    if (hoveredIndex >= 0 && hoveredIndex < 7) {
      final x = left + chartWidth * hoveredIndex / 6;

      final hoverPaint = Paint()
        ..color = const Color(0xFFB8C8DC)
        ..strokeWidth = 1;

      canvas.drawLine(
        Offset(x, top),
        Offset(x, size.height - bottom),
        hoverPaint,
      );
    }

    void drawSeries(List<double?> values, Color color, {required bool dashed}) {
      final linePaint = Paint()
        ..color = color
        ..strokeWidth = 2.5
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      for (var i = 0; i < values.length - 1; i++) {
        final startValue = values[i];
        final endValue = values[i + 1];

        if (startValue == null || endValue == null) continue;

        final start = pointAt(i, startValue);
        final end = pointAt(i + 1, endValue);

        if (!dashed) {
          canvas.drawLine(start, end, linePaint);
        } else {
          final distance = (end - start).distance;
          const dashLength = 6.0;
          const gapLength = 4.0;

          var position = 0.0;

          while (position < distance) {
            final next = (position + dashLength).clamp(0.0, distance);

            final from = Offset(
              start.dx + (end.dx - start.dx) * position / distance,
              start.dy + (end.dy - start.dy) * position / distance,
            );

            final to = Offset(
              start.dx + (end.dx - start.dx) * next / distance,
              start.dy + (end.dy - start.dy) * next / distance,
            );

            canvas.drawLine(from, to, linePaint);
            position += dashLength + gapLength;
          }
        }
      }

      final dotPaint = Paint()
        ..color = color
        ..style = PaintingStyle.fill;

      for (var i = 0; i < values.length; i++) {
        final value = values[i];
        if (value == null) continue;

        canvas.drawCircle(pointAt(i, value), 3.5, dotPaint);
      }
    }

    drawSeries(forecast, forecastColor, dashed: true);

    drawSeries(actual, actualColor, dashed: false);
  }

  @override
  bool shouldRepaint(covariant WeeklySalesPainter oldDelegate) {
    return oldDelegate.actual != actual ||
        oldDelegate.forecast != forecast ||
        oldDelegate.todayIndex != todayIndex ||
        oldDelegate.hoveredIndex != hoveredIndex;
  }
}

class ReportArchiveScreen extends StatefulWidget {
  final int storeId;
  final BusinessDataService businessService;

  const ReportArchiveScreen({
    super.key,
    required this.storeId,
    required this.businessService,
  });

  @override
  State<ReportArchiveScreen> createState() => _ReportArchiveScreenState();
}

class _ReportArchiveScreenState extends State<ReportArchiveScreen> {
  String _period = '주간';
  int _selectedYear = 2026;
  int _selectedAnnualYear = 2025;
  int _selectedMonth = 9;

  final List<int> _years = [2024, 2025, 2026];

  final List<Map<String, String>> _weeks = [
    {'title': '1주차', 'date': '08.31 ~ 09.06'},
    {'title': '2주차', 'date': '09.07 ~ 09.13'},
    {'title': '3주차', 'date': '09.14 ~ 09.20'},
    {'title': '4주차', 'date': '09.21 ~ 09.27'},
    {'title': '5주차', 'date': '09.28 ~ 10.04'},
  ];

  void _openReport(String title, String description) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ReportArchiveDetailScreen(title: title, description: description),
      ),
    );
  }

  Widget _periodTab(String label) {
    final selected = _period == label;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _period = label;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? const Color(0xFFF1F1F1) : Colors.transparent,
            borderRadius: BorderRadius.circular(30),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: selected ? ink : muted,
              fontSize: 15,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          color: ink,
          fontSize: 17,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _dropdownBox({
    required int value,
    required List<int> items,
    required ValueChanged<int?> onChanged,
    required String suffix,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFD8D8D8)),
        borderRadius: BorderRadius.circular(30),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<int>(
          value: value,
          isExpanded: true,
          borderRadius: BorderRadius.circular(15),
          icon: const Icon(Icons.keyboard_arrow_down, color: muted),
          items: items.map((item) {
            return DropdownMenuItem<int>(
              value: item,
              child: Text(
                '$item$suffix',
                style: const TextStyle(color: ink, fontSize: 15),
              ),
            );
          }).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _weeklyCard(Map<String, String> week) {
    final title = '${_selectedMonth}월 ${week['title']}';

    return _reportCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: ink,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const Icon(Icons.chevron_right, color: muted, size: 23),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            week['date']!,
            style: const TextStyle(color: muted, fontSize: 13),
          ),
          const SizedBox(height: 5),
          const Text(
            '주간 매출 · 메뉴 판매 · 리뷰 · 운영 분석',
            style: TextStyle(color: muted, fontSize: 13),
          ),
        ],
      ),
      onTap: () => _openReport(
        '$_selectedYear년 $title 주간 리포트',
        '${week['date']} 기간의 매출과 매장 운영 현황입니다.',
      ),
    );
  }

  Widget _reportCard({required Widget child, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: line),
        ),
        child: child,
      ),
    );
  }

  Widget _monthlyCard() {
    return _reportCard(
      onTap: () => _openReport(
        '$_selectedYear년 $_selectedMonth월 월간 운영 리포트',
        '$_selectedMonth월 전체 매출과 메뉴, 고객 반응 및 경영 성과',
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _exampleBadge('리포트 예시', const Color(0xFFE5F2E5)),
          const SizedBox(height: 13),
          Text(
            '$_selectedYear년 $_selectedMonth월 월간 운영 리포트',
            style: const TextStyle(
              color: ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            '$_selectedMonth월 전체 매출과 메뉴, 고객 반응 및 경영 성과',
            style: const TextStyle(color: muted, fontSize: 14),
          ),
          const SizedBox(height: 18),
          const Align(
            alignment: Alignment.centerRight,
            child: Text(
              '리포트 보기  →',
              style: TextStyle(
                color: blue,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _yearlyCard() {
    return _reportCard(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AnnualReportScreen(
              storeId: widget.storeId,
              businessService: widget.businessService,
              year: _selectedAnnualYear,
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _exampleBadge('연간 결산', const Color(0xFFEDE4FA)),
          const SizedBox(height: 13),
          Text(
            '$_selectedYear년 연간 경영 결산',
            style: const TextStyle(
              color: ink,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            '연간 매출 · 월별 실적 · 메뉴 성과 · 운영 패턴',
            style: TextStyle(color: muted, fontSize: 14),
          ),
          const SizedBox(height: 18),
          const Align(
            alignment: Alignment.centerRight,
            child: Text(
              '리포트 보기  →',
              style: TextStyle(
                color: blue,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _exampleBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: muted,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),

      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Padding(
          padding: const EdgeInsets.only(top: 30),
          child: AppBar(
            toolbarHeight: 56,
            backgroundColor: const Color(0xFFFAFAFA),
            foregroundColor: ink,
            elevation: 0,
            title: const Text(
              '보고서',
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              '원하는 기간의 매장 운영 리포트를 확인하세요.',
              style: TextStyle(color: muted, fontSize: 15),
            ),
            const SizedBox(height: 18),
            Row(
              children: [_periodTab('주간'), _periodTab('월간'), _periodTab('연간')],
            ),
            const SizedBox(height: 22),

            if (_period == '주간') ...[
              _sectionTitle('조회할 월'),
              _dropdownBox(
                value: _selectedMonth,
                items: List.generate(12, (index) => index + 1),
                suffix: '월',
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedMonth = value);
                  }
                },
              ),
              const SizedBox(height: 18),
              _sectionTitle('$_selectedYear년 $_selectedMonth월 주간 리포트'),
              ..._weeks.map(_weeklyCard),
            ],

            if (_period == '월간') ...[
              _sectionTitle('조회할 연도 및 월'),
              Row(
                children: [
                  Expanded(
                    child: _dropdownBox(
                      value: _selectedYear,
                      items: _years,
                      suffix: '년',
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedYear = value);
                        }
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _dropdownBox(
                      value: _selectedMonth,
                      items: List.generate(12, (index) => index + 1),
                      suffix: '월',
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedMonth = value);
                        }
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _monthlyCard(),
            ],

            if (_period == '연간') ...[
              _sectionTitle('조회할 연도'),
              _dropdownBox(
                value: _selectedAnnualYear,
                items: _years,
                suffix: '년',
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedAnnualYear = value);
                  }
                },
              ),
              const SizedBox(height: 18),
              _yearlyCard(),
            ],
          ],
        ),
      ),
    );
  }
}

class ReportArchiveDetailScreen extends StatelessWidget {
  final String title;
  final String description;

  const ReportArchiveDetailScreen({
    super.key,
    required this.title,
    required this.description,
  });

  Widget _detailItem(String title, String value, String caption) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: ink,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(caption, style: const TextStyle(color: muted, fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFAFAFA),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(86),
        child: Padding(
          padding: const EdgeInsets.only(top: 30),
          child: AppBar(
            toolbarHeight: 56,
            title: const Text('운영 리포트'),
            backgroundColor: const Color(0xFFFAFAFA),
            foregroundColor: ink,
            elevation: 0,
          ),
        ),
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: ink,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              description,
              style: const TextStyle(color: muted, fontSize: 14),
            ),
            const SizedBox(height: 22),
            const Text(
              '주요 운영 지표',
              style: TextStyle(
                color: ink,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 13),
            _detailItem('총 매출', '₩4,285,000', '이전 기간 대비 8.5% 증가'),
            _detailItem('총 주문 수', '682건', '하루 평균 약 22건'),
            _detailItem('평균 객단가', '₩6,283', '주요 메뉴 판매 기준'),
            _detailItem('인기 메뉴', '아메리카노', '전체 메뉴 중 가장 높은 판매량'),
            _detailItem('고객 반응', '긍정 82%', '예시 리뷰 분석 결과'),
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFF0F5FF),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '운영 인사이트',
                    style: TextStyle(
                      color: ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    '인기 메뉴의 재고를 미리 확인하고, 주문이 많은 시간대에 맞춰 재료와 인력을 준비해 보세요.',
                    style: TextStyle(color: muted, fontSize: 13, height: 1.6),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 15),
          ],
        ),
      ),
    );
  }
}
