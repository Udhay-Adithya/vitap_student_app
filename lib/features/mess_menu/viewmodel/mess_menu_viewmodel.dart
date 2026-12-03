import 'dart:typed_data';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:vit_ap_student_app/features/mess_menu/repository/mess_menu_repository.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/mess_menu_rules.dart';

part 'mess_menu_viewmodel.g.dart';

/// Holds and manages the student's locally stored mess menu.
@Riverpod(keepAlive: true)
class MessMenuViewModel extends _$MessMenuViewModel {
  @override
  Future<MessMenuLoadResult> build() {
    final repository = ref.watch(messMenuRepositoryProvider);
    return repository.loadSaved();
  }

  /// Re-checks whether the currently loaded menu's month has ended (for example
  /// after crossing midnight at month end) and clears it if expired.
  Future<void> refreshIfExpired({DateTime? now}) async {
    final current = state.value;
    final menu = current?.menu;
    if (menu == null) return;
    if (!isMenuExpired(menu, now ?? DateTime.now())) return;

    final repository = ref.read(messMenuRepositoryProvider);
    final next = await repository.loadSaved();
    if (!ref.mounted) return;
    state = AsyncValue.data(next);
  }

  /// Validates and saves [bytes] from a picked `.xlsx` file.
  ///
  /// Existing state is preserved if validation fails so an invalid upload
  /// never wipes out a working menu.
  Future<MessMenuLoadResult> importXlsxBytes({
    required Uint8List bytes,
    required String fileName,
    bool allowExpired = false,
  }) async {
    final repository = ref.read(messMenuRepositoryProvider);
    final result = await repository.importXlsxBytes(
      bytes: bytes,
      fileName: fileName,
      allowExpired: allowExpired,
    );
    if (ref.mounted) {
      state = AsyncValue.data(result);
    }
    return result;
  }

  /// Switches the active sheet (e.g. Veg & Non-Veg vs Special) and remembers it.
  Future<void> selectSheet(int index) async {
    final current = state.value;
    final menu = current?.menu;
    if (current == null || menu == null) return;
    if (index < 0 || index >= menu.sheets.length) return;

    final sheet = menu.sheets[index];
    state = AsyncValue.data(
      MessMenuLoadResult.loaded(
        menu: menu,
        fileName: current.fileName ?? 'menu.xlsx',
        selectedSheetIndex: index,
      ),
    );
    await ref.read(messMenuRepositoryProvider).saveSelectedSheet(sheet.name);
  }

  /// Clears the stored menu so the student can upload a different file.
  Future<void> clearMenu() async {
    await ref.read(messMenuRepositoryProvider).clearMenu();
    if (!ref.mounted) return;
    state = const AsyncValue.data(MessMenuLoadResult.empty());
  }
}
