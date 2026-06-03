import 'package:buttons_tabbar/buttons_tabbar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:legal_mobile/services/TextStyle.dart';
import 'package:legal_mobile/helper/api_helper.dart';
import 'package:legal_mobile/helper/colors.dart';
import 'package:legal_mobile/helper/demo_mask.dart';
import 'package:legal_mobile/theme/app_colors.dart' as t;
import 'package:legal_mobile/theme/app_spacing.dart';

class ContractScreen extends StatefulWidget {
  final int contractId;

  const ContractScreen({super.key, required this.contractId});

  @override
  _ContractScreenState createState() => _ContractScreenState();
}

class _ContractScreenState extends State<ContractScreen> {
  late ValueNotifier<bool> loading;

  @override
  void initState() {
    super.initState();
    loading = ValueNotifier<bool>(false);
  }

  @override
  void dispose() {
    loading.dispose();
    super.dispose();
  }

  Future<Map<String, dynamic>> fetchContractData() async {
    final api = ApiHelper();
    final response = await api.get(
      '/agents/client/contract/${widget.contractId}',
    );
    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load contract data');
    }
  }

  Future<void> handleUpdate() async {
    ApiHelper api = ApiHelper();
    loading.value = true;

    try {
      final response = await api.get(
        '/clients/contract/${widget.contractId}/update',
      );
      if (response.statusCode == 200) {
        // Ma'lumotlarni qayta yuklashni boshlash uchun `setState`dan foydalanamiz
        setState(() {
          fetchContractData(); // FutureBuilder ma'lumotlarini yangilash
        });
      }
    } catch (error) {
      print('Xatolik yuz berdi: $error');
    } finally {
      print('Yakunlandi');
      loading.value = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, dynamic>>(
      future: fetchContractData(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: AppColors.mainBackColor,
            appBar: AppBar(
              title: Text(
                "user_information".tr(),
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            body: const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.primaryColor,
                ),
              ),
            ),
          );
        } else if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: AppColors.mainBackColor,
            appBar: AppBar(
              backgroundColor: AppColors.primaryColor,
              iconTheme: const IconThemeData(color: AppColors.textColor),
              title: Text(
                'user_information'.tr(),
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
            body: const Center(
              child: Text(
                'Ошибка загрузки данных',
                style: TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          );
        } else {
          final contractData = snapshot.data!;
          return DefaultTabController(
            length: 4,
            child: Scaffold(
              backgroundColor: AppColors.mainBackColor,
              appBar: AppBar(
                title: Text(
                  'user_information'.tr(),
                  style: TextStyle(fontWeight: FontWeight.w500),
                ),
                centerTitle: true,
                actions: [
                  ValueListenableBuilder<bool>(
                    valueListenable: loading,
                    builder: (context, isLoading, child) {
                      if (isLoading) {
                        // Agar `loading` true bo'lsa CircularProgressIndicator ko'rsatiladi
                        return Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(
                              AppColors.primaryColor,
                            ), // Rangni AppBar rangiga moslang
                          ),
                        );
                      } else {
                        return IconButton(
                          onPressed: handleUpdate,
                          icon: Icon(Icons.autorenew),
                        );
                      }
                    },
                  ),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(60),
                  child: Container(
                    color: t.AppColors.navy,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Align(
                      alignment: Alignment.center,
                      child: ButtonsTabBar(
                        tabs: [
                          Tab(text: 'phote'.tr()),
                          Tab(text: 'products'.tr()),
                          Tab(text: 'payments'.tr()),
                          Tab(text: 'actions'.tr()),
                        ],
                        labelStyle: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color: t.AppColors.textOnGold,
                        ),
                        unselectedLabelStyle: const TextStyle(
                          fontWeight: FontWeight.w500,
                          fontSize: 13,
                          color: t.AppColors.textSecondary,
                        ),
                        backgroundColor: t.AppColors.gold,
                        unselectedBackgroundColor: t.AppColors.surfaceElevated,
                        radius: AppRadius.pill,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                        ),
                        elevation: 0,
                        physics: const BouncingScrollPhysics(),
                      ),
                    ),
                  ),
                ),
              ),
              body: Column(
                children: [
                  Expanded(
                    child: TabBarView(
                      children: [
                        PhotosTab(contractData: contractData),
                        ProductsTab(contractData: contractData),
                        PaymentsTab(contractData: contractData),
                        CallTasksTab(contractId: widget.contractId),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }
}

class PhotosTab extends StatelessWidget {
  final Map<String, dynamic> contractData;

  const PhotosTab({super.key, required this.contractData});

  @override
  Widget build(BuildContext context) {
    if (contractData['photos'].isEmpty) {
      return Center(child: Text('no_data'.tr()));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(8.0),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, // Har bir qatorda 2 ta rasm
        crossAxisSpacing: 8.0, // Qator orasidagi masofa
        mainAxisSpacing: 8.0, // Ustun orasidagi masofa
        childAspectRatio: 1, // Kenglik va balandlik nisbati (kvadrat)
      ),
      itemCount: contractData['photos'].length,
      itemBuilder: (context, index) {
        final photo = DemoMask.imageUrl(
          contractData['photos'][index]['photo'],
        );
        return GestureDetector(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => FullScreenImage(imageUrl: photo),
              ),
            );
          },
          child: Card(
            elevation: 3,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0), // Chekka radius
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(
                12.0,
              ), // Rasmning chekkalarini yumaloqlash
              child: Image.network(photo, fit: BoxFit.cover),
            ),
          ),
        );
      },
    );
  }
}

