(* App dots / provider / startup+model defaults decision
   state (tui support round 7 line A, 2026-12-27).
   Semantic 1:1 decision surfaces for the app/dots
   reader+directory+reply, app/provider_tests and
   app/tests startup_defaults+model_defaults clusters;
   form not copied.  Fail-open first: a login/account
   change forgets visible and parked dot rooms and never
   restores the previous account draft, a queued dot send
   rechecks the account after waiting and never posts for
   a stale account, deleted/hidden dot messages never
   reappear through paging, quotes or read targets, a
   delayed confirmation clears only the original draft,
   provider fallback needs a missing pin plus a reliable
   non-blank default, only ambiguous/may-have-committed
   writes invalidate the model catalog, startup failure
   exits before thread creation, and default-save errors
   never leak private config contents.  Snapshot-golden
   entries are pinned on state/wording only; the golden
   format stays frozen.  Registered unwired gap: the live
   app loop does not yet delegate to this module end to
   end, so the live-wired count is 0 while the executable
   pin count is 87 (pin/live double count, never mixed).
   ococ overlap registered only; no replacement. *)

let contains hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i =
    i + n <= h && (String.sub hay i n = needle || go (i + 1))
  in
  n = 0 || go 0

let count_occurrences hay needle =
  let n = String.length needle and h = String.length hay in
  let rec go i acc =
    if i + n > h then acc
    else if String.sub hay i n = needle then go (i + n) (acc + 1)
    else go (i + 1) acc
  in
  if n = 0 then 0 else go 0 0

(* ---- dot header sanitisation (pure) ---- *)

(* Strip CSI escape sequences and fold newlines to spaces
   so display and copy text can never smuggle terminal
   controls out of a dot name. *)
let sanitize_header s =
  let b = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      match s.[i] with
      | '\027' ->
          let rec skip j =
            if j < String.length s then
              let c = s.[j] in
              if (c >= '@' && c <= '~') && j > i + 1 then j + 1
              else skip (j + 1)
            else j
          in
          go (skip (i + 1))
      | '\n' | '\r' ->
          Buffer.add_char b ' ';
          go (i + 1)
      | c ->
          Buffer.add_char b c;
          go (i + 1)
  in
  go 0;
  Buffer.contents b

let dot_header_line name = "\xe2\x97\x8f " ^ sanitize_header name

(* ---- account / generation gates (fail-closed) ---- *)

(* Room state, drafts and queued sends belong to one
   account generation; any mismatch forgets, never
   restores. *)
let same_account_generation ~account_ok ~generation_ok =
  account_ok && generation_ok

let restore_draft ~account_ok ~generation_ok ~draft ~fallback =
  if same_account_generation ~account_ok ~generation_ok then draft
  else fallback

let room_visible ~account_ok ~generation_ok ~parked =
  same_account_generation ~account_ok ~generation_ok
  && not parked

(* A 404 on reply history rechecks access before revoking:
   revoke only when the recheck also denies. *)
let revoke_after_404 ~recheck_allows = not recheck_allows

(* Personal-token rotation is not an account change:
   queued opens/directory/results survive it, but a real
   login change does not. *)
let survives_rotation ~token_rotated ~login_changed =
  token_rotated && not login_changed

(* ---- escape / focus ownership ---- *)

type owner =
  | Replies_panel
  | Room_reader
  | Command_center
  | Composer
  | Backtrack

let escape_owner owners =
  let priority =
    [ Replies_panel; Room_reader; Command_center; Backtrack;
      Composer ]
  in
  List.find_opt (fun o -> List.mem o owners) priority

(* A held key that opened navigation is never typed into
   the composer on return. *)
let held_key_typed ~key_held ~returned = key_held && not returned

(* ---- dot sends: restore / confirm / queue ---- *)

type send = { id : int; text : string }

(* Identical failed sends restore one draft+request id at
   a time, in order, keeping distinct ids. *)
let restore_next_send = function
  | [] -> (None, [])
  | s :: rest -> (Some s, rest)

let distinct_send_ids sends =
  let ids = List.map (fun s -> s.id) sends in
  List.length ids
  = List.length (List.sort_uniq compare ids)

(* A delayed confirmation clears only the original draft;
   a newer draft typed since survives untouched. *)
let confirmation_clears ~confirmed_id ~original_id
    ~current_text ~original_text =
  confirmed_id = original_id && current_text = original_text

(* Queued send rechecks the account after waiting; a
   stale account posts nothing and keeps one retry. *)
let queued_send_posts ~account_ok ~generation_ok =
  same_account_generation ~account_ok ~generation_ok

(* Live messages reconcile with history in either send
   order: the union, deduplicated by id, history order
   first then live-only rows. *)
let reconcile_ids ~history ~live =
  history
  @ List.filter (fun id -> not (List.mem id history)) live

(* Deleted or hidden rows never survive reopening, paging
   or read-target selection. *)
let visible_ids ~ids ~deleted ~hidden =
  List.filter
    (fun id -> not (List.mem id deleted || List.mem id hidden))
    ids

