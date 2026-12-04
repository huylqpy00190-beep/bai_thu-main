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

/// Bảng màu chuẩn hóa: Phong cách Cafe & Bistro Á-Âu ấm cúng kết hợp Xanh Indigo / Navy SaaS hiện đại.
abstract final class AppColors {
  // Thương hiệu chủ đạo (Royal Indigo & Midnight Navy)
  static const Color primary = Color(0xFF2B4ACB);
  static const Color primaryDark = Color(0xFF1D359E);
  static const Color primaryLight = Color(0xFF5B78F6);
  static const Color primarySoft = Color(0xFFEDF1FF);

  // Tông Navy trầm sang trọng cho Sidebar, Hero Banner & Thanh nổi
  static const Color navyDark = Color(0xFF111C38);
  static const Color navyMid = Color(0xFF1B2B54);
  static const Color navyBorder = Color(0xFF2A3D6E);

  // Điểm nhấn Vàng Hổ Phách / Champagne ấm cúng kiểu Bistro
  static const Color accentGold = Color(0xFFC98A2C);
  static const Color accentGoldSoft = Color(0xFFFEF5E4);

  // Hệ thống chữ (Than chì ánh Navy – sắc sảo, êm mắt trên nền kem)
  static const Color textPrimary = Color(0xFF162038);
  static const Color textSecondary = Color(0xFF4B566E);
  static const Color textMuted = Color(0xFF778199);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Nền Kem Alabaster ấm cúng & Thẻ Sứ trắng nổi sang trọng
  static const Color background = Color(0xFFF9F6F0);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF2ECE2);
  static const Color surfaceInput = Color(0xFFF6F2EA);
  static const Color border = Color(0xFFE6DFD3);
  static const Color borderStrong = Color(0xFFD4CBB9);

  // Màu ngữ nghĩa trạng thái hài hòa, dịu mắt
  static const Color success = Color(0xFF0F8A5F);
  static const Color successBg = Color(0xFFE3F7EF);

  static const Color warning = Color(0xFFC67A12);
  static const Color warningBg = Color(0xFFFEF3DC);

  static const Color danger = Color(0xFFC93535);
  static const Color dangerBg = Color(0xFFFDECEC);

  static const Color info = Color(0xFF2B4ACB);
  static const Color infoBg = Color(0xFFEDF1FF);

  static const Color purple = Color(0xFF6D3CE0);
  static const Color purpleBg = Color(0xFFF0EBFF);

  // Màu trạng thái nghiệp vụ nhà hàng
  static const Color waitingCustomer = Color(0xFFB8620A);
  static const Color waitingCustomerBg = Color(0xFFFEF1DE);

  static const Color tableAvailable = Color(0xFF0F8A5F);
  static const Color tableAvailableBg = Color(0xFFE3F7EF);

  static const Color tableOccupied = Color(0xFFC05C14);
  static const Color tableOccupiedBg = Color(0xFFFFEFE2);

  static const Color tableReserved = Color(0xFF2B4ACB);
  static const Color tableReservedBg = Color(0xFFEDF1FF);

  static const Color tableDisabled = Color(0xFF778199);
  static const Color tableDisabledBg = Color(0xFFEEE9DF);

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

/// Hệ thống đổ bóng đa lớp mịn màng trên nền kem ấm.
abstract final class AppShadows {
  static const List<BoxShadow> sm = <BoxShadow>[
    BoxShadow(
      color: Color(0x0D141E38),
      blurRadius: 12,
      offset: Offset(0, 4),
    ),
  ];

  static const List<BoxShadow> md = <BoxShadow>[
    BoxShadow(
      color: Color(0x12141E38),
      blurRadius: 22,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x06141E38),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> lg = <BoxShadow>[
    BoxShadow(
      color: Color(0x1A141E38),
      blurRadius: 34,
      offset: Offset(0, 14),
    ),
    BoxShadow(
      color: Color(0x08141E38),
      blurRadius: 8,
      offset: Offset(0, 3),
    ),
  ];

  static const List<BoxShadow> primaryGlow = <BoxShadow>[
    BoxShadow(
      color: Color(0x302B4ACB),
      blurRadius: 16,
      offset: Offset(0, 6),
    ),
  ];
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

  static const EdgeInsets cardPaddingMobile = EdgeInsets.all(15);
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

/// Hệ thống bo góc mềm mại, sang trọng.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 18;
  static const double xl = 22;
  static const double xxl = 28;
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

/// Hệ thống Typography rõ ràng, sắc nét trên cả điện thoại và máy tính.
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
    letterSpacing: -0.45,
  );

  static const TextStyle pageTitleMobile = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    height: 1.25,
    letterSpacing: -0.35,
  );

  static const TextStyle sectionTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 16,
    fontWeight: FontWeight.w800,
    height: 1.3,
    letterSpacing: -0.25,
  );

  static const TextStyle cardTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 15,
    fontWeight: FontWeight.w700,
    height: 1.3,
    letterSpacing: -0.15,
  );

  static const TextStyle body = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.48,
  );

  static const TextStyle bodyMedium = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.42,
  );

  static const TextStyle bodySecondary = TextStyle(
    color: AppColors.textSecondary,
    fontSize: 13.5,
    fontWeight: FontWeight.w400,
    height: 1.48,
  );

  static const TextStyle caption = TextStyle(
    color: AppColors.textMuted,
    fontSize: 12.5,
    fontWeight: FontWeight.w500,
    height: 1.38,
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
    letterSpacing: 0.1,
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
        disabledBackgroundColor: AppColors.surfaceAlt,
        disabledForegroundColor: AppColors.textMuted,
        elevation: 1.5,
        shadowColor: const Color(0x382B4ACB),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.buttonHeight,
        ),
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
        disabledBackgroundColor: AppColors.surfaceAlt,
        disabledForegroundColor: AppColors.textMuted,
        elevation: 1,
        shadowColor: const Color(0x302B4ACB),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xl,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.buttonHeight,
        ),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get secondary => OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.borderStrong, width: 1.1),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.buttonHeight,
        ),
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
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.buttonHeight,
        ),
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
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.buttonHeight,
        ),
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
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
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
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get text => TextButton.styleFrom(
        foregroundColor: AppColors.primary,
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.compactButtonHeight,
        ),
        shape: const RoundedRectangleBorder(borderRadius: AppRadius.smAll),
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get compactOutlined => OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.borderStrong),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.compactButtonHeight,
        ),
        shape: _shapeMd,
        textStyle: AppTextStyles.button,
      );

  static ButtonStyle get iconSquare => IconButton.styleFrom(
        minimumSize: const Size(
          AppSpacing.minTouchTarget,
          AppSpacing.minTouchTarget,
        ),
        shape: _shapeMd,
        side: const BorderSide(color: AppColors.border),
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
      );
}
