/// Calendar data models and hardcoded special days/weeks for Peti app.

class SpecialDay {
  final DateTime date;
  final String name;
  final String emoji;

  const SpecialDay({
    required this.date,
    required this.name,
    required this.emoji,
  });
}

class SpecialWeek {
  final String id; // slug: 'mutlu_kuyruklar_haftasi'
  final DateTime startDate; // Monday
  final String name;
  final String emoji;

  const SpecialWeek({
    required this.id,
    required this.startDate,
    required this.name,
    required this.emoji,
  });

  DateTime get endDate => startDate.add(const Duration(days: 6)); // Sunday

  /// Generates a Firestore-safe slug from the week name.
  static String slugify(String name) {
    const trMap = {
      'ı': 'i', 'İ': 'I', 'ğ': 'g', 'Ğ': 'G',
      'ç': 'c', 'Ç': 'C', 'ü': 'u', 'Ü': 'U',
      'ö': 'o', 'Ö': 'O', 'ş': 's', 'Ş': 'S',
    };
    final buffer = StringBuffer();
    for (final c in name.split('')) {
      buffer.write(trMap[c] ?? c);
    }
    return buffer.toString()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
  }
}

class CalendarDataProvider {
  CalendarDataProvider._();

  // ─── Special Days ────────────────────────────────────────────────
  static final List<SpecialDay> specialDays = [
    SpecialDay(date: DateTime(2026, 2, 27), name: 'Dünya Kutup Ayıları Günü', emoji: '🐻‍❄️'),
    SpecialDay(date: DateTime(2026, 4, 4), name: 'Dünya Sokak Hayvanları Günü', emoji: '🐾'),
    SpecialDay(date: DateTime(2026, 5, 20), name: 'Dünya Arı Günü', emoji: '🐝'),
    SpecialDay(date: DateTime(2026, 5, 23), name: 'Dünya Kaplumbağalar Günü', emoji: '🐢'),
    SpecialDay(date: DateTime(2026, 7, 23), name: 'Dünya Balinalar ve Yunuslar Günü', emoji: '🐬'),
    SpecialDay(date: DateTime(2026, 8, 8), name: 'Dünya Kediler Günü', emoji: '🐱'),
    SpecialDay(date: DateTime(2026, 8, 12), name: 'Dünya Filler Günü', emoji: '🐘'),
    SpecialDay(date: DateTime(2026, 8, 26), name: 'Dünya Köpekler Günü', emoji: '🐶'),
    SpecialDay(date: DateTime(2026, 10, 4), name: 'Dünya Hayvanları Koruma Günü', emoji: '🐾'),
    SpecialDay(date: DateTime(2026, 12, 14), name: 'Dünya Maymunlar Günü', emoji: '🐒'),
    // 2027 repeats
    SpecialDay(date: DateTime(2027, 2, 27), name: 'Dünya Kutup Ayıları Günü', emoji: '🐻‍❄️'),
    SpecialDay(date: DateTime(2027, 4, 4), name: 'Dünya Sokak Hayvanları Günü', emoji: '🐾'),
    SpecialDay(date: DateTime(2027, 5, 20), name: 'Dünya Arı Günü', emoji: '🐝'),
    SpecialDay(date: DateTime(2027, 5, 23), name: 'Dünya Kaplumbağalar Günü', emoji: '🐢'),
    SpecialDay(date: DateTime(2027, 7, 23), name: 'Dünya Balinalar ve Yunuslar Günü', emoji: '🐬'),
    SpecialDay(date: DateTime(2027, 8, 8), name: 'Dünya Kediler Günü', emoji: '🐱'),
    SpecialDay(date: DateTime(2027, 8, 12), name: 'Dünya Filler Günü', emoji: '🐘'),
    SpecialDay(date: DateTime(2027, 8, 26), name: 'Dünya Köpekler Günü', emoji: '🐶'),
    SpecialDay(date: DateTime(2027, 10, 4), name: 'Dünya Hayvanları Koruma Günü', emoji: '🐾'),
    SpecialDay(date: DateTime(2027, 12, 14), name: 'Dünya Maymunlar Günü', emoji: '🐒'),
  ];

