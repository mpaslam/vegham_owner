part of 'auth_bloc.dart';

/// Base class for authentication states.
sealed class AuthState extends Equatable {
  const AuthState();

  @override
  List<Object?> get props => [];
}

/// Initial state before session check completes.
final class AuthInitial extends AuthState {
  const AuthInitial();
}

/// Loading state during login, registration, or session check.
final class AuthLoading extends AuthState {
  const AuthLoading();
}

/// State when a valid owner session is active.
final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({required this.user});

  final AuthUser user;

  @override
  List<Object?> get props => [user];
}

/// State when no active owner session exists.
final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// State when login, registration, or session restoration fails.
final class AuthFailure extends AuthState {
  const AuthFailure({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}

/// State when owner registration succeeds without auto-login.
final class AuthRegistrationSuccess extends AuthState {
  const AuthRegistrationSuccess({required this.message});

  final String message;

  @override
  List<Object?> get props => [message];
}
