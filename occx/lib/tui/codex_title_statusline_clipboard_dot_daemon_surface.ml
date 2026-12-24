(* Terminal title and permissions display, statusline
   resource reads, clipboard copy/paste, bounded command
   output, daemon startup exclusions and Dot replies and
   transport errors.  Upstream:
   chatwidget/status_surfaces.rs (4 residual declarations),
   chatwidget/statusline_reader/resource.rs (3),
   clipboard_copy.rs (3), clipboard_paste/windows.rs (3),
   command_output.rs (4), daemon_startup.rs (3),
   dot/replies.rs (4) and dot/transport.rs (4) non-test
   bodies at 52baeae.  Host effects are explicit plans;
   wording and constants follow upstream.  ococ overlap:
   clipboard/mini shapes registered only; no replacement. *)

(* Upstream declarations transcribed:
   DEFAULT_TERMINAL_TITLE_ITEMS,
   TERMINAL_TITLE_SPINNER_FRAMES, permissions_display,
   parse_items_with_invalids, ReadIssue, metric_kind,
   decode_tree, CopyEnvironment, write_osc52_to_writer,
   CHUNK_SIZE, BMP_HEADER, V5_HEADER, clipboard_image,
   wsl_command, POLL_INTERVAL, MAX_OUTPUT_BYTES,
   command_stdout_before_deadline, OSS_ENDPOINT_EXCLUSION,
   CUSTOM_OSS_PROVIDER_EXCLUSION, ELEVATED_LAUNCH_WARNING,
   is_confirmed_participant_message, reply_blocked,
   ComposerQuote, exchange_link, LoginChanged,
   RoomUnavailable, ResponseError, optional_file_field *)

(* ---- chatwidget/status_surfaces.rs ---- *)

let default_terminal_title_items =
  [ "activity"; "thread-name"; "project-name" ]

let terminal_title_spinner_frames =
  [ "\226\160\139"; "\226\160\153"; "\226\160\185";
    "\226\160\184"; "\226\160\188"; "\226\160\180";
    "\226\160\166"; "\226\160\167"; "\226\160\135";
    "\226\160\143" ]

(* A named active profile (not a ':' builtin) shows its id;
   otherwise the category summary maps to a label, with a
   disabled profile as Full Access. *)
let permissions_display_plan ~active_id ~summary ~disabled =
  match active_id with
  | Some id when id = "" || id.[0] <> ':' -> id
  | _ ->
      (match summary with
       | "read-only" -> "Read Only"
       | "workspace-write" -> "Workspace"
       | _ when disabled -> "Full Access"
       | _ -> "Custom permissions")

(* Invalid ids are quoted and deduplicated in first-seen
   order; valid items keep input order. *)
let parse_items_with_invalids parse ids =
  let items, invalid, _seen =
    List.fold_left
      (fun (items, invalid, seen) id ->
        match parse id with
        | Some item -> (items @ [ item ], invalid, seen)
        | None ->
            if List.mem id seen then (items, invalid, seen)
            else
              (items, invalid @ [ "\"" ^ id ^ "\"" ], id :: seen))
      ([], [], []) ids
  in
  (items, invalid)

(* ---- chatwidget/statusline_reader/resource.rs ---- *)

type read_issue =
  | Timed_out
  | Transport
  | Rejected of int
  | Response
  | Envelope
  | Uri
  | Mime
  | Tree

let read_issue_message = function
  | Timed_out -> "timed out after 5 seconds"
  | Transport -> "failed in transport"
  | Rejected code ->
      Printf.sprintf "was rejected with code %d" code
  | Response -> "returned an invalid app-server response"
  | Envelope -> "expected exactly one text resource"
  | Uri -> "resource URI differs from the advertised URI"
  | Mime -> "expected application/json on the resource"
  | Tree -> "resource text is not a valid, bounded UI tree"

let read_metric_kind = function
  | "LookupTimedOut" | "ReadTimedOut" -> "timeout"
  | _ -> "error"

