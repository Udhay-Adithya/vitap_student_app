import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:intl/intl.dart';
import 'package:vit_ap_student_app/core/common/widget/error_content_view.dart';
import 'package:vit_ap_student_app/core/common/widget/loader.dart';
import 'package:vit_ap_student_app/core/constants/analytics_constants.dart';
import 'package:vit_ap_student_app/core/models/timetable.dart';
import 'package:vit_ap_student_app/core/providers/current_user.dart';
import 'package:vit_ap_student_app/core/services/analytics_service.dart';
import 'package:vit_ap_student_app/core/utils/show_snackbar.dart';
import 'package:vit_ap_student_app/features/timetable/utils/timetable_week.dart';
import 'package:vit_ap_student_app/features/timetable/view/widgets/schedule_list.dart';
import 'package:vit_ap_student_app/features/timetable/viewmodel/timetable_viewmodel.dart';

const List<String> _dayLetters = ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

class TimetablePage extends ConsumerStatefulWidget {
  const TimetablePage({super.key});

  @override
  ConsumerState<TimetablePage> createState() => _TimetablePageState();
}

class _TimetablePageState extends ConsumerState<TimetablePage>
    with TickerProviderStateMixin {
  late TabController _tabController;

  /// Which week the tabs' dates belong to, relative to this one. Classes are
  /// the same every week, so this only changes the dates shown.
  int _weekOffset = 0;

  @override
  void initState() {
    super.initState();
    final int currentDayIndex = DateTime.now().weekday % 7;
    _tabController = TabController(
      length: 7,
      vsync: this,
      initialIndex: currentDayIndex,
    );

    // Analytics tracking
    ref.read(analyticsServiceProvider).logScreen('TimetablePage');
    // Track tab changes for analytics
    _tabController.addListener(() {
      if (_tabController.indexIsChanging) {
        ref.read(analyticsServiceProvider).logEvent(
          AnalyticsEvents.timetableDayChanged,
          {AnalyticsParams.dayIndex: _tabController.index},
        );
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  int _getTodayClassesCount(Timetable? timetable) {
    final day = DateFormat('EEEE').format(DateTime.now());
    return (timetable?.toJson()[day] as List<dynamic>?)?.length ?? 0;
  }

  Future<void> refresh() async {
    ref.read(analyticsServiceProvider).logEvent(
      AnalyticsEvents.refreshInitiated,
      {AnalyticsParams.dataType: 'timetable'},
    );
    await ref.read(timetableViewModelProvider.notifier).refreshTimetable();
  }

  void _goToThisWeek() {
    setState(() => _weekOffset = 0);
    _tabController.animateTo(DateTime.now().weekday % 7);
  }

  /// Arrows to step between weeks. Off the current week, the header says how
  /// far away the shown week is and offers "Go back", so a stray tap on an
  /// arrow can't leave someone reading the wrong week's dates unawares.
  Widget _buildWeekHeader() {
    final colorScheme = Theme.of(context).colorScheme;
    final String? offsetLabel = weekOffsetLabel(_weekOffset);
    return Row(
      children: [
        Expanded(
          child: offsetLabel == null
              ? const SizedBox.shrink()
              : Text(
                  offsetLabel,
                  style: Theme.of(
                    context,
                  ).textTheme.titleSmall?.copyWith(color: colorScheme.primary),
                ),
        ),
        if (_weekOffset != 0)
          TextButton(onPressed: _goToThisWeek, child: const Text('Go back')),
        IconButton(
          icon: const Icon(Iconsax.arrow_left_2_copy),
          tooltip: 'Previous week',
          onPressed: () => setState(() => _weekOffset--),
        ),
        IconButton(
          icon: const Icon(Iconsax.arrow_right_3_copy),
          tooltip: 'Next week',
          onPressed: () => setState(() => _weekOffset++),
        ),
      ],
    );
  }

  /// One day tab: the date above the day letter. Today carries the same
  /// secondary border the academic calendar gives today's tile, so it stays
  /// marked after you select another day.
  Widget _buildTab(String label, DateTime date, {required bool isToday}) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      height: 56,
      width: 35,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colorScheme.secondaryContainer.withValues(alpha: 0.25),
        borderRadius: BorderRadius.circular(9),
        border: isToday
            ? Border.all(color: colorScheme.secondary, width: 1.5)
            : null,
      ),
      child: Tab(
        height: 56,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${date.day}', style: const TextStyle(fontSize: 12)),
            Text(label),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final timetable = user?.timetable;
    final now = DateTime.now();
    final weekDates = timetableWeekDates(now, weekOffset: _weekOffset);

    final isLoading = ref.watch(
      timetableViewModelProvider.select((val) => val?.isLoading == true),
    );

    ref.listen(timetableViewModelProvider, (_, next) {
      next?.when(
        data: (data) {},
        loading: () {},
        error: (error, st) {
          showSnackBar(context, error.toString(), SnackBarType.error);
        },
      );
    });
    return Scaffold(
      body: user == null || timetable == null
          ? const ErrorContentView(error: 'User not found!')
          : RefreshIndicator(
              onRefresh: refresh,
              notificationPredicate: (notification) => notification.depth == 2,
              child: NestedScrollView(
                physics: const BouncingScrollPhysics(),
                headerSliverBuilder: (context, innerBoxIsScrolled) {
                  return [
                    SliverAppBar(
                      automaticallyImplyLeading: true,
                      expandedHeight: 75,
                      centerTitle: false,
                      actions: [
                        IconButton(
                          icon: Icon(
                            Iconsax.refresh_copy,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          onPressed: () {
                            refresh();
                          },
                          tooltip: 'Refresh',
                        ),
                      ],
                      title: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Timetable',
                            style: Theme.of(context).textTheme.headlineSmall
                                ?.copyWith(fontWeight: FontWeight.w500),
                          ),
                          Text(
                            _getTodayClassesCount(timetable.target) == 0
                                ? 'No classes today'
                                : 'You have ${_getTodayClassesCount(timetable.target)} classes Today',
                            style: TextStyle(
                              color: Theme.of(
                                context,
                              ).colorScheme.onSurfaceVariant,
                              fontSize: 16,
                              fontWeight: FontWeight.w400,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SliverToBoxAdapter(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16.0,
                          vertical: 8.0,
                        ),
                        child: Column(
                          children: [
                            _buildWeekHeader(),
                            TabBar(
                              controller: _tabController,
                              isScrollable: false,
                              dividerColor: Theme.of(
                                context,
                              ).colorScheme.surface,
                              labelPadding: const EdgeInsets.all(0),
                              splashBorderRadius: BorderRadius.circular(14),
                              labelStyle: const TextStyle(fontSize: 18),
                              unselectedLabelColor: Theme.of(
                                context,
                              ).colorScheme.onSecondaryContainer,
                              labelColor: Theme.of(
                                context,
                              ).colorScheme.onSecondaryContainer,
                              indicator: BoxDecoration(
                                color: Theme.of(
                                  context,
                                ).colorScheme.secondaryContainer,
                                borderRadius: BorderRadius.circular(9),
                              ),
                              splashFactory: InkRipple.splashFactory,
                              overlayColor: WidgetStateColor.resolveWith(
                                (states) => Theme.of(
                                  context,
                                ).colorScheme.secondaryContainer,
                              ),
                              tabs: [
                                for (final (i, date) in weekDates.indexed)
                                  _buildTab(
                                    _dayLetters[i],
                                    date,
                                    isToday: isSameDate(date, now),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ];
                },
                body: isLoading
                    ? const Loader()
                    : TabBarView(
                        controller: _tabController,
                        physics: const BouncingScrollPhysics(),
                        children: const [
                          ScheduleList(day: 'Sunday'),
                          ScheduleList(day: 'Monday'),
                          ScheduleList(day: 'Tuesday'),
                          ScheduleList(day: 'Wednesday'),
                          ScheduleList(day: 'Thursday'),
                          ScheduleList(day: 'Friday'),
                          ScheduleList(day: 'Saturday'),
                        ],
                      ),
              ),
            ),
    );
  }
}
