import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

/// Kerangka navigasi utama Customer App berbasis Material 3 Android native.
class CustomerScaffold extends StatelessWidget {
  const CustomerScaffold({
    super.key,
    required this.currentPath,
    required this.body,
    this.title,
    this.showAppBar = true,
    this.showBackButton = false,
    this.showBottomNav = true,
    this.bottomNavigationBar,
  });

  final String currentPath;
  final Widget body;
  final String? title;
  final bool showAppBar;
  final bool showBackButton;
  final bool showBottomNav;
  final Widget? bottomNavigationBar;

  int get _selectedIndex {
    if (currentPath.startsWith('/katalog')) return 1;
    if (currentPath.startsWith('/cek-booking')) return 2;
    if (currentPath.startsWith('/tentang-kami')) return 3;
    return 0;
  }

  void _navigateTab(BuildContext context, int index) {
    if (index != _selectedIndex) {
      AppHaptics.selection();
    }
    switch (index) {
      case 0:
        context.go('/');
        break;
      case 1:
        context.go('/katalog');
        break;
      case 2:
        context.go('/cek-booking');
        break;
      case 3:
        context.go('/tentang-kami');
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: showAppBar
          ? AppBar(
              automaticallyImplyLeading: false,
              titleSpacing: AppSpacing.pagePadding,
              leading: showBackButton
                  ? IconButton(
                      tooltip: 'Kembali',
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () {
                        AppHaptics.selection();
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.go('/');
                        }
                      },
                    )
                  : null,
              title: title != null ? Text(title!) : const CustomerBrandTitle(),
            )
          : null,
      body: body,
      bottomNavigationBar: bottomNavigationBar ??
          (showBottomNav && !showBackButton && currentPath != '/booking-berhasil'
              ? NavigationBar(
                  selectedIndex: _selectedIndex,
                  onDestinationSelected: (int index) =>
                      _navigateTab(context, index),
                  destinations: const <NavigationDestination>[
                    NavigationDestination(
                      icon: Icon(Icons.home_outlined),
                      selectedIcon: Icon(
                        Icons.home,
                        color: AppColors.emerald800,
                      ),
                      label: 'Beranda',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.apartment_outlined),
                      selectedIcon: Icon(
                        Icons.apartment,
                        color: AppColors.emerald800,
                      ),
                      label: 'Katalog',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.fact_check_outlined),
                      selectedIcon: Icon(
                        Icons.fact_check,
                        color: AppColors.emerald800,
                      ),
                      label: 'Cek Booking',
                    ),
                    NavigationDestination(
                      icon: Icon(Icons.info_outline),
                      selectedIcon: Icon(
                        Icons.info,
                        color: AppColors.emerald800,
                      ),
                      label: 'Tentang Kami',
                    ),
                  ],
                )
              : null),
    );
  }
}

/// Identitas ringkas Griya Hijau pada AppBar / SliverAppBar Customer App.
class CustomerBrandTitle extends StatelessWidget {
  const CustomerBrandTitle({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: AppColors.emerald500,
            borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
          ),
          child: const Icon(
            Icons.home_work_outlined,
            color: AppColors.white,
            size: 18,
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                CompanyConfig.brandName,
                style: AppTypography.sectionLabel.copyWith(fontSize: 15),
              ),
              const Text(
                CompanyConfig.companyName,
                style: AppTypography.captionRegular,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
