part of 'profile_bloc.dart';

/// Base class for profile events.
sealed class ProfileEvent extends Equatable {
  const ProfileEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the profile screen opens.
final class ProfileLoadRequested extends ProfileEvent {
  const ProfileLoadRequested({this.user});

  final AuthUser? user;

  @override
  List<Object?> get props => [user];
}

/// Dispatched on pull-to-refresh or retry.
final class ProfileRefreshRequested extends ProfileEvent {
  const ProfileRefreshRequested({this.user});

  final AuthUser? user;

  @override
  List<Object?> get props => [user];
}

/// Dispatched on logout to clear cached profile state.
final class ProfileResetRequested extends ProfileEvent {
  const ProfileResetRequested();
}
