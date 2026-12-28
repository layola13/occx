(* Completeness deepening round 69 (appserver line, dispatch
   round 68): blocked-arm re-audit plus the threadSection/*
   production-arm wiring layer.

   Blocked-arm audit (upstream 52baeae, cfg provenance
   re-checked per entry against the source tree):
   - app-server-daemon backend windows_tests (4):
     backend/mod.rs gates [cfg(windows)] pub(crate) mod
     windows; the tests live under it transitively.
   - app-server-daemon prepare_install_windows_tests (2):
     prepare_install.rs gates [cfg(windows)] mod windows
     (prepare_install_windows.rs); one test also carries its
     own cfg(windows), the publish-retry test none.
   - process_exec_processor_tests
     windows_terminal_reports_exit_before_closing_the_console
     (1): [cfg(windows)] on the test fn.
   - config_manager_service_tests managed-preferences (1):
     [cfg(target_os = "macos")] on the test fn and loader.
   - feedback_processor windows_sandbox_log_attachment (1):
     [cfg(target_os = "windows")] on test and helper.
   - suite/v2/windows_sandbox_setup
     setup_validates_permissions_before_provisioning (5 with
     test cases): [cfg(target_os = "windows")] on the test fn.
   All 14 are genuine native windows/macOS arms; none is
   convertible on this host and none is fake-converted.
   Rescan criteria stay registered per arm in the verdict
   registry (basis deepening66+67+68+69).

   Wiring layer: the threadSection/{list,create,update,delete}
   production arms (request_processors/thread_sections.rs over
   state/src/runtime/thread_section_order.rs) answered
   fail-open while their decision core
   (codex_appserver_thread_processor_semantics thread_section_*
   validators) sat unwired:
   - list returned the raw hash-table contents with no
     nextCursor, no appearance, no pinned section, no limit
     clamp and no cursor; upstream seeds the built-in pinned
     section, pages in identifier order (UUIDv7, so pinned
     first) with limit default 25 clamped 1..=100, filters
     id > cursor (an unknown cursor simply filters, it does
     not error) and mints nextCursor from the last returned
     id exactly when a further row exists.
   - create accepted an empty/whitespace name verbatim
     (untrimmed), dropped appearance entirely and never
     enforced the 64-byte icon/color caps; upstream trims,
     rejects an empty name -32602
     ("section name must not be empty"), then validates
     appearance (icon before color,
     "section appearance {field} must not exceed 64 bytes").
   - update/delete answered an unconditional empty success
     for any sectionId (unknown, empty, even the pinned id)
     and update never renamed anything; upstream validates
     name, then sectionId non-empty, then the pinned guard
     ("the built-in pinned section cannot be renamed" /
     "cannot be deleted"), then appearance caps, then
     existence ("thread section not found: {id}", all
     -32602).  Update returns {section} with the appearance
     tri-state (absent preserves, null clears, object
     replaces) and renames member threads; delete unassigns
     active and archived members.
   - thread/section/move accepted a beforeThreadId naming
     the thread itself or a thread outside the destination
     section; the state layer rejects both
     ("thread {id} cannot be moved before itself",
     "before thread {id} is not in section {section}") after
     the section-existence check and before any assignment
     or thread/section/changed broadcast.
   The fail-closed decisions are transcribed here and wired
   in codex_processors.ml; negative probes are resident in
   codex_selftest.ml.  Live SQLite persistence (sections
   surviving restart, section_position ordering inside a
   section) stays behind these decisions.
   ococ overlap: none (no app-server thread-section surface
   in ococ); registered only. *)

let transcribed_modules =
  [
    "app-server/src/request_processors/thread_sections.rs";
    "app-server/src/request_processors/thread_processor.rs";
    "app-server-protocol/src/protocol/v2/thread.rs";
    "app-server-protocol/src/protocol/v2/thread_data.rs";
    "state/src/runtime/thread_section_order.rs";
    "state/src/lib.rs";
  ]

(* ---- blocked-arm re-audit (unchanged, native hosts only) ---- *)

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

(* ---- constants (state/src/lib.rs, thread_sections.rs) ---- *)

(* PINNED_THREAD_SECTION_ID / PINNED_THREAD_SECTION_NAME *)
let pinned_section_id = "01984de2-8f74-7c91-a3b2-5c5e937cf318"
let pinned_section_name = "Pinned"

(* MAX_THREAD_SECTION_APPEARANCE_FIELD_BYTES *)
let max_appearance_field_bytes = 64

(* THREAD_LIST_DEFAULT_LIMIT / THREAD_LIST_MAX_LIMIT *)
let default_list_limit = 25
let max_list_limit = 100

(* limit: Option<u32> defaulting to 25, clamped 1..=100;
   an explicit 0 clamps up to 1 rather than erroring. *)
let clamp_limit = function
  | None -> default_list_limit
  | Some limit -> max 1 (min max_list_limit limit)

(* ---- list paging (state list_thread_sections) ---- *)

(* Rows are (id, payload) in identifier order; the cursor
   keeps rows with id > cursor (no existence check), the
   page takes at most [limit] and next_cursor is the last
   returned id exactly when a further row remains. *)
let page_after_cursor ~limit ~cursor rows =
  let after =
    match cursor with
    | None -> rows
    | Some cursor -> List.filter (fun (id, _) -> id > cursor) rows
  in
  let rec take n = function
    | [] -> []
    | _ :: _ when n <= 0 -> []
    | row :: rest -> row :: take (n - 1) rest
  in
  let page = take limit after in
  let next_cursor =
    if List.length after > limit then
      match List.rev page with
      | (id, _) :: _ -> Some id
      | [] -> None
    else None
  in
  (page, next_cursor)

(* ---- appearance tri-state (ThreadSectionUpdateParams) ---- *)

(* Absent preserves, explicit null clears, an object
   replaces; create collapses absent/null to no appearance. *)
type appearance_update =
  | Preserve_appearance
  | Clear_appearance
  | Set_appearance of (string option * string option)

let apply_appearance_update current = function
  | Preserve_appearance -> current
  | Clear_appearance -> None
  | Set_appearance appearance -> Some appearance

(* ---- thread/section/move before-thread guard ---- *)

(* Checked after section existence, before assignment:
   moving before itself, or before a thread that is missing
   or in another section, rejects and broadcasts nothing. *)
let before_thread_decision ~thread_id ~section_id ~before_thread_id
    ~before_section_id =
  match before_thread_id with
  | None -> Ok ()
  | Some before when before = thread_id ->
      Error
        (Printf.sprintf "thread %s cannot be moved before itself"
           thread_id)
  | Some before ->
      if before_section_id = Some section_id then Ok ()
      else
        Error
          (Printf.sprintf "before thread %s is not in section %s"
             before section_id)
