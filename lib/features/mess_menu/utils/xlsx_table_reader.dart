// Ported from vitap-mate Spreadsheet.kt (MIT License, https://github.com/itsAster0/vitap-mate).

import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:xml/xml.dart';

const String _officeRelationshipsNs =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';

/// Decodes an `.xlsx` / `.xlsm` byte buffer into worksheet tables in workbook
/// order. Empty cells and the covered cells of merged ranges become `''`.
///
/// Throws [MessMenuFormatException] when [bytes] is not a readable `.xlsx`.
List<MessTable> decodeXlsxTables(Uint8List bytes) {
  final Archive archive;
  try {
    archive = ZipDecoder().decodeBytes(bytes);
  } on Object {
    throw const MessMenuFormatException('Not an .xlsx spreadsheet.');
  }

  final filesByPath = <String, ArchiveFile>{};
  final filesByLowerPath = <String, ArchiveFile>{};
  for (final file in archive.files) {
    if (!file.isFile) continue;
    final normalized = _normalizeZipPath(file.name);
    filesByPath[normalized] = file;
    filesByLowerPath[normalized.toLowerCase()] = file;
  }

  XmlDocument? readXml(String path) {
    final normalized = _normalizeZipPath(path);
    final entry =
        filesByPath[normalized] ?? filesByLowerPath[normalized.toLowerCase()];
    if (entry == null) return null;
    final data = entry.readBytes();
    if (data == null) return null;
    try {
      return XmlDocument.parse(utf8.decode(data, allowMalformed: true));
    } on Object {
      throw const MessMenuFormatException('Not an .xlsx spreadsheet.');
    }
  }

  final sharedStrings = <String>[];
  final stringsDoc = readXml('xl/sharedStrings.xml');
  if (stringsDoc != null) {
    for (final si in stringsDoc.findAllElements('si', namespaceUri: '*')) {
      sharedStrings.add(_collectTextNodes(si));
    }
  }

  final relsDoc = readXml('xl/_rels/workbook.xml.rels');
  final targetsByRelId = <String, String>{};
  if (relsDoc != null) {
    for (final rel in relsDoc.findAllElements(
      'Relationship',
      namespaceUri: '*',
    )) {
      final id = rel.getAttribute('Id');
      final target = rel.getAttribute('Target');
      if (id != null && target != null) {
        targetsByRelId[id] = _resolveWorkbookTarget(target);
      }
    }
  }

  final workbookDoc = readXml('xl/workbook.xml');
  if (workbookDoc == null) {
    throw const MessMenuFormatException('Not an .xlsx spreadsheet.');
  }

  final sheetDefs = <(String name, String path)>[];
  for (final sheet in workbookDoc.findAllElements('sheet', namespaceUri: '*')) {
    final name = sheet.getAttribute('name') ?? '';
    final relId =
        sheet.getAttribute('r:id') ??
        sheet.getAttribute('id', namespaceUri: _officeRelationshipsNs) ??
        sheet.getAttribute('id', namespaceUri: '*');
    final targetPath = relId == null ? null : targetsByRelId[relId];
    if (targetPath != null) {
      sheetDefs.add((name, targetPath));
    }
  }

  if (sheetDefs.isEmpty) {
    throw const MessMenuFormatException('Not an .xlsx spreadsheet.');
  }

  final tables = <MessTable>[];
  for (final (name, path) in sheetDefs) {
    final sheetDoc = readXml(path);
    if (sheetDoc == null) {
      tables.add(MessTable(name: name, rows: const <List<String>>[]));
      continue;
    }
    tables.add(
      MessTable(name: name, rows: _parseSheetRows(sheetDoc, sharedStrings)),
    );
  }
  return tables;
}

List<List<String>> _parseSheetRows(
  XmlDocument sheetDoc,
  List<String> sharedStrings,
) {
  final cells = <int, Map<int, String>>{};
  var maxRow = -1;
  var maxCol = -1;

  final rows = sheetDoc.findAllElements('row', namespaceUri: '*');
  var fallbackRow = 0;
  for (final row in rows) {
    final rAttr = int.tryParse(row.getAttribute('r') ?? '');
    final rowIndex = rAttr != null ? rAttr - 1 : fallbackRow;
    fallbackRow++;
    if (rowIndex < 0) continue;

    var fallbackCol = 0;
    for (final cell in row.findElements('c', namespaceUri: '*')) {
      final ref = cell.getAttribute('r');
      final colIndex = (ref != null && ref.isNotEmpty)
          ? (_columnOf(ref) ?? fallbackCol)
          : fallbackCol;
      fallbackCol++;
      if (colIndex < 0) continue;

      final type = cell.getAttribute('t');
      final text = _resolveCellText(cell, type, sharedStrings);
      if (text.isNotEmpty) {
        (cells[rowIndex] ??= <int, String>{})[colIndex] = text;
        maxRow = math.max(maxRow, rowIndex);
        maxCol = math.max(maxCol, colIndex);
      }
    }
  }

  if (cells.isEmpty || maxRow < 0 || maxCol < 0) {
    return const <List<String>>[];
  }

  final width = maxCol + 1;
  return List<List<String>>.generate(
    maxRow + 1,
    (r) => List<String>.generate(
      width,
      (c) => cells[r]?[c] ?? '',
      growable: false,
    ),
    growable: false,
  );
}

String _resolveCellText(
  XmlElement cell,
  String? type,
  List<String> sharedStrings,
) {
  if (type == 'inlineStr') {
    return _collectTextNodes(cell);
  }
  final v = cell.findElements('v', namespaceUri: '*').firstOrNull;
  final raw = v?.innerText ?? _collectTextNodes(cell);
  switch (type) {
    case 's':
      final index = int.tryParse(raw.trim());
      if (index == null || index < 0 || index >= sharedStrings.length) {
        return '';
      }
      return sharedStrings[index];
    case 'b':
      return raw.trim() == '1' ? 'TRUE' : 'FALSE';
    case 'str':
    case 'e':
      return raw;
    default:
      return raw.endsWith('.0') ? raw.substring(0, raw.length - 2) : raw;
  }
}

/// Joins `<t>` descendant text while skipping phonetic reading aids (`<rPh>`).
String _collectTextNodes(XmlElement parent) {
  final buffer = StringBuffer();
  for (final t in parent.findAllElements('t', namespaceUri: '*')) {
    if (t.parentElement?.name.local == 'rPh') continue;
    buffer.write(t.innerText);
  }
  return buffer.toString();
}

String _normalizeZipPath(String path) =>
    path.replaceAll('\\', '/').replaceFirst(RegExp(r'^/+'), '');

String _resolveWorkbookTarget(String target) {
  final cleaned = target.replaceAll('\\', '/');
  if (cleaned.startsWith('/xl/')) {
    return cleaned.substring(1);
  }
  if (cleaned.startsWith('/')) {
    return cleaned.substring(1);
  }
  if (cleaned.startsWith('xl/')) {
    return cleaned;
  }
  return 'xl/$cleaned';
}

/// Converts `"AB12"` to zero-based column index `27`, or null when invalid.
int? _columnOf(String ref) {
  var result = 0;
  var hasLetters = false;
  for (var i = 0; i < ref.length; i++) {
    final code = ref.codeUnitAt(i);
    final upper = (code >= 97 && code <= 122) ? code - 32 : code;
    if (upper >= 65 && upper <= 90) {
      hasLetters = true;
      result = result * 26 + (upper - 65 + 1);
    } else {
      break;
    }
  }
  return hasLetters ? result - 1 : null;
}