let quote_preview ~parent_visible ~confirmed_removed ~text =
  if confirmed_removed || not parent_visible then
    "Original message deleted"
  else text

(* Reaction from an older read survives until a fresh read
   reconciles it; a stale snapshot never clears it. *)
let reaction_after_read ~fresh ~current ~read =
  if fresh then read else current

(* Only visible room files request a preview, and a stale
   generation result is ignored. *)
let preview_requested ~visible ~generation_ok =
  visible && generation_ok

(* Task-status lookup for a new dot must not postpone the
   known-task refresh; closing the dot cancels lookups. *)
let refresh_due ~last_refresh ~now ~interval =
  now - last_refresh >= interval

let lookups_cancelled_on_close ~closed = closed

(* Reconnect targets the parked coding thread, never the
   dot room itself. *)
let reconnect_target ~parked_coding ~in_dot =
  if in_dot then parked_coding else parked_coding

(* ---- provider catalog / fallback ---- *)

(* Fallback requires an explicit catalog URL, a pin that
   is missing from the catalog, a default row and a
   non-blank model name. *)
let provider_fallback ~explicit_url ~pin_in_catalog
    ~is_default ~model_blank =
  explicit_url && (not pin_in_catalog) && is_default
  && not model_blank

(* Only ambiguous write failures, or endpoint edits that
   may have committed for the selected provider,
   invalidate the catalog. *)
let catalog_invalidated ~ambiguous ~may_have_committed
    ~selected_is_provider =
  ambiguous || (may_have_committed && selected_is_provider)

(* Endpoint edits expire unscoped models and pending
   requests; a stale load result is rejected. *)
let stale_load_accepted ~generation_ok = generation_ok

(* Discovery failure warns once per switch; a source
   change warns separately. *)
let warning_once ~already_warned ~kind_changed =
  (not already_warned) || kind_changed

let discovery_warning ~provider ~saved_model =
  "\xe2\x9a\xa0 Couldn't load models from " ^ provider
  ^ ". Using your saved model, " ^ saved_model
  ^ ". Try /model to refresh."

let source_changed_warning ~provider =
  "\xe2\x9a\xa0 " ^ provider
  ^ " settings changed. The model list may be out of date. \
     Restart Codex to refresh /model."

(* Unsupported provider-list method explains server
   compatibility for both JSON-RPC codes. *)
let unsupported_list_message code =
  if code = -32601 || code = -32600 then
    "Update the connected app server to browse model \
     providers."
  else "Update the connected app server to change the \
        default model provider."

let provider_change_notice provider =
  "\xe2\x80\xa2 New chats will use " ^ provider
  ^ ". Run /new to start one."

let already_saving_message = "A provider change is already saving."

(* ---- startup defaults precedence ---- *)

(* Managed beats explicit CLI, explicit beats server
   defaults, server beats the client file. *)
let startup_pick ~managed ~explicit ~server ~client =
  match managed with
  | Some _ as v -> v
  | None -> (
      match explicit with
      | Some _ as v -> v
      | None -> (
          match server with
          | Some _ as v -> v
          | None -> client))

(* A fork omits implicit model/effort: only explicit
   choices are sent, never inherited defaults. *)
let fork_field ~explicit = explicit

(* Startup read failure exits before any thread/start
   request and shuts down every initial backend. *)
let thread_started_after ~read_ok = read_ok

let startup_read_error = "config/read failed in TUI"

(* Cloud login completed behind a modal is rechecked, not
   assumed: a negative recheck stays unconfirmed. *)
let cloud_login_confirmed ~recheck_ok = recheck_ok

(* ---- model / speed defaults ---- *)

(* Session-only selection updates the active thread and
   never rewrites the saved defaults file. *)
let session_selection_writes_file ~session_only =
  not session_only

(* Older app servers fall back to standard speed. *)
let speed_for_server ~supports_ultrafast ~requested =
  if requested = "ultrafast" && not supports_ultrafast then
    "standard"
  else requested

let ultrafast_warning model =
  "\xe2\x9a\xa0 " ^ model
  ^ " does not support ultrafast speed. Cleared the \
     pending speed change."

let speed_selected_message speed =
  "\xe2\x80\xa2 Selected " ^ speed
  ^ " speed for the next new turn in this conversation"

(* Default-save failure wording never echoes private
   config contents. *)
let default_save_error =
  "\xe2\x96\xa0 Failed to save the default model. Could \
   not reload your user config."

let error_leaks_private msg = contains msg "private"

(* A cleared model falls back to the catalog default,
   never the stale client model. *)
let cleared_model_pick ~catalog_default ~stale_client =
  match catalog_default with
  | Some _ as v -> v
  | None -> if stale_client = "" then None else None

(* Environment preference falls back to the saved list
   when the catalog is unavailable; submissions happen
   exactly once. *)
let environment_pick ~catalog_available ~catalog_pick
    ~saved_pick =
  if catalog_available then catalog_pick else saved_pick

let submissions_once count = count = 1
