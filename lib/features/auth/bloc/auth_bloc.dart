import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../models/auth_user.dart';
import '../repository/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._authRepository}) : super(const AuthInitial()) {
    on<AuthSessionCheckRequested>((event, emit) async {
      emit(const AuthLoading());
      try {
        final user = await _authRepository.checkSession();
        if (user != null) {
          emit(AuthAuthenticated(user: user));
        } else {
          emit(const AuthUnauthenticated());
        }
      } catch (_) {
        await _authRepository.logout();
        emit(const AuthUnauthenticated());
      }
    });

    on<AuthLoginRequested>((event, emit) async {
      emit(const AuthLoading());
      try {
        final user = await _authRepository.login(
          email: event.email,
          password: event.password,
        );
        emit(AuthAuthenticated(user: user));
      } on ApiException catch (e) {
        emit(AuthFailure(message: e.message));
      } catch (_) {
        emit(
          const AuthFailure(message: 'Unable to sign in. Please try again.'),
        );
      }
    });

    on<AuthRegisterRequested>((event, emit) async {
      emit(const AuthLoading());
      try {
        final message = await _authRepository.register(
          name: event.name,
          email: event.email,
          password: event.password,
        );
        emit(AuthRegistrationSuccess(message: message));
      } on ApiException catch (e) {
        emit(AuthFailure(message: e.message));
      } catch (_) {
        emit(
          const AuthFailure(
            message: 'Unable to complete registration. Please try again.',
          ),
        );
      }
    });

    on<AuthLogoutRequested>((event, emit) async {
      await _authRepository.logout();
      emit(const AuthUnauthenticated());
    });
  }

  final AuthRepository _authRepository;
}
