import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/result/result.dart';
import '../../auth/presentation/session_controller.dart';
import '../../home/data/home_providers.dart';
import '../../home/presentation/home_controller.dart';
import '../data/routine_providers.dart';
import '../domain/routine_template_summary.dart';

class TemplateListController
    extends AsyncNotifier<List<RoutineTemplateSummary>> {
  @override
  Future<List<RoutineTemplateSummary>> build() async {
    final result = await ref.read(routineRepositoryProvider).fetchTemplates();
    return switch (result) {
      Ok(value: final templates) => templates,
      Failure(error: final error) => throw error,
    };
  }

  Future<Result<bool>> deleteTemplate(String id) async {
    final result = await ref.read(routineRepositoryProvider).deleteTemplate(id);
    if (result is Ok<bool>) {
      ref.invalidateSelf();
      await refreshHome();
    }
    return result;
  }

  /// Recomputes Home after a template create/edit/delete so "Siguiente" and
  /// the empty state never keep a stale routine.
  Future<void> refreshHome() async {
    final profile = ref.read(sessionProvider).profile;
    if (profile != null) {
      try {
        await ref.read(homeInsightsCacheProvider).clear(profile.id);
      } catch (_) {
        // La caché es opcional; invalidar el controller ya refresca la home.
      }
    }
    ref.invalidate(homeInsightsControllerProvider);
  }
}

final templateListProvider =
    AsyncNotifierProvider<TemplateListController, List<RoutineTemplateSummary>>(
      TemplateListController.new,
    );
