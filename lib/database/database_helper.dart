import 'package:sqflite/sqflite.dart' hide Transaction;
import 'package:path/path.dart';
import '../models/transaction.dart';

/// Helper class untuk mengelola database SQLite.
/// Menggunakan Singleton Pattern untuk satu koneksi database.
class DatabaseHelper {
  // Private constructor
  DatabaseHelper._privateConstructor();
  // Instance tunggal DatabaseHelper
  static final DatabaseHelper instance = DatabaseHelper._privateConstructor();
  // Variabel database
  static Database? _database;
  static const String _databaseName = 'money_notes.db';
  static const int _databaseVersion = 1;
  static const String tableTransactions = 'transactions';

  /// Mendapatkan referensi database.
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  /// Membuat dan membuka file database.
  Future<Database> _initDatabase() async {
    String databasesPath = await getDatabasesPath();
    String path = join(databasesPath, _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
    );
  }

  /// Membuat tabel transactions saat database pertama kali dibuat.
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
CREATE TABLE $tableTransactions (
id INTEGER PRIMARY KEY AUTOINCREMENT,
tanggal TEXT NOT NULL,
nominal REAL NOT NULL,
keterangan TEXT,
jenis TEXT NOT NULL
)
''');
  }

  // =========================================================
  // --- FUNGSI CRUD DATABASE ---
  // =========================================================
  // --- CREATE (Insert) ---
  /// Menyimpan transaksi baru ke database.
  Future<int> insertTransaction(Transaction transaction) async {
    Database db = await database;
    Map<String, dynamic> row = transaction.toMap();
    row.remove('id'); // ID otomatis dibuat oleh database (AUTOINCREMENT)
    return await db.insert(tableTransactions, row);
  }

  // --- READ (Query All) ---
  /// Mengambil semua data transaksi dari database.
  Future<List<Transaction>> getAllTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? jenis,
  }) async {
    Database db = await database;

    final List<String> whereClauses = [];
    final List<Object?> whereArgs = [];

    if (startDate != null) {
      final startOfDay = DateTime(startDate.year, startDate.month, startDate.day);
      whereClauses.add('tanggal >= ?');
      whereArgs.add(startOfDay.toIso8601String());
    }

    if (endDate != null) {
      final endOfDay = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59, 999);
      whereClauses.add('tanggal <= ?');
      whereArgs.add(endOfDay.toIso8601String());
    }

    if (jenis != null && jenis.toLowerCase() != 'semua') {
      // Pakai LOWER() di kedua sisi supaya cocok meski beda kapitalisasi
      // (data tersimpan 'pemasukan'/'pengeluaran', filter UI 'Pemasukan'/'Pengeluaran')
      whereClauses.add('LOWER(jenis) = LOWER(?)');
      whereArgs.add(jenis);
    }

    final List<Map<String, dynamic>> maps = await db.query(
      tableTransactions,
      where: whereClauses.isEmpty ? null : whereClauses.join(' AND '),
      whereArgs: whereClauses.isEmpty ? null : whereArgs,
      orderBy: 'tanggal DESC',
    );

    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  /// Mengambil 5 transaksi terbaru dari database.
  Future<List<Transaction>> getRecentTransactions() async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      tableTransactions,
      orderBy: 'tanggal DESC',
      limit: 5,
    );
    return maps.map((map) => Transaction.fromMap(map)).toList();
  }

  // --- UPDATE ---
  /// Mengupdate data transaksi yang sudah ada di database.
  Future<int> updateTransaction(Transaction transaction) async {
    Database db = await database;
    return await db.update(
      tableTransactions,
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  // --- DELETE ---
  /// Menghapus transaksi dari database berdasarkan id.
  Future<int> deleteTransaction(int id) async {
    Database db = await database;
    return await db.delete(tableTransactions, where: 'id = ?', whereArgs: [id]);
  }
}