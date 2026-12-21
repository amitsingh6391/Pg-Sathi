import 'package:material_ui/material_ui.dart';

import '../../core/app_ui_constants.dart';

/// Header for auth steps: logo, title and subtitle, left-aligned on white.
class AuthBrandHeader extends StatelessWidget {
  const AuthBrandHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onLogoTap,
  });

  final String title;
  final String subtitle;

  /// Optional tap handler on the logo (used for the hidden admin entry).
  final VoidCallback? onLogoTap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: onLogoTap,
          child: Image.asset(
            'assets/images/app_logo.png',
            width: 56,
            height: 56,
            alignment: Alignment.centerLeft,
          ),
        ),
        const SizedBox(height: 32),
        Text(title, style: AppUIConstants.headingLg.copyWith(fontSize: 30)),
        const SizedBox(height: 6),
        Text(subtitle, style: AppUIConstants.bodyMd),
      ],
    );
  }
}
