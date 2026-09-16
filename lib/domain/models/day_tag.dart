import 'package:flutter/material.dart';

/// The things a day can be marked with.
///
/// The store and the correlation engine have always accepted a free-form
/// string here, and Trends has always offered to tell you what your tags cost
/// you — but nothing in the app ever wrote one, so the feature was unreachable
/// end to end. A fixed catalogue is what makes it useful: tag impact compares
/// tagged days against untagged ones, and that comparison only means anything
/// if the same day is marked the same way each time.
///
/// [id] is the stored key and must not change once a user has days marked
/// with it.
enum DayTagKind {
  caffeine('caffeine', 'Late caffeine', Icons.local_cafe_outlined),
  alcohol('alcohol', 'Alcohol', Icons.wine_bar_outlined),
  lateMeal('late_meal', 'Late meal', Icons.dinner_dining_outlined),
  hardSession('hard_session', 'Hard session', Icons.fitness_center),
  stressful('stressful', 'Stressful day', Icons.bolt_outlined),
  unwell('unwell', 'Feeling unwell', Icons.thermostat_outlined),
  travel('travel', 'Travel', Icons.flight_takeoff_outlined),
  lateScreens('late_screens', 'Late screens', Icons.smartphone_outlined),
  coldRoom('cold_room', 'Cold room', Icons.ac_unit_outlined),
  sharedBed('shared_bed', 'Shared bed', Icons.people_outline);

  const DayTagKind(this.id, this.label, this.icon);

  final String id;
  final String label;
  final IconData icon;

  static DayTagKind? byId(String id) {
    for (final kind in values) {
      if (kind.id == id) return kind;
    }
    return null;
  }

  /// The label for a stored key, falling back to the key itself so a tag
  /// written by an older build still reads as something.
  static String labelOf(String id) => byId(id)?.label ?? id;
}
