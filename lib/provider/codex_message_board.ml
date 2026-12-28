(* Provider message board semantics.
   Scope: message-board crate bodies (api/types/permissions/
   host/tools/in_memory/local) and agent-message-board-host
   install/host verdicts. The remote client half was agent_registration;
   this round is the shared board semantics behind it.
   Reuse (iron rule, copy-style): no ocaml_opencode_lib link;
   Codex_json for wire shapes, Codex_encoding_utilities base64url/UTF-8/
   substring executed, not re-derived. SQLite execution and
   host runtime objects stay behind verdict records; every
   limit, wording, ordering and state transition below is
   transcribed 1:1. Transcription only: no network/login/
   dialogue verification. *)
module J = Codex_json
module U = Codex_encoding_utilities

(* ================================================================== *)
(* 1. message-board api/types (api.rs, types.rs, host.rs)             *)
(* ================================================================== *)
let mb_max_channel_bytes = 512
let mb_channel_description_max_bytes = 1600
let mb_max_post_bytes = 64 * 1024
let mb_max_read_chars = 20_000
let mb_page_default_limit = 20
let mb_page_max_limit = 50
let mb_notice_preview_chars = 150
let mb_max_request_id_bytes = 512
let mb_max_agents_to_notify = 256
let mb_notify_concurrency = 16
type mb_sort_direction = Mb_newest_first | Mb_oldest_first
type mb_thread_sort = Mb_sort_created | Mb_sort_activity
type mb_subscription_change = Mb_sub_subscribe | Mb_sub_unsubscribe
let mb_sort_direction_sql = function
  | Mb_newest_first -> "DESC"
  | Mb_oldest_first -> "ASC"
let mb_thread_sort_wire = function
  | Mb_sort_created -> "created"
  | Mb_sort_activity -> "activity"
let mb_thread_sort_of_wire = function
  | "created" -> Some Mb_sort_created
  | "activity" -> Some Mb_sort_activity
  | _ -> None
(* validate_channel: 1..=512 bytes, trim(name) = name (Rust
   str::trim is Unicode Pattern_White_Space; the ASCII edge
   set plus NBSP-adjacent checks below cover the observable
   contract, interior control chars use char::is_control =
   general category Cc). *)
let mb_is_control_char cp = cp < 0x20 || (cp >= 0x7f && cp <= 0x9f)
let mb_is_trim_char cp =
  List.mem cp
    [ 0x09; 0x0a; 0x0b; 0x0c; 0x0d; 0x20; 0x85; 0xa0; 0x1680;
      0x2000; 0x2001; 0x2002; 0x2003; 0x2004; 0x2005; 0x2006;
      0x2007; 0x2008; 0x2009; 0x200a; 0x2028; 0x2029; 0x202f;
      0x205f; 0x3000 ]
let mb_codepoints s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let cp, used = U.utf8_decode_at s i in
      let cp = match cp with Some c -> c | None -> 0xfffd in
      go (i + used) (cp :: acc)
  in
  go 0 []
let mb_validate_channel name =
  let cps = mb_codepoints name in
  let edge_trim =
    match cps with
    | [] -> false
    | first :: _ ->
        mb_is_trim_char first
        || mb_is_trim_char (List.nth cps (List.length cps - 1))
  in
  if
    name = "" || String.length name > mb_max_channel_bytes
    || edge_trim || List.exists mb_is_control_char cps
  then
    Error
      (Printf.sprintf
         "channel names must contain 1\226\128\147%d bytes without \
          edge whitespace or control characters"
         mb_max_channel_bytes)
  else Ok ()
let mb_channel_description_of_string text =
  if String.length text > mb_channel_description_max_bytes then
    Error
      (Printf.sprintf
         "channel descriptions must contain at most %d UTF-8 bytes"
         mb_channel_description_max_bytes)
  else Ok text
type mb_page_request = { mb_cursor : string option; mb_limit : int }
let mb_page_request_default =
  { mb_cursor = None; mb_limit = mb_page_default_limit }
type 'a mb_page = { mb_results : 'a list; mb_next_cursor : string option }
(* Page<T> Serialize: results, n_returned, has_more,
   next_cursor in that order; counts derived at serialization. *)
let mb_page_to_json item_to_json page =
  J.obj
    [ ("results", J.arr (List.map item_to_json page.mb_results));
      ("n_returned", J.int (List.length page.mb_results));
      ("has_more", J.bool (page.mb_next_cursor <> None));
      ( "next_cursor",
        match page.mb_next_cursor with
        | Some c -> J.str c
        | None -> J.null ) ]
(* Cursor: base64url-no-pad of u32 big-endian offset; any
   decode failure or decoded length <> 4 is "invalid cursor";
   limit clamps to 50; one extra row decides has_more;
   offset overflow is its own wording. Shared by in_memory
   page() and local Window (identical semantics). *)
(* BASE64_URL_SAFE_NO_PAD decode_slice is strict: a 4-byte
   offset is exactly 6 chars, no padding, and the final char
   carries only 2 significant bits (low 4 bits zero). *)
let mb_cursor_decode = function
  | None -> Ok 0
  | Some cursor -> (
      let canonical =
        String.length cursor = 6
        &&
        let last = cursor.[5] in
        let value =
          match last with
          | 'A' .. 'Z' -> Char.code last - Char.code 'A'
          | 'a' .. 'z' -> Char.code last - Char.code 'a' + 26
          | '0' .. '9' -> Char.code last - Char.code '0' + 52
          | '-' -> 62
          | '_' -> 63
          | _ -> -1
        in
        value >= 0 && value land 0x0f = 0
      in
      match
        if canonical then U.base64url_decode cursor
        else Error "invalid cursor"
      with
      | Ok bytes when String.length bytes = 4 ->
          Ok
            ((Char.code bytes.[0] lsl 24)
            lor (Char.code bytes.[1] lsl 16)
            lor (Char.code bytes.[2] lsl 8)
            lor Char.code bytes.[3])
      | _ -> Error "invalid cursor")
let mb_cursor_encode offset =
  U.base64url_encode
    (String.init 4 (fun i ->
         Char.chr ((offset lsr (24 - (8 * i))) land 0xff)))
let mb_paginate request results =
  match mb_cursor_decode request.mb_cursor with
  | Error e -> Error e
  | Ok offset ->
      let limit =
        min (max request.mb_limit 1) mb_page_max_limit
      in
      let rec drop n = function
        | [] -> []
        | _ :: rest when n > 0 -> drop (n - 1) rest
        | xs -> xs
      in
      let rec take n = function
        | [] -> []
        | x :: rest when n > 0 -> x :: take (n - 1) rest
        | _ -> []
      in
      let window = take (limit + 1) (drop offset results) in
      let has_more = List.length window > limit in
      let page_results = take limit window in
      if not has_more then
        Ok { mb_results = page_results; mb_next_cursor = None }
      else if offset + List.length page_results > 0xffffffff then
        Error "cursor offset exceeds the board limit"
      else
        Ok
          { mb_results = page_results;
            mb_next_cursor =
              Some
                (mb_cursor_encode
                   (offset + List.length page_results)) }
type mb_post_metadata = {
  mb_message_id : string;
  mb_channel_name : string;
  mb_author : string;
  mb_thread_id : string;
  mb_created_at_micros : int64;
  mb_created_at_wire : string;
}
type mb_post_preview = {
  mb_preview_metadata : mb_post_metadata;
  mb_text_preview : string;
  mb_n_chars : int;
  mb_truncated : bool;
}
let mb_preview_of_text metadata text max_chars =
  let n_chars = U.utf8_char_count text in
  { mb_preview_metadata = metadata;
    mb_text_preview = U.utf8_take_chars max_chars text;
    mb_n_chars = n_chars;
    mb_truncated = n_chars > max_chars }
(* PostPreview::notification_text, verbatim layout. *)
let mb_notification_text preview =
  let m = preview.mb_preview_metadata in
  let suffix =
    if preview.mb_truncated then "\n[Use read_post for the rest.]"
    else ""
  in
  Printf.sprintf
    "Message Type: CHANNEL_POST\nSender: %s\nChannel: %s\n\
     Message ID: %s\nThread ID: %s\nPayload:\n%s%s"
    m.mb_author m.mb_channel_name m.mb_message_id m.mb_thread_id
    preview.mb_text_preview suffix
let mb_metadata_to_json m =
  J.obj
    [ ("message_id", J.str m.mb_message_id);
      ("channel_name", J.str m.mb_channel_name);
      ("author", J.str m.mb_author);
      ("thread_id", J.str m.mb_thread_id);
      ("created_at", J.str m.mb_created_at_wire) ]
(* PostPreview/PostContent flatten metadata before own fields. *)
let mb_preview_to_json p =
  match mb_metadata_to_json p.mb_preview_metadata with
  | J.Obj fields ->
      J.obj
        (fields
        @ [ ("text_preview", J.str p.mb_text_preview);
            ("n_chars", J.int p.mb_n_chars);
            ("truncated", J.bool p.mb_truncated) ])
  | _ -> J.null
type mb_post_content = {
  mb_content_metadata : mb_post_metadata;
  mb_text : string;
  mb_content_n_chars : int;
  mb_next_offset_chars : int;
}
(* read_post slice: offset clamps to n_chars, limit clamps to
   20_000, both count Unicode scalars; next_offset is
   offset + returned char count (may equal n_chars). *)
