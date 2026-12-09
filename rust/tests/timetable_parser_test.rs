use lib_vtop::api::vtop::parser::timetable_parser::parse_timetable;

/// A trimmed slice of a real Fall 2026-27 VTOP timetable page, kept inline so the
/// test carries no external fixture (and never bloats the shared library).
///
/// It preserves the exact grid layout that exposed the bug:
///   * the course tbody has the CSE4007 Embedded Theory + Embedded Lab rows,
///   * the grid tbody has all four header rows (THEORY Start/End, LAB Start/End)
///     at full width so column indices line up like the real page, plus the FRI
///     THEORY/LAB day pair.
///
/// The theory rows and lab rows carry DIFFERENT timings, so a lab slot that reads
/// its time from the theory row lands on a "-" / wrong value — the exact defect.
fn sample_html() -> String {
    r#"<!DOCTYPE html><html><body><table>
  <tbody>
    <tr><td>2</td><td>General (Semester)</td><td>CSE4007 - Digital Image Processing ( Embedded Theory )</td><td>3 0 0 0 3.0</td><td>-</td><td>Regular</td><td>AP2026272000042</td><td><p>A1+TA1 - </p><p>G17-AB-2</p></td><td>Sucharitha M - SENSE</td></tr>
    <tr><td>3</td><td>General (Semester)</td><td>CSE4007 - Digital Image Processing ( Embedded Lab )</td><td>0 0 2 0 1.0</td><td>-</td><td>Regular</td><td>AP2026272000235</td><td><p>L23+L24 - </p><p>114-AB-2</p></td><td>Sucharitha M - SENSE</td></tr>
  </tbody>
  <tbody>
    <tr><td>THEORY</td><td>Start</td><td>08:00</td><td>09:00</td><td>09:01</td><td>10:00</td><td>10:01</td><td>11:00</td><td>11:01</td><td>12:00</td><td>12:01</td><td>-</td><td>Lunch</td><td>14:00</td><td>14:01</td><td>15:00</td><td>15:01</td><td>16:00</td><td>16:01</td><td>17:00</td><td>17:01</td><td>18:00</td><td>-</td></tr>
    <tr><td>End</td><td>08:50</td><td>09:50</td><td>09:51</td><td>10:50</td><td>10:51</td><td>11:50</td><td>11:51</td><td>12:50</td><td>12:51</td><td>-</td><td>Lunch</td><td>14:50</td><td>14:51</td><td>15:50</td><td>15:51</td><td>16:50</td><td>16:51</td><td>17:50</td><td>17:51</td><td>18:50</td><td>-</td></tr>
    <tr><td>LAB</td><td>Start</td><td>08:00</td><td>08:50</td><td>08:51</td><td>09:50</td><td>09:51</td><td>10:40</td><td>10:41</td><td>11:40</td><td>11:41</td><td>12:30</td><td>Lunch</td><td>14:00</td><td>14:01</td><td>14:50</td><td>14:51</td><td>15:50</td><td>15:51</td><td>16:40</td><td>16:41</td><td>17:40</td><td>18:30</td></tr>
    <tr><td>End</td><td>08:50</td><td>09:40</td><td>09:41</td><td>10:40</td><td>10:41</td><td>11:30</td><td>11:31</td><td>12:30</td><td>12:31</td><td>13:10</td><td>Lunch</td><td>14:50</td><td>14:51</td><td>15:40</td><td>15:41</td><td>16:40</td><td>16:41</td><td>17:30</td><td>17:31</td><td>18:30</td><td>19:10</td></tr>
    <tr><td>FRI</td><td>THEORY</td><td>TCC1</td><td>TB1</td><td>-</td><td>TA1-CSE4007-ETH-G17-AB-2-ALL</td><td>-</td><td>F1</td><td>-</td><td>TE1</td><td>SD2</td><td>-</td><td>Lunch</td><td>C2</td><td>-</td><td>TB2</td><td>-</td><td>TA2</td><td>-</td><td>F2</td><td>-</td><td>TEE2</td><td>-</td></tr>
    <tr><td>LAB</td><td>L19</td><td>L20</td><td>--</td><td>L21</td><td>--</td><td>L22</td><td>--</td><td>L23-CSE4007-ELA-114-AB-2-ALL</td><td>--</td><td>L24-CSE4007-ELA-114-AB-2-ALL</td><td>Lunch</td><td>L49</td><td>--</td><td>L50</td><td>--</td><td>L51</td><td>--</td><td>L52</td><td>--</td><td>L53</td><td>L54</td></tr>
  </tbody>
</table></body></html>"#
    .to_string()
}

