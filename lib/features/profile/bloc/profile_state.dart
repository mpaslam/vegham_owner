part of 'profile_bloc.dart';

/// Base class for profile states.
sealed class ProfileState extends Equatable {
  const ProfileState();

  @override
  List<Object?> get props => [];
}

/// Initial state before profile is loaded.
final class ProfileInitial extends ProfileState {
  const ProfileInitial();
}

/// Loading state while fetching profile data.
final class ProfileLoading extends ProfileState {
  const ProfileLoading();
}

/// Loaded state containing [profile].
final class ProfileLoaded extends ProfileState {
  const ProfileLoaded({required this.profile});

  final ProfileModel profile;

  @override
  List<Object?> get props => [profile];
}

/// Failure state when loading profile fails.
final class ProfileFailure extends ProfileState {
  const ProfileFailure({required this.message, this.isUnauthorized = false});

  final String message;
  final bool isUnauthorized;

  @override
  List<Object?> get props => [message, isUnauthorized];
}
