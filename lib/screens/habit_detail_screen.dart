import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/db_helper.dart';
import '../models/habit_model.dart';
import '../services/notification_service.dart';
import 'add_edit_habit_screen.dart';
import '../main.dart';

class HabitDetailScreen extends StatefulWidget {
  final HabitModel habit;
  const HabitDetailScreen({super.key, required this.habit});

  @override
  State<HabitDetailScreen> createState() => _HabitDetailScreenState();
}

class _HabitDetailScreenState extends State<HabitDetailScreen> {
  final DBHelper _dbHelper = DBHelper();

  late HabitModel _habit;
  int _streak = 0;
  int _weeklyDone = 0;
  int _lastWeekDone = 0;
  Map<String, bool> _completionMap = {};
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _habit = widget.habit;
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);

    final streak = await _dbHelper.getStreak(_habit.id!);
    final weekly = await _dbHelper.getCompletionsThisWeek(_habit.id!);
    final map = await _dbHelper.getCompletionMapForHabit(_habit.id!);
    final lastWeek = await _dbHelper.getCompletionsLastWeek(_habit.id!);

    if (!mounted) return;

    setState(() {
      _streak = streak;
      _weeklyDone = weekly;
      _lastWeekDone = lastWeek;
      _completionMap = map;
      _loading = false;
    });
  }

  Future<void> _editHabit() async {
    final updated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => AddEditHabitScreen(habit: _habit)),
    );

    if (updated == true && mounted) Navigator.pop(context, true);
  }

  Future<void> _deleteHabit() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus habit?'),
        content: Text(
          '"${_habit.name}" akan dihapus beserta seluruh riwayatnya. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _dbHelper.deleteHabit(_habit.id!);
      await NotificationService().cancelHabitReminder(_habit.id!);

      if (mounted) Navigator.pop(context, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_habit.name),
        actions: [
          IconButton(
            icon: const Icon(Icons.edit_rounded),
            onPressed: _editHabit,
          ).maestroId('btn_ubah', label: 'Ubah habit', button: true),
          IconButton(
            icon: const Icon(Icons.delete_outline_rounded, color: Colors.red),
            onPressed: _deleteHabit,
          ).maestroId('btn_hapus', label: 'Hapus habit', button: true),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  _buildStreakCard(),
                  const SizedBox(height: 24),
                  _buildWeeklyHeatmap(),
                  const SizedBox(height: 16),
                  _buildLastWeekSummary(),
                  const SizedBox(height: 24),
                  _buildMotivationBanner(),
                ],
              ),
            ),
    );
  }

  // ── Kartu streak utama ─────────────────────────────────────────
  Widget _buildStreakCard() {
    final targetPerWeek = _habit.targetPerWeek;
    final remaining = (targetPerWeek - _weeklyDone).clamp(0, targetPerWeek);
    final allDone = _weeklyDone >= targetPerWeek;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF728AED), Color(0xFF3039C5)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(_habit.icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$_weeklyDone dari $targetPerWeek Hari Selesai',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  allDone
                      ? 'Target minggu ini tercapai!'
                      : 'Tinggal $remaining hari lagi untuk minggu sempurna!',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(
                      Icons.local_fire_department_rounded,
                      color: Colors.orangeAccent,
                      size: 18,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '$_streak hari beruntun',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (allDone)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.star_rounded,
                color: Colors.orangeAccent,
                size: 24,
              ),
            ),
        ],
      ),
    );
  }

  // ── Weekly Streak Heatmap ──────────────────────────────────────
  Widget _buildWeeklyHeatmap() {
    final today = DateTime.now();

    final monday = DateTime(
      today.year,
      today.month,
      today.day,
    ).subtract(Duration(days: today.weekday - 1));

    final sunday = monday.add(const Duration(days: 7));
    final targetDays = _habit.targetPerWeek;

    // Ambil tanggal penyelesaian habit pada minggu ini.
    final completedDates =
        _completionMap.entries
            .where((entry) {
              if (!entry.value) return false;

              final date = DateTime.tryParse(entry.key);
              if (date == null) return false;

              return !date.isBefore(monday) && date.isBefore(sunday);
            })
            .map((entry) => DateTime.parse(entry.key))
            .toList()
          ..sort((a, b) => a.compareTo(b));

    // Batasi jumlah kartu sesuai target mingguan.
    final visibleCompleted = completedDates.take(targetDays).toList();

    const dayNames = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Minggu Ini',
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 16,
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white
                : const Color(0xFF0D0D0D),
          ),
        ),
        const SizedBox(height: 12),

        Row(
          children: List.generate(targetDays, (i) {
            final isDone = i < visibleCompleted.length;
            final isNext = i == visibleCompleted.length && !isDone;

            final label = isDone
                ? dayNames[visibleCompleted[i].weekday - 1]
                : 'Day ${i + 1}';

            return Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: _DayBox(
                  label: label,
                  isDone: isDone,
                  isTarget: true,
                  isNext: isNext,
                  isFuture: false,
                ),
              ),
            );
          }),
        ),

        const SizedBox(height: 14),

        Row(
          children: [
            _legendDot(
              const LinearGradient(
                colors: [Color(0xFFFFAE00), Color(0xFFFF6F00)],
              ),
            ),
            const SizedBox(width: 5),
            const Text('Selesai', style: TextStyle(fontSize: 11)),
            const SizedBox(width: 14),
            _legendDotSolid(const Color(0xFF2A2A2A)),
            const SizedBox(width: 5),
            const Text('Belum selesai', style: TextStyle(fontSize: 11)),
          ],
        ),
      ],
    );
  }

  Widget _legendDot(Gradient gradient) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        gradient: gradient,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  Widget _legendDotSolid(Color color) {
    return Container(
      width: 14,
      height: 14,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(4),
      ),
    );
  }

  // ── Ringkasan minggu lalu ──────────────────────────────────────
  Widget _buildLastWeekSummary() {
    final target = _habit.targetPerWeek;
    final done = _lastWeekDone;
    final allDone = done >= target;
    final none = done == 0;

    IconData icon;
    Color iconColor;
    String status;

    if (none) {
      icon = Icons.sentiment_dissatisfied_rounded;
      iconColor = Colors.grey;
      status = 'Tidak ada yang selesai';
    } else if (allDone) {
      icon = Icons.emoji_events_rounded;
      iconColor = Colors.amber;
      status = 'Target tercapai sempurna!';
    } else {
      icon = Icons.trending_up_rounded;
      iconColor = Colors.blue;
      status = '$done dari $target hari selesai';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200, width: 1.2),
      ),
      child: Row(
        children: [
          Icon(Icons.history_rounded, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 8),
          Text(
            'Minggu lalu:',
            style: TextStyle(
              fontSize: 12.5,
              color: Colors.grey.shade600,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(width: 8),
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 4),
          Text(
            status,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: none ? Colors.grey.shade500 : Colors.grey.shade800,
            ),
          ),
          if (allDone) ...[
            const SizedBox(width: 6),
            const Text('🎉', style: TextStyle(fontSize: 13)),
          ],
        ],
      ),
    );
  }

  // ── Banner motivasi ────────────────────────────────────────────
  Widget _buildMotivationBanner() {
    final targetPerWeek = _habit.targetPerWeek;
    final allDone = _weeklyDone >= targetPerWeek;
    final remaining = (targetPerWeek - _weeklyDone).clamp(0, targetPerWeek);

    String message;
    IconData icon;
    Color bgColor;

    if (allDone) {
      message =
          'Keren! $_weeklyDone dari $targetPerWeek hari sudah selesai. '
          'Pertahankan streak menyala untuk capai minggu sempurna!';
      icon = Icons.celebration_rounded;
      bgColor = const Color(0xFFE8F5E9);
    } else if (_weeklyDone == 0) {
      message = 'Mulai minggu ini dengan menyelesaikan habit pertamamu!';
      icon = Icons.rocket_launch_rounded;
      bgColor = const Color(0xFFFFF8E1);
    } else {
      message =
          'Bagus! $_weeklyDone dari $targetPerWeek hari selesai. '
          'Tinggal $remaining hari lagi!';
      icon = Icons.local_fire_department_rounded;
      bgColor = const Color(0xFFFFF3E0);
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.black.withOpacity(0.06), width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.orange.shade700, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade800,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Widget kotak hari ────────────────────────────────────────────
class _DayBox extends StatelessWidget {
  final String label;
  final bool isDone;
  final bool isTarget;
  final bool isNext;
  final bool isFuture;

  const _DayBox({
    required this.label,
    required this.isDone,
    required this.isTarget,
    required this.isNext,
    required this.isFuture,
  });

  @override
  Widget build(BuildContext context) {
    Decoration decoration;
    Color labelColor;
    Color fireColor;
    bool showDone = false;

    if (isDone) {
      decoration = BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFAE00), Color(0xFFFF6F00)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF6F00).withOpacity(0.35),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      );

      labelColor = Colors.white;
      fireColor = Colors.white;
      showDone = true;
    } else if (isTarget) {
      decoration = isNext
          ? _dashedBorder(const Color(0xFF728AED), const Color(0xFF2A2A2A))
          : BoxDecoration(
              color: const Color(0xFF2A2A2A),
              borderRadius: BorderRadius.circular(12),
            );

      labelColor = Colors.white60;
      fireColor = Colors.grey.shade600;
    } else {
      decoration = BoxDecoration(
        color: Colors.grey.shade200,
        borderRadius: BorderRadius.circular(12),
      );

      labelColor = Colors.grey.shade400;
      fireColor = Colors.grey.shade300;
    }

    return AspectRatio(
      aspectRatio: 0.72,
      child: Container(
        decoration: decoration,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9,
                fontWeight: FontWeight.w800,
                color: labelColor,
                letterSpacing: 0.1,
              ),
            ),
            const SizedBox(height: 4),
            Icon(
              isDone
                  ? Icons.local_fire_department_rounded
                  : Icons.local_fire_department_outlined,
              color: fireColor,
              size: 20,
            ),
            const SizedBox(height: 4),
            if (showDone)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'DONE',
                  style: TextStyle(
                    fontSize: 7,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              )
            else if (isNext)
              const Text(
                'SISA',
                style: TextStyle(
                  fontSize: 7,
                  fontWeight: FontWeight.w700,
                  color: Colors.white54,
                ),
              )
            else
              const SizedBox(height: 10),
          ],
        ),
      ),
    );
  }

  Decoration _dashedBorder(Color borderColor, Color bgColor) {
    return BoxDecoration(
      color: bgColor,
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: borderColor.withOpacity(0.8), width: 1.8),
    );
  }
}
