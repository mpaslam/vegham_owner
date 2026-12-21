import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../models/dashboard_data.dart';
import '../repository/dashboard_repository.dart';
part 'dashboard_event.dart';
part 'dashboard_state.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  DashboardBloc({required this._dashboardRepository})
    : super(const DashboardInitial()) {
    on<DashboardLoadRequested>((event, emit) async {
      if (state is DashboardLoading || state is DashboardLoaded) {
        return;
      }

      emit(const DashboardLoading());
      try {
        final data = await _dashboardRepository.fetchDashboardData();
        emit(DashboardLoaded(data: data));
      } on ApiException catch (e) {
        emit(
          DashboardFailure(
            message: e.message,
            isUnauthorized: e.isUnauthorized,
          ),
        );
      } catch (_) {
        emit(
          const DashboardFailure(
            message: 'Unable to load dashboard. Please try again.',
          ),
        );
      }
    });

    on<DashboardRefreshRequested>((event, emit) async {
      final current = state;
      if (current is DashboardLoading) {
        return;
      }
      if (current is DashboardLoaded && current.isRefreshing) {
        return;
      }

      if (current is DashboardLoaded) {
        emit(DashboardLoaded(data: current.data, isRefreshing: true));
      } else {
        emit(const DashboardLoading());
      }

      try {
        final data = await _dashboardRepository.fetchDashboardData();
        emit(DashboardLoaded(data: data));
      } on ApiException catch (e) {
        emit(
          DashboardFailure(
            message: e.message,
            isUnauthorized: e.isUnauthorized,
          ),
        );
      } catch (_) {
        emit(
          const DashboardFailure(
            message: 'Unable to refresh dashboard. Please try again.',
          ),
        );
      }
    });

    on<DashboardResetRequested>((event, emit) {
      emit(const DashboardInitial());
    });
  }

  final DashboardRepository _dashboardRepository;
}
