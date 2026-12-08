import 'package:flutter_test/flutter_test.dart';
import 'package:vit_ap_student_app/core/utils/course_type.dart';

void main() {
  group('courseTypeFamily', () {
    test('reads the codes VTOP uses in timetable and attendance rows', () {
      expect(courseTypeFamily('ETH'), CourseTypeFamily.theory);
      expect(courseTypeFamily('TH'), CourseTypeFamily.theory);
      expect(courseTypeFamily('ELA'), CourseTypeFamily.lab);
      expect(courseTypeFamily('LO'), CourseTypeFamily.lab);
      expect(courseTypeFamily('EPJ'), CourseTypeFamily.project);
    });

    test('reads descriptions regardless of case and spacing', () {
      expect(courseTypeFamily('Embedded Theory'), CourseTypeFamily.theory);
      expect(courseTypeFamily('embedded lab'), CourseTypeFamily.lab);
      expect(courseTypeFamily('Theory Only'), CourseTypeFamily.theory);
      expect(courseTypeFamily('Lab Only'), CourseTypeFamily.lab);
    });

    test('is unknown for empty or unrecognised types', () {
      expect(courseTypeFamily(null), CourseTypeFamily.unknown);
      expect(courseTypeFamily(''), CourseTypeFamily.unknown);
      expect(courseTypeFamily('Seminar'), CourseTypeFamily.unknown);
    });
  });

  group('CourseTypeHelper', () {
    test('maps codes and descriptions onto the same tab', () {
      expect(
        CourseTypeHelper.getCourseCategory('ETH'),
        CourseCategories.theory,
      );
      expect(
        CourseTypeHelper.getCourseCategory('Embedded Theory'),
        CourseCategories.theory,
      );
      expect(CourseTypeHelper.getCourseCategory('ELA'), CourseCategories.lab);
    });

    // An unrecognised type keeps its own name, so those courses still get a
    // tab instead of vanishing from the page.
    test('keeps an unrecognised type as its own tab', () {
      expect(CourseTypeHelper.getCourseCategory('Seminar'), 'Seminar');
    });

    test('orders tabs theory, lab, project, then the rest alphabetically', () {
      expect(
        CourseTypeHelper.getUniqueCourseCategories([
          'Seminar',
          'ELA',
          'Embedded Project',
          'ETH',
          'Internship',
          'Embedded Lab',
        ]),
        [
          CourseCategories.theory,
          CourseCategories.lab,
          CourseCategories.project,
          'Internship',
          'Seminar',
        ],
      );
    });

    // The attendance page used to filter with `contains('Lab')`, which also
    // caught a type like "Embedded Theory and Lab" under the lab tab.
    test('matches a course to exactly one tab', () {
      expect(
        CourseTypeHelper.matchesCategory('Embedded Lab', CourseCategories.lab),
        isTrue,
      );
      expect(
        CourseTypeHelper.matchesCategory('ETH', CourseCategories.lab),
        isFalse,
      );
    });
  });
}
