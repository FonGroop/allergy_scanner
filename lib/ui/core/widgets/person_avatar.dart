import 'package:flutter/material.dart';

import '../../../domain/models/allergy_models.dart';
import '../../../domain/use_cases/household.dart';

/// A household member's initial on a stable colour, so people are easy to
/// tell apart in lists, pickers and results.
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    required this.id,
    required this.name,
    this.subjectType,
    this.radius = 20,
  });

  PersonAvatar.of(SafetyProfile person, {Key? key, double radius = 20})
    : this(
        key: key,
        id: person.id,
        name: person.alias,
        subjectType: person.subjectType,
        radius: radius,
      );

  PersonAvatar.checked(CheckedPerson person, {Key? key, double radius = 20})
    : this(
        key: key,
        id: person.id,
        name: person.alias,
        subjectType: person.subjectType,
        radius: radius,
      );

  final String id;
  final String name;
  final ProfileSubjectType? subjectType;
  final double radius;

  // Muted tones that keep white text above 4.5:1 contrast.
  static const _palette = [
    Color(0xff176c48),
    Color(0xff8a4b0f),
    Color(0xff3b5ba5),
    Color(0xff8e3b6b),
    Color(0xff4e6b13),
    Color(0xff0d6670),
    Color(0xff6b4fa0),
    Color(0xff9b3b2e),
  ];

  static Color colorFor(String id) {
    if (id == primaryProfileId) return _palette.first;
    final hash = id.codeUnits.fold(7, (value, unit) => value * 31 + unit);
    return _palette[1 + hash.abs() % (_palette.length - 1)];
  }

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    final initial = trimmed.isEmpty
        ? null
        : String.fromCharCodes(trimmed.runes.take(1)).toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: colorFor(id),
      foregroundColor: Colors.white,
      child: initial == null
          ? Icon(
              subjectType == ProfileSubjectType.child
                  ? Icons.child_care_outlined
                  : Icons.person_outline_rounded,
              size: radius,
            )
          : Text(
              initial,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontSize: radius * 0.9,
                height: 1,
              ),
            ),
    );
  }
}

/// Overlapping avatars for a compact "who" summary.
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.people, this.radius = 16});

  final List<SafetyProfile> people;
  final double radius;

  @override
  Widget build(BuildContext context) {
    const maxShown = 4;
    final shown = people.take(maxShown).toList();
    final ring = Theme.of(context).colorScheme.surfaceContainerLow;
    final step = radius * 1.35;
    return SizedBox(
      width: radius * 2 + step * (shown.length - 1),
      height: radius * 2,
      child: Stack(
        children: [
          for (final (index, person) in shown.indexed)
            Positioned(
              left: step * index,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: ring, width: 2),
                ),
                child: PersonAvatar.of(person, radius: radius - 2),
              ),
            ),
        ],
      ),
    );
  }
}
