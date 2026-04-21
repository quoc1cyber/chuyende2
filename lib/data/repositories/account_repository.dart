import 'dart:convert';

import 'package:crypto/crypto.dart';

import '../local/account_storage.dart';
import '../models/account.dart';

/// Nghiệp vụ tài khoản: đăng ký / đăng nhập (backend cục bộ + API phim qua [VsmovRepository] tách biệt).
class AccountRepository {
  AccountRepository();

  String _hashPassword(String password) =>
      sha256.convert(utf8.encode(password)).toString();

  /// Đăng ký; ném [AccountException] nếu trùng email hoặc mật khẩu quá ngắn.
  Future<Account> register({
    required String email,
    required String password,
    String? hoTen,
  }) async {
    final e = email.trim();
    if (e.isEmpty || !e.contains('@')) {
      throw AccountException('Email không hợp lệ.');
    }
    if (password.length < 6) {
      throw AccountException('Mật khẩu tối thiểu 6 ký tự.');
    }
    final exist = await selectTaiKhoanByEmail(e);
    if (exist != null) {
      throw AccountException('Email đã được đăng ký.');
    }
    final hash = _hashPassword(password);
    final id = await insertTaiKhoan(email: e, matKhauHash: hash, hoTen: hoTen?.trim());
    return Account(
      id: id,
      email: e,
      matKhauHash: hash,
      hoTen: hoTen?.trim(),
      ngayTao: DateTime.now(),
    );
  }

  /// Đăng nhập; trả `null` nếu sai email/mật khẩu.
  Future<Account?> login(String email, String password) async {
    final row = await selectTaiKhoanByEmail(email);
    if (row == null) return null;
    final hash = _hashPassword(password);
    if (row['mat_khau_hash'] != hash) return null;
    return Account.fromMap(row);
  }
}

class AccountException implements Exception {
  AccountException(this.message);
  final String message;

  @override
  String toString() => message;
}
