import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/widgets/pressable.dart';
import '../motion.dart';
import '../showcase.dart';
import '../theme.dart';
import '../world_clock.dart';

/// Result of the city picker: a city id, or [CitySheet.all] for every city.
typedef CityPick = String;

/// Glass bottom sheet listing every city with its live (scrubbed) time.
/// Tapping a row focuses the dial on that city alone.
class CitySheet extends StatelessWidget {
  const CitySheet({
    super.key,
    required this.cities,
    required this.utcMinute,
    required this.offset,
    required this.localZone,
    required this.focused,
  });

  static const all = 'all';

  static Future<CityPick?> show(
    BuildContext context, {
    required List<City> cities,
    required double utcMinute,
    required double offset,
    required int localZone,
    required String? focused,
  }) {
    return showModalBottomSheet<CityPick>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: WorldDialColors.scrim,
      elevation: 0,
      isScrollControlled: true,
      builder: (_) => CitySheet(
        cities: cities,
        utcMinute: utcMinute,
        offset: offset,
        localZone: localZone,
        focused: focused,
      ),
    );
  }

  final List<City> cities;
  final double utcMinute;
  final double offset;
  final int localZone;
  final String? focused;

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.paddingOf(context).bottom;
    final rows = <Widget>[
      _Row(
        key: WorldDialKeys.city(all),
        title: 'All cities',
        subtitle: 'Show every hand on the dial',
        leading: Icons.public_rounded,
        trailing: null,
        selected: focused == null,
        onTap: () => Navigator.pop(context, all),
      ),
      for (final c in cities)
        _Row(
          key: WorldDialKeys.city(c.id),
          title: c.isLocal ? 'Local' : c.name,
          subtitle: _subtitle(c),
          leading: c.isLocal ? Icons.near_me_rounded : null,
          trailing: DialTime.clock(
            DialTime.minuteOfDay(utcMinute, c.utcMinutes.toDouble(), offset),
          ),
          selected: focused == c.id,
          onTap: () => Navigator.pop(context, c.id),
        ),
    ];

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
      child: BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
        child: Container(
          color: WorldDialColors.sheetTint,
          padding: EdgeInsets.fromLTRB(20, 10, 20, bottom + 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 5,
                  decoration: BoxDecoration(
                    color: WorldDialColors.textFaint,
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text('Cities', style: WorldDialText.sheetTitle),
              const SizedBox(height: 2),
              Text(
                'Tap a city to show only its time',
                style: WorldDialText.rowSub,
              ),
              const SizedBox(height: 12),
              ...rows
                  .animate(interval: 45.ms)
                  .fadeIn(duration: 320.ms, curve: WorldDialMotion.enterCurve)
                  .slideY(
                    begin: 0.35,
                    duration: 420.ms,
                    curve: WorldDialMotion.enterCurve,
                  ),
            ],
          ),
        ),
      ),
    );
  }

  String _subtitle(City c) {
    // Calendar day relative to today where you are.
    final day = DialTime.dayLabel(
      ((utcMinute + c.utcMinutes + offset) / DialTime.day).floor() -
          ((utcMinute + localZone) / DialTime.day).floor(),
    );
    if (c.isLocal) return '$day · Your time';
    return '$day · ${DialTime.zoneDiff(c.utcMinutes, localZone)}';
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.title,
    required this.subtitle,
    required this.leading,
    required this.trailing,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData? leading;
  final String? trailing;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onTap: onTap,
      scale: 0.97,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? WorldDialColors.glassHighlight
              : WorldDialColors.glass,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? WorldDialColors.ring : WorldDialColors.hairline,
          ),
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              Icon(leading, size: 18, color: WorldDialColors.text),
              const SizedBox(width: 10),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: WorldDialText.rowTitle),
                  const SizedBox(height: 1),
                  Text(subtitle, style: WorldDialText.rowSub),
                ],
              ),
            ),
            if (trailing != null) Text(trailing!, style: WorldDialText.rowTime),
            if (selected) ...[
              const SizedBox(width: 10),
              const Icon(
                Icons.check_circle_rounded,
                size: 20,
                color: WorldDialColors.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