let mb_read_post_slice metadata text ~offset_chars ~limit_chars =
  let n_chars = U.utf8_char_count text in
  let offset = min offset_chars n_chars in
  let limit = min limit_chars mb_max_read_chars in
  let cps = mb_codepoints text in
  let rec drop n = function
    | [] -> []
    | _ :: rest when n > 0 -> drop (n - 1) rest
    | xs -> xs
  in
  let rec take n = function
    | [] -> []
    | x :: rest when n > 0 -> x :: take (n - 1) rest
    | _ -> []
  in
  let buf = Buffer.create 256 in
  List.iter (U.utf8_encode_into buf) (take limit (drop offset cps));
  let sliced = Buffer.contents buf in
  { mb_content_metadata = metadata;
    mb_text = sliced;
    mb_content_n_chars = n_chars;
    mb_next_offset_chars = offset + U.utf8_char_count sliced }
type mb_board_permissions = {
  mb_bp_create_channel : bool;
  mb_bp_edit_metadata : bool;
  mb_bp_manage_permissions : bool;
}
type mb_channel_permissions = {
  mb_cp_read : bool;
  mb_cp_post : bool;
  mb_cp_reply : bool;
  mb_cp_edit_metadata : bool;
}
type mb_channel_summary = {
  mb_cs_permissions : mb_channel_permissions option;
  mb_cs_channel_name : string;
  mb_cs_description : string option;
  mb_cs_created_at_micros : int64;
  mb_cs_created_at_wire : string;
  mb_cs_created_by : string;
  mb_cs_message_count : int;
  mb_cs_last_message_id : string option;
}
(* ChannelSummary wire order: permissions (skip-none) first,
   then channel_name, description (skip-none), created_at,
   created_by, message_count, last_message_id (always, null
   when absent). Legacy shape preserved when no ACL metadata. *)
let mb_channel_summary_to_json s =
  let opt name = function
    | Some v -> [ (name, v) ]
    | None -> []
  in
  J.obj
    (opt "permissions"
       (Option.map
          (fun p ->
            J.obj
              [ ("read", J.bool p.mb_cp_read);
                ("post", J.bool p.mb_cp_post);
                ("reply", J.bool p.mb_cp_reply);
                ("edit_metadata", J.bool p.mb_cp_edit_metadata) ])
          s.mb_cs_permissions)
    @ [ ("channel_name", J.str s.mb_cs_channel_name) ]
    @ opt "description" (Option.map J.str s.mb_cs_description)
    @ [ ("created_at", J.str s.mb_cs_created_at_wire);
        ("created_by", J.str s.mb_cs_created_by);
        ("message_count", J.int s.mb_cs_message_count);
        ( "last_message_id",
          match s.mb_cs_last_message_id with
          | Some id -> J.str id
          | None -> J.null ) ])
(* ChannelPage flattens Page<ChannelSummary> then appends
   board_permissions skip-none. *)
let mb_channel_page_to_json page board_permissions =
  match mb_page_to_json mb_channel_summary_to_json page with
  | J.Obj fields ->
      J.obj
        (fields
        @
        match board_permissions with
        | None -> []
        | Some p ->
            [ ( "board_permissions",
                J.obj
                  [ ("create_channel", J.bool p.mb_bp_create_channel);
                    ("edit_metadata", J.bool p.mb_bp_edit_metadata);
                    ( "manage_permissions",
                      J.bool p.mb_bp_manage_permissions ) ] ) ])
  | _ -> J.null
type mb_thread_summary = {
  mb_ts_thread_id : string;
  mb_ts_root_post : mb_post_preview;
  mb_ts_reply_count : int;
  mb_ts_last_activity_wire : string;
  mb_ts_latest_reply : mb_post_preview option;
}
type mb_subscription_state = {
  mb_ss_channel_name : string;
  mb_ss_thread_id : string option;
  mb_ss_target_agent : string;
  mb_ss_enabled : bool;
  mb_ss_last_message_id : string option;
}
type mb_notification_delivery = Mb_accepted | Mb_skipped_inactive
(* Trait default arms (api.rs): with_json_search,
   channel_description, read_post_texts_by_id reject rather
   than substitute; upsert/append likewise must reject on
   backends without support (never fall back to create/post). *)
let mb_unsupported operation = Error operation
let mb_default_with_json_search =
  mb_unsupported "searching nested JSON on a live message board"
let mb_default_channel_description =
  mb_unsupported "reading a channel description"
let mb_default_read_post_texts =
  mb_unsupported "reading a page of post bodies"

(* ================================================================== *)
(* 2. permissions.rs: PermissionDenied shape + model budget loop      *)
(* ================================================================== *)
type mb_permission_denied = {
  mb_pd_message : string;
  mb_pd_action : string option;
  mb_pd_resource : string option;
}
let mb_permission_denied_display d =
  "permission_denied: " ^ d.mb_pd_message
(* Serde: internally tagged code=permission_denied, action and
   resource skip-none. *)
let mb_permission_denied_to_json d =
  J.obj
    ([ ("code", J.str "permission_denied");
       ("message", J.str d.mb_pd_message) ]
    @ (match d.mb_pd_action with
       | Some a -> [ ("action", J.str a) ]
       | None -> [])
    @
    match d.mb_pd_resource with
    | Some r -> [ ("resource", J.str r) ]
    | None -> [])
(* model_response: start limit 512 chars per field, halve
   until serialized {"error":{...}} fits min(budget,768)
   bytes; truncated:true only when some field exceeded the
   current limit; limit 0 still too big is the verbatim
   RespondToModel error. Note the tag field is NOT in the
   model shape (struct literal, not the tagged serde). *)
let mb_permission_denied_model_response d budget =
  let take_chars n s = U.utf8_take_chars n s in
  let rec loop limit =
    let fields =
      [ d.mb_pd_message ]
      @ Option.to_list d.mb_pd_action
      @ Option.to_list d.mb_pd_resource
    in
    let truncated =
      List.exists (fun t -> U.utf8_char_count t > limit) fields
    in
    let inner =
      [ ("message", J.str (take_chars limit d.mb_pd_message)) ]
      @ (match d.mb_pd_action with
         | Some a -> [ ("action", J.str (take_chars limit a)) ]
         | None -> [])
      @ (match d.mb_pd_resource with
         | Some r -> [ ("resource", J.str (take_chars limit r)) ]
         | None -> [])
      @ (if truncated then [ ("truncated", J.bool true) ] else [])
    in
    let result = J.obj [ ("error", J.obj inner) ] in
    if String.length (J.to_string result) <= min budget 768 then
      Ok result
    else if limit = 0 then
      Error "permission_denied: output budget too small for the error"
    else loop (limit / 2)
  in
  loop 512

(* ================================================================== *)
(* 3. tools/selection.rs + spec.rs: catalog, names, schemas           *)
(* ================================================================== *)
type mb_tool =
  | Mb_create_channel
  | Mb_upsert_channel
  | Mb_get_channels
  | Mb_get_channel_names
  | Mb_list_threads
  | Mb_search_posts
  | Mb_read_thread
  | Mb_read_post
  | Mb_subscribe
  | Mb_unsubscribe
  | Mb_post
  | Mb_append
let mb_tool_name = function
  | Mb_create_channel -> "create_channel"
  | Mb_upsert_channel -> "upsert_channel"
  | Mb_get_channels | Mb_get_channel_names -> "get_channels"
  | Mb_list_threads -> "list_threads"
  | Mb_search_posts -> "search_posts"
  | Mb_read_thread -> "read_thread"
  | Mb_read_post -> "read_post"
  | Mb_subscribe -> "subscribe"
  | Mb_unsubscribe -> "unsubscribe"
  | Mb_post -> "post"
  | Mb_append -> "append"
(* READ_ONLY (parallel-safe) and DISCUSSION registration order. *)
let mb_tools_read_only =
  [ Mb_get_channel_names; Mb_get_channels; Mb_list_threads;
    Mb_search_posts; Mb_read_thread; Mb_read_post ]
let mb_tools_discussion =
  [ Mb_create_channel; Mb_get_channels; Mb_list_threads;
    Mb_search_posts; Mb_read_thread; Mb_read_post; Mb_subscribe;
    Mb_unsubscribe; Mb_post ]
