import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Menampilkan Material 3 ModalBottomSheet dengan drag handle, safe area bawah,
/// dan penyesuaian otomatis terhadap tinggi keyboard (`viewInsets.bottom`).
Future<T?> showAppModalBottomSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
  bool isScrollControlled = true,
  bool showDragHandle = true,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: isScrollControlled,
    useSafeArea: true,
    showDragHandle: showDragHandle,
    backgroundColor: AppColors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSpacing.sheetRadius),
      ),
    ),
    clipBehavior: Clip.antiAlias,
    builder: (BuildContext sheetContext) {
      final double keyboardInset = MediaQuery.viewInsetsOf(sheetContext).bottom;
      return Padding(
        padding: EdgeInsets.only(bottom: keyboardInset),
        child: SafeArea(
          top: false,
          child: builder(sheetContext),
        ),
      );
    },
  );
}

/// Jarak bawah adaptif untuk konten scrollable agar aman dari system gesture bar.
class BottomPadding extends StatelessWidget {
  const BottomPadding({
    super.key,
    this.minimum = AppSpacing.lg,
  });

  final double minimum;

  static double of(
    BuildContext context, {
    double minimum = AppSpacing.lg,
  }) {
    final double viewPadding = MediaQuery.viewPaddingOf(context).bottom;
    return math.max(viewPadding, minimum);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(height: of(context, minimum: minimum));
  }
}
