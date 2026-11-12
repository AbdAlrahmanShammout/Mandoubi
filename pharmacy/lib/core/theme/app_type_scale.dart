import 'package:flutter/material.dart';
import 'package:pharmacy/core/theme/app_fonts.dart';

/// Phone type sizes for a 390-wide screen.
///
/// The pharmacy frames in Figma draw body copy around 6–10px, which is the
/// same miniature preview scale the admin file used. The admin correction
/// raised a page title to 26 and navigation to 15. Those desktop sizes are
/// too large here, so phone text stays under them while remaining readable.
abstract final class AppTypeScale {
  static const double signInHeadline = 30;
  static const double pageTitle = 18;
  static const double productTitle = 17;
  static const double sectionTitle = 15;
  static const double body = 14;
  static const double label = 13;
  static const double field = 15;
  static const double button = 14;
  static const double caption = 12;
  static const double navLabel = 11;
  static const double badge = 11;
  static const double wordmark = 16;

  static const TextStyle signInHeadlineStyle = TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: signInHeadline,
    height: 1.45,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle pageTitleStyle = TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: pageTitle,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle productTitleStyle = TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: productTitle,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle sectionTitleStyle = TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: sectionTitle,
    height: 1.35,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle bodyStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: body,
    height: 1.5,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle labelStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: label,
    height: 1.4,
    fontWeight: FontWeight.w600,
  );
  static const TextStyle fieldStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: field,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle buttonStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: button,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle captionStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: caption,
    height: 1.4,
    fontWeight: FontWeight.w400,
  );
  static const TextStyle navLabelStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: navLabel,
    height: 1.2,
    fontWeight: FontWeight.w500,
  );
  static const TextStyle badgeStyle = TextStyle(
    fontFamily: AppFonts.body,
    fontSize: badge,
    height: 1.2,
    fontWeight: FontWeight.w700,
  );
  static const TextStyle wordmarkStyle = TextStyle(
    fontFamily: AppFonts.heading,
    fontSize: wordmark,
    height: 1.2,
    fontWeight: FontWeight.w600,
  );
}
