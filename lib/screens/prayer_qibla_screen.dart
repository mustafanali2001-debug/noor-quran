import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:intl/intl.dart';
import '../services/prayer_service.dart';
import '../services/settings_service.dart';
import '../theme/app_theme.dart';

class PrayerQiblaScreen extends StatefulWidget {
  const PrayerQiblaScreen({super.key});

  @override
  State<PrayerQiblaScreen> createState() => _PrayerQiblaScreenState();
}

class _PrayerQiblaScreenState extends State<PrayerQiblaScreen> {
  PrayerDataResult? _data;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPrayerTimes();
  }

  Future<void> _loadPrayerTimes() async {
    setState(() => _loading = true);
    final res = await PrayerService.computePrayerTimes(
      SettingsService.instance.calcMethod,
    );
    if (!mounted) return;
    setState(() {
      _data = res;
      _loading = false;
    });
  }

  String _formatTime(DateTime dt) {
    final formatted = DateFormat('hh:mm a').format(dt);
    return toArabicDigits(
      formatted.replaceAll('AM', 'ص').replaceAll('PM', 'م'),
    );
  }

  String _prayerName(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return 'الفجر';
      case Prayer.sunrise:
        return 'الشروق';
      case Prayer.dhuhr:
        return 'الظهر';
      case Prayer.asr:
        return 'العصر';
      case Prayer.maghrib:
        return 'المغرب';
      case Prayer.isha:
        return 'العشاء';
      case Prayer.none:
        return 'الفجر';
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;
    return AnimatedBuilder(
      animation: settings,
      builder: (context, _) {
        final colors = AppThemeColors.of(settings.themeMode);

        if (_loading || _data == null) {
          return const Center(child: CircularProgressIndicator());
        }

        final pt = _data!.prayerTimes;
        final next = pt.nextPrayer();
        final nextTime = pt.timeForPrayer(next);
        final rows = [
          (Prayer.fajr, 'الفجر', pt.fajr),
          (Prayer.sunrise, 'الشروق', pt.sunrise),
          (Prayer.dhuhr, 'الظهر', pt.dhuhr),
          (Prayer.asr, 'العصر', pt.asr),
          (Prayer.maghrib, 'المغرب', pt.maghrib),
          (Prayer.isha, 'العشاء', pt.isha),
        ];

        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            // Next prayer card
            Card(
              color: colors.accent,
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'الصلاة القادمة',
                          style: TextStyle(color: Colors.white70, fontSize: 13),
                        ),
                        IconButton(
                          icon: const Icon(Icons.my_location_rounded, color: Colors.white),
                          tooltip: 'تحديث الموقع',
                          onPressed: _loadPrayerTimes,
                        ),
                      ],
                    ),
                    Text(
                      _prayerName(next),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (nextTime != null)
                      Text(
                        _formatTime(nextTime),
                        style: const TextStyle(color: Colors.white, fontSize: 18),
                      ),
                    const SizedBox(height: 8),
                    Text(
                      _data!.locationLabel,
                      style: const TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Calculation Method Selector
            Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: DropdownButtonFormField<String>(
                  value: settings.calcMethod,
                  decoration: const InputDecoration(
                    labelText: 'طريقة حساب المواقيت (أوفلاين)',
                    border: InputBorder.none,
                  ),
                  items: PrayerService.methodLabels.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (v) async {
                    if (v != null) {
                      await settings.setCalcMethod(v);
                      await _loadPrayerTimes();
                    }
                  },
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Prayer Times List
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: rows.map((r) {
                    final isNext = r.$1 == next;
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 3),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                      decoration: BoxDecoration(
                        color: isNext ? colors.accentSoft : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            r.$2,
                            style: TextStyle(
                              fontWeight: isNext ? FontWeight.bold : FontWeight.w500,
                              color: isNext ? colors.accent : colors.textPrimary,
                              fontSize: 15,
                            ),
                          ),
                          Text(
                            _formatTime(r.$3),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: isNext ? colors.accent : colors.textPrimary,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Live Qibla Compass
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'اتجاه القبلة',
                          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: colors.goldSoft,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            '${toArabicDigits(_data!.qiblaDirection.round())}° من الشمال',
                            style: TextStyle(
                              color: colors.gold,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    StreamBuilder<CompassEvent>(
                      stream: FlutterCompass.events,
                      builder: (context, snapshot) {
                        final heading = snapshot.data?.heading;
                        final angle = heading != null
                            ? ((_data!.qiblaDirection - heading) * math.pi / 180)
                            : (_data!.qiblaDirection * math.pi / 180);

                        return Column(
                          children: [
                            Container(
                              width: 170,
                              height: 170,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: colors.subtleBg,
                                border: Border.all(color: colors.gold, width: 2),
                              ),
                              alignment: Alignment.center,
                              child: Transform.rotate(
                                angle: angle,
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.navigation_rounded,
                                      size: 56,
                                      color: colors.accent,
                                    ),
                                    Text(
                                      'الكعبة',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: colors.gold,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              heading != null
                                  ? 'وجّه السهم للأعلى نحو اتجاه القبلة'
                                  : 'زاوية القبلة محسوبة بدقة (مستشعر البوصلة غير متوفر على هذا الجهاز)',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 12, color: colors.textSecondary),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
