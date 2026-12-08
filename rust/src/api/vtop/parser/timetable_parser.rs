use scraper::{ElementRef, Html, Selector};
use serde;
use std::collections::HashMap;

use super::super::types::*;

pub fn parse_timetable(html: String) -> Timetable {
    parse_timetable_direct(html)
}

fn parse_timetable_direct(html: String) -> Timetable {
    #[derive(serde::Serialize, serde::Deserialize)]
    struct Timing {
        serial: String,
        start_time: String,
        end_time: String,
    }

    #[derive(Debug, Clone)]
    struct RawSlot {
        serial: String,
        day: String,
        slot: String,
        course_code: String,
        course_type: String,
        room_no: String,
        block: String,
        start_time: String,
        end_time: String,
        name: String,
        class_nbr: String,
        is_lab: bool,
    }

    let mut weekly_timetable = Timetable {
        monday: Vec::new(),
        tuesday: Vec::new(),
        wednesday: Vec::new(),
        thursday: Vec::new(),
        friday: Vec::new(),
        saturday: Vec::new(),
        sunday: Vec::new(),
    };

    let mut classname_code: HashMap<String, String> = HashMap::new();
    let mut faculty_code: HashMap<String, String> = HashMap::new();
    let mut course_to_class_nbr: HashMap<String, String> = HashMap::new();
    let mut course_to_slot_venue: HashMap<String, (String, String)> = HashMap::new(); // Maps course_key to (slot, venue)
    let document = Html::parse_document(&html);
    let rows_selector = Selector::parse("tr").unwrap();
    let mut raw_slots: Vec<RawSlot> = Vec::new();
    // Theory classes and lab classes have their own timing rows in the grid.
    // Rows 0/1 hold the theory Start/End timings; rows 2/3 hold the lab Start/End
    // timings. Column indices are shared between the theory and lab rows.
    let mut theory_timings: Vec<Timing> = Vec::new();
    let mut lab_timings: Vec<Timing> = Vec::new();
    let mut count_for_offset = 0;
    let table_selector = Selector::parse("tbody").unwrap();
    let mut table = document.select(&table_selector);
    let mut day = "".to_string();

    // First pass: the course list, for names, class numbers, slots, venues and
    // faculty. Columns are found by their headers because VTOP has shifted them
    // before: a checkbox column added at the start moved every one of them.
    let header_columns = document
        .select(&Selector::parse("table").unwrap())
        .next()
        .and_then(|first_table| {
            let headers: Vec<String> = first_table
                .select(&Selector::parse("th").unwrap())
                .map(|th| collapsed_text(&th).to_lowercase())
                .collect();
            CourseColumns::from_headers(&headers)
        });

    if let Some(document) = table.next() {
        for row in document.select(&rows_selector) {
            let cells: Vec<_> = row.select(&Selector::parse("td").unwrap()).collect();
            let columns = header_columns.unwrap_or_else(|| CourseColumns::legacy_for(&cells));
            if cells.len() <= columns.last_index() {
                continue;
            }

            let class_nbr = collapsed_text(&cells[columns.class_nbr]);
            let cname = collapsed_text(&cells[columns.course]);
            let tep = cname
                .split(" - ")
                .filter(|k| !k.is_empty())
                .collect::<Vec<_>>();
            if tep.len() > 1 {
                let code = tep[0].trim().to_string();
                // Everything after the code, minus the "( Embedded Theory )" suffix.
                let name_parts = tep[1..].join(" - ");
                let name = name_parts
                    .split_once("(")
                    .unwrap_or((&name_parts, ""))
                    .0
                    .trim()
                    .to_string();
                if !classname_code.contains_key(&code) {
                    classname_code.insert(code.clone(), name);
                }

                let course_type = course_type_code(&cname);

                if !class_nbr.is_empty() {
                    let course_key = format!("{}_{}", code, course_type);
                    course_to_class_nbr.insert(course_key.clone(), class_nbr.clone());

                    // "SLOT -" and "VENUE" sit in two blocks of the same cell.
                    let parts = cell_parts(&cells[columns.slot_venue]);
                    if parts.len() >= 2 {
                        let slot_text = parts[0]
                            .split_whitespace()
                            .filter(|tok| *tok != "-")
                            .collect::<Vec<_>>()
                            .join(" ");
                        let venue_text = parts[1].clone();
                        if !slot_text.is_empty() && !venue_text.is_empty() {
                            course_to_slot_venue.insert(course_key, (slot_text, venue_text));
                        }
                    }
                }
            }

            // "Name - SCHOOL"; project rows read "Project - SCHOOL Project Title: ...".
            let faculty_info = collapsed_text(&cells[columns.faculty]);
            let faculty_name = faculty_info
                .split(" - ")
                .next()
                .unwrap_or("")
                .trim()
                .to_string();
            if !faculty_name.is_empty() && faculty_name != "Project" && !class_nbr.is_empty() {
                // Class Nbr is the unique key: a teacher can take both parts of a course.
                faculty_code.insert(class_nbr, faculty_name);
            }
        }
    }

    // Second pass: extract timetable data
    if let Some(document) = table.next() {
        for row in document.select(&rows_selector) {
            let mut cells: Vec<_> = row.select(&Selector::parse("td").unwrap()).collect();
            if cells.len() > 6 {
                if count_for_offset % 2 == 0 {
                    day = cells[0]
                        .text()
                        .collect::<Vec<_>>()
                        .join("")
                        .trim()
                        .replace("\t", "")
                        .replace("\n", "");
                    cells.remove(0);
                }

                for (index, val) in cells.iter().enumerate() {
                    if count_for_offset < 4 {
                        let cell_text = val
                            .text()
                            .collect::<Vec<_>>()
                            .join("")
                            .trim()
                            .replace("\t", "")
                            .replace("\n", "");
                        if count_for_offset == 0 {
                            // Theory start times
                            theory_timings.push(Timing {
                                serial: index.to_string(),
                                start_time: cell_text,
                                end_time: "".to_string(),
                            });
                        } else if count_for_offset == 1 {
                            // Theory end times
                            if let Some(timing) = theory_timings.get_mut(index) {
                                timing.end_time = cell_text;
                            }
                        } else if count_for_offset == 2 {
                            // Lab start times
                            lab_timings.push(Timing {
                                serial: index.to_string(),
                                start_time: cell_text,
                                end_time: "".to_string(),
                            });
                        } else if count_for_offset == 3 {
                            // Lab end times
                            if let Some(timing) = lab_timings.get_mut(index) {
                                timing.end_time = cell_text;
                            }
                        }
                    } else {
                        let class_name = val
                            .text()
                            .collect::<Vec<_>>()
                            .join("")
                            .trim()
                            .replace("\t", "")
                            .replace("\n", "");
                        if class_name.len() > 5 && index != 0 {
                            let cle = class_name
                                .split("-")
                                .filter(|k| !k.is_empty())
                                .collect::<Vec<_>>();
                            if cle.len() > 2 {
                                let mut cl = class_name.split("-");
                                let course_code = class_name
                                    .split("-")
                                    .nth(1)
                                    .unwrap_or("")
                                    .trim()
                                    .to_string();

                                let slot_name = cl.next().unwrap_or("").trim().to_string();
                                let _extracted_course_code =
                                    cl.next().unwrap_or("").trim().to_string();
                                let course_type = cl.next().unwrap_or("").trim().to_string();
                                let room_no = cl.next().unwrap_or("").trim().to_string();
                                let block = cl.take(2).collect::<Vec<_>>().join(" ");

                                let course_name = {
                                    // First try direct course code lookup
                                    if let Some(name) = classname_code.get(&course_code) {
                                        name.clone()
                                    } else {
                                        // Try all possible keys in classname_code to find a match
                                        // This handles cases where course code format might be different
                                        let course_key = format!("{}_{}", course_code, course_type);
                                        let target_class_nbr = course_to_class_nbr.get(&course_key);

                                        let mut found_name = String::new();

                                        if let Some(target_nbr) = target_class_nbr {
                                            // Find the course name by matching class numbers
                                            for (stored_code, stored_name) in &classname_code {
                                                let test_key =
                                                    format!("{}_{}", stored_code, &course_type);
                                                if let Some(test_nbr) =
                                                    course_to_class_nbr.get(&test_key)
                                                {
                                                    if test_nbr == target_nbr {
                                                        found_name = stored_name.clone();
                                                        break;
                                                    }
                                                }
                                            }
                                        }

                                        // Last resort: if we can't find by class_nbr, try partial matching
                                        if found_name.is_empty() {
                                            for (stored_code, stored_name) in &classname_code {
                                                if stored_code == &course_code {
                                                    found_name = stored_name.clone();
                                                    break;
                                                }
                                            }
                                        }

                                        found_name
                                    }
                                };

                                let slot = RawSlot {
                                    serial: index.to_string(),
                                    day: day.clone(),
                                    slot: slot_name,
                                    course_code: course_code.clone(),
                                    course_type: course_type.clone(),
                                    room_no,
                                    block,
                                    start_time: "".to_string(),
                                    end_time: "".to_string(),
                                    name: course_name,
                                    class_nbr: {
                                        // Look up class_nbr using course_code + course_type
                                        let course_key = format!("{}_{}", course_code, course_type);
                                        course_to_class_nbr
                                            .get(&course_key)
                                            .unwrap_or(&"".to_string())
                                            .to_string()
                                    },
                                    // Day rows alternate THEORY (even offset) / LAB (odd
                                    // offset). Lab rows need the lab timing columns.
                                    is_lab: count_for_offset % 2 == 1,
                                };
                                raw_slots.push(slot);
                            }
                        }
                    }
                }
                count_for_offset += 1;
            }
        }
    } else {
        return weekly_timetable;
    }

    // Assign timings to slots. Lab slots use the lab timing row, theory slots use
    // the theory timing row (they share column serials but have different times).
    for slot in &mut raw_slots {
        let timings = if slot.is_lab {
            &lab_timings
        } else {
            &theory_timings
        };
        if let Some(times) = timings.iter().find(|t| t.serial == slot.serial) {
            slot.start_time = times.start_time.clone();
            slot.end_time = times.end_time.clone();
        }
    }

    // Group slots by course and day
    let mut grouped_slots: HashMap<String, HashMap<String, Vec<RawSlot>>> = HashMap::new();

    for slot in raw_slots {
        let day_key = slot.day.clone();
        let course_key = format!("{}_{}", slot.course_code, slot.course_type);

        grouped_slots
            .entry(course_key)
            .or_default()
            .entry(day_key)
            .or_default()
            .push(slot);
    }

    // Convert grouped slots to the desired format
    for (_course_key, day_slots) in grouped_slots {
        for (day, slots) in day_slots {
            if slots.is_empty() {
                continue;
            }

            // Sort slots by start time
            let mut sorted_slots = slots;
            sorted_slots.sort_by(|a, b| a.start_time.cmp(&b.start_time));

            // Group consecutive slots of the same course
            let mut consecutive_groups: Vec<Vec<RawSlot>> = Vec::new();
            let mut current_group: Vec<RawSlot> = Vec::new();

            for slot in sorted_slots {
                if current_group.is_empty() {
                    current_group.push(slot);
                } else {
                    let last_slot = current_group.last().unwrap();
                    // Check if this slot is consecutive (end time of last = start time of current)
                    // OR if they have the same start time (parallel slots)
                    if (last_slot.end_time == slot.start_time
                        || last_slot.start_time == slot.start_time)
                        && last_slot.course_code == slot.course_code
                        && last_slot.course_type == slot.course_type
                    {
                        current_group.push(slot);
                    } else {
                        consecutive_groups.push(current_group.clone());
                        current_group.clear();
                        current_group.push(slot);
                    }
                }
            }
            if !current_group.is_empty() {
                consecutive_groups.push(current_group);
            }

            // Create TimetableClass for each group
            for group in consecutive_groups {
                if let (Some(first), Some(last)) = (group.first(), group.last()) {
                    let slots_combined = group
                        .iter()
                        .map(|s| s.slot.clone())
                        .collect::<Vec<_>>()
                        .join("+");

                    // Check if we have better slot information from the first table
                    let course_key = format!("{}_{}", first.course_code, first.course_type);
                    let final_slot =
                        if let Some((slot_from_table, _)) = course_to_slot_venue.get(&course_key) {
                            // Use slot from first table if available and non-empty
                            if !slot_from_table.is_empty() {
                                format!("{} -", slot_from_table)
                            } else {
                                format!("{} -", slots_combined)
                            }
                        } else {
                            // Use combined slots from timetable grid
                            format!("{} -", slots_combined)
                        };

                    let timetable_class = TimetableClass {
                        start_time: first.start_time.clone(),
                        end_time: last.end_time.clone(),
                        course_name: first.name.clone(),
                        slot: final_slot,
                        venue: {
                            // Try to use venue from first table if available
                            let course_key = format!("{}_{}", first.course_code, first.course_type);
                            if let Some((_, venue)) = course_to_slot_venue.get(&course_key) {
                                venue.clone()
                            } else {
                                // Fallback to parsed venue
                                format!("{}-{}", first.room_no, first.block.replace(" ", "-"))
                            }
                        },
                        faculty: {
                            // Use class_nbr to look up faculty
                            faculty_code
                                .get(&first.class_nbr)
                                .unwrap_or(&"Faculty Not Available".to_string())
                                .clone()
                        },
                        course_code: first.course_code.clone(),
                        course_type: first.course_type.clone(),
                    };

                    // Add to appropriate day
                    match day.as_str() {
                        "MON" => weekly_timetable.monday.push(timetable_class),
                        "TUE" => weekly_timetable.tuesday.push(timetable_class),
                        "WED" => weekly_timetable.wednesday.push(timetable_class),
                        "THU" => weekly_timetable.thursday.push(timetable_class),
                        "FRI" => weekly_timetable.friday.push(timetable_class),
                        "SAT" => weekly_timetable.saturday.push(timetable_class),
                        "SUN" => weekly_timetable.sunday.push(timetable_class),
                        _ => {}
                    }
                }
            }
        }
    }

    // Sort each day's classes by start time
    weekly_timetable
        .monday
        .sort_by(|a, b| a.start_time.cmp(&b.start_time));
    weekly_timetable
        .tuesday
        .sort_by(|a, b| a.start_time.cmp(&b.start_time));
    weekly_timetable
        .wednesday
        .sort_by(|a, b| a.start_time.cmp(&b.start_time));
    weekly_timetable
        .thursday
        .sort_by(|a, b| a.start_time.cmp(&b.start_time));
    weekly_timetable
        .friday
        .sort_by(|a, b| a.start_time.cmp(&b.start_time));
    weekly_timetable
        .saturday
        .sort_by(|a, b| a.start_time.cmp(&b.start_time));
    weekly_timetable
        .sunday
        .sort_by(|a, b| a.start_time.cmp(&b.start_time));

    weekly_timetable
}