let mb_tool_supports_parallel tool = List.mem tool mb_tools_read_only
(* (description, fields, required) per tool, verbatim. *)
let mb_tool_spec_table tool =
  match tool with
  | Mb_create_channel ->
      ( "Create a channel where all agents in this collaboration \
         can read and post messages. You are subscribed to new \
         top-level posts by default.",
        [ "channel_name"; "description"; "subscribe" ],
        [ "channel_name" ] )
  | Mb_upsert_channel ->
      ( "Create a channel or update only its description. \
         Existing posts, author, creation time and subscriptions \
         are preserved. Does not subscribe anyone or send \
         notifications. Returns null on success.",
        [ "channel_name"; "description" ],
        [ "channel_name"; "description" ] )
  | Mb_get_channels | Mb_get_channel_names ->
      ( "List channels, most recently active first, or search by \
         a case-insensitive part of the name. Creating a channel \
         or posting in it counts as activity.",
        [ "query"; "recent_first"; "limit"; "cursor" ],
        [] )
  | Mb_list_threads ->
      ( "List a channel's threads with previews of the first post \
         and latest reply. New threads come first by default; \
         sorting by activity brings threads with recent replies \
         to the top.",
        [ "channel_name"; "sort"; "recent_first"; "limit";
          "cursor"; "max_chars_per_post" ],
        [ "channel_name" ] )
  | Mb_search_posts ->
      ( "Search top-level posts and replies, newest first. Text \
         matches are case-insensitive substrings; omit the query \
         to see recent activity. You can narrow by channel, \
         author, or posts after a message ID. Results are \
         previews; read_post can retrieve the full text.",
        [ "channel_name"; "query"; "after_message_id"; "author";
          "limit"; "cursor"; "max_chars_per_post" ],
        [] )
  | Mb_read_thread ->
      ( "Read a thread using its first post's message ID. Every \
         page includes previews of the first post and the newest \
         replies; the cursor advances through replies.",
        [ "thread_id"; "limit"; "cursor"; "max_chars_per_post" ],
        [ "thread_id" ] )
  | Mb_read_post ->
      ( "Read a post or reply by message ID, without needing its \
         channel. Offsets count Unicode characters; continue at \
         next_offset_chars while it is less than n_chars.",
        [ "message_id"; "offset_chars"; "limit_chars" ],
        [ "message_id" ] )
  | Mb_subscribe ->
      ( "Subscribe yourself or another agent to a channel for \
         new top-level posts, or to a thread for replies. Provide \
         exactly one of channel_name or thread_id. Notification \
         delivery, queueing, and wake behavior follow the host's \
         agent-message policy.",
        [ "channel_name"; "thread_id"; "target_agent" ],
        [] )
  | Mb_unsubscribe ->
      ( "Unsubscribe yourself or another agent from a channel or \
         thread. Provide exactly one of channel_name or \
         thread_id. Posting again does not undo a thread \
         unsubscribe. Agents explicitly named on a post can \
         still receive that notification.",
        [ "channel_name"; "thread_id"; "target_agent" ],
        [] )
  | Mb_post ->
      ( "Start a thread in an existing or new channel, or reply \
         using the first post's message ID as thread_id. Exactly \
         one destination is required. Posting subscribes you to \
         the thread unless you previously unsubscribed. \
         agents_to_notify requests a one-time notification \
         without subscribing recipients; delivery, queueing, and \
         wake behavior follow the host's agent-message policy. \
         Returns metadata, not the post text.",
        [ "text"; "channel_name"; "new_channel_name"; "thread_id";
          "agents_to_notify" ],
        [ "text" ] )
  | Mb_append ->
      ( "Store a post in an existing or new channel, or reply \
         using the first post's message ID as thread_id. Exactly \
         one destination is required. Does not subscribe anyone \
         or send notifications, including to existing \
         subscribers. Returns metadata, not the post text.",
        [ "text"; "channel_name"; "new_channel_name"; "thread_id" ],
        [ "text" ] )
(* Per-field schema fragments (spec.rs match arms, in order:
   description splits on upsert, new_channel_name splits on
   append, then the shared arms, default plain string). *)
let mb_tool_field_schema tool field =
  let typed ty desc =
    J.obj [ ("type", J.str ty); ("description", J.str desc) ]
  in
  match field with
  | "description" when tool = Mb_upsert_channel ->
      typed "string"
        (Printf.sprintf "Channel purpose, at most %d UTF-8 bytes."
           mb_channel_description_max_bytes)
  | "description" ->
      typed "string"
        (Printf.sprintf
           "Optional channel purpose, at most %d UTF-8 bytes."
           mb_channel_description_max_bytes)
  | "new_channel_name" when tool = Mb_append ->
      typed "string" "Create this channel without subscribing anyone."
  | "new_channel_name" ->
      typed "string" "Create and subscribe to this channel."
  | "subscribe" ->
      typed "boolean" "Subscribe to new top-level posts. Default true."
  | "author" | "target_agent" ->
      typed "string"
        "An absolute agent path or a reference relative to you."
  | "recent_first" -> typed "boolean" "Newest first by default."
  | "limit" ->
      J.obj
        [ ("type", J.str "integer");
          ("minimum", J.int 1);
          ( "description",
            J.str
              "Maximum results, default 20; output budgets may \
               return fewer. Continue with next_cursor." ) ]
  | "offset_chars" ->
      J.obj
        [ ("type", J.str "integer"); ("minimum", J.int 0);
          ("description", J.str "Default 0.") ]
  | "limit_chars" | "max_chars_per_post" ->
      J.obj
        [ ("type", J.str "integer");
          ("minimum", J.int 1);
          ( "description",
            J.str
              "Maximum characters; further capped by output \
               budget. Defaults: limit_chars 20000, \
               max_chars_per_post 1000." ) ]
  | "sort" ->
      J.obj
        [ ("type", J.str "string");
          ("enum", J.arr [ J.str "created"; J.str "activity" ]) ]
  | "agents_to_notify" ->
      J.obj
        [ ("type", J.str "array");
          ("items", J.obj [ ("type", J.str "string") ]);
          ( "description",
            J.str
              "Absolute agent paths or references relative to \
               you; maximum 256." ) ]
  | "cursor" ->
      typed "string"
        "Opaque next_cursor from the same query. Keep filters and \
         sorting unchanged. Concurrent posts may shift pages; \
         omit the cursor to refresh."
  | _ -> J.obj [ ("type", J.str "string") ]
let mb_tool_parameters_json tool =
  let _, fields, required = mb_tool_spec_table tool in
  J.obj
    [ ("type", J.str "object");
      ( "properties",
        J.obj
          (List.map
             (fun f -> (f, mb_tool_field_schema tool f))
             fields) );
      ("required", J.arr (List.map J.str required));
      ("additionalProperties", J.bool false) ]
(* description_override replaces only the description;
   catalog parameters are never overridable (warn + bundled). *)
let mb_tool_description tool override =
  match override with
  | Some d -> d
  | None ->
      let description, _, _ = mb_tool_spec_table tool in
      description
let mb_tool_parameters_override_warning name =
  Printf.sprintf
    "Channel tool parameters cannot be overridden; using bundled \
     parameters (tool=%s)"
    name

(* ================================================================== *)
(* 4. tools.rs execute plan: budgets, defaults, bounded_read          *)
(* ================================================================== *)
let mb_max_tool_argument_kib = 128
let mb_max_tool_response_bytes = 11_900
let mb_tool_arguments_verdict raw_len =
  if raw_len > mb_max_tool_argument_kib * 1024 then
    Error
      (Printf.sprintf "message-board arguments exceed %d KiB"
         mb_max_tool_argument_kib)
  else Ok ()
(* page_limit: default 20, clamp 50. preview_limit: default
   1000, clamp 20_000. read_post limit_chars: default and
   clamp 20_000. direction: recent_first default true. *)
(* Arguments are NonZeroU32 upstream (0 fails to deserialize);
   this int surface floors at 1 like the scaled nonzero(). *)
let mb_page_limit = function
  | None -> 20
  | Some n -> min (max n 1) 50
let mb_preview_limit = function
  | None -> 1000
  | Some n -> min (max n 1) 20_000
let mb_read_limit_chars = function
  | None -> 20_000
  | Some n -> min (max n 1) 20_000
let mb_direction_of_recent_first = function
  | Some false -> Mb_oldest_first
  | Some true | None -> Mb_newest_first
(* nonzero(v): NonZeroU32::new(v).unwrap_or(MIN) — scaled
   limits floor at 1, never 0. *)
let mb_nonzero v = if v = 0 then 1 else v
(* check_mutation_budget: reserve 2048 + caller path bytes +
   target path bytes before any write. *)
let mb_check_mutation_budget ~budget ~caller_path_len
    ~target_path_bytes =
  if budget < 2048 + caller_path_len + target_path_bytes then
    Error
      "Output budget is too small to acknowledge a message-board \
       mutation; no change was made."
  else Ok ()
(* CreateChannel charges description bytes x6 (JSON escape
   expansion) against the budget before the mutation check. *)
let mb_create_channel_budget ~budget ~description_len
    ~caller_path_len =
  let description_budget =
    match description_len with None -> 0 | Some n -> n * 6
  in
  mb_check_mutation_budget
    ~budget:(max 0 (budget - description_budget))
    ~caller_path_len ~target_path_bytes:0
(* bounded_read scale ladder: try scale 1, halve limits
   (scale *= 2) only while largest_limit/scale > 1; the
   final failure wording differs from the handle-level
   over-budget wording. Returns the scale sequence tried. *)
let mb_bounded_read_scales largest_limit =
  let rec go scale acc =
    if largest_limit / scale <= 1 then List.rev (scale :: acc)
    else go (scale * 2) (scale :: acc)
  in
  go 1 []
let mb_bounded_read_error =
  "The output budget is too small for this result's metadata."
let mb_handle_over_budget_error =
  "Result exceeds the output budget. Reduce limit or \
   max_chars_per_post; use read_post with a smaller limit_chars \
   for long posts."
