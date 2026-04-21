/// Khớp bảng SQLite `tai_khoan` (ứng dụng thực hiện hash mật khẩu trước khi lưu).
class Account {
  const Account({
    required this.id,
    required this.email,
    required this.matKhauHash,
    this.hoTen,
    required this.ngayTao,
  });

  final int id;
  final String email;
  final String matKhauHash;
  final String? hoTen;
  final DateTime ngayTao;

  factory Account.fromMap(Map<String, Object?> map) {
    final idRaw = map['id'];
    final ngayRaw = map['ngay_tao'];
    return Account(
      id: idRaw is int ? idRaw : int.parse('$idRaw'),
      email: map['email']! as String,
      matKhauHash: map['mat_khau_hash']! as String,
      hoTen: map['ho_ten'] as String?,
      ngayTao: DateTime.fromMillisecondsSinceEpoch(
        ngayRaw is int ? ngayRaw : int.parse('$ngayRaw'),
      ),
    );
  }
}
