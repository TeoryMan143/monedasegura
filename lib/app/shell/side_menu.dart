import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_theme.dart';
import '../../core/ui/kit.dart';
import '../../features/alerts/presentation/controllers/alerts_providers.dart';

/// Side menu with the three destinations, in shell branch order (DESIGN.md · Layout).
///
/// «Alertas IA» carries the count of pending alerts (HU-06, HU-16), live with Realtime.
class SideMenu extends StatelessWidget {
  const SideMenu({
    required this.selectedIndex,
    required this.onSelect,
    super.key,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelect;

  static const _destinations = [
    ('Transacciones', AppIcons.list),
    ('Alertas IA', AppIcons.ai),
    ('Estadísticas', AppIcons.statistics),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: AppLayout.sideMenuWidth,
      decoration: const BoxDecoration(
        color: AppColors.bgSurface,
        border: Border(right: BorderSide(color: AppColors.borderSubtle)),
      ),
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Align(alignment: Alignment.centerLeft, child: BrandMark()),
          const SizedBox(height: AppSpace.xxl),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
            child: Text(
              'ANÁLISIS',
              style: AppText.label.copyWith(color: AppColors.textTertiary),
            ),
          ),
          const SizedBox(height: AppSpace.sm),
          for (final (index, (label, icon)) in _destinations.indexed)
            if (icon == AppIcons.ai)
              _AlertsNavItem(
                label: label,
                icon: icon,
                selected: index == selectedIndex,
                onTap: () => onSelect(index),
              )
            else
              _NavItem(
                label: label,
                icon: icon,
                selected: index == selectedIndex,
                onTap: () => onSelect(index),
              ),
          const Spacer(),
          Text(
            'Proyecto académico · Universidad Icesi',
            style: AppText.bodyS.copyWith(color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.trailing,
    this.semanticLabel,
  });

  final String label;
  final AppIcons icon;
  final bool selected;
  final VoidCallback onTap;

  /// At the right end, e.g. the count of pending alerts.
  final Widget? trailing;

  /// What a screen reader says, when it is more than [label] (e.g. with the count).
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpace.xs),
      child: Pressable(
        onPressed: onTap,
        selected: selected,
        semanticLabel: semanticLabel ?? label,
        builder: (context, state) => AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: AppLayout.navItemHeight,
          padding: const EdgeInsets.symmetric(horizontal: AppSpace.md),
          decoration: BoxDecoration(
            color: selected
                ? AppColors.bgSelected
                : state.hovered
                ? AppColors.bgRowHover
                : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.md),
          ),
          child: Row(
            children: [
              AppIcon(
                icon,
                color: selected ? AppColors.iconBrand : AppColors.iconPrimary,
              ),
              const SizedBox(width: AppSpace.md),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: (selected ? AppText.bodyMSemiBold : AppText.bodyM)
                      .copyWith(
                        color: selected
                            ? AppColors.textBrand
                            : AppColors.textPrimary,
                      ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

/// «Alertas IA» with the pending alerts of the shared inbox (HU-06, HU-16), live with
/// Realtime. The count shows while it is above 0; while it loads or when it fails, the
/// item shows without it and still works.
class _AlertsNavItem extends ConsumerWidget {
  const _AlertsNavItem({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final AppIcons icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final count = ref.watch(pendingAlertsCountProvider).value ?? 0;
    return _NavItem(
      label: label,
      icon: icon,
      selected: selected,
      onTap: onTap,
      trailing: count > 0 ? _CountBadge(count) : null,
      semanticLabel: switch (count) {
        <= 0 => label,
        1 => '$label, 1 alerta pendiente',
        _ => '$label, $count alertas pendientes',
      },
    );
  }
}

/// A count as a brand pill (DESIGN.md · Layout · side menu): «6», «99+».
class _CountBadge extends StatelessWidget {
  const _CountBadge(this.count);

  final int count;

  /// Beyond this the pill shows «99+».
  static const _max = 99;

  @override
  Widget build(BuildContext context) {
    return Container(
      // A fixed height: with an alignment, the pill would grow to the item's height.
      height: AppSizes.badgeS,
      constraints: const BoxConstraints(minWidth: AppSizes.badgeS),
      padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: StatusTone.brand.solid,
        borderRadius: BorderRadius.circular(AppRadius.full),
      ),
      child: Text(
        count > _max
            ? '$_max+'
            : NumberFormat.decimalPattern('es').format(count),
        style: AppText.bodySSemiBold.copyWith(color: AppColors.textOnBrand),
      ),
    );
  }
}