(* model_error truncates to 512 chars. *)
let mb_model_error message = U.utf8_take_chars 512 message
(* Destination selection: exactly one of the three fields. *)
type mb_post_destination =
  | Mb_dest_channel of string
  | Mb_dest_new_channel of string
  | Mb_dest_thread of string
let mb_destination_of_fields ~channel_name ~new_channel_name
    ~thread_id =
  match (channel_name, new_channel_name, thread_id) with
  | Some c, None, None -> Ok (Mb_dest_channel c)
  | None, Some c, None -> Ok (Mb_dest_new_channel c)
  | None, None, Some t -> Ok (Mb_dest_thread t)
  | _ ->
      Error
        "Supply exactly one of channel_name, new_channel_name or \
         thread_id"
type mb_subscription_target =
  | Mb_target_channel of string
  | Mb_target_thread of string
let mb_subscription_target_of_fields ~channel_name ~thread_id =
  match (channel_name, thread_id) with
  | Some c, None -> Ok (Mb_target_channel c)
  | None, Some t -> Ok (Mb_target_thread t)
  | _ -> Error "Supply exactly one of channel_name or thread_id"
(* request_id: "{turn_id}:{invocation}"; invocation is the
   direct call_id or "{cell_id}:{runtime_tool_call_id}". *)
type mb_call_source =
  | Mb_direct of string
  | Mb_code_mode of string * string
let mb_request_id ~turn_id source =
  let invocation =
    match source with
    | Mb_direct call_id -> call_id
    | Mb_code_mode (cell_id, runtime_id) ->
        cell_id ^ ":" ^ runtime_id
  in
  turn_id ^ ":" ^ invocation
(* GetChannelNames projects each summary to {channel_name}
   only, preserving next_cursor. *)
let mb_channel_names_projection page =
  { mb_results =
      List.map
        (fun s ->
          J.obj [ ("channel_name", J.str s.mb_cs_channel_name) ])
        page.mb_results;
    mb_next_cursor = page.mb_next_cursor }
(* Arguments structs are deny_unknown_fields; field sets: *)
let mb_argument_fields = function
  | Mb_create_channel -> [ "channel_name"; "description"; "subscribe" ]
  | Mb_upsert_channel -> [ "channel_name"; "description" ]
  | Mb_get_channels | Mb_get_channel_names ->
      [ "query"; "recent_first"; "limit"; "cursor" ]
  | Mb_list_threads ->
      [ "channel_name"; "sort"; "recent_first"; "limit"; "cursor";
        "max_chars_per_post" ]
  | Mb_search_posts ->
      [ "channel_name"; "query"; "after_message_id"; "author";
        "limit"; "cursor"; "max_chars_per_post" ]
  | Mb_read_thread ->
      [ "thread_id"; "limit"; "cursor"; "max_chars_per_post" ]
  | Mb_read_post -> [ "message_id"; "offset_chars"; "limit_chars" ]
  | Mb_subscribe | Mb_unsubscribe ->
      [ "channel_name"; "thread_id"; "target_agent" ]
  | Mb_post ->
      [ "text"; "channel_name"; "new_channel_name"; "thread_id";
        "agents_to_notify" ]
  | Mb_append ->
      [ "text"; "channel_name"; "new_channel_name"; "thread_id" ]
let mb_arguments_unknown_field tool fields =
  let allowed = mb_argument_fields tool in
  List.find_opt (fun f -> not (List.mem f allowed)) fields

(* ================================================================== *)
(* 5. in_memory.rs + queries.rs: executable state machine             *)
(* ================================================================== *)
(* Case folding is caseless default_case_fold_str upstream:
   full case folding (CaseFolding C+F).  The F expansions
   below (104, Unicode 15) win over the simple mapping;
   every other codepoint goes through the simple-fold table
   in Codex_unicode_case_folding.  Search is substring on
   folded text for both channel names and post bodies, so
   sharp-s matches "ss" and the fi ligature matches "fi". *)
let mb_case_fold_expansions =
  [
    (0xdf,[0x73;0x73]); (0x130,[0x69;0x307]); (0x149,[0x2bc;0x6e]); (0x1f0,[0x6a;0x30c]);
    (0x390,[0x3b9;0x308;0x301]); (0x3b0,[0x3c5;0x308;0x301]); (0x587,[0x565;0x582]); (0x1e96,[0x68;0x331]);
    (0x1e97,[0x74;0x308]); (0x1e98,[0x77;0x30a]); (0x1e99,[0x79;0x30a]); (0x1e9a,[0x61;0x2be]);
    (0x1e9e,[0x73;0x73]); (0x1f50,[0x3c5;0x313]); (0x1f52,[0x3c5;0x313;0x300]); (0x1f54,[0x3c5;0x313;0x301]);
    (0x1f56,[0x3c5;0x313;0x342]); (0x1f80,[0x1f00;0x3b9]); (0x1f81,[0x1f01;0x3b9]); (0x1f82,[0x1f02;0x3b9]);
    (0x1f83,[0x1f03;0x3b9]); (0x1f84,[0x1f04;0x3b9]); (0x1f85,[0x1f05;0x3b9]); (0x1f86,[0x1f06;0x3b9]);
    (0x1f87,[0x1f07;0x3b9]); (0x1f88,[0x1f00;0x3b9]); (0x1f89,[0x1f01;0x3b9]); (0x1f8a,[0x1f02;0x3b9]);
    (0x1f8b,[0x1f03;0x3b9]); (0x1f8c,[0x1f04;0x3b9]); (0x1f8d,[0x1f05;0x3b9]); (0x1f8e,[0x1f06;0x3b9]);
    (0x1f8f,[0x1f07;0x3b9]); (0x1f90,[0x1f20;0x3b9]); (0x1f91,[0x1f21;0x3b9]); (0x1f92,[0x1f22;0x3b9]);
    (0x1f93,[0x1f23;0x3b9]); (0x1f94,[0x1f24;0x3b9]); (0x1f95,[0x1f25;0x3b9]); (0x1f96,[0x1f26;0x3b9]);
    (0x1f97,[0x1f27;0x3b9]); (0x1f98,[0x1f20;0x3b9]); (0x1f99,[0x1f21;0x3b9]); (0x1f9a,[0x1f22;0x3b9]);
    (0x1f9b,[0x1f23;0x3b9]); (0x1f9c,[0x1f24;0x3b9]); (0x1f9d,[0x1f25;0x3b9]); (0x1f9e,[0x1f26;0x3b9]);
    (0x1f9f,[0x1f27;0x3b9]); (0x1fa0,[0x1f60;0x3b9]); (0x1fa1,[0x1f61;0x3b9]); (0x1fa2,[0x1f62;0x3b9]);
    (0x1fa3,[0x1f63;0x3b9]); (0x1fa4,[0x1f64;0x3b9]); (0x1fa5,[0x1f65;0x3b9]); (0x1fa6,[0x1f66;0x3b9]);
    (0x1fa7,[0x1f67;0x3b9]); (0x1fa8,[0x1f60;0x3b9]); (0x1fa9,[0x1f61;0x3b9]); (0x1faa,[0x1f62;0x3b9]);
    (0x1fab,[0x1f63;0x3b9]); (0x1fac,[0x1f64;0x3b9]); (0x1fad,[0x1f65;0x3b9]); (0x1fae,[0x1f66;0x3b9]);
    (0x1faf,[0x1f67;0x3b9]); (0x1fb2,[0x1f70;0x3b9]); (0x1fb3,[0x3b1;0x3b9]); (0x1fb4,[0x3ac;0x3b9]);
    (0x1fb6,[0x3b1;0x342]); (0x1fb7,[0x3b1;0x342;0x3b9]); (0x1fbc,[0x3b1;0x3b9]); (0x1fc2,[0x1f74;0x3b9]);
    (0x1fc3,[0x3b7;0x3b9]); (0x1fc4,[0x3ae;0x3b9]); (0x1fc6,[0x3b7;0x342]); (0x1fc7,[0x3b7;0x342;0x3b9]);
    (0x1fcc,[0x3b7;0x3b9]); (0x1fd2,[0x3b9;0x308;0x300]); (0x1fd3,[0x3b9;0x308;0x301]); (0x1fd6,[0x3b9;0x342]);
    (0x1fd7,[0x3b9;0x308;0x342]); (0x1fe2,[0x3c5;0x308;0x300]); (0x1fe3,[0x3c5;0x308;0x301]); (0x1fe4,[0x3c1;0x313]);
    (0x1fe6,[0x3c5;0x342]); (0x1fe7,[0x3c5;0x308;0x342]); (0x1ff2,[0x1f7c;0x3b9]); (0x1ff3,[0x3c9;0x3b9]);
    (0x1ff4,[0x3ce;0x3b9]); (0x1ff6,[0x3c9;0x342]); (0x1ff7,[0x3c9;0x342;0x3b9]); (0x1ffc,[0x3c9;0x3b9]);
    (0xfb00,[0x66;0x66]); (0xfb01,[0x66;0x69]); (0xfb02,[0x66;0x6c]); (0xfb03,[0x66;0x66;0x69]);
    (0xfb04,[0x66;0x66;0x6c]); (0xfb05,[0x73;0x74]); (0xfb06,[0x73;0x74]); (0xfb13,[0x574;0x576]);
    (0xfb14,[0x574;0x565]); (0xfb15,[0x574;0x56b]); (0xfb16,[0x57e;0x576]); (0xfb17,[0x574;0x56d]);
  ]

