import 'package:flutter/material.dart';
import '../services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService();
  bool _isAuthenticated = false;
  bool _isLoading = true;
  Map<String, dynamic>? _currentUser;

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  Map<String, dynamic>? get currentUser => _currentUser;

  String get userName =>
      (_currentUser?['full_name'] ?? _currentUser?['username'] ?? 'Profissional').toString();
  String get username => (_currentUser?['username'] ?? '').toString();
  String get userRole => (_currentUser?['role'] ?? 'ENFERMEIRO').toString().toUpperCase();
  bool get isSuperuser => _currentUser?['is_superuser'] == true;

  bool get canWriteClinicalRules => isSuperuser || userRole == 'ADMIN' || userRole == 'MEDICO';
  bool get canManageDevices => isSuperuser || userRole == 'ADMIN' || userRole == 'ENGENHEIRO_CLINICO';
  bool get canManagePatients =>
      isSuperuser || userRole == 'ADMIN' || userRole == 'MEDICO' || userRole == 'ENFERMEIRO';
  bool get canAcknowledgeAlarms =>
      isSuperuser || userRole == 'ADMIN' || userRole == 'MEDICO' || userRole == 'ENFERMEIRO';
  bool get canReadAudit =>
      isSuperuser || userRole == 'ADMIN' || userRole == 'MEDICO' || userRole == 'ENGENHEIRO_CLINICO';
  bool get isAdmin => isSuperuser || userRole == 'ADMIN';

  AuthProvider() {
    _checkLoginStatus();
  }

  Future<void> _checkLoginStatus() async {
    final hasToken = await _authService.isLoggedIn();
    if (hasToken) {
      // Valida o token junto à API (/auth/me) para garantir que não expirou nem foi desativado
      final user = await _authService.fetchCurrentUser();
      if (user != null) {
        _currentUser = user;
        _isAuthenticated = true;
      } else {
        await _authService.logout();
        _currentUser = null;
        _isAuthenticated = false;
      }
    } else {
      _currentUser = null;
      _isAuthenticated = false;
    }
    _isLoading = false;
    notifyListeners();
  }

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    notifyListeners();

    final success = await _authService.login(username, password);
    if (success) {
      _currentUser = await _authService.fetchCurrentUser();
      _isAuthenticated = _currentUser != null;
    } else {
      _currentUser = null;
      _isAuthenticated = false;
    }

    _isLoading = false;
    notifyListeners();

    return _isAuthenticated;
  }

  Future<void> logout() async {
    await _authService.logout();
    _currentUser = null;
    _isAuthenticated = false;
    notifyListeners();
  }
}
