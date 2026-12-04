import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

class SidebarNav extends StatelessWidget {
  const SidebarNav({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    this.isCompact = false,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final bool isCompact;

  static const _destinations = [
    (icon: Icons.dashboard_rounded, label: 'Dashboard'),
    (icon: Icons.cleaning_services_rounded, label: 'Scan & Clean'),
    (icon: Icons.pie_chart_rounded, label: 'Analytics'),
    (icon: Icons.medical_services_rounded, label: 'Doctor'),
    (icon: Icons.settings_rounded, label: 'Settings'),
  ];

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: isCompact ? 68 : 220,
      decoration: const BoxDecoration(
        color: AppTheme.cardDark,
        border: Border(right: BorderSide(color: AppTheme.borderDark, width: 1)),
      ),
      child: Column(
        children: [
          const SizedBox(height: 24),
          // Logo / Title
          if (isCompact)
            Tooltip(
              message: 'FCleaner',
              waitDuration: const Duration(milliseconds: 300),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/logo.png',
                  width: 32,
                  height: 32,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppTheme.accentTeal,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.cleaning_services_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 36,
                      height: 36,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppTheme.accentTeal,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.cleaning_services_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'FCleaner',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.fade,
                      softWrap: false,
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 32),
          // Nav items
          Expanded(
            child: ListView.builder(
              padding: EdgeInsets.symmetric(horizontal: isCompact ? 8 : 12),
              itemCount: _destinations.length,
              itemBuilder: (context, index) {
                final dest = _destinations[index];
                final selected = index == selectedIndex;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: _NavItem(
                    icon: dest.icon,
                    label: dest.label,
                    selected: selected,
                    isCompact: isCompact,
                    onTap: () => onDestinationSelected(index),
                  ),
                );
              },
            ),
          ),
          // Version footer
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              isCompact ? 'v0.1' : 'v0.1.0',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatefulWidget {
  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.isCompact,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool isCompact;
  final VoidCallback onTap;

  @override
  State<_NavItem> createState() => _NavItemState();
}

class _NavItemState extends State<_NavItem> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          padding: EdgeInsets.symmetric(
            horizontal: widget.isCompact ? 10 : 16,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: widget.selected
                ? AppTheme.accentTeal.withValues(alpha: 0.12)
                : _hovered
                ? AppTheme.cardDarkElevated
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: widget.selected
                ? Border.all(color: AppTheme.accentTeal.withValues(alpha: 0.3))
                : null,
          ),
          child: widget.isCompact
              ? Center(
                  child: Icon(
                    widget.icon,
                    size: 20,
                    color: widget.selected
                        ? AppTheme.accentTeal
                        : AppTheme.textSecondary,
                  ),
                )
              : Row(
                  children: [
                    Icon(
                      widget.icon,
                      size: 20,
                      color: widget.selected
                          ? AppTheme.accentTeal
                          : AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        widget.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: widget.selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: widget.selected
                              ? AppTheme.accentTeal
                              : AppTheme.textSecondary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.fade,
                        softWrap: false,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );

    if (widget.isCompact) {
      return Tooltip(
        message: widget.label,
        waitDuration: const Duration(milliseconds: 300),
        child: item,
      );
    }
    return item;
  }
}
