(* Completeness deepening round 76 (appserver line, dispatch
   round 75): blocked-arm re-audit plus review/feedback/memory
   production wiring.

   Blocked-arm audit (upstream 52baeae, cfg provenance checked
   per entry again this round): daemon windows backend (4,
   transitive backend/mod.rs cfg(windows)), prepare-install
   windows (2, transitive cfg(windows) mod windows, junction
   test repeats it), process-exec console exit (1, cfg(windows)
   on the test), managed preferences (1, cfg(target_os =
   "macos"), loader inert off macOS), feedback sandbox log (1,
   cfg(target_os = "windows") on test and fn), permission
   validation before provisioning (5, cfg(target_os =
   "windows") on the fn).  All fourteen stay Blocked (13
   windows / 1 macOS); none is fake-converted and the rescan
   criteria in the verdict registry are unchanged.

   Wiring layer: production arms that silently dropped or
   defaulted malformed params instead of rejecting at decode
   (serde derive in app-server-protocol v2/{feedback,review,
   memory,thread}.rs runs before any processor body upstream):
   - feedback/save + feedback/upload (FeedbackParams flatten):
     classification is a required String (missing became ""
     and an archive was still written), reason/threadId are
     Option<String>, includeLogs a defaulted bool (wrong type
     became false), extraLogFiles Option<Vec<PathBuf>> and
     tags Option<BTreeMap<String,String>> (non-string entries
     were filter_map-dropped, so a malformed attachment/tag
     vanished from the archive silently);
     modelRequestShare (upload) requires userId and
     chatgptAccountId strings when present.
   - review/start: threadId/target decode before the thread
     load (a missing target on an unknown thread reported
     thread-not-found), and delivery is Option<ReviewDelivery>
     whose only variant is `inline` ("detached" or any other
     value was silently treated as inline and a review turn
     started).
   - memory/status: minConsolidatedThreads Option<u32>
     (wrong-typed/negative/fractional became the default 20
     and reported ready state for the wrong threshold).
   - thread/timeline/list: cursor Option<String>, limit
     Option<u32> (wrong types became absent and paged from
     the start).
   - thread/revert: beforeTurnId is a required String decoded
     before load and before the ephemeral/paginated guards
     (missing/wrong-typed reported the guard wording, or
     "missing field" only after both guards passed).
   - thread/backgroundTerminals/clean: threadId required
     String at decode (wrong type reported missing field).
   Decisions transcribed here, wired fail-closed in
   codex_processors.ml and
   codex_appserver_account_marketplace_processors.ml,
   negative probes resident in codex_selftest.ml.  ococ
   overlap: none (no app-server review/feedback/memory
   surface in ococ); registered only. *)

module J = Codex_json

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/feedback.rs", 81);
    ("app-server-protocol/src/protocol/v2/review.rs", 0);
    ("app-server-protocol/src/protocol/v2/memory.rs", 0);
    ("app-server/src/request_processors/feedback_processor.rs", 0);
    ("app-server/src/request_processors/turn_processor.rs", 0);
    ("app-server/src/request_processors/thread_processor.rs", 0);
  ]

let type_error name expected =
  Printf.sprintf "invalid type for `%s`: expected %s" name expected

(* ---- shared strict decode primitives ---- *)

let required_string params name =
  match J.find name params with
  | None -> Error (Printf.sprintf "missing field `%s`" name)
  | Some (J.String value) -> Ok value
  | Some _ -> Error (type_error name "a string")

let optional_string params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.String value) -> Ok (Some value)
  | Some _ -> Error (type_error name "a string")

let optional_u32 params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Number text) -> (
      match int_of_string_opt text with
      | Some n when n >= 0 -> Ok (Some n)
      | _ -> Error (type_error name "u32"))
  | Some _ -> Error (type_error name "u32")

(* serde(default) bool: absent is false, but an explicit null
   or wrong type rejects (bool has no null form). *)
let defaulted_bool params name =
  match J.find name params with
  | None -> Ok false
  | Some (J.Bool value) -> Ok value
  | Some _ -> Error (type_error name "a boolean")

let optional_string_list params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Array items) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | J.String value :: rest -> go (value :: acc) rest
        | _ :: _ -> Error (type_error name "a sequence of strings")
      in
      go [] items
  | Some _ -> Error (type_error name "a sequence")

