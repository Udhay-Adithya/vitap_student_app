import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/repository/mess_menu_repository.dart';
import 'package:vit_ap_student_app/features/mess_menu/viewmodel/mess_menu_viewmodel.dart';

class _FakeMessMenuRepository implements MessMenuRepository {
  _FakeMessMenuRepository(this.loadResult);

  MessMenuLoadResult loadResult;
  String? savedSheet;
  bool cleared = false;
  Object? importError;

  @override
  Future<MessMenuLoadResult> loadSaved() async => loadResult;

  @override
  Future<MessMenuLoadResult> importXlsxBytes({
    required Uint8List bytes,
    required String fileName,
    bool allowExpired = false,
  }) async {
    if (importError != null) throw importError!;
    return loadResult;
  }

  @override
  Future<void> saveSelectedSheet(String sheetName) async {
    savedSheet = sheetName;
  }

  @override
  Future<void> clearMenu() async {
    cleared = true;
    loadResult = const MessMenuLoadResult.empty();
  }
}

MessMenu _sampleMenu() => const MessMenu(
  month: 12,
  year: 2026,
  sheets: <MessSheet>[
    MessSheet(
      name: 'Veg & Non-Veg',
      month: 12,
      days: <MessDay>[],
      instructions: <String>[],
    ),
    MessSheet(
      name: 'Special',
      month: 12,
      days: <MessDay>[],
      instructions: <String>[],
    ),
  ],
);

void main() {
  test(
    'loads initial state, switches sheets, and preserves state on invalid upload',
    () async {
      final initial = MessMenuLoadResult.loaded(
        menu: _sampleMenu(),
        fileName: 'Dec.xlsx',
        selectedSheetIndex: 0,
      );
      final repo = _FakeMessMenuRepository(initial);
      final container = ProviderContainer(
        overrides: [messMenuRepositoryProvider.overrideWithValue(repo)],
      );
      addTearDown(container.dispose);

      final loaded = await container.read(messMenuViewModelProvider.future);
      expect(loaded.status, MessMenuLoadStatus.loaded);
      expect(loaded.selectedSheetIndex, 0);

      await container.read(messMenuViewModelProvider.notifier).selectSheet(1);
      expect(repo.savedSheet, 'Special');
      expect(
        container.read(messMenuViewModelProvider).value?.selectedSheetIndex,
        1,
      );

      // Invalid upload throws without wiping out the valid loaded menu.
      repo.importError = const MessMenuFormatException('bad file');
      await expectLater(
        () => container
            .read(messMenuViewModelProvider.notifier)
            .importXlsxBytes(bytes: Uint8List(0), fileName: 'bad.xlsx'),
        throwsA(isA<MessMenuFormatException>()),
      );
      expect(container.read(messMenuViewModelProvider).value?.menu, isNotNull);

      await container.read(messMenuViewModelProvider.notifier).clearMenu();
      expect(repo.cleared, isTrue);
      expect(
        container.read(messMenuViewModelProvider).value?.status,
        MessMenuLoadStatus.empty,
      );
    },
  );
}
