class User {
  int? id;
  String username;
  String password; // En production, utilisez un hash!
  String nom;
  String prenom;
  String role;

  User({
    this.id,
    required this.username,
    required this.password,
    required this.nom,
    required this.prenom,
    this.role = 'agent',
  });

  // Convertir en Map pour la base de données
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'nom': nom,
      'prenom': prenom,
      'role': role,
    };
  }

  // Créer depuis Map (base de données)
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'],
      username: map['username'],
      password: map['password'],
      nom: map['nom'],
      prenom: map['prenom'],
      role: map['role'],
    );
  }
}
