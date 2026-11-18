class AppUser {
  final String id;
  final String name;
  final String email;

  const AppUser({required this.id, required this.name, required this.email});

  factory AppUser.fromMap(Map<String, dynamic> map) {
    final name = (map['name'] ?? map['nome'] ?? 'Usuário').toString().trim();
    return AppUser(
      id: map['id']?.toString() ?? '',
      name: name.isEmpty ? 'Usuário' : name,
      email: (map['email'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {'id': id, 'name': name, 'email': email};
  }
}
