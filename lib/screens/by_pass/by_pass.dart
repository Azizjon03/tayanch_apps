import 'dart:convert';
import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:intl/intl.dart';
import 'package:legal_mobile/helper/api_helper.dart';
import 'package:legal_mobile/helper/demo_mask.dart';

import '../../Common/app_asset/app_asset.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_text_styles.dart';
import '../../widgets/widgets.dart';

@RoutePage()
class ByPassPage extends StatefulWidget {
  const ByPassPage({super.key});

  @override
  State<ByPassPage> createState() => _ByPassPageState();
}

class _ByPassPageState extends State<ByPassPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late TextEditingController _startDateController;
  late TextEditingController _endDateController;

  List<Map<String, dynamic>> _bypassList = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isFilterApplied = false;

  static const List<String> _statuses = ['new', 'approved', 'rejected'];

  List<String> get _tabTitles => [
    'progress'.tr(),
    'accepted'.tr(),
    'rejected'.tr(),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _statuses.length, vsync: this);
    _startDateController = TextEditingController();
    _endDateController = TextEditingController();
    _tabController.addListener(_onTabChanged);
    _fetchContractsByStatus(_statuses[0]);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _startDateController.dispose();
    _endDateController.dispose();
    super.dispose();
  }

  void _onTabChanged() {
    if (!_tabController.indexIsChanging) {
      _fetchContractsByStatus(_statuses[_tabController.index]);
    }
  }

  String _formatApiDate(String inputDate) {
    try {
      final parts = inputDate.split('/');
      if (parts.length != 3) return '';
      final day = parts[0].trim();
      final month = parts[1].trim();
      final year = parts[2].trim();
      return '$year-$month-$day';
    } catch (_) {
      return '';
    }
  }

  Future<void> _fetchContractsByStatus(String status) async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final startDate = _formatApiDate(_startDateController.text);
    final endDate = _formatApiDate(_endDateController.text);

    final queryParams = {
      'status': status,
      if (startDate.isNotEmpty) 'start_date': startDate,
      if (endDate.isNotEmpty) 'end_date': endDate,
    };

    try {
      final api = ApiHelper();

      final res = await api.get(
        '/by_pass/list?${Uri(queryParameters: queryParams).query}',
      );

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body) as Map<String, dynamic>;
        setState(() {
          _bypassList = List<Map<String, dynamic>>.from(data['result'] ?? []);
          _isLoading = false;
        });
      } else {
        setState(() {
          _bypassList = [];
          _isLoading = false;
          _errorMessage = 'Server error: ${res.statusCode}';
        });
      }
    } catch (e) {
      setState(() {
        _bypassList = [];
        _isLoading = false;
        _errorMessage = e.toString();
      });
    }
  }

  void _showDatePicker(BuildContext context, TextEditingController controller) {
    DateTime selectedDate = DateTime.now();
    Locale currentLocale = context.locale;
    String languageCode = currentLocale.languageCode;
    String pickerLanguageCode = languageCode == 'uk' ? 'ru' : languageCode;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (context) => Localizations.override(
        context: context,
        locale: Locale(pickerLanguageCode),
        child: Builder(
          builder: (context) {
            return SafeArea(
              top: false,
              child: SizedBox(
                height: 380,
                child: Column(
                  children: [
                    const SizedBox(height: AppSpacing.md),
                    Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.divider,
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'write_date'.tr(),
                      style: AppTextStyles.headlineSmall,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Expanded(
                      child: CupertinoTheme(
                        data: const CupertinoThemeData(
                          brightness: Brightness.dark,
                          textTheme: CupertinoTextThemeData(
                            dateTimePickerTextStyle: TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 18,
                            ),
                          ),
                        ),
                        child: CupertinoDatePicker(
                          mode: CupertinoDatePickerMode.date,
                          initialDateTime: selectedDate,
                          onDateTimeChanged: (DateTime newDate) {
                            selectedDate = newDate;
                          },
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSpacing.lg,
                        AppSpacing.md,
                        AppSpacing.lg,
                        AppSpacing.lg,
                      ),
                      child: AppButton(
                        label: 'language_button'.tr(),
                        onPressed: () {
                          final formattedDate = DateFormat(
                            'dd / MM / yyyy',
                          ).format(selectedDate);
                          setState(() => controller.text = formattedDate);
                          Navigator.pop(context);
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildDateField(TextEditingController controller) {
    return GestureDetector(
      onTap: () => _showDatePicker(context, controller),
      child: AbsorbPointer(
        child: TextFormField(
          controller: controller,
          style: AppTextStyles.bodyMedium,
          decoration: InputDecoration(
            hintText: 'data_picker_placeholder'.tr(),
            suffixIcon: const Icon(
              Icons.calendar_today_outlined,
              size: 18,
              color: AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  void _showFilterDialog(BuildContext context) {
    final now = DateTime.now();
    final firstDayOfMonth = DateTime(now.year, now.month, 1);
    final lastDayOfMonth = DateTime(now.year, now.month + 1, 0);
    final formatter = DateFormat('dd/MM/yyyy');

    _startDateController.text = formatter.format(firstDayOfMonth);
    _endDateController.text = formatter.format(lastDayOfMonth);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (_) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
          side: const BorderSide(color: AppColors.divider, width: 0.5),
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('filter'.tr(), style: AppTextStyles.headlineSmall),
              const SizedBox(height: AppSpacing.xl),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'start_date'.tr(),
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildDateField(_startDateController),
              const SizedBox(height: AppSpacing.lg),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'end_date'.tr(),
                  style: AppTextStyles.labelMedium.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              _buildDateField(_endDateController),
              const SizedBox(height: AppSpacing.xxl),
              Row(
                children: [
                  Expanded(
                    child: AppButton(
                      label: 'info_filter'.tr(),
                      variant: AppButtonVariant.secondary,
                      size: AppButtonSize.medium,
                      onPressed: () {
                        _startDateController.clear();
                        _endDateController.clear();
                        setState(() {
                          _isFilterApplied = false;
                        });
                        _fetchContractsByStatus(
                          _statuses[_tabController.index],
                        );
                        Navigator.pop(context);
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: AppButton(
                      label: 'language_button'.tr(),
                      size: AppButtonSize.medium,
                      onPressed: () {
                        final selectedStatus =
                            _statuses[_tabController.index];
                        setState(() {
                          _isFilterApplied =
                              _startDateController.text.isNotEmpty ||
                              _endDateController.text.isNotEmpty;
                        });
                        _fetchContractsByStatus(selectedStatus);
                        Navigator.pop(context);
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('obhod'.tr()),
        centerTitle: true,
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            icon: SvgPicture.asset(
              Assets.Icon_filter,
              colorFilter: ColorFilter.mode(
                _isFilterApplied ? AppColors.gold : AppColors.textSecondary,
                BlendMode.srcIn,
              ),
            ),
            onPressed: () => _showFilterDialog(context),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildTabBar(),
          Expanded(
            child: _isLoading
                ? const AppLoading()
                : _errorMessage != null
                ? AppEmptyState(
                    icon: Icons.error_outline,
                    title: 'no_data'.tr(),
                    message: _errorMessage,
                    actionLabel: 'language_button'.tr(),
                    onActionTap: () => _fetchContractsByStatus(
                      _statuses[_tabController.index],
                    ),
                  )
                : _bypassList.isEmpty
                ? AppEmptyState(
                    icon: Icons.inbox_outlined,
                    title: 'no_data'.tr(),
                  )
                : _buildContractsList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: AppColors.navy,
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.md,
      ),
      child: Row(
        children: _tabTitles.asMap().entries.map((entry) {
          final index = entry.key;
          final title = entry.value;
          final isSelected = _tabController.index == index;

          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 0 : AppSpacing.xs,
                right: index == _tabTitles.length - 1 ? 0 : AppSpacing.xs,
              ),
              child: GestureDetector(
                onTap: () => _tabController.animateTo(index),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.gold : AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                    border: Border.all(
                      color: isSelected ? AppColors.gold : AppColors.divider,
                      width: 0.6,
                    ),
                  ),
                  alignment: Alignment.center,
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

  Widget _buildContractsList() {
    return RefreshIndicator(
      color: AppColors.gold,
      backgroundColor: AppColors.surface,
      onRefresh: () =>
          _fetchContractsByStatus(_statuses[_tabController.index]),
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: _bypassList.length,
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemBuilder: (context, index) =>
            _buildContractCard(_bypassList[index]),
      ),
    );
  }

  StatusTone _toneForCurrentTab() {
    switch (_statuses[_tabController.index]) {
      case 'approved':
        return StatusTone.success;
      case 'rejected':
        return StatusTone.error;
      case 'new':
      default:
        return StatusTone.warning;
    }
  }

  Widget _buildContractCard(Map<String, dynamic> item) {
    final client = item['client'] ?? {};
    final manager = item['manager'] ?? {};

    List<String> getContractNumbers() {
      final contracts = client['contracts'] as List<dynamic>?;
      if (contracts != null && contracts.isNotEmpty) {
        return contracts
            .map((contract) => contract['contract_number'] as String?)
            .where((number) => number != null && number.isNotEmpty)
            .map((number) => DemoMask.contract(number))
            .toList();
      }
      return [];
    }

    final tone = _toneForCurrentTab();
    final tabLabel = _tabTitles[_tabController.index];

    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.divider, width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: const BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(AppRadius.md),
                topRight: Radius.circular(AppRadius.md),
              ),
              border: Border(
                bottom: BorderSide(color: AppColors.divider, width: 0.5),
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    client['full_name'] ?? '---',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                StatusPill(label: tabLabel, tone: tone, compact: true),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _buildInfoRow('Pasport', client['passport_seria'] ?? '---'),
                _buildInfoRow('pinfl'.tr(), client['pinfl'] ?? '---'),
                _buildInfoRow('adress'.tr(), client['address'] ?? '---'),
                if ((item['manager_comment'] ?? '').isNotEmpty)
                  _buildInfoRow('comment'.tr(), item['manager_comment']),
                _buildInfoRow('employee'.tr(), manager['name'] ?? '---'),
                if (getContractNumbers().isNotEmpty) ...[
                  const SizedBox(height: AppSpacing.md),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: getContractNumbers()
                          .map((n) => _buildContractChip(n))
                          .toList(),
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.schedule,
                      size: 12,
                      color: AppColors.textMuted,
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    Text(
                      _formatDateTime(item['created_at']),
                      style: AppTextStyles.labelSmall.copyWith(
                        color: AppColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContractChip(String contractNumber) {
    return GestureDetector(
      onTap: () async {
        await Clipboard.setData(ClipboardData(text: contractNumber));
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${'copy_contract_number'.tr()}: $contractNumber',
                style: AppTextStyles.bodyMedium.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
              backgroundColor: AppColors.surfaceElevated,
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: AppColors.gold.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.gold.withValues(alpha: 0.35)),
        ),
        child: Text(
          '#$contractNumber',
          style: AppTextStyles.labelSmall.copyWith(color: AppColors.gold),
        ),
      ),
    );
  }

  String _formatDateTime(String? dateTimeString) {
    if (dateTimeString == null || dateTimeString.isEmpty) {
      return '---';
    }
    try {
      final DateTime dateTime = DateTime.parse(dateTimeString);
      return DateFormat('dd.MM.yyyy HH:mm').format(dateTime);
    } catch (e) {
      return '---';
    }
  }

  Widget _buildInfoRow(String label, String value) {
    if (value.isEmpty || value == '---') return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              '$label:',
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
