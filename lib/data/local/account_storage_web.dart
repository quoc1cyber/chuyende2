/// Bộ nhớ trong RAM (trình duyệt không dùng SQLite trực tiếp). Schema giống bảng `tai_khoan`.
final List<Map<String, Object?>> _rows = [];
int _nextId = 1;

Future<void> initAccountStorage() async {}

Future<int> insertTaiKhoan({
  required String email,
  required String matKhauHash,
  String? hoTen,
}) async {
  final id = _nextId++;
  _rows.add({
    'id': id,
    'email': email.toLowerCase().trim(),
    'mat_khau_hash': matKhauHash,
    'ho_ten': hoTen,
    'ngay_tao': DateTime.now().millisecondsSinceEpoch,
  });
  return id;
}

Future<Map<String, Object?>?> selectTaiKhoanByEmail(String email) async {
  final e = email.toLowerCase().trim();
  for (final r in _rows) {
    if (r['email'] == e) return r;
  }
  return null;
}
