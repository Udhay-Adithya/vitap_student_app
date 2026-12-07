/// The two requests VTOP serves from its "General/Vacation Outing" menu.
///
/// They share a form and a history table and differ in their limits (see
/// `outing_rules.dart`) and in the VTOP endpoints the Rust client calls.
enum LeaveKind {
  general,
  vacation;

  /// The noun used in titles and confirmations.
  String get label => switch (this) {
    LeaveKind.general => 'General outing',
    LeaveKind.vacation => 'Vacation',
  };

  String get historyTitle => switch (this) {
    LeaveKind.general => 'General Outing History',
    LeaveKind.vacation => 'Vacation History',
  };

  /// Stable id for analytics and review-prompt sources.
  String get key => switch (this) {
    LeaveKind.general => 'general_outing',
    LeaveKind.vacation => 'vacation',
  };
}
