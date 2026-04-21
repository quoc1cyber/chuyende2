import 'package:flutter/foundation.dart';

import '../../data/models/account.dart';
import '../../data/repositories/account_repository.dart';

/// Phiên đăng nhập toàn app (ChangeNotifier).
class AuthController extends ChangeNotifier {
  AuthController(this._accounts);

  final AccountRepository _accounts;

  Account? user;
  bool busy = false;
  String? lastError;

  bool get isLoggedIn => user != null;

  Future<void> register({
    required String email,
    required String password,
    String? hoTen,
  }) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      user = await _accounts.register(email: email, password: password, hoTen: hoTen);
    } on AccountException catch (e) {
      lastError = e.message;
    } catch (e) {
      lastError = e.toString();
    }
    busy = false;
    notifyListeners();
  }

  Future<void> login(String email, String password) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      final u = await _accounts.login(email, password);
      if (u == null) {
        lastError = 'Sai email hoặc mật khẩu.';
      } else {
        user = u;
      }
    } catch (e) {
      lastError = e.toString();
    }
    busy = false;
    notifyListeners();
  }

  void logout() {
    user = null;
    lastError = null;
    notifyListeners();
  }
}
