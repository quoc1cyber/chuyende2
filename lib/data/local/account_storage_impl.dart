import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

Database? _db;

/// Khởi tạo SQLite và bảng `tai_khoan` (Android/iOS/desktop VM).
Future<void> initAccountStorage() async {
  if (_db != null) return;
  final dir = await getDatabasesPath();
  final path = p.join(dir, 'xemphim.db');
  _db = await openDatabase(
    path,
    version: 1,
    onCreate: (db, version) async {
      await db.execute('''
CREATE TABLE tai_khoan (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  email TEXT NOT NULL UNIQUE,
  mat_khau_hash TEXT NOT NULL,
  ho_ten TEXT,
  ngay_tao INTEGER NOT NULL
);
''');
    },
  );
}

Future<Database> _requireDb() async {
  await initAccountStorage();
  return _db!;
}

Future<int> insertTaiKhoan({
  required String email,
  required String matKhauHash,
  String? hoTen,
}) async {
  final db = await _requireDb();
  return db.insert('tai_khoan', {
    'email': email.toLowerCase().trim(),
    'mat_khau_hash': matKhauHash,
    'ho_ten': hoTen,
    'ngay_tao': DateTime.now().millisecondsSinceEpoch,
  });
}

Future<Map<String, Object?>?> selectTaiKhoanByEmail(String email) async {
  final db = await _requireDb();
  final rows = await db.query(
    'tai_khoan',
    where: 'email = ?',
    whereArgs: [email.toLowerCase().trim()],
    limit: 1,
  );
  if (rows.isEmpty) return null;
  return rows.first;
}
