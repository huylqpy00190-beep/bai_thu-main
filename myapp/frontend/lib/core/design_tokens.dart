import 'package:flutter/material.dart';

/// Mô tả bộ màu hiển thị cho một trạng thái (bàn, đơn hàng, thanh toán, vai trò).
class StatusStyle {
  final Color color;
  final Color background;
  final String label;

  const StatusStyle({
    required this.color,
    required this.background,
    required this.label,
  });
}

/// Mốc kích thước màn hình chuẩn hóa cho toàn bộ ứng dụng (Mobile / Tablet / Desktop).
abstract final class AppBreakpoints {
  static const double mobile = 680;
  static const double tablet = 900;
  static const double desktop = 1120;

  static bool isMobileWidth(double width) => width < mobile;
  static bool isTabletWidth(double width) => width >= mobile && width < tablet;
  static bool isDesktopWidth(double width) => width >= tablet;
  static bool isWideDesktopWidth(double width) => width >= desktop;

  static bool isMobile(BuildContext context) =>
      isMobileWidth(MediaQuery.sizeOf(context).width);

  static bool isTablet(BuildContext context) =>
      isTabletWidth(MediaQuery.sizeOf(context).width);

  static bool isDesktop(BuildContext context) =>
      isDesktopWidth(MediaQuery.sizeOf(context).width);
}

/// Bảng màu chuẩn hóa cho Restaurant POS (Light Theme – Modern F&B).
abstract final class AppColors {
  // Thương hiệu chủ đạo (Cam Hổ Phách ấm)
  static const Color primary = Color(0xFFEA580C);
  static const Color primaryDark = Color(0xFFC2410C);
  static const Color primaryLight = Color(0xFFFB923C);
  static const Color primarySoft = Color(0xFFFFF7ED);

  // Hệ thống chữ (Slate đậm – độ tương phản cao trên nền sáng)
  static const Color textPrimary = Color(0xFF0F172A);
  static const Color textSecondary = Color(0xFF475569);
  static const Color textMuted = Color(0xFF64748B);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Nền & bề mặt
  static const Color background = Color(0xFFF8FAFC);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF1F5F9);
  static const Color surfaceInput = Color(0xFFF4F7FA);
  static const Color border = Color(0xFFE2E8F0);
  static const Color borderStrong = Color(0xFFCBD5E1);

  // Màu ngữ nghĩa trạng thái
  static const Color success = Color(0xFF16A34A);
  static const Color successBg = Color(0xFFDCFCE7);

  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);

  static const Color danger = Color(0xFFDC2626);
  static const Color dangerBg = Color(0xFFFEE2E2);

  static const Color info = Color(0xFF2563EB);
  static const Color infoBg = Color(0xFFDBEAFE);

  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleBg = Color(0xFFEDE9FE);

  // Màu trạng thái nghiệp vụ nhà hàng
  static const Color waitingCustomer = Color(0xFFEA580C);
  static const Color waitingCustomerBg = Color(0xFFFFEDD5);

  static const Color tableAvailable = Color(0xFF16A34A);
  static const Color tableAvailableBg = Color(0xFFDCFCE7);

  static const Color tableOccupied = Color(0xFFEA580C);
  static const Color tableOccupiedBg = Color(0xFFFFEDD5);

  static const Color tableReserved = Color(0xFF2563EB);
  static const Color tableReservedBg = Color(0xFFDBEAFE);

  static const Color tableDisabled = Color(0xFF64748B);
  static const Color tableDisabledBg = Color(0xFFF1F5F9);

  static StatusStyle tableStatusStyle(String? rawStatus) {
    switch ((rawStatus ?? '').toUpperCase()) {
      case 'AVAILABLE':
        return const StatusStyle(
          color: tableAvailable,
          background: tableAvailableBg,
          label: 'Bàn trống',
        );
      case 'OCCUPIED':
        return const StatusStyle(
          color: tableOccupied,
          background: tableOccupiedBg,
          label: 'Đang có khách',
        );
      case 'RESERVED':
        return const StatusStyle(
          color: tableReserved,
          background: tableReservedBg,
          label: 'Đã đặt trước',
        );
      case 'DISABLED':
        return const StatusStyle(
          color: tableDisabled,
          background: tableDisabledBg,
          label: 'Tạm ngưng',
        );
      default:
        return const StatusStyle(
          color: textSecondary,
          background: surfaceAlt,
          label: 'Không xác định',
        );
    }
  }

  static StatusStyle orderStatusStyle(String? rawStatus) {
    switch ((rawStatus ?? '').toUpperCase()) {
      case 'OPEN':
      case 'NEW':
        return const StatusStyle(
          color: waitingCustomer,
          background: waitingCustomerBg,
          label: 'Chờ xác nhận',
        );
      case 'CONFIRMED':
        return const StatusStyle(
          color: tableReserved,
          background: tableReservedBg,
          label: 'Đã xác nhận',
        );
      case 'PREPARING':
        return const StatusStyle(
          color: warning,
          background: warningBg,
          label: 'Đang chế biến',
        );
      case 'SERVED':
      case 'COMPLETED':
        return const StatusStyle(
          color: success,
          background: successBg,
          label: 'Hoàn tất',
        );
      case 'CANCELLED':
        return const StatusStyle(
          color: danger,
          background: dangerBg,
          label: 'Đã hủy',
        );
      default:
        return const StatusStyle(
          color: textSecondary,
          background: surfaceAlt,
          label: 'Đang xử lý',
        );
    }
  }
}

