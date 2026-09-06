import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_view_model.dart';
import '../localization/app_localizations.dart';

class HistorySyncWarning extends StatelessWidget {
  const HistorySyncWarning({super.key, this.atTop = false});

  final bool atTop;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppViewModel>();
    if (!app.historyWarning) return const SizedBox.shrink();
    return Material(
      color: Theme.of(context).colorScheme.secondaryContainer,
      child: SafeArea(
        top: atTop,
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(child: Text(context.l10n.text('historyWarning'))),
              TextButton(
                onPressed: app.refreshHistory,
                child: Text(context.l10n.text('retry')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
