import 'package:flutter/material.dart';
import 'app_i18n.dart';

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

/// Bảng màu Minimalist Bento F&B (kiểu GrabFood / Starbucks / Square hiện đại):
/// Nền Trắng Sương tinh khiết (#F5F7F6) + Thẻ Trắng (#FFFFFF) + Xanh Ngọc Lục Bảo (#059669) + Đen Than Chì (#111827).
abstract final class AppColors {
  // Thương hiệu chủ đạo (Fresh Botanical Emerald)
  static const Color primary = Color(0xFF059669);
  static const Color primaryDark = Color(0xFF047857);
  static const Color primaryLight = Color(0xFF34D399);
  static const Color primarySoft = Color(0xFFECFDF5);

  // Tông Đen Than Chì / Rừng Thẫm cho nút tương phản cao & thanh nổi
  static const Color navyDark = Color(0xFF111827);
  static const Color navyMid = Color(0xFF1F2937);
  static const Color navyBorder = Color(0xFF374151);

  // Điểm nhấn Vàng Mật Ong / Cam San Hô nhẹ cho huy hiệu nổi bật
  static const Color accentGold = Color(0xFFD97706);
  static const Color accentGoldSoft = Color(0xFFFEF3C7);

  // Hệ thống chữ (Charcoal sắc nét kiểu Apple)
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF6B7280);
  static const Color textOnPrimary = Color(0xFFFFFFFF);

  // Nền Sương Sáng tinh khiết & Thẻ Trắng Bento
  static const Color background = Color(0xFFF5F7F6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFEEF2F0);
  static const Color surfaceInput = Color(0xFFF3F5F4);
  static const Color border = Color(0xFFE5E9E7);
  static const Color borderStrong = Color(0xFFD1D8D5);

  // Màu ngữ nghĩa trạng thái tươi sáng, hiện đại
  static const Color success = Color(0xFF059669);
  static const Color successBg = Color(0xFFECFDF5);

  static const Color warning = Color(0xFFD97706);
  static const Color warningBg = Color(0xFFFEF3C7);

  static const Color danger = Color(0xFFE11D48);
  static const Color dangerBg = Color(0xFFFFF1F2);

  static const Color info = Color(0xFF0284C7);
  static const Color infoBg = Color(0xFFE0F2FE);

  static const Color purple = Color(0xFF7C3AED);
  static const Color purpleBg = Color(0xFFF3E8FF);

  // Màu trạng thái nghiệp vụ nhà hàng rõ ràng trong 1 ánh nhìn
  static const Color waitingCustomer = Color(0xFFD97706);
  static const Color waitingCustomerBg = Color(0xFFFEF3C7);

  static const Color tableAvailable = Color(0xFF059669);
  static const Color tableAvailableBg = Color(0xFFECFDF5);

  static const Color tableOccupied = Color(0xFFE11D48);
  static const Color tableOccupiedBg = Color(0xFFFFF1F2);

  static const Color tableReserved = Color(0xFF0284C7);
  static const Color tableReservedBg = Color(0xFFE0F2FE);

  static const Color tableDisabled = Color(0xFF6B7280);
  static const Color tableDisabledBg = Color(0xFFF3F4F6);

  static StatusStyle tableStatusStyle(String? rawStatus) {
    switch ((rawStatus ?? '').toUpperCase()) {
      case 'AVAILABLE':
        return StatusStyle(
          color: tableAvailable,
          background: tableAvailableBg,
          label: tr('Frei', 'Available', 'Bàn trống'),
        );
      case 'OCCUPIED':
        return StatusStyle(
          color: tableOccupied,
          background: tableOccupiedBg,
          label: tr('Besetzt', 'Occupied', 'Đang có khách'),
        );
      case 'RESERVED':
        return StatusStyle(
          color: tableReserved,
          background: tableReservedBg,
          label: tr('Reserviert', 'Reserved', 'Đã đặt trước'),
        );
      case 'DISABLED':
        return StatusStyle(
          color: tableDisabled,
          background: tableDisabledBg,
          label: tr('Pausiert', 'Disabled', 'Tạm ngưng'),
        );
      default:
        return StatusStyle(
          color: textSecondary,
          background: surfaceAlt,
          label: tr('Unbekannt', 'Unknown', 'Không xác định'),
        );
    }
  }

  static StatusStyle orderStatusStyle(String? rawStatus) {
    switch ((rawStatus ?? '').toUpperCase()) {
      case 'OPEN':
      case 'NEW':
        return StatusStyle(
          color: waitingCustomer,
          background: waitingCustomerBg,
          label: tr('Offen', 'Open', 'Chờ xác nhận'),
        );
      case 'CONFIRMED':
        return StatusStyle(
          color: tableReserved,
          background: tableReservedBg,
          label: tr('Bestätigt', 'Confirmed', 'Đã xác nhận'),
        );
      case 'PREPARING':
        return StatusStyle(
          color: warning,
          background: warningBg,
          label: tr('In Zubereitung', 'Preparing', 'Đang chế biến'),
        );
      case 'SERVED':
      case 'COMPLETED':
      case 'PAID':
        return StatusStyle(
          color: success,
          background: successBg,
          label: tr('Abgeschlossen', 'Completed', 'Hoàn tất'),
        );
      case 'CANCELLED':
        return StatusStyle(
          color: danger,
          background: dangerBg,
          label: tr('Storniert', 'Cancelled', 'Đã hủy'),
        );
      default:
        return StatusStyle(
          color: textSecondary,
          background: surfaceAlt,
          label: tr('In Bearbeitung', 'Processing', 'Đang xử lý'),
        );
    }
  }
}

