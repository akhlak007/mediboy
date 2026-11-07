import 'package:flutter/material.dart';

/// AppSpacing, AppRadius, and AppElevation mapped directly from design.md.
class AppSpacing {
  AppSpacing._();

  static const double spaceXs = 4.0;
  static const double spaceSm = 8.0;
  static const double spaceMd = 12.0;
  static const double spaceLg = 16.0;
  static const double spaceXl = 24.0;
  static const double spaceXxl = 32.0;
}

class AppRadius {
  AppRadius._();

  static const double radiusSm = 6.0;
  static const double radiusMd = 10.0;
  static const double radiusLg = 16.0;
  static const double radiusModal = 20.0;
  static const double radiusFull = 999.0;

  static const BorderRadius borderSm = BorderRadius.all(
    Radius.circular(radiusSm),
  );
  static const BorderRadius borderMd = BorderRadius.all(
    Radius.circular(radiusMd),
  );
  static const BorderRadius borderLg = BorderRadius.all(
    Radius.circular(radiusLg),
  );
  static const BorderRadius borderModal = BorderRadius.vertical(
    top: Radius.circular(radiusModal),
  );
  static const BorderRadius borderFull = BorderRadius.all(
    Radius.circular(radiusFull),
  );
}

class AppElevation {
  AppElevation._();

  static const List<BoxShadow> elevationLow = [
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.04),
      offset: Offset(0, 2),
      blurRadius: 8,
    ),
  ];

  static const List<BoxShadow> elevationMedium = [
    BoxShadow(
      color: Color.fromRGBO(88, 68, 213, 0.08),
      offset: Offset(0, 4),
      blurRadius: 16,
    ),
  ];

  static const List<BoxShadow> elevationModal = [
    BoxShadow(
      color: Color.fromRGBO(15, 23, 42, 0.12),
      offset: Offset(0, -4),
      blurRadius: 24,
    ),
  ];
}

class AppDimensions {
  AppDimensions._();

  /// Wide pharmacy cover images are rendered as banners without stretching.
  static const double pharmacyCardImageAspectRatio = 3.0;
}
