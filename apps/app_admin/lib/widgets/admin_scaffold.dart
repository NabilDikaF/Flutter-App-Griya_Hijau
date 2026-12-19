import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../data/admin_models.dart';
import '../data/admin_repository.dart';

/// Kerangka navigasi utama Aplikasi Admin berbasis Material 3 Android native.
/// Menggunakan Bottom NavigationBar + Account BottomSheet tanpa Drawer duplikat.
class AdminScaffold extends ConsumerWidget {
  const AdminScaffold({
    super.key,
    required this.currentPath,
    required this.title,
    required this.body,
    this.showAppBar = true,
    this.showBackButton = false,
    this.showBottomNav = true,
    this.floatingActionButton,
    this.actions,
  });

  final String currentPath;
  final String title;
  final Widget body;
  final bool showAppBar;
  final bool showBackButton;
  final bool showBottomNav;
  final Widget? floatingActionButton;
  final List<Widget>? actions;

  int get _selectedIndex {
    if (currentPath.startsWith('/properties')) return 1;
    if (currentPath.startsWith('/bookings')) return 2;
    if (currentPath.startsWith('/master-data')) return 3;
    return 0;
  }

  void _navigateTab(BuildContext context, int index) {
    if (index != _selectedIndex) {
      AppHaptics.selection();
    }
    switch (index) {
      case 0:
        context.go('/dashboard');
        break;
      case 1:
        context.go('/properties');
        break;
      case 2:
        context.go('/bookings');
        break;
      case 3:
        context.go('/master-data');
        break;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: showAppBar
          ? AppBar(
              automaticallyImplyLeading: false,
              titleSpacing:
                  showBackButton ? 0 : AppSpacing.pagePadding,
              leading: showBackButton
                  ? IconButton(
                      tooltip: 'Kembali',
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () {
                        AppHaptics.selection();
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/dashboard');
                        }
                      },
                    )
                  : null,
              title: Text(title),
              actions: <Widget>[
                ...?actions,
                const AdminAccountAvatarButton(),
              ],
            )
          : null,
      body: body,
      floatingActionButton: floatingActionButton,
      bottomNavigationBar: showBottomNav
          ? NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (int index) => _navigateTab(context, index),
              destinations: const <NavigationDestination>[
                NavigationDestination(
                  icon: Icon(Icons.analytics_outlined),
                  selectedIcon: Icon(
                    Icons.analytics,
                    color: AppColors.emerald800,
                  ),
                  label: 'Riset Pasar',
                ),
                NavigationDestination(
                  icon: Icon(Icons.apartment_outlined),
                  selectedIcon: Icon(
                    Icons.apartment,
                    color: AppColors.emerald800,
                  ),
                  label: 'Properti',
                ),
                NavigationDestination(
                  icon: Icon(Icons.assignment_ind_outlined),
                  selectedIcon: Icon(
                    Icons.assignment_ind,
                    color: AppColors.emerald800,
                  ),
                  label: 'Leads',
                ),
                NavigationDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(
                    Icons.tune,
                    color: AppColors.emerald800,
                  ),
                  label: 'Master',
                ),
              ],
            )
          : null,
    );
  }
}

/// Tombol avatar akun admin di AppBar/SliverAppBar yang membuka Account BottomSheet.
class AdminAccountAvatarButton extends ConsumerWidget {
  const AdminAccountAvatarButton({super.key});

  Future<void> _openAccountSheet(
    BuildContext context,
    WidgetRef ref,
    AdminSessionUser? user,
  ) async {
    AppHaptics.selection();
    await showAppModalBottomSheet<void>(
      context,
      builder: (BuildContext sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.pagePadding,
          0,
          AppSpacing.pagePadding,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Row(
              children: <Widget>[
                CircleAvatar(
                  radius: 24,
                  backgroundColor: AppColors.emerald100,
                  child: Text(
                    user?.avatarInitial ?? 'A',
                    style: AppTypography.h3.copyWith(
                      color: AppColors.emerald800,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Admin Terautentikasi',
                        style: AppTypography.caption,
                      ),
                      Text(
                        user?.email ?? '-',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.sectionLabel,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.tune_outlined,
                color: AppColors.emerald600,
              ),
              title: const Text('Master Data & Akun'),
              onTap: () {
                AppHaptics.selection();
                Navigator.of(sheetContext).pop();
                context.go('/master-data');
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.logout,
                color: AppColors.errorText,
              ),
              title: const Text(
                'Keluar',
                style: TextStyle(
                  color: AppColors.errorText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () async {
                AppHaptics.light();
                Navigator.of(sheetContext).pop();
                await ref.read(adminSessionProvider).signOut();
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AdminSessionUser? user = ref.watch(adminSessionProvider).currentUser;

    return Tooltip(
      message: 'Akun Admin',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _openAccountSheet(context, ref, user),
        child: SizedBox(
          width: AppSpacing.touchTarget,
          height: AppSpacing.touchTarget,
          child: Center(
            child: CircleAvatar(
              radius: 17,
              backgroundColor: AppColors.emerald100,
              child: Text(
                user?.avatarInitial ?? 'A',
                style: AppTypography.sectionLabel.copyWith(
                  color: AppColors.emerald800,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Badge status funnel booking (`bookings.funnel_status`).
class FunnelStatusBadge extends StatelessWidget {
  const FunnelStatusBadge({super.key, required this.status});

  final FunnelStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color bg, Color fg) = switch (status) {
      FunnelStatus.newLead => (AppColors.emerald100, AppColors.emerald800),
      FunnelStatus.contacted => (AppColors.slate100, AppColors.slate900),
      FunnelStatus.surveyScheduled => (AppColors.warningBg, AppColors.warningText),
      FunnelStatus.officeVisit => (const Color(0xFFDBEAFE), const Color(0xFF1E40AF)),
      FunnelStatus.closedWon => (AppColors.emerald500, AppColors.white),
      FunnelStatus.closedLost => (AppColors.errorBg, AppColors.errorText),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Text(
        status.label,
        style: AppTypography.caption.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }
}

/// Tampilan angka dilihat read-only berikon mata + gembok (Figma `1:3513` / `1:3710`).
class ViewsLockBadge extends StatelessWidget {
  const ViewsLockBadge({super.key, required this.viewsCount});

  final int viewsCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.slate100,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.visibility_outlined,
            size: 14,
            color: AppColors.slate600,
          ),
          const SizedBox(width: 4),
          Text(
            AppFormatters.number(viewsCount),
            style: AppTypography.caption.copyWith(
              color: AppColors.slate900,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 4),
          const Icon(
            Icons.lock_outline,
            size: 12,
            color: AppColors.slate500,
          ),
        ],
      ),
    );
  }
}

/// Banner penjelas read-only `views_count` sesuai Figma `1:3389`.
class ReadOnlyViewsBanner extends StatelessWidget {
  const ReadOnlyViewsBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.slate100,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.slate200),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.lock_outline,
            size: 18,
            color: AppColors.slate600,
          ),
          SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              'Jumlah dilihat dihitung otomatis dari halaman detail pelanggan dan tidak dapat diubah manual.',
              style: AppTypography.captionRegular,
            ),
          ),
        ],
      ),
    );
  }
}