#[test]
fn theory_and_lab_slots_use_their_own_timings() {
    let tt = parse_timetable(sample_html());

    let friday = &tt.friday;
    assert_eq!(
        friday.len(),
        2,
        "expected one theory + one lab class on Friday"
    );

    // Theory class TA1 (grid column 4) -> theory timings 10:00 / 10:50.
    let theory = friday
        .iter()
        .find(|c| c.course_type == "ETH")
        .expect("theory class missing");
    assert_eq!(theory.start_time, "10:00");
    assert_eq!(theory.end_time, "10:50");

    // Lab class L23+L24 (grid columns 8 & 10) -> LAB timings 11:40 / 13:10.
    // Before the fix this reused the theory row (12:00 / "-") and produced the
    // broken "-" / "-" class shown on the home screen.
    let lab = friday
        .iter()
        .find(|c| c.course_type == "ELA")
        .expect("lab class missing");
    assert_eq!(lab.start_time, "11:40");
    assert_eq!(lab.end_time, "13:10");
    assert_ne!(lab.start_time, "-");
    assert_ne!(lab.end_time, "-");

    // The two consecutive lab periods collapse into a single class...
    assert_eq!(lab.slot, "L23+L24 -");
    // ...and the slot string carries no stray newline from the multi-line cell.
    assert!(
        !lab.slot.contains('\n'),
        "slot should not contain a newline"
    );
    assert_eq!(lab.venue, "114-AB-2");
    assert_eq!(lab.faculty, "Sucharitha M");
}

/// The weekly grid of [`sample_html`], as its own table without a `<tbody>`,
/// the way the live page serves it.
fn grid_table() -> &'static str {
    r#"<table id="timeTableStyle">
    <tr><td>THEORY</td><td>Start</td><td>08:00</td><td>09:00</td><td>09:01</td><td>10:00</td><td>10:01</td><td>11:00</td><td>11:01</td><td>12:00</td><td>12:01</td><td>-</td><td>Lunch</td><td>14:00</td><td>14:01</td><td>15:00</td><td>15:01</td><td>16:00</td><td>16:01</td><td>17:00</td><td>17:01</td><td>18:00</td><td>-</td></tr>
    <tr><td>End</td><td>08:50</td><td>09:50</td><td>09:51</td><td>10:50</td><td>10:51</td><td>11:50</td><td>11:51</td><td>12:50</td><td>12:51</td><td>-</td><td>Lunch</td><td>14:50</td><td>14:51</td><td>15:50</td><td>15:51</td><td>16:50</td><td>16:51</td><td>17:50</td><td>17:51</td><td>18:50</td><td>-</td></tr>
    <tr><td>LAB</td><td>Start</td><td>08:00</td><td>08:50</td><td>08:51</td><td>09:50</td><td>09:51</td><td>10:40</td><td>10:41</td><td>11:40</td><td>11:41</td><td>12:30</td><td>Lunch</td><td>14:00</td><td>14:01</td><td>14:50</td><td>14:51</td><td>15:50</td><td>15:51</td><td>16:40</td><td>16:41</td><td>17:40</td><td>18:30</td></tr>
    <tr><td>End</td><td>08:50</td><td>09:40</td><td>09:41</td><td>10:40</td><td>10:41</td><td>11:30</td><td>11:31</td><td>12:30</td><td>12:31</td><td>13:10</td><td>Lunch</td><td>14:50</td><td>14:51</td><td>15:40</td><td>15:41</td><td>16:40</td><td>16:41</td><td>17:30</td><td>17:31</td><td>18:30</td><td>19:10</td></tr>
    <tr><td>FRI</td><td>THEORY</td><td>TCC1</td><td>TB1</td><td>-</td><td>TA1-CSE4007-ETH-G17-AB-2-ALL</td><td>-</td><td>F1</td><td>-</td><td>TE1</td><td>SD2</td><td>-</td><td>Lunch</td><td>C2</td><td>-</td><td>TB2</td><td>-</td><td>TA2</td><td>-</td><td>F2</td><td>-</td><td>TEE2</td><td>-</td></tr>
    <tr><td>LAB</td><td>L19</td><td>L20</td><td>--</td><td>L21</td><td>--</td><td>L22</td><td>--</td><td>L23-CSE4007-ELA-114-AB-2-ALL</td><td>--</td><td>L24-CSE4007-ELA-114-AB-2-ALL</td><td>Lunch</td><td>L49</td><td>--</td><td>L50</td><td>--</td><td>L51</td><td>--</td><td>L52</td><td>--</td><td>L53</td><td>L54</td></tr>
