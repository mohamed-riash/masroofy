import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:personal_expense_tracker/data/models/models.dart';
import 'package:personal_expense_tracker/domain/subscription_scheduler.dart';
import 'package:personal_expense_tracker/core/utils/error_reporter.dart';

/// All of a user's financial data in Firestore, under `users/{uid}/...`.
///
/// Writes are fire-and-forget: Firestore applies them to the local cache
/// immediately (so the UI updates offline) and syncs in the background.
/// Awaiting them would hang until the server answers. Failures are reported
/// on [errors].
class FinanceRepository {
  FinanceRepository(this.uid, [FirebaseFirestore? db])
      : _db = db ?? FirebaseFirestore.instance;

  final String uid;
  final FirebaseFirestore _db;
  final _errors = StreamController<Object>.broadcast();

  Stream<Object> get errors => _errors.stream;

  DocumentReference<Map<String, dynamic>> get _user =>
      _db.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _col(String name) =>
      _user.collection(name);

  static const transactionsCol = 'transactions';
  static const walletsCol = 'wallets';
  static const categoriesCol = 'categories';
  static const budgetsCol = 'budgets';
  static const goalsCol = 'goals';
  static const debtsCol = 'debts';
  static const gameyasCol = 'gameyas';
  static const subscriptionsCol = 'subscriptions';

  static const allCollections = [
    transactionsCol,
    walletsCol,
    categoriesCol,
    budgetsCol,
    goalsCol,
    debtsCol,
    gameyasCol,
    subscriptionsCol,
  ];

  String newId(String collection) => _col(collection).doc().id;

  /// Permanently deletes everything stored for this user. Unlike other
  /// writes this is awaited and reads from the server, so nothing that only
  /// exists remotely is left behind; it needs a connection.
  Future<void> deleteAllData() async {
    for (final name in allCollections) {
      final snap =
          await _col(name).get(const GetOptions(source: Source.server));
      // Firestore batches are capped at 500 writes.
      for (var i = 0; i < snap.docs.length; i += 400) {
        final batch = _db.batch();
        for (final doc in snap.docs.skip(i).take(400)) {
          batch.delete(doc.reference);
        }
        await batch.commit();
      }
    }
    await _user.delete();
  }

  void _fire(Future<void> future) {
    unawaited(future.catchError((Object e, StackTrace st) {
      ErrorReporter.report(e, st, reason: 'Firestore write failed');
      if (!_errors.isClosed) _errors.add(e);
    }));
  }

  Stream<List<T>> _watch<T>(
    String collection,
    T Function(Map<String, dynamic>, String) parse, {
    Query<Map<String, dynamic>> Function(CollectionReference<Map<String, dynamic>>)? query,
  }) {
    final ref = _col(collection);
    return (query?.call(ref) ?? ref).snapshots().map((snap) {
      final list = <T>[];
      for (final doc in snap.docs) {
        try {
          list.add(parse(doc.data(), doc.id));
        } catch (e, st) {
          // A single malformed document must not break the whole screen.
          ErrorReporter.report(e, st, reason: 'Malformed $collection document');
        }
      }
      return list;
    });
  }

  // ------------------------------------------------------------- Streams
  Stream<List<Txn>> watchTransactions() => _watch(
        transactionsCol,
        Txn.fromMap,
        query: (c) => c.orderBy('date', descending: true),
      );
  Stream<List<Wallet>> watchWallets() => _watch(walletsCol, Wallet.fromMap);
  Stream<List<TxCategory>> watchCategories() =>
      _watch(categoriesCol, TxCategory.fromMap);
  Stream<List<Budget>> watchBudgets() => _watch(budgetsCol, Budget.fromMap);
  Stream<List<Goal>> watchGoals() => _watch(goalsCol, Goal.fromMap);
  Stream<List<Debt>> watchDebts() => _watch(debtsCol, Debt.fromMap);
  Stream<List<Gameya>> watchGameyas() => _watch(gameyasCol, Gameya.fromMap);
  Stream<List<Subscription>> watchSubscriptions() =>
      _watch(subscriptionsCol, (m, id) => Subscription.fromMap(m, id));

  // ------------------------------------------------------------- Generic
  void _set(String col, String id, Map<String, dynamic> data) =>
      _fire(_col(col).doc(id).set(data));
  void _delete(String col, String id) => _fire(_col(col).doc(id).delete());

