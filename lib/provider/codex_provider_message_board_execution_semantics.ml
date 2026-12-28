(* Completeness deepening round 48 (2026-12-25): message-board
   execution本体, semantic 1:1 at 52baeae.  Transcribes the
   executing layer earlier rounds left as verdict shaping —
   api.rs trait defaults and request shapes, types.rs wire
   flatten/skip rules, permissions.rs model budget loop,
   tools.rs bounded_read/mutation-budget/argument ladder,
   tools/selection+spec+arguments, in_memory.rs write path
   (limits, retry identity, recipient union, subscription
   or_insert, newest tracking) and queries.rs ordering/preview
   splits, local paging/json_search/subscriptions/options/
   catalog/export, host install/notify verdicts.  Overlap
   registered only: shaping from Codex_message_board and
   Codex_message_board_mcp_remote; nothing replaced.
   ococ overlap unchanged. *)

module B = Codex_message_board
module J = Codex_json
module U = Codex_encoding_utilities

let registry =
  [
    "board trait storage namespace default none";
    "board trait json search unsupported wording";
    "board trait channel description unsupported wording";
    "board trait read post texts unsupported wording";
    "board upsert append reject never substitute";
    "validate channel bytes edge control wording";
    "channel description max bytes deserialize";
    "page request default limit twenty";
    "sort direction wire newest oldest";
    "subscription change wire subscribe unsubscribe";
    "thread sort snake created activity";
    "post destination exactly one variant";
    "subscription target ordering channel thread";
    "page serialize results count has more cursor";
    "channel summary permissions description skip none";
    "channel page flatten board permissions last";
    "post preview flatten metadata before preview";
    "thread page root then flattened replies";
    "notification text layout truncated suffix";
    "permission denied tagged code skip none";
    "permission denied display prefix";
    "permission denied model budget halve ladder";
    "permission denied model truncated flag current limit";
    "permission denied model budget cap 768";
    "tools read only six parallel order";
    "tools discussion nine registration order";
    "tools get channel names shares get channels name";
    "tools arguments deny unknown fields";
    "tools nonzero arguments reject zero";
    "tools argument kib cap before parse";
    "tools response budget cap 11900";
    "tools mutation budget reserve caller target";
    "tools create channel description escape charge";
    "tools bounded read scale ladder stop at one";
    "tools bounded read metadata error wording";
    "tools handle over budget wording";
    "tools model error truncate 512 chars";
    "tools request id turn invocation code mode";
    "tools destination exactly one wording";
    "tools subscription target exactly one wording";
    "in memory post limits shared wording";
    "in memory retry identical returns original";
    "in memory retry conflict wording behavior included";
    "in memory recipients explicit union subscribers minus author";
    "in memory append no subscribe no notify";
    "in memory new channel subscribes discussion only";
    "in memory subscribe or insert preserves unsubscribe";
    "in memory newest last message by key";
    "in memory notice preview 150 concurrency 16";
    "queries list channels activity name reverse";
    "queries list threads created activity reverse";
    "queries search missing channel empty after strict";
    "queries preview chars split budgets";
    "queries read thread replies newest root preview";
    "queries read post offset limit scalar clamp";
    "cursor canonical six char no pad trailing bits";
    "cursor offset overflow wording";
    "case fold full expansions sharp s ligature";
    "local namespace validate database file names";
    "local subscriptions opt out statement pairs";
    "local json search escape needle choice";
    "local json pointer index strict leading zero";
    "local export name order cursor page twenty";
    "host install backend precedence injection mcp";
    "host notify skipped inactive oversized remote";
    "production agrees message board execution";
  ]

let registry_count = List.length registry

(* ---------- api.rs / types.rs ---------- *)

let trait_defaults =
  [ ("storage_namespace", "none");
    ("with_json_search", "searching nested JSON on a live message board");
    ("channel_description", "reading a channel description");
    ("read_post_texts_by_id", "reading a page of post bodies") ]

let page_request_default = B.mb_page_request_default
let validate_channel = B.mb_validate_channel
let channel_description = B.mb_channel_description_of_string

