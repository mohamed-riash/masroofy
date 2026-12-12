import 'package:equatable/equatable.dart';
import 'package:personal_expense_tracker/core/utils/dates.dart';
import 'package:personal_expense_tracker/core/utils/parse.dart';

/// A rotating savings group ("جمعية"): every member pays [monthlyAmount]
/// each month and one member collects the whole pot per round.
class Gameya extends Equatable {
  const Gameya({
    required this.id,
    required this.name,
    required this.monthlyAmount,
    required this.members,
    required this.myTurn,
    required this.startDate,
    this.paidRounds = const [],
    this.received = false,
  });

  final String id;
  final String name;
  final double monthlyAmount;
  final int members;

  /// 1-based round in which I collect the pot.
  final int myTurn;

  /// Date of round 1. Every round falls on the same day of later months.
  final DateTime startDate;

  /// 1-based rounds I have already paid.
  final List<int> paidRounds;
  final bool received;

  double get payout => monthlyAmount * members;
  int get paidCount => paidRounds.where((r) => r >= 1 && r <= members).length;
  double get totalPaid => paidCount * monthlyAmount;
  double get remainingToPay => (members - paidCount) * monthlyAmount;
  double get progress => members == 0 ? 0 : paidCount / members;

  DateTime roundDate(int round) =>
      Dates.addMonths(startDate, round - 1, anchorDay: startDate.day);

  DateTime get payoutDate => roundDate(myTurn);
  DateTime get endDate => roundDate(members);

  /// Current round at [now] (can be < 1 before start or > members after end).
  int currentRound(DateTime now) {
    var round = Dates.monthsBetween(startDate, now) + 1;
    // Before this month's collection day we are still in the previous round.
    if (round >= 1 && Dates.dateOnly(now).isBefore(Dates.dateOnly(roundDate(round)))) {
      round -= 1;
    }
    return round;
  }

  bool isFinished(DateTime now) =>
      currentRound(now) >= members && paidCount >= members;

  /// Rounds that already started and I have not paid yet.
  List<int> unpaidDueRounds(DateTime now) {
    final upTo = currentRound(now).clamp(0, members);
    return [
      for (var r = 1; r <= upTo; r++)
        if (!paidRounds.contains(r)) r,
    ];
  }

  /// Next round I still have to pay, or null when all are paid.
  int? nextRoundToPay() {
    for (var r = 1; r <= members; r++) {
      if (!paidRounds.contains(r)) return r;
    }
    return null;
  }

  factory Gameya.fromMap(Map<String, dynamic> map, String id) => Gameya(
        id: id,
        name: readString(map['name']),
        monthlyAmount: readDouble(map['monthlyAmount']),
        members: readInt(map['members'], 1).clamp(1, 120),
        myTurn: readInt(map['myTurn'], 1),
        startDate: readDate(map['startDate']) ?? DateTime.now(),
        paidRounds: readIntList(map['paidRounds']),
        received: readBool(map['received']),
      );

  Map<String, dynamic> toMap() => {
        'name': name,
        'monthlyAmount': monthlyAmount,
        'members': members,
        'myTurn': myTurn,
        'startDate': writeDate(startDate),
        'paidRounds': paidRounds,
        'received': received,
      };

  Gameya copyWith({List<int>? paidRounds, bool? received}) => Gameya(
        id: id,
        name: name,
        monthlyAmount: monthlyAmount,
        members: members,
        myTurn: myTurn,
        startDate: startDate,
        paidRounds: paidRounds ?? this.paidRounds,
        received: received ?? this.received,
      );

  @override
  List<Object?> get props => [
        id,
        name,
        monthlyAmount,
        members,
        myTurn,
        startDate,
        paidRounds,
        received,
      ];
}