class FullScreenImage extends StatelessWidget {
  final String imageUrl;

  const FullScreenImage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: InteractiveViewer(
          panEnabled: true,
          minScale: 1.0,
          maxScale: 5.0,
          child: Image.network(imageUrl),
        ),
      ),
    );
  }
}

class ProductsTab extends StatelessWidget {
  final Map<String, dynamic> contractData;

  const ProductsTab({super.key, required this.contractData});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: contractData['products'].length,
      itemBuilder: (context, index) {
        return Container(
          decoration: BoxDecoration(
            color: AppColors.subColor,
            borderRadius: BorderRadius.circular(16),
          ),
          margin: const EdgeInsets.only(top: 10, right: 10, left: 10),
          child: ListTile(
            title: Text(
              contractData['products'][index]['product_name'],
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Цена', style: TextStyle(color: AppColors.subTextColor)),
                Text(
                  "${contractData['products'][index]['product_price']}",
                  style: TextStyle(color: AppColors.textColorBlack),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class PaymentsTab extends StatelessWidget {
  final Map<String, dynamic> contractData;

  const PaymentsTab({super.key, required this.contractData});

  @override
  Widget build(BuildContext context) {
    if (contractData['payments'].isEmpty) {
      return Center(child: Text('no_data'.tr()));
    }

    return Container(
      color: AppColors.subColor, // Oq fon
      child: ListView.builder(
        itemCount: contractData['payments'].length,
        itemBuilder: (context, index) {
          final payment = contractData['payments'][index];
          final paymentSum = payment['payment_sum'] != null
              ? double.tryParse(payment['payment_sum'].toString()) ?? 0.0
              : 0.0;
          final formattedSum = NumberFormat.currency(
            locale: 'ru_RU',
            symbol: 'сум',
          ).format(paymentSum);

          // Sana formatini o'zgartirish
          final paymentDate = payment['payment_date'] != null
              ? DateFormat(
                  'dd/MM/yyyy',
                ).format(DateTime.parse(payment['payment_date']))
              : 'N/A';

          return Card(
            margin: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
            color: AppColors.subColor, // Karta foni oq
            child: ListTile(
              contentPadding: EdgeInsets.all(
                16.0,
              ), // ListTile ichidagi bo'shliqni sozlash
              title: Row(
                mainAxisAlignment: MainAxisAlignment
                    .spaceBetween, // Status va Titleni ikki tomonga surish
                children: [
                  Text(
                    'Платеж №${payment['payment_no']}',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  _buildStatusBadge(
                    payment['payment_status'],
                  ), // Statusni qo'shish
                ],
              ),
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  RichTextWidget(
                    label: 'Карта: ',
                    value: payment['payment_card'] ?? 'N/A',
                  ),
                  RichTextWidget(
                    label: 'Тип: ',
                    value: payment['payment_type'] ?? 'N/A',
                  ),
                  RichTextWidget(
                    label: 'Источник: ',
                    value: payment['payment_source'] ?? 'N/A',
                  ),
                  RichTextWidget(label: 'Сумма: ', value: formattedSum),
                  RichTextWidget(label: 'Дата: ', value: paymentDate),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color badgeColor;
    String badgeText;
    switch (status) {
      case 'Оплачен':
        badgeColor = t.AppColors.success;
        badgeText = status;
        break;

      case 'не оплачено':
        badgeColor = t.AppColors.error;
        badgeText = 'не оплачено';
        break;
      default:
        badgeColor = t.AppColors.success;
        badgeText = status;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      decoration: BoxDecoration(
        color: badgeColor,
        borderRadius: BorderRadius.circular(6.0),
      ),
      child: Text(badgeText, style: TextStyle(color: AppColors.textColor)),
    );
  }
}

// Call Task Models
class CallTaskClient {
  final int id;
  final String fullName;

  CallTaskClient({required this.id, required this.fullName});

  factory CallTaskClient.fromJson(Map<String, dynamic> json) {
    return CallTaskClient(id: json['id'], fullName: json['full_name'] ?? '');
  }
}

class CallTaskContract {
  final int id;
  final int clientId;
  final int companyId;
  final String contractNumber;
  final String startDate;

  CallTaskContract({
    required this.id,
    required this.clientId,
    required this.companyId,
    required this.contractNumber,
    required this.startDate,
  });

  factory CallTaskContract.fromJson(Map<String, dynamic> json) {
    return CallTaskContract(
      id: json['id'],
      clientId: json['client_id'],
      companyId: json['company_id'],
      contractNumber: json['contract_number'] ?? '',
      startDate: json['start_date'] ?? '',
    );
  }
}

class CallTaskUser {
  final int id;
  final String name;

  CallTaskUser({required this.id, required this.name});

  factory CallTaskUser.fromJson(Map<String, dynamic> json) {
    return CallTaskUser(id: json['id'], name: json['name'] ?? '');
  }
}

class TaskTypeInfo {
  final int id;
  final String name;
  final String description;
  final String? origin;

  TaskTypeInfo({
    required this.id,
    required this.name,
    required this.description,
    this.origin,
  });

  factory TaskTypeInfo.fromJson(Map<String, dynamic> json) {
    return TaskTypeInfo(
      id: json['id'],
      name: json['name'] ?? '',
      description: json['description'] ?? '',
      origin: json['origin'],
    );
  }
}

class CallTask {
  final int id;
  final String? callUniqueId;
  final int clientId;
  final int companyId;
  final int contractId;
  final int userId;
  final String phoneNumber;
  final String description;
  final String status;
  final String taskType;
  final String? subTask;
  final String? addressType;
  final String? notificationType;
  final String startDate;
  final int? overdueTime;
  final double? overdueAmount;
  final String? originatorType;
  final int? originatorUserId;
  final String? originatorMessageId;
  final String? originatorExternalId;
  final Map<String, dynamic>? extraData;
  final String createdAt;
  final String updatedAt;
  final CallTaskClient client;
  final CallTaskContract? contract;
  final CallTaskUser user;
  final TaskTypeInfo? type;

  CallTask({
    required this.id,
    this.callUniqueId,
    required this.clientId,
    required this.companyId,
    required this.contractId,
    required this.userId,
    required this.phoneNumber,
    required this.description,
    required this.status,
    required this.taskType,
    this.subTask,
    this.addressType,
    this.notificationType,
    required this.startDate,
    this.overdueTime,
    this.overdueAmount,
    this.originatorType,
    this.originatorUserId,
    this.originatorMessageId,
    this.originatorExternalId,
    this.extraData,
    required this.createdAt,
    required this.updatedAt,
    required this.client,
    this.contract,
    required this.user,
    this.type,
  });

  factory CallTask.fromJson(Map<String, dynamic> json) {
    return CallTask(
      id: json['id'],
      callUniqueId: json['call_unique_id'],
      clientId: json['client_id'],
      companyId: json['company_id'],
      contractId: json['contract_id'],
      userId: json['user_id'],
      phoneNumber: json['phone_number'] ?? '',
      description: json['description'] ?? '',
      status: json['status'] ?? 'new',
      taskType: json['task_type'] ?? '',
      subTask: json['sub_task'],
      addressType: json['address_type'],
      notificationType: json['notification_type'],
      startDate: json['start_date'] ?? '',
      overdueTime: json['overdue_time'],
      overdueAmount: json['overdue_amount'] != null
          ? double.tryParse(json['overdue_amount'].toString())
          : null,
      originatorType: json['originator_type'],
      originatorUserId: json['originator_user_id'],
      originatorMessageId: json['originator_message_id'],
      originatorExternalId: json['originator_external_id'],
      extraData: json['extra_data'],
      createdAt: json['created_at'] ?? '',
      updatedAt: json['updated_at'] ?? '',
      client: CallTaskClient.fromJson(
        json['client'] ?? {'id': 0, 'full_name': ''},
      ),
      contract: json['contract'] != null
          ? CallTaskContract.fromJson(json['contract'])
          : null,
      user: CallTaskUser.fromJson(json['user'] ?? {'id': 0, 'name': ''}),
      type: json['type'] != null ? TaskTypeInfo.fromJson(json['type']) : null,
    );
  }
}

class CallTasksResponse {
  final int currentPage;
  final int perPage;
  final int total;
  final List<CallTask> data;

  CallTasksResponse({
    required this.currentPage,
    required this.perPage,
    required this.total,
    required this.data,
  });

  factory CallTasksResponse.fromJson(Map<String, dynamic> json) {
    final result = json['result'] ?? json;
    return CallTasksResponse(
      currentPage: result['current_page'] ?? 1,
      perPage: result['per_page'] ?? 10,
      total: result['total'] ?? 0,
      data:
          (result['data'] as List<dynamic>?)
              ?.map((e) => CallTask.fromJson(e))
              .toList() ??
          [],
    );
  }
}

// Call Tasks Tab Widget
class CallTasksTab extends StatefulWidget {
  final int contractId;

  const CallTasksTab({super.key, required this.contractId});

  @override
  State<CallTasksTab> createState() => _CallTasksTabState();
}

class _CallTasksTabState extends State<CallTasksTab> {
  final List<CallTask> _tasks = [];
  bool _isLoading = false;
  bool _hasMore = true;
  int _currentPage = 1;
  final int _perPage = 15;
  String? _error;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchTasks();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoading && _hasMore) {
        _fetchTasks();
      }
    }
  }

  Future<void> _fetchTasks() async {
    if (_isLoading) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final api = ApiHelper();
      final response = await api.post(
        '/calls/tasks/contract_list/${widget.contractId}',
        {'page': _currentPage, 'per_page': _perPage},
      );

      print('=== CALL TASKS RESPONSE ===');
      print('Status Code: ${response.statusCode}');
      print('Response Body: ${response.body}');
      print('===========================');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final taskResponse = CallTasksResponse.fromJson(data);

        setState(() {
          _tasks.addAll(taskResponse.data);
          _currentPage++;
          _hasMore = _tasks.length < taskResponse.total;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'error_loading_tasks'.tr();
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error fetching call tasks: $e');
      setState(() {
        _error = 'error_loading_tasks'.tr();
        _isLoading = false;
      });
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _tasks.clear();
      _currentPage = 1;
      _hasMore = true;
      _error = null;
    });
    await _fetchTasks();
  }

  IconData _getTaskTypeIcon(String taskType) {
    switch (taskType) {
      case 'call':
        return Icons.phone;
      case 'payment_data':
        return Icons.payment;
      case 'reminder':
        return Icons.alarm;
      default:
        return Icons.task;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_error != null && _tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: t.AppColors.error),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton(onPressed: _refresh, child: Text('retry'.tr())),
          ],
        ),
      );
    }

    if (_tasks.isEmpty && !_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.task_outlined, size: 64, color: t.AppColors.divider),
            const SizedBox(height: 16),
            Text(
              'no_actions'.tr(),
              style: const TextStyle(fontSize: 16, color: AppColors.subTextColor),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _tasks.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _tasks.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final task = _tasks[index];
          return _CallTaskCard(
            task: task,
            taskTypeIcon: _getTaskTypeIcon(task.taskType),
          );
        },
      ),
    );
  }
}

// Call Task Card Widget
class _CallTaskCard extends StatelessWidget {
  final CallTask task;
  final IconData taskTypeIcon;

  const _CallTaskCard({required this.task, required this.taskTypeIcon});

  DateTime? _parseDate(String dateStr) {
    try {
      // Handle format: 2025.12.12 10:41:00
      final normalized = dateStr.replaceAll('.', '-');
      return DateTime.parse(normalized);
    } catch (e) {
      return null;
    }
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    String? value,
  }) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.subTextColor),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: TextStyle(fontSize: 12, color: AppColors.subTextColor),
        ),
        Expanded(
          child: Text(
            value != null && value.isNotEmpty ? value : '-',
            style: TextStyle(
              fontSize: 12,
              color: value != null && value.isNotEmpty
                  ? AppColors.textColorBlack
                  : t.AppColors.textMuted,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row with description as title
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(taskTypeIcon, color: AppColors.primaryColor, size: 24),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    task.type?.description.isNotEmpty == true
                        ? task.type!.description
                        : task.taskType.replaceAll('_', ' ').toUpperCase(),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Address type (order from tree_actions_data.dart)
            if (task.addressType != null && task.addressType!.isNotEmpty) ...[
              _buildInfoRow(
                icon: Icons.location_on,
                label: 'address_type'.tr(),
                value: task.addressType,
              ),
              const SizedBox(height: 6),
            ],

            // Notification type
            if (task.notificationType != null &&
                task.notificationType!.isNotEmpty) ...[
              _buildInfoRow(
                icon: Icons.notifications,
                label: 'notification_type'.tr(),
                value: task.notificationType,
              ),
              const SizedBox(height: 6),
            ],

            // Task type (showing type.description)
            if (task.type?.description.isNotEmpty == true) ...[
              _buildInfoRow(
                icon: Icons.assignment,
                label: 'task_type'.tr(),
                value: task.type!.description,
              ),
              const SizedBox(height: 6),
            ],

            // Sub task
            if (task.subTask != null && task.subTask!.isNotEmpty) ...[
              _buildInfoRow(
                icon: Icons.subdirectory_arrow_right,
                label: 'sub_task'.tr(),
                value: task.subTask,
              ),
              const SizedBox(height: 6),
            ],

            // Overdue amount
            if (task.overdueAmount != null && task.overdueAmount! > 0) ...[
              Row(
                children: [
                  Icon(Icons.money_off, size: 18, color: t.AppColors.error),
                  const SizedBox(width: 8),
                  Text(
                    NumberFormat.currency(
                      locale: 'ru_RU',
                      symbol: 'сум',
                    ).format(task.overdueAmount),
                    style: TextStyle(
                      fontSize: 14,
                      color: t.AppColors.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],

            // User info
            Row(
              children: [
                Icon(Icons.person_outline, size: 18, color: AppColors.subTextColor),
                const SizedBox(width: 8),
                Text(
                  DemoMask.name(task.user.name),
                  style: TextStyle(fontSize: 13, color: AppColors.subTextColor),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // Dates
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: AppColors.subTextColor,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _parseDate(task.startDate) != null
                          ? DateFormat(
                              'dd.MM.yyyy',
                            ).format(_parseDate(task.startDate)!)
                          : task.startDate,
                      style: TextStyle(fontSize: 12, color: AppColors.subTextColor),
                    ),
                  ],
                ),
                Text(
                  _parseDate(task.createdAt) != null
                      ? DateFormat('HH:mm').format(_parseDate(task.createdAt)!)
                      : '',
                  style: TextStyle(fontSize: 12, color: AppColors.subTextColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
