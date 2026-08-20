import 'package:flutter/material.dart';
import 'app_colors.dart';
import 'app_spacing.dart';

/// Overall ThemeData matching Mediboy design system.
class AppTheme {
  AppTheme._();

  static ThemeData get lightTheme {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.primary,
      colorScheme: ColorScheme.fromSeed(
        seedColor: AppColors.primary,
        primary: AppColors.primary,
        surface: AppColors.surface,
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: AppRadius.borderModal),
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        thickness: 1,
        space: 1,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        centerTitle: false,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        titleTextStyle: TextStyle(
          color: Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.w700,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _LoaderPageTransitionsBuilder(),
          TargetPlatform.iOS: _LoaderPageTransitionsBuilder(),
          TargetPlatform.macOS: _LoaderPageTransitionsBuilder(),
          TargetPlatform.windows: _LoaderPageTransitionsBuilder(),
          TargetPlatform.linux: _LoaderPageTransitionsBuilder(),
        },
      ),
    );
  }

  static ThemeData get darkTheme {
    const scheme = ColorScheme.dark(
      primary: Color(0xFF9DB7FF),
      secondary: Color(0xFF38BDF8),
      surface: Color(0xFF111827),
      error: Color(0xFFFCA5A5),
    );
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: const Color(0xFF0B1220),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.borderLg,
          side: BorderSide(color: Colors.white.withValues(alpha: 0.1)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: const OutlineInputBorder(borderRadius: AppRadius.borderMd),
      ),
      dividerTheme: DividerThemeData(
        color: Colors.white.withValues(alpha: 0.1),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: _LoaderPageTransitionsBuilder(),
          TargetPlatform.iOS: _LoaderPageTransitionsBuilder(),
          TargetPlatform.macOS: _LoaderPageTransitionsBuilder(),
          TargetPlatform.windows: _LoaderPageTransitionsBuilder(),
          TargetPlatform.linux: _LoaderPageTransitionsBuilder(),
        },
      ),
    );
  }
}

class _LoaderPageTransitionsBuilder extends PageTransitionsBuilder {
  const _LoaderPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (route.isFirst) return child;

    return AnimatedBuilder(
      animation: animation,
      child: child,
      builder: (context, child) {
        if (animation.status == AnimationStatus.completed) return child!;

        return const ColoredBox(
          color: AppColors.background,
          child: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
