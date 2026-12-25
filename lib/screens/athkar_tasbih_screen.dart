import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/athkar_data.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

class AthkarTasbihScreen extends StatefulWidget {
  const AthkarTasbihScreen({super.key});

  @override
  State<AthkarTasbihScreen> createState() => _AthkarTasbihScreenState();
}

class _AthkarTasbihScreenState extends State<AthkarTasbihScreen> {
  String _selectedCategory = 'morning'; // morning | evening | after_prayer | tasbih
  final Map<String, int> _progress = {};

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final colors = AppThemeColors.of(settings.themeMode);

        return Column(
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Row(
                children: [
                  _catChip('أذكار الصباح', 'morning', colors),
                  const SizedBox(width: 6),
                  _catChip('أذكار المساء', 'evening', colors),
                  const SizedBox(width: 6),
                  _catChip('بعد الصلاة', 'after_prayer', colors),
                  const SizedBox(width: 6),
                  _catChip('السبحة الإلكترونية', 'tasbih', colors),
                ],
              ),
            ),
            Expanded(
              child: _selectedCategory == 'tasbih'
                  ? _buildTasbihView(colors, settings)
                  : _buildAthkarList(colors),
            ),
          ],
        );
      },
    );
  }

  Widget _catChip(String label, String key, AppThemeColors colors) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedCategory == key,
      selectedColor: colors.accentSoft,
      onSelected: (_) => setState(() => _selectedCategory = key),
    );
  }

  Widget _buildAthkarList(AppThemeColors colors) {
    final items = kAthkarItems.where((a) => a.category == _selectedCategory).toList();

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final item = items[idx];
        final current = _progress[item.id] ?? 0;
        final done = current >= item.targetCount;

        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            if (done) return;
            HapticFeedback.lightImpact();
            setState(() => _progress[item.id] = current + 1);
          },
          child: Card(
            color: done ? colors.accentSoft : colors.surfaceBg,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colors.accent,
                          fontSize: 14,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: done ? colors.accent : colors.goldSoft,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          done
                              ? 'تم ✓'
                              : '${toArabicDigits(current)} / ${toArabicDigits(item.targetCount)}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: done ? Colors.white : colors.gold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    item.text,
                    style: quranTextStyle(21, colors.textPrimary),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    item.virtue,
                    style: TextStyle(fontSize: 12, color: colors.textSecondary),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTasbihView(AppThemeColors colors, SettingsService settings) {
    final phrase = kTasbihPhrases[
        settings.tasbihPhraseIndex.clamp(0, kTasbihPhrases.length - 1)];

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                DropdownButtonFormField<int>(
                  value: settings.tasbihPhraseIndex
                      .clamp(0, kTasbihPhrases.length - 1),
                  decoration: InputDecoration(
                    labelText: 'اختر الذكر',
                    filled: true,
                    fillColor: colors.subtleBg,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                  items: List.generate(
                    kTasbihPhrases.length,
                    (i) => DropdownMenuItem(
                      value: i,
                      child: Text(kTasbihPhrases[i]),
                    ),
                  ),
                  onChanged: (v) {
                    if (v != null) settings.setTasbihPhrase(v);
                  },
                ),
                const SizedBox(height: 24),
                Text(
                  phrase,
                  textAlign: TextAlign.center,
                  style: quranTextStyle(26, colors.accent),
                ),
                const SizedBox(height: 24),
                GestureDetector(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    settings.incrementTasbih();
                  },
                  child: Container(
                    width: 190,
                    height: 190,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colors.accent,
                      boxShadow: [
                        BoxShadow(
                          color: colors.accent.withAlpha(70),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    alignment: Alignment.center,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          toArabicDigits(settings.tasbihCount),
                          style: const TextStyle(
                            fontSize: 48,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Text(
                          'اضغط للتسبيح',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        Text('المجموع الكلي',
                            style: TextStyle(fontSize: 12, color: colors.textSecondary)),
                        Text(
                          toArabicDigits(settings.tasbihTotal),
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: colors.gold,
                          ),
                        ),
                      ],
                    ),
                    OutlinedButton.icon(
                      onPressed: settings.resetTasbihSession,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: const Text('تصفير الجلسة'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
