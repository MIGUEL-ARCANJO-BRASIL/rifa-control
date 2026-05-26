import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'dart:async';

class DbHelper {
  static final DbHelper _instance = DbHelper._internal();
  static Database? _database;

  factory DbHelper() {
    return _instance;
  }

  DbHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final pathString = join(dbPath, 'rifacontrol.db');

    return await openDatabase(
      pathString,
      version: 3,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
      onConfigure: _onConfigure,
    );
  }

  Future<void> _onConfigure(Database db) async {
    // Habilita chaves estrangeiras no SQLite
    await db.execute('PRAGMA foreign_keys = ON');
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE vendas ADD COLUMN qtdPix INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE vendas ADD COLUMN qtdDinheiro INTEGER NOT NULL DEFAULT 0');
      await db.execute('ALTER TABLE vendas ADD COLUMN qtdCartao INTEGER NOT NULL DEFAULT 0');
    }
    if (oldVersion < 3) {
      await db.execute('ALTER TABLE vendas ADD COLUMN updatedAt TEXT');
      // Inicializa updatedAt com o valor de dataVenda para registros existentes
      await db.execute('UPDATE vendas SET updatedAt = dataVenda WHERE updatedAt IS NULL');
    }
  }

  Future<void> _onCreate(Database db, int version) async {
    // Criando a tabela de campanhas
    await db.execute('''
      CREATE TABLE campanhas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nome TEXT NOT NULL,
        descricao TEXT,
        precoPorCota REAL NOT NULL,
        totalCotas INTEGER NOT NULL,
        dataCriacao TEXT NOT NULL,
        dataEncerramento TEXT,
        status TEXT NOT NULL
      )
    ''');

    // Criando a tabela de vendas com chave estrangeira e cascade on delete
    await db.execute('''
      CREATE TABLE vendas (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        campanhaId INTEGER NOT NULL,
        nomeComprador TEXT NOT NULL,
        celular TEXT NOT NULL,
        quantidade INTEGER NOT NULL,
        valorTotal REAL NOT NULL,
        formaPagamento TEXT NOT NULL,
        observacao TEXT,
        dataVenda TEXT NOT NULL,
        pago INTEGER NOT NULL,
        blocoInicio INTEGER NOT NULL,
        qtdPix INTEGER NOT NULL DEFAULT 0,
        qtdDinheiro INTEGER NOT NULL DEFAULT 0,
        qtdCartao INTEGER NOT NULL DEFAULT 0,
        updatedAt TEXT NOT NULL DEFAULT '',
        FOREIGN KEY (campanhaId) REFERENCES campanhas (id) ON DELETE CASCADE
      )
    ''');
  }

  // ==========================================
  // Métodos da Campanha
  // ==========================================

  Future<int> insertCampanha(Map<String, dynamic> map) async {
    final db = await database;
    return await db.insert('campanhas', map);
  }

  Future<List<Map<String, dynamic>>> getCampanhas() async {
    final db = await database;
    return await db.query('campanhas', orderBy: 'dataCriacao DESC');
  }

  Future<Map<String, dynamic>?> getCampanhaById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'campanhas',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<int> updateCampanha(Map<String, dynamic> map) async {
    final db = await database;
    final int id = map['id'] as int;
    return await db.update(
      'campanhas',
      map,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteCampanha(int id) async {
    final db = await database;
    return await db.delete(
      'campanhas',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ==========================================
  // Métodos de Vendas
  // ==========================================

  Future<int> insertVenda(Map<String, dynamic> map) async {
    final db = await database;
    return await db.insert('vendas', map);
  }

  Future<List<Map<String, dynamic>>> getVendasByCampanha(int campanhaId) async {
    final db = await database;
    return await db.query(
      'vendas',
      where: 'campanhaId = ?',
      whereArgs: [campanhaId],
      orderBy: 'updatedAt DESC',
    );
  }

  Future<List<Map<String, dynamic>>> getVendas() async {
    final db = await database;
    return await db.query('vendas', orderBy: 'dataVenda DESC');
  }

  Future<Map<String, dynamic>?> getVendaById(int id) async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'vendas',
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return maps.first;
    }
    return null;
  }

  Future<int> updateVenda(Map<String, dynamic> map) async {
    final db = await database;
    final int id = map['id'] as int;
    return await db.update(
      'vendas',
      map,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> deleteVenda(int id) async {
    final db = await database;
    return await db.delete(
      'vendas',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Retorna a soma de todas as cotas vendidas para uma campanha específica.
  Future<int> getSumQuantidadeCotasByCampanha(int campanhaId) async {
    final db = await database;
    final List<Map<String, dynamic>> result = await db.rawQuery(
      'SELECT SUM(quantidade) as total FROM vendas WHERE campanhaId = ?',
      [campanhaId],
    );
    if (result.isNotEmpty && result.first['total'] != null) {
      return result.first['total'] as int;
    }
    return 0;
  }
}
