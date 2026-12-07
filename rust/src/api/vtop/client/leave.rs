//! General outings and vacation requests.
//!
//! VTOP serves both from one "General/Vacation Outing" menu item
//! (`hostel/StudentLeaveSelection`), a page with a card for each form. The two
//! forms share their fields, their `#BookingRequests` history table and their
//! request shape; only the endpoints and the length limit differ.
//!
//! Neither form is a top-level menu item any more. Opened with
//! `verifyMenu=true`, as top-level pages are, VTOP answers with its "menu not
//! available" fragment, so these pages are opened the way the selection page's
//! own `goTo()` opens them: `authorizedID`, `_csrf` and `x` only.

use crate::api::vtop::client::auth::read_body;
use crate::api::vtop::{
    parser,
    types::*,
    vtop_client::VtopClient,
    vtop_errors::{map_reqwest_error, VtopError, VtopResult},
};

/// Which of the two leave forms a request is for.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub(crate) enum LeaveKind {
    General,
    Vacation,
}

impl LeaveKind {
    fn page_path(self) -> &'static str {
        match self {
            LeaveKind::General => "hostel/StudentGeneralOuting",
            LeaveKind::Vacation => "hostel/StudentVacationRequest",
        }
    }

    fn save_path(self) -> &'static str {
        match self {
            LeaveKind::General => "hostel/saveGeneralOutingForm",
            LeaveKind::Vacation => "hostel/saveVacationForm",
        }
    }

    fn delete_path(self) -> &'static str {
        match self {
            LeaveKind::General => "hostel/deleteGeneralOutingInfo",
            LeaveKind::Vacation => "hostel/deleteVacationInfo",
        }
    }

    /// What to report when VTOP answers a submit by reloading the page, which
    /// carries no confirmation of its own.
    fn applied_message(self) -> &'static str {
        match self {
            LeaveKind::General => {
                "Outing applied successfully. It is now waiting for your mentor's approval."
            }
            LeaveKind::Vacation => {
                "Vacation request applied successfully. It is now waiting for your mentor's approval."
            }
        }
    }

    fn deleted_message(self) -> &'static str {
        match self {
            LeaveKind::General => "Outing request deleted successfully.",
            LeaveKind::Vacation => "Vacation request deleted successfully.",
        }
    }
}

impl VtopClient {
    fn leave_page_body(&self) -> VtopResult<String> {
        Ok(format!(
            "authorizedID={}&_csrf={}&x={}",
            urlencoding::encode(&self.username),
            self.session
                .get_csrf_token()
                .ok_or(VtopError::SessionExpired)?,
            urlencoding::encode(&chrono::Utc::now().to_rfc2822())
        ))
    }

    fn leave_url(&self, path: &str) -> String {
        format!("{}/vtop/{}", self.config.base_url, path)
    }

    /// The requests listed on a leave form's page.
    pub(crate) async fn get_leave_reports(
        &mut self,
        kind: LeaveKind,
    ) -> VtopResult<Vec<GeneralOutingRecord>> {
        if !self.session.is_authenticated() {
            return Err(VtopError::SessionExpired);
        }
        let url = self.leave_url(kind.page_path());
        let body = self.leave_page_body()?;
        let res = self.post_form_with_session_retry(url, body).await?;
        let text = read_body(res).await?;
        Ok(parser::hostel::general_outing_parser::parse_hostel_leave(
            text,
        ))
    }