let sort_direction_wire = function
  | B.Mb_newest_first -> "NewestFirst"
  | B.Mb_oldest_first -> "OldestFirst"

let subscription_change_wire = function
  | B.Mb_sub_subscribe -> "Subscribe"
  | B.Mb_sub_unsubscribe -> "Unsubscribe"

let thread_sort_wire = B.mb_thread_sort_wire
let page_to_json = B.mb_page_to_json
let channel_summary_to_json = B.mb_channel_summary_to_json
let channel_page_to_json = B.mb_channel_page_to_json
let preview_to_json = B.mb_preview_to_json
let notification_text = B.mb_notification_text
let permission_denied_to_json = B.mb_permission_denied_to_json
let permission_denied_display = B.mb_permission_denied_display
let permission_denied_model_response =
  B.mb_permission_denied_model_response

(* ---------- tools.rs execution ladder ---------- *)

let tools_read_only = B.mb_tools_read_only
let tools_discussion = B.mb_tools_discussion
let tool_name = B.mb_tool_name
let tool_supports_parallel = B.mb_tool_supports_parallel
let arguments_unknown_field = B.mb_arguments_unknown_field

(* NonZeroU32 argument fields: 0 (or negative in this int
   surface) fails deserialization before any board call. *)
let nonzero_argument = function
  | None -> Ok None
  | Some n when n > 0 -> Ok (Some n)
  | Some _ -> Error "invalid value: integer `0`, expected a non-zero u32"

let page_limit = B.mb_page_limit
let preview_limit = B.mb_preview_limit
let read_limit_chars = B.mb_read_limit_chars
let direction_of_recent_first = B.mb_direction_of_recent_first
let check_mutation_budget = B.mb_check_mutation_budget
let create_channel_budget = B.mb_create_channel_budget
let bounded_read_scales = B.mb_bounded_read_scales
let bounded_read_error = B.mb_bounded_read_error
let handle_over_budget_error = B.mb_handle_over_budget_error
let model_error = B.mb_model_error
let request_id = B.mb_request_id
let destination_of_fields = B.mb_destination_of_fields
let subscription_target_of_fields = B.mb_subscription_target_of_fields
let arguments_verdict = B.mb_tool_arguments_verdict
let max_tool_response_bytes = B.mb_max_tool_response_bytes

(* bounded_read executed: fetch at scale 1,2,4... while the
   serialized result exceeds budget and largest/scale > 1;
   the first fitting result wins, otherwise the metadata
   wording.  Fetch errors propagate immediately. *)
let bounded_read ~budget ~largest_limit fetch =
  let rec go = function
    | [] -> Error bounded_read_error
    | scale :: rest -> (
        match fetch scale with
        | Error e -> Error e
        | Ok (serialized_len, value) ->
            if serialized_len <= budget then Ok value
            else if rest = [] then Error bounded_read_error
            else go rest)
  in
  go (bounded_read_scales largest_limit)

(* ---------- in_memory.rs write/query execution ---------- *)

let post_limits_verdict = B.mb_post_limits_verdict
let case_fold = B.mb_case_fold
let cursor_decode = B.mb_cursor_decode
let cursor_encode = B.mb_cursor_encode
let paginate = B.mb_paginate
let preview_chars = B.mb_preview_chars
let read_post_slice = B.mb_read_post_slice

(* Recipient union executed standalone: explicit agents in
   request order (deduped), then subscribed agents, author
   removed even when targeted; silent append has none. *)
let recipients ~behavior ~caller ~explicit ~subscribers =
  match behavior with
  | B.Mb_silent_append -> []
  | B.Mb_discussion ->
      let seen = ref [] in
      List.filter
        (fun agent ->
          if agent = caller || List.mem agent !seen then false
          else begin
            seen := agent :: !seen;
            true
          end)
        (explicit @ subscribers)

(* Subscription or_insert vs explicit change: posting keeps an
   explicit unsubscribe; set_subscription overwrites. *)
let subscription_after_post = function
  | Some change -> change
  | None -> B.Mb_sub_subscribe

