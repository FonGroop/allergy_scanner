import 'package:flutter/material.dart';

import '../services/app_services.dart';
import 'barcode_scanner_screen.dart';
import 'photo_scanner_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.services,
    this.enableLiveScanner = true,
    this.enableImagePicker = true,
  });

  final AppServices services;
  final bool enableLiveScanner;
  final bool enableImagePicker;

  void _openBarcodeScanner(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => BarcodeScannerScreen(
          services: services,
          enableLiveScanner: enableLiveScanner,
        ),
      ),
    );
  }

  void _openPhotoScanner(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PhotoScannerScreen(
          services: services,
          enableImagePicker: enableImagePicker,
        ),
      ),
    );
  }

  Future<void> _openPrimaryScan(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Start scan',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openBarcodeScanner(context);
                  },
                  icon: const Icon(Icons.qr_code_scanner_rounded),
                  label: const Text('Scan Barcode'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _openPhotoScanner(context);
                  },
                  icon: const Icon(Icons.document_scanner_outlined),
                  label: const Text('Scan Label'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBody: true,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF1E9C75),
        foregroundColor: Colors.white,
        elevation: 1,
        shape: const CircleBorder(),
        onPressed: () => _openPrimaryScan(context),
        child: const Icon(Icons.qr_code_scanner_rounded, size: 28),
      ),
      bottomNavigationBar: BottomAppBar(
        height: 82,
        shape: const CircularNotchedRectangle(),
        notchMargin: 10,
        color: Colors.white,
        surfaceTintColor: Colors.white,
        child: Row(
          children: const [
            _BottomNavItem(icon: Icons.home_filled, label: 'Home', selected: true),
            _BottomNavItem(icon: Icons.bookmark_outline_rounded, label: 'Saved'),
            Spacer(),
            _BottomNavItem(icon: Icons.history_rounded, label: 'History'),
            _BottomNavItem(icon: Icons.person_outline_rounded, label: 'Profile'),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 108),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Good morning, Sarah',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Let’s keep your next meal safe.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: const Color(0xFF6B7280),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                const _CircleActionButton(icon: Icons.notifications_none_rounded),
                const SizedBox(width: 8),
                const _CircleActionButton(icon: Icons.person_outline_rounded),
              ],
            ),
            const SizedBox(height: 18),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF2EBD8D),
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1A1E9C75),
                    blurRadius: 18,
                    offset: Offset(0, 10),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Your Safety Profile',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Milk, peanuts, soy • 3 active alerts',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: const Color(0xFFE9FFF6),
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFF1E9C75),
                    ),
                    onPressed: () {},
                    icon: const Icon(Icons.shield_outlined),
                    label: const Text('Review profile'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            TextField(
              readOnly: true,
              decoration: InputDecoration(
                hintText: 'Search ingredients, products or E-numbers',
                hintStyle: const TextStyle(color: Color(0xFF9CA3AF)),
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 0),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _QuickActionTile(
                    title: 'Scan Barcode',
                    icon: Icons.qr_code_scanner_rounded,
                    onTap: () => _openBarcodeScanner(context),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickActionTile(
                    title: 'Scan Label',
                    icon: Icons.document_scanner_outlined,
                    onTap: () => _openPhotoScanner(context),
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: _QuickActionTile(
                    title: 'Dictionary',
                    icon: Icons.menu_book_rounded,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SectionHeader(
              title: 'Recent Scans',
              actionLabel: 'See all',
              onTap: () {},
            ),
            const SizedBox(height: 12),
            const _RecentScanCard(
              productName: 'Organic Oat Bar',
              subtitle: 'Scanned 5 min ago',
              levelLabel: 'Safe',
              levelColor: Color(0xFF2EBD8D),
              icon: Icons.check_circle_rounded,
            ),
            const SizedBox(height: 10),
            const _RecentScanCard(
              productName: 'Chocolate Granola',
              subtitle: 'Scanned yesterday',
              levelLabel: 'Warning',
              levelColor: Color(0xFFF2B740),
              icon: Icons.warning_amber_rounded,
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Icon(icon, size: 20, color: const Color(0xFF0F172A)),
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    required this.title,
    required this.icon,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
          child: Column(
            children: [
              CircleAvatar(
                radius: 17,
                backgroundColor: const Color(0xFFE9F8F2),
                child: Icon(icon, color: const Color(0xFF1E9C75), size: 20),
              ),
              const SizedBox(height: 10),
              Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.title,
    required this.actionLabel,
    required this.onTap,
  });

  final String title;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          title,
          style: Theme.of(
            context,
          ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
        const Spacer(),
        TextButton(onPressed: onTap, child: Text(actionLabel)),
      ],
    );
  }
}

class _RecentScanCard extends StatelessWidget {
  const _RecentScanCard({
    required this.productName,
    required this.subtitle,
    required this.levelLabel,
    required this.levelColor,
    required this.icon,
  });

  final String productName;
  final String subtitle;
  final String levelLabel;
  final Color levelColor;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: const Color(0xFFF4F8F7),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.inventory_2_outlined),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  productName,
                  style: Theme.of(
                    context,
                  ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: const Color(0xFF6B7280),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: levelColor.withOpacity(0.16),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Icon(icon, size: 16, color: levelColor),
                const SizedBox(width: 4),
                Text(
                  levelLabel,
                  style: TextStyle(
                    color: levelColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.icon,
    required this.label,
    this.selected = false,
  });

  final IconData icon;
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final color = selected ? const Color(0xFF1E9C75) : const Color(0xFF98A2B3);
    return Expanded(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}
