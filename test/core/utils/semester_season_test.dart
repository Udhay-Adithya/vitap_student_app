import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/utils/semester_season.dart';

void main() {
  group('semesterSeasonFromName', () {
    /// The two seasons VTOP actually names, so the sheet can give them the
    /// leaf and snowflake icons rather than the neutral fallback.
    test('reads the common seasons from their VTOP names', () {
      expect(
        semesterSeasonFromName('Fall Semester 2026-27'),
        SemesterSeason.fall,
      );
      expect(
        semesterSeasonFromName('Winter Semester 2026-27'),
        SemesterSeason.winter,
      );
    });

    test('ignores case', () {
      expect(
        semesterSeasonFromName('FALL SEMESTER 2025-26'),
        SemesterSeason.fall,
      );
      expect(
        semesterSeasonFromName('winter semester 2025-26'),
        SemesterSeason.winter,
      );
    });

    /// Matching is on whole words, so a name that only contains the letters
    /// still gets the neutral icon instead of a misleading season.
    test('does not match a season inside another word', () {
      expect(semesterSeasonFromName('Fallacy Semester'), SemesterSeason.other);
      expect(
        semesterSeasonFromName('Wintering Semester'),
        SemesterSeason.other,
      );
    });

    test('falls back to other for every unknown name', () {
      expect(
        semesterSeasonFromName('Summer Semester 2026-27'),
        SemesterSeason.other,
      );
      expect(semesterSeasonFromName(''), SemesterSeason.other);
    });
  });
}
