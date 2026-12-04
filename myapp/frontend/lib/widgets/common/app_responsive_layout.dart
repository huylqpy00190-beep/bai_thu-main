import 'package:flutter/material.dart';
import '../../core/app_theme.dart';

/// Điều chỉnh bố cục tự động theo 3 mốc chuẩn [AppBreakpoints] (Mobile / Tablet / Desktop).
class AppResponsiveLayout extends StatelessWidget {
  final WidgetBuilder mobile;
  final WidgetBuilder? tablet;
  final WidgetBuilder? desktop;

  const AppResponsiveLayout({
    super.key,
    required this.mobile,
    this.tablet,
    this.desktop,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        if (AppBreakpoints.isDesktopWidth(width)) {
          return (desktop ?? tablet ?? mobile)(context);
        }
        if (AppBreakpoints.isTabletWidth(width)) {
          return (tablet ?? mobile)(context);
        }
        return mobile(context);
      },
    );
  }
}
