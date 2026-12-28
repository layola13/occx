(* Feedback view semantics.
   Upstream: codex-rs/tui/src/bottom_pane/feedback_view.rs
   (categories, connectivity-details gate, issue URL
   routing).  Rendering stays with the render surfaces.
   ococ overlap: none. *)

type category =
  | Bad_result
  | Good_result
  | Bug
  | Safety_check
  | Other

type audience = Openai_employee | External

let classification = function
  | Bad_result -> "bad_result"
  | Good_result -> "good_result"
  | Bug -> "bug"
  | Safety_check -> "safety_check"
  | Other -> "other"

let should_show_connectivity_details category diagnostics_empty =
  category <> Good_result && not diagnostics_empty

let base_cli_bug_issue_url =
  "https://github.com/openai/codex/issues/new?template=3-cli.yml"

let internal_feedback_url = "http://go/codex-feedback-internal"

let issue_url_for_category category thread_id audience =
  match category with
  | Bug | Bad_result | Safety_check | Other ->
      Some
        (match audience with
         | Openai_employee -> internal_feedback_url
         | External ->
             base_cli_bug_issue_url
             ^ "&steps=Uploaded%20thread:%20" ^ thread_id)
  | Good_result -> None

(* Feedback note view (feedback_note_view.rs): Enter submits
   with the note as reason, omitting an empty note; Esc
   cancels without submitting. *)
type note_view = {
  category : category;
  note : string;
  complete : bool;
}

type note_event = Submit_feedback of category * string option

let note_create category = { category; note = ""; complete = false }

let note_handle_key view (ev : Codex_key.event) =
  let open Codex_key in
  if ev.code = Esc then ({ view with complete = true }, [])
  else if ev.code = Enter then
    let reason =
      let trimmed =
        Codex_markdown_table_render.trim_whitespace view.note
      in
      if trimmed = "" then None else Some view.note
    in
    ( { view with complete = true },
      [ Submit_feedback (view.category, reason) ] )
  else
    match ev.code with
    | Char c ->
        ({ view with note = view.note ^ String.make 1 c }, [])
    | Backspace ->
        let n = String.length view.note in
        if n = 0 then (view, [])
        else
          ( { view with note = String.sub view.note 0 (n - 1) },
            [] )
    | _ -> (view, [])

(* feedback_success_cell rendered text (feedback_view.rs). *)
let success_text category include_logs thread_id cloud_feedback_id
    audience =
  let prefix =
    if include_logs then "\xe2\x80\xa2 Feedback uploaded."
    else "\xe2\x80\xa2 Feedback recorded (no logs)."
  in
  let issue_url = issue_url_for_category category thread_id audience in
  let head =
    match issue_url with
    | Some _ when audience = Openai_employee ->
        prefix ^ " You can share this in #codex-feedback:"
    | Some _ ->
        prefix ^ " Please open an issue using the following URL:"
    | None -> prefix ^ " Thanks for the feedback!"
  in
  let body =
    match issue_url with
    | Some url when audience = Openai_employee ->
        let feedback_id =
          Option.value cloud_feedback_id ~default:thread_id
        in
        "\n\n  " ^ url ^ "\n\n  Sentry Feedback ID: " ^ feedback_id
        ^ "\n  Sentry URL: https://go/codex-feedback/"
        ^ feedback_id
    | Some url ->
        "\n\n  " ^ url ^ "\n\n  Or mention your thread ID "
        ^ thread_id ^ " in an existing issue."
    | None -> "\n\n  Thread ID: " ^ thread_id
  in
  let tail =
    match cloud_feedback_id with
    | Some id when audience = External || category = Good_result ->
        "\n  Feedback ID: " ^ id
    | _ -> ""
  in
  head ^ body ^ tail