(* Exactly one text resource, matching URI, JSON media type
   (parameters ignored, case-insensitive), then the tree
   parse; each failure is its own issue. *)
let decode_tree_plan ~count ~uri_matches ~mime_type
    ~tree_ok =
  if count <> 1 then Error Envelope
  else if not uri_matches then Error Uri
  else
    let media =
      match String.index_opt mime_type ';' with
      | Some i -> String.sub mime_type 0 i
      | None -> mime_type
    in
    if String.lowercase_ascii (String.trim media)
       <> "application/json"
    then Error Mime
    else if tree_ok then Ok `Tree
    else Error Tree

(* ---- clipboard_copy.rs ---- *)

type copy_environment = {
  ce_terminal_copy : string;
  ce_forwarded_x11 : bool;
  ce_wsl_session : bool;
}

let write_osc52_plan = function
  | `Write_error e -> Error ("failed to write OSC 52: " ^ e)
  | `Flush_error e -> Error ("failed to flush OSC 52: " ^ e)
  | `Ok -> Ok ()

let osc52_chunk_size = 252

(* ---- clipboard_paste/windows.rs ---- *)

let bmp_header = 14
let v5_header = 124
let clipboard_open_attempts = 5

(* The registered PNG format keeps arboard's preference:
   a PNG or a missing DIBV5 yields no bitmap fallback. *)
let windows_clipboard_image_plan ~png_available
    ~dibv5_available =
  if png_available || not dibv5_available then `None
  else `Decode_bitmap

(* ---- command_output.rs ---- *)

let wsl_command_plan executable =
  ("/bin/sh", [ "-c"; "exec \"$@\""; "codex-wsl-clipboard";
                executable ])

let command_poll_interval_ms = 10
let command_max_output_bytes = 4096

(* Past the deadline, on spawn failure, non-zero exit or
   timeout (child killed and waited) there is no output;
   success reads at most MAX_OUTPUT_BYTES. *)
let command_stdout_before_deadline_plan ~past_deadline
    ~spawn_ok ~status =
  if past_deadline || not spawn_ok then `None
  else
    match status with
    | `Success -> `Read_capped command_max_output_bytes
    | `Failure -> `None
    | `Running -> `Poll command_poll_interval_ms
    | `Timeout_or_error -> `Kill_wait_none

(* ---- daemon_startup.rs ---- *)

let oss_endpoint_exclusion =
  "--oss with CODEX_OSS_BASE_URL or CODEX_OSS_PORT"

let custom_oss_provider_exclusion =
  "--oss with a custom provider"

let elevated_launch_warning =
  "Running as administrator: shared background server \
   disabled. To enable it, restart Codex in a terminal \
   without administrator permissions."

(* ---- dot/replies.rs ---- *)

let is_confirmed_participant_message ~id ~is_participant =
  let local =
    String.length id >= 6 && String.sub id 0 6 = "local:"
  in
  (not local) && is_participant

(* Own messages get the Dot-only wording; non-user,
   unattributed, deleted or local messages are unavailable. *)
let reply_blocked_plan ~account_user_id ~viewer ~role
    ~deleted ~id =
  let local =
    String.length id >= 6 && String.sub id 0 6 = "local:"
  in
  if account_user_id = Some viewer then
    Some "You can only reply to messages from your Dot."
  else if role <> "user" || account_user_id = None || deleted
          || local
  then Some "This message is unavailable for replies."
  else None

type composer_quote = {
  cq_target : string;
  cq_show_cancel : bool;
}

let exchange_link_plan ~width ~message_id =
  (0, width, message_id)

(* ---- dot/transport.rs ---- *)

type login_changed = Login_changed
type room_unavailable = Room_unavailable of string
type response_error = Response_error of int

(* Only JSON strings deserialize as a present file field. *)
let optional_file_field = function
  | `String value -> Some value
  | _ -> None