let subscription_after_set _existing change = change

(* Query ordering keys: channels (activity, name) then reverse
   for newest; threads (timestamp, sequence) then reverse;
   search/read-thread always Reverse(key). *)
let channel_order ~direction entries =
  let sorted = List.sort compare entries in
  match direction with
  | B.Mb_newest_first -> List.rev sorted
  | B.Mb_oldest_first -> sorted

let search_order keys =
  List.sort (fun a b -> compare b a) keys

(* ---------- local board execution ---------- *)

let storage_namespace_validate = B.mb_storage_namespace_validate
let database_file = B.mb_database_file

let subscription_statements = function
  | B.Mb_sub_subscribe ->
      [ "DELETE FROM subscription_opt_outs WHERE board=? AND target=? AND agent=?";
        "INSERT OR IGNORE INTO subscriptions(board,target,agent) VALUES(?,?,?)" ]
  | B.Mb_sub_unsubscribe ->
      [ "DELETE FROM subscriptions WHERE board=? AND target=? AND agent=?";
        "INSERT OR IGNORE INTO subscription_opt_outs(board,target,agent) VALUES(?,?,?)" ]

let json_search_escape_needle = B.mb_json_search_escape_needle
let json_pointer = B.mb_json_pointer
let json_search_matches = B.mb_json_search_matches
let export_page_size = B.mb_export_page_size
let export_initial_cursor = B.mb_export_initial_cursor
let export_channel_order = B.mb_export_channel_order
let catalog_description_verdict = B.mb_catalog_description_verdict
let require_write = B.mb_require_write
let same_board = B.mb_same_board
let template_verdict = B.mb_template_verdict
let setup_verdict = B.mb_setup_verdict

(* ---------- host verdicts ---------- *)

let install_verdict = B.mb_install_verdict
let notify_verdict = B.mb_notify_verdict
let registry_open_verdict = B.mb_registry_open_verdict

let production_agrees () =
  case_fold "Stra\xc3\x9fe \xef\xac\x81le \xc4\xb0STANBUL"
  = "strasse file i\xcc\x87stanbul"
  && case_fold "\xce\xa3\xcf\x82" = "\xcf\x83\xcf\x83"
  && cursor_decode (Some (cursor_encode 0)) = Ok 0
  && cursor_decode (Some (cursor_encode 50 ^ "="))
     = Error "invalid cursor"
  && cursor_decode (Some "AAAAAB") = Error "invalid cursor"
  && page_limit (Some 0) = 1 && preview_limit (Some 0) = 1
  && read_limit_chars (Some 0) = 1
  && (match nonzero_argument (Some 0) with
      | Error _ -> true
      | Ok _ -> false)
  && recipients ~behavior:B.Mb_discussion ~caller:"a"
       ~explicit:[ "b"; "a"; "b" ] ~subscribers:[ "c"; "b" ]
     = [ "b"; "c" ]
  && recipients ~behavior:B.Mb_silent_append ~caller:"a"
       ~explicit:[ "b" ] ~subscribers:[ "c" ]
     = []
  && subscription_after_post (Some B.Mb_sub_unsubscribe)
     = B.Mb_sub_unsubscribe
  && bounded_read ~budget:10 ~largest_limit:8 (fun scale ->
         Ok (20 / scale, scale))
     = Ok 2
  && bounded_read ~budget:1 ~largest_limit:1 (fun _ -> Ok (5, ()))
     = Error bounded_read_error
  && json_pointer (J.arr [ J.int 1; J.int 2 ]) "/01" = None
  && json_pointer (J.arr [ J.int 1; J.int 2 ]) "/1"
     = Some (J.int 2)
  && channel_order ~direction:B.Mb_newest_first
       [ (5, "a"); (5, "b"); (9, "c") ]
     = [ (9, "c"); (5, "b"); (5, "a") ]
  && U.contains_substring (case_fold "STRASSE") (case_fold "stra\xc3\x9f")
  && List.length (subscription_statements B.Mb_sub_subscribe) = 2
