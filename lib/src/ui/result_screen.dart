import 'package:flutter/material.dart';

import '../models/scan_models.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result});

  final ScanResultData result;

  @override
  Widget build(BuildContext context) {
    final (label, color, icon) = switch (result.evaluation.level) {
      SafetyLevel.safe => ('Safe', const Color(0xFF0D9F6E), Icons.check_circle),
      SafetyLevel.warning => (
        'Warning',
        const Color(0xFFF4B400),
        Icons.warning_amber_rounded,
      ),
      SafetyLevel.danger => ('Danger', const Color(0xFFE64040), Icons.dangerous),
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Scan result')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: color, size: 32),
                      const SizedBox(width: 12),
                      Text(label, style: Theme.of(context).textTheme.headlineSmall),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(result.evaluation.message),
                  const SizedBox(height: 10),
                  Text(
                    'Source: ${result.context.sourceLabel}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (result.context.productName != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Product: ${result.context.productName}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          _IngredientSection(
            title: 'Main ingredients',
            items: result.extraction.mainIngredients,
          ),
          const SizedBox(height: 12),
          _IngredientSection(
            title: 'Trace ingredients',
            items: result.extraction.traceIngredients,
            emptyLabel: 'No trace ingredients found',
          ),
          const SizedBox(height: 16),
          Card(
            color: const Color(0xFFFFF7E6),
            child: const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'This app is only an aid. Always verify the latest label manually before consuming a product.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
            child: const Text('Scan another product'),
          ),
        ],
      ),
    );
  }
}

class _IngredientSection extends StatelessWidget {
  const _IngredientSection({
    required this.title,
    required this.items,
    this.emptyLabel = 'No ingredients found',
  });

  final String title;
  final List<String> items;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            if (items.isEmpty)
              Text(emptyLabel)
            else
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final item in items) Chip(label: Text(item)),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
