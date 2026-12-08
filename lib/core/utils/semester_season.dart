/// The season a semester belongs to, as used to pick its icon.
enum SemesterSeason { fall, winter, other }

/// Reads the season from VTOP's semester name.
///
/// Names look like "Fall Semester 2026-27" or "Winter Semester 2026-27". The
/// match is on whole words only, so a name that merely contains the letters
/// (for example "Fallacy") is not treated as fall.
SemesterSeason semesterSeasonFromName(String name) {
  final words = name.toLowerCase().split(RegExp(r'[^a-z]+'));
  if (words.contains('fall')) return SemesterSeason.fall;
  if (words.contains('winter')) return SemesterSeason.winter;
  return SemesterSeason.other;
}
