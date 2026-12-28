(* Completeness round (2026-12-24): the 27 Unmapped_name pub fns
   of the history crate (initialization/lib/retained files), semantic
   1:1 over JSON records.  InitialHistory is
   {type:new|cleared|resumed|forked, history:[rollout items],
   conversation_id}; a rollout item is {type:<variant>, ...} with
   session_meta carrying meta and event_msg carrying event. *)

open Codex_pubfn_residual_values
module J = Codex_json

let history_type h = str_field_or h "type" "new"
let history_items h = list_field h "history"

let session_meta_of_item item =
  if str_field_or item "type" "" = "session_meta" then
    opt_field item "meta"
  else None

let get_session_meta h =
  match history_type h with
  | "new" | "cleared" -> None
  | _ -> List.find_map session_meta_of_item (history_items h)

let get_resumed_session_meta h =
  match history_type h with
  | "resumed" -> List.find_map session_meta_of_item (history_items h)
  | _ -> None

(* initialization.rs HistoryInitialization::from_history *)
let from_history history =
  match history_type history with
  | "new" -> "new"
  | "cleared" -> "cleared"
  | "resumed" -> "cold_resume"
  | "forked" -> "supplied_history"
  | other -> other

(* lib.rs ResponseItemEnvelope helpers.  Envelope:
   {item, metadata}; item is a ResponseItem record. *)
let envelope_item e =
  match opt_field e "item" with Some i -> i | None -> vobj []

let envelope_metadata e = opt_field e "metadata"

let single_input_text item =
  match list_field item "content" with
  | [ c ] when str_field_or c "type" "" = "input_text" ->
      str_field c "text"
  | _ -> None

let item_turn_id item =
  match str_field item "turn_id" with
  | Some _ as t -> t
  | None -> (
      match opt_field item "internal_chat_message_metadata_passthrough" with
      | Some p -> str_field p "turn_id"
      | None -> None)

(* validated_realtime_handoff (private upstream, inlined):
   metadata.realtime_handoff + user Message with id, single
   InputText, and a turn id. *)
let validated_realtime_handoff envelope =
  match envelope_metadata envelope with
  | None -> None
  | Some metadata -> (
      match opt_field metadata "realtime_handoff" with
      | None -> None
      | Some handoff ->
          let item = envelope_item envelope in
          if
            str_field_or item "type" "" = "message"
            && is_some_field item "id"
            && str_field_or item "role" "" = "user"
            && item_turn_id item <> None
          then
            match single_input_text item with
            | Some text -> Some (handoff, text)
            | None -> None
          else None)

(* lib.rs realtime_handoff_item *)
let realtime_handoff_item envelope =
  match validated_realtime_handoff envelope with
  | None -> None
  | Some (metadata, text) ->
      let item = envelope_item envelope in
      Some
        (vobj
           [ ("id", vstr_opt (str_field metadata "event_id"));
             ( "realtime_session_id",
               vstr_opt (str_field metadata "realtime_session_id") );
             ("observed_at_ms", vint_opt (int_field metadata "observed_at_ms"));
             ( "content",
               vobj
                 [ ("type", vs "turn_input_accepted");
                   ("handoff_id", vstr_opt (str_field metadata "handoff_id"));
                   ("turn_id", vstr_opt (item_turn_id item));
                   ( "mode",
                     match field metadata "mode" with
                     | Some m -> m
                     | None -> vnull );
                   ( "source_event_ids",
                     vl (list_field metadata "source_event_ids") );
                   ("input_item_id", vstr_opt (str_field item "id"));
                   ("input", vs text) ] ) ])

(* lib.rs realtime_session_input_item *)
let realtime_session_input_item envelope =
  match envelope_metadata envelope with
  | None -> None
  | Some metadata -> (
      match opt_field metadata "realtime_session_input" with
      | None -> None
      | Some input_meta ->
          let item = envelope_item envelope in
          if
            str_field_or item "type" "" <> "message"
            || not (is_some_field item "id")
            || str_field_or item "role" "" <> "user"
          then None
          else
            match single_input_text item with
            | None -> None
            | Some text ->
                Some
                  (vobj
                     [ ("id", vstr_opt (str_field input_meta "event_id"));
                       ( "realtime_session_id",
                         vstr_opt
                           (str_field input_meta "realtime_session_id") );
                       ( "observed_at_ms",
                         vint_opt (int_field input_meta "observed_at_ms") );
                       ( "content",
                         vobj
                           [ ("type", vs "session_input_saved");
                             ("reason", vs "chunk");
                             ( "source_event_ids",
                               vl (list_field input_meta "source_event_ids") );
                             ("input_item_id", vstr_opt (str_field item "id"));
                             ("input", vs text) ] ) ]))