/// Hệ thống khoảng cách chuẩn hóa theo bội số 4px.
abstract final class AppSpacing {
  static const double xxs = 4;
  static const double xs = 6;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double xxxl = 32;

  /// Vùng chạm tối thiểu chuẩn Apple HIG (44pt) / Material 3 (48dp).
  static const double minTouchTarget = 44;
  static const double buttonHeight = 46;
  static const double primaryCtaHeight = 48;
  static const double compactButtonHeight = 40;

  static const EdgeInsets cardPaddingMobile = EdgeInsets.all(14);
  static const EdgeInsets cardPaddingDesktop = EdgeInsets.all(20);
  static const EdgeInsets pagePaddingMobile = EdgeInsets.all(16);
  static const EdgeInsets pagePaddingDesktop = EdgeInsets.all(24);
  static const EdgeInsets dialogPadding = EdgeInsets.all(20);

  static EdgeInsets pagePaddingFor(double width) =>
      AppBreakpoints.isMobileWidth(width)
          ? pagePaddingMobile
          : pagePaddingDesktop;

  static EdgeInsets cardPaddingFor(double width) =>
      AppBreakpoints.isMobileWidth(width)
          ? cardPaddingMobile
          : cardPaddingDesktop;
}

/// Hệ thống bo góc chuẩn hóa.
abstract final class AppRadius {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 20;
  static const double xxl = 24;
  static const double pill = 999;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlAll = BorderRadius.all(Radius.circular(xl));
  static const BorderRadius xxlAll = BorderRadius.all(Radius.circular(xxl));
  static const BorderRadius pillAll = BorderRadius.all(Radius.circular(pill));

  static const BorderRadius sheetTop = BorderRadius.vertical(
    top: Radius.circular(xxl),
  );
}

/// Hệ thống Typography rõ ràng, dễ đọc trên cả điện thoại và máy tính.
abstract final class AppTextStyles {
  static const TextStyle display = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.2,
    letterSpacing: -0.6,
  );

  static const TextStyle pageTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.4,
  );

  static const TextStyle pageTitleMobile = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.3,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.2,
  );

  static const TextStyle cardTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle bodyMedium = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle bodySecondary = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.45,
  );

  static const TextStyle caption = TextStyle(
    color: AppColors.textMuted,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.35,
  );

  static const TextStyle label = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 12.5,
    fontWeight: FontWeight.w700,
    height: 1.3,
  );

  static const TextStyle badge = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  static const TextStyle price = TextStyle(
    color: AppColors.primaryDark,
    fontSize: 15,
    fontWeight: FontWeight.w800,
    height: 1.2,
  );

  static const TextStyle priceLarge = TextStyle(
    color: AppColors.primaryDark,
    fontSize: 20,
    fontWeight: FontWeight.w900,
    height: 1.15,
    letterSpacing: -0.3,
  );

  static const TextStyle button = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w700,
    height: 1.2,
  );

  static TextStyle pageTitleFor(double width) =>
      AppBreakpoints.isMobileWidth(width) ? pageTitleMobile : pageTitle;

  static TextTheme get textTheme => const TextTheme(
        displaySmall: display,
        headlineSmall: pageTitle,
        titleLarge: sectionTitle,
        titleMedium: cardTitle,
        titleSmall: bodyMedium,
        bodyLarge: body,
        bodyMedium: body,
        bodySmall: caption,
        labelLarge: button,
        labelMedium: label,
        labelSmall: badge,
      );
}

/// Bộ kiểu nút bấm chuẩn hóa kích thước vùng chạm (>= 44px cho Mobile).
abstract final class AppButtonStyles {
  static final RoundedRectangleBorder _shapeMd = RoundedRectangleBorder(
    borderRadius: AppRadius.mdAll,
  );

  static ButtonStyle get primary => ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.textMuted,
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.buttonHeight),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get primaryFullWidth => primary.copyWith(
        minimumSize: const WidgetStatePropertyAll<Size>(
          Size(double.infinity, AppSpacing.primaryCtaHeight),
        ),
      );

  static ButtonStyle get filledPrimary => FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        disabledBackgroundColor: AppColors.border,
        disabledForegroundColor: AppColors.textMuted,
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.buttonHeight),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get secondary => OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.buttonHeight),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get tonal => FilledButton.styleFrom(
        backgroundColor: AppColors.primarySoft,
        foregroundColor: AppColors.primaryDark,
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.buttonHeight),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get danger => FilledButton.styleFrom(
        backgroundColor: AppColors.danger,
        foregroundColor: AppColors.textOnPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.buttonHeight),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get dangerOutlined => OutlinedButton.styleFrom(
        foregroundColor: AppColors.danger,
        backgroundColor: AppColors.surface,
        side: BorderSide(color: AppColors.danger.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get infoOutlined => OutlinedButton.styleFrom(
        foregroundColor: AppColors.info,
        backgroundColor: AppColors.surface,
        side: BorderSide(color: AppColors.info.withValues(alpha: 0.35)),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get text => TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.compactButtonHeight),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get compactOutlined => OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.compactButtonHeight),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get iconSquare => IconButton.styleFrom(
        minimumSize: const Size(AppSpacing.minTouchTarget, AppSpacing.minTouchTarget),
        shape: _shapeMd,
        side: const BorderSide(color: AppColors.border),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
      );
}
