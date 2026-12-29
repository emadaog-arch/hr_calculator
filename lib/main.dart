import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StaffCalculatorApp());
}

/// الألوان الرئيسية للتطبيق (أزرق داكن وأبيض)
class AppColors {
  static const Color primaryDarkBlue = Color(0xFF0F2C59);
  static const Color secondaryBlue = Color(0xFF1D4E89);
  static const Color softBlueBackground = Color(0xFFEAF1FB);
  static const Color scaffoldBackground = Color(0xFFF5F7FA);
  static const Color cardWhite = Color(0xFFFFFFFF);
  static const Color textDark = Color(0xFF1E293B);
  static const Color textMuted = Color(0xFF64748B);
  static const Color borderLight = Color(0xFFE2E8F0);
  static const Color successGreen = Color(0xFF15803D);
  static const Color dangerRed = Color(0xFFDC2626);
  static const Color warningAmber = Color(0xFFD97706);
}

/// أنواع العمل الإضافي ومعامل كل نوع
enum OvertimeType {
  day(
    keyName: 'day',
    multiplier: 1.5,
    title: 'عمل إضافي نهاري / عادي',
    subtitle: 'المعامل = 1.5 ساعة لكل ساعة إضافية',
  ),
  nightOrHoliday(
    keyName: 'nightOrHoliday',
    multiplier: 2.0,
    title: 'عمل إضافي ليلي أو عطلة أسبوعية/رسمية',
    subtitle: 'المعامل = 2.0 ساعة لكل ساعة إضافية',
  );

  final String keyName;
  final double multiplier;
  final String title;
  final String subtitle;

  const OvertimeType({
    required this.keyName,
    required this.multiplier,
    required this.title,
    required this.subtitle,
  });

  static OvertimeType fromKey(String? key) {
    return OvertimeType.values.firstWhere(
      (e) => e.keyName == key,
      orElse: () => OvertimeType.day,
    );
  }
}

/// أنواع الإجازات المتاحة
enum LeaveType {
  annual(keyName: 'annual', label: 'اعتيادي', color: AppColors.secondaryBlue),
  casual(keyName: 'casual', label: 'عارضة', color: AppColors.warningAmber),
  sick(keyName: 'sick', label: 'مرضي', color: AppColors.dangerRed);

  final String keyName;
  final String label;
  final Color color;

  const LeaveType({
    required this.keyName,
    required this.label,
    required this.color,
  });

  static LeaveType fromKey(String? key) {
    return LeaveType.values.firstWhere(
      (e) => e.keyName == key,
      orElse: () => LeaveType.annual,
    );
  }
}

/// نموذج بيانات سجل الإجازة
class LeaveRecord {
  final String id;
  final LeaveType type;
  final double days;
  final String dateIso;

  LeaveRecord({
    required this.id,
    required this.type,
    required this.days,
    required this.dateIso,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.keyName,
        'days': days,
        'dateIso': dateIso,
      };

  factory LeaveRecord.fromJson(Map<String, dynamic> json) {
    return LeaveRecord(
      id: json['id'] as String,
      type: LeaveType.fromKey(json['type'] as String?),
      days: (json['days'] as num).toDouble(),
      dateIso: json['dateIso'] as String,
    );
  }
}

class StaffCalculatorApp extends StatelessWidget {
  const StaffCalculatorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'حاسبة شؤون العاملين',
      // ضبط اللغة العربية والاتجاه من اليمين إلى اليسار تلقائياً
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primaryDarkBlue,
          primary: AppColors.primaryDarkBlue,
          secondary: AppColors.secondaryBlue,
          surface: AppColors.cardWhite,
        ),
        scaffoldBackgroundColor: AppColors.scaffoldBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.primaryDarkBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: AppColors.scaffoldBackground,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.borderLight),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.borderLight),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(
              color: AppColors.primaryDarkBlue,
              width: 1.8,
            ),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryDarkBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            textStyle: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      home: const MainHomePage(),
    );
  }
}

class MainHomePage extends StatefulWidget {
  const MainHomePage({super.key});

  @override
  State<MainHomePage> createState() => _MainHomePageState();
}