(* lib.rs is_always_retained / child_retention /
   has_explicit_retention_pin / into_item *)
let is_always_retained envelope =
  match envelope_metadata envelope with
  | Some metadata -> bool_field metadata "retain_across_windows" = Some true
  | None -> false

let child_retention envelope =
  match envelope_metadata envelope with
  | None -> None
  | Some metadata -> (
      match bool_field metadata "retain_in_children" with
      | Some _ as v -> v
      | None -> (
          match bool_field metadata "retain_across_windows" with
          | Some true -> Some true
          | _ -> None))

let has_explicit_retention_pin envelope =
  match envelope_metadata envelope with
  | None -> false
  | Some metadata ->
      if bool_field metadata "retain_in_children" <> None then true
      else if not (is_always_retained envelope) then false
      else
        let item = envelope_item envelope in
        (match str_field_or item "type" "" with
         | "message" -> str_field_or item "role" "" <> "developer"
         | "function_call_output" ->
             not
               (is_some_field item "name"
               && not (is_some_field item "call_id"))
         | _ -> true)

let into_item envelope = envelope_item envelope

(* lib.rs RolloutItem::EventMsg constructor *)
let event_msg_rollout_item event =
  vobj
    [ ("type", vs "event_msg"); ("event", event); ("metadata", vnull) ]

(* lib.rs realtime_handoff_id / realtime_observed_at_ms *)
let realtime_handoff_id item =
  match str_field_or item "type" "" with
  | "realtime_item" -> (
      match opt_field item "content" with
      | Some content
        when str_field_or content "type" "" = "turn_input_accepted" ->
          str_field content "handoff_id"
      | _ -> None)
  | "response_item" -> (
      match opt_field item "envelope" with
      | Some envelope -> (
          match validated_realtime_handoff envelope with
          | Some (metadata, _) -> str_field metadata "handoff_id"
          | None -> None)
      | None -> None)
  | _ -> None

let realtime_observed_at_ms item =
  match str_field_or item "type" "" with
  | "realtime_item" -> int_field item "observed_at_ms"
  | "response_item" -> (
      match opt_field item "envelope" with
      | Some envelope -> (
          match envelope_metadata envelope with
          | None -> None
          | Some metadata ->
              let from key =
                match opt_field metadata key with
                | Some m -> int_field m "observed_at_ms"
                | None -> None
              in
              (match from "realtime_handoff" with
               | Some _ as v -> v
               | None -> from "realtime_session_input"))
      | None -> None)
  | _ -> None

(* lib.rs InitialHistory accessors *)
let scan_rollout_items history predicate =
  match history_type history with
  | "new" | "cleared" -> false
  | _ -> List.exists predicate (history_items history)

let get_rollout_items history =
  match history_type history with
  | "new" | "cleared" -> []
  | _ -> history_items history

let get_base_instructions history =
  match history_type history with
  | "new" | "cleared" -> None
  | _ ->
      List.find_map
        (fun item ->
          match session_meta_of_item item with
          | Some meta -> opt_field meta "base_instructions"
          | None -> None)
        (history_items history)

(* get_dynamic_tools = latest_dynamic_tools(items): first
   session_meta owns the thread; scan backwards for
   DynamicToolsUpdated / compacted snapshot of that thread
   (no meta = any); fallback meta.dynamic_tools. *)