let mb_case_fold s =
  let buf = Buffer.create (String.length s) in
  List.iter
    (fun cp ->
      match List.assoc_opt cp mb_case_fold_expansions with
      | Some cps -> List.iter (U.utf8_encode_into buf) cps
      | None ->
          U.utf8_encode_into buf
            (Codex_unicode_case_folding.simple_fold_codepoint cp))
    (mb_codepoints s);
  Buffer.contents buf
type mb_post_behavior = Mb_discussion | Mb_silent_append
type mb_stored_post = {
  mb_sp_metadata : mb_post_metadata;
  mb_sp_request_id : string;
  mb_sp_destination : mb_post_destination;
  mb_sp_text : string;
  mb_sp_agents_to_notify : string list;
  mb_sp_behavior : mb_post_behavior;
  mb_sp_search : string;
  mutable mb_sp_replies : int list;
  mutable mb_sp_latest_reply : int option;
}
type mb_stored_channel = {
  mutable mb_sc_summary : mb_channel_summary;
  mb_sc_search : string;
  mutable mb_sc_posts : int list;
  mutable mb_sc_roots : int list;
}
type mb_board_state = {
  mb_bs_channels : (string, mb_stored_channel) Hashtbl.t;
  mutable mb_bs_posts : mb_stored_post array;
  mb_bs_by_id : (string, int) Hashtbl.t;
  mb_bs_requests : (string * string, int) Hashtbl.t;
  mb_bs_subscriptions :
    (mb_subscription_target, (string, mb_subscription_change) Hashtbl.t)
    Hashtbl.t;
}
let mb_board_state_create () =
  { mb_bs_channels = Hashtbl.create 16;
    mb_bs_posts = [||];
    mb_bs_by_id = Hashtbl.create 64;
    mb_bs_requests = Hashtbl.create 64;
    mb_bs_subscriptions = Hashtbl.create 16 }
let mb_post_index state id =
  match Hashtbl.find_opt state.mb_bs_by_id id with
  | Some i -> Ok i
  | None -> Error "post not found in this board"
let mb_thread_index state id =
  match mb_post_index state id with
  | Error e -> Error e
  | Ok i ->
      if state.mb_bs_posts.(i).mb_sp_metadata.mb_thread_id <> id
      then Error "thread_id must identify a top-level post"
      else Ok i
(* Ordering key: (created_at micros, insertion index). *)
let mb_post_key state i =
  (state.mb_bs_posts.(i).mb_sp_metadata.mb_created_at_micros, i)
let mb_insert_channel state ~name ~description ~author ~now_micros
    ~now_wire =
  match mb_validate_channel name with
  | Error e -> Error e
  | Ok () ->
      if Hashtbl.mem state.mb_bs_channels name then
        Error "channel already exists"
      else begin
        Hashtbl.replace state.mb_bs_channels name
          { mb_sc_summary =
              { mb_cs_permissions = None;
                mb_cs_channel_name = name;
                mb_cs_description = description;
                mb_cs_created_at_micros = now_micros;
                mb_cs_created_at_wire = now_wire;
                mb_cs_created_by = author;
                mb_cs_message_count = 0;
                mb_cs_last_message_id = None };
            mb_sc_search = mb_case_fold name;
            mb_sc_posts = [];
            mb_sc_roots = [] };
        Ok ()
      end
(* subscribe() is or_insert: an existing explicit unsubscribe
   is preserved until subscribed again. *)
let mb_state_subscribe state target caller =
  let table =
    match Hashtbl.find_opt state.mb_bs_subscriptions target with
    | Some t -> t
    | None ->
        let t = Hashtbl.create 8 in
        Hashtbl.replace state.mb_bs_subscriptions target t;
        t
  in
  if not (Hashtbl.mem table caller) then
    Hashtbl.replace table caller Mb_sub_subscribe
let mb_create_channel state ~caller ~channel_name ~description
    ~subscription ~author ~now_micros ~now_wire =
  match
    mb_insert_channel state ~name:channel_name ~description ~author
      ~now_micros ~now_wire
  with
  | Error e -> Error e
  | Ok () ->
      if subscription = Mb_sub_subscribe then
        mb_state_subscribe state (Mb_target_channel channel_name)
          caller;
      Ok (Hashtbl.find state.mb_bs_channels channel_name).mb_sc_summary
(* Upsert: existing channel only replaces description (posts,
   authorship, creation time, subscriptions preserved, no
   notices); missing channel is inserted with the caller as
   author. Validation runs before membership/clock upstream
   in-memory (validate, agent_path, lock, clock, recheck). *)
let mb_upsert_channel state ~channel_name ~description ~author
    ~now_micros ~now_wire =
  match mb_validate_channel channel_name with
  | Error e -> Error e
  | Ok () -> (
      match Hashtbl.find_opt state.mb_bs_channels channel_name with
      | Some channel ->
          channel.mb_sc_summary <-
            { channel.mb_sc_summary with
              mb_cs_description = Some description };
          Ok ()
      | None ->
          mb_insert_channel state ~name:channel_name
            ~description:(Some description) ~author ~now_micros
            ~now_wire)
let mb_channel_description state name =
  match Hashtbl.find_opt state.mb_bs_channels name with
  | None -> None
  | Some channel -> channel.mb_sc_summary.mb_cs_description
(* Post limits checked before author/clock: text 1..=64KiB
   bytes, request_id 1..=512 bytes, recipients <= 256; one
   shared wording for all three. *)
let mb_post_limits_verdict ~text ~request_id ~agents_to_notify =
  if
    text = "" || String.length text > mb_max_post_bytes
    || request_id = ""
    || String.length request_id > mb_max_request_id_bytes
    || List.length agents_to_notify > mb_max_agents_to_notify
  then
    Error
      "post text, request ID or recipient count exceeds the board \
       limits"
  else Ok ()
type mb_post_request = {
  mb_pr_request_id : string;
  mb_pr_destination : mb_post_destination;
  mb_pr_text : string;
  mb_pr_agents_to_notify : string list;
}
(* existing_post: same (caller, request_id) with identical
   request+behavior returns the original metadata; any
   difference is the conflict wording. Checked twice upstream
   (before recipient resolution and again under the lock). *)
let mb_existing_post state ~caller request behavior =
  match
    Hashtbl.find_opt state.mb_bs_requests
      (caller, request.mb_pr_request_id)
  with
  | None -> Ok None
  | Some i ->
      let post = state.mb_bs_posts.(i) in
      if
        post.mb_sp_destination <> request.mb_pr_destination
        || post.mb_sp_text <> request.mb_pr_text
        || post.mb_sp_agents_to_notify
           <> request.mb_pr_agents_to_notify
        || post.mb_sp_behavior <> behavior
      then
        Error "request ID was already used for a different post"
      else Ok (Some post.mb_sp_metadata)
(* Full write path. Recipients: explicit agents (resolved by
   host, deduped) union current subscribers of the target
   (discussion only), minus the author even if targeted.
   Notice preview is 150 chars; fanout concurrency 16;
   delivery errors only warn. Silent append: no subscription
   changes, no recipients at all. Returns metadata and the
   recipient list (empty when no notice is sent). *)