  // ------------------------------------------------------------- Transactions
  void saveTransaction(Txn t) {
    final data = t.toMap();
    // Keep the legacy field so older app versions can still show something.
    data['category'] = t.categoryId;
    if (t.toWalletId == null) data['toWalletId'] = FieldValue.delete();
    _fire(_col(transactionsCol)
        .doc(t.id)
        .set(data, SetOptions(merge: true)));
  }

  void deleteTransaction(String id) => _delete(transactionsCol, id);

  // ------------------------------------------------------------- Others
  void saveWallet(Wallet w) => _set(walletsCol, w.id, w.toMap());
  void deleteWallet(String id) => _delete(walletsCol, id);

  void saveCategory(TxCategory c) => _set(categoriesCol, c.id, c.toMap());
  void deleteCategory(String id) => _delete(categoriesCol, id);

  void saveBudget(Budget b) => _set(budgetsCol, b.id, b.toMap());
  void deleteBudget(String id) => _delete(budgetsCol, id);

  void saveGoal(Goal g) => _set(goalsCol, g.id, g.toMap());
  void deleteGoal(String id) => _delete(goalsCol, id);
  void addToGoal(String id, double delta) => _fire(_col(goalsCol)
      .doc(id)
      .update({'saved': FieldValue.increment(delta)}));

  void saveDebt(Debt d) => _set(debtsCol, d.id, d.toMap());
  void deleteDebt(String id) => _delete(debtsCol, id);
  void addDebtPayment(String id, double amount) => _fire(_col(debtsCol)
      .doc(id)
      .update({'paid': FieldValue.increment(amount)}));

  void saveGameya(Gameya g) => _set(gameyasCol, g.id, g.toMap());
  void deleteGameya(String id) => _delete(gameyasCol, id);
  void setGameyaRoundPaid(String id, int round, bool paid) =>
      _fire(_col(gameyasCol).doc(id).update({
        'paidRounds': paid
            ? FieldValue.arrayUnion([round])
            : FieldValue.arrayRemove([round]),
      }));
  void setGameyaReceived(String id, bool received) =>
      _fire(_col(gameyasCol).doc(id).update({'received': received}));

  void saveSubscription(Subscription s) {
    final data = s.toMap();
    // Remove v1-only fields once a subscription is saved by v2.
    data['lastProcessedDate'] = FieldValue.delete();
    data['nextBillingDate'] = FieldValue.delete();
    data['category'] = FieldValue.delete();
    _fire(_col(subscriptionsCol)
        .doc(s.id)
        .set(data, SetOptions(merge: true)));
  }

  void deleteSubscription(String id) => _delete(subscriptionsCol, id);

  /// Records every charge that is due and moves `nextDueDate` forward, in
  /// one atomic batch. Charge ids are deterministic, so running this twice
  /// (or on two devices) never duplicates a payment.
  ///
  /// Returns how many charges were recorded.
  int processDueSubscriptions(
    List<Subscription> subs,
    DateTime now,
    String Function(Subscription) noteFor,
  ) {
    final batch = _db.batch();
    var charges = 0;
    for (final sub in subs) {
      final due = SubscriptionScheduler.dueCharges(sub, now);
      if (due.isEmpty) continue;
      for (final date in due.dates) {
        final id = SubscriptionScheduler.chargeId(sub.id, date);
        final txn = Txn(
          id: id,
          amount: sub.amount,
          type: TxType.expense,
          categoryId: sub.categoryId,
          walletId: sub.walletId,
          date: DateTime(date.year, date.month, date.day, 9),
          note: noteFor(sub),
          source: TxSource.subscription,
          subscriptionId: sub.id,
        );
        final data = txn.toMap()..['category'] = txn.categoryId;
        batch.set(_col(transactionsCol).doc(id), data);
        charges++;
      }
      final updated = sub.copyWith(nextDueDate: due.nextDueDate).toMap();
      batch.set(
        _col(subscriptionsCol).doc(sub.id),
        {
          ...updated,
          'lastProcessedDate': FieldValue.delete(),
          'nextBillingDate': FieldValue.delete(),
        },
        SetOptions(merge: true),
      );
    }
    if (charges > 0) _fire(batch.commit());
    return charges;
  }

  void dispose() => _errors.close();
}
