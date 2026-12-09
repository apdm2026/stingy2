import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

/// Abre o banco SQLite do Stingy e cria as tabelas.
///
/// Quem lê e grava dados são os repositórios; esta classe só entrega a conexão.
class AppDatabase {
  /// Sem [path], usa o arquivo `stingy.db` da pasta de bancos do aparelho.
  /// Nos testes, passe `inMemoryDatabasePath` para um banco descartável.
  AppDatabase({this._path});

  static AppDatabase _instance = AppDatabase();

  /// Banco usado pelo app inteiro.
  static AppDatabase get instance => _instance;

  @visibleForTesting
  static set instance(AppDatabase database) => _instance = database;

  final String? _path;
  Future<Database>? _opening;

  // Retorna o banco existente ou abre um novo.
  Future<Database> get database async {
    final opening = _opening ??= _open();

    try {
      return await opening;
    } catch (_) {
      // Permite tentar de novo se a abertura falhou.
      _opening = null;
      rethrow;
    }
  }

  Future<void> close() async {
    final opening = _opening;
    _opening = null;

    if (opening != null) {
      await (await opening).close();
    }
  }

  // Define o caminho e configura o banco.
  Future<Database> _open() async {
    final path = _path ?? join(await getDatabasesPath(), 'stingy.db');

    return await openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDatabase,
    );
  }

  // Cria as tabelas do aplicativo.
  Future<void> _createDatabase(Database db, int version) async {
    // Tabela de categorias.
    await db.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        color TEXT NOT NULL,
        icon TEXT NOT NULL,
        budget_limit REAL DEFAULT 0
      )
    ''');

    // Tabela de despesas.
    await db.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        amount REAL NOT NULL,
        date TEXT NOT NULL,
        description TEXT,
        payment_method TEXT,
        category_id INTEGER,
        FOREIGN KEY (category_id)
          REFERENCES categories (id)
          ON DELETE SET NULL
      )
    ''');
  }
}