</table>"#
}

/// One course-list cell in the Fall 2026-27 markup, keyed by its header.
fn course_cell(header: &str, theory: bool) -> String {
    let (kind, nbr, slot, venue) = if theory {
        ("Embedded Theory", "AP2026272000042", "A1+TA1", "G17-AB-2")
    } else {
        ("Embedded Lab", "AP2026272000235", "L23+L24", "114-AB-2")
    };
    match header {
        "Select" => r#"<input type="checkbox" class="tt-chk" checked="checked" disabled="disabled" />"#.to_string(),
        "Sl.No" => if theory { "2" } else { "3" }.to_string(),
        "Class Group" => "General (Semester)".to_string(),
        "Course" => format!(
            "<div>CSE4007 - Digital Image Processing</div>\n\t\t<div style=\"font-weight: bolder;\">\n\t\t\t( {kind} )\n\t\t</div>"
        ),
        "Course Option" => "<div>Regular</div>".to_string(),
        "Class Nbr" => nbr.to_string(),
        "Slot - Venue" => format!(
            "<div>{slot} - </div>\n\t\t<div style=\"font-weight: bolder;\">{venue}</div>"
        ),
        "Faculty Details" => {
            "<div>Test Faculty - </div><div style=\"font-weight: bolder;\">SCOPE</div>".to_string()
        }
        _ => "-".to_string(),
    }
}

/// The page as VTOP serves it since Fall 2026-27: a `<thead>` naming the
/// columns, a checkbox column first, and each cell's parts in `<div>`s.
fn current_layout_html(headers: &[&str]) -> String {
    let header_row: String = headers
        .iter()
        .map(|h| format!("<th>{}</th>", h.replace(" - ", " - <br />")))
        .collect();
    let row = |theory: bool| -> String {
        let cells: String = headers
            .iter()
            .map(|h| format!("<td class=\"tt-c\">{}</td>", course_cell(h, theory)))
            .collect();
        format!("<tr>{cells}</tr>")
    };
    format!(
        "<!DOCTYPE html><html><body><table class=\"tt-table\"><thead><tr>{header_row}</tr></thead><tbody>{}{}</tbody></table>{}</body></html>",
        row(true),
        row(false),
        grid_table()
    )
}

const CURRENT_HEADERS: [&str; 13] = [
    "Select",
    "Sl.No",
    "Class Group",
    "Course",
    "L T P J C",
    "Category",
    "Course Option",
    "Class Nbr",
    "Slot - Venue",
    "Faculty Details",
    "Registered / Updated Date & Time",
    "Attendance Date - Type",
    "Status & Ref No",
];

fn assert_course_details(html: String) {
    let tt = parse_timetable(html);
    let theory = tt
        .friday
        .iter()
        .find(|c| c.course_type == "ETH")
        .expect("theory class missing");
    let lab = tt
        .friday
        .iter()
        .find(|c| c.course_type == "ELA")
        .expect("lab class missing");

    for class in [theory, lab] {
        assert_eq!(class.course_name, "Digital Image Processing");
        assert_eq!(class.faculty, "Test Faculty");
    }
    assert_eq!(theory.slot, "A1+TA1 -");
    assert_eq!(theory.venue, "G17-AB-2");
    assert_eq!(lab.slot, "L23+L24 -");
    assert_eq!(lab.venue, "114-AB-2");
}

/// The bug this locks down (#181): VTOP added a checkbox column at the start of
/// the course list, so every fixed column index read its left neighbour and
/// each class lost its name and faculty.
#[test]
fn reads_the_course_list_with_the_checkbox_column() {
    assert_course_details(current_layout_html(&CURRENT_HEADERS));
}

/// Columns come from the header row, so a reordered table still resolves.
#[test]
fn finds_course_list_columns_by_header() {
    let mut headers = CURRENT_HEADERS;
    headers.swap(7, 9); // Faculty Details before Class Nbr
    headers.swap(3, 5); // Category before Course
    assert_course_details(current_layout_html(&headers));
}

/// Without a header row the old positions apply, moved one along when a row
/// starts with the checkbox.
#[test]
fn falls_back_to_shifted_positions_without_headers() {
    let html = current_layout_html(&CURRENT_HEADERS).replace(
        &format!(
            "<thead><tr>{}</tr></thead>",
            CURRENT_HEADERS
                .iter()
                .map(|h| format!("<th>{}</th>", h.replace(" - ", " - <br />")))
                .collect::<String>()
        ),
        "",
    );
    assert!(!html.contains("<th>"));
    assert_course_details(html);
}