let get_dynamic_tools history =
  let items = get_rollout_items history in
  let metadata = List.find_map session_meta_of_item items in
  let owner_id =
    match metadata with Some m -> str_field m "id" | None -> None
  in
  let candidate item =
    match str_field_or item "type" "" with
    | "dynamic_tools_updated" ->
        Some (str_field item "thread_id", list_field item "tools")
    | "compacted" -> (
        match opt_field item "resume_metadata" with
        | Some rm -> (
            match opt_field rm "dynamic_tools" with
            | Some snapshot ->
                Some
                  ( str_field snapshot "thread_id",
                    list_field snapshot "tools" )
            | None -> None)
        | None -> None)
    | _ -> None
  in
  let rec scan = function
    | [] -> None
    | item :: rest -> (
        match candidate item with
        | Some (thread_id, tools)
          when owner_id = None || owner_id = thread_id ->
            Some tools
        | _ -> scan rest)
  in
  match scan (List.rev items) with
  | Some _ as v -> v
  | None -> (
      match metadata with
      | Some meta -> (
          match opt_field meta "dynamic_tools" with
          | Some (J.Array tools) -> Some tools
          | _ -> None)
      | None -> None)

let get_selected_capability_roots history =
  match get_session_meta history with
  | Some meta -> list_field meta "selected_capability_roots"
  | None -> []

(* get_multi_agent_version: latest matching session_meta version,
   else latest compacted resume version scanning backwards. *)
let get_multi_agent_version history =
  match history_type history with
  | "new" | "cleared" -> None
  | kind ->
      let items = history_items history in
      let thread_id =
        if kind = "resumed" then str_field history "conversation_id"
        else None
      in
      let from_meta =
        List.find_map
          (fun item ->
            match session_meta_of_item item with
            | Some meta
              when thread_id = None || str_field meta "id" = thread_id ->
                str_field meta "multi_agent_version"
            | _ -> None)
          (List.rev items)
      in
      (match from_meta with
       | Some _ as v -> v
       | None ->
           List.find_map
             (fun item ->
               if str_field_or item "type" "" = "compacted" then
                 match opt_field item "resume_metadata" with
                 | Some rm -> str_field rm "multi_agent_version"
                 | None -> None
               else None)
             (List.rev items))

let get_history_mode history default_history_mode =
  match history_type history with
  | "new" | "cleared" -> default_history_mode
  | _ -> (
      match get_session_meta history with
      | Some meta ->
          str_field_or meta "history_mode" default_history_mode
      | None -> default_history_mode)

let get_resumed_session_sources history =
  match get_resumed_session_meta history with
  | None -> None
  | Some meta ->
      Some
        ( (match field meta "source" with
           | Some s -> s
           | None -> vnull),
          opt_field meta "thread_source" )

let get_resumed_thread_source history =
  match get_resumed_session_meta history with
  | Some meta -> opt_field meta "thread_source"
  | None -> None

let get_session_originator history =
  match get_session_meta history with
  | Some meta -> (
      match str_field meta "originator" with
      | Some o when o <> "" -> Some o
      | _ -> None)
  | None -> None

let get_resumed_parent_thread_id history =
  match get_resumed_session_meta history with
  | Some meta -> str_field meta "parent_thread_id"
  | None -> None

let thread_settings_applied_event item =
  if str_field_or item "type" "" = "event_msg" then
    match opt_field item "event" with
    | Some event
      when str_field_or event "type" "" = "thread_settings_applied" ->
        Some event
    | _ -> None
  else None

let resumed_thread_settings history =
  if history_type history <> "resumed" then None
  else
    let conversation_id = str_field history "conversation_id" in
    List.find_map
      (fun item ->
        match thread_settings_applied_event item with
        | Some event when str_field event "thread_id" = conversation_id ->
            opt_field event "thread_settings"
        | _ -> None)
      (List.rev (history_items history))

let resumed_spawn_environment_ids history =
  if history_type history <> "resumed" then None
  else
    let conversation_id = str_field history "conversation_id" in
    let rec scan = function
      | [] -> None
      | item :: rest -> (
          match thread_settings_applied_event item with
          | Some event when str_field event "thread_id" = conversation_id ->
              (match opt_field event "thread_settings" with
               | Some settings -> (
                   match opt_field settings "spawn_environment_ids" with
                   | Some (J.Array ids) ->
                       Some
                         (List.filter_map
                            (function J.String s -> Some s | _ -> None)
                            ids)
                   | _ -> None)
               | None -> None)
          | _ ->
              if str_field_or item "type" "" = "compacted" then
                match opt_field item "resume_metadata" with
                | Some rm -> (
                    match opt_field rm "spawn_environment_grant" with
                    | Some grant
                      when str_field grant "thread_id" = conversation_id ->
                        Some (str_list_field grant "environment_ids")
                    | _ -> scan rest)
                | None -> scan rest
              else scan rest)
    in
    scan (List.rev (history_items history))

