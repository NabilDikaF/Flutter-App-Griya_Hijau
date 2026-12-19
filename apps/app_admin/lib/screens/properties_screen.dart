import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared/shared.dart';

import '../data/admin_models.dart';
import '../data/admin_repository.dart';
import '../widgets/admin_scaffold.dart';

/// Layar daftar & manajemen properti (`/properties`) dengan swipe gesture,
/// filter chip edge-to-edge, dan BottomSheet aksi properti.
class AdminPropertiesScreen extends ConsumerStatefulWidget {
  const AdminPropertiesScreen({super.key});

  @override
  ConsumerState<AdminPropertiesScreen> createState() =>
      _AdminPropertiesScreenState();
}

class _AdminPropertiesScreenState extends ConsumerState<AdminPropertiesScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _isLoading = true;
  Object? _error;
  List<Property> _properties = const <Property>[];
  List<PropertyCategory> _categories = const <PropertyCategory>[];

  int? _selectedCategoryId;
  bool _onlyDrafts = false;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_load);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final AdminRepository repo = ref.read(adminRepositoryProvider);
      final List<PropertyCategory> categories = await repo.getCategories();
      final List<Property> properties = await repo.getAdminProperties();
      if (mounted) {
        setState(() {
          _categories = categories;
          _properties = properties;
          _isLoading = false;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          _error = error;
          _isLoading = false;
        });
      }
    }
  }

  List<Property> get _filteredProperties {
    final String lower = _keyword.trim().toLowerCase();
    return _properties.where((Property item) {
      if (_onlyDrafts && item.isPublished) return false;
      if (!_onlyDrafts &&
          _selectedCategoryId != null &&
          item.propertyCategoryId != _selectedCategoryId) {
        return false;
      }
      if (lower.isNotEmpty) {
        final bool matchTitle = item.title.toLowerCase().contains(lower);
        final bool matchDistrict =
            (item.location?.district ?? '').toLowerCase().contains(lower);
        final bool matchAddress =
            (item.addressDetail ?? '').toLowerCase().contains(lower);
        return matchTitle || matchDistrict || matchAddress;
      }
      return true;
    }).toList(growable: false);
  }

  Future<void> _showPropertyActionsSheet(Property property) async {
    AppHaptics.selection();
    final AdminRepository repo = ref.read(adminRepositoryProvider);
    final String? action = await showAppModalBottomSheet<String>(
      context,
      builder: (BuildContext sheetContext) => SingleChildScrollView(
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
            Text(
              property.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.h3,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              '${property.location?.district ?? '-'} • ${property.availabilityStatus.label}',
              style: AppTypography.captionRegular,
            ),
            const SizedBox(height: AppSpacing.md),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.check_circle_outline,
                color: AppColors.emerald600,
              ),
              title: const Text('Tandai: Tersedia'),
              onTap: () => Navigator.of(sheetContext).pop('status_available'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.bookmark_outline,
                color: AppColors.warningText,
              ),
              title: const Text('Tandai: Dipesan'),
              onTap: () => Navigator.of(sheetContext).pop('status_booked'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.sell_outlined,
                color: AppColors.slate600,
              ),
              title: const Text('Tandai: Terjual'),
              onTap: () => Navigator.of(sheetContext).pop('status_sold'),
            ),
            const Divider(height: 1),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                property.isPublished
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: AppColors.slate600,
              ),
              title: Text(
                property.isPublished
                    ? 'Sembunyikan ke Draft'
                    : 'Publikasikan di Katalog',
              ),
              onTap: () => Navigator.of(sheetContext).pop('toggle_publish'),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(
                Icons.delete_outline,
                color: AppColors.errorText,
              ),
              title: const Text(
                'Hapus / Nonaktifkan',
                style: TextStyle(
                  color: AppColors.errorText,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.of(sheetContext).pop('delete'),
            ),
          ],
        ),
      ),
    );

    if (!mounted || action == null) return;
    switch (action) {
      case 'status_available':
        AppHaptics.light();
        await repo.updatePropertyAvailability(
          property.id,
          AvailabilityStatus.available,
        );
        await _load();
        break;
      case 'status_booked':
        AppHaptics.light();
        await repo.updatePropertyAvailability(
          property.id,
          AvailabilityStatus.booked,
        );
        await _load();
        break;
      case 'status_sold':
        AppHaptics.light();
        await repo.updatePropertyAvailability(
          property.id,
          AvailabilityStatus.sold,
        );
        await _load();
        break;
      case 'toggle_publish':
        AppHaptics.light();
        await repo.updatePropertyPublished(
          property.id,
          !property.isPublished,
        );
        await _load();
        break;
      case 'delete':
        await _handleDeleteOrHide(property);
        break;
    }
  }

  Future<void> _handleDeleteOrHide(Property property) async {
    AppHaptics.heavy();
    final bool? confirmed = await showAppModalBottomSheet<bool>(
      context,
      builder: (BuildContext sheetContext) => SingleChildScrollView(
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
            const Text(
              'Hapus atau Nonaktifkan Properti',
              style: AppTypography.h3,
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Hapus "${property.title}"? Jika properti sudah memiliki riwayat booking, '
              'sistem otomatis menyembunyikannya (Draft) alih-alih menghapus permanen.',
              style: AppTypography.bodyNormal,
            ),
            const SizedBox(height: AppSpacing.lg),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.errorText,
              ),
              onPressed: () {
                AppHaptics.heavy();
                Navigator.of(sheetContext).pop(true);
              },
              child: const Text('Lanjutkan'),
            ),
            const SizedBox(height: AppSpacing.sm),
            OutlinedButton(
              onPressed: () => Navigator.of(sheetContext).pop(false),
              child: const Text('Batal'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      final PropertyDeleteResult result = await ref
          .read(adminRepositoryProvider)
          .deleteOrDeactivateProperty(property.id);
      if (!mounted) return;
      AppHaptics.medium();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result.message)),
      );
      await _load();
    } catch (error) {
      if (mounted) {
        AppHaptics.heavy();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.toString())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Property> visible = _filteredProperties;
    final AdminRepository repo = ref.read(adminRepositoryProvider);

    return AdminScaffold(
      currentPath: '/properties',
      title: 'Kelola Properti',
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('admin_add_property_fab'),
        onPressed: () async {
          AppHaptics.light();
          final Object? changed = await context.push('/properties/new');
          if (changed == true || mounted) {
            await _load();
          }
        },
        icon: const Icon(Icons.add),
        label: const Text('Tambah Properti'),
      ),
      body: _isLoading
          ? const AsyncStateView.loading(message: 'Memuat daftar properti...')
          : _error != null
              ? AsyncStateView.error(
                  message: 'Gagal memuat daftar properti.',
                  onRetry: _load,
                )
              : RefreshIndicator(
                  onRefresh: () {
                    AppHaptics.light();
                    return _load();
                  },
                  child: Scrollbar(
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        0,
                        AppSpacing.pagePadding,
                        0,
                        BottomPadding.of(context, minimum: 96),
                      ),
                      children: <Widget>[
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pagePadding,
                          ),
                          child: TextField(
                            controller: _searchController,
                            onChanged: (String value) {
                              setState(() => _keyword = value);
                            },
                            decoration: InputDecoration(
                              hintText: 'Cari nama properti atau kecamatan...',
                              prefixIcon: const Icon(Icons.search),
                              suffixIcon: _keyword.isNotEmpty
                                  ? IconButton(
                                      tooltip: 'Hapus kata kunci',
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        AppHaptics.selection();
                                        _searchController.clear();
                                        setState(() => _keyword = '');
                                      },
                                    )
                                  : null,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.pagePadding,
                          ),
                          child: Row(
                            children: <Widget>[
                              FilterChip(
                                label: Text('Semua (${_properties.length})'),
                                selected:
                                    !_onlyDrafts && _selectedCategoryId == null,
                                onSelected: (_) {
                                  AppHaptics.selection();
                                  setState(() {
                                    _onlyDrafts = false;
                                    _selectedCategoryId = null;
                                  });
                                },
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              ..._categories.map((PropertyCategory cat) {
                                return Padding(
                                  padding: const EdgeInsets.only(
                                    right: AppSpacing.sm,
                                  ),
                                  child: FilterChip(
                                    label: Text(cat.name),
                                    selected: !_onlyDrafts &&
                                        _selectedCategoryId == cat.id,
                                    onSelected: (_) {
                                      AppHaptics.selection();
                                      setState(() {
                                        _onlyDrafts = false;
                                        _selectedCategoryId = cat.id;
                                      });
                                    },
                                  ),
                                );
                              }),
                              FilterChip(
                                label: Text(
                                  'Draft (${_properties.where((Property p) => !p.isPublished).length})',
                                ),
                                selected: _onlyDrafts,
                                onSelected: (_) {
                                  AppHaptics.selection();
                                  setState(() {
                                    _onlyDrafts = !_onlyDrafts;
                                    if (_onlyDrafts) {
                                      _selectedCategoryId = null;
                                    }
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: AppSpacing.pagePadding,
                          ),
                          child: ReadOnlyViewsBanner(),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        if (visible.isEmpty)
                          const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: AppSpacing.pagePadding,
                            ),
                            child: AsyncStateView.empty(
                              icon: Icons.apartment_outlined,
                              title: 'Tidak ada properti yang cocok',
                              message:
                                  'Ubah kata kunci atau tambahkan unit properti baru.',
                            ),
                          )
                        else
                          ...visible.map((Property item) {
                            Future<void> openEdit() async {
                              await context.push('/properties/${item.id}/edit');
                              await _load();
                            }

                            return Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.pagePadding,
                                0,
                                AppSpacing.pagePadding,
                                AppSpacing.md,
                              ),
                              child: _AdminPropertyCard(
                                property: item,
                                imageUrl: repo.resolveImageUrl(
                                  item.primaryImagePath,
                                ),
                                localBytes: item.primaryImagePath != null
                                    ? repo.getLocalImageBytes(
                                        item.primaryImagePath!,
                                      )
                                    : null,
                                onEdit: openEdit,
                                onOpenActions: () =>
                                    _showPropertyActionsSheet(item),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                ),
    );
  }
}

class _AdminPropertyCard extends StatelessWidget {
  const _AdminPropertyCard({
    required this.property,
    required this.imageUrl,
    required this.localBytes,
    required this.onEdit,
    required this.onOpenActions,
  });

  final Property property;
  final String? imageUrl;
  final Uint8List? localBytes;
  final VoidCallback onEdit;
  final VoidCallback onOpenActions;

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: ValueKey<String>('property_card_${property.id}'),
      background: Container(
        decoration: BoxDecoration(
          color: AppColors.emerald50,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        alignment: Alignment.centerLeft,
        child: const Row(
          children: <Widget>[
            Icon(Icons.edit_outlined, color: AppColors.emerald800),
            SizedBox(width: AppSpacing.sm),
            Text(
              'Ubah',
              style: AppTypography.sectionLabel,
            ),
          ],
        ),
      ),
      secondaryBackground: Container(
        decoration: BoxDecoration(
          color: AppColors.slate100,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        ),
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
        alignment: Alignment.centerRight,
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              'Aksi lainnya',
              style: AppTypography.sectionLabel,
            ),
            SizedBox(width: AppSpacing.sm),
            Icon(Icons.tune_outlined, color: AppColors.slate900),
          ],
        ),
      ),
      confirmDismiss: (DismissDirection direction) async {
        if (direction == DismissDirection.startToEnd) {
          AppHaptics.light();
          onEdit();
        } else if (direction == DismissDirection.endToStart) {
          AppHaptics.light();
          onOpenActions();
        }
        return false;
      },
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  _PropertyThumbnail(
                    imageUrl: imageUrl,
                    localBytes: localBytes,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          property.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.sectionLabel,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          property.location?.district ?? '-',
                          style: AppTypography.captionRegular,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Wrap(
                          spacing: AppSpacing.xs,
                          runSpacing: AppSpacing.xs,
                          children: <Widget>[
                            AvailabilityBadge(
                              status: property.availabilityStatus,
                            ),
                            if (!property.isPublished)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.sm,
                                  vertical: AppSpacing.xs,
                                ),
                                decoration: BoxDecoration(
                                  color: AppColors.slate200,
                                  borderRadius: BorderRadius.circular(
                                    AppSpacing.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  'Draft',
                                  style: AppTypography.caption.copyWith(
                                    color: AppColors.slate900,
                                    fontSize: 11,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Divider(height: AppSpacing.xl),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          property.category?.name ?? 'Properti',
                          style: AppTypography.captionRegular,
                        ),
                        Text(
                          AppFormatters.rupiah(property.price),
                          style: AppTypography.numeric(
                            AppTypography.h3.copyWith(
                              fontSize: 16,
                              color: AppColors.emerald800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ViewsLockBadge(viewsCount: property.viewsCount),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        AppHaptics.selection();
                        onEdit();
                      },
                      icon: const Icon(Icons.edit_outlined, size: 18),
                      label: const Text('Ubah'),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SizedBox(
                    width: AppSpacing.touchTarget,
                    height: AppSpacing.touchTarget,
                    child: IconButton(
                      tooltip: 'Aksi lainnya',
                      style: IconButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          side: const BorderSide(color: AppColors.slate200),
                        ),
                      ),
                      onPressed: onOpenActions,
                      icon: const Icon(
                        Icons.more_horiz,
                        color: AppColors.slate600,
                      ),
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
}

class _PropertyThumbnail extends StatelessWidget {
  const _PropertyThumbnail({
    required this.imageUrl,
    required this.localBytes,
  });

  final String? imageUrl;
  final Uint8List? localBytes;

  @override
  Widget build(BuildContext context) {
    Widget child = const Icon(
      Icons.apartment_outlined,
      color: AppColors.slate500,
    );

    if (localBytes != null) {
      child = Image.memory(localBytes!, fit: BoxFit.cover);
    } else if (imageUrl != null && imageUrl!.isNotEmpty) {
      child = Image.network(
        imageUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const Icon(
          Icons.apartment_outlined,
          color: AppColors.slate500,
        ),
      );
    }

    return Container(
      width: 72,
      height: 56,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.slate100,
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
      ),
      child: child,
    );
  }
}
