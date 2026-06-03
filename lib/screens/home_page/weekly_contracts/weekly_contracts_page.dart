import 'dart:convert';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:legal_mobile/helper/api_helper.dart';
import 'package:legal_mobile/helper/demo_mask.dart';
import 'package:legal_mobile/screens/client_screen.dart';
import 'package:legal_mobile/services/storage_service.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../theme/app_text_styles.dart';
import '../../../widgets/widgets.dart';

enum _WorkStatus { notProcessed, rejected, pending, success }

class WeeklyContractsPage extends StatefulWidget {
  const WeeklyContractsPage({super.key});

  @override
  State<WeeklyContractsPage> createState() => _WeeklyContractsPageState();
}

class _WeeklyContractsPageState extends State<WeeklyContractsPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  bool _isSearching = false;
  String? _error;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _filteredItems = [];

  late String _selectedWeek;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (mounted) setState(() {});
    });
    _searchController.addListener(_applySearch);
    _selectedWeek = _formatWeekStart(DateTime.now());
    _fetch();
  }

  String _formatWeekStart(DateTime d) {
    final monday = d.subtract(Duration(days: d.weekday - 1));
    return DateFormat('yyyy-MM-dd').format(
      DateTime(monday.year, monday.month, monday.day),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final user = await StorageService().getUser();
      final userId = user?['id'];
      if (userId == null) {
        setState(() {
          _error = 'no_data'.tr();
          _isLoading = false;
        });
        return;
      }

      final api = ApiHelper();
      final response = await api.get(
        '/collections/hard/weekly-assignments/my-contracts',
        queryParameters: {
          'user_id': userId.toString(),
          'per_page': '100',
          'start_date': _selectedWeek,
        },
      );

      print('=== WEEKLY CONTRACTS RESPONSE ===');
      print('Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');
      print('=================================');

      if (response.statusCode == 200) {
        final decoded = json.decode(response.body);
        final result = decoded['result'] ?? decoded['data'];
        final List<dynamic> list = (result is Map)
            ? (result['data'] ?? [])
            : [];
        final items = list.cast<Map<String, dynamic>>().toList();

        items.sort((a, b) => _workStatus(a).index.compareTo(_workStatus(b).index));

        setState(() {
          _items = items;
          _filteredItems = items;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'f_error'.tr();
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _error = 'no_internet_connection'.tr();
        _isLoading = false;
      });
    }
  }

  void _applySearch() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredItems = _items.where((item) {
        final contract = item['contract'] as Map<String, dynamic>? ?? const {};
        final client = item['client'] as Map<String, dynamic>? ?? const {};
        final number =
            contract['contract_number']?.toString().toLowerCase() ?? '';
        final maskedNumber = DemoMask.contract(number).toLowerCase();
        final name = client['full_name']?.toString().toLowerCase() ?? '';
        final address =
            contract['address']?.toString().toLowerCase() ??
            item['address']?.toString().toLowerCase() ??
            '';
        return number.contains(query) ||
            maskedNumber.contains(query) ||
            name.contains(query) ||
            address.contains(query);
      }).toList();
    });
  }

  _WorkStatus _workStatus(Map<String, dynamic> item) {
    final worked = item['is_worked'];
    if (worked == true || worked == 1) return _WorkStatus.success;
    if (item['is_pending_review'] == true) return _WorkStatus.pending;
    if (item['worked_at'] != null) return _WorkStatus.rejected;
    return _WorkStatus.notProcessed;
  }

  bool _isWorked(Map<String, dynamic> item) =>
      _workStatus(item) != _WorkStatus.notProcessed;

  bool _isRedItem(Map<String, dynamic> item) =>
      item['is_red'] == true || item['is_not_processed'] == true;

  List<Map<String, dynamic>> _itemsForTab(String type) {
    return _filteredItems.where((item) {
      if (type == 'is_worked') return _isWorked(item);
      if (type == 'is_not_worked') return !_isWorked(item);
      return true;
    }).toList();
  }

  String _weekRangeLabel(String startIso) {
    try {
      final start = DateTime.parse(startIso);
      final end = start.add(const Duration(days: 6));
      final fmt = DateFormat('dd.MM.yyyy');
      return '${fmt.format(start)}-${fmt.format(end)}';
    } catch (_) {
      return startIso;
    }
  }

  Future<void> _pickWeek() async {
    final initial = DateTime.parse(_selectedWeek);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      locale: Locale(context.locale.languageCode),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.dark(
              primary: AppColors.gold,
              onPrimary: AppColors.textOnGold,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
            dialogTheme: const DialogThemeData(
              backgroundColor: AppColors.surface,
            ),
          ),
          child: child!,
        );
      },
    );
    if (picked == null) return;
    final week = _formatWeekStart(picked);
    if (week == _selectedWeek) return;
    setState(() => _selectedWeek = week);
    _fetch();
  }

  Widget _buildWeekChip() {
    return GestureDetector(
      onTap: _pickWeek,
      child: Container(
        margin: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.sm,
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.calendar_today,
              size: 14,
              color: AppColors.gold,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              _weekRangeLabel(_selectedWeek),
              style: AppTextStyles.labelSmall.copyWith(color: AppColors.gold),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final total = _filteredItems.length;
    final worked = _filteredItems.where(_isWorked).length;
    final notWorked = total - worked;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        toolbarHeight: 56.0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: AppTextStyles.bodyMedium,
                cursorColor: AppColors.gold,
                decoration: InputDecoration(
                  hintText: '${'search'.tr()}...',
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                ),
              )
            : Text('weekly_contracts'.tr()),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                  _filteredItems = _items;
                }
              });
            },
          ),
          _buildWeekChip(),
        ],
      ),
      body: Column(
        children: [
          _buildTabBar(total, worked, notWorked),
          Expanded(
            child: _isLoading
                ? const AppLoading()
                : _error != null
                ? AppEmptyState(
                    icon: Icons.error_outline,
                    title: _error!,
                    actionLabel: 'language_button'.tr(),
                    onActionTap: _fetch,
                  )
                : RefreshIndicator(
                    onRefresh: _fetch,
                    color: AppColors.gold,
                    backgroundColor: AppColors.surface,
                    child: TabBarView(
                      controller: _tabController,
                      children: [
                        _buildList('all'),
                        _buildList('is_worked'),
                        _buildList('is_not_worked'),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar(int total, int worked, int notWorked) {
    final titles = [
      '${'all'.tr()} ($total)',
      '${'processed'.tr()} ($worked)',
      '${'not_processed'.tr()} ($notWorked)',
    ];

    return Container(
      color: AppColors.navy,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        children: titles.asMap().entries.map((entry) {
          final index = entry.key;
          final title = entry.value;
          final isSelected = _tabController.index == index;
          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 0 : AppSpacing.xs,
                right: index == titles.length - 1 ? 0 : AppSpacing.xs,
              ),
              child: GestureDetector(
                onTap: () => _tabController.animateTo(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.gold : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: isSelected ? AppColors.gold : AppColors.divider,
                      width: 0.6,
                    ),
                  ),
                  child: Text(
                    title,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.labelMedium.copyWith(
                      color: isSelected
                          ? AppColors.textOnGold
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildList(String type) {
    final items = _itemsForTab(type);

    if (items.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          SizedBox(
            height: MediaQuery.of(context).size.height * 0.6,
            child: AppEmptyState(
              icon: Icons.assignment_outlined,
              title: 'no_weekly_contracts'.tr(),
            ),
          ),
        ],
      );
    }

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      itemCount: items.length,
      itemBuilder: (context, index) => _buildItem(items[index]),
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    final contract = item['contract'] as Map<String, dynamic>? ?? const {};
    final client = item['client'] as Map<String, dynamic>? ?? const {};

    final clientId = client['id'] ?? item['client_id'];
    final int? resolvedClientId = clientId is int
        ? clientId
        : int.tryParse(clientId?.toString() ?? '');

    final rawContractNumber = contract['contract_number']?.toString() ?? '';
    final maskedContractNumber = rawContractNumber.isNotEmpty
        ? DemoMask.contract(rawContractNumber)
        : '-';
    final startDate = contract['start_date']?.toString() ?? '';
    final fullName = client['full_name']?.toString() ?? '-';
    final address =
        contract['address']?.toString() ?? item['address']?.toString();
    final contractAmount = contract['contract_amount'];
    final overdueAmount = contract['overdue_amount'];
    final currentBalanceAmount =
        contract['current_balance_amount'] ?? overdueAmount;
    final totalPaidAmount = contract['total_paid_amount'];
    final balanceAmount = contract['balance_amount'];
    final overdueTime = contract['overdue_time'];
    final visitPriority = item['visit_priority'];
    final isRed = _isRedItem(item);
    final isNotProcessed = item['is_not_processed'] == true;
    final holdUntil = item['hold_until']?.toString();
    final workStatus = _workStatus(item);

    return GestureDetector(
      onTap: resolvedClientId == null
          ? null
          : () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClientScreen(clientid: resolvedClientId),
                ),
              );
            },
      child: IntrinsicHeight(
        child: Container(
          margin: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.xs + 2,
          ),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.divider, width: 0.5),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isRed)
                Container(
                  width: 4,
                  decoration: const BoxDecoration(
                    color: AppColors.gold,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(AppRadius.md),
                      bottomLeft: Radius.circular(AppRadius.md),
                    ),
                  ),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              _buildContractNumberText(
                                maskedContractNumber,
                                startDate,
                              ),
                              style: AppTextStyles.labelLarge,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: maskedContractNumber),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('copy_contract_number'.tr()),
                                  duration: const Duration(seconds: 1),
                                ),
                              );
                            },
                            customBorder: const CircleBorder(),
                            child: const Padding(
                              padding: EdgeInsets.all(AppSpacing.xs + 2),
                              child: Icon(
                                Icons.copy,
                                size: 16,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          _statusBadge(workStatus),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.xs + 2),
                      Text(
                        fullName,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _buildInfoRow(
                        'sum_of_contract'.tr(),
                        '${_formatAmount(contractAmount)} ${'sum'.tr()}',
                      ),
                      _buildInfoRow(
                        'current_overdue'.tr(),
                        '${_formatAmount(currentBalanceAmount)} ${'sum'.tr()}',
                      ),
                      _buildInfoRow(
                        'paid_today_status'.tr(),
                        '${_formatAmount(totalPaidAmount)} ${'sum'.tr()}',
                      ),
                      _buildInfoRow(
                        'need_to_pay'.tr(),
                        '${_formatAmount(balanceAmount)} ${'sum'.tr()}',
                        emphasizeValue: true,
                      ),
                      _buildInfoRow(
                        'delay_days'.tr(),
                        '${overdueTime ?? 0} ${'date'.tr()}',
                      ),
                      if (address != null && address.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          'adress'.tr(),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          address,
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                          softWrap: true,
                        ),
                      ],
                      if (_isValidPriority(visitPriority))
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: _buildPriorityBadge(visitPriority),
                        ),
                      if (isNotProcessed ||
                          (holdUntil != null && holdUntil.isNotEmpty))
                        Padding(
                          padding: const EdgeInsets.only(top: AppSpacing.sm),
                          child: Wrap(
                            spacing: AppSpacing.xs + 2,
                            runSpacing: AppSpacing.xs,
                            children: [
                              if (isNotProcessed)
                                StatusPill(
                                  label: 'not_processed'.tr(),
                                  tone: StatusTone.warning,
                                  compact: true,
                                ),
                              if (holdUntil != null && holdUntil.isNotEmpty)
                                StatusPill(
                                  label:
                                      '${'hold_until'.tr()}: ${_formatDate(holdUntil)}',
                                  tone: StatusTone.neutral,
                                  compact: true,
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    String label,
    String value, {
    bool emphasizeValue = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: AppTextStyles.bodySmall.copyWith(
                color: emphasizeValue
                    ? AppColors.gold
                    : AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  String _buildContractNumberText(String contractNumber, String startDate) {
    if (contractNumber.isNotEmpty && startDate.isNotEmpty) {
      final locale = context.locale.languageCode;
      if (locale == 'uz' || locale == 'uk') {
        return '$contractNumber  ${_formatDate(startDate)}   ${'from'.tr()} ';
      }
      return '$contractNumber ${'from'.tr()} ${_formatDate(startDate)}';
    }
    return contractNumber.isNotEmpty ? contractNumber : _formatDate(startDate);
  }

  bool _isValidPriority(dynamic priority) {
    if (priority == null) return false;
    final val = priority is int
        ? priority
        : int.tryParse(priority.toString());
    return val != null && val >= 1 && val <= 4;
  }

  Widget _buildPriorityBadge(dynamic priority) {
    final val = priority is int
        ? priority
        : int.tryParse(priority.toString()) ?? 0;
    final color = _getPriorityColor(val);
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: color.withValues(alpha: 0.5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildPriorityIcon(val),
            const SizedBox(width: AppSpacing.xs),
            Text(
              _getPriorityLabel(val),
              style: AppTextStyles.labelSmall.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }

  Color _getPriorityColor(int priority) {
    switch (priority) {
      case 1:
      case 2:
        return AppColors.error;
      case 3:
      case 4:
        return AppColors.info;
      default:
        return AppColors.textMuted;
    }
  }

  Widget _buildPriorityIcon(int priority) {
    final color = _getPriorityColor(priority);
    switch (priority) {
      case 1:
        return Icon(Icons.keyboard_double_arrow_up, size: 16, color: color);
      case 2:
        return Icon(Icons.keyboard_arrow_up, size: 16, color: color);
      case 3:
        return Icon(Icons.keyboard_arrow_down, size: 16, color: color);
      case 4:
        return Icon(Icons.keyboard_double_arrow_down, size: 16, color: color);
      default:
        return const SizedBox.shrink();
    }
  }

  String _getPriorityLabel(int priority) {
    switch (priority) {
      case 1:
        return 'visit_priority_highest'.tr();
      case 2:
        return 'visit_priority_high'.tr();
      case 3:
        return 'visit_priority_medium'.tr();
      case 4:
        return 'visit_priority_low'.tr();
      default:
        return '';
    }
  }

  String _formatAmount(dynamic value) {
    if (value == null) return '0';
    final parsed = value is num
        ? value.toDouble()
        : double.tryParse(value.toString()) ?? 0.0;
    return NumberFormat('#,##0.00', 'ru_RU').format(parsed);
  }

  Widget _statusBadge(_WorkStatus status) {
    late final StatusTone tone;
    late final String label;
    switch (status) {
      case _WorkStatus.success:
        tone = StatusTone.success;
        label = 'processed'.tr();
        break;
      case _WorkStatus.pending:
        tone = StatusTone.warning;
        label = 'pending'.tr();
        break;
      case _WorkStatus.rejected:
        tone = StatusTone.error;
        label = 'rejected'.tr();
        break;
      case _WorkStatus.notProcessed:
        tone = StatusTone.warning;
        label = 'not_processed'.tr();
        break;
    }
    return StatusPill(label: label, tone: tone, compact: true);
  }

  String _formatDate(String iso) {
    try {
      return DateFormat('dd.MM.yyyy').format(DateTime.parse(iso));
    } catch (_) {
      return iso;
    }
  }
}