/// Hệ thống đổ bóng Bento siêu mịn (Apple / Linear style).
abstract final class AppShadows {
  static const List<BoxShadow> sm = <BoxShadow>[
    BoxShadow(
      color: Color(0x090F172A),
      blurRadius: 10,
      offset: Offset(0, 2),
    ),
  ];

  static const List<BoxShadow> md = <BoxShadow>[
    BoxShadow(
      color: Color(0x0F0F172A),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x050F172A),
      blurRadius: 4,
      offset: Offset(0, 1),
    ),
  ];

  static const List<BoxShadow> lg = <BoxShadow>[
    BoxShadow(
      color: Color(0x160F172A),
      blurRadius: 36,
      offset: Offset(0, 14),
    ),
  ];

  static const List<BoxShadow> primaryGlow = <BoxShadow>[
    BoxShadow(
      color: Color(0x2E059669),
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

/// Hệ thống bo góc Bento mềm mại, hiện đại.
abstract final class AppRadius {
  static const double sm = 10;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 30;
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

/// Hệ thống Typography sắc nét.
abstract final class AppTextStyles {
  static const TextStyle display = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    height: 1.18,
    letterSpacing: -0.7,
  );

  static const TextStyle pageTitle = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 22,
    fontWeight: FontWeight.w800,
    height: 1.24,
    letterSpacing: -0.5,
  );

  static const TextStyle pageTitleMobile = TextStyle(
    color: AppColors.textPrimary,
    fontSize: 19,
    fontWeight: FontWeight.w800,
    height: 1.24,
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

/// Bộ kiểu nút bấm hiện đại.
abstract final class AppButtonStyles {
  static final RoundedRectangleBorder _shapeMd = RoundedRectangleBorder(
    borderRadius: AppRadius.mdAll,
  );

  static ButtonStyle get primary => ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.textOnPrimary,
        disabledBackgroundColor: AppColors.surfaceAlt,
        disabledForegroundColor: AppColors.textMuted,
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

  static ButtonStyle get secondary => OutlinedButton.styleFrom(
        foregroundColor: AppColors.textPrimary,
        backgroundColor: AppColors.surface,
        side: const BorderSide(color: AppColors.borderStrong),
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
        side: BorderSide(color: AppColors.danger.withValues(alpha: 0.32)),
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
        side: BorderSide(color: AppColors.info.withValues(alpha: 0.32)),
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
        foregroundColor: AppColors.primaryDark,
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
        side: const BorderSide(color: AppColors.border),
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
