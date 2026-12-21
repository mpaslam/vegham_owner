import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/network/api_exception.dart';
import '../../auth/models/auth_user.dart';
import '../models/profile_model.dart';
import '../repository/profile_repository.dart';

part 'profile_event.dart';
part 'profile_state.dart';

/// Manages owner profile state using flutter_bloc.
class ProfileBloc extends Bloc<ProfileEvent, ProfileState> {
  ProfileBloc({required this._profileRepository})
    : super(const ProfileInitial()) {
    on<ProfileLoadRequested>((event, emit) async {
      if (state is ProfileLoading || state is ProfileLoaded) {
        return;
      }

      emit(const ProfileLoading());
      try {
        final profile = await _profileRepository.loadProfile(
          currentUser: event.user,
        );
        emit(ProfileLoaded(profile: profile));
      } on ApiException catch (e) {
        emit(
          ProfileFailure(message: e.message, isUnauthorized: e.isUnauthorized),
        );
      } catch (_) {
        emit(
          const ProfileFailure(
            message: 'Unable to load profile. Please try again.',
          ),
        );
      }
    });

    on<ProfileRefreshRequested>((event, emit) async {
      if (state is ProfileLoading) {
        return;
      }

      emit(const ProfileLoading());
      try {
        final profile = await _profileRepository.loadProfile(
          currentUser: event.user,
        );
        emit(ProfileLoaded(profile: profile));
      } on ApiException catch (e) {
        emit(
          ProfileFailure(message: e.message, isUnauthorized: e.isUnauthorized),
        );
      } catch (_) {
        emit(
          const ProfileFailure(
            message: 'Unable to refresh profile. Please try again.',
          ),
        );
      }
    });

    on<ProfileResetRequested>((event, emit) {
      emit(const ProfileInitial());
    });
  }

  final ProfileRepository _profileRepository;
}
