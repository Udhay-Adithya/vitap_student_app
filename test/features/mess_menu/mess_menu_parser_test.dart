import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/mess_menu_parser.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/xlsx_table_reader.dart';

MessTable _table(String name, List<List<String>> rows) =>
    MessTable(name: name, rows: rows);

List<List<String>> _sampleRows() => <List<String>>[
  <String>['VIT-AP MESS MENU FOR THE MONTH OF OCTOBER', '', '', '', ''],
  <String>['Day', 'Breakfast', 'Lunch', 'Snacks', 'Dinner'],
  <String>[
    'Thu\n1, 15, 29',
    'Idli',
    'Aloo Mutter Curry (1), Chickpea Masala (15, 29)',
    'Samosa (2)',
    'Chicken Curry (Non-Veg)',
  ],
  <String>['', 'Chutney', 'Rice', '', 'Curd'],
  <String>['Fri\n2, 16, 30', 'Dosa', 'Dal', 'Tea', 'Paneer (Veg)'],
  <String>[
    '',
    'Onion Dosa (2), Masala Dosa (16, 30) - 2 Pcs',
    '',
    '',
    'Fruit Custard (2), and Custard Apple (16, 30)',
  ],
  <String>['Instructions', '', '', '', ''],
  <String>['1. Carry your ID card\n2. No outside food', '', '', '', ''],
];

