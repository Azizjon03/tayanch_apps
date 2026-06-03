import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../Common/constant_message/constant_message.dart';
import '../helper/api_helper.dart';
import '../helper/demo_mask.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'client_screen.dart';

class ContractScreen extends StatefulWidget {
  final Map<String, dynamic> company;
  const ContractScreen({super.key, required this.company});

  @override
  State<ContractScreen> createState() => _ContractScreenState();
}

class _ContractScreenState extends State<ContractScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> contracts = [];
  List<Map<String, dynamic>> filteredContracts = [];
  String byPass = '';
  bool isLoading = false;
  bool isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  int _previousTabIndex = 0;

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 3, vsync: this);
    print("hello");
    print(widget.company['id']);

    _tabController.addListener(() {
      if (!_tabController.indexIsChanging &&
          _tabController.index != _previousTabIndex) {
        _previousTabIndex = _tabController.index;

        switch (_tabController.index) {
          case 0:
            _fetchCompanyData('all');
            break;
          case 1:
            _fetchCompanyData('is_accepted');
            break;
          case 2:
            _fetchCompanyData('is_no_accepted');
            break;
        }
      }
    });

    _fetchCompanyData('all');

    _searchController.addListener(_filterContracts);
  }

  void _filterContracts() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredContracts = contracts.where((contract) {
        final contractNumber = DemoMask.contract(
          contract['contract_number'],
        ).toLowerCase();
        final fullName = contract['full_name']?.toLowerCase() ?? '';
        final address = contract["address"]?.toLowerCase() ?? '';
        return contractNumber.contains(query) ||
            fullName.contains(query) ||
            address.contains(query);
      }).toList();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        elevation: 0,
        toolbarHeight: 56.0,
        title: isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: 'search'.tr(),
                  hintStyle: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textMuted,
                  ),
                  border: InputBorder.none,
                  filled: false,
                ),
                style: AppTextStyles.bodyMedium,
                cursorColor: AppColors.gold,
              )
            : Text(
                DemoMask.company(widget.company['name']),
                style: AppTextStyles.titleLarge,
              ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                isSearching = !isSearching;
                if (!isSearching) {
                  _searchController.clear();
                  filteredContracts = contracts;
                }
              });
            },
          ),
        ],
        bottom: ButtonsTabBar(
          controller: _tabController,
          unselectedLabelStyle: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
          backgroundColor: AppColors.gold,
          unselectedBackgroundColor: AppColors.surfaceElevated,
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          labelStyle: AppTextStyles.labelMedium.copyWith(
            color: AppColors.textOnGold,
            fontWeight: FontWeight.w700,
          ),
          radius: AppRadius.pill,
          buttonMargin: const EdgeInsets.symmetric(horizontal: 4),
          tabs: [
            Tab(text: "${"all".tr()} (${widget.company['client']})"),
            Tab(
              text:
                  ' ${"processed".tr()} (${widget.company['accepted_client']})',
            ),
            Tab(
              text:
                  '${"not_processed".tr()} (${widget.company['client'] - widget.company['accepted_client']})',
            ),
          ],
        ),
      ),
      body: isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.gold),
            )
          : TabBarView(
              controller: _tabController,
              children: [
                _buildContractList('all'),
                _buildContractList('is_accepted'),
                _buildContractList('is_no_accepted'),
              ],
            ),
    );
  }

  Widget _buildContractList(String type) {
    final filteredList = _filteredContractsByType(type);

    return filteredList.isEmpty
        ? Center(
            child: Text(
              "child_not_found".tr(),
              style: AppTextStyles.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        : ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: filteredList.length,
            itemBuilder: (context, index) {
              final contract = filteredList[index];
              return _buildContractCard(contract);
            },
          );
  }

  List<Map<String, dynamic>> _filteredContractsByType(String type) {
    return filteredContracts.where((contract) {
      if (type == 'is_accepted' && contract['is_accepted'] != 1) return false;
      if (type == 'is_no_accepted' && contract['is_accepted'] != 0) {
        return false;
      }
      return true;
    }).toList();
  }

  Future<void> _fetchCompanyData(String type) async {
    setState(() {
      isLoading = true;
      contracts = [];
      filteredContracts = [];
    });

    try {
      final api = ApiHelper();
      final response = await api.get(
        '/agents/client/list_by_company/${widget.company['id']}/$type',
      );

      if (response.statusCode == 200) {
        final rawData = json.decode(response.body);
        final result = rawData['result'];

        final List<Map<String, dynamic>> loadedContracts = [];

        if (result is Map) {
          result.forEach((_, items) {
            for (var item in items) {
              loadedContracts.add(Map<String, dynamic>.from(item));
            }
          });
        } else if (result is List) {
          loadedContracts.addAll(
            result.map((item) => Map<String, dynamic>.from(item)),
          );
        } else {
          print("Unknown result format");
        }

        setState(() {
          contracts = loadedContracts;
          filteredContracts = loadedContracts;
        });
      } else {
        String errorMessage = "Nomaʼlum xatolik: ${response.statusCode}";
        try {
          final decoded = json.decode(response.body);
          if (decoded is Map && decoded.containsKey("message")) {
            errorMessage = decoded["message"];
          } else if (decoded is Map && decoded.containsKey("errors")) {
            final errors = decoded["errors"];
            if (errors is List && errors.isNotEmpty) {
              errorMessage = errors[0]["message"] ?? errorMessage;
            }
          }
        } catch (_) {}
        ErrorMessage.show(context, errorMessage);
      }
    } on TimeoutException {
      ErrorMessage.show(
        context,
        "So'rov vaqti tugadi. Internet aloqangizni tekshiring.",
      );
    } catch (e) {
      ErrorMessage.show(context, "Xatolik yuz berdi: $e");
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  Future<void> sendStatusToApi(
    String status,
    int contractId,
    String regionId,
    String districtId,
  ) async {
    setState(() {
      isLoading = true;
    });

    try {
      final api = ApiHelper();
      final response = await api.post('/agents/unassign-request/create', {
        "reason_by_agent": status,
        "contract_id": contractId,
        "region_id": regionId,
        "district_id": districtId,
      });

      setState(() {
        print(status);
        print(contractId);
        print(regionId);
        print(districtId);
        isLoading = false;
      });

      if (response.statusCode == 200) {
        Navigator.of(context).pop(); // Yopish
        SuccessMessage.show(context, "status_submitted".tr());
      }
    } catch (e) {
      final errorStr = e.toString();
      String message = '';
      if (e.toString().contains('400')) {
        final jsonStart = errorStr.indexOf('{');
        if (jsonStart != -1) {
          final jsonPart = errorStr.substring(jsonStart);
          final data = jsonDecode(jsonPart);
          message = data['errors'][0]['message'];
        }
      } else {
        message = "Xatolik yuz berdi: $errorStr";
      }
      setState(() {
        isLoading = false;
      });
      ErrorMessage.show(context, message);
    }
  }

  void _showUnassignDialog(Map<String, dynamic> contract) {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        bool isLoadingDialog = false;

        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            Future<void> sendUnassign(String reason) async {
              setDialogState(() => isLoadingDialog = true);

              try {
                final api = ApiHelper();
                final response = await api.post(
                  '/agents/unassign-request/create',
                  {
                    "reason_by_agent": reason,
                    "contract_id": contract["contract_id"].toString(),
                    "region_id": contract["region_id"].toString(),
                    "district_id": contract["district_id"].toString(),
                  },
                );

                setDialogState(() => isLoadingDialog = false);

                if (response.statusCode == 200) {
                  Navigator.of(dialogContext).pop();
                  SuccessMessage.show(context, "status_condition_text".tr());
                } else {
                  String message = "Nomaʼlum xatolik: ${response.statusCode}";
                  try {
                    final decoded = jsonDecode(response.body);
                    if (decoded is Map && decoded.containsKey("message")) {
                      message = decoded["message"];
                    }
                  } catch (_) {}
                  ErrorMessage.show(context, message);
                }
              } catch (e) {
                setDialogState(() => isLoadingDialog = false);
                ErrorMessage.show(context, "Xatolik yuz berdi: $e");
              }
            }

            return Stack(
              children: [
                AlertDialog(
                  backgroundColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.lg),
                  ),
                  title: Text(
                    "status_condition_title".tr(),
                    style: AppTextStyles.headlineSmall,
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.location_off,
                            color: AppColors.error,
                          ),
                          title: Text(
                            "status_condition_address".tr(),
                            style: AppTextStyles.bodyMedium,
                          ),
                          onTap: () => sendUnassign("wrong_address"),
                        ),
                        const Divider(color: AppColors.divider, height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.link_off,
                            color: AppColors.warning,
                          ),
                          title: Text(
                            "status_condition_attech".tr(),
                            style: AppTextStyles.bodyMedium,
                          ),
                          onTap: () => sendUnassign("contract_is_ended"),
                        ),
                      ],
                    ),
                  ),
                ),
                if (isLoadingDialog)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(AppRadius.lg),
                      ),
                      child: const Center(
                        child: CircularProgressIndicator(color: AppColors.gold),
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildContractCard(Map<String, dynamic> contract) {
    final bool isRed = contract['is_red'] == true;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) =>
                ClientScreen(clientid: contract["client_id"]!),
          ),
        );
      },
      child: IntrinsicHeight(
        child: Container(
          margin: const EdgeInsets.only(bottom: 16.0),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: isRed ? AppColors.gold : AppColors.divider,
              width: isRed ? 1 : 0.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isRed)
                CustomPaint(
                  painter: SmoothStrokePainter(
                    color: AppColors.gold,
                    radius: AppRadius.md,
                    maxStrokeWidth: 6,
                    minStrokeWidth: 3,
                  ),
                  child: const SizedBox(width: 12),
                ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    _buildContractNumberText(contract),
                                    style: AppTextStyles.labelLarge,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(
                                  text: DemoMask.contract(
                                    contract["contract_number"],
                                  ),
                                ),
                              );
                              SuccessMessage.show(
                                context,
                                "copy_contract_number".tr(),
                              );
                            },
                            customBorder: const CircleBorder(),
                            splashColor: AppColors.gold.withValues(alpha: 0.2),
                            highlightColor:
                                AppColors.gold.withValues(alpha: 0.08),
                            child: const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Icon(
                                Icons.copy,
                                size: 20,
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          InkWell(
                            customBorder: const CircleBorder(),
                            splashColor:
                                AppColors.error.withValues(alpha: 0.2),
                            highlightColor:
                                AppColors.error.withValues(alpha: 0.08),
                            onTap: () => _showUnassignDialog(contract),
                            child: const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Icon(
                                Icons.error_outline_sharp,
                                size: 22,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        contract["full_name"] ?? '',
                        style: AppTextStyles.bodySmall,
                      ),
                      _buildInfoRow(
                        "sum_of_contract",
                        "${_formatNumber(contract["contract_amount"]!)} ${"sum".tr()}",
                        false,
                      ),
                      _buildInfoRow(
                        "current_overdue",
                        "${_formatNumber(contract["current_balance_amount"]!)} ${"sum".tr()}",
                        false,
                      ),
                      _buildInfoRow(
                        "paid_today_status",
                        "${_formatNumber(contract["total_paid_amount"]!)} ${"sum".tr()}",
                        false,
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                "need_to_pay".tr(),
                                style: AppTextStyles.bodySmall.copyWith(
                                  color: AppColors.textSecondary,
                                ),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 1,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                "${_formatNumber(contract["balance_amount"]!)} ${"sum".tr()}",
                                style: AppTextStyles.labelLarge.copyWith(
                                  color: AppColors.gold,
                                ),
                                textAlign: TextAlign.end,
                              ),
                            ),
                          ],
                        ),
                      ),
                      _buildInfoRow(
                        "delay_days",
                        "${contract["overdue_time"]} ${"day".tr()}",
                        false,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "adress".tr(),
                        style: AppTextStyles.bodySmall,
                      ),
                      _buildInfoRowFullText(contract["address"] ?? '', false),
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

  String _formatNumber(String number) {
    final formatter = NumberFormat('#,##0.00', 'ru_RU');
    return formatter.format(double.parse(number));
  }

  String _formatDate(String date) {
    final dateFormatter = DateFormat('dd.MM.yyyy');
    return dateFormatter.format(DateTime.parse(date));
  }

  Widget _buildInfoRowFullText(String value, _) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              softWrap: true,
              maxLines: null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, _) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label.tr(),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              style: AppTextStyles.labelMedium.copyWith(
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  String _buildContractNumberText(Map<String, dynamic> contract) {
    final contractNumber = DemoMask.contract(contract["contract_number"]);
    final startDate = contract["start_date"] ?? '';

    if (contractNumber.isNotEmpty && startDate.isNotEmpty) {
      // Tilni aniqlash
      final currentLocale = context.locale.languageCode;

      if (currentLocale == 'uz' || currentLocale == 'uk') {
        // O'zbek tillarida (lotin va kirill) - oxirida
        return "$contractNumber  ${_formatDate(startDate)}   ${'from'.tr()} ";
      } else {
        // Rus va ingliz tillarida - o'rtada
        return "$contractNumber ${'from'.tr()} ${_formatDate(startDate)}";
      }
    } else if (contractNumber.isNotEmpty) {
      return contractNumber;
    } else if (startDate.isNotEmpty) {
      return _formatDate(startDate);
    } else {
      return '';
    }
  }
}

