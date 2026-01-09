import 'package:flutter/foundation.dart';
import '../models/construction.dart';
import '../models/user.dart';

class DatabaseService {
  static final DatabaseService instance = DatabaseService._init();

  final List<User> _users = [
    User(
      id: 1,
      username: 'admin',
      password: 'admin123',
      nom: 'Admin',
      prenom: 'Système',
      role: 'admin',
    ),
  ];

  final List<Construction> _constructions = [];

  DatabaseService._init() {
    print('✅ Base de données en mémoire initialisée');
  }

  Future<User?> login(String username, String password) async {
    try {
      return _users.firstWhere(
            (user) => user.username == username && user.password == password,
      );
    } catch (e) {
      return null;
    }
  }

  Future<int> createUser(User user) async {
    user.id = _users.length + 1;
    _users.add(user);
    return user.id!;
  }

  Future<int> createConstruction(Construction construction) async {
    construction.id = _constructions.length + 1;
    _constructions.add(construction);
    print('✅ Construction créée: ${construction.adresse}');
    return construction.id!;
  }

  Future<List<Construction>> getAllConstructions() async {
    return List.from(_constructions);
  }

  Future<Construction?> getConstruction(int id) async {
    try {
      return _constructions.firstWhere((c) => c.id == id);
    } catch (e) {
      return null;
    }
  }

  Future<List<Construction>> searchConstructions({
    String? type,
    String? adresse,
  }) async {
    return _constructions.where((construction) {
      bool matchesType = type == null ||
          type.isEmpty ||
          construction.typeConstruction == type;

      bool matchesAdresse = adresse == null ||
          adresse.isEmpty ||
          construction.adresse.toLowerCase().contains(adresse.toLowerCase());

      return matchesType && matchesAdresse;
    }).toList();
  }

  Future<int> updateConstruction(Construction construction) async {
    final index = _constructions.indexWhere((c) => c.id == construction.id);
    if (index != -1) {
      _constructions[index] = construction;
      return 1;
    }
    return 0;
  }

  Future<int> deleteConstruction(int id) async {
    final index = _constructions.indexWhere((c) => c.id == id);
    if (index != -1) {
      _constructions.removeAt(index);
      return 1;
    }
    return 0;
  }

  Future<void> close() async {}
}