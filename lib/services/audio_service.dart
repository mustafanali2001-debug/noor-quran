import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import '../models/quran_models.dart';
import 'settings_service.dart';

enum RepeatOption { off, times3, times5, infinite }

class QuranAudioService extends ChangeNotifier {
  QuranAudioService._() {
    _player.playerStateStream.listen((state) {
      isPlaying = state.playing;
      if (state.processingState == ProcessingState.completed) {
        _handleAyahCompleted();
      }
      notifyListeners();
    });
  }

  static final QuranAudioService instance = QuranAudioService._();

  static const String _audioCdn = 'https://cdn.islamic.network/quran/audio/128';

  final AudioPlayer _player = AudioPlayer();
  List<AyahModel> _playlist = [];
  String currentSurahName = '';
  int currentIndex = -1;
  bool isPlaying = false;
  RepeatOption repeatOption = RepeatOption.off;
  int _repeatDone = 0;

  AudioPlayer get player => _player;

  AyahModel? get currentAyah =>
      (currentIndex >= 0 && currentIndex < _playlist.length)
          ? _playlist[currentIndex]
          : null;

  String get repeatLabel {
    switch (repeatOption) {
      case RepeatOption.off:
        return 'تكرار: إيقاف';
      case RepeatOption.times3:
        return 'تكرار: ٣×';
      case RepeatOption.times5:
        return 'تكرار: ٥×';
      case RepeatOption.infinite:
        return 'تكرار: مستمر';
    }
  }

  void cycleRepeatOption() {
    final values = RepeatOption.values;
    repeatOption = values[(repeatOption.index + 1) % values.length];
    _repeatDone = 0;
    notifyListeners();
  }

  Future<void> playAyah({
    required List<AyahModel> surahAyahs,
    required String surahName,
    required int index,
  }) async {
    if (index < 0 || index >= surahAyahs.length) return;

    if (currentIndex == index &&
        currentSurahName == surahName &&
        _playlist.isNotEmpty &&
        _playlist.first.surahNumber == surahAyahs.first.surahNumber) {
      if (_player.playing) {
        await _player.pause();
      } else {
        await _player.play();
      }
      return;
    }

    _playlist = surahAyahs;
    currentSurahName = surahName;
    currentIndex = index;
    _repeatDone = 0;
    notifyListeners();

    final ayah = _playlist[index];
    final reciter = SettingsService.instance.reciter;
    final url = '$_audioCdn/$reciter/${ayah.globalNumber}.mp3';

    await SettingsService.instance
        .saveLastRead(ayah.surahNumber, surahName, ayah.numberInSurah);

    await _player.setUrl(url);
    await _player.play();
  }

  Future<void> _handleAyahCompleted() async {
    if (currentIndex < 0 || _playlist.isEmpty) return;

    if (repeatOption == RepeatOption.infinite) {
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }

    final maxRepeats = repeatOption == RepeatOption.times3
        ? 3
        : (repeatOption == RepeatOption.times5 ? 5 : 1);

    if (_repeatDone < maxRepeats - 1) {
      _repeatDone += 1;
      await _player.seek(Duration.zero);
      await _player.play();
      return;
    }

    _repeatDone = 0;
    await SettingsService.instance.addWird(1);

    if (currentIndex < _playlist.length - 1) {
      await playAyah(
        surahAyahs: _playlist,
        surahName: currentSurahName,
        index: currentIndex + 1,
      );
    } else {
      isPlaying = false;
      notifyListeners();
    }
  }

  Future<void> togglePlayPause() async {
    if (currentIndex < 0) return;
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
  }

  Future<void> playNext() async {
    if (currentIndex >= 0 && currentIndex < _playlist.length - 1) {
      await playAyah(
        surahAyahs: _playlist,
        surahName: currentSurahName,
        index: currentIndex + 1,
      );
    }
  }

  Future<void> playPrevious() async {
    if (currentIndex > 0) {
      await playAyah(
        surahAyahs: _playlist,
        surahName: currentSurahName,
        index: currentIndex - 1,
      );
    }
  }

  Future<void> stop() async {
    await _player.stop();
    currentIndex = -1;
    isPlaying = false;
    notifyListeners();
  }
}
