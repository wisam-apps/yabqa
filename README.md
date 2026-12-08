# يبقى | Yabqa

تطبيق أندرويد مجاني ومفتوح المصدر، صدقة جارية.
قرآن، وأذكار، وأحاديث، ومواقيت الصلاة، وقبلة، و50 تحدياً. يعمل بدون إنترنت، وبلا إعلانات، وبلا تسجيل حساب، وبياناتك تبقى في جوالك.

صمّمه وطوّره وسام.
للتواصل: [إنستغرام](https://www.instagram.com/wisam_app7/) · [فيسبوك](https://www.facebook.com/wisam.app7)

## المميزات
- المصحف كاملاً برواية حفص وبرواية الدوري، والاستماع لقرّاء من السودان مع تحميل السور
- أذكار وأدعية حصن المسلم، وعدّاد للأذكار، ومسبحة
- صحيح البخاري وصحيح مسلم مع بحث يعمل بدون إنترنت
- مواقيت الصلاة تُحسب على الجوال، مع إشعار الأذان ومنبّه للصلاة
- اتجاه القبلة
- 50 تحدياً، لكل واحد آية أو حديث، وشهادة عند الإتمام
- «كيف حالك؟»، و«ختمتي»، و«تقرير أسبوعك»، و«آية اليوم»

## البناء
```
cd app
flutter pub get
flutter build apk --release --split-per-abi
```
البيانات تُجهَّز بالسكربتات في `tools/`، وقصة المشروع خطوة بخطوة في `توثيق/رحلة-يبقى.md`.

## English
Yabqa is a free, open-source Android app made as ongoing charity (sadaqah jariyah): Quran, azkar, hadith, prayer times, qibla and 50 challenges. It works offline, has no ads and no accounts, and keeps all data on the phone. Built with Flutter.

## License
The code is under the MIT license (see `LICENSE`). The texts, recordings, fonts and images keep their own terms. See the list in `LICENSE`.
