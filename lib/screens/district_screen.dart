import 'dart:convert';
import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:flutter/material.dart';
import 'package:legal_mobile/helper/api_helper.dart';
import 'package:legal_mobile/helper/demo_mask.dart';
import 'package:legal_mobile/screens/client_screen.dart';

import '../Common/constant_message/constant_message.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';
import 'contract_list_by_company.dart';


class DistrictScreen extends StatefulWidget {
  final String districtid;
  final String districtname = '';

  const DistrictScreen({super.key, required this.districtid});

  @override
  _DistrictScreenState createState() => _DistrictScreenState();
}

class _DistrictScreenState extends State<DistrictScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Map<String, dynamic>> clients = [];
  List<Map<String, dynamic>> filteredClients = [];
  Map<String, dynamic> districtData = {};
  bool isLoading = false;
  bool isSearching = false;
  final TextEditingController _searchController = TextEditingController();
  int _previousTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _fetchDistrictData(widget.districtid);
    _fetchClients('all');
    print("idiid ${widget.districtid}");
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging &&
          _tabController.index != _previousTabIndex) {
        _previousTabIndex = _tabController.index;

        switch (_tabController.index) {
          case 0:
            _fetchClients('all');
            break;
          case 1:
            _fetchClients('is_accepted');
            break;
          case 2:
            _fetchClients('is_no_accepted');
            break;
        }
      }
    });
    _searchController.addListener(_filterClients);
  }

  Future<void> _fetchDistrictData(String code) async {
    try {
      final api = ApiHelper();
      final response = await api.get('/agents/get_district_info/$code');
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          districtData = data;
        });
      }
    } catch (e) {
      print('Error fetching District : $e');
    }
  }

  Future<void> _fetchClients(String type) async {
    setState(() {
      isLoading = true;
    });
    try {
      final api = ApiHelper();
      final response = await api.get(
        '/agents/list_by_district/${widget.districtid}/$type',
      );
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        setState(() {
          clients = List<Map<String, dynamic>>.from(
            data.map((client) => client as Map<String, dynamic>),
          );
          filteredClients = clients;
        });
      }
    } catch (e) {
      print('Error fetching clients: $e');
    } finally {
      setState(() {
        isLoading = false;
      });
    }
  }

  void _filterClients() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      filteredClients = clients.where((client) {
        final contractNumber = client['contract_number']?.toLowerCase() ?? '';
        final fullName = client['full_name']?.toLowerCase() ?? '';
        final address = client['address']?.toLowerCase() ?? '';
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

  Map<String, Set<String>> selectedColorsPerTab = {
    'all': {},
    'is_accepted': {},
    'is_no_accepted': {},
  };

  String getCurrentTabType() {
    switch (_tabController.index) {
      case 1:
        return 'is_accepted';
      case 2:
        return 'is_no_accepted';
      default:
        return 'all';
    }
  }

  void _showFilterMenuForClients() {
    final currentType = getCurrentTabType();

    Set<String> tempSelected = Set<String>.from(
      selectedColorsPerTab[currentType] ?? {},
    );

    final allList = filteredClients.where((client) {
      if (currentType == 'is_accepted') return client['is_accepted'] == 1;
      if (currentType == 'is_no_accepted') return client['is_accepted'] == 0;
      return true;
    }).toList();

    final redCount = allList.where((e) => e['is_red'] == true).length;
    final whiteCount = allList.where((e) => e['is_red'] != true).length;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            void applyColorFilter(String color, bool? value) {
              setModalState(() {
                if (value == true) {
                  tempSelected.add(color);
                } else {
                  tempSelected.remove(color);
                }
              });

              setState(() {
                selectedColorsPerTab[currentType] = tempSelected;
              });
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.divider,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('filter'.tr(), style: AppTextStyles.headlineSmall),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildFilterChip(
                          icon: Icons.circle,
                          iconColor: AppColors.error,
                          label: '${"form_filter_one".tr()} ($redCount)',
                          selected: tempSelected.contains('red'),
                          onSelected: (value) => applyColorFilter('red', value),
                        ),
                        _buildFilterChip(
                          icon: Icons.circle_outlined,
                          iconColor: AppColors.textSecondary,
                          label: '${"form_filter_two".tr()} ($whiteCount)',
                          selected: tempSelected.contains('white'),
                          onSelected: (value) => applyColorFilter('white', value),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  List<Map<String, dynamic>> _filteredClientsByColor(String type) {
    final filterSet = selectedColorsPerTab[type] ?? {};

    return filteredClients.where((client) {
      final isRed = client['is_red'] == true;

      if (type == 'is_accepted' && client['is_accepted'] != 1) return false;
      if (type == 'is_no_accepted' && client['is_accepted'] != 0) return false;

      bool passesColorFilter = true;
      if (filterSet.isNotEmpty) {
        passesColorFilter = (isRed && filterSet.contains('red')) ||
            (!isRed && filterSet.contains('white'));
      }

      return passesColorFilter;
    }).toList();
  }

  Widget _buildFilterChip({
    required IconData icon,
    required Color iconColor,
    required String label,
    required bool selected,
    required ValueChanged<bool> onSelected,
  }) {
    return FilterChip(
      avatar: Icon(
        icon,
        size: 18,
        color: selected ? AppColors.textOnGold : iconColor,
      ),
      label: Text(
        label,
        style: AppTextStyles.labelMedium.copyWith(
          color: selected ? AppColors.textOnGold : AppColors.textPrimary,
        ),
      ),
      selected: selected,
      onSelected: onSelected,
      selectedColor: AppColors.gold,
      backgroundColor: AppColors.surfaceElevated,
      checkmarkColor: AppColors.textOnGold,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.pill),
        side: BorderSide(
          color: selected ? AppColors.gold : AppColors.divider,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
    );
  }

  int _activeFilterCount() {
    final currentType = getCurrentTabType();
    return (selectedColorsPerTab[currentType] ?? {}).length;
  }

  Widget _buildFilterBadge() {
    final count = _activeFilterCount();
    final active = count > 0;
    return GestureDetector(
      onTap: _showFilterMenuForClients,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? AppColors.gold : Colors.transparent,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(
            color: active ? AppColors.gold : AppColors.divider,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.filter_list,
              size: 18,
              color: active ? AppColors.textOnGold : AppColors.textSecondary,
            ),
            if (active) ...[
              const SizedBox(width: 4),
              Text(
                '$count',
                style: AppTextStyles.labelMedium.copyWith(
                  color: AppColors.textOnGold,
                ),
              ),
            ],
          ],
        ),
      ),
    );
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
                districtData['district_name'] ?? "N/A",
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
                  filteredClients = clients;
                }
              });
            },
          ),
          _buildFilterBadge(),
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
            Tab(text: "${"all".tr()} (${districtData['total'] ?? 0})"),
            Tab(
              text:
                  '${"processed".tr()} (${districtData['accepted_count'] ?? 0})',
            ),
            Tab(
              text:
                  '${"not_processed".tr()} (${(districtData['no_accepted_count'] ?? 0) - (districtData['accepted_client'] ?? 0)})',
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
                _buildClientList('all'),
                _buildClientList('is_accepted'),
                _buildClientList('is_no_accepted'),
              ],
            ),
    );
  }

  Widget _buildClientList(String type) {
    final filteredList = _filteredClientsByColor(type);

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
              final client = filteredList[index];
              return _buildClientCard(client);
            },
          );
  }

  // Widget _buildClientList(String type) {
  //   return ListView.builder(
  //     padding: const EdgeInsets.all(16.0),
  //     itemCount: filteredClients.length,
  //     itemBuilder: (context, index) {
  //       final client = filteredClients[index];
  //       return _buildClientCard(client);
  //     },
  //   );
  // }
  String _buildContractNumberText(Map<String, dynamic> contract) {
    final contractNumber =   DemoMask.contract(contract["contract_number"]) ?? '';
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

  Widget _buildClientCard(Map<String, dynamic> client) {
    final bool isRed = client['is_red'] == true;
    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => ClientScreen(clientid: client["client_id"]),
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
                            child: Text(
                              _buildContractNumberText(client),
                              style: AppTextStyles.labelLarge,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: client["contract_number"]),
                              );
                              SuccessMessage.show(
                                context,
                                "copy_contract_number".tr(),
                              );
                            },
                            customBorder: const CircleBorder(),
                            splashColor: AppColors.gold.withValues(alpha: 0.2),
                            highlightColor: AppColors.gold.withValues(alpha: 0.08),
                            child: const Padding(
                              padding: EdgeInsets.all(8.0),
                              child: Icon(
                                Icons.copy,
                                size: 20,
                                color: AppColors.gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8.0),
                      Text(
                        client["full_name"] ?? '',
                        style: AppTextStyles.bodySmall,
                      ),
                      _buildInfoRow(
                        "sum_of_contract".tr(),
                        "${_formatNumber(client["contract_amount"]!)} ${"sum".tr()}",
                        isRed,
                      ),
                      _buildInfoRow(
                        "current_delay".tr(),
                        "${_formatNumber(client["current_balance_amount"]!)} ${"sum".tr()}",
                        isRed,
                      ),
                      _buildInfoRow(
                        "paid_today_status".tr(),
                        "${_formatNumber(client["total_paid_amount"]!)} ${"sum".tr()}",
                        isRed,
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
                                "${_formatNumber(client["balance_amount"]!)} ${"sum".tr()}",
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
                        "delay_days".tr(),
                        "${client["overdue_time"]} ${"day".tr()} ",
                        isRed,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "adress".tr(),
                        style: AppTextStyles.bodySmall,
                      ),
                      _buildInfoRowFullText(
                        client["address"] ?? '',
                        isRed,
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

  Widget _buildInfoRow(String title, String value, _) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              title,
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
}
