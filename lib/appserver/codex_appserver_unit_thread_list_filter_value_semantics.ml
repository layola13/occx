(* Unit-test transcription round 24 (appserver line,
   tui-support second round): thread/list filter value
   arms, semantic 1:1 from upstream
   app-server/src/request_processors/thread_processor.rs
   (thread_list_response_inner guard order and
   parse_thread_list_ids: included/excludedThreadIds cap
   THREAD_LIST_MAX_FILTER_IDS = 100 and ThreadId parse,
   both invalid_params -32602; originators nonempty
   invalid_params; projectId empty / not found
   invalid_params; includeAttachedThreads without a
   non-empty searchTerm invalid_request -32600; relation
   filter match: parent+ancestor mutually exclusive,
   attached conflicts, invalid parent/ancestor/attached
   thread id wording, all invalid_request) and
   app-server-protocol v2/thread.rs (ThreadListParams
   included/excludedThreadIds, parent/ancestor/
   attachedToThreadId, includeAttachedThreads,
   searchTerm).

   Fail-open cluster this round closes: the decision
   cores existed (thread_main_processor_semantics) but
   the production thread/list arm never called them, so
   >100 filter ids were silently accepted, a malformed
   included/excluded/parent/ancestor/attached id simply
   matched nothing (or, for excluded, excluded nothing
   and widened the page), parent+ancestor intersected
   instead of rejecting, includeAttachedThreads listed
   without a searchTerm, an empty/unknown projectId
   returned an empty page instead of rejecting, the
   originators rejection carried -32600 instead of
   -32602, and included/excluded/relation ids were
   compared verbatim so a braced/uppercase/urn ThreadId
   spelling missed the stored normalized id.

   Lion four-class: pure semantic = the guard decisions
   and normalized filter projection below; mock IO =
   in-process dispatch probes in codex_selftest.ml
   (malformed filters reject with upstream code/wording
   and no page, normalized spellings match); blocked =
   the attached-threads store relation itself (no
   attached-parent field in the occx store; a valid
   attachedToThreadId is validated and conflict-checked
   but its page filter stays registered, not faked),
   currentAccountOnly account scoping and
   useStateDbOnly indexed-metadata selection behind a
   passing filter set, and the 14 native census arms
   (13 windows / 1 macOS, cfg re-audited this round,
   none fake-converted); implementation detail = uuid
   parse error wording (reused from the thread-id
   round).  ococ overlap: none (no app-server
   thread/list surface); registered only. *)

module J = Codex_json
module Thread_id =
  Codex_appserver_unit_thread_id_parse_normalize_semantics

let blocked_count = 14
let blocked_windows_count = 13
let blocked_macos_count = 1
let blocked_converted_this_round = 0

let transcribed_modules =
  [
    "app-server/src/request_processors/thread_processor.rs";
    "app-server-protocol/src/protocol/v2/thread.rs";
  ]

let max_filter_ids = 100
let invalid_request_code = -32600
let invalid_params_code = -32602

type filters = {
  included : string list option;
  excluded : string list;
  parent : string option;
  ancestor : string option;
  attached : string option;
}

let ( let* ) result f =
  match result with Ok value -> f value | Error _ as error -> error

(* parse_thread_list_ids: cap first, then ThreadId parse
   of every entry, normalized for matching. *)
let parse_filter_ids ~kind ids =
  if List.length ids > max_filter_ids then
    Error
      ( invalid_params_code,
        Printf.sprintf "%sThreadIds accepts at most %d entries"
          kind max_filter_ids )
  else
    let rec go acc = function
      | [] -> Ok (List.rev acc)
      | id :: rest -> (
          match Thread_id.parse_thread_id id with
          | Ok normalized -> go (normalized :: acc) rest
          | Error err ->
              Error
                ( invalid_params_code,
                  Printf.sprintf "invalid %s thread id: %s" kind
                    err ))
    in
    go [] ids

let string_list params key =
  match J.find key params with
  | Some (J.Array items) ->
      Some
        (List.filter_map
           (function J.String value -> Some value | _ -> None)
           items)
  | _ -> None

let relation_id ~label params key =
  match J.string_field key params with
  | None -> Ok None
  | Some raw -> (
      match Thread_id.parse_thread_id raw with
      | Ok normalized -> Ok (Some normalized)
      | Error err ->
          Error
            ( invalid_request_code,
              Printf.sprintf "invalid %s: %s" label err ))

(* thread_list_response_inner guard order: filter ids,
   originators, project, includeAttached/searchTerm,
   relation conflicts and id parses.  Typed decode
   (list_of_params) has already rejected wrong-typed
   values before this runs. *)
let validate ~project_exists ~project_selector params =
  let* included =
    match string_list params "includedThreadIds" with
    | None -> Ok None
    | Some ids ->
        let* parsed = parse_filter_ids ~kind:"included" ids in
        Ok (Some parsed)
  in
  let* excluded =
    parse_filter_ids ~kind:"excluded"
      (Option.value (string_list params "excludedThreadIds")
         ~default:[])
  in
  let* () =
    match string_list params "originators" with
    | Some (_ :: _) ->
        Error
          ( invalid_params_code,
            "originator filtering is not supported by the local \
             app-server" )
    | _ -> Ok ()
  in
  let* () =
    match project_selector with
    | Some (Some "") ->
        Error (invalid_params_code, "projectId must not be empty")
    | Some (Some project_id) when not (project_exists project_id) ->
        Error
          ( invalid_params_code,
            Printf.sprintf "project not found: %s" project_id )
    | _ -> Ok ()
  in
  let* () =
    let include_attached =
      J.bool_field "includeAttachedThreads" params = Some true
    in
    let search_term = J.string_field "searchTerm" params in
    if
      include_attached
      && (match search_term with
         | None -> true
         | Some term -> String.trim term = "")
    then
      Error
        ( invalid_request_code,
          "includeAttachedThreads requires a non-empty searchTerm"
        )
    else Ok ()
  in
  let parent_present =
    J.string_field "parentThreadId" params <> None
  in
  let ancestor_present =
    J.string_field "ancestorThreadId" params <> None
  in
  let attached_present =
    J.string_field "attachedToThreadId" params <> None
  in
  let* () =
    match (parent_present, ancestor_present, attached_present) with
    | true, true, false ->
        Error
          ( invalid_request_code,
            "parentThreadId and ancestorThreadId are mutually \
             exclusive" )
    | _, _, true when parent_present || ancestor_present ->
        Error
          ( invalid_request_code,
            "attachedToThreadId cannot be combined with \
             parentThreadId or ancestorThreadId" )
    | _ -> Ok ()
  in
  let* parent = relation_id ~label:"parent thread id" params "parentThreadId" in
  let* ancestor =
    relation_id ~label:"ancestor thread id" params "ancestorThreadId"
  in
  let* attached =
    relation_id ~label:"attached thread parent id" params
      "attachedToThreadId"
  in
  Ok { included; excluded; parent; ancestor; attached }