class SmoothStrokePainter extends CustomPainter {
  final Color color;
  final double radius;
  final double maxStrokeWidth;
  final double minStrokeWidth;

  SmoothStrokePainter({
    required this.color,
    this.radius = 12,
    this.maxStrokeWidth = 4,
    this.minStrokeWidth = 2, // Bu yerda 2 yoki 3 bo'lishi mumkin
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path();

    path.moveTo(radius, 0);
    path.arcToPoint(
      Offset(0, radius),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    path.lineTo(0, size.height - radius);

    path.arcToPoint(
      Offset(radius, size.height),
      radius: Radius.circular(radius),
      clockwise: false,
    );

    final pathMetrics = path.computeMetrics();

    for (final metric in pathMetrics) {
      final length = metric.length;
      const int steps = 100;

      for (int i = 0; i < steps; i++) {
        final start = i / steps * length;
        final end = (i + 1) / steps * length;
        final t = start / length;
        final currentWidth = _calculateStrokeWidth(t);

        final segment = metric.extractPath(start, end);
        final paint = Paint()
          ..color = color
          ..strokeWidth = currentWidth
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;

        canvas.drawPath(segment, paint);
      }
    }
  }

  /// `t` 0.0 (top), 1.0 (bottom)
  double _calculateStrokeWidth(double t) {
    if (t < 0.15) {
      return lerpDouble(minStrokeWidth, maxStrokeWidth, t / 0.15)!;
    } else if (t > 0.85) {
      return lerpDouble(maxStrokeWidth, minStrokeWidth, (t - 0.85) / 0.15)!;
    } else {
      return maxStrokeWidth;
    }
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}
