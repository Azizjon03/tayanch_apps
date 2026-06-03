import 'package:auto_route/auto_route.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:legal_mobile/helper/db_helper.dart';
import 'package:legal_mobile/screens/obhod_tasks_page.dart';
import 'package:legal_mobile/screens/profile/widgets/profile_navigation_item.dart';
import 'package:legal_mobile/screens/home_page/tools_page/release_notes_page.dart';
import 'package:legal_mobile/screens/home_page/tools_page/unsent_tree_actions_page.dart';
import 'package:legal_mobile/services/environment_manager.dart';

/// Tools page displaying utility navigation options.
@RoutePage()
class ToolsPage extends StatefulWidget {
  const ToolsPage({super.key});

  @override
  State<ToolsPage> createState() => _ToolsPageState();
}

class _ToolsPageState extends State<ToolsPage> {
  int _unsentTasksCount = 0;
  int _unsentTreeActionsCount = 0;

  @override
  void initState() {
    super.initState();
    _loadUnsentCounts();
  }

  Future<void> _loadUnsentCounts() async {
    try {
      final dbHelperThree = DatabaseHelperThree.instance;
      final unsentTasks = await dbHelperThree.queryNotSentFormsLocal();

      final dbHelperTreeActions = DatabaseHelperTreeActions.instance;
      final unsentTreeActions = await dbHelperTreeActions.getUnsyncedCount();

      if (mounted) {
        setState(() {
          _unsentTasksCount = unsentTasks.length;
          _unsentTreeActionsCount = unsentTreeActions;
        });
      }
    } catch (e) {
      debugPrint('Error loading unsent counts: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: Text(
          "tools_title".tr(),
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        elevation: 0,
        scrolledUnderElevation: 2,
      ),
      body: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Section header
            Padding(
              padding: const EdgeInsets.only(left: 4, bottom: 12),
              child: Text(
                'tools_section_title'.tr(),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.5,
                ),
              ),
            ),

            // Navigation items
            ProfileNavigationItem(
              title: 'unsent_task'.tr(),
              leadingIcon: Icons.pending_actions_rounded,
              trailing: _unsentTasksCount > 0
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.red,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _unsentTasksCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_forward_ios, size: 16, color: colorScheme.onSurfaceVariant),
                      ],
                    )
                  : null,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => ObhodTasksPage()),
                ).then((_) => _loadUnsentCounts());
              },
            ),
            const SizedBox(height: 8),

            ProfileNavigationItem(
              title: 'unsent_actions'.tr(),
              leadingIcon: Icons.account_tree_rounded,
              iconColor: Colors.indigo,
              trailing: _unsentTreeActionsCount > 0
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.indigo,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _unsentTreeActionsCount.toString(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Icon(Icons.arrow_forward_ios, size: 16, color: colorScheme.onSurfaceVariant),
                      ],
                    )
                  : null,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const UnsentTreeActionsPage(),
                  ),
                ).then((_) => _loadUnsentCounts());
              },
            ),
            const SizedBox(height: 8),

            // Release notes - only visible in test mode
            if (EnvironmentManager().isTestMode) ...[
              ProfileNavigationItem(
                title: 'release_notes'.tr(),
                leadingIcon: Icons.new_releases_rounded,
                iconColor: Colors.teal,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => const ReleaseNotesPage(),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