class _MainHomePageState extends State<MainHomePage> {
  // واجهة التخزين المحلي الحديثة في shared_preferences
  final SharedPreferencesAsync _prefs = SharedPreferencesAsync();

  // مفاتيح الحفظ المحلي
  static const String _keySalary = 'monthly_salary';
  static const String _keyDailyHours = 'daily_hours';
  static const String _keyOvertimeHours = 'overtime_hours';
  static const String _keyOvertimeType = 'overtime_type';
  static const String _keyOvertimeCalculated = 'overtime_calculated';
  static const String _keyAnnualBalance = 'annual_leave_balance';
  static const String _keyLeaveRecords = 'leave_records_json';

  int _currentTabIndex = 0;
  bool _isLoading = true;

  // متحكمات النصوص لتبويب (حاسبة الإضافي)
  final TextEditingController _salaryController = TextEditingController();
  final TextEditingController _dailyHoursController =
      TextEditingController(text: '8');
  final TextEditingController _overtimeHoursController = TextEditingController();

  // بيانات حالة الإضافي
  OvertimeType _overtimeType = OvertimeType.day;
  bool _hasCalculatedOvertime = false;
  double _calculatedSalary = 0;
  double _calculatedHourlyRate = 0;
  double _calculatedOvertimeHours = 0;
  double _calculatedOvertimeAmount = 0;
  double _calculatedNetSalary = 0;

  // متحكمات وحالة تبويب (رصيد الإجازات)
  final TextEditingController _annualBalanceController =
      TextEditingController(text: '21');
  final TextEditingController _leaveDaysController = TextEditingController();
  LeaveType _selectedLeaveType = LeaveType.annual;
  double _annualBalance = 21;
  List<LeaveRecord> _leaveRecords = [];

  @override
  void initState() {
    super.initState();
    _loadSavedData();
  }

  @override
  void dispose() {
    _salaryController.dispose();
    _dailyHoursController.dispose();
    _overtimeHoursController.dispose();
    _annualBalanceController.dispose();
    _leaveDaysController.dispose();
    super.dispose();
  }

  /// تحويل الأرقام العربية والفواصل إلى أرقام إنجليزية صالحة للحساب
  double? _parseNumber(String rawText) {
    if (rawText.trim().isEmpty) return null;
    const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
    String normalized = rawText.trim();
    for (int i = 0; i < arabicDigits.length; i++) {
      normalized = normalized.replaceAll(arabicDigits[i], i.toString());
    }
    normalized = normalized.replaceAll('٫', '.').replaceAll(',', '.');
    return double.tryParse(normalized);
  }

