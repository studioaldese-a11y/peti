import 'forum_models.dart';
import '../../calendar/domain/calendar_data.dart';

/// Kanal yapılandırması — Tek kaynak.
/// Yeni bir kanal eklemek için bu listeye ekleme yapın ve uygulamayı yeniden başlatın.
final List<ForumChannel> defaultForumChannels = [
  ForumChannel(
    id: 'bilgi_kosesi',
    name: 'Bilgi Köşesi',
    description: 'Admin paylaşımlı makale ve bilgilendirme yazıları.',
    iconCodePoint: 0xe865, // Icons.menu_book
  ),
  ForumChannel(
    id: 'weekly_active',
    name: 'Haftanın Etkinliği',
    description: 'Bu haftanın özel etkinlik etiketidir.',
    iconCodePoint: 0xe935, // Icons.calendar_today
  ),
  ForumChannel(
    id: 'weekly_archive',
    name: 'Özel Haftalar',
    description: 'Geçmiş haftalara ait gönderilerin arşivi.',
    iconCodePoint: 0xe149, // Icons.archive
  ),
  ForumChannel(
    id: 'health',
    name: 'Sağlık',
    description: 'Veteriner tavsiyeleri ve sağlık soruları.',
    iconCodePoint: 0xe0d1, // Icons.local_hospital
  ),
  ForumChannel(
    id: 'games',
    name: 'Oyun',
    description: 'Evcil hayvan oyunları ve eğlence.',
    iconCodePoint: 0xe30f, // Icons.sports_esports
  ),
  ForumChannel(
    id: 'nutrition',
    name: 'Beslenme',
    description: 'Diyet, tarifler ve beslenme rehberleri.',
    iconCodePoint: 0xe56c, // Icons.restaurant
  ),
  ForumChannel(
    id: 'care',
    name: 'Bakım',
    description: 'Tımar, temizlik ve günlük bakım ipuçları.',
    iconCodePoint: 0xe87f, // Icons.favorite
  ),
];

/// Etiket tanımları — channelId → görünen isim eşlemesi
class TagConfig {
  static const Map<String, String> _staticTags = {
    'bilgi_kosesi': 'Bilgi Köşesi',
    'weekly_active': 'Haftanın Etkinliği', // placeholder, overridden at runtime
    'weekly_archive': 'Özel Haftalar',
    'health': 'Sağlık',
    'games': 'Oyun',
    'nutrition': 'Beslenme',
    'care': 'Bakım',
  };

  /// Returns the full tag map with the dynamic weekly_active name.
  static Map<String, String> get tags {
    final currentWeek = CalendarDataProvider.getCurrentWeek();
    return {
      ..._staticTags,
      if (currentWeek != null)
        'weekly_active': currentWeek.name,
    };
  }

  static const Map<String, int> tagIcons = {
    'bilgi_kosesi': 0xe865, // Icons.menu_book
    'weekly_active': 0xe935, // Icons.calendar_today
    'weekly_archive': 0xe149, // Icons.archive
    'health': 0xe0d1,
    'games': 0xe30f,
    'nutrition': 0xe56c,
    'care': 0xe87f,
  };

  /// Sadece adminler paylaşım yapabileceği etiketler
  static const Set<String> adminOnlyTags = {'bilgi_kosesi'};

  /// Kullanıcıların gönderi paylaşamayacağı (salt okunur) etiketler
  static const Set<String> readOnlyTags = {'weekly_archive'};

  static String getTagName(String channelId) => tags[channelId] ?? channelId;

  static bool isAdminOnly(String tagId) => adminOnlyTags.contains(tagId);

  static bool isReadOnly(String tagId) => readOnlyTags.contains(tagId);
}