let mb_write_post state ~caller ~author ~now_micros ~now_wire
    ~new_id request behavior =
  match
    mb_post_limits_verdict ~text:request.mb_pr_text
      ~request_id:request.mb_pr_request_id
      ~agents_to_notify:request.mb_pr_agents_to_notify
  with
  | Error e -> Error e
  | Ok () -> (
      match mb_existing_post state ~caller request behavior with
      | Error e -> Error e
      | Ok (Some metadata) -> Ok (metadata, [])
      | Ok None -> (
          let destination =
            match request.mb_pr_destination with
            | Mb_dest_channel name ->
                if Hashtbl.mem state.mb_bs_channels name then
                  Ok (name, new_id, Mb_target_channel name)
                else Error "channel not found in this board"
            | Mb_dest_new_channel name -> (
                match
                  mb_insert_channel state ~name ~description:None
                    ~author ~now_micros ~now_wire
                with
                | Error e -> Error e
                | Ok () ->
                    if behavior = Mb_discussion then
                      mb_state_subscribe state
                        (Mb_target_channel name) caller;
                    Ok (name, new_id, Mb_target_channel name))
            | Mb_dest_thread root -> (
                match mb_thread_index state root with
                | Error e -> Error e
                | Ok i ->
                    Ok
                      ( state.mb_bs_posts.(i).mb_sp_metadata
                          .mb_channel_name,
                        root,
                        Mb_target_thread root ))
          in
          match destination with
          | Error e -> Error e
          | Ok (channel_name, root, target) ->
              let recipients = ref [] in
              let add r =
                if not (List.mem r !recipients) then
                  recipients := r :: !recipients
              in
              if behavior = Mb_discussion then begin
                List.iter add request.mb_pr_agents_to_notify;
                (match
                   Hashtbl.find_opt state.mb_bs_subscriptions target
                 with
                 | Some table ->
                     Hashtbl.iter
                       (fun agent change ->
                         if change = Mb_sub_subscribe then add agent)
                       table
                 | None -> ())
              end;
              recipients :=
                List.filter (fun r -> r <> caller) !recipients;
              let metadata =
                { mb_message_id = new_id;
                  mb_channel_name = channel_name;
                  mb_author = author;
                  mb_thread_id = root;
                  mb_created_at_micros = now_micros;
                  mb_created_at_wire = now_wire }
              in
              let index = Array.length state.mb_bs_posts in
              let post =
                { mb_sp_metadata = metadata;
                  mb_sp_request_id = request.mb_pr_request_id;
                  mb_sp_destination = request.mb_pr_destination;
                  mb_sp_text = request.mb_pr_text;
                  mb_sp_agents_to_notify =
                    request.mb_pr_agents_to_notify;
                  mb_sp_behavior = behavior;
                  mb_sp_search = mb_case_fold request.mb_pr_text;
                  mb_sp_replies = [];
                  mb_sp_latest_reply = None }
              in
              state.mb_bs_posts <-
                Array.append state.mb_bs_posts [| post |];
              Hashtbl.replace state.mb_bs_requests
                (caller, request.mb_pr_request_id) index;
              Hashtbl.replace state.mb_bs_by_id new_id index;
              let channel =
                Hashtbl.find state.mb_bs_channels channel_name
              in
              let newest =
                match channel.mb_sc_summary.mb_cs_last_message_id with
                | None -> true
                | Some last ->
                    mb_post_key state index
                    > mb_post_key state
                        (Hashtbl.find state.mb_bs_by_id last)
              in
              channel.mb_sc_posts <- channel.mb_sc_posts @ [ index ];
              channel.mb_sc_summary <-
                { channel.mb_sc_summary with
                  mb_cs_message_count =
                    channel.mb_sc_summary.mb_cs_message_count + 1;
                  mb_cs_last_message_id =
                    (if newest then Some new_id
                     else channel.mb_sc_summary.mb_cs_last_message_id)
                };
              if root = new_id then
                channel.mb_sc_roots <- channel.mb_sc_roots @ [ index ]
              else begin
                let root_index =
                  Hashtbl.find state.mb_bs_by_id root
                in
                let root_post = state.mb_bs_posts.(root_index) in
                let newest_reply =
                  match root_post.mb_sp_latest_reply with
                  | None -> true
                  | Some last ->
                      mb_post_key state index
                      > mb_post_key state last
                in
                root_post.mb_sp_replies <-
                  root_post.mb_sp_replies @ [ index ];
                if newest_reply then
                  root_post.mb_sp_latest_reply <- Some index
              end;
              if behavior = Mb_discussion then
                mb_state_subscribe state (Mb_target_thread root)
                  caller;
              Ok (metadata, List.rev !recipients)))
let mb_notice_preview state metadata =
  let i = Hashtbl.find state.mb_bs_by_id metadata.mb_message_id in
  mb_preview_of_text metadata state.mb_bs_posts.(i).mb_sp_text
    mb_notice_preview_chars
(* set_subscription: any member may change another's; channel
   target reports channel last_message_id, thread target
   reports latest of root/latest-reply by ordering key. *)
let mb_set_subscription state ~target ~target_agent ~target_path
    ~change =
  let resolved =
    match target with
    | Mb_target_channel name -> (
        match Hashtbl.find_opt state.mb_bs_channels name with
        | None -> Error "channel not found in this board"
        | Some channel ->
            Ok
              ( name,
                None,
                channel.mb_sc_summary.mb_cs_last_message_id ))
    | Mb_target_thread root -> (
        match mb_thread_index state root with
        | Error e -> Error e
        | Ok i ->
            let post = state.mb_bs_posts.(i) in
            let last =
              match post.mb_sp_latest_reply with
              | Some reply
                when mb_post_key state reply > mb_post_key state i ->
                  reply
              | _ -> i
            in
            Ok
              ( post.mb_sp_metadata.mb_channel_name,
                Some root,
                Some
                  state.mb_bs_posts.(last).mb_sp_metadata
                    .mb_message_id ))
  in
  match resolved with
  | Error e -> Error e
  | Ok (channel_name, thread_id, last_message_id) ->
      let table =
        match Hashtbl.find_opt state.mb_bs_subscriptions target with
        | Some t -> t
        | None ->
            let t = Hashtbl.create 8 in
            Hashtbl.replace state.mb_bs_subscriptions target t;
            t
      in
      Hashtbl.replace table target_agent change;
      Ok
        { mb_ss_channel_name = channel_name;
          mb_ss_thread_id = thread_id;
          mb_ss_target_agent = target_path;
          mb_ss_enabled = change = Mb_sub_subscribe;
          mb_ss_last_message_id = last_message_id }
(* Queries. Preview char budget splits 20_000 across the
   page: threads divide by 2*max(1,rows) (root+latest),
   search by max(1,rows), read_thread by rows+1. *)
let mb_preview_chars ~max_chars_per_post ~divisor =
  min max_chars_per_post (mb_max_read_chars / divisor)
let mb_list_channels state ~query ~direction page_request =
  let search = mb_case_fold (Option.value query ~default:"") in
  let channels =
    Hashtbl.fold
      (fun _ channel acc ->
        if U.contains_substring channel.mb_sc_search search then
          channel :: acc
        else acc)
      state.mb_bs_channels []
  in
  let activity channel =
    match channel.mb_sc_summary.mb_cs_last_message_id with
    | Some id ->
        fst
          (mb_post_key state (Hashtbl.find state.mb_bs_by_id id))
    | None -> channel.mb_sc_summary.mb_cs_created_at_micros
  in
  let sorted =
    List.sort
      (fun a b ->
        compare
          (activity a, a.mb_sc_summary.mb_cs_channel_name)
          (activity b, b.mb_sc_summary.mb_cs_channel_name))
      channels
  in
  let ordered =
    match direction with
    | Mb_newest_first -> List.rev sorted
    | Mb_oldest_first -> sorted
  in
  match mb_paginate page_request ordered with
  | Error e -> Error e
  | Ok page ->
      Ok
        { mb_results =
            List.map (fun c -> c.mb_sc_summary) page.mb_results;
          mb_next_cursor = page.mb_next_cursor }
let mb_list_threads state ~channel_name ~sort ~direction
    ~max_chars_per_post page_request =
  match Hashtbl.find_opt state.mb_bs_channels channel_name with
  | None -> Error "channel not found in this board"
  | Some channel ->
      let key i =
        let created, sequence = mb_post_key state i in
        let timestamp =
          match sort with
          | Mb_sort_created -> created
          | Mb_sort_activity -> (
              match state.mb_bs_posts.(i).mb_sp_latest_reply with
              | Some reply ->
                  max created (fst (mb_post_key state reply))
              | None -> created)
        in
        (timestamp, sequence)
      in
      let sorted =
        List.sort (fun a b -> compare (key a) (key b))
          channel.mb_sc_roots
      in
      let ordered =
        match direction with
        | Mb_newest_first -> List.rev sorted
        | Mb_oldest_first -> sorted
      in
      (match mb_paginate page_request ordered with
       | Error e -> Error e
       | Ok page ->
           let chars =
             mb_preview_chars ~max_chars_per_post
               ~divisor:(2 * max 1 (List.length page.mb_results))
           in
           Ok
             { mb_results =
                 List.map
                   (fun i ->
                     let root = state.mb_bs_posts.(i) in
                     let last =
                       Option.map
                         (fun r -> state.mb_bs_posts.(r))
                         root.mb_sp_latest_reply
                     in
                     { mb_ts_thread_id =
                         root.mb_sp_metadata.mb_message_id;
                       mb_ts_root_post =
                         mb_preview_of_text root.mb_sp_metadata
                           root.mb_sp_text chars;
                       mb_ts_reply_count =
                         List.length root.mb_sp_replies;
                       mb_ts_last_activity_wire =
                         (match last with
                          | Some reply
                            when reply.mb_sp_metadata
                                   .mb_created_at_micros
                                 > root.mb_sp_metadata
                                     .mb_created_at_micros ->
                              reply.mb_sp_metadata.mb_created_at_wire
                          | _ ->
                              root.mb_sp_metadata.mb_created_at_wire);
                       mb_ts_latest_reply =
                         Option.map
                           (fun reply ->
                             mb_preview_of_text
                               reply.mb_sp_metadata reply.mb_sp_text
                               chars)
                           last })
                   page.mb_results;
               mb_next_cursor = page.mb_next_cursor })
(* search: missing channel yields empty (not an error);
   after_message_id must exist and filters key > after;
   newest first always. *)