  /// تنسيق الأرقام بشكل مقروء وإزالة الأصفار العشرية غير الضرورية
  String _formatNumber(double value, {int maxDecimals = 2}) {
    if (value.isNaN || value.isInfinite) return '0';
    final fixed = value.toStringAsFixed(maxDecimals);
    if (!fixed.contains('.')) return fixed;
    return fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// تنسيق التاريخ بصيغة YYYY/MM/DD
  String _formatDate(String iso) {
    final dt = DateTime.tryParse(iso);
    if (dt == null) return '';
    final y = dt.year.toString();
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }

  /// استرجاع جميع البيانات المحفوظة عند فتح التطبيق
  Future<void> _loadSavedData() async {
    try {
      final savedSalary = await _prefs.getDouble(_keySalary);
      final savedDailyHours = await _prefs.getDouble(_keyDailyHours);
      final savedOvertimeHours = await _prefs.getDouble(_keyOvertimeHours);
      final savedOvertimeType = await _prefs.getString(_keyOvertimeType);
      final savedCalculated =
          await _prefs.getBool(_keyOvertimeCalculated) ?? false;
      final savedAnnualBalance = await _prefs.getDouble(_keyAnnualBalance);
      final savedLeavesJson = await _prefs.getString(_keyLeaveRecords);

      if (savedSalary != null && savedSalary > 0) {
        _salaryController.text = _formatNumber(savedSalary);
      }

      if (savedDailyHours != null && savedDailyHours > 0) {
        _dailyHoursController.text = _formatNumber(savedDailyHours);
      } else {
        _dailyHoursController.text = '8';
      }

      if (savedOvertimeHours != null && savedOvertimeHours > 0) {
        _overtimeHoursController.text = _formatNumber(savedOvertimeHours);
      }

      _overtimeType = OvertimeType.fromKey(savedOvertimeType);

      if (savedCalculated && savedSalary != null && savedSalary > 0) {
        final daily = (savedDailyHours != null && savedDailyHours > 0)
            ? savedDailyHours
            : 8.0;
        final otHours = savedOvertimeHours ?? 0.0;
        final hourly = savedSalary / 30 / daily;
        final otAmount = otHours * hourly * _overtimeType.multiplier;

        _hasCalculatedOvertime = true;
        _calculatedSalary = savedSalary;
        _calculatedHourlyRate = hourly;
        _calculatedOvertimeHours = otHours;
        _calculatedOvertimeAmount = otAmount;
        _calculatedNetSalary = savedSalary + otAmount;
      }

      if (savedAnnualBalance != null && savedAnnualBalance >= 0) {
        _annualBalance = savedAnnualBalance;
        _annualBalanceController.text = _formatNumber(savedAnnualBalance);
      }

      if (savedLeavesJson != null && savedLeavesJson.isNotEmpty) {
        final List<dynamic> decoded = jsonDecode(savedLeavesJson) as List<dynamic>;
        _leaveRecords = decoded
            .map((item) => LeaveRecord.fromJson(item as Map<String, dynamic>))
            .toList();
      }
    } catch (_) {
      // في حال وجود خطأ في قراءة البيانات القديمة، يبدأ التطبيق بالقيم الافتراضية
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  /// حفظ مدخلات حاسبة الإضافي محلياً
  Future<void> _saveOvertimeData() async {
    final salary = _parseNumber(_salaryController.text) ?? 0;
    final dailyHours = _parseNumber(_dailyHoursController.text) ?? 8;
    final overtimeHours = _parseNumber(_overtimeHoursController.text) ?? 0;

    await _prefs.setDouble(_keySalary, salary);
    await _prefs.setDouble(_keyDailyHours, dailyHours);
    await _prefs.setDouble(_keyOvertimeHours, overtimeHours);
    await _prefs.setString(_keyOvertimeType, _overtimeType.keyName);
    await _prefs.setBool(_keyOvertimeCalculated, _hasCalculatedOvertime);
  }

  /// حفظ الرصيد السنوي وسجل الإجازات محلياً
  Future<void> _saveLeavesData() async {
    await _prefs.setDouble(_keyAnnualBalance, _annualBalance);
    final encoded = jsonEncode(_leaveRecords.map((e) => e.toJson()).toList());
    await _prefs.setString(_keyLeaveRecords, encoded);
  }

  /// حساب أجر الساعة الواحدة تلقائياً من الحقول الحالية
  double get _liveHourlyRate {
    final salary = _parseNumber(_salaryController.text) ?? 0;
    final dailyHours = _parseNumber(_dailyHoursController.text) ?? 0;
    if (salary <= 0 || dailyHours <= 0) return 0;
    return salary / 30 / dailyHours;
  }

  /// إجمالي أيام الإجازات المستنفدة
  double get _totalUsedLeaveDays =>
      _leaveRecords.fold(0.0, (sum, item) => sum + item.days);

  /// الرصيد المتبقي من الإجازات
  double get _remainingLeaveDays => _annualBalance - _totalUsedLeaveDays;

  /// إجمالي الأيام حسب نوع الإجازة
  double _usedDaysByType(LeaveType type) {
    return _leaveRecords
        .where((item) => item.type == type)
        .fold(0.0, (sum, item) => sum + item.days);
  }

  void _showSnackBar(String message, {Color? backgroundColor, SnackBarAction? action}) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: backgroundColor ?? AppColors.primaryDarkBlue,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        action: action,
      ),
    );
  }

