import 'package:adhan/adhan.dart';
import 'package:geolocator/geolocator.dart';

class PrayerDataResult {
  final PrayerTimes prayerTimes;
  final double qiblaDirection;
  final double latitude;
  final double longitude;
  final String locationLabel;

  const PrayerDataResult({
    required this.prayerTimes,
    required this.qiblaDirection,
    required this.latitude,
    required this.longitude,
    required this.locationLabel,
  });
}

class PrayerService {
  // Default fallback coordinates (Baghdad, Iraq) when GPS permission is declined
  static const double _defaultLat = 33.3152;
  static const double _defaultLng = 44.3661;

  static const Map<String, String> methodLabels = {
    'umm_al_qura': 'أم القرى (مكة المكرمة)',
    'muslim_world_league': 'رابطة العالم الإسلامي',
    'egyptian': 'الهيئة المصرية العامة للمساحة',
    'karachi': 'جامعة العلوم الإسلامية بكراتشي',
  };

  static CalculationParameters _paramsFor(String key) {
    switch (key) {
      case 'muslim_world_league':
        return CalculationMethod.muslim_world_league.getParameters();
      case 'egyptian':
        return CalculationMethod.egyptian.getParameters();
      case 'karachi':
        return CalculationMethod.karachi.getParameters();
      case 'umm_al_qura':
      default:
        return CalculationMethod.umm_al_qura.getParameters();
    }
  }

  static Future<PrayerDataResult> computePrayerTimes(String methodKey) async {
    double lat = _defaultLat;
    double lng = _defaultLng;
    String label = 'بغداد (موقع افتراضي — فعّل GPS لموقعك الدقيق)';

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (serviceEnabled) {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.whileInUse ||
            permission == LocationPermission.always) {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 8),
            ),
          );
          lat = pos.latitude;
          lng = pos.longitude;
          label = 'موقعك الحالي (${lat.toStringAsFixed(2)}, ${lng.toStringAsFixed(2)})';
        }
      }
    } catch (_) {
      // Fallback safely to default coordinates
    }

    final coords = Coordinates(lat, lng);
    final params = _paramsFor(methodKey);
    params.madhab = Madhab.shafi;

    final prayerTimes = PrayerTimes.today(coords, params);
    final qibla = Qibla(coords).direction;

    return PrayerDataResult(
      prayerTimes: prayerTimes,
      qiblaDirection: qibla,
      latitude: lat,
      longitude: lng,
      locationLabel: label,
    );
  }
}