/// Where the course list keeps the cells the timetable needs.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
struct CourseColumns {
    course: usize,
    class_nbr: usize,
    slot_venue: usize,
    faculty: usize,
}

impl CourseColumns {
    /// Positions from before VTOP added the leading checkbox column.
    const LEGACY: Self = Self {
        course: 2,
        class_nbr: 6,
        slot_venue: 7,
        faculty: 8,
    };

    /// Columns named by the table's own header row, or `None` if any is missing.
    fn from_headers(headers: &[String]) -> Option<Self> {
        let find = |wanted: fn(&str) -> bool| headers.iter().position(|h| wanted(h));
        Some(Self {
            course: find(|h| h == "course")?,
            class_nbr: find(|h| h == "class nbr")?,
            slot_venue: find(|h| h.starts_with("slot"))?,
            faculty: find(|h| h.starts_with("faculty"))?,
        })
    }

    /// Fixed positions for a page without headers, moved one along when the row
    /// starts with the checkbox column.
    fn legacy_for(cells: &[ElementRef]) -> Self {
        let has_checkbox = cells.first().is_some_and(|c| {
            c.select(&Selector::parse("input").unwrap())
                .next()
                .is_some()
        });
        if has_checkbox {
            Self {
                course: Self::LEGACY.course + 1,
                class_nbr: Self::LEGACY.class_nbr + 1,
                slot_venue: Self::LEGACY.slot_venue + 1,
                faculty: Self::LEGACY.faculty + 1,
            }
        } else {
            Self::LEGACY
        }
    }