  /// تنفيذ حساب المستحقات عند الضغط على الزر
  Future<void> _calculateOvertimeDues() async {
    FocusScope.of(context).unfocus();

    final salary = _parseNumber(_salaryController.text);
    final dailyHours = _parseNumber(_dailyHoursController.text);
    final overtimeHoursText = _overtimeHoursController.text.trim();
    final overtimeHours =
        overtimeHoursText.isEmpty ? 0.0 : _parseNumber(overtimeHoursText);

    if (salary == null || salary <= 0) {
      _showSnackBar(
        'يرجى إدخال الراتب الشهري برقم صحيح أكبر من صفر.',
        backgroundColor: AppColors.dangerRed,
      );
      return;
    }

    if (dailyHours == null || dailyHours <= 0 || dailyHours > 24) {
      _showSnackBar(
        'يرجى إدخال عدد ساعات عمل يومية صحيح (من 1 إلى 24).',
        backgroundColor: AppColors.dangerRed,
      );
      return;
    }

    if (overtimeHours == null || overtimeHours < 0) {
      _showSnackBar(
        'يرجى إدخال عدد ساعات إضافي صحيح (مثل 1.5 أو 2.25).',
        backgroundColor: AppColors.dangerRed,
      );
      return;
    }

    final hourlyRate = salary / 30 / dailyHours;
    final overtimeAmount =
        overtimeHours * hourlyRate * _overtimeType.multiplier;
    final netSalary = salary + overtimeAmount;

    setState(() {
      _hasCalculatedOvertime = true;
      _calculatedSalary = salary;
      _calculatedHourlyRate = hourlyRate;
      _calculatedOvertimeHours = overtimeHours;
      _calculatedOvertimeAmount = overtimeAmount;
      _calculatedNetSalary = netSalary;
    });

    await _saveOvertimeData();
  }

  /// إضافة سجل إجازة جديد
  Future<void> _addLeaveRecord() async {
    FocusScope.of(context).unfocus();

    final days = _parseNumber(_leaveDaysController.text);
    if (days == null || days <= 0) {
      _showSnackBar(
        'يرجى إدخال عدد أيام صحيح أكبر من صفر.',
        backgroundColor: AppColors.dangerRed,
      );
      return;
    }

    final newRecord = LeaveRecord(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      type: _selectedLeaveType,
      days: days,
      dateIso: DateTime.now().toIso8601String(),
    );

    setState(() {
      _leaveRecords.insert(0, newRecord);
      _leaveDaysController.clear();
    });

    await _saveLeavesData();
    _showSnackBar(
      'تمت إضافة إجازة (${newRecord.type.label}) لمدة ${_formatNumber(days)} يوم.',
      backgroundColor: AppColors.successGreen,
    );
  }

  /// حذف سجل إجازة مع إمكانية التراجع
  Future<void> _deleteLeaveRecord(int index) async {
    final removed = _leaveRecords[index];
    setState(() {
      _leaveRecords.removeAt(index);
    });
    await _saveLeavesData();

    if (!mounted) return;
    _showSnackBar(
      'تم حذف إجازة (${removed.type.label}).',
      action: SnackBarAction(
        label: 'تراجع',
        textColor: Colors.amberAccent,
        onPressed: () async {
          setState(() {
            _leaveRecords.insert(index, removed);
          });
          await _saveLeavesData();
        },
      ),
    );
  }

