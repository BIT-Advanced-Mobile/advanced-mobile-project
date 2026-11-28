import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({required this.name, required this.email});

  final String name;
  final String email;

  @override
  List<Object> get props => [name, email];
}
