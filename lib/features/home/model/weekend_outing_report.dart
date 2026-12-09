import 'dart:convert';

import 'package:json_annotation/json_annotation.dart';
import 'package:objectbox/objectbox.dart';

part 'weekend_outing_report.g.dart';

List<WeekendOutingReport> weekendOutingReportFromJson(String str) =>
    List<WeekendOutingReport>.from(
      (json.decode(str) as List<dynamic>).map(
        (dynamic x) => WeekendOutingReport.fromJson(x as Map<String, dynamic>),
      ),
    );

String weekendOutingReportToJson(List<WeekendOutingReport> data) =>
    json.encode(List<dynamic>.from(data.map((x) => x.toJson())));

@Entity()
@JsonSerializable()
class WeekendOutingReport {
  @Id()
  int? id;

  @JsonKey(name: 'serial')
  final String serial;
  @JsonKey(name: 'registration_number')
  final String registrationNumber;
  @JsonKey(name: 'hostel_block')
  final String hostelBlock;
  @JsonKey(name: 'room_number')
  final String roomNumber;
  @JsonKey(name: 'place_of_visit')
  final String placeOfVisit;
  @JsonKey(name: 'purpose_of_visit')
  final String purposeOfVisit;
  @JsonKey(name: 'time')
  final String time;
  @JsonKey(name: 'contact_number', defaultValue: '')
  final String contactNumber;
  @JsonKey(name: 'parent_contact_number', defaultValue: '')
  final String parentContactNumber;
  @JsonKey(name: 'date')
  @Property(type: PropertyType.date)
  final DateTime date;
  @JsonKey(name: 'booking_id', defaultValue: '')
  final String bookingId;
  @JsonKey(name: 'status')
  final String status;
  @JsonKey(name: 'can_download')
  final bool canDownload;

  /// Whether VTOP still offers to withdraw this request, which it does only
  /// until the warden acts.
  ///
  /// Not stored: a cached row could long since have been approved, so it
  /// never offers delete; the fetch that follows brings it back.
  @Transient()
  @JsonKey(name: 'can_delete', defaultValue: false)
  final bool canDelete;

  WeekendOutingReport({
    this.id,
    required this.serial,
    required this.registrationNumber,
    required this.hostelBlock,
    required this.roomNumber,
    required this.placeOfVisit,
    required this.purposeOfVisit,
    required this.time,
    this.contactNumber = '',
    this.parentContactNumber = '',
    required this.date,
    this.bookingId = '',
    required this.status,
    required this.canDownload,
    this.canDelete = false,
  });

  factory WeekendOutingReport.fromJson(Map<String, dynamic> json) =>
      _$WeekendOutingReportFromJson(json);

  Map<String, dynamic> toJson() => _$WeekendOutingReportToJson(this);
}