  /// إنشاء نص التقرير المنسق للمشاركة عبر واتساب
  String _buildWhatsAppReportText() {
    final salary = _hasCalculatedOvertime
        ? _calculatedSalary
        : (_parseNumber(_salaryController.text) ?? 0);
    final hourly = _hasCalculatedOvertime
        ? _calculatedHourlyRate
        : _liveHourlyRate;
    final otHours = _hasCalculatedOvertime
        ? _calculatedOvertimeHours
        : (_parseNumber(_overtimeHoursController.text) ?? 0);
    final otAmount = _hasCalculatedOvertime
        ? _calculatedOvertimeAmount
        : (otHours * hourly * _overtimeType.multiplier);
    final netSalary =
        _hasCalculatedOvertime ? _calculatedNetSalary : (salary + otAmount);

    final annualUsed = _usedDaysByType(LeaveType.annual);
    final casualUsed = _usedDaysByType(LeaveType.casual);
    final sickUsed = _usedDaysByType(LeaveType.sick);

    return '''
📊 *ملخص شؤون العاملين الشهري*
━━━━━━━━━━━━━━━
💰 *الراتب والإضافي:*
• الراتب الشهري: ${_formatNumber(salary)}
• أجر الساعة الواحدة: ${_formatNumber(hourly)}
• ساعات الإضافي: ${_formatNumber(otHours)} ساعة (معامل ${_formatNumber(_overtimeType.multiplier, maxDecimals: 1)})
• قيمة الإضافي: ${_formatNumber(otAmount)}
• *صافي الراتب شامل الإضافي: ${_formatNumber(netSalary)}*

🗓️ *رصيد الإجازات:*
• الرصيد السنوي الكلي: ${_formatNumber(_annualBalance)} يوم
• إجمالي المستنفد: ${_formatNumber(_totalUsedLeaveDays)} يوم
  (اعتيادي: ${_formatNumber(annualUsed)} | عارضة: ${_formatNumber(casualUsed)} | مرضي: ${_formatNumber(sickUsed)})
• *الرصيد المتبقي: ${_formatNumber(_remainingLeaveDays)} يوم*
━━━━━━━━━━━━━━━
تم الإنشاء عبر تطبيق حاسبة شؤون العاملين
'''.trim();
  }

  /// نسخ التقرير إلى الحافظة
  Future<void> _copyReportToClipboard() async {
    final report = _buildWhatsAppReportText();
    await Clipboard.setData(ClipboardData(text: report));
    _showSnackBar(
      'تم نسخ التقرير بنجاح! يمكنك لصقه الآن في واتساب.',
      backgroundColor: AppColors.successGreen,
    );
  }

