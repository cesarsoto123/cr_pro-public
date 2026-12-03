import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/design/app_breakpoints.dart';
import '../../../app/design/app_colors.dart';
import '../../../app/design/app_spacing.dart';
import '../../../app/design/app_typography.dart';
import '../../../app/widgets/app_account_avatar.dart';
import '../../../app/widgets/app_shell.dart';
import '../../../app/widgets/app_wordmark.dart';
import '../../../core/errors/app_error.dart';
import '../../../core/utils/date_labels.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_section_header.dart';
import '../../auth/domain/user_profile.dart';
import '../../auth/domain/weight_unit.dart';
import '../../auth/presentation/session_controller.dart';
import '../../exercises/presentation/catalog_controller.dart';
import '../../routines/presentation/template_list_controller.dart';
import '../../workout/domain/workout_models.dart';
import '../../workout/domain/workout_timer.dart';
import '../../workout/presentation/workout_controller.dart';
import '../../workout/presentation/workout_start.dart';
import '../domain/home_insights.dart';
import 'home_controller.dart';
import 'widgets/home_empty_state.dart';
import 'widgets/home_skeleton.dart';
import 'widgets/next_workout_card.dart';
import 'widgets/recent_session_card.dart';
import 'widgets/week_line.dart';

/// "Hoy": week context, the last three workouts and the next routine.
///
/// Wired into the app router at `/home`; it depends on the home controller, the
/// active workout and the session profile.
class HomePage extends ConsumerWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final insightsAsync = ref.watch(homeInsightsControllerProvider);
    final workoutAsync = ref.watch(workoutProvider);
    final profile = ref.watch(sessionProvider).profile;
    final insights = insightsAsync.value;
    final activeSession = workoutAsync.value;
    final compact =
        MediaQuery.sizeOf(context).width < AppBreakpoints.compactMax;

    final Widget body;
    if (insights != null) {
      body = RefreshIndicator(
        color: AppColors.sky,
        backgroundColor: AppColors.surfaceHigh,
        onRefresh: () => _refreshHome(ref),
        child: _HomeContent(
          insights: insights,
          profile: profile,
          activeSession: activeSession,
          showHeader: compact,
        ),
      );
    } else if (insightsAsync.hasError) {
      final error = _HomeError(error: insightsAsync.error!);
      body = activeSession == null
          ? error
          : _HomeChrome(
              activeSession: activeSession,
              showHeader: compact,
              child: error,
            );
    } else {
      body = activeSession == null
          ? HomeSkeleton(includeHeader: compact)
          : _HomeChrome(
              activeSession: activeSession,
              showHeader: compact,
              child: const HomeSkeleton(includeHeader: false),
            );
    }

    return AppShell(
      selectedIndex: 0,
      hasActiveSession: activeSession != null,
      onTrain: () => openTrainModule(context, ref),
      onDestinationSelected: (index) {
        if (index == 1) {
          context.go('/progress');
        } else if (index == 3) {
          context.go('/templates');
        } else if (index == 4) {
          context.go('/profile');
        }
      },
      child: body,
    );
  }
}

Future<void> _refreshHome(WidgetRef ref) async {
  ref.invalidate(templateListProvider);
  ref.invalidate(catalogProvider);
  await ref.read(homeInsightsControllerProvider.notifier).refresh();
}

class _HomeChrome extends StatelessWidget {
  const _HomeChrome({
    required this.activeSession,
    required this.showHeader,
    required this.child,
  });

  final ActiveSession activeSession;
  final bool showHeader;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showHeader)
          const Padding(
            padding: EdgeInsets.fromLTRB(20, AppSpacing.xs, 20, 0),
            child: _HomeHeader(),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            showHeader ? AppSpacing.md : AppSpacing.xl,
            20,
            0,
          ),
          child: _ResumeCard(session: activeSession),
        ),
        Expanded(child: child),
      ],
    );
  }
}

class _HomeContent extends ConsumerWidget {
  const _HomeContent({
    required this.insights,
    required this.profile,
    required this.activeSession,
    required this.showHeader,
  });

