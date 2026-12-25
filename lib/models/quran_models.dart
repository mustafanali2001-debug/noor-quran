class SurahMeta {
  final int number;
  final String name;
  final String englishName;
  final int numberOfAyahs;
  final String revelationType;
  final bool isDownloaded;

  const SurahMeta({
    required this.number,
    required this.name,
    required this.englishName,
    required this.numberOfAyahs,
    required this.revelationType,
    this.isDownloaded = false,
  });

  SurahMeta copyWith({bool? isDownloaded}) {
    return SurahMeta(
      number: number,
      name: name,
      englishName: englishName,
      numberOfAyahs: numberOfAyahs,
      revelationType: revelationType,
      isDownloaded: isDownloaded ?? this.isDownloaded,
    );
  }

  Map<String, dynamic> toMap() => {
        'number': number,
        'name': name,
        'english_name': englishName,
        'ayah_count': numberOfAyahs,
        'revelation_type': revelationType,
        'is_downloaded': isDownloaded ? 1 : 0,
      };

  factory SurahMeta.fromDb(Map<String, dynamic> map) => SurahMeta(
        number: map['number'] as int,
        name: map['name'] as String,
        englishName: (map['english_name'] ?? '') as String,
        numberOfAyahs: map['ayah_count'] as int,
        revelationType: map['revelation_type'] as String,
        isDownloaded: (map['is_downloaded'] as int? ?? 0) == 1,
      );

  factory SurahMeta.fromApi(Map<String, dynamic> json) => SurahMeta(
        number: json['number'] as int,
        name: json['name'] as String,
        englishName: (json['englishName'] ?? '') as String,
        numberOfAyahs: json['numberOfAyahs'] as int,
        revelationType: (json['revelationType'] ?? 'Meccan') as String,
      );
}

class AyahModel {
  final int globalNumber;
  final int surahNumber;
  final int numberInSurah;
  final String text;
  final String tafsir;
  final int juz;
  final int page;

  const AyahModel({
    required this.globalNumber,
    required this.surahNumber,
    required this.numberInSurah,
    required this.text,
    required this.tafsir,
    required this.juz,
    required this.page,
  });

  Map<String, dynamic> toMap() => {
        'global_number': globalNumber,
        'surah_number': surahNumber,
        'number_in_surah': numberInSurah,
        'text': text,
        'tafsir': tafsir,
        'juz': juz,
        'page': page,
      };

  factory AyahModel.fromDb(Map<String, dynamic> map) => AyahModel(
        globalNumber: map['global_number'] as int,
        surahNumber: map['surah_number'] as int,
        numberInSurah: map['number_in_surah'] as int,
        text: map['text'] as String,
        tafsir: map['tafsir'] as String,
        juz: map['juz'] as int,
        page: map['page'] as int,
      );
}

class BookmarkModel {
  final int surahNumber;
  final String surahName;
  final int ayahNumber;
  final int globalNumber;
  final String text;
  final String createdAt;

  const BookmarkModel({
    required this.surahNumber,
    required this.surahName,
    required this.ayahNumber,
    required this.globalNumber,
    required this.text,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'surah_number': surahNumber,
        'surah_name': surahName,
        'ayah_number': ayahNumber,
        'global_number': globalNumber,
        'text': text,
        'created_at': createdAt,
      };

  factory BookmarkModel.fromDb(Map<String, dynamic> map) => BookmarkModel(
        surahNumber: map['surah_number'] as int,
        surahName: map['surah_name'] as String,
        ayahNumber: map['ayah_number'] as int,
        globalNumber: map['global_number'] as int,
        text: map['text'] as String,
        createdAt: (map['created_at'] ?? '') as String,
      );
}

class SearchMatchModel {
  final int surahNumber;
  final String surahName;
  final int numberInSurah;
  final String text;

  const SearchMatchModel({
    required this.surahNumber,
    required this.surahName,
    required this.numberInSurah,
    required this.text,
  });
}

class AthkarItem {
  final String id;
  final String category; // 'morning' | 'evening' | 'after_prayer'
  final String title;
  final String text;
  final int targetCount;
  final String virtue;

  const AthkarItem({
    required this.id,
    required this.category,
    required this.title,
    required this.text,
    required this.targetCount,
    required this.virtue,
  });
}
