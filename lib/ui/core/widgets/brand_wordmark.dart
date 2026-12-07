import 'package:flutter/material.dart';

import '../localization/app_localizations.dart';
import 'brand_mark.dart';

/// The app logo, as on the launcher icon, followed by the app's name.
class BrandWordmark extends StatelessWidget {
  const BrandWordmark({super.key, this.foreground});

  final Color? foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        const BrandMark(size: 34),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            context.l10n.text('appName'),
            style: theme.textTheme.titleLarge?.copyWith(color: foreground),
          ),
        ),
      ],
    );
  }
}