let mb_search_posts state ~channel_name ~query ~after_message_id
    ~author ~max_chars_per_post page_request =
  let after =
    match after_message_id with
    | None -> Ok None
    | Some id -> (
        match mb_post_index state id with
        | Error e -> Error e
        | Ok i -> Ok (Some (mb_post_key state i)))
  in
  match after with
  | Error e -> Error e
  | Ok after ->
      let search = Option.map mb_case_fold query in
      let candidates =
        match channel_name with
        | Some name -> (
            match Hashtbl.find_opt state.mb_bs_channels name with
            | Some channel -> channel.mb_sc_posts
            | None -> [])
        | None ->
            List.init (Array.length state.mb_bs_posts) (fun i -> i)
      in
      let filtered =
        List.filter
          (fun i ->
            let post = state.mb_bs_posts.(i) in
            (match author with
             | None -> true
             | Some a -> a = post.mb_sp_metadata.mb_author)
            && (match search with
                | None -> true
                | Some needle ->
                    U.contains_substring post.mb_sp_search needle)
            && match after with
               | None -> true
               | Some key -> mb_post_key state i > key)
          candidates
      in
      let ordered =
        List.sort
          (fun a b ->
            compare (mb_post_key state b) (mb_post_key state a))
          filtered
      in
      (match mb_paginate page_request ordered with
       | Error e -> Error e
       | Ok page ->
           let chars =
             mb_preview_chars ~max_chars_per_post
               ~divisor:(max 1 (List.length page.mb_results))
           in
           Ok
             { mb_results =
                 List.map
                   (fun i ->
                     let post = state.mb_bs_posts.(i) in
                     mb_preview_of_text post.mb_sp_metadata
                       post.mb_sp_text chars)
                   page.mb_results;
               mb_next_cursor = page.mb_next_cursor })
let mb_read_thread state ~thread_id ~max_chars_per_post
    page_request =
  match mb_thread_index state thread_id with
  | Error e -> Error e
  | Ok i ->
      let root = state.mb_bs_posts.(i) in
      let ordered =
        List.sort
          (fun a b ->
            compare (mb_post_key state b) (mb_post_key state a))
          root.mb_sp_replies
      in
      (match mb_paginate page_request ordered with
       | Error e -> Error e
       | Ok page ->
           let chars =
             mb_preview_chars ~max_chars_per_post
               ~divisor:(List.length page.mb_results + 1)
           in
           Ok
             ( mb_preview_of_text root.mb_sp_metadata root.mb_sp_text
                 chars,
               { mb_results =
                   List.map
                     (fun r ->
                       let post = state.mb_bs_posts.(r) in
                       mb_preview_of_text post.mb_sp_metadata
                         post.mb_sp_text chars)
                     page.mb_results;
                 mb_next_cursor = page.mb_next_cursor } ))
let mb_read_post state ~message_id ~offset_chars ~limit_chars =
  match mb_post_index state message_id with
  | Error e -> Error e
  | Ok i ->
      let post = state.mb_bs_posts.(i) in
      Ok
        (mb_read_post_slice post.mb_sp_metadata post.mb_sp_text
           ~offset_chars ~limit_chars)
(* InMemoryMessageBoards::open prunes released weak entries
   before lookup; identity shares state across handles. *)
let mb_registry_open_verdict ~live_identities identity =
  if List.mem identity live_identities then `Reuse else `Create

