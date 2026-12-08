import 'challenges.dart' show hijri;
import 'messages.dart' show g;

/// A day the app greets differently: Ramadan, the two Eids, Arafah, Ashura...
/// Dates are hijri (computed, shifted by the user's moon-sighting setting).
class Occasion {
  final String id, title, note;

  const Occasion(this.id, this.title, this.note);
}

Occasion? occasionOn(DateTime d) {
  final h = hijri(d);
  final m = h.hMonth, day = h.hDay;
  switch (m) {
    case 9:
      if (day >= 21) {
        return Occasion('last10', 'العشر الأواخر من رمضان', day.isOdd ? 'الليلة من الليالي الوتر، تحرَّ فيها ليلة القدر بالقيام والدعاء' : 'أيام العتق، أكثِر من الدعاء والقرآن والصدقة');
      }
      return Occasion('ramadan', 'رمضان مبارك', 'اليوم $day من رمضان. ورد القرآن والدعاء عند الإفطار 🌙');
    case 10:
      if (day == 1) return const Occasion('fitr', 'عيد الفطر المبارك', 'تقبّل الله منّا ومنكم، وكل عام وأنتم بخير 🎉');
      return Occasion('shawwal', 'شهر شوال', '${g('صمت', 'صمتِ')} الست من شوال؟ الشهر لسه فيه وقت');
    case 12:
      if (day <= 8) return const Occasion('dhul10', 'العشر من ذي الحجة', 'أفضل أيام السنة، أكثِر فيها من التكبير والتهليل والعمل الصالح');
      if (day == 9) return const Occasion('arafah', 'يوم عرفة', 'صيامه لغير الحاج، وأكثِر فيه من الدعاء');
      if (day == 10) return const Occasion('adha', 'عيد الأضحى المبارك', 'تقبّل الله منّا ومنكم، وكل عام وأنتم بخير 🐑');
      if (day <= 13) return const Occasion('tashreeq', 'أيام التشريق', 'أكثِر فيها من التكبير والذكر');
    case 1:
      if (day == 1) return Occasion('newyear', 'عام هجري جديد', 'بداية عام ${h.hYear} هـ، نسأل الله أن يجعله عام خير');
      if (day == 9) return const Occasion('tasua', 'يوم تاسوعاء', 'صُم اليوم مع عاشوراء غداً');
      if (day == 10) return const Occasion('ashura', 'يوم عاشوراء', 'صيام يوم عاشوراء');
  }
  if (day >= 13 && day <= 15) return const Occasion('white', 'الأيام البيض', 'صيام ١٣ و١٤ و١٥ من الشهر الهجري');
  return null;
}

/// The evening-before message for tomorrow's occasion, only for days worth a reminder.
String? eveNote(DateTime tomorrow) {
  final h = hijri(tomorrow);
  final m = h.hMonth, day = h.hDay;
  if (m == 9 && day == 1) return 'غداً أول رمضان إن شاء الله 🌙 ${g('نوِّ', 'انوي')} الصيام ولا ${g('تنسَ', 'تنسي')} السحور';
  if (m == 9 && day == 21) return 'الليلة تبدأ العشر الأواخر، أيام فيها ليلة القدر';
  if (m == 10 && day == 1) return 'غداً عيد الفطر إن شاء الله 🎉 لا ${g('تنسَ', 'تنسي')} زكاة الفطر قبل صلاة العيد';
  if (m == 12 && day == 1) return 'غداً تبدأ العشر من ذي الحجة، أفضل أيام السنة';
  if (m == 12 && day == 9) return 'غداً يوم عرفة، رأيك ${g('تصومه', 'تصوميه')}؟';
  if (m == 12 && day == 10) return 'غداً عيد الأضحى إن شاء الله، كل عام وأنتم بخير';
  if (m == 1 && day == 1) return 'غداً أول السنة الهجرية ${h.hYear} هـ';
  if (m == 1 && day == 9) return 'غداً تاسوعاء وبعده عاشوراء، رأيك ${g('تصومهما', 'تصوميهما')}؟';
  if (day == 13 && m != 9 && m != 12) return 'غداً أول الأيام البيض، صيام ١٣ و١٤ و١٥';
  return null;
}
