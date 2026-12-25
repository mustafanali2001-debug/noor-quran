import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/quran_models.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'noor_quran_offline.db');
    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE surahs (
            number INTEGER PRIMARY KEY,
            name TEXT NOT NULL,
            english_name TEXT,
            ayah_count INTEGER NOT NULL,
            revelation_type TEXT NOT NULL,
            is_downloaded INTEGER NOT NULL DEFAULT 0
          )
        ''');

        await db.execute('''
          CREATE TABLE ayahs (
            global_number INTEGER PRIMARY KEY,
            surah_number INTEGER NOT NULL,
            number_in_surah INTEGER NOT NULL,
            text TEXT NOT NULL,
            tafsir TEXT NOT NULL,
            juz INTEGER NOT NULL,
            page INTEGER NOT NULL
          )
        ''');

        await db.execute('CREATE INDEX idx_ayahs_surah ON ayahs(surah_number)');

        await db.execute('''
          CREATE TABLE bookmarks (
            surah_number INTEGER NOT NULL,
            ayah_number INTEGER NOT NULL,
            surah_name TEXT NOT NULL,
            global_number INTEGER NOT NULL,
            text TEXT NOT NULL,
            created_at TEXT NOT NULL,
            PRIMARY KEY (surah_number, ayah_number)
          )
        ''');
      },
    );
    return _db!;
  }

  Future<List<SurahMeta>> getCachedSurahs() async {
    final db = await database;
    final rows = await db.query('surahs', orderBy: 'number ASC');
    return rows.map(SurahMeta.fromDb).toList();
  }

  Future<void> saveSurahList(List<SurahMeta> surahs) async {
    final db = await database;
    final existing = await getCachedSurahs();
    final downloadedSet = {
      for (final s in existing)
        if (s.isDownloaded) s.number
    };

    final batch = db.batch();
    for (final s in surahs) {
      batch.insert(
        'surahs',
        s.copyWith(isDownloaded: downloadedSet.contains(s.number)).toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<AyahModel>> getCachedAyahs(int surahNumber) async {
    final db = await database;
    final rows = await db.query(
      'ayahs',
      where: 'surah_number = ?',
      whereArgs: [surahNumber],
      orderBy: 'number_in_surah ASC',
    );
    return rows.map(AyahModel.fromDb).toList();
  }

  Future<void> saveSurahAyahs(int surahNumber, List<AyahModel> ayahs) async {
    final db = await database;
    final batch = db.batch();
    for (final ayah in ayahs) {
      batch.insert(
        'ayahs',
        ayah.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    batch.update(
      'surahs',
      {'is_downloaded': 1},
      where: 'number = ?',
      whereArgs: [surahNumber],
    );
    await batch.commit(noResult: true);
  }

  Future<int> getDownloadedSurahsCount() async {
    final db = await database;
    final res = await db.rawQuery('SELECT COUNT(*) as c FROM surahs WHERE is_downloaded = 1');
    return Sqflite.firstIntValue(res) ?? 0;
  }

  // Bookmarks
  Future<List<BookmarkModel>> getBookmarks() async {
    final db = await database;
    final rows = await db.query('bookmarks', orderBy: 'created_at DESC');
    return rows.map(BookmarkModel.fromDb).toList();
  }

  Future<bool> isBookmarked(int surahNumber, int ayahNumber) async {
    final db = await database;
    final rows = await db.query(
      'bookmarks',
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<bool> toggleBookmark(BookmarkModel bookmark) async {
    final db = await database;
    final exists = await isBookmarked(bookmark.surahNumber, bookmark.ayahNumber);
    if (exists) {
      await db.delete(
        'bookmarks',
        where: 'surah_number = ? AND ayah_number = ?',
        whereArgs: [bookmark.surahNumber, bookmark.ayahNumber],
      );
      return false;
    } else {
      await db.insert(
        'bookmarks',
        bookmark.toMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      return true;
    }
  }

  Future<void> clearAllBookmarks() async {
    final db = await database;
    await db.delete('bookmarks');
  }
}
