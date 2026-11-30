import 'package:equatable/equatable.dart';

class AuthUser extends Equatable {
  const AuthUser({
    required this.name,
    required this.email,
    this.id = '',
    this.role = 'student',
  });

  final String id;
  final String name;
  final String email;
  final String role;

  @override
  List<Object> get props => [id, name, email, role];
}
