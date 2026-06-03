import 'package:auto_route/annotations.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:legal_mobile/Common/constant_message/constant_message.dart';
import 'package:legal_mobile/helper/demo_mask.dart';
import 'package:legal_mobile/screens/client_screen.dart';
import 'package:legal_mobile/theme/app_colors.dart';
import 'package:legal_mobile/theme/app_spacing.dart';
import 'package:legal_mobile/theme/app_text_styles.dart';
import 'package:legal_mobile/widgets/app_empty_state.dart';
import 'package:legal_mobile/widgets/status_pill.dart';

import '../bloc/promised_payments_cubit.dart';
import '../model/promised_payment_model.dart';
import '../widget/promised_payments_shimmer.dart';

@RoutePage()
class PromisedPaymentsPage extends StatefulWidget {
  const PromisedPaymentsPage({super.key});

  @override
  State<PromisedPaymentsPage> createState() => _PromisedPaymentsPageState();
}

class _PromisedPaymentsPageState extends State<PromisedPaymentsPage> {
  late PromisedPaymentsCubit promisedPaymentsCubit;

  @override
  void initState() {
    super.initState();
    promisedPaymentsCubit = context.read<PromisedPaymentsCubit>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        promisedPaymentsCubit.refresh();
      }
    });
  }

  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PromisedPaymentsFilterSheet(
        onSearch: (paymentDate) {
          final formatted = _convertDate(paymentDate ?? '');
          promisedPaymentsCubit.updateSearchParams(paymentDate: formatted);
        },
      ),
    );
  }

  String _convertDate(String input) {
    if (input.isEmpty) return '';
    final parts = input.split(' / ');
    if (parts.length == 3) {
      return '${parts[2]}-${parts[1]}-${parts[0]}';
    }
    return input;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.background,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          automaticallyImplyLeading: false,
          title: Text('promised_payments'.tr(), style: AppTextStyles.titleLarge),
          actions: [
            IconButton(
              onPressed: _showFilterDialog,
              icon: const Icon(Icons.calendar_today_outlined),
              color: AppColors.gold,
              tooltip: 'filters'.tr(),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: BlocBuilder<
          PromisedPaymentsCubit,
          PagingController<int, PromisedPaymentModel>
        >(
          builder: (context, controller) {
            return RefreshIndicator(
              onRefresh: () async => controller.refresh(),
              color: AppColors.gold,
              backgroundColor: AppColors.surface,
              child: PagedListView<int, PromisedPaymentModel>(
                pagingController: controller,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.contentPadding,
                  vertical: AppSpacing.md,
                ),
                builderDelegate: PagedChildBuilderDelegate<PromisedPaymentModel>(
                  itemBuilder: (context, item, index) =>
                      _PromisedPaymentCard(item: item),
                  firstPageProgressIndicatorBuilder: (_) =>
                      const PromisedPaymentsShimmer(),
                  newPageProgressIndicatorBuilder: (_) => const Padding(
                    padding: EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.gold),
                    ),
                  ),
                  noItemsFoundIndicatorBuilder: (_) => Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.huge),
                    child: AppEmptyState(
                      icon: Icons.payments_outlined,
                      title: 'no_data_found'.tr(),
                    ),
                  ),
                  firstPageErrorIndicatorBuilder: (_) => Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.huge),
                    child: AppEmptyState(
                      icon: Icons.error_outline,
                      title: 'f_error'.tr(),
                    ),
                  ),
                  newPageErrorIndicatorBuilder: (_) => Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Center(
                      child: Text(
                        'f_error'.tr(),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.error,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PromisedPaymentCard extends StatelessWidget {
  const _PromisedPaymentCard({required this.item});

  final PromisedPaymentModel item;

  bool get _isOverdue {
    final raw = item.overdueAmount;
    if (raw == null || raw.isEmpty) return false;
    final parsed = double.tryParse(raw);
    return parsed != null && parsed > 0;
  }

  @override
  Widget build(BuildContext context) {
    final accent = _isOverdue ? AppColors.error : AppColors.gold;
    final amount = _formatNumber(item.contractAmount ?? '');

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.md),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => ClientScreen(clientid: item.clientId ?? 0),
            ),
          ),
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(
                color: _isOverdue ? AppColors.error : AppColors.divider,
                width: _isOverdue ? 1 : 0.5,
              ),
              boxShadow: _isOverdue
                  ? [
                      BoxShadow(
                        color: AppColors.error.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : null,
            ),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Container(
                    width: 4,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(AppRadius.md),
                        bottomLeft: Radius.circular(AppRadius.md),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.lg,
                    AppSpacing.md,
                    AppSpacing.lg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildHeader(context),
                      const SizedBox(height: AppSpacing.sm),
                      _buildDateRow(),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        '$amount ${"som".tr()}',
                        style: AppTextStyles.statMedium.copyWith(
                          color: accent,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Container(height: 0.5, color: AppColors.divider),
                      const SizedBox(height: AppSpacing.md),
                      _buildInfoRow(
                        'payment'.tr(),
                        '${_formatNumber(item.totalPaidAmount ?? '')} ${"som".tr()}',
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      _buildInfoRow(
                        'user_Promised_payment_date'.tr(),
                        _formatDate(item.dateTimes ?? ''),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final contractText = _buildContractTitle(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            contractText,
            style: AppTextStyles.titleLarge,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        InkWell(
          customBorder: const CircleBorder(),
          onTap: () {
            Clipboard.setData(
              ClipboardData(text: DemoMask.contract(item.contractNumber)),
            );
            SuccessMessage.show(context, 'copy_contract_number'.tr());
          },
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xs),
            child: Icon(
              Icons.copy_rounded,
              size: 18,
              color: AppColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateRow() {
    return Row(
      children: [
        StatusPill(
          label: _isOverdue ? 'overdue'.tr() : 'pending_payment'.tr(),
          tone: _isOverdue ? StatusTone.error : StatusTone.warning,
          icon: _isOverdue ? Icons.error_outline : Icons.schedule_rounded,
          compact: true,
        ),
      ],
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textMuted,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Text(
          value.isEmpty ? '-' : value,
          style: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  String _buildContractTitle(BuildContext context) {
    final number = DemoMask.contract(item.contractNumber);
    final start = item.toJson()['start_date'] as String? ?? '';
    final dateStr = start.isNotEmpty ? _formatDate(start) : '';

    if (number.isNotEmpty && dateStr.isNotEmpty) {
      final locale = context.locale.languageCode;
      if (locale == 'uz' || locale == 'uk') {
        return '$number  $dateStr   ${"from".tr()} ';
      }
      return '$number ${"from".tr()} $dateStr';
    }
    if (number.isNotEmpty) return number;
    if (dateStr.isNotEmpty) return dateStr;
    return '';
  }

  String _formatNumber(String number) {
    try {
      return NumberFormat('#,##0.00', 'ru_RU').format(double.parse(number));
    } catch (_) {
      return number;
    }
  }

  String _formatDate(String date) {
    try {
      return DateFormat('dd.MM.yyyy').format(DateTime.parse(date));
    } catch (_) {
      return date;
    }
  }
}

class _PromisedPaymentsFilterSheet extends StatefulWidget {
  const _PromisedPaymentsFilterSheet({required this.onSearch});

  final ValueChanged<String?> onSearch;

  @override
  State<_PromisedPaymentsFilterSheet> createState() =>
      _PromisedPaymentsFilterSheetState();
}

class _PromisedPaymentsFilterSheetState
    extends State<_PromisedPaymentsFilterSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        decoration: const BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppRadius.lg),
            topRight: Radius.circular(AppRadius.lg),
          ),
        ),
        padding: EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.lg + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('filters'.tr(), style: AppTextStyles.headlineSmall),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textMuted),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              'payment_time'.tr(),
              style: AppTextStyles.labelSmall.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            _buildDateField(),
            const SizedBox(height: AppSpacing.xl),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                      side: const BorderSide(color: AppColors.gold),
                      foregroundColor: AppColors.gold,
                    ),
                    onPressed: () {
                      _controller.clear();
                      widget.onSearch('');
                      Navigator.pop(context);
                    },
                    child: Text('info_filter'.tr()),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      widget.onSearch(_controller.text);
                      Navigator.pop(context);
                    },
                    child: Text('searching'.tr()),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDateField() {
    return GestureDetector(
      onTap: _showDatePicker,
      child: AbsorbPointer(
        child: TextField(
          controller: _controller,
          readOnly: true,
          style: AppTextStyles.bodyMedium,
          decoration: InputDecoration(
            hintText: 'date_format_placeholder'.tr(),
            hintStyle: AppTextStyles.bodyMedium.copyWith(
              color: AppColors.textMuted,
            ),
            filled: true,
            fillColor: AppColors.surfaceElevated,
            prefixIcon: const Icon(
              Icons.calendar_today_outlined,
              color: AppColors.gold,
              size: 18,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: const BorderSide(color: AppColors.divider),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(AppRadius.sm),
              borderSide: const BorderSide(color: AppColors.gold),
            ),
          ),
        ),
      ),
    );
  }

  void _showDatePicker() {
    DateTime selected = DateTime.now();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.lg),
        ),
      ),
      builder: (_) {
        return SafeArea(
          child: SizedBox(
            height: 340,
            child: Column(
              children: [
                const SizedBox(height: AppSpacing.md),
                Text('select_date'.tr(), style: AppTextStyles.titleLarge),
                Expanded(
                  child: CupertinoTheme(
                    data: const CupertinoThemeData(
                      brightness: Brightness.dark,
                      primaryColor: AppColors.gold,
                    ),
                    child: CupertinoDatePicker(
                      mode: CupertinoDatePickerMode.date,
                      initialDateTime: selected,
                      onDateTimeChanged: (d) => selected = d,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.lg,
                    AppSpacing.sm,
                    AppSpacing.lg,
                    AppSpacing.md,
                  ),
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    onPressed: () {
                      _controller.text =
                          '${selected.day.toString().padLeft(2, '0')} / '
                          '${selected.month.toString().padLeft(2, '0')} / '
                          '${selected.year}';
                      Navigator.pop(context);
                    },
                    child: Text('save'.tr()),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
