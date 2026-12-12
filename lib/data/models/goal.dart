import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';

class Goal extends Equatable {
  const Goal({
    required this.id,
    required this.name,
    required this.target,
    required this.colorValue,
    this.saved = 0,
    this.iconKey = 'target',
    this.deadline,
  });

  final String id;
  final String name;
  final double target;
  final double saved;
  final String iconKey;
  final int colorValue;
  final DateTime? deadline;

  double get progress => target <= 0 ? 0 : (saved / target).clamp(0, 1);
  double get remaining => math.max(0, target - saved);
  bool get isCompleted => target > 0 && saved >= target;

  /// What to save each month to hit [deadline], or null without one.
  double? monthlyNeeded(DateTime now) {
    if (deadline == null || isCompleted) return null;
    final months = math.max(1, Dates.monthsBetween(now, deadline!));
    return remaining / months;
  }

  factory Goal.fromMap(Map<String, dynamic> map, String id) => Goal(
        id: id,
        name: readString(map['name']),
        target: readDouble(map['target']),
        saved: readDouble(map['saved']),
        iconKey: readString(map['icon'], 'target'),
        colorValue: readInt(map['color'], 0xFFF2B33D),
        deadline: readDate(map['deadline']),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'target': target,
        'saved': saved,
        'icon': iconKey,
        'color': colorValue,
        'deadline': deadline == null ? null : writeDate(deadline!),
      };

  Goal copyWith({double? saved}) => Goal(
        id: id,
        name: name,
        target: target,
        saved: saved ?? this.saved,
        iconKey: iconKey,
        colorValue: colorValue,
        deadline: deadline,
      );

  @override
  List<Object?> get props =>
      [id, name, target, saved, iconKey, colorValue, deadline];
}
