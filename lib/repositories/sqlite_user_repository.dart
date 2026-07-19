import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/user.dart';
import 'in_memory_user_repository.dart';
import 'user_repository.dart';

class SqliteUserRepository implements UserRepository {
  static const _databaseName = 'user_manager.db';
  static const _databaseVersion = 1;
  static const _tableName = 'users';

  final InMemoryUserRepository _fallback = InMemoryUserRepository();
  Future<Database>? _databaseFuture;
  bool _useFallback = false;

  Future<Database> get _database => _databaseFuture ??= _openDatabase();

  Future<Database> _openDatabase() async {
    final databasePath = await getDatabasesPath();
    return openDatabase(
      path.join(databasePath, _databaseName),
      version: _databaseVersion,
      onCreate: (database, version) async {
        await database.execute('''
          CREATE TABLE $_tableName (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            full_name TEXT NOT NULL,
            email TEXT NOT NULL,
            avatar TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<T> _execute<T>({
    required Future<T> Function(Database database) sqliteOperation,
    required Future<T> Function() fallbackOperation,
  }) async {
    final supportsNativeSqlite = !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS);
    if (_useFallback || !supportsNativeSqlite) {
      return fallbackOperation();
    }

    try {
      return await sqliteOperation(await _database);
    } on MissingPluginException {
      // Widget tests do not register the native SQLite plugin.
      _useFallback = true;
      return fallbackOperation();
    }
  }

  @override
  Future<List<UserModel>> getUsers() {
    return _execute(
      sqliteOperation: (database) async {
        final rows = await database.query(_tableName, orderBy: 'id ASC');
        return rows.map(UserModel.fromMap).toList(growable: false);
      },
      fallbackOperation: _fallback.getUsers,
    );
  }

  @override
  Future<void> addUser(UserModel user) {
    return _execute(
      sqliteOperation: (database) async {
        await database.insert(
          _tableName,
          user.toMap(),
          conflictAlgorithm: ConflictAlgorithm.abort,
        );
      },
      fallbackOperation: () => _fallback.addUser(user),
    );
  }

  @override
  Future<void> updateUser(UserModel user) {
    return _execute(
      sqliteOperation: (database) async {
        final values = user.toMap()..remove('id');
        final affectedRows = await database.update(
          _tableName,
          values,
          where: 'id = ?',
          whereArgs: <Object>[user.id],
        );
        if (affectedRows == 0) {
          throw StateError('Không tìm thấy người dùng có ID ${user.id}');
        }
      },
      fallbackOperation: () => _fallback.updateUser(user),
    );
  }

  @override
  Future<void> deleteUser(int id) {
    return _execute(
      sqliteOperation: (database) async {
        await database.delete(
          _tableName,
          where: 'id = ?',
          whereArgs: <Object>[id],
        );
      },
      fallbackOperation: () => _fallback.deleteUser(id),
    );
  }
}
