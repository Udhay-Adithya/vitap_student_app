use flutter_rust_bridge::frb;
use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Serialize, Deserialize)]
#[frb(dart_metadata=("freezed", "immutable" import "package:meta/meta.dart" as meta))]
#[frb(json_serializable)]
#[frb]
pub struct GeneralOutingRecord {
    pub serial: String,
    pub registration_number: String,
    pub place_of_visit: String,
    pub purpose_of_visit: String,
    pub from_date: String,
    pub from_time: String,
    pub to_date: String,
    pub to_time: String,
    pub status: String,
    pub can_download: bool,
    /// The request's id: from the outpass link once approved, from the delete
    /// button while it can still be withdrawn, empty otherwise.
    pub leave_id: String,
    /// Whether VTOP offers to withdraw the request. It shows a delete button
    /// only until the mentor acts on it.
    pub can_delete: bool,
}
