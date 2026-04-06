import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../../../shared/theme/app_text_styles.dart';
import '../domain/calendar_data.dart';
import 'week_detail_sheet.dart';
import 'special_day_sheet.dart';

// Primary orange color matching the reference design
const Color _primaryOrange = Color(0xFFF48C25);

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  bool _localeReady = false;
  int _selectedTabIndex = 0; // 0 = Bu Hafta, 1 = Sonraki Hafta
  DateTime _focusedMonth = DateTime.now();
  DateTime? _selectedDay;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('tr_TR').then((_) {
      if (mounted) setState(() => _localeReady = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (!_localeReady) {
      return Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF8F7F5),
      body: SafeArea(
        child: Column(
          children: [
            // ─── Header ──────────────────────────────────────
            _buildHeader(theme),
            // ─── Scrollable content ──────────────────────────
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    // ─── Tabs ────────────────────────────────
                    _buildTabs(theme),
                    // ─── Highlight Card ──────────────────────
                    _buildHighlightCard(theme),
                    // ─── Month Title & Navigation ────────────
                    _buildMonthHeader(theme),
                    // ─── Calendar Grid ───────────────────────
                    _buildCalendarGrid(theme),
                    // ─── Legend ──────────────────────────────
                    _buildLegend(theme),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════
  Widget _buildHeader(ThemeData theme) {
    return Container(
      decoration: BoxDecoration(
        color: (const Color(0xFFF8F7F5))
            .withOpacity(0.8),
        border: Border(
          bottom: BorderSide(
            color: _primaryOrange.withOpacity(0.1),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            GestureDetector(
              onTap: () => context.pop(),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(
                  Icons.arrow_back,
                  size: 24,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            Expanded(
              child: Text(
                'Pati Takvimi',
                textAlign: TextAlign.center,
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.bold,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            // Spacer to balance the back button
            const SizedBox(width: 40),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // TABS
  // ═══════════════════════════════════════════════════════════
  Widget _buildTabs(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: const Color(0xFFE2E8F0),
            ),
          ),
        ),
        child: Row(
          children: [
            _buildTab('Bu Hafta', 0, theme),
            _buildTab('Sonraki Hafta', 1, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildTab(String label, int index, ThemeData theme) {
    final isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTabIndex = index),
        child: Container(
          padding: const EdgeInsets.only(top: 16, bottom: 12),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: isSelected ? _primaryOrange : Colors.transparent,
                width: 2,
              ),
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: AppTextStyles.bodyMedium.copyWith(
                fontWeight: FontWeight.bold,
                color: isSelected
                    ? theme.colorScheme.onSurface
                    : theme.colorScheme.onSurface.withOpacity(0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HIGHLIGHT CARD
  // ═══════════════════════════════════════════════════════════
  Widget _buildHighlightCard(ThemeData theme) {
    final week = _selectedTabIndex == 0
        ? CalendarDataProvider.getCurrentWeek()
        : CalendarDataProvider.getNextWeek();

    if (week == null) return const SizedBox(height: 16);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _primaryOrange.withOpacity(0.2)),
          color: _primaryOrange.withOpacity(0.05),
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedTabIndex == 0
                            ? 'AKTİF ETKİNLİK'
                            : 'SIRADAKI ETKİNLİK',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: _primaryOrange,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        week.name,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _getWeekDescription(week),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.8),
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: _primaryOrange,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.restaurant,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  // Show week detail sheet
                  showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (ctx) => WeekDetailSheet(week: week),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryOrange,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  'Detayları Gör',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getWeekDescription(SpecialWeek week) {
    // Provide a contextual description for the week
    final descriptions = <String, String>{
      'Sağlıklı Mama Haftası':
          'Beslenme düzenini ve porsiyon kontrolünü takip etmeyi unutmayın.',
      'Mutlu Kuyruklar Haftası':
          'Evcil dostunuzla keyifli vakit geçirin ve mutluluğunuzu paylaşın.',
      'Miyav Enerjisi Haftası':
          'Kedilerin enerjisini ve oyun ihtiyaçlarını keşfedin.',
    };
    return descriptions[week.name] ??
        'Bu haftanın temasına katılın ve evcil dostunuzla güzel anılar biriktirin.';
  }

  // ═══════════════════════════════════════════════════════════
  // MONTH HEADER
  // ═══════════════════════════════════════════════════════════
  Widget _buildMonthHeader(ThemeData theme) {
    final months = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    final monthName = months[_focusedMonth.month];
    final year = _focusedMonth.year;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$monthName $year',
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          Row(
            children: [
              GestureDetector(
                onTap: () {
                  setState(() {
                    _focusedMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month - 1,
                    );
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.chevron_left,
                    size: 20,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: () {
                  setState(() {
                    _focusedMonth = DateTime(
                      _focusedMonth.year,
                      _focusedMonth.month + 1,
                    );
                  });
                },
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    Icons.chevron_right,
                    size: 20,
                    color: theme.colorScheme.onSurface.withOpacity(0.6),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // CALENDAR GRID
  // ═══════════════════════════════════════════════════════════
  Widget _buildCalendarGrid(ThemeData theme) {
    final dayLabels = ['PZT', 'SAL', 'ÇAR', 'PER', 'CUM', 'CMT', 'PAZ'];

    // Calculate the days to display
    final year = _focusedMonth.year;
    final month = _focusedMonth.month;
    final firstDayOfMonth = DateTime(year, month, 1);
    final lastDayOfMonth = DateTime(year, month + 1, 0);

    // Monday = 1, Sunday = 7; we want Monday as first column
    int startWeekday = firstDayOfMonth.weekday; // 1=Mon ... 7=Sun
    int leadingEmptyDays = startWeekday - 1;

    // Previous month days to show
    final prevMonthLastDay = DateTime(year, month, 0);
    final prevMonthDays = <int>[];
    for (int i = leadingEmptyDays - 1; i >= 0; i--) {
      prevMonthDays.add(prevMonthLastDay.day - i);
    }

    // Current month days
    final daysInMonth = lastDayOfMonth.day;

    // Total cells needed (fill to complete weeks)
    final totalCells = prevMonthDays.length + daysInMonth;
    final trailingDays = (7 - (totalCells % 7)) % 7;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          // Day labels row
          Row(
            children: dayLabels
                .map((label) => Expanded(
                      child: Center(
                        child: Text(
                          label,
                          style: AppTextStyles.labelSmall.copyWith(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.onSurface.withOpacity(0.4),
                          ),
                        ),
                      ),
                    ))
                .toList(),
          ),
          const SizedBox(height: 8),

          // Calendar cells
          _buildCalendarRows(
            theme,
            prevMonthDays,
            daysInMonth,
            trailingDays,
            year,
            month,
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarRows(
    ThemeData theme,
    List<int> prevMonthDays,
    int daysInMonth,
    int trailingDays,
    int year,
    int month,
  ) {
    final today = DateTime.now();
    final allCells = <Widget>[];

    // Previous month days (grayed out)
    for (final day in prevMonthDays) {
      allCells.add(_buildDayCell(
        day: day,
        isCurrentMonth: false,
        theme: theme,
        date: DateTime(year, month - 1, day),
      ));
    }

    // Current month days
    for (int d = 1; d <= daysInMonth; d++) {
      final date = DateTime(year, month, d);
      final isToday = date.year == today.year &&
          date.month == today.month &&
          date.day == today.day;
      final isSelected = _selectedDay != null &&
          date.year == _selectedDay!.year &&
          date.month == _selectedDay!.month &&
          date.day == _selectedDay!.day;

      allCells.add(_buildDayCell(
        day: d,
        isCurrentMonth: true,
        isToday: isToday,
        isSelected: isSelected,
        theme: theme,
        date: date,
      ));
    }

    // Trailing days (next month, grayed out)
    for (int d = 1; d <= trailingDays; d++) {
      allCells.add(_buildDayCell(
        day: d,
        isCurrentMonth: false,
        theme: theme,
        date: DateTime(year, month + 1, d),
      ));
    }

    // Build rows of 7
    final rows = <Widget>[];
    for (int i = 0; i < allCells.length; i += 7) {
      final end = (i + 7 > allCells.length) ? allCells.length : i + 7;
      final rowCells = allCells.sublist(i, end);
      // Pad if needed
      while (rowCells.length < 7) {
        rowCells.add(const Expanded(child: SizedBox(height: 56)));
      }
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(children: rowCells),
        ),
      );
    }

    return Column(children: rows);
  }

  Widget _buildDayCell({
    required int day,
    required bool isCurrentMonth,
    required ThemeData theme,
    required DateTime date,
    bool isToday = false,
    bool isSelected = false,
  }) {
    final specialWeek = CalendarDataProvider.getSpecialWeek(date);
    final specialDay = CalendarDataProvider.getSpecialDay(date);
    final hasSpecialWeek = specialWeek != null && isCurrentMonth;
    final hasSpecialDay = specialDay != null && isCurrentMonth;

    // Determine cell style
    Color? bgColor;
    Color textColor;
    BoxBorder? border;
    BorderRadius borderRadius = BorderRadius.circular(12);
    List<BoxShadow>? shadows;
    Widget? cornerIcon;

    if (!isCurrentMonth) {
      // Previous/next month days
      textColor = theme.colorScheme.onSurface.withOpacity(0.2);
    } else if (isToday || isSelected) {
      // Today / selected: solid orange background
      bgColor = _primaryOrange;
      textColor = Colors.white;
      shadows = [
        BoxShadow(
          color: _primaryOrange.withOpacity(0.2),
          blurRadius: 8,
          offset: const Offset(0, 2),
        ),
      ];
      if (hasSpecialDay) {
        cornerIcon = Positioned(
          top: 4,
          right: 4,
          child: Icon(
            Icons.vaccines,
            size: 10,
            color: Colors.white.withOpacity(0.9),
          ),
        );
      }
    } else if (hasSpecialWeek) {
      // Special week day: light orange bg + border
      bgColor = _primaryOrange.withOpacity(0.1);
      border = Border.all(color: _primaryOrange.withOpacity(0.3));
      textColor = theme.colorScheme.onSurface;
    } else {
      // Normal day
      textColor = theme.colorScheme.onSurface;
    }

    return Expanded(
      child: GestureDetector(
        onTap: isCurrentMonth
            ? () {
                setState(() => _selectedDay = date);
                _onDaySelected(date);
              }
            : null,
        child: Container(
          height: 56,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: borderRadius,
            border: border,
            boxShadow: shadows,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$day',
                    style: AppTextStyles.bodyMedium.copyWith(
                      color: textColor,
                      fontWeight: (isToday || isSelected || hasSpecialWeek)
                          ? FontWeight.w600
                          : FontWeight.w500,
                    ),
                  ),
                  // Orange dot for special week days (not today/selected)
                  if (hasSpecialWeek &&
                      !isToday &&
                      !isSelected)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Container(
                        width: 4,
                        height: 4,
                        decoration: const BoxDecoration(
                          color: _primaryOrange,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              if (cornerIcon != null) cornerIcon,
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // LEGEND
  // ═══════════════════════════════════════════════════════════
  Widget _buildLegend(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'LEJANT',
            style: AppTextStyles.labelSmall.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
              color: theme.colorScheme.onSurface.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              // Özel Hafta legend
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: _primaryOrange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: _primaryOrange.withOpacity(0.3),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Özel Hafta',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 24),
              // Özel Gün legend
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: _primaryOrange,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Özel Gün',
                    style: AppTextStyles.bodySmall.copyWith(
                      fontWeight: FontWeight.w500,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // DAY SELECTION
  // ═══════════════════════════════════════════════════════════
  void _onDaySelected(DateTime selectedDay) {
    final specialWeek = CalendarDataProvider.getSpecialWeek(selectedDay);
    final specialDay = CalendarDataProvider.getSpecialDay(selectedDay);

    if (specialWeek != null || specialDay != null) {
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        backgroundColor: Colors.transparent,
        builder: (ctx) {
          if (specialWeek != null && specialDay != null) {
            return _buildCombinedSheet(specialWeek, specialDay);
          } else if (specialWeek != null) {
            return WeekDetailSheet(week: specialWeek);
          } else {
            return SpecialDaySheet(day: specialDay!);
          }
        },
      );
    }
  }

  Widget _buildCombinedSheet(SpecialWeek week, SpecialDay day) {
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 12, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.black12,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),

          // Special Day Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _primaryOrange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _primaryOrange.withOpacity(0.2)),
            ),
            child: Row(
              children: [
                Text(day.emoji, style: const TextStyle(fontSize: 36)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '⭐ Özel Gün',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: _primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        day.name,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Special Week Section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _primaryOrange.withOpacity(0.05),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _primaryOrange.withOpacity(0.15)),
            ),
            child: Row(
              children: [
                Text(week.emoji, style: const TextStyle(fontSize: 36)),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '📅 Bu Haftanın Teması',
                        style: AppTextStyles.labelSmall.copyWith(
                          color: _primaryOrange,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        week.name,
                        style: AppTextStyles.titleSmall.copyWith(
                          fontWeight: FontWeight.bold,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _formatDateRange(week),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDateRange(SpecialWeek week) {
    final months = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    final s = week.startDate;
    final e = week.endDate;
    if (s.month == e.month) {
      return '${s.day}–${e.day} ${months[s.month]} ${s.year}';
    }
    return '${s.day} ${months[s.month]} – ${e.day} ${months[e.month]} ${s.year}';
  }
}
