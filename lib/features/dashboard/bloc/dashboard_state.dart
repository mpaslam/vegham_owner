part of 'dashboard_bloc.dart';

sealed class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

final class DashboardInitial extends DashboardState {
  const DashboardInitial();
}

final class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

final class DashboardLoaded extends DashboardState {
  const DashboardLoaded({required this.data, this.isRefreshing = false});

  final DashboardData data;
  final bool isRefreshing;

  @override
  List<Object?> get props => [data, isRefreshing];
}

final class DashboardFailure extends DashboardState {
  const DashboardFailure({required this.message, this.isUnauthorized = false});

  final String message;
  final bool isUnauthorized;

  @override
  List<Object?> get props => [message, isUnauthorized];
}
