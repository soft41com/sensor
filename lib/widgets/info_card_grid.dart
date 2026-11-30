import 'package:flutter/material.dart';

import '../theme/theme.dart';
import 'app_card.dart';

@immutable
class InfoMetricItem {
  const InfoMetricItem({
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
    this.iconColor,
    this.subtitle,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? unit;
  final Color? iconColor;
  final String? subtitle;
}

/// Responsive 2-column grid of metric cards that adapts cleanly to large text
/// scales without fixed-aspect-ratio clipping.
class InfoCardGrid extends StatelessWidget {
  const InfoCardGrid({
    super.key,
    required this.items,
  });

  final List<InfoMetricItem> items;

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    for (int i = 0; i < items.length; i += 2) {
      final left = items[i];
      final right = i + 1 < items.length ? items[i + 1] : null;
      if (rows.isNotEmpty) {
        rows.add(const SizedBox(height: AppSpacing.cardGap));
      }
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(child: _InfoMetricTile(item: left)),
              const SizedBox(width: AppSpacing.cardGap),
              Expanded(
                child: right != null
                    ? _InfoMetricTile(item: right)
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }
}

class _InfoMetricTile extends StatelessWidget {
  const _InfoMetricTile({required this.item});

  final InfoMetricItem item;

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final accent = item.iconColor ?? colors.accent;

    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.s3 + 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(item.icon, size: AppSpacing.iconSm, color: accent),
              const SizedBox(width: AppSpacing.s2),
              Expanded(
                child: Text(
                  item.label,
                  style: AppText.secondary(colors.textSecondary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.s2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: item.unit == '°'
                  ? CrossAxisAlignment.start
                  : CrossAxisAlignment.baseline,
              textBaseline: item.unit == '°' ? null : TextBaseline.alphabetic,
              children: <Widget>[
                Text(
                  item.value,
                  style: AppText.cardValue(colors.textPrimary),
                ),
                if (item.unit != null && item.unit!.isNotEmpty) ...<Widget>[
                  SizedBox(width: item.unit == '°' ? 1 : AppSpacing.s1),
                  Text(
                    item.unit!,
                    style: item.unit == '°'
                        ? AppText.cardValue(colors.textSecondary)
                        : AppText.secondary(colors.textSecondary),
                  ),
                ],
              ],
            ),
          ),
          if (item.subtitle != null) ...<Widget>[
            const SizedBox(height: AppSpacing.s1),
            Text(
              item.subtitle!,
              style: AppText.caption(colors.textSecondary),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ],
      ),
    );
  }
}
