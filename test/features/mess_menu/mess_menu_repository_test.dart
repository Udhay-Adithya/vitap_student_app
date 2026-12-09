import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/repository/mess_menu_repository.dart';

Uint8List _createValidMenuXlsx({
  String monthName = 'DECEMBER',
  String dayHeader = 'Tue 1, 15, 29',
}) {
  final archive = Archive();
  void addText(String path, String content) {
    archive.add(ArchiveFile.bytes(path, utf8.encode(content)));
  }

  addText('xl/workbook.xml', '''<?xml version="1.0" encoding="UTF-8"?>
<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"
          xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">
  <sheets>
    <sheet name="Veg &amp; Non-Veg" sheetId="1" r:id="rId1"/>
    <sheet name="Special" sheetId="2" r:id="rId2"/>
  </sheets>
</workbook>''');
  addText(
    'xl/_rels/workbook.xml.rels',
    '''<?xml version="1.0" encoding="UTF-8"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
  <Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/>
</Relationships>''',
  );

  String sheetXml(String dish) =>
      '''<?xml version="1.0" encoding="UTF-8"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>
    <row r="1"><c r="A1" t="inlineStr"><is><t>MESS MENU FOR THE MONTH OF $monthName</t></is></c></row>
    <row r="2">
      <c r="A2" t="inlineStr"><is><t>Day</t></is></c>
      <c r="B2" t="inlineStr"><is><t>Breakfast</t></is></c>
      <c r="C2" t="inlineStr"><is><t>Lunch</t></is></c>
      <c r="D2" t="inlineStr"><is><t>Snacks</t></is></c>
      <c r="E2" t="inlineStr"><is><t>Dinner</t></is></c>
    </row>
    <row r="3">
      <c r="A3" t="inlineStr"><is><t>$dayHeader</t></is></c>
      <c r="B3" t="inlineStr"><is><t>$dish</t></is></c>
      <c r="C3" t="inlineStr"><is><t>Rice</t></is></c>
      <c r="D3" t="inlineStr"><is><t>Tea</t></is></c>
      <c r="E3" t="inlineStr"><is><t>Roti</t></is></c>
    </row>
  </sheetData>
</worksheet>''';

  addText('xl/worksheets/sheet1.xml', sheetXml('Idli'));
  addText('xl/worksheets/sheet2.xml', sheetXml('Masala Dosa'));
  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  late Directory tempDir;
  late DateTime clock;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('mess_menu_repo_test_');
    SharedPreferences.setMockInitialValues(<String, Object>{});
    clock = DateTime(2026, 12, 3, 10, 0);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  MessMenuRepository createRepo() => MessMenuRepository(
    directoryProvider: () async => tempDir,
    nowProvider: () => clock,
  );

  test('starts empty when no menu file is saved', () async {
    final repo = createRepo();
    final result = await repo.loadSaved();
    expect(result.status, MessMenuLoadStatus.empty);
    expect(result.menu, isNull);
  });

  test('imports, persists, reloads, and remembers sheet selection', () async {
    final repo = createRepo();
    final bytes = _createValidMenuXlsx(monthName: 'DECEMBER');

    final imported = await repo.importXlsxBytes(
      bytes: bytes,
      fileName: 'Mess Menu Dec 2026.xlsx',
    );
    expect(imported.status, MessMenuLoadStatus.loaded);
    expect(imported.menu!.month, 12);
    expect(imported.selectedSheetIndex, 0);

    await repo.saveSelectedSheet('Special');

    final reloaded = await repo.loadSaved();
    expect(reloaded.status, MessMenuLoadStatus.loaded);
    expect(reloaded.selectedSheetIndex, 1);
    expect(reloaded.fileName, 'Mess Menu Dec 2026.xlsx');
  });

  test(
    'automatically clears expired menu on load while keeping sheet pref',
    () async {
      final repo = createRepo();
      await repo.importXlsxBytes(
        bytes: _createValidMenuXlsx(monthName: 'DECEMBER'),
        fileName: 'Mess Menu Dec 2026.xlsx',
      );
      await repo.saveSelectedSheet('Special');

      // Advance past December 2026.
      clock = DateTime(2027, 1, 1, 8, 0);
      final expiredResult = await repo.loadSaved();
      expect(expiredResult.status, MessMenuLoadStatus.expired);
      expect(expiredResult.expiredMonth, 12);
      expect(expiredResult.expiredYear, 2026);

      // Subsequent load sees empty because the expired file was removed.
      final nextLoad = await repo.loadSaved();
      expect(nextLoad.status, MessMenuLoadStatus.empty);

      // Uploading January still restores the previously preferred "Special" sheet.
      final jan = await repo.importXlsxBytes(
        bytes: _createValidMenuXlsx(
          monthName: 'JANUARY',
          dayHeader: 'Fri 1, 15, 29',
        ),
        fileName: 'Mess Menu Jan 2027.xlsx',
      );
      expect(jan.selectedSheetIndex, 1);
    },
  );

  test('rejects expired uploads unless allowExpired is true', () async {
    clock = DateTime(2026, 12, 3);
    final repo = createRepo();
    final novBytes = _createValidMenuXlsx(
      monthName: 'NOVEMBER',
      dayHeader: 'Sun 1, 15, 29',
    );

    await expectLater(
      () => repo.importXlsxBytes(bytes: novBytes, fileName: 'Nov.xlsx'),
      throwsA(isA<MessMenuExpiredException>()),
    );

    final forced = await repo.importXlsxBytes(
      bytes: novBytes,
      fileName: 'Nov.xlsx',
      allowExpired: true,
    );
    expect(forced.status, MessMenuLoadStatus.loaded);
    expect(forced.menu!.month, 11);
  });
}