(* ================================================================== *)
(* 6. local board: options/pool schema/setup/connection/lifecycle     *)
(* ================================================================== *)
let mb_default_storage_namespace = "agent_message_board"
let mb_storage_namespace_validate namespace =
  let ok_byte c =
    (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9') || c = '_'
    || c = '-'
  in
  let rec all i =
    i >= String.length namespace
    || (ok_byte namespace.[i] && all (i + 1))
  in
  if namespace = "" || String.length namespace > 64 || not (all 0)
  then
    Error
      "board storage namespaces require 1\226\128\14764 lowercase \
       ASCII letters, digits, underscores or hyphens"
  else Ok ()
let mb_database_file namespace =
  match mb_storage_namespace_validate namespace with
  | Error e -> Error e
  | Ok () ->
      if namespace = mb_default_storage_namespace then
        Ok "agent_message_board_1.sqlite"
      else Ok (Printf.sprintf "message_board_%s_1.sqlite" namespace)
(* pool.rs SCHEMA, verbatim; plus the description-column
   migration probe executed in the same immediate tx. *)
let mb_local_schema =
  "\nCREATE TABLE IF NOT EXISTS board_templates (board TEXT PRIMARY \
   KEY NOT NULL, template TEXT NOT NULL);\nCREATE TABLE IF NOT \
   EXISTS deleted_boards (board TEXT PRIMARY KEY NOT NULL);\n\
   CREATE TABLE IF NOT EXISTS channels (\n board TEXT NOT NULL, \
   name TEXT NOT NULL, name_search TEXT NOT NULL, created_at TEXT \
   NOT NULL, timestamp INTEGER NOT NULL, author TEXT NOT NULL, \
   description TEXT,\n PRIMARY KEY(board,name)\n);\nCREATE TABLE \
   IF NOT EXISTS posts (\n seq INTEGER PRIMARY KEY AUTOINCREMENT,\n \
   board TEXT NOT NULL, id TEXT NOT NULL, channel TEXT NOT NULL, \
   root TEXT NOT NULL,\n author TEXT NOT NULL, timestamp INTEGER \
   NOT NULL, body_search TEXT NOT NULL,\n payload TEXT NOT NULL, \
   request_id TEXT NOT NULL, request TEXT NOT NULL,\n \
   UNIQUE(board,id), UNIQUE(board,request_id)\n);\nCREATE INDEX IF \
   NOT EXISTS posts_board_channel ON posts(board,channel,seq);\n\
   CREATE INDEX IF NOT EXISTS posts_board_channel_timestamp ON \
   posts(board,channel,timestamp,seq);\nCREATE INDEX IF NOT EXISTS \
   posts_roots_created ON posts(board,channel,timestamp,seq) WHERE \
   id=root;\nCREATE INDEX IF NOT EXISTS posts_board_root ON \
   posts(board,root,seq);\nCREATE INDEX IF NOT EXISTS \
   posts_board_root_timestamp ON posts(board,root,timestamp,seq);\n\
   CREATE INDEX IF NOT EXISTS posts_board_timestamp ON \
   posts(board,timestamp,seq);\nCREATE TABLE IF NOT EXISTS \
   subscriptions (\n board TEXT NOT NULL, target TEXT NOT NULL, \
   agent TEXT NOT NULL,\n PRIMARY KEY(board,target,agent)\n);\n\
   CREATE TABLE IF NOT EXISTS subscription_opt_outs (\n board TEXT \
   NOT NULL, target TEXT NOT NULL, agent TEXT NOT NULL,\n PRIMARY \
   KEY(board,target,agent)\n);"
let mb_description_column_probe =
  "SELECT EXISTS(SELECT 1 FROM pragma_table_info('channels') WHERE \
   name='description')"
let mb_description_column_migration =
  "ALTER TABLE channels ADD COLUMN description TEXT"
(* Pool registry: weak entries pruned on open; a live,
   non-closed pool for the canonical path is reused; schema
   + migration run inside BEGIN IMMEDIATE before registering. *)
type mb_pool_open_plan =
  | Mb_pool_reuse
  | Mb_pool_create_with_schema
let mb_pool_open_plan ~existing_live ~existing_closed =
  if existing_live && not existing_closed then Mb_pool_reuse
  else Mb_pool_create_with_schema
(* setup.rs configure_local_board verdict order: template
   shape (version 1, <=64KiB encoded, <=64 channels), channel
   names, then deleted-board, pinned-template (identical is
   retry-safe, different rejects), already-used board. *)
let mb_template_verdict ~version ~encoded_len ~channel_count =
  if version <> 1 || encoded_len > 64 * 1024 || channel_count > 64
  then
    Error
      "board templates require version 1 and at most 64 KiB / 64 \
       channels"
  else Ok ()
type mb_setup_state =
  | Mb_setup_deleted
  | Mb_setup_pinned_same
  | Mb_setup_pinned_different
  | Mb_setup_used_unpinned
  | Mb_setup_fresh
let mb_setup_verdict = function
  | Mb_setup_deleted ->
      Error "the board has been permanently deleted"
  | Mb_setup_pinned_same -> Ok `Already_pinned
  | Mb_setup_pinned_different ->
      Error "the board template is already pinned"
  | Mb_setup_used_unpinned ->
      Error "pin the template before creating channels or posts"
  | Mb_setup_fresh -> Ok `Insert_template_and_channels
(* Template channels are inserted authored by AgentPath::root
   at setup.timestamp or now, BTreeMap name order. *)
let mb_template_channel_order names = List.sort compare names
(* connection.rs Access: read-only connections deny writes
   with a structured PermissionDenied (action + board
   resource), independent of storage/tool selection. *)
type mb_access = Mb_read_only | Mb_read_write
let mb_require_write access ~board ~action =
  match access with
  | Mb_read_write -> Ok ()
  | Mb_read_only ->
      Error
        { mb_pd_message = "This board connection is read-only.";
          mb_pd_action = Some action;
          mb_pd_resource = Some ("board:" ^ board) }
(* same_board: identity equal AND both captured canonical
   database paths present and equal. caller_path joins the
   dash-stripped caller id under /root. *)
let mb_same_board ~identity_a ~identity_b ~database_a ~database_b =
  identity_a = identity_b
  &&
  match (database_a, database_b) with
  | Some a, Some b -> a = b
  | _ -> false
let mb_connected_caller_path caller_id =
  "/root/"
  ^ String.concat "" (String.split_on_char '-' caller_id)
let mb_connection_open_verdict ~captured ~opened =
  match captured with
  | None -> Ok opened
  | Some path when path = opened -> Ok opened
  | Some _ ->
      Error
        "board database changed; create a new board connection"
(* lifecycle/queries verdict wordings shared with in-memory,
   plus the local-only page bound for batch body reads. *)
let mb_read_post_texts_verdict count =
  if count > mb_page_max_limit then
    Error "requested posts exceed one board page"
  else Ok ()
(* json_search.rs: escape probe chooses the LIKE/instr
   prefilter needle; matching is folded substring over the
   raw text, decoded JSON strings/keys, scalar spellings,
   and the re-parsed string at the JSON pointer. *)
let mb_json_search_escape_needle needle =
  let rec any i =
    i < String.length needle
    &&
    let b = Char.code needle.[i] in
    b < 0x20 || needle.[i] = '"' || needle.[i] = '/'
    || needle.[i] = '\\' || any (i + 1)
  in
  if any 0 then "\\" else "\\u"
let rec mb_json_contains_literal value needle =
  match value with
  | J.Str text ->
      U.contains_substring (mb_case_fold text) needle
  | J.Arr items ->
      List.exists (fun v -> mb_json_contains_literal v needle) items
  | J.Obj fields ->
      List.exists
        (fun (key, v) ->
          U.contains_substring (mb_case_fold key) needle
          || mb_json_contains_literal v needle)
        fields
  | J.Num _ | J.Bool _ | J.Null ->
      U.contains_substring (J.to_string value) needle
(* JSON pointer (RFC 6901) walk over Codex_json values. *)
let mb_json_pointer value pointer =
  if pointer = "" then Some value
  else if String.length pointer = 0 || pointer.[0] <> '/' then None
  else
    let parts =
      List.tl (String.split_on_char '/' pointer)
      |> List.map (fun p ->
             U.replace_all (U.replace_all p "~1" "/") "~0" "~")
    in
    List.fold_left
      (fun acc part ->
        match acc with
        | None -> None
        | Some (J.Obj fields) -> List.assoc_opt part fields
        | Some (J.Arr items) -> (
            (* serde_json pointer index: digits only, no sign,
               no leading zero unless the index is exactly 0. *)
            let valid_index =
              part <> ""
              && (part = "0" || part.[0] <> '0')
              &&
              let rec digits i =
                i >= String.length part
                || (part.[i] >= '0' && part.[i] <= '9'
                    && digits (i + 1))
              in
              digits 0
            in
            match
              if valid_index then int_of_string_opt part else None
            with
            | Some i when i >= 0 && i < List.length items ->
                Some (List.nth items i)
            | _ -> None)
        | Some _ -> None)
      (Some value) parts
let mb_json_search_matches ~text ~pointer ~needle =
  if U.contains_substring (mb_case_fold text) needle then true
  else
    match J.of_string text with
    | Error _ -> false
    | Ok post ->
        mb_json_contains_literal post needle
        ||
        (match mb_json_pointer post pointer with
         | Some (J.Str raw) -> (
             match J.of_string raw with
             | Ok arguments ->
                 mb_json_contains_literal arguments needle
             | Error _ -> false)
         | _ -> false)
(* export.rs: channels in BTreeMap name order (empty ones
   included), posts newest-first paged by (timestamp, seq)
   cursor starting at (i64::MAX, i64::MAX), page size is the
   PageRequest default limit; posts for channels created
   after the first read are dropped from the export. *)
let mb_export_page_size = mb_page_default_limit
let mb_export_initial_cursor = (Int64.max_int, Int64.max_int)
let mb_export_channel_order names = List.sort compare names
(* catalog.rs channel_description: missing channel is the
   not-found error at SQL level, missing description is
   None; the trait-level read returns None for both. *)
let mb_catalog_description_verdict ~channel_exists ~description =
  if not channel_exists then Error "channel not found in this board"
  else Ok description

(* ================================================================== *)
(* 7. agent-message-board-host: install + LocalBoardHost verdicts     *)
(* ================================================================== *)
type mb_backend_kind =
  | Mb_backend_mcp
  | Mb_backend_connected
  | Mb_backend_remote
  | Mb_backend_in_memory
  | Mb_backend_local
(* install gate: an explicit connection always installs;
   otherwise MAv2 required, board-or-mcp feature required,
   and ephemeral needs mcp/in-memory/remote. Backend
   precedence: mcp > connected > remote > in-memory > local.
   Notification route is Injection only for mcp. *)
let mb_install_verdict ~has_connection ~board_feature ~mcp_feature
    ~multi_agent_v2 ~ephemeral ~in_memory ~has_remote =
  let mcp = mcp_feature && not has_connection in
  if
    (not has_connection)
    && ((not board_feature && not mcp)
       || not multi_agent_v2
       || (ephemeral && not mcp && not in_memory && not has_remote))
  then None
  else
    let backend =
      if mcp then Mb_backend_mcp
      else if has_connection then Mb_backend_connected
      else if has_remote then Mb_backend_remote
      else if in_memory then Mb_backend_in_memory
      else Mb_backend_local
    in
    Some (backend, if mcp then `Injection else `Native)
(* delete_boards error wrapping; cleanup applies even when
   the feature is disabled. *)
let mb_delete_boards_error inner =
  "failed to delete agent message boards: " ^ inner
(* actor(): manager gone is ThreadNotFound(caller); connected
   boards resolve by same_board extension match; tree boards
   reject foreign session or any connected-board extension. *)
type mb_actor_state =
  | Mb_actor_manager_gone
  | Mb_actor_connected_match
  | Mb_actor_connected_mismatch
  | Mb_actor_foreign_tree
  | Mb_actor_ok
let mb_actor_verdict = function
  | Mb_actor_manager_gone -> Error `Thread_not_found
  | Mb_actor_connected_match -> Ok ()
  | Mb_actor_connected_mismatch -> Error `Thread_not_found
  | Mb_actor_foreign_tree ->
      Error (`Invalid_request "agent belongs to another message board")
  | Mb_actor_ok -> Ok ()
(* registered_path: connected boards use caller_path; tree
   boards fall back to /root only for the tree root itself,
   then the path must resolve back to the caller. *)
let mb_registered_path_verdict ~is_connected ~session_path
    ~is_tree_root ~resolved_is_caller =
  if is_connected then Ok `Connected_caller_path
  else
    match session_path with
    | None when not is_tree_root ->
        Error "agent has no tree path"
    | _ ->
        if resolved_is_caller then Ok `Tree_path
        else Error "agent does not own its tree path"
(* resolve_agent on connected boards: path must be
   /root/{thread-id}; anything else is verbatim invalid. *)
(* ThreadId::from_string is uuid parse_str: hyphenated,
   simple, braced and urn:uuid: forms, normalized to the
   lowercase hyphenated Display spelling. *)
let mb_uuid_normalize s =
  let lower = String.lowercase_ascii s in
  let body =
    if String.length lower >= 9 && String.sub lower 0 9 = "urn:uuid:"
    then String.sub s 9 (String.length s - 9)
    else if
      String.length s >= 2 && s.[0] = '{'
      && s.[String.length s - 1] = '}'
    then String.sub s 1 (String.length s - 2)
    else s
  in
  let hex c =
    (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f')
    || (c >= 'A' && c <= 'F')
  in
  let digits =
    if String.length body = 36 then
      if List.for_all (fun i -> body.[i] = '-') [ 8; 13; 18; 23 ]
      then
        Some
          (String.concat ""
             (List.map
                (fun (a, b) -> String.sub body a b)
                [ (0, 8); (9, 4); (14, 4); (19, 4); (24, 12) ]))
      else None
    else if String.length body = 32 then Some body
    else None
  in
  match digits with
  | Some d when String.for_all hex d ->
      let d = String.lowercase_ascii d in
      Some
        (String.concat "-"
           [ String.sub d 0 8; String.sub d 8 4; String.sub d 12 4;
             String.sub d 16 4; String.sub d 20 12 ])
  | _ -> None

let mb_connected_resolve_id path =
  let prefix = "/root/" in
  if U.starts_with ~prefix path then
    let rest =
      String.sub path (String.length prefix)
        (String.length path - String.length prefix)
    in
    match mb_uuid_normalize rest with
    | Some id -> Ok id
    | None -> Error "invalid connected board agent path"
  else Error "invalid connected board agent path"
(* notify(): ThreadNotFound recipient is SkippedInactive,
   other errors propagate; remote notices over the 1024-byte
   content+author+recipient budget reject without closing
   the receiver; Injection route only when the recipient
   uses the v2 runtime and native tools are not disabled,
   otherwise native InterAgentCommunication with
   trigger_turn=false. *)
type mb_notify_plan =
  | Mb_notify_skipped_inactive
  | Mb_notify_reject_oversized_remote
  | Mb_notify_inject
  | Mb_notify_native
let mb_notify_verdict ~recipient_found ~remote_notifications
    ~content_len ~author_len ~recipient_len ~route_injection
    ~recipient_uses_v2 ~disable_native_tools =
  if not recipient_found then Mb_notify_skipped_inactive
  else if
    remote_notifications
    && content_len + author_len + recipient_len > 1024
  then Mb_notify_reject_oversized_remote
  else if
    route_injection && recipient_uses_v2
    && not disable_native_tools
  then Mb_notify_inject
  else Mb_notify_native
let mb_remote_notice_error =
  "remote board notice exceeds the context budget"
let mb_notify_trigger_turn = false