    /// Applies through one of the leave forms.
    ///
    /// Reads the form first for the student details VTOP expects back, then
    /// posts them with the request. Dates are `DD-MMM-YYYY`, times `HH:MM`.
    #[allow(clippy::too_many_arguments)]
    pub(crate) async fn submit_leave_form(
        &mut self,
        kind: LeaveKind,
        out_place: String,
        purpose_of_visit: String,
        out_date: String,
        out_time: String,
        in_date: String,
        in_time: String,
    ) -> VtopResult<String> {
        if !self.session.is_authenticated() {
            return Err(VtopError::SessionExpired);
        }

        let (out_hr, out_min) = split_time(&out_time)?;
        let (in_hr, in_min) = split_time(&in_time)?;

        let init_body = self.leave_page_body()?;
        let init_res = self
            .client
            .post(self.leave_url(kind.page_path()))
            .header("Content-Type", "application/x-www-form-urlencoded")
            .body(init_body)
            .send()
            .await
            .map_err(map_reqwest_error)?;
        self.handle_session_check(&init_res).await?;
        let init_text = read_body(init_res).await?;
        if crate::api::vtop::client::auth::is_menu_unavailable(&init_text) {
            return Err(VtopError::MenuUnavailable);
        }

        let form_info = parser::outing_form_parser::parse_outing_form(init_text.clone())?;

        // VTOP's page enforces the vacation limit only in its own JavaScript,
        // against a value it ships in the page. Check it here too, so a request
        // longer than VTOP allows is never sent on the strength of the app's
        // copy of the number.
        if kind == LeaveKind::Vacation {
            if let Some(max_days) = parser::outing_form_parser::parse_max_leave_days(&init_text) {
                if let Some(days) = inclusive_days(&out_date, &in_date) {
                    if days > max_days as i64 {
                        return Err(VtopError::LeaveTooLong(max_days));
                    }
                }
            }
        }

        let submit_body = format!(
            "authorizedID={}&LeaveId=&regNo={}&name={}&applicationNo={}&gender={}&hostelBlock={}&roomNo={}&placeOfVisit={}&purposeOfVisit={}&outDate={}&outTimeHr={}&outTimeMin={}&inDate={}&inTimeHr={}&inTimeMin={}&parentContactNumber={}&_csrf={}&x={}",
            urlencoding::encode(&self.username),
            urlencoding::encode(&form_info.registration_number),
            urlencoding::encode(&form_info.name),
            urlencoding::encode(&form_info.application_no),
            urlencoding::encode(&form_info.gender),
            urlencoding::encode(&form_info.hostel_block),
            urlencoding::encode(&form_info.room_number),
            urlencoding::encode(&out_place),
            urlencoding::encode(&purpose_of_visit),
            urlencoding::encode(&out_date),
            out_hr,
            out_min,
            urlencoding::encode(&in_date),
            in_hr,
            in_min,
            urlencoding::encode(&form_info.parent_contact_number),
            self.session
                .get_csrf_token()
                .ok_or(VtopError::SessionExpired)?,
            urlencoding::encode(&chrono::Utc::now().to_rfc2822())
        );

        let submit_res = self
            .client
            .post(self.leave_url(kind.save_path()))
            .header("Content-Type", "application/x-www-form-urlencoded")
            .body(submit_body)
            .send()
            .await
            .map_err(map_reqwest_error)?;
        self.handle_session_check(&submit_res).await?;
        let response_text = read_body(submit_res).await?;
        if let Some(notice) = parser::outing_response_parser::leave_rejection(&response_text) {
            return Err(VtopError::LeaveRequestRejected(notice));
        }

        Ok(parser::outing_response_parser::parse_outing_response(
            response_text,
            kind.applied_message(),
        ))
    }

    /// Withdraws a request made through one of the leave forms.
    pub(crate) async fn delete_leave(
        &mut self,
        kind: LeaveKind,
        leave_id: String,
    ) -> VtopResult<String> {
        if !self.session.is_authenticated() {
            return Err(VtopError::SessionExpired);
        }
        let body = format!(
            "_csrf={}&LeaveId={}&authorizedID={}&x={}",
            self.session
                .get_csrf_token()
                .ok_or(VtopError::SessionExpired)?,
            urlencoding::encode(&leave_id),
            urlencoding::encode(&self.username),
            urlencoding::encode(&chrono::Utc::now().to_rfc2822())
        );

        // Both delete endpoints answer only to an AJAX request.
        let res = self
            .client
            .post(self.leave_url(kind.delete_path()))
            .header(
                "Content-Type",
                "application/x-www-form-urlencoded; charset=UTF-8",
            )
            .header("X-Requested-With", "XMLHttpRequest")
            .body(body)
            .send()
            .await
            .map_err(map_reqwest_error)?;
        self.handle_session_check(&res).await?;
        let response_text = read_body(res).await?;
        if let Some(notice) = parser::outing_response_parser::leave_rejection(&response_text) {
            return Err(VtopError::LeaveRequestRejected(notice));
        }

        Ok(parser::outing_response_parser::parse_outing_response(
            response_text,
            kind.deleted_message(),
        ))
    }