  @override
  Widget build(BuildContext context) {
    final titles = [
      'حاسبة الإضافي',
      'رصيد الإجازات',
      'ملخص ومشاركة',
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('حاسبة شؤون العاملين • ${titles[_currentTabIndex]}'),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(
                color: AppColors.primaryDarkBlue,
              ),
            )
          : IndexedStack(
              index: _currentTabIndex,
              children: [
                _buildOvertimeTab(),
                _buildLeavesTab(),
                _buildSummaryTab(),
              ],
            ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          border: Border(
            top: BorderSide(color: AppColors.borderLight, width: 1),
          ),
        ),
        child: NavigationBar(
          backgroundColor: AppColors.cardWhite,
          indicatorColor: AppColors.softBlueBackground,
          selectedIndex: _currentTabIndex,
          onDestinationSelected: (int index) {
            FocusScope.of(context).unfocus();
            setState(() {
              _currentTabIndex = index;
            });
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.calculate_outlined),
              selectedIcon: Icon(
                Icons.calculate,
                color: AppColors.primaryDarkBlue,
              ),
              label: 'حاسبة الإضافي',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_available_outlined),
              selectedIcon: Icon(
                Icons.event_available,
                color: AppColors.primaryDarkBlue,
              ),
              label: 'رصيد الإجازات',
            ),
            NavigationDestination(
              icon: Icon(Icons.summarize_outlined),
              selectedIcon: Icon(
                Icons.summarize,
                color: AppColors.primaryDarkBlue,
              ),
              label: 'ملخص ومشاركة',
            ),
          ],
        ),
      ),
    );
  }

  /// بناء حاوية بطاقة موحدة بتصميم نظيف
  Widget _buildWhiteCard({required Widget child, EdgeInsets? padding}) {
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cardWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0A0F2C59),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: child,
    );
  }

  /// التبويب الأول: حاسبة الإضافي
  Widget _buildOvertimeTab() {
    final liveHourly = _liveHourlyRate;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // بطاقة بيانات الراتب وساعات العمل اليومية
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.payments_outlined, color: AppColors.primaryDarkBlue),
                    SizedBox(width: 8),
                    Text(
                      'بيانات الراتب وساعات العمل',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _salaryController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'الراتب الشهري',
                    hintText: 'مثال: 6000',
                    prefixIcon: Icon(Icons.account_balance_wallet_outlined),
                  ),
                  onChanged: (_) {
                    setState(() {});
                    _saveOvertimeData();
                  },
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _dailyHoursController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'عدد ساعات العمل اليومية',
                    hintText: 'الافتراضي 8 ساعات',
                    prefixIcon: Icon(Icons.schedule_outlined),
                    suffixText: 'ساعة / يوم',
                  ),
                  onChanged: (_) {
                    setState(() {});
                    _saveOvertimeData();
                  },
                ),
                const SizedBox(height: 16),
                // عرض أجر الساعة الواحدة تلقائياً
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.softBlueBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: const Color(0xFFCBDCF7),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.hourglass_bottom_rounded,
                            size: 20,
                            color: AppColors.primaryDarkBlue,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'أجر الساعة الواحدة:',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textDark,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        _formatNumber(liveHourly),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primaryDarkBlue,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // بطاقة ساعات ونوع الإضافي
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.more_time, color: AppColors.primaryDarkBlue),
                    SizedBox(width: 8),
                    Text(
                      'حساب الساعات الإضافية',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _overtimeHoursController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'عدد ساعات الإضافي',
                    hintText: 'تقبل الكسور مثل 1.5 أو 2.25',
                    prefixIcon: Icon(Icons.timer_outlined),
                    suffixText: 'ساعة',
                  ),
                  onChanged: (_) {
                    _saveOvertimeData();
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'نوع العمل الإضافي:',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 6),
                // ملاحظة: RadioGroup هو المعيار الحديث في Flutter 3.35+
                // إذا كنت تستخدم إصداراً أقدم من 3.35، مرر groupValue و onChanged مباشرة إلى RadioListTile
                RadioGroup<OvertimeType>(
                  groupValue: _overtimeType,
                  onChanged: (OvertimeType? value) {
                    if (value != null) {
                      setState(() {
                        _overtimeType = value;
                      });
                      _saveOvertimeData();
                    }
                  },
                  child: Column(
                    children: [
                      RadioListTile<OvertimeType>(
                        value: OvertimeType.day,
                        title: Text(
                          OvertimeType.day.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
                          ),
                        ),
                        subtitle: Text(OvertimeType.day.subtitle),
                        contentPadding: EdgeInsets.zero,
                      ),
                      const Divider(height: 1, color: AppColors.borderLight),
                      RadioListTile<OvertimeType>(
                        value: OvertimeType.nightOrHoliday,
                        title: Text(
                          OvertimeType.nightOrHoliday.title,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 14.5,
                          ),
                        ),
                        subtitle: Text(OvertimeType.nightOrHoliday.subtitle),
                        contentPadding: EdgeInsets.zero,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _calculateOvertimeDues,
                    icon: const Icon(Icons.calculate_rounded),
                    label: const Text('احسب المستحقات'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // الكارت البارز لعرض النتيجة النهائية
          if (_hasCalculatedOvertime)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    AppColors.primaryDarkBlue,
                    AppColors.secondaryBlue,
                  ],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x330F2C59),
                    blurRadius: 14,
                    offset: Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.verified_rounded, color: Colors.white),
                      SizedBox(width: 8),
                      Text(
                        'نتيجة المستحقات المالية',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildResultHighlightRow(
                    label: 'إجمالي قيمة الساعات الإضافية',
                    value: _formatNumber(_calculatedOvertimeAmount),
                    isMain: false,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Divider(color: Colors.white24, height: 1),
                  ),
                  _buildResultHighlightRow(
                    label: 'صافي الراتب شامل الإضافي',
                    value: _formatNumber(_calculatedNetSalary),
                    isMain: true,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'التفاصيل: ${_formatNumber(_calculatedOvertimeHours)} ساعة × أجر ساعة ${_formatNumber(_calculatedHourlyRate)} × معامل ${_formatNumber(_overtimeType.multiplier, maxDecimals: 1)}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResultHighlightRow({
    required String label,
    required String value,
    required bool isMain,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white,
              fontSize: isMain ? 15.5 : 14,
              fontWeight: isMain ? FontWeight.bold : FontWeight.w500,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: Colors.white,
            fontSize: isMain ? 24 : 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  /// التبويب الثاني: رصيد الإجازات
  Widget _buildLeavesTab() {
    final remaining = _remainingLeaveDays;
    final used = _totalUsedLeaveDays;
    final isNegative = remaining < 0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // كارت الرصيد المتبقي في الأعلى
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isNegative
                    ? [AppColors.dangerRed, const Color(0xFFEF4444)]
                    : [AppColors.primaryDarkBlue, AppColors.secondaryBlue],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(18),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x280F2C59),
                  blurRadius: 12,
                  offset: Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'الرصيد المتبقي',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${_formatNumber(remaining)} يوم',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x22FFFFFF),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildLeaveMiniStat(
                        'الرصيد الكلي',
                        '${_formatNumber(_annualBalance)} يوم',
                      ),
                      Container(
                        width: 1,
                        height: 28,
                        color: Colors.white30,
                      ),
                      _buildLeaveMiniStat(
                        'المستنفد',
                        '${_formatNumber(used)} يوم',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // خانة إدخال الرصيد السنوي الكلي
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'إعداد الرصيد السنوي',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primaryDarkBlue,
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _annualBalanceController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'الرصيد السنوي الكلي',
                    hintText: 'مثال: 21 أو 30',
                    prefixIcon: Icon(Icons.calendar_month_outlined),
                    suffixText: 'يوم',
                  ),
                  onChanged: (val) {
                    final parsed = _parseNumber(val);
                    setState(() {
                      _annualBalance = (parsed != null && parsed >= 0) ? parsed : 0;
                    });
                    _saveLeavesData();
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // قسم تسجيل إجازة جديدة
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.add_circle_outline, color: AppColors.primaryDarkBlue),
                    SizedBox(width: 8),
                    Text(
                      'تسجيل إجازة جديدة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'نوع الإجازة:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<LeaveType>(
                    segments: LeaveType.values
                        .map(
                          (type) => ButtonSegment<LeaveType>(
                            value: type,
                            label: Text(type.label),
                          ),
                        )
                        .toList(),
                    selected: {_selectedLeaveType},
                    onSelectionChanged: (Set<LeaveType> selection) {
                      setState(() {
                        _selectedLeaveType = selection.first;
                      });
                    },
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _leaveDaysController,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: 'عدد الأيام',
                    hintText: 'مثال: 1 أو 2 أو 0.5',
                    prefixIcon: Icon(Icons.today_outlined),
                    suffixText: 'يوم',
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _addLeaveRecord,
                    icon: const Icon(Icons.add),
                    label: const Text('إضافة الإجازة'),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // قائمة سجل الإجازات المضافة
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'سجل الإجازات المضافة',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkBlue,
                      ),
                    ),
                    Text(
                      '(${_leaveRecords.length})',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_leaveRecords.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(
                            Icons.event_note_outlined,
                            size: 42,
                            color: AppColors.textMuted,
                          ),
                          SizedBox(height: 8),
                          Text(
                            'لا توجد إجازات مسجلة حتى الآن',
                            style: TextStyle(color: AppColors.textMuted),
                          ),
                        ],
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _leaveRecords.length,
                    separatorBuilder: (_, __) => const Divider(
                      height: 1,
                      color: AppColors.borderLight,
                    ),
                    itemBuilder: (context, index) {
                      final record = _leaveRecords[index];
                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: CircleAvatar(
                          backgroundColor: AppColors.softBlueBackground,
                          child: Icon(
                            Icons.event_busy_rounded,
                            color: record.type.color,
                            size: 20,
                          ),
                        ),
                        title: Text(
                          'إجازة ${record.type.label} • ${_formatNumber(record.days)} يوم',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textDark,
                          ),
                        ),
                        subtitle: Text(
                          'تاريخ التسجيل: ${_formatDate(record.dateIso)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.textMuted,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: 'حذف السجل',
                          onPressed: () => _deleteLeaveRecord(index),
                          icon: const Icon(
                            Icons.delete_outline_rounded,
                            color: AppColors.dangerRed,
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeaveMiniStat(String title, String value) {
    return Column(
      children: [
        Text(
          title,
          style: const TextStyle(color: Colors.white70, fontSize: 12.5),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  /// التبويب الثالث: ملخص ومشاركة
  Widget _buildSummaryTab() {
    final salary = _hasCalculatedOvertime
        ? _calculatedSalary
        : (_parseNumber(_salaryController.text) ?? 0);
    final hourly =
        _hasCalculatedOvertime ? _calculatedHourlyRate : _liveHourlyRate;
    final otHours = _hasCalculatedOvertime
        ? _calculatedOvertimeHours
        : (_parseNumber(_overtimeHoursController.text) ?? 0);
    final otAmount = _hasCalculatedOvertime
        ? _calculatedOvertimeAmount
        : (otHours * hourly * _overtimeType.multiplier);
    final netSalary =
        _hasCalculatedOvertime ? _calculatedNetSalary : (salary + otAmount);

    final annualUsed = _usedDaysByType(LeaveType.annual);
    final casualUsed = _usedDaysByType(LeaveType.casual);
    final sickUsed = _usedDaysByType(LeaveType.sick);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ملخص الشهر المالي
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.monetization_on_outlined,
                        color: AppColors.primaryDarkBlue),
                    SizedBox(width: 8),
                    Text(
                      'ملخص المستحقات المالية',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildSummaryRow('الراتب الشهري الأساسي', _formatNumber(salary)),
                _buildSummaryRow('أجر الساعة الواحدة', _formatNumber(hourly)),
                _buildSummaryRow(
                  'ساعات الإضافي (معامل ${_formatNumber(_overtimeType.multiplier, maxDecimals: 1)})',
                  '${_formatNumber(otHours)} ساعة',
                ),
                _buildSummaryRow(
                  'إجمالي قيمة الإضافي',
                  _formatNumber(otAmount),
                  valueColor: AppColors.secondaryBlue,
                ),
                const Divider(height: 22, color: AppColors.borderLight),
                _buildSummaryRow(
                  'صافي الراتب شامل الإضافي',
                  _formatNumber(netSalary),
                  isBold: true,
                  valueColor: AppColors.primaryDarkBlue,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // ملخص رصيد الإجازات
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.beach_access_outlined,
                        color: AppColors.primaryDarkBlue),
                    SizedBox(width: 8),
                    Text(
                      'ملخص رصيد الإجازات',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildSummaryRow(
                  'الرصيد السنوي الكلي',
                  '${_formatNumber(_annualBalance)} يوم',
                ),
                _buildSummaryRow(
                  'إجمالي الإجازات المستنفدة',
                  '${_formatNumber(_totalUsedLeaveDays)} يوم',
                ),
                _buildSummaryRow(
                  'تفصيل المستخدم',
                  'اعتيادي: ${_formatNumber(annualUsed)} | عارضة: ${_formatNumber(casualUsed)} | مرضي: ${_formatNumber(sickUsed)}',
                  isSmallValue: true,
                ),
                const Divider(height: 22, color: AppColors.borderLight),
                _buildSummaryRow(
                  'الرصيد المتبقي',
                  '${_formatNumber(_remainingLeaveDays)} يوم',
                  isBold: true,
                  valueColor: _remainingLeaveDays < 0
                      ? AppColors.dangerRed
                      : AppColors.successGreen,
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // معاينة النص الجاهز للنسخ والمشاركة
          _buildWhiteCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.chat_outlined, color: AppColors.primaryDarkBlue),
                    SizedBox(width: 8),
                    Text(
                      'معاينة التقرير الجاهز للواتساب',
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: AppColors.primaryDarkBlue,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.scaffoldBackground,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: Text(
                    _buildWhatsAppReportText(),
                    style: const TextStyle(
                      fontSize: 13.5,
                      height: 1.6,
                      color: AppColors.textDark,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _copyReportToClipboard,
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('نسخ التقرير'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(
    String label,
    String value, {
    bool isBold = false,
    bool isSmallValue = false,
    Color? valueColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBold ? 15 : 14,
              fontWeight: isBold ? FontWeight.bold : FontWeight.w500,
              color: isBold ? AppColors.textDark : AppColors.textMuted,
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: isBold ? 17 : (isSmallValue ? 12.5 : 14.5),
                fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
                color: valueColor ?? AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