let optional_string_map params name =
  match J.find name params with
  | None | Some J.Null -> Ok None
  | Some (J.Object fields) ->
      let rec go acc = function
        | [] -> Ok (Some (List.rev acc))
        | (key, J.String value) :: rest -> go ((key, value) :: acc) rest
        | _ :: _ -> Error (type_error name "a map of strings")
      in
      go [] fields
  | Some _ -> Error (type_error name "a map")

(* ---- FeedbackParams (flattened into save/upload) ---- *)

type feedback_params = {
  classification : string;
  reason : string option;
  thread_id : string option;
  include_logs : bool;
  extra_log_files : string list;
  tags : (string * string) list;
}

let feedback_of_params params =
  match
    ( required_string params "classification",
      optional_string params "reason",
      optional_string params "threadId",
      defaulted_bool params "includeLogs",
      optional_string_list params "extraLogFiles",
      optional_string_map params "tags" )
  with
  | Error message, _, _, _, _, _
  | _, Error message, _, _, _, _
  | _, _, Error message, _, _, _
  | _, _, _, Error message, _, _
  | _, _, _, _, Error message, _
  | _, _, _, _, _, Error message ->
      Error message
  | ( Ok classification,
      Ok reason,
      Ok thread_id,
      Ok include_logs,
      Ok extra_log_files,
      Ok tags ) ->
      Ok
        {
          classification;
          reason;
          thread_id;
          include_logs;
          extra_log_files = Option.value extra_log_files ~default:[];
          tags = Option.value tags ~default:[];
        }

(* FeedbackUploadParams.model_request_share:
   Option<FeedbackModelRequestShare> with required userId and
   chatgptAccountId; a present-but-malformed share rejects
   instead of being ignored. *)
let model_request_share_of_params params =
  match J.find "modelRequestShare" params with
  | None | Some J.Null -> Ok None
  | Some (J.Object _ as share) -> (
      match
        ( required_string share "userId",
          required_string share "chatgptAccountId" )
      with
      | Error message, _ | _, Error message -> Error message
      | Ok user_id, Ok chatgpt_account_id ->
          Ok (Some (user_id, chatgpt_account_id)))
  | Some _ -> Error (type_error "modelRequestShare" "a map")

(* ---- review/start ---- *)

(* ReviewDelivery has exactly one variant, `inline`
   (camelCase); omit/null also means inline.  Anything else
   is an unknown variant at decode, before any turn starts. *)
let review_delivery_of_params params =
  match J.find "delivery" params with
  | None | Some J.Null -> Ok ()
  | Some (J.String "inline") -> Ok ()
  | Some (J.String other) ->
      Error
        (Printf.sprintf "unknown variant `%s`, expected `inline`" other)
  | Some _ -> Error (type_error "delivery" "a string")

(* ReviewStartParams decode order: threadId, target presence,
   delivery -- all before the thread load.  Target's inner
   shape stays with the review-target decoder. *)
let review_decode_of_params params =
  match
    ( required_string params "threadId",
      (match J.find "target" params with
       | None -> Error "missing field `target`"
       | Some target -> Ok target),
      review_delivery_of_params params )
  with
  | Error message, _, _ | _, Error message, _ | _, _, Error message ->
      Error message
  | Ok _thread_id, Ok target, Ok () -> Ok target

(* ---- memory/status, thread/timeline/list ---- *)

let memory_status_minimum_of_params params =
  optional_u32 params "minConsolidatedThreads"

let timeline_page_of_params params =
  match
    ( optional_string params "cursor",
      optional_u32 params "limit" )
  with
  | Error message, _ | _, Error message -> Error message
  | Ok cursor, Ok limit -> Ok (cursor, limit)

(* ---- thread/revert, thread/backgroundTerminals/clean ---- *)

let revert_before_turn_of_params params =
  match
    ( required_string params "threadId",
      required_string params "beforeTurnId" )
  with
  | Error message, _ | _, Error message -> Error message
  | Ok _thread_id, Ok before_turn_id -> Ok before_turn_id

let background_clean_thread_of_params params =
  required_string params "threadId"