(* retained_assistant_messages.rs
   record_assistant_message_with_revision.  Context record:
   {assistant_messages:[{revision,inherited,order,value}],
    next_inherited_order, next_record_order}; source is
   "inherited" | {type:"local",acceptance_order} | other object
   with acceptance_order.  Returns (context, retained source). *)
let record_assistant_message_with_revision ~bound_assistant_family
    context message source context_ids revision =
  let source_type =
    match source with
    | J.String s -> s
    | _ -> str_field_or source "type" ""
  in
  if
    source_type = "local"
    && int_field source "acceptance_order" = None
  then (context, None)
  else
    let empty =
      bool_field_or message "complete" false
      && str_field_or message "text" "" = ""
    in
    let inherited = source_type = "inherited" in
    let entries = list_field context "assistant_messages" in
    let message_id = str_field message "message_id" in
    let previous =
      find_index
        (fun entry ->
          message_id <> None
          &&
          match opt_field entry "value" with
          | Some v -> str_field v "message_id" = message_id
          | None -> false)
        entries
    in
    let entry_source entry =
      Some
        (vobj
           [ ("role", vs "assistant");
             ( "revision",
               match field entry "revision" with
               | Some r -> r
               | None -> vnull );
             ("order", vi (int_field_or entry "order" 0));
             ("inherited", vb (bool_field_or entry "inherited" false)) ])
    in
    match previous with
    | Some index
      when (let entry = List.nth entries index in
            opt_field entry "value" = Some message
            && bool_field_or entry "inherited" false = inherited
            && not empty) ->
        (context, entry_source (List.nth entries index))
    | _ ->
        let entries =
          match previous with
          | Some index -> remove_at index entries
          | None -> entries
        in
        let order, context =
          if inherited then
            let next = int_field_or context "next_inherited_order" 0 in
            ( next,
              set_field context "next_inherited_order" (vi (next + 1)) )
          else
            let acceptance =
              int_field_or source "acceptance_order"
                (int_field_or context "next_record_order" 0)
            in
            ( acceptance,
              set_field context "next_record_order" (vi (acceptance + 1))
            )
        in
        if empty then
          (set_field context "assistant_messages" (vl entries), None)
        else
          let revision_value =
            match message_id with
            | None -> vnull
            | Some _ -> (
                match revision with
                | Some r -> vs r
                | None ->
                    vs
                      (Printf.sprintf "retained-%s-%d"
                         (str_field_or context_ids "thread_id" "")
                         order))
          in
          let entry =
            vobj
              [ ("revision", revision_value);
                ("inherited", vb inherited);
                ("order", vi order);
                ("value", message) ]
          in
          let context =
            set_field context "assistant_messages"
              (vl (bound_assistant_family (entries @ [ entry ])))
          in
          (context, entry_source entry)

(* retained_context.rs retains_original_* / max_source_ordinal *)
let retains_original_assistant_messages context =
  is_some_field context "message_retention"

let retains_original_user_messages context =
  match opt_field context "message_retention" with
  | Some retention -> (
      match opt_field retention "policy" with
      | Some policy -> is_some_field policy "user_record_bytes"
      | None -> false)
  | None -> false

let revision_ordinal revision =
  match revision with
  | J.Object _ -> int_field revision "ordinal"
  | J.String s ->
      let n = String.length s in
      let rec digits i =
        if i < n && s.[i] >= '0' && s.[i] <= '9' then digits (i + 1)
        else i
      in
      let rec scan i =
        if i >= n then None
        else if s.[i] >= '0' && s.[i] <= '9' then
          let j = digits i in
          if j = n then
            int_of_string_opt (String.sub s i (j - i))
          else scan j
        else scan (i + 1)
      in
      scan 0
  | _ -> None

let max_source_ordinal context =
  let ordinals =
    List.filter_map
      (fun entry ->
        match opt_field entry "revision" with
        | Some revision -> revision_ordinal revision
        | None -> None)
      (list_field context "user_messages"
      @ list_field context "assistant_messages")
  in
  match ordinals with
  | [] -> None
  | x :: rest -> Some (List.fold_left max x rest)