  // ─── Special Weeks (starting from Monday 23.02.2026, sequential) ─
  static final List<SpecialWeek> specialWeeks = _generateSpecialWeeks();

  static List<SpecialWeek> _generateSpecialWeeks() {
    final weekNames = <Map<String, String>>[
      {'name': 'Mutlu Kuyruklar Haftası', 'emoji': '🐶'},
      {'name': 'Miyav Enerjisi Haftası', 'emoji': '🐱'},
      {'name': 'Sağlıklı Mama Haftası', 'emoji': '🦴'},
      {'name': 'Sokak Dostları Farkındalık Haftası', 'emoji': '🐾'},
      {'name': 'Evcil Hayvan Spor Haftası', 'emoji': '🏃‍♂️'},
      {'name': 'Bakım & Temizlik Haftası', 'emoji': '🛁'},
      {'name': 'En Tatlı Poz Haftası', 'emoji': '📸'},
      {'name': 'Sahiplenme Bilinçlendirme Haftası', 'emoji': '🐕'},
      {'name': 'Oyun ve Oyuncak Haftası', 'emoji': '🎾'},
      {'name': 'Veteriner Teşekkür Haftası', 'emoji': '💚'},
      {'name': 'Eğitim & Komut Haftası', 'emoji': '🐕‍🦺'},
      {'name': 'Uykucu Patiler Haftası', 'emoji': '🐈'},
      {'name': 'Doğa Yürüyüşü Haftası', 'emoji': '🌿'},
      {'name': 'Egzotik Dostlar Haftası', 'emoji': '🦜'},
      {'name': 'Küçük Dostlar (Tavşan-Hamster) Haftası', 'emoji': '🐇'},
      {'name': 'Engelli Hayvanlar Farkındalık Haftası', 'emoji': '🦮'},
      {'name': 'Sahip-Patili Bağ Haftası', 'emoji': '🧡'},
      {'name': 'Ev Konforu Haftası', 'emoji': '🏠'},
      {'name': 'Doğal Beslenme Haftası', 'emoji': '🥕'},
      {'name': 'Pati İzi Sanat Haftası', 'emoji': '🐾'},
      {'name': 'Büyük Irklar Haftası', 'emoji': '🐶'},
      {'name': 'Küçük Irklar Haftası', 'emoji': '🐕'},
      {'name': 'Kedi Karakterleri Haftası', 'emoji': '🐱'},
      {'name': 'Stil & Aksesuar Haftası', 'emoji': '🎀'},
      {'name': 'Sessiz Dostlar (Balık, Kaplumbağa) Haftası', 'emoji': '🐾'},
      {'name': 'Aşı & Sağlık Bilinci Haftası', 'emoji': '🛡️'},
      {'name': 'Yaz Serinliği Haftası', 'emoji': '🌞'},
      {'name': 'Yağmurlu Gün Eğlencesi Haftası', 'emoji': '🌧️'},
      {'name': 'Kahraman Köpekler Haftası', 'emoji': '🐕‍🦺'},
      {'name': 'Gizemli Siyah Kediler Haftası', 'emoji': '🐈‍⬛'},
      {'name': 'Barınak Destek Haftası', 'emoji': '🐾'},
      {'name': 'En Komik Video Haftası', 'emoji': '🎥'},
      {'name': 'Zeka Oyunları Haftası', 'emoji': '🧠'},
      {'name': 'İlk Günüm (Sahiplenme Hikayeleri) Haftası', 'emoji': '🐶'},
      {'name': 'Pati & Çocuk Dostluğu Haftası', 'emoji': '🐾'},
      {'name': 'Sokaktan Eve Dönüş Haftası', 'emoji': '🌍'},
      {'name': 'Ödül Maması Haftası', 'emoji': '🦴'},
      {'name': 'Koruyucu Aile Haftası', 'emoji': '🐕‍🦺'},
      {'name': 'Yaşlı Dostlar Haftası', 'emoji': '💙'},
      {'name': 'Minik Yavrular Haftası', 'emoji': '🐣'},
      {'name': 'Patili Seyahat Haftası', 'emoji': '🐾'},
      {'name': 'Pety Yıldızları Haftası', 'emoji': '🏆'},
      {'name': 'En Sadık Bakış Haftası', 'emoji': '🐶'},
      {'name': 'En Tembel An Haftası', 'emoji': '🐱'},
      {'name': 'Enerji Patlaması Haftası', 'emoji': '🐕'},
      {'name': 'Pati Modası Haftası', 'emoji': '🐾'},
      {'name': 'İlham Veren Hikayeler Haftası', 'emoji': '🌟'},
      {'name': 'Sokak Besleme Haftası', 'emoji': '🧡'},
      {'name': 'Patili Yeni Yıl Hazırlık Haftası', 'emoji': '🎄'},
      {'name': 'Kış Koruma Haftası', 'emoji': '❄️'},
      {'name': 'Sürpriz Mama Bağış Haftası', 'emoji': '🎁'},
      {'name': 'Yılın En Tatlı Patisi Haftası', 'emoji': '🏅'},
      {'name': 'Patili Selfie Haftası', 'emoji': '🐾'},
      {'name': 'En Komik Ses Haftası', 'emoji': '🐶'},
      {'name': 'Yavaş Çekim Anları Haftası', 'emoji': '🐱'},
      {'name': 'Mama Tadım Haftası', 'emoji': '🦴'},
      {'name': 'Evcil Dost Portre Haftası', 'emoji': '🎨'},
      {'name': 'Sabah Rutinleri Haftası', 'emoji': '🐕'},
      {'name': 'Gece Maceraları Haftası', 'emoji': '🌙'},
      {'name': 'Pati İzini Göster Haftası', 'emoji': '🐾'},
      {'name': '10 Saniyelik Mutluluk Haftası', 'emoji': '🎥'},
      {'name': 'Sahibini Taklit Et Haftası', 'emoji': '🐶'},
      {'name': 'Gizli Kamera Anı Haftası', 'emoji': '🐱'},
      {'name': 'En İyi Komut Videosu Haftası', 'emoji': '🦮'},
      {'name': 'Minik Kahramanlar Haftası', 'emoji': '🐾'},
      {'name': 'Evde Yaramazlık Haftası', 'emoji': '🐕'},
      {'name': 'En Rahat Köşe Haftası', 'emoji': '🛋️'},
      {'name': 'Ödül Avı Haftası', 'emoji': '🦴'},
      {'name': 'Parkta Bir Gün Haftası', 'emoji': '🌳'},
      {'name': 'İlk Tanışma Hikayesi Haftası', 'emoji': '🐶'},
      {'name': 'Tırmalama Sanatı Haftası', 'emoji': '🐱'},
      {'name': 'Sahip & Dost Kombin Haftası', 'emoji': '🐾'},
      {'name': 'Pati High-Five Haftası', 'emoji': '🐕'},
      {'name': 'Miyav Challenge Haftası', 'emoji': '🐱'},
      {'name': 'Uyku Pozisyonu Haftası', 'emoji': '🐾'},
      {'name': 'Mama Öncesi Heyecan Haftası', 'emoji': '🐶'},
      {'name': 'Kostüm Eğlencesi Haftası', 'emoji': '🎭'},
      {'name': 'Evcil Dost Dans Haftası', 'emoji': '🐾'},
      {'name': 'Saklambaç Haftası', 'emoji': '🐕'},
      {'name': 'En Masum Bakış Haftası', 'emoji': '🐱'},
      {'name': 'Oyuncak Bağımlıları Haftası', 'emoji': '🐾'},
      {'name': 'En Hızlı Yiyen Haftası', 'emoji': '🦴'},
      {'name': 'Patili Fitness Haftası', 'emoji': '🐕'},
      {'name': 'Balkon Gözlemcileri Haftası', 'emoji': '🐱'},
      {'name': 'Sahibini Kıskanma Haftası', 'emoji': '🐾'},
      {'name': 'Arabada Yolculuk Haftası', 'emoji': '🐶'},
      {'name': 'Su Sevenler Haftası', 'emoji': '🌊'},
      {'name': 'İlk Banyo Anısı Haftası', 'emoji': '🐾'},
      {'name': 'Koruma İçgüdüsü Haftası', 'emoji': '🐕'},
      {'name': 'Kutunun İçinde Haftası', 'emoji': '🐱'},
      {'name': 'En Tatlı Uyanma Anı Haftası', 'emoji': '🐾'},
      {'name': 'En Sevilen Oyuncak Haftası', 'emoji': '🦴'},
      {'name': 'Sahiplenilmeden Önce/Sonra Haftası', 'emoji': '🐶'},
      {'name': 'Gizli Ninja Haftası', 'emoji': '🐱'},
      {'name': 'Pati Sanat Eseri Haftası', 'emoji': '🐾'},
      {'name': 'En Komik Koşu Haftası', 'emoji': '🐕'},
      {'name': 'Cam Kenarı Hayalleri Haftası', 'emoji': '🐱'},
      {'name': 'En Tatlı Tepki Haftası', 'emoji': '🐾'},
      {'name': 'En Sadık Bekleyiş Haftası', 'emoji': '🐶'},
      {'name': 'En İlginç Alışkanlık Haftası', 'emoji': '🐱'},
      {'name': 'Mini Vlog Haftası', 'emoji': '🐾'},
      {'name': 'Mama Paylaşım Haftası', 'emoji': '🦴'},
      {'name': 'Sahibiyle Spor Haftası', 'emoji': '🐕'},
      {'name': 'Pety Viral Haftası', 'emoji': '🏆'},
    ];

    final startMonday = DateTime(2026, 2, 23); // Monday 23.02.2026
    final weeks = <SpecialWeek>[];

    for (int i = 0; i < weekNames.length; i++) {
      final name = weekNames[i]['name']!;
      weeks.add(SpecialWeek(
        id: SpecialWeek.slugify(name),
        startDate: startMonday.add(Duration(days: i * 7)),
        name: name,
        emoji: weekNames[i]['emoji']!,
      ));
    }

    return weeks;
  }

  // ─── Helpers ─────────────────────────────────────────────────────

  /// Returns the SpecialDay for a given date, or null.
  static SpecialDay? getSpecialDay(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    for (final day in specialDays) {
      if (day.date.year == normalized.year &&
          day.date.month == normalized.month &&
          day.date.day == normalized.day) {
        return day;
      }
    }
    return null;
  }

  /// Returns the SpecialWeek that contains the given date, or null.
  static SpecialWeek? getSpecialWeek(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    for (final week in specialWeeks) {
      if (!normalized.isBefore(week.startDate) &&
          !normalized.isAfter(week.endDate)) {
        return week;
      }
    }
    return null;
  }

  static bool isSpecialDay(DateTime date) => getSpecialDay(date) != null;
  static bool isSpecialWeek(DateTime date) => getSpecialWeek(date) != null;

  /// Returns the current week based on today's date.
  static SpecialWeek? getCurrentWeek() => getSpecialWeek(DateTime.now());

  /// Returns next week (7 days from now).
  static SpecialWeek? getNextWeek() =>
      getSpecialWeek(DateTime.now().add(const Duration(days: 7)));
}