    fn last_index(&self) -> usize {
        self.course
            .max(self.class_nbr)
            .max(self.slot_venue)
            .max(self.faculty)
    }
}

/// A cell's text with every run of whitespace collapsed to one space.
fn collapsed_text(cell: &ElementRef) -> String {
    cell.text()
        .collect::<Vec<_>>()
        .join(" ")
        .split_whitespace()
        .collect::<Vec<_>>()
        .join(" ")
}

/// The text of each block (`<p>` or `<div>`) inside a cell, skipping empty ones.
fn cell_parts(cell: &ElementRef) -> Vec<String> {
    cell.select(&Selector::parse("p, div").unwrap())
        .map(|block| collapsed_text(&block))
        .filter(|text| !text.is_empty())
        .collect()
}

/// The grid's course type code for a course-list entry such as
/// "CSE3009 - NoSQL Databases ( Embedded Theory )".
fn course_type_code(course: &str) -> &'static str {
    let key: String = course
        .to_lowercase()
        .chars()
        .filter(|c| !c.is_whitespace())
        .collect();
    if key.contains("(embeddedtheory)") {
        "ETH"
    } else if key.contains("(embeddedlab)") {
        "ELA"
    } else if key.contains("(theoryonly)") {
        "TH"
    } else if key.contains("(labonly)") {
        "LO"
    } else if key.contains("(project)") {
        "PJT"
    } else {
        "UNK"
    }
}
