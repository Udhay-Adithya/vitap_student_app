import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vit_ap_student_app/features/mess_menu/model/mess_menu.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/mess_menu_parser.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/mess_menu_rules.dart';
import 'package:vit_ap_student_app/features/mess_menu/utils/xlsx_table_reader.dart';

part 'mess_menu_repository.g.dart';

@Riverpod(keepAlive: true)
MessMenuRepository messMenuRepository(Ref ref) => MessMenuRepository();

/// Outcome of loading the locally saved mess menu.
enum MessMenuLoadStatus { empty, loaded, expired }

/// Snapshot returned by [MessMenuRepository.loadSaved] and imports.
class MessMenuLoadResult {
  const MessMenuLoadResult._({
    required this.status,
    this.menu,
    this.fileName,
    this.selectedSheetIndex = 0,
    this.expiredMonth,
    this.expiredYear,
  });

  const MessMenuLoadResult.empty() : this._(status: MessMenuLoadStatus.empty);

  const MessMenuLoadResult.loaded({
    required MessMenu menu,
    required String fileName,
    required int selectedSheetIndex,
  }) : this._(
         status: MessMenuLoadStatus.loaded,
         menu: menu,
         fileName: fileName,
         selectedSheetIndex: selectedSheetIndex,
       );

  const MessMenuLoadResult.expired({required int? month, required int? year})
    : this._(
        status: MessMenuLoadStatus.expired,
        expiredMonth: month,
        expiredYear: year,
      );

  final MessMenuLoadStatus status;
  final MessMenu? menu;
  final String? fileName;
  final int selectedSheetIndex;
  final int? expiredMonth;
  final int? expiredYear;
}

/// Persists the student's uploaded `.xlsx` mess menu in app storage and keeps
/// lightweight metadata in [SharedPreferences].
class MessMenuRepository {
  MessMenuRepository({
    Future<Directory> Function()? directoryProvider,
    Future<SharedPreferences> Function()? prefsProvider,
    DateTime Function()? nowProvider,
  }) : _directoryProvider =
           directoryProvider ?? getApplicationDocumentsDirectory,
       _prefsProvider = prefsProvider ?? SharedPreferences.getInstance,
       _nowProvider = nowProvider ?? DateTime.now;

  static const String _subDir = 'mess_menu';
  static const String _storedFileName = 'menu.xlsx';
  static const String _fileNameKey = 'mess_menu_file_name';
  static const String _yearKey = 'mess_menu_year';
  static const String _sheetKey = 'mess_menu_sheet';

  final Future<Directory> Function() _directoryProvider;
  final Future<SharedPreferences> Function() _prefsProvider;
  final DateTime Function() _nowProvider;

  /// Reads the stored `.xlsx` menu if present, automatically clearing it once
  /// its month has ended.
  Future<MessMenuLoadResult> loadSaved() async {
    final prefs = await _prefsProvider();
    final file = await _menuFile(createDir: false);
    if (!await file.exists()) {
      await _clearFileMetadata(prefs);
      return const MessMenuLoadResult.empty();
    }

    final fileName = prefs.getString(_fileNameKey) ?? _storedFileName;
    final savedYear = prefs.getInt(_yearKey);
    final savedSheet = prefs.getString(_sheetKey);
    final now = _nowProvider();

    final MessMenu menu;
    try {
      final bytes = await file.readAsBytes();
      menu = await Isolate.run(
        () => _parseStoredBytes(bytes, fileName, savedYear, now),
      );
    } on Object {
      await clearMenu();
      return const MessMenuLoadResult.empty();
    }

    if (isMenuExpired(menu, now)) {
      await clearMenu();
      return MessMenuLoadResult.expired(month: menu.month, year: menu.year);
    }

    return MessMenuLoadResult.loaded(
      menu: menu,
      fileName: fileName,
      selectedSheetIndex: pickPreferredSheetIndex(menu.sheets, savedSheet),
    );
  }

  /// Validates and saves [bytes] as the active mess menu.
  ///
  /// Throws [MessMenuFormatException] if the file is not a valid mess menu, or
  /// [MessMenuExpiredException] if its month is already over and
  /// [allowExpired] is false.
  Future<MessMenuLoadResult> importXlsxBytes({
    required Uint8List bytes,
    required String fileName,
    bool allowExpired = false,
  }) async {
    final now = _nowProvider();
    final menu = await Isolate.run(
      () => _decodeAndReadMenu(bytes, fileName, now),
    );

    if (!allowExpired &&
        isMenuExpired(menu, now) &&
        menu.month != null &&
        menu.year != null) {
      throw MessMenuExpiredException(month: menu.month!, year: menu.year!);
    }

    final file = await _menuFile(createDir: true);
    await file.writeAsBytes(bytes, flush: true);

    final prefs = await _prefsProvider();
    await prefs.setString(_fileNameKey, fileName);
    if (menu.year != null) {
      await prefs.setInt(_yearKey, menu.year!);
    } else {
      await prefs.remove(_yearKey);
    }

    final savedSheet = prefs.getString(_sheetKey);
    return MessMenuLoadResult.loaded(
      menu: menu,
      fileName: fileName,
      selectedSheetIndex: pickPreferredSheetIndex(menu.sheets, savedSheet),
    );
  }

  /// Saves the student's preferred sheet (e.g. Regular vs Special) across opens
  /// and monthly menu replacements.
  Future<void> saveSelectedSheet(String sheetName) async {
    final prefs = await _prefsProvider();
    await prefs.setString(_sheetKey, sheetName);
  }

  /// Deletes the stored `.xlsx` file and file metadata, keeping the preferred
  /// sheet choice.
  Future<void> clearMenu() async {
    final prefs = await _prefsProvider();
    await _clearFileMetadata(prefs);
    final file = await _menuFile(createDir: false);
    if (await file.exists()) {
      await file.delete();
    }
  }

  Future<File> _menuFile({required bool createDir}) async {
    final docsDir = await _directoryProvider();
    final menuDir = Directory('${docsDir.path}/$_subDir');
    if (createDir && !await menuDir.exists()) {
      await menuDir.create(recursive: true);
    }
    return File('${menuDir.path}/$_storedFileName');
  }

  Future<void> _clearFileMetadata(SharedPreferences prefs) async {
    await prefs.remove(_fileNameKey);
    await prefs.remove(_yearKey);
  }
}

MessMenu _decodeAndReadMenu(Uint8List bytes, String fileName, DateTime now) {
  final tables = decodeXlsxTables(bytes);
  return readMessMenu(tables, documentName: fileName, now: now);
}

MessMenu _parseStoredBytes(
  Uint8List bytes,
  String fileName,
  int? savedYear,
  DateTime now,
) {
  final tables = decodeXlsxTables(bytes);
  if (savedYear != null) {
    return parseMessMenu(tables, year: savedYear);
  }
  return readMessMenu(tables, documentName: fileName, now: now);
}