  final HomeInsights insights;
  final UserProfile? profile;
  final ActiveSession? activeSession;
  final bool showHeader;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final next = insights.nextRoutine;
    final showEmpty = insights.recentSessions.isEmpty && activeSession == null;
    final showRecents = insights.recentSessions.isNotEmpty;
    final showNext = activeSession == null && showRecents;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, AppSpacing.xs, 20, AppSpacing.xl),
      children: [
        if (showHeader) const _HomeHeader(),
        if (activeSession != null) ...[
          const SizedBox(height: AppSpacing.md),
          _ResumeCard(session: activeSession!),
        ],
        const SizedBox(height: AppSpacing.lg),
        _Greeting(profile: profile, insights: insights),
        const SizedBox(height: AppSpacing.sm),
        WeekLine(insights: insights),
        _WeekRefresh(weekStart: insights.weekStart),
        if (insights.fromCache && !insights.isStale) const _CacheProbe(),
        if (insights.isStale) ...[
          const SizedBox(height: AppSpacing.sm),
          _StaleNote(loadedAt: insights.loadedAt),
        ],
        const SizedBox(height: AppSpacing.lg),
        if (showEmpty)
          HomeEmptyState(
            hasTemplates: next != null,
            onStart: () {
              if (next != null) {
                startWorkoutFromTemplate(context, ref, next.id);
              }
            },
            onCreate: () => context.push('/templates/new'),
            onFreestyle: () => startFreestyleWorkout(context, ref),
          )
        else if (showRecents) ...[
          AppSectionHeader(
            title: 'Últimos 3 entrenos',
            action: 'Ver todos',
            onAction: () => context.go('/progress'),
          ),
          const SizedBox(height: AppSpacing.sm),
          for (final (index, session) in insights.recentSessions.indexed) ...[
            if (index > 0) const SizedBox(height: AppSpacing.sm),
            _Reveal(
              index: index,
              child: RecentSessionCard(
                session: session,
                unit: profile?.preferredUnit ?? WeightUnit.kg,
                onOpen: () => context.push('/history/${session.id}'),
                onRepeat: session.routineId == null
                    ? null
                    : () => startWorkoutFromTemplate(
                        context,
                        ref,
                        session.routineId!,
                      ),
              ),
            ),
          ],
        ],
        if (showNext) ...[
          const SizedBox(height: AppSpacing.lg),
          NextWorkoutCard(
            next: next,
            onStart: () {
              if (next != null) {
                startWorkoutFromTemplate(context, ref, next.id);
              }
            },
            onChoose: () => openTrainModule(context, ref),
            onCreate: () => context.push('/templates/new'),
          ),
        ],
      ],
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context) {
    return const Row(children: [AppWordmark(), Spacer(), AppAccountAvatar()]);
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting({required this.profile, required this.insights});

  final UserProfile? profile;
  final HomeInsights insights;

  @override
  Widget build(BuildContext context) {
    final name = profile?.displayName.trim();
    final greeting = name == null || name.isEmpty ? 'Hola' : 'Hola, $name';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          greeting,
          style: AppTypography.headline.copyWith(color: AppColors.text),
        ),
        const SizedBox(height: 4),
        Text(
          '${DateLabels.weekNumber(insights.weekStart)} · '
          '${DateLabels.weekRange(insights.weekStart, insights.weekEnd)}',
          style: AppTypography.secondary.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _ResumeCard extends ConsumerStatefulWidget {
  const _ResumeCard({required this.session});

  final ActiveSession session;

  @override
  ConsumerState<_ResumeCard> createState() => _ResumeCardState();
}

class _ResumeCardState extends ConsumerState<_ResumeCard> {
  Timer? _timer;
  late final ValueNotifier<int> _elapsedSeconds;
  late final ValueNotifier<bool> _bright;

  bool _tickerEnabled = true;

  @override
  void initState() {
    super.initState();
    _elapsedSeconds = ValueNotifier<int>(_elapsedFor(widget.session));
    _bright = ValueNotifier<bool>(false);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final enabled = TickerMode.valuesOf(context).enabled;
    if (enabled == _tickerEnabled && (_timer != null || !enabled)) {
      return;
    }
    _tickerEnabled = enabled;
    if (enabled) {
      _startTimer();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) {
        return;
      }
      // Recompute from startedAtMs instead of accumulating ticks, so
      // background throttling never desynchronizes the clock.
      _elapsedSeconds.value = _elapsedFor(widget.session);
      _bright.value = !_bright.value;
    });
  }

  @override
  void didUpdateWidget(covariant _ResumeCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldSession = oldWidget.session;
    if (oldSession.clientSessionId != widget.session.clientSessionId ||
        oldSession.startedAtMs != widget.session.startedAtMs) {
      _elapsedSeconds.value = _elapsedFor(widget.session);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _elapsedSeconds.dispose();
    _bright.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return AppCard(
      key: const Key('home_resume'),
      onTap: () => context.push('/workout'),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.sky, AppColors.violet],
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.play_arrow_rounded,
              color: Color(0xFF06101A),
              size: 26,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Reanudar',
                      style: AppTypography.title.copyWith(
                        fontSize: 18,
                        color: AppColors.text,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    RepaintBoundary(
                      child: ValueListenableBuilder<bool>(
                        valueListenable: _bright,
                        builder: (context, bright, _) => _LiveDot(
                          bright: bright,
                          animate: !disableAnimations,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.session.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.secondary.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 2),
                ValueListenableBuilder<int>(
                  valueListenable: _elapsedSeconds,
                  builder: (context, elapsedSeconds, _) => Text(
                    '${formatElapsedClock(elapsedSeconds)} · en curso',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            color: AppColors.textTertiary,
            semanticLabel: 'Ver detalle',
          ),
        ],
      ),
    );
  }

  int _elapsedFor(ActiveSession session) {
    return session.elapsedSecondsAt(
      ref.read(homeClockProvider)().millisecondsSinceEpoch,
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.bright, required this.animate});

  final bool bright;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    final opacity = animate ? (bright ? 1.0 : 0.45) : 1.0;
    final scale = animate ? (bright ? 1.0 : 0.82) : 1.0;
    final duration = animate
        ? const Duration(milliseconds: 600)
        : Duration.zero;

    return AnimatedOpacity(
      duration: duration,
      opacity: opacity,
      child: AnimatedScale(
        duration: duration,
        scale: scale,
        child: Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: AppColors.sky,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: AppColors.sky.withValues(alpha: 0.55),
                blurRadius: 6,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Invalidates home data at the next Monday 00:00 while the page is mounted.
class _WeekRefresh extends ConsumerStatefulWidget {
  const _WeekRefresh({required this.weekStart});

  final DateTime weekStart;

  @override
  ConsumerState<_WeekRefresh> createState() => _WeekRefreshState();
}

class _WeekRefreshState extends ConsumerState<_WeekRefresh> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _schedule();
  }

  @override
  void didUpdateWidget(covariant _WeekRefresh oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weekStart != widget.weekStart) {
      _schedule();
    }
  }

  void _schedule() {
    _timer?.cancel();
    final nextWeek = DateTime(
      widget.weekStart.year,
      widget.weekStart.month,
      widget.weekStart.day + 7,
    );
    final delay = nextWeek.difference(DateTime.now());
    if (delay <= Duration.zero) {
      return;
    }
    _timer = Timer(delay, () {
      if (mounted) {
        ref.invalidate(homeInsightsControllerProvider);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

/// Probes the network once after the home opens from a fresh cache.
class _CacheProbe extends ConsumerStatefulWidget {
  const _CacheProbe();

  @override
  ConsumerState<_CacheProbe> createState() => _CacheProbeState();
}

class _CacheProbeState extends ConsumerState<_CacheProbe> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(homeInsightsControllerProvider.notifier).probeCache();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

class _StaleNote extends StatelessWidget {
  const _StaleNote({required this.loadedAt});

  final DateTime loadedAt;

  @override
  Widget build(BuildContext context) {
    return Container(
      key: const Key('home_stale_note'),
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(AppRadii.control),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.cloud_off_outlined,
            size: 16,
            color: AppColors.textSecondary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              'Sin conexión · datos de hace ${_ago(loadedAt)}',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeError extends ConsumerWidget {
  const _HomeError({required this.error});

  final Object error;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = error is AppError
        ? (error as AppError).message
        : 'No pudimos cargar tu inicio.';

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.cloud_off_outlined,
                size: 28,
                color: AppColors.textSecondary,
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                'No pudimos cargar tu inicio',
                style: AppTypography.title.copyWith(
                  fontSize: 18,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                message,
                style: AppTypography.secondary.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              AppSecondaryButton(
                key: const Key('home_retry'),
                label: 'Reintentar',
                onPressed: () =>
                    ref.read(homeInsightsControllerProvider.notifier).refresh(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Fade/slide entrance for recent cards. One-shot, reduced-motion aware and
/// staggered by 40 ms per card.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.index, required this.child});

  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final disableAnimations =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final duration = disableAnimations
        ? Duration.zero
        : Duration(milliseconds: 240 + index * 40);
    final total = 240 + index * 40;
    final start = total == 0 ? 0.0 : (index * 40) / total;

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: duration,
      curve: Interval(start.clamp(0.0, 1.0), 1, curve: Curves.easeOutCubic),
      builder: (context, progress, child) {
        return Opacity(
          opacity: progress,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - progress)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

String _ago(DateTime loadedAt) {
  final difference = DateTime.now().difference(loadedAt);
  if (difference.inMinutes < 1) {
    return 'un momento';
  }
  if (difference.inMinutes < 60) {
    return '${difference.inMinutes} min';
  }
  if (difference.inHours < 24) {
    return difference.inHours == 1 ? '1 h' : '${difference.inHours} h';
  }
  final days = difference.inDays;
  return days == 1 ? '1 día' : '$days días';
}
