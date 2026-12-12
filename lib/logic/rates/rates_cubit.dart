import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:personal_expense_tracker/data/repositories/rates_repository.dart';

enum RatesError { network, unknown }

class RatesState extends Equatable {
  const RatesState({this.snapshot, this.loading = false, this.error});

  final RatesSnapshot? snapshot;
  final bool loading;
  final RatesError? error;

  @override
  List<Object?> get props => [snapshot, loading, error];
}

class RatesCubit extends Cubit<RatesState> {
  RatesCubit(this._repo) : super(RatesState(snapshot: _repo.cached()));

  final RatesRepository _repo;

  /// Refreshes when data is missing or older than [maxAge].
  Future<void> refreshIfStale({Duration maxAge = const Duration(hours: 3)}) {
    final s = state.snapshot;
    if (s != null && DateTime.now().difference(s.fetchedAt) < maxAge) {
      return Future.value();
    }
    return refresh();
  }

  Future<void> refresh() async {
    if (state.loading) return;
    emit(RatesState(snapshot: state.snapshot, loading: true));
    try {
      final snap = await _repo.fetch();
      if (!isClosed) emit(RatesState(snapshot: snap));
    } on DioException catch (e) {
      final network = e.type == DioExceptionType.connectionError ||
          e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout;
      if (!isClosed) {
        emit(RatesState(
          snapshot: state.snapshot,
          error: network ? RatesError.network : RatesError.unknown,
        ));
      }
    } catch (_) {
      if (!isClosed) {
        emit(RatesState(snapshot: state.snapshot, error: RatesError.unknown));
      }
    }
  }
}