Uint8List _buildMinimalXlsxBytes() {
  final archive = Archive();
  void addText(String path, String content) {
    final bytes = utf8.encode(content);
    archive.add(ArchiveFile.bytes(path, bytes));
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
  <Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="/xl/worksheets/sheet2.xml"/>
</Relationships>''',
  );
  addText('xl/sharedStrings.xml', '''<?xml version="1.0" encoding="UTF-8"?>
<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <si><t>VEG &amp; NON-VEG MESS MENU FOR THE MONTH OF NOVEMBER</t></si>
  <si><t>Day</t></si>
  <si><t>Breakfast</t></si>
  <si><t>Lunch</t></si>
  <si><t>Snacks</t></si>
  <si><t>Dinner</t></si>
  <si><t>Sun&#10;1, 15, 29</t></si>
  <si><t>Shavige Bath</t></si>
  <si><t>White Rice</t></si>
  <si><t>Dahi Puri</t></si>
  <si><t>Pulka</t></si>
  <si><t>Egg Bhurji (Non-Veg)</t></si>
  <si><r><t>Special </t></r><r><t>Dosa</t></r><rPh><t>ignored</t></rPh></si>
</sst>''');
  addText('xl/worksheets/sheet1.xml', '''<?xml version="1.0" encoding="UTF-8"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>
    <row r="2"><c r="A2" t="s"><v>0</v></c></row>
    <row r="3">
      <c r="A3" t="s"><v>1</v></c>
      <c r="B3" t="s"><v>2</v></c>
      <c r="C3" t="s"><v>3</v></c>
      <c r="D3" t="s"><v>4</v></c>
      <c r="E3" t="s"><v>5</v></c>
    </row>
    <row r="4">
      <c r="A4" t="s"><v>6</v></c>
      <c r="B4" t="s"><v>7</v></c>
      <c r="C4" t="s"><v>8</v></c>
      <c r="D4" t="s"><v>9</v></c>
      <c r="E4" t="s"><v>10</v></c>
    </row>
    <row r="5">
      <c r="B5" t="s"><v>11</v></c>
      <c r="C5" t="inlineStr"><is><t>Curd</t></is></c>
    </row>
  </sheetData>
</worksheet>''');
  addText('xl/worksheets/sheet2.xml', '''<?xml version="1.0" encoding="UTF-8"?>
<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">
  <sheetData>
    <row r="1"><c r="A1" t="inlineStr"><is><t>SPECIAL MESS MENU FOR THE MONTH OF NOVEMBER</t></is></c></row>
    <row r="2">
      <c r="A2" t="s"><v>1</v></c>
      <c r="B2" t="s"><v>2</v></c>
      <c r="C2" t="s"><v>3</v></c>
      <c r="D2" t="s"><v>4</v></c>
      <c r="E2" t="s"><v>5</v></c>
    </row>
    <row r="3">
      <c r="A3" t="s"><v>6</v></c>
      <c r="B3" t="s"><v>12</v></c>
    </row>
  </sheetData>
</worksheet>''');

  return Uint8List.fromList(ZipEncoder().encode(archive));
}

void main() {
  group('parseMessMenu', () {
    test(
      'reads month, blocks, items, and instructions and skips non-menus',
      () {
        final menu = parseMessMenu([
          _table('Veg & Non-Veg ', _sampleRows()),
          _table('Notes', const <List<String>>[
            <String>['nothing'],
          ]),
        ]);

        expect(menu.sheets, hasLength(1));
        final sheet = menu.sheets.single;
        expect(sheet.name, 'Veg & Non-Veg');
        expect(menu.month, 10);
        expect(sheet.blockOf(15), <int>[1, 15, 29]);
        expect(
          sheet.itemsFor(29, Meal.breakfast).map((i) => i.name).toList(),
          <String>['Idli', 'Chutney'],
        );
        expect(sheet.instructions, <String>[
          'Carry your ID card',
          'No outside food',
        ]);
        expect(
          sheet.itemsFor(16, Meal.breakfast).map((i) => i.name).toList(),
          <String>['Dosa', 'Masala Dosa - 2 Pcs'],
        );
      },
    );

    test('resolves date variants, preserves quantities, and tags diet', () {
      final sheet = parseMessMenu([_table('M', _sampleRows())]).sheets.single;

      expect(sheet.itemsFor(1, Meal.lunch), const <MessItem>[
        MessItem('Aloo Mutter Curry'),
        MessItem('Rice'),
      ]);
      expect(sheet.itemsFor(15, Meal.lunch), const <MessItem>[
        MessItem('Chickpea Masala'),
        MessItem('Rice'),
      ]);
      expect(sheet.itemsFor(1, Meal.snacks), const <MessItem>[
        MessItem('Samosa (2)'),
      ]);
      expect(
        sheet.itemsFor(1, Meal.dinner).first,
        const MessItem('Chicken Curry', nonVeg: true),
      );
      expect(sheet.itemsFor(2, Meal.dinner), const <MessItem>[
        MessItem('Paneer'),
        MessItem('Fruit Custard'),
      ]);
      expect(resolveMessItem('Kheer (1)', 15, const <int>[1, 15, 29]), isNull);
      expect(
        resolveMessItem(
          'Boiled Peanuts with Onion/Tomato(12 )',
          12,
          const <int>[12, 26],
        ),
        const MessItem('Boiled Peanuts with Onion/Tomato'),
      );
      expect(
        resolveMessItem(
          'Boiled Peanuts with Onion/Tomato(12 )',
          26,
          const <int>[12, 26],
        ),
        isNull,
      );
    });

    test('refuses spreadsheets that are not mess menus', () {
      expect(
        () => parseMessMenu([
          _table('S', const <List<String>>[
            <String>['a', 'b'],
          ]),
        ]),
        throwsA(isA<MessMenuFormatException>()),
      );
    });

    test('weekday decides conflicting dates and fills the fortnight', () {
      // November 2026 starts on Sunday: 10 and 24 are Tuesdays, 25 Wednesday, 26 Thursday.
      const rows = <List<String>>[
        <String>['MESS MENU FOR THE MONTH OF NOVEMBER', '', '', '', ''],
        <String>['Day', 'Breakfast', 'Lunch', 'Snacks', 'Dinner'],
        <String>['Tue\n10, 25', 'Dosa', '', '', ''],
        <String>['Wed / 11, 26', 'Vada', '', '', ''],
        <String>['Thu      12, 26', 'Poori', '', '', ''],
      ];

      final sheet = parseMessMenu([
        _table('M', rows),
      ], year: 2026).sheets.single;

      expect(
        sheet.itemsFor(24, Meal.breakfast).map((i) => i.name),
        const <String>['Dosa'],
      );
      expect(
        sheet.itemsFor(25, Meal.breakfast).map((i) => i.name),
        const <String>['Vada'],
      );
      expect(
        sheet.itemsFor(26, Meal.breakfast).map((i) => i.name),
        const <String>['Poori'],
      );
      expect(sheet.blockOf(24), const <int>[10, 24]);

      // Without a year, dates stay as listed.
      final raw = parseMessMenu([_table('M', rows)]).sheets.single;
      expect(
        raw.itemsFor(25, Meal.breakfast).map((i) => i.name),
        const <String>['Dosa'],
      );
    });

    test(
      'infers menu year across year boundaries and picks preferred sheet',
      () {
        expect(messMenuYear(10, 'Menu October 2025', 2026, 11), 2025);
        expect(messMenuYear(1, 'Menu', 2026, 11), 2027);
        expect(messMenuYear(12, 'Menu', 2026, 2), 2025);
        expect(messMenuYear(null, 'Menu', 2026, 2), 2026);

        const sheets = <MessSheet>[
          MessSheet(
            name: 'Veg & Non-Veg',
            month: 11,
            days: <MessDay>[],
            instructions: <String>[],
          ),
          MessSheet(
            name: 'Special',
            month: 11,
            days: <MessDay>[],
            instructions: <String>[],
          ),
        ];
        expect(pickPreferredSheetIndex(sheets, null), 0);
        expect(pickPreferredSheetIndex(sheets.reversed.toList(), null), 1);
        expect(pickPreferredSheetIndex(sheets, 'Special'), 1);
        expect(pickPreferredSheetIndex(sheets, 'special mess'), 1);
        expect(pickPreferredSheetIndex(sheets, 'Hostel B'), 0);
      },
    );
  });

  group('decodeXlsxTables', () {
    test(
      'decodes sheets, shared strings, inline strings, and phonetic runs',
      () {
        final bytes = _buildMinimalXlsxBytes();
        final tables = decodeXlsxTables(bytes);
        final menu = readMessMenu(
          tables,
          documentName: 'November Menu.xlsx',
          now: DateTime(2026, 11, 10),
        );

        expect(menu.month, 11);
        expect(menu.year, 2026);
        expect(menu.sheets.map((s) => s.name), <String>[
          'Veg & Non-Veg',
          'Special',
        ]);

        final regular = menu.sheets[0];
        expect(regular.itemsFor(15, Meal.breakfast), const <MessItem>[
          MessItem('Shavige Bath'),
          MessItem('Egg Bhurji', nonVeg: true),
        ]);
        expect(regular.itemsFor(15, Meal.lunch), const <MessItem>[
          MessItem('White Rice'),
          MessItem('Curd'),
        ]);

        final special = menu.sheets[1];
        expect(special.itemsFor(29, Meal.breakfast), const <MessItem>[
          MessItem('Special Dosa'),
        ]);
      },
    );

    test('throws MessMenuFormatException on non-xlsx bytes', () {
      expect(
        () => decodeXlsxTables(Uint8List.fromList(utf8.encode('not a zip'))),
        throwsA(isA<MessMenuFormatException>()),
      );
    });
  });
}
