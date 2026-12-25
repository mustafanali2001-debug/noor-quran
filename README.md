# تطبيق نور — المصحف الشريف (Flutter — Android & iOS)

تطبيق قرآن كريم حلال وخالٍ تماماً من الإعلانات، مبني بـ **Flutter** ليعمل بأداء أصلي على **Android** و**iOS**.

## المزايا المضمّنة
- **المصحف الشريف بالرسم العثماني + التفسير الميسّر:** يُجلب من مصدر موثوق (`api.alquran.cloud`) ويُحفظ تلقائياً في قاعدة بيانات **SQLite** المحلية ليعمل **بدون إنترنت (Offline)** بعد أول فتح أو تحميل لكل سورة.
- **نمطا قراءة + 3 سمات مريحة للعين:** عرض الآيات التفاعلي أو عرض المصحف المتصل، مع وضع المصحف الدافئ، النهاري، والليلي، والتحكم بحجم الخط.
- **مشغّل تلاوة صوتي متكامل:** تلاوة آية بآية لأربعة قراء معتمدين عبر `cdn.islamic.network` (العفاسي، الحصري، المنشاوي، عبد الباسط) مع **التكرار للحفظ** (3×، 5×، مستمر).
- **أذكار الصباح والمساء وسبحة إلكترونية:** أذكار مأثورة مع عدّاد تفاعلي لكل ذكر، وسبحة إلكترونية مع اهتزاز خفيف وحفظ للعدّاد اليومي والإجمالي.
- **مواقيت الصلاة واتجاه القبلة (أوفلاين 100%):** حساب فلكي دقيق عبر مكتبة `adhan` (مع دعم أم القرى، رابطة العالم الإسلامي، والهيئة المصرية) + بوصلة قبلة حية عبر مستشعر الجهاز.
- **المرجعيات، البحث الشامل، ومتتبع الورد اليومي.**

## خطوات التشغيل السريع على جهازك
1. تأكد من تثبيت Flutter SDK (`flutter doctor`).
2. فك ضغط المجلد وافتحه في الطرفية (Terminal)، ثم نفّذ:
   ```bash
   flutter create --org iq.noor --project-name noor_quran_app .
   flutter pub get
   ```
3. أضف صلاحيات الموقع للقبلة ومواقيت الصلاة:
   - **في Android** (`android/app/src/main/AndroidManifest.xml` قبل وسم `<application>`):
     ```xml
     <uses-permission android:name="android.permission.INTERNET"/>
     <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION"/>
     <uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION"/>
     ```
   - **في iOS** (`ios/Runner/Info.plist`):
     ```xml
     <key>NSLocationWhenInUseUsageDescription</key>
     <string>نحتاج موقعك لحساب مواقيت الصلاة واتجاه القبلة بدقة.</string>
     ```
4. شغّل التطبيق أو ابنِ ملف APK:
   ```bash
   flutter run
   # أو لبناء ملف Android APK جاهز للتثبيت:
   flutter build apk --release
   ```

## البناء التلقائي عبر GitHub Actions
يحتوي المشروع على ملف `.github/workflows/build_apk.yml`؛ يكفي رفع المجلد إلى مستودع GitHub وسيقوم تلقائياً ببناء ملف `app-release.apk` وإتاحته للتحميل من تبويب **Actions**.
