/// Tab names for course categories, shared by every page that splits courses
/// into Theory / Lab / Project tabs.
abstract final class CourseCategories {
  static const String theory = 'Theory';
  static const String lab = 'Lab';
  static const String project = 'Project';
  static const String other = 'Other';
}

/// The kinds of course VTOP reports, however it spells them.
enum CourseTypeFamily {
  theory(CourseCategories.theory),
  lab(CourseCategories.lab),
  project(CourseCategories.project),
  unknown(CourseCategories.other);

  const CourseTypeFamily(this.label);

  /// The name used for tabs and empty states.
  final String label;
}

/// Maps VTOP's several spellings of a course type onto one family.
///
/// Timetable rows use codes such as `ETH` / `ELA`, attendance rows carry both a
/// code and a description such as `Embedded Lab`, marks use descriptions, and
/// bundled demo data spells them out as `Theory` / `Lab`. Matching on the
/// family keeps an embedded theory class from being read as its embedded lab.
CourseTypeFamily courseTypeFamily(String? raw) {
  final String key = (raw ?? '').toLowerCase().replaceAll(
    RegExp('[^a-z0-9]'),
    '',
  );

  switch (key) {
    case 'eth':
    case 'th':
    case 'theory':
    case 'theoryonly':
    case 'embeddedtheory':
      return CourseTypeFamily.theory;
    case 'ela':
    case 'lo':
    case 'lab':
    case 'labs':
    case 'labonly':
    case 'embeddedlab':
      return CourseTypeFamily.lab;
    case 'epj':
    case 'pj':
    case 'pjt':
    case 'project':
    case 'projectonly':
    case 'embeddedproject':
      return CourseTypeFamily.project;
  }

  // Longer descriptions VTOP may add, such as "Embedded Theory and Lab".
  if (key.contains('theory')) return CourseTypeFamily.theory;
  if (key.contains('lab')) return CourseTypeFamily.lab;
  if (key.contains('project')) return CourseTypeFamily.project;
  return CourseTypeFamily.unknown;
}

/// Tab categories for a list of course types, used by the attendance, marks
/// and assignment pages.
class CourseTypeHelper {
  static const String theory = CourseCategories.theory;
  static const String lab = CourseCategories.lab;
  static const String project = CourseCategories.project;

  /// The tab a course type belongs to. A type no family recognises keeps its
  /// own name, so it still gets a tab instead of disappearing.
  static String getCourseCategory(String courseType) {
    final CourseTypeFamily family = courseTypeFamily(courseType);
    return family == CourseTypeFamily.unknown ? courseType : family.label;
  }

  /// Unique categories in a stable order: Theory, Lab, Project, then the rest
  /// alphabetically.
  static List<String> getUniqueCourseCategories(List<String> courseTypes) {
    final Set<String> categories = courseTypes.map(getCourseCategory).toSet();
    final List<String> known = const [
      theory,
      lab,
      project,
    ].where(categories.contains).toList();
    final List<String> others = categories.difference(known.toSet()).toList()
      ..sort();
    return [...known, ...others];
  }

  static bool matchesCategory(String courseType, String category) =>
      getCourseCategory(courseType) == category;
}
