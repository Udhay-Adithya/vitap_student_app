import 'package:objectbox/objectbox.dart';
import 'package:vit_ap_student_app/features/home/model/general_outing_report.dart';

/// A vacation request as cached on the device.
///
/// VTOP sends vacations in the general outing record shape and every screen
/// works with [GeneralOutingReport], but the two lists are fetched and replaced
/// separately, so they need separate boxes. This entity exists only to give
/// vacations their own box; convert at the repository boundary.
@Entity()
class VacationReport {
  @Id()
  int id = 0;

  String serial;
  String registrationNumber;
  String placeOfVisit;
  String purposeOfVisit;
  String fromDate;
  String fromTime;
  String toDate;
  String toTime;
  String status;
  bool canDownload;
  String leaveId;

  VacationReport({
    required this.serial,
    required this.registrationNumber,
    required this.placeOfVisit,
    required this.purposeOfVisit,
    required this.fromDate,
    required this.fromTime,
    required this.toDate,
    required this.toTime,
    required this.status,
    required this.canDownload,
    required this.leaveId,
  });

  factory VacationReport.fromRecord(GeneralOutingReport record) =>
      VacationReport(
        serial: record.serial,
        registrationNumber: record.registrationNumber,
        placeOfVisit: record.placeOfVisit,
        purposeOfVisit: record.purposeOfVisit,
        fromDate: record.fromDate,
        fromTime: record.fromTime,
        toDate: record.toDate,
        toTime: record.toTime,
        status: record.status,
        canDownload: record.canDownload,
        leaveId: record.leaveId,
      );

  GeneralOutingReport toRecord() => GeneralOutingReport(
    serial: serial,
    registrationNumber: registrationNumber,
    placeOfVisit: placeOfVisit,
    purposeOfVisit: purposeOfVisit,
    fromDate: fromDate,
    fromTime: fromTime,
    toDate: toDate,
    toTime: toTime,
    status: status,
    canDownload: canDownload,
    leaveId: leaveId,
  );
}
