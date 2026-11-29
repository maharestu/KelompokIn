import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_spacing.dart';
import '../../core/utils/date_formatter.dart';
import '../../models/task_model.dart';
import '../../providers/task_provider.dart';
import '../../routes/app_router.dart';
import '../../widgets/state_views.dart';

/// Kalender Deadline Bulanan sesuai desain Figma (`3:7848`) tanpa fitur notifikasi.
class DeadlineCalendarScreen extends StatefulWidget {
  const DeadlineCalendarScreen({super.key});

  @override
  State<DeadlineCalendarScreen> createState() => _DeadlineCalendarScreenState();
}

class _DeadlineCalendarScreenState extends State<DeadlineCalendarScreen> {
  late DateTime _focusedMonth;
  DateTime? _selectedDate;

  static const _weekDays = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _focusedMonth = DateTime(now.year, now.month, 1);
    _selectedDate = null; // null = tampilkan semua deadline terdekat bulan ini
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final taskProvider = context.read<TaskProvider>();
        if (taskProvider.allTasks.isEmpty) {
          taskProvider.loadAllTasks();
        }
      }
    });
  }

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  void _previousMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1);
      _selectedDate = null;
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1);
      _selectedDate = null;
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    setState(() {
      _focusedMonth = DateTime(now.year, now.month, 1);
      _selectedDate = _dateOnly(now);
    });
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = context.watch<TaskProvider>();
    final state = taskProvider.allTasksState;
    final tasks = taskProvider.allTasks;

    // Peta tanggal -> list tugas pada tanggal tersebut
    final tasksByDay = <DateTime, List<TaskModel>>{};
    for (final task in tasks) {
      final key = _dateOnly(task.dueDate);
      tasksByDay.putIfAbsent(key, () => []).add(task);
    }

    final firstDayOfMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth =
        DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    // weekday Dart: 1 (Mon)..7 (Sun). Untuk grid Min..Sab: Sun -> 0, Mon -> 1..Sat -> 6
    final leadingEmpty = firstDayOfMonth.weekday % 7;

    final today = _dateOnly(DateTime.now());

    // Daftar deadline yang ditampilkan di bawah kalender
    final displayedTasks = _selectedDate != null
        ? (tasksByDay[_selectedDate!] ?? const <TaskModel>[])
        : tasks.where((t) {
            final d = _dateOnly(t.dueDate);
            return d.year == _focusedMonth.year &&
                d.month == _focusedMonth.month;
          }).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => context.pop(),
        ),
        title: const Text('Kalender Deadline'),
        actions: [
          TextButton(
            onPressed: _goToToday,
            child: const Text('Hari Ini'),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => taskProvider.loadAllTasks(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.pagePadding,
            AppSpacing.sm,
            AppSpacing.pagePadding,
            AppSpacing.xxxl,
          ),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        onPressed: _previousMonth,
                        icon: const Icon(Icons.chevron_left_rounded),
                      ),
                      Text(
                        DateFormatter.formatMonthYear(_focusedMonth),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      IconButton(
                        onPressed: _nextMonth,
                        icon: const Icon(Icons.chevron_right_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _weekDays
                        .map(
                          (day) => Expanded(
                            child: Center(
                              child: Text(
                                day,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 10),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      mainAxisSpacing: 6,
                      crossAxisSpacing: 4,
                      childAspectRatio: 1.05,
                    ),
                    itemCount: leadingEmpty + daysInMonth,
                    itemBuilder: (context, index) {
                      if (index < leadingEmpty) {
                        return const SizedBox.shrink();
                      }
                      final dayNumber = index - leadingEmpty + 1;
                      final date = DateTime(
                        _focusedMonth.year,
                        _focusedMonth.month,
                        dayNumber,
                      );
                      final dayTasks = tasksByDay[date] ?? const [];
                      final hasDeadline = dayTasks.isNotEmpty;
                      final hasOverdue = dayTasks.any((t) => t.isOverdue);
                      final isSelected = _selectedDate == date;
                      final isToday = date == today;

                      return InkWell(
                        onTap: () {
                          setState(() {
                            _selectedDate = isSelected ? null : date;
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isSelected
                                ? AppColors.primary
                                : (isToday
                                    ? AppColors.primarySoft
                                    : Colors.transparent),
                            borderRadius: BorderRadius.circular(12),
                            border: isToday && !isSelected
                                ? Border.all(
                                    color: AppColors.primaryLight,
                                    width: 1.5,
                                  )
                                : null,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '$dayNumber',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: isSelected || isToday || hasDeadline
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isSelected
                                      ? Colors.white
                                      : AppColors.textPrimary,
                                ),
                              ),
                              if (hasDeadline) ...[
                                const SizedBox(height: 2),
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isSelected
                                        ? Colors.white
                                        : (hasOverdue
                                            ? AppColors.danger
                                            : AppColors.primary),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedDate != null
                      ? 'Deadline ${DateFormatter.formatShortDate(_selectedDate!)}'
                      : 'Deadline Bulan Ini',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (_selectedDate != null)
                  TextButton(
                    onPressed: () => setState(() => _selectedDate = null),
                    child: const Text('Semua Bulan Ini'),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (state.isLoading && tasks.isEmpty)
              const LoadingStateView(itemCount: 3)
            else if (state.isError && tasks.isEmpty)
              ErrorStateView(
                message: state.errorMessage ?? 'Gagal memuat kalender.',
                onRetry: () => taskProvider.loadAllTasks(),
              )
            else if (displayedTasks.isEmpty)
              EmptyStateView(
                icon: Icons.event_available_rounded,
                title: 'Tidak Ada Deadline',
                description: _selectedDate != null
                    ? 'Tidak ada tugas yang jatuh tempo pada tanggal ini.'
                    : 'Belum ada deadline tugas pada bulan ${DateFormatter.formatMonthYear(_focusedMonth)}.',
              )
            else
              ...displayedTasks.map((task) {
                final dotColor = task.isDone
                    ? AppColors.success
                    : (task.isOverdue ? AppColors.danger : AppColors.primary);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                    child: InkWell(
                      onTap: () =>
                          context.push(AppRoutes.taskDetailPath(task.id)),
                      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius:
                              BorderRadius.circular(AppSpacing.radiusMd),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 12,
                              height: 12,
                              decoration: BoxDecoration(
                                color: dotColor,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                      color: task.isDone
                                          ? AppColors.textMuted
                                          : AppColors.textPrimary,
                                      decoration: task.isDone
                                          ? TextDecoration.lineThrough
                                          : TextDecoration.none,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    [
                                      DateFormatter.formatFullDate(
                                        task.dueDate,
                                      ),
                                      if (task.groupName != null)
                                        task.groupName!,
                                    ].join(' · '),
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: AppColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                              size: 20,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
          ],
        ),
      ),
    );
  }
}

