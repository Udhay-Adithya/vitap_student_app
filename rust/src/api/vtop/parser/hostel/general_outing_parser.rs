use crate::api::vtop::types::*;
use scraper::{Html, Selector};

pub fn parse_hostel_leave(html: String) -> Vec<GeneralOutingRecord> {
    let document = Html::parse_document(&html);
    let table_selector = Selector::parse("table#BookingRequests").unwrap();
    let row_selector = Selector::parse("tr").unwrap();
    let cell_selector = Selector::parse("td").unwrap();

    let mut records = Vec::new();

    if let Some(table) = document.select(&table_selector).next() {
        // Skip header row and process data rows
        for row in table.select(&row_selector).skip(1) {
            let cells: Vec<_> = row.select(&cell_selector).collect();

            // Need at least 11 columns based on actual HTML structure
            if cells.len() >= 11 {
                // Helper function to extract and clean text
                let extract_text = |index: usize| -> String {
                    cells[index]
                        .text()
                        .collect::<Vec<_>>()
                        .join("")
                        // VTOP wraps text mid-phrase across indented lines.
                        .split_whitespace()
                        .collect::<Vec<_>>()
                        .join(" ")
                };

                // Status is at index 9 in the actual HTML structure
                let status_text = extract_text(9);

                // An approved request links its outpass as
                // `/vtop/hostel/downloadLeavePass/<id>`.
                let download_selector = Selector::parse("a[data-url]").unwrap();
                let pass_id = cells[10]
                    .select(&download_selector)
                    .next()
                    .and_then(|link| link.value().attr("data-url"))
                    .map(|url| url.split('/').next_back().unwrap_or("").to_string());

                // A request the mentor has not acted on yet has a delete
                // button in the Action column instead, carrying the same id.
                // VTOP writes the attribute as `data-bookingId`; HTML parsing
                // lowercases attribute names.
                let delete_selector = Selector::parse("button[data-bookingid]").unwrap();
                let delete_id = cells[8]
                    .select(&delete_selector)
                    .next()
                    .and_then(|button| button.value().attr("data-bookingid"))
                    .map(|id| id.trim().to_string())
                    .filter(|id| !id.is_empty());

                let can_download = pass_id.is_some();
                let can_delete = delete_id.is_some();
                let leave_id = pass_id.or(delete_id).unwrap_or_default();

                let record = GeneralOutingRecord {
                    serial: extract_text(0),
                    registration_number: extract_text(1),
                    place_of_visit: extract_text(2),
                    purpose_of_visit: extract_text(3),
                    from_date: extract_text(4),
                    from_time: extract_text(5),
                    to_date: extract_text(6),
                    to_time: extract_text(7),
                    status: status_text,
                    can_download,
                    leave_id,
                    can_delete,
                };

                records.push(record);
            }
        }
    }

    records
}
