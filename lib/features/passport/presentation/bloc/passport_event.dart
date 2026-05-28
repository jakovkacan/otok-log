part of 'passport_bloc.dart';

sealed class PassportEvent extends Equatable {
  const PassportEvent();
}

final class PassportLoadRequested extends PassportEvent {
  const PassportLoadRequested();

  @override
  List<Object?> get props => [];
}

final class _PassportUserUpdated extends PassportEvent {
  const _PassportUserUpdated({required this.user});

  final User user;

  @override
  List<Object?> get props => [user];
}