    /// Retrieves the student's vacation requests.
    ///
    /// Same record shape as a general outing; see [`Self::get_general_outing_reports`].
    pub async fn get_vacation_reports(&mut self) -> VtopResult<Vec<GeneralOutingRecord>> {
        self.get_leave_reports(LeaveKind::Vacation).await
    }

    /// Applies for a vacation. Arguments as for [`Self::submit_general_outing_form`].
    ///
    /// # Errors
    ///
    /// Besides the general outing errors, [`VtopError::LeaveTooLong`] when the
    /// request is longer than the limit the vacation page currently states.
    /// [`VtopError::LeaveRequestRejected`] when VTOP turns it down, as it does
    /// while an earlier request still waits for the mentor.
    pub async fn submit_vacation_form(
        &mut self,
        out_place: String,
        purpose_of_visit: String,
        out_date: String,
        out_time: String,
        in_date: String,
        in_time: String,
    ) -> VtopResult<String> {
        self.submit_leave_form(
            LeaveKind::Vacation,
            out_place,
            purpose_of_visit,
            out_date,
            out_time,
            in_date,
            in_time,
        )
        .await
    }

    /// Withdraws a vacation request by its leave id.
    pub async fn delete_vacation(&mut self, leave_id: String) -> VtopResult<String> {
        self.delete_leave(LeaveKind::Vacation, leave_id).await
    }
}

fn split_time(time: &str) -> VtopResult<(&str, &str)> {
    match time.split_once(':') {
        Some((hr, min)) if !hr.is_empty() && !min.is_empty() && !min.contains(':') => Ok((hr, min)),
        _ => Err(VtopError::ParseError(
            "Invalid time format. Expected HH:MM".to_string(),
        )),
    }
}

/// Days from `from` to `to` counting both ends, as VTOP's vacation page counts
/// them. Dates are `DD-MMM-YYYY`. `None` when either does not parse.
pub(crate) fn inclusive_days(from: &str, to: &str) -> Option<i64> {
    let parse = |d: &str| chrono::NaiveDate::parse_from_str(d, "%d-%b-%Y").ok();
    Some((parse(to)? - parse(from)?).num_days() + 1)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn counts_both_ends_of_a_vacation() {
        assert_eq!(inclusive_days("01-Dec-2026", "01-Dec-2026"), Some(1));
        assert_eq!(inclusive_days("01-Dec-2026", "21-Dec-2026"), Some(21));
        assert_eq!(inclusive_days("25-Dec-2026", "04-Jan-2027"), Some(11));
        assert_eq!(inclusive_days("bad", "01-Dec-2026"), None);
    }

    #[test]
    fn splits_a_time_into_hour_and_minute() {
        assert_eq!(split_time("09:05").unwrap(), ("09", "05"));
        assert!(split_time("0905").is_err());
        assert!(split_time("09:05:00").is_err());
    }

    #[test]
    fn opens_each_form_at_its_own_page() {
        assert_eq!(
            LeaveKind::General.page_path(),
            "hostel/StudentGeneralOuting"
        );
        assert_eq!(
            LeaveKind::Vacation.page_path(),
            "hostel/StudentVacationRequest"
        );
        assert_eq!(LeaveKind::Vacation.save_path(), "hostel/saveVacationForm");
        assert_eq!(
            LeaveKind::Vacation.delete_path(),
            "hostel/deleteVacationInfo"
        );
    }
}
