(* Protocol round 19, part 1: turn-metadata record types +
   non-MCP extractors (T2 protocol, 2026-12-23;
   transcription only, hard rule until 2026-12-24 07:36
   CST: no network/login/dialogue testing, no debugging,
   no comparison execution).

   Upstream: codex-rs/app-server-protocol/src/protocol/v2/
   turn_metadata.rs (record/card types, wire shapes) and
   src/turn_metadata_extractors/{mod,activity,agents,
   attachments,file_edits,images,web_search}.rs. Rounds
   1-18 transcribed the generated TS/python/schema shapes
   of these types but never the extractor bodies: which
   projected items may be summarized, which facts are
   kept, and when extraction must decline (None) so the
   turn stays unavailable. That live semantics is here;
   MCP/pages/tool-cards/native are part 2
   (Codex_turn_metadata_extractors_mcp).

   Item input is the wire JSON of ThreadItemPayload
   (serde tag "type", camelCase variants/fields), reusing
   Codex_json (ococ lib/json.ml shape). Records are typed
   variants with exact wire rendering (skip_serializing
   rules included). ococ has no turn-metadata code with
   codex semantics; no dune dependency on the ococ
   library. Upstream names/constants/wording verbatim
   (copy-first, masking later). *)

module J = Codex_json

(* ---------- shared JSON helpers (serde_json::Value
   indexing: missing/wrong-typed reads as Null) ---------- *)

let get key = function
  | J.Object _ as j -> (match J.find key j with Some v -> v | None -> J.Null)
  | _ -> J.Null

let get_path keys j = List.fold_left (fun acc k -> get k acc) j keys
let is_null = function J.Null -> true | _ -> false
let as_str = J.as_string
let text j = as_str j
let is_object = function J.Object _ -> true | _ -> false
let is_array = function J.Array _ -> true | _ -> false
let is_bool = function J.Bool _ -> true | _ -> false
let is_number = function J.Number _ -> true | _ -> false
let as_array = function J.Array xs -> Some xs | _ -> None
let as_object = function J.Object fs -> Some fs | _ -> None

let eq_str j s = match j with J.String v -> v = s | _ -> false
let eq_bool j b = match j with J.Bool v -> v = b | _ -> false
let eq_num j n =
  match j with
  | J.Number v -> (try float_of_string v = n with _ -> false)
  | _ -> false

let parse_json s =
  match J.of_string_result s with Ok v -> Some v | Error _ -> None

(* Rust str::trim / trim_start: Unicode Pattern_White_Space
   (U+0009-U+000D, U+0020, U+0085, U+00A0, U+1680,
   U+2000-U+200A, U+2028, U+2029, U+202F, U+205F, U+3000).
   Invalid UTF-8 bytes are not whitespace and stop the trim,
   matching Rust's char-boundary behaviour on &str inputs. *)
let pattern_white_space_at s i =
  let n = String.length s in
  let byte j = if j < n then Char.code s.[j] else -1 in
  match byte i with
  | 0x09 | 0x0A | 0x0B | 0x0C | 0x0D | 0x20 -> Some 1
  | 0xC2 when byte (i + 1) = 0x85 || byte (i + 1) = 0xA0 -> Some 2
  | 0xE1 when byte (i + 1) = 0x9A && byte (i + 2) = 0x80 -> Some 3
  | 0xE2
    when byte (i + 1) = 0x80
         && ((byte (i + 2) >= 0x80 && byte (i + 2) <= 0x8A)
             || byte (i + 2) = 0xA8 || byte (i + 2) = 0xA9
             || byte (i + 2) = 0xAF) ->
      Some 3
  | 0xE2 when byte (i + 1) = 0x81 && byte (i + 2) = 0x9F -> Some 3
  | 0xE3 when byte (i + 1) = 0x80 && byte (i + 2) = 0x80 -> Some 3
  | _ -> None

let trim_start s =
  let n = String.length s in
  let i = ref 0 in
  let rec loop () =
    if !i < n then
      match pattern_white_space_at s !i with
      | Some len ->
          i := !i + len;
          loop ()
      | None -> ()
  in
  loop ();
  String.sub s !i (n - !i)

let trim_end s =
  let rec last_start i =
    (* Start of the last UTF-8 sequence at or before i. *)
    if i <= 0 then 0
    else if Char.code s.[i] land 0xC0 = 0x80 then last_start (i - 1)
    else i
  in
  let j = ref (String.length s) in
  let rec loop () =
    if !j > 0 then
      let start = last_start (!j - 1) in
      match pattern_white_space_at s start with
      | Some len when start + len = !j ->
          j := start;
          loop ()
      | _ -> ()
  in
  loop ();
  String.sub s 0 !j

let trim s = trim_end (trim_start s)

let starts_with s prefix =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with s suffix =
  let ls = String.length suffix in
  String.length s >= ls
  && String.sub s (String.length s - ls) ls = suffix

let contains_sub s sub =
  let ls = String.length sub and n = String.length s in
  if ls = 0 then true
  else
    let rec go i =
      i + ls <= n && (String.sub s i ls = sub || go (i + 1))
    in
    go 0

let contains_char s c = String.contains s c

let find_sub s sub =
  let ls = String.length sub and n = String.length s in
  let rec go i =
    if i + ls > n then None
    else if String.sub s i ls = sub then Some i
    else go (i + 1)
  in
  if ls = 0 then Some 0 else go 0

let split_once s sep =
  match find_sub s sep with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + String.length sep)
            (String.length s - i - String.length sep) )

let rsplit_once s sep =
  let ls = String.length sep and n = String.length s in
  let rec go i =
    if i < 0 then None
    else if i + ls <= n && String.sub s i ls = sep then
      Some (String.sub s 0 i, String.sub s (i + ls) (n - i - ls))
    else go (i - 1)
  in
  go (n - ls)

(* str::rsplit(pat).next(): text after the last match,
   or the whole string when there is no match. *)
let after_last s sep =
  match rsplit_once s sep with Some (_, tail) -> tail | None -> s

let strip_prefix s prefix =
  if starts_with s prefix then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let eq_ignore_case a b =
  String.lowercase_ascii a = String.lowercase_ascii b

(* UTF-8 decode step: (codepoint, byte length); invalid
   bytes count as one unit (Rust strings are valid UTF-8
   by construction; wire JSON from Codex_json likewise). *)
let utf8_step s i =
  let b = Char.code s.[i] in
  if b < 0x80 then (b, 1)
  else if b < 0xE0 && i + 1 < String.length s then
    (((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F), 2)
  else if b < 0xF0 && i + 2 < String.length s then
    ( ((b land 0x0F) lsl 12)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
      lor (Char.code s.[i + 2] land 0x3F),
      3 )
  else if i + 3 < String.length s then
    ( ((b land 0x07) lsl 18)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
      lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
      lor (Char.code s.[i + 3] land 0x3F),
      4 )
  else (b, 1)

let utf16_len s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      let cp, len = utf8_step s i in
      go (i + len) (acc + if cp >= 0x10000 then 2 else 1)
  in
  go 0 0

let label_of j =
  match as_str j with
  | Some s ->
      let t = trim s in
      if t = "" then None else Some t
  | None -> None

(* ---------- turn_metadata.rs types ---------- *)

type resource_activity = Read | Created | Updated

let resource_activity_to_string = function
  | Read -> "read" | Created -> "created" | Updated -> "updated"

let resource_activity_of_string = function
  | "read" -> Some Read
  | "created" -> Some Created
  | "updated" -> Some Updated
  | _ -> None

(* Ord derive order: Read < Created < Updated. *)
let resource_activity_rank = function Read -> 0 | Created -> 1 | Updated -> 2

type external_resource = {
  er_id : string;
  er_url : string;
  er_title : string option; (* unwrap_or_skip on decode *)
  er_mime_type : string option;
  er_activities : resource_activity list;
}

type file_edit = {
  fe_path : string; (* LegacyAppPathString *)
  fe_renamed_to : string option;
  fe_added : int option; (* u32 *)
  fe_removed : int option;
}

type search_link = { sl_url : string; sl_title : string option }

type web_search_record = {
  ws_query : string option;
  ws_queries : string list;
  ws_viewed_url : string option;
  ws_links : search_link list;
}

type provider_icon = { pi_src : string; pi_theme : string option }

type provider_credit = {
  pc_id : string;
  pc_title : string;
  pc_icons : provider_icon list option; (* DefaultOnError *)
  pc_access_mode : string option;
  pc_delay_minutes : int option;
}

type site_publication = {
  sp_project_id : string option;
  sp_id : string option;
  sp_version_id : string option;
  sp_type : string option;
  sp_updated_at : string option;
  sp_kind : string option;
  sp_status : string option;
  sp_slug : string option;
  sp_title : string option;
  sp_is_current : bool option;
  sp_is_async_publication : bool option;
  sp_has_mcp : bool option option; (* double option *)
  sp_current_live_url : string option;
  sp_current_preview_url : string option;
  sp_deployment_url : string option;
  sp_url : string option;
  sp_error : bool option;
  sp_mcp_connection : bool; (* presence-only unit struct *)
}

type site_schedule_suggestion = {
  sss_title : string;
  sss_schedule : string option;
}

type site_receipt = {
  sr_publication : site_publication; (* serde flatten *)
  sr_deployment : site_publication option;
  sr_schedule_suggestion : site_schedule_suggestion option option;
}

type site_automation = {
  sa_id : string;
  sa_title : string;
  sa_is_enabled : bool;
  sa_schedule : string;
  sa_display_schedule : string option;
  sa_next_run_times : string list option;
}

type automation_delete_status = Deleted | Not_found

let automation_delete_status_to_string = function
  | Deleted -> "deleted" | Not_found -> "not_found"

let automation_delete_status_of_string = function
  | "deleted" -> Some Deleted
  | "not_found" -> Some Not_found
  | _ -> None

type automation_kind = Cron | Heartbeat

let automation_kind_to_string = function
  | Cron -> "cron" | Heartbeat -> "heartbeat"

let automation_kind_of_string = function
  | "cron" -> Some Cron | "heartbeat" -> Some Heartbeat | _ -> None

type automation_snapshot = {
  asn_kind : automation_kind;
  asn_name : string;
  asn_rrule : string;
}

type computer_use_app =
  | App_id of string
  | Display_name of string

type browser_tab = {
  bt_id : int64; (* u64 *)
  bt_title : string option;
  bt_url : string option;
  bt_favicon_url : string option;
}

type browser_history = { bh_provider : string; bh_browser_id : string }

type web_mcp_call_kind = List_tools | Invoke_tool

let web_mcp_call_kind_to_string = function
  | List_tools -> "listTools" | Invoke_tool -> "invokeTool"

type web_mcp_call = {
  wmc_kind : web_mcp_call_kind;
  wmc_name : string;
  wmc_title : string option;
  wmc_source_hostname : string option;
  wmc_has_details : bool; (* skip_serializing_if = Not::not *)
}

type browser_use_surface = {
  bus_backend : string option;
  bus_browser_family : string option;
  bus_extension_instance_id : string option;
  bus_browser_id : string option;
  bus_history : browser_history option;
  bus_session_ended : bool option;
  bus_open_tabs : browser_tab list option;
  bus_web_mcp_calls : web_mcp_call list option;
}

type tool_surface =
  | Browser_use of browser_use_surface
  | Computer_use of computer_use_app option

type tool_card =
  | Card_page of {
      page_id : string;
      title : string option;
      activity : resource_activity;
    }
  | Card_drive of {
      urls : string list;
      title : string option;
      mime_type : string option;
    }
  | Card_site_schedule of site_automation
  | Card_site of { receipt : site_receipt; project_id : string option }
  | Card_browser_tool of {
      surface : tool_surface option;
      page_url : string option;
      title : string option;
      computer_use_chrome : bool;
    }
  | Card_environment_review
  | Card_created_task of {
      kind : string;
      thread_id : string option;
      client_thread_id : string option;
      host_id : string option;
      target : string option;
    }
  | Card_automation_view of { automation_id : string }
  | Card_automation_delete of {
      automation_id : string;
      status : automation_delete_status;
      snapshot : automation_snapshot option;
    }
  | Card_environment_setup of {
      name : string;
      access : string;
      network_enabled : bool;
      success : bool;
      repositories : string list;
      secret_names : string list;
      network_domains : string list option;
    }

type agent_activity =
  | Act_lifecycle of {
      kind : J.t; (* SubAgentActivityKind, carried verbatim *)
      agent_thread_id : string;
      agent_path : string;
      model : string option;
    }
  | Act_collaboration of {
      tool : J.t; (* CollabAgentTool *)
      status : J.t; (* CollabAgentToolCallStatus *)
      sender_thread_id : string;
      model : string option;
      assignment_preview : string option;
      assignment_preview_deferred : bool;
    }
  | Act_participant of {
      thread_id : string;
      receiver_index : int option; (* u32 *)
      status : J.t option; (* CollabAgentStatus *)
    }

type mcp_tool_call_record = {
  mt_server : string;
  mt_tool : string;
  mt_plugin_id : string option;
  mt_app_context : J.t option; (* McpToolCallAppContext verbatim *)
  mt_resource_uri : string option;
  mt_requires_full_item : bool; (* skip when false *)
  mt_card : tool_card option; (* skip when None *)
  mt_providers : provider_credit list option;
  mt_has_explicit_resource_activities : bool;
  mt_resources : external_resource list;
}

type generated_image_record = {
  gi_image_ref : J.t option; (* skip when None *)
  gi_generation_id : string option; (* default *)
  gi_status : string;
  gi_file_id : string option;
  gi_saved_path : string option;
  gi_saved_path_uri : J.t option;
  gi_has_panorama_prompt : bool option;
  gi_failure : J.t option;
  gi_transparent_background : bool option;
}

type record =
  | Rec_file_edits of { cwd : string option; files : file_edit list }
  | Rec_tool_card of tool_card
  | Rec_mcp_tool_call of mcp_tool_call_record
  | Rec_agent of agent_activity
  | Rec_command
  | Rec_reasoning
  | Rec_commentary
  | Rec_steer of {
      content_index : int;
      client_id : string option;
      input : J.t; (* UserInput verbatim *)
    }
  | Rec_steer_inline_image of {
      image_ref : J.t option;
      detail : J.t option;
      content_index : int;
      client_id : string option;
    }
  | Rec_attachment of { path : string }
  | Rec_generated_image of generated_image_record
  | Rec_web_search of web_search_record

(* ---------- wire rendering (serde shapes) ---------- *)

let opt_str = function None -> J.Null | Some s -> J.String s
let opt_bool = function None -> J.Null | Some b -> J.Bool b
let opt_int = function None -> J.Null | Some i -> J.int i
let str_list xs = J.Array (List.map (fun s -> J.String s) xs)

(* skip_serializing_none: drop None fields entirely. *)
let obj_skip fields =
  J.Object
    (List.filter_map
       (fun (k, v) -> match v with None -> None | Some v -> Some (k, v))
       fields)

let some_str = function None -> None | Some s -> Some (J.String s)
let some_bool = function None -> None | Some b -> Some (J.Bool b)
let some_int = function None -> None | Some i -> Some (J.int i)

let external_resource_to_json r =
  obj_skip
    [ ("id", Some (J.String r.er_id));
      ("url", Some (J.String r.er_url));
      ("title", some_str r.er_title);
      ("mimeType", some_str r.er_mime_type);
      ( "activities",
        Some
          (J.Array
             (List.map
                (fun a -> J.String (resource_activity_to_string a))
                r.er_activities)) ) ]

let file_edit_to_json f =
  J.Object
    [ ("path", J.String f.fe_path);
      ("renamedTo", opt_str f.fe_renamed_to);
      ("added", opt_int f.fe_added);
      ("removed", opt_int f.fe_removed) ]

let provider_credit_to_json c =
  obj_skip
    [ ("id", Some (J.String c.pc_id));
      ("title", Some (J.String c.pc_title));
      ( "icons",
        match c.pc_icons with
        | None -> None
        | Some icons ->
            Some
              (J.Array
                 (List.map
                    (fun i ->
                      obj_skip
                        [ ("src", Some (J.String i.pi_src));
                          ("theme", some_str i.pi_theme) ])
                    icons)) );
      ("accessMode", some_str c.pc_access_mode);
      ("delayMinutes", some_int c.pc_delay_minutes) ]

let site_publication_fields p =
  [ ("project_id", some_str p.sp_project_id);
    ("id", some_str p.sp_id);
    ("version_id", some_str p.sp_version_id);
    ("type", some_str p.sp_type);
    ("updated_at", some_str p.sp_updated_at);
    ("kind", some_str p.sp_kind);
    ("status", some_str p.sp_status);
    ("slug", some_str p.sp_slug);
    ("title", some_str p.sp_title);
    ("is_current", some_bool p.sp_is_current);
    ("is_async_publication", some_bool p.sp_is_async_publication);
    ( "has_mcp",
      match p.sp_has_mcp with
      | None -> None
      | Some v -> Some (opt_bool v) );
    ("current_live_url", some_str p.sp_current_live_url);
    ("current_preview_url", some_str p.sp_current_preview_url);
    ("deployment_url", some_str p.sp_deployment_url);
    ("url", some_str p.sp_url);
    ("error", some_bool p.sp_error);
    ( "mcp_connection",
      if p.sp_mcp_connection then Some (J.Object []) else None ) ]

let site_publication_to_json p = obj_skip (site_publication_fields p)

let site_receipt_to_json r =
  obj_skip
    (site_publication_fields r.sr_publication
    @ [ ( "deployment",
          match r.sr_deployment with
          | None -> None
          | Some d -> Some (site_publication_to_json d) );
        ( "schedule_suggestion",
          match r.sr_schedule_suggestion with
          | None -> None
          | Some None -> Some J.Null
          | Some (Some s) ->
              Some
                (obj_skip
                   [ ("title", Some (J.String s.sss_title));
                     ("schedule", some_str s.sss_schedule) ]) ) ])

let site_automation_to_json a =
  obj_skip
    [ ("id", Some (J.String a.sa_id));
      ("title", Some (J.String a.sa_title));
      ("is_enabled", Some (J.Bool a.sa_is_enabled));
      ("schedule", Some (J.String a.sa_schedule));
      ("display_schedule", some_str a.sa_display_schedule);
      ( "next_run_times",
        match a.sa_next_run_times with
        | None -> None
        | Some ts -> Some (str_list ts) ) ]

let browser_tab_to_json t =
  obj_skip
    [ ("id", Some (J.int64 t.bt_id));
      ("title", some_str t.bt_title);
      ("url", some_str t.bt_url);
      ("faviconUrl", some_str t.bt_favicon_url) ]

let web_mcp_call_to_json c =
  obj_skip
    [ ("kind", Some (J.String (web_mcp_call_kind_to_string c.wmc_kind)));
      ("name", Some (J.String c.wmc_name));
      ("title", some_str c.wmc_title);
      ("sourceHostname", some_str c.wmc_source_hostname);
      ( "hasDetails",
        if c.wmc_has_details then Some (J.Bool true) else None ) ]

let tool_surface_to_json = function
  | Browser_use s ->
      obj_skip
        [ ("kind", Some (J.String "browserUse"));
          ("backend", some_str s.bus_backend);
          ("browserFamily", some_str s.bus_browser_family);
          ("extensionInstanceId", some_str s.bus_extension_instance_id);
          ("browserId", some_str s.bus_browser_id);
          ( "history",
            match s.bus_history with
            | None -> None
            | Some h ->
                Some
                  (J.Object
                     [ ("provider", J.String h.bh_provider);
                       ("browser_id", J.String h.bh_browser_id) ]) );
          ("sessionEnded", some_bool s.bus_session_ended);
          ( "openTabs",
            match s.bus_open_tabs with
            | None -> None
            | Some tabs -> Some (J.Array (List.map browser_tab_to_json tabs)) );
          ( "webMcpCalls",
            match s.bus_web_mcp_calls with
            | None -> None
            | Some calls ->
                Some (J.Array (List.map web_mcp_call_to_json calls)) ) ]
  | Computer_use app ->
      J.Object
        [ ("kind", J.String "computerUse");
          ( "app",
            match app with
            | None -> J.Null
            | Some (App_id id) ->
                J.Object
                  [ ("kind", J.String "appId"); ("appId", J.String id) ]
            | Some (Display_name name) ->
                J.Object
                  [ ("kind", J.String "displayName");
                    ("displayName", J.String name) ] ) ]

let tool_card_to_json = function
  | Card_page { page_id; title; activity } ->
      J.Object
        [ ("type", J.String "page");
          ("pageId", J.String page_id);
          ("title", opt_str title);
          ("activity", J.String (resource_activity_to_string activity)) ]
  | Card_drive { urls; title; mime_type } ->
      J.Object
        [ ("type", J.String "drive");
          ("urls", str_list urls);
          ("title", opt_str title);
          ("mimeType", opt_str mime_type) ]
  | Card_site_schedule automation ->
      J.Object
        [ ("type", J.String "siteSchedule");
          ("automation", site_automation_to_json automation) ]
  | Card_site { receipt; project_id } ->
      obj_skip
        [ ("type", Some (J.String "site"));
          ("receipt", Some (site_receipt_to_json receipt));
          ("projectId", some_str project_id) ]
  | Card_browser_tool { surface; page_url; title; computer_use_chrome } ->
      J.Object
        [ ("type", J.String "browserTool");
          ( "surface",
            match surface with
            | None -> J.Null
            | Some s -> tool_surface_to_json s );
          ("pageUrl", opt_str page_url);
          ("title", opt_str title);
          ("computerUseChrome", J.Bool computer_use_chrome) ]
  | Card_environment_review ->
      J.Object [ ("type", J.String "environmentReview") ]
  | Card_created_task { kind; thread_id; client_thread_id; host_id; target } ->
      J.Object
        [ ("type", J.String "createdTask");
          ("kind", J.String kind);
          ("threadId", opt_str thread_id);
          ("clientThreadId", opt_str client_thread_id);
          ("hostId", opt_str host_id);
          ("target", opt_str target) ]
  | Card_automation_view { automation_id } ->
      J.Object
        [ ("type", J.String "automationView");
          ("automationId", J.String automation_id) ]
  | Card_automation_delete { automation_id; status; snapshot } ->
      J.Object
        [ ("type", J.String "automationDelete");
          ("automationId", J.String automation_id);
          ("status", J.String (automation_delete_status_to_string status));
          ( "snapshot",
            match snapshot with
            | None -> J.Null
            | Some s ->
                J.Object
                  [ ("kind", J.String (automation_kind_to_string s.asn_kind));
                    ("name", J.String s.asn_name);
                    ("rrule", J.String s.asn_rrule) ] ) ]
  | Card_environment_setup
      { name; access; network_enabled; success; repositories; secret_names;
        network_domains } ->
      J.Object
        [ ("type", J.String "environmentSetup");
          ("name", J.String name);
          ("access", J.String access);
          ("networkEnabled", J.Bool network_enabled);
          ("success", J.Bool success);
          ("repositories", str_list repositories);
          ("secretNames", str_list secret_names);
          ( "networkDomains",
            match network_domains with
            | None -> J.Null
            | Some ds -> str_list ds ) ]

let agent_activity_to_json = function
  | Act_lifecycle { kind; agent_thread_id; agent_path; model } ->
      J.Object
        [ ("type", J.String "lifecycle");
          ("kind", kind);
          ("agentThreadId", J.String agent_thread_id);
          ("agentPath", J.String agent_path);
          ("model", opt_str model) ]
  | Act_collaboration
      { tool; status; sender_thread_id; model; assignment_preview;
        assignment_preview_deferred } ->
      obj_skip
        [ ("type", Some (J.String "collaboration"));
          ("tool", Some tool);
          ("status", Some status);
          ("senderThreadId", Some (J.String sender_thread_id));
          ("model", Some (opt_str model));
          ("assignmentPreview", Some (opt_str assignment_preview));
          ( "assignmentPreviewDeferred",
            if assignment_preview_deferred then Some (J.Bool true)
            else None ) ]
  | Act_participant { thread_id; receiver_index; status } ->
      J.Object
        [ ("type", J.String "participant");
          ("threadId", J.String thread_id);
          ("receiverIndex", opt_int receiver_index);
          ("status", match status with None -> J.Null | Some s -> s) ]

let mcp_tool_call_record_to_json r =
  obj_skip
    [ ("server", Some (J.String r.mt_server));
      ("tool", Some (J.String r.mt_tool));
      ("pluginId", Some (opt_str r.mt_plugin_id));
      ( "appContext",
        Some (match r.mt_app_context with None -> J.Null | Some c -> c) );
      ("resourceUri", Some (opt_str r.mt_resource_uri));
      ( "requiresFullItem",
        if r.mt_requires_full_item then Some (J.Bool true) else None );
      ( "card",
        match r.mt_card with
        | None -> None
        | Some c -> Some (tool_card_to_json c) );
      ( "providers",
        Some
          (match r.mt_providers with
           | None -> J.Null
           | Some ps -> J.Array (List.map provider_credit_to_json ps)) );
      ( "hasExplicitResourceActivities",
        Some (J.Bool r.mt_has_explicit_resource_activities) );
      ( "resources",
        Some (J.Array (List.map external_resource_to_json r.mt_resources)) ) ]

let record_to_json = function
  | Rec_file_edits { cwd; files } ->
      J.Object
        [ ("type", J.String "fileEdits");
          ("cwd", opt_str cwd);
          ("files", J.Array (List.map file_edit_to_json files)) ]
  | Rec_tool_card card ->
      J.Object
        [ ("type", J.String "toolCard"); ("card", tool_card_to_json card) ]
  | Rec_mcp_tool_call r ->
      (* newtype variant: fields merge with the tag *)
      (match mcp_tool_call_record_to_json r with
       | J.Object fields ->
           J.Object (("type", J.String "mcpToolCall") :: fields)
       | other -> other)
  | Rec_agent activity ->
      J.Object
        [ ("type", J.String "agent");
          ("activity", agent_activity_to_json activity) ]
  | Rec_command -> J.Object [ ("type", J.String "command") ]
  | Rec_reasoning -> J.Object [ ("type", J.String "reasoning") ]
  | Rec_commentary -> J.Object [ ("type", J.String "commentary") ]
  | Rec_steer { content_index; client_id; input } ->
      obj_skip
        [ ("type", Some (J.String "steer"));
          ("contentIndex", Some (J.int content_index));
          ("clientId", some_str client_id);
          ("input", Some input) ]
  | Rec_steer_inline_image { image_ref; detail; content_index; client_id } ->
      obj_skip
        [ ("type", Some (J.String "steerInlineImage"));
          ("imageRef", image_ref);
          ("detail", detail);
          ("contentIndex", Some (J.int content_index));
          ("clientId", some_str client_id) ]
  | Rec_attachment { path } ->
      J.Object
        [ ("type", J.String "attachment"); ("path", J.String path) ]
  | Rec_generated_image g ->
      obj_skip
        [ ("type", Some (J.String "generatedImage"));
          ("imageRef", g.gi_image_ref);
          ("generationId", some_str g.gi_generation_id);
          ("status", Some (J.String g.gi_status));
          ("fileId", Some (opt_str g.gi_file_id));
          ("savedPath", Some (opt_str g.gi_saved_path));
          ("savedPathUri", Some (match g.gi_saved_path_uri with
             | None -> J.Null | Some u -> u));
          ("hasPanoramaPrompt", Some (opt_bool g.gi_has_panorama_prompt));
          ("failure", Some (match g.gi_failure with
             | None -> J.Null | Some f -> f));
          ( "transparentBackground",
            Some (opt_bool g.gi_transparent_background) ) ]
  | Rec_web_search w ->
      J.Object
        [ ("type", J.String "webSearch");
          ("query", opt_str w.ws_query);
          ("queries", str_list w.ws_queries);
          ("viewedUrl", opt_str w.ws_viewed_url);
          ( "links",
            J.Array
              (List.map
                 (fun l ->
                   J.Object
                     [ ("url", J.String l.sl_url);
                       ("title", opt_str l.sl_title) ])
                 w.ws_links) ) ]

(* ThreadMetadataListParams/Entry/Page/Response shapes:
   limit defaults to 128 and is capped at 128 (doc
   contract; paging itself is the app-server track's). *)
let metadata_list_limit_default = 128
let metadata_list_limit_cap = 128

let metadata_list_effective_limit = function
  | None -> metadata_list_limit_default
  | Some n -> min n metadata_list_limit_cap

type metadata_entry = {
  me_turn_id : string;
  me_source_item_id : string option;
  me_first_seen_ordinal : int64;
  me_record : record;
}

let metadata_entry_to_json e =
  J.Object
    [ ("turnId", J.String e.me_turn_id);
      ("sourceItemId", opt_str e.me_source_item_id);
      ("firstSeenOrdinal", J.int64 e.me_first_seen_ordinal);
      ("record", record_to_json e.me_record) ]

(* ---------- mod.rs dispatch contract ---------- *)

(* Storage format shared by compatible records. *)
let format = 4096L

let item_id item = match as_str (get "id" item) with Some s -> s | None -> ""
let item_type item = as_str (get "type" item)

(* ---------- activity.rs ---------- *)

let is_skill_path path =
  let parts =
    String.split_on_char '/' (trim path)
    |> List.concat_map (String.split_on_char '\\')
  in
  let _any names =
    List.exists
      (fun part -> List.exists (eq_ignore_case part) names)
      parts
  in
  (* upstream consumes one split iterator twice: the
     second any() only sees parts after the first match.
     Replicated exactly. *)
  let rec first_any = function
    | [] -> None
    | part :: rest ->
        if List.exists (eq_ignore_case part)
             [ ".codex"; ".agents"; "plugins" ]
        then Some rest
        else first_any rest
  in
  match first_any parts with
  | None -> false
  | Some rest ->
      List.exists
        (fun part ->
          eq_ignore_case part "skills" || eq_ignore_case part "skill.md")
        rest

let collect_activity item : record list option =
  match item_type item with
  | Some "reasoning" ->
      let summary =
        match as_array (get "summary" item) with
        | Some xs -> List.filter_map as_str xs
        | None -> []
      in
      if List.for_all (fun s -> s = "") summary then Some []
      else Some [ Rec_reasoning ]
  | Some "commandExecution" ->
      let actions =
        match as_array (get "commandActions" item) with
        | Some xs -> xs
        | None -> []
      in
      let skill_action action =
        match as_str (get "type" action) with
        | Some "read" ->
            (match as_str (get "path" action) with
             | Some p -> is_skill_path p
             | None -> false)
            || (match as_str (get "name" action) with
                | Some n -> is_skill_path n
                | None -> false)
        | Some ("search" | "listFiles") ->
            (match as_str (get "path" action) with
             | Some p -> is_skill_path p
             | None -> false)
        | _ -> false
      in
      if List.exists skill_action actions then None
      else Some [ Rec_command ]
  | Some "agentMessage" ->
      let phase_ok = eq_str (get "phase" item) "commentary" in
      let absent key = is_null (get key item) in
      let text_v = match as_str (get "text" item) with
        | Some t -> t | None -> "" in
      let directive_line line =
        starts_with (trim_start line) "::"
        || (contains_sub line "::"
            && (contains_char line '{' || contains_char line '['))
      in
      if
        phase_ok && absent "moderation" && absent "delivery"
        && absent "questions" && absent "memoryCitation"
        && not
             (List.exists directive_line
                (String.split_on_char '\n' text_v))
        && not (contains_sub text_v "\238\136\128")
        && not (contains_sub text_v "\226\128\160L")
        && not (contains_sub text_v ":codex-file-citation")
      then
        if trim text_v = "" then Some [] else Some [ Rec_commentary ]
      else None
  | Some "sleep" -> Some []
  | _ -> None

(* ---------- agents.rs ---------- *)

let assignment_preview prompt =
  let request =
    match split_once prompt "\n</page-comment-context>\n" with
    | Some (_, tail) -> (
        match split_once tail "## My request:\n" with
        | None -> None
        | Some (_, request) ->
            if contains_sub request "## My request" then None
            else Some request)
    | None ->
        Some
          (after_last
             (after_last prompt "## My request:")
             "## My request for Codex:")
  in
  match request with
  | None -> None
  | Some request ->
      let request = trim request in
      if request = "" then None
      else
        let n = String.length request in
        let rec scan i units =
          if i >= n then n
          else
            let cp, len = utf8_step request i in
            let units = units + if cp >= 0x10000 then 2 else 1 in
            if units > 256 then i else scan (i + len) units
        in
        let end_ = scan 0 0 in
        let excerpt = String.sub request 0 end_ in
        if end_ < n && (contains_char excerpt '[' || contains_char excerpt '<')
        then None
        else Some excerpt

let collect_agents item : record list option =
  match item_type item with
  | Some "subAgentActivity" ->
      Some
        [ Rec_agent
            (Act_lifecycle
               { kind = get "kind" item;
                 agent_thread_id =
                   (match as_str (get "agentThreadId" item) with
                    | Some s -> s | None -> "");
                 agent_path =
                   (match as_str (get "agentPath" item) with
                    | Some s -> s | None -> "");
                 model = as_str (get "model" item) }) ]
  | Some "collabAgentToolCall" ->
      let receivers =
        match as_array (get "receiverThreadIds" item) with
        | Some xs -> List.filter_map as_str xs
        | None -> []
      in
      let states =
        match as_object (get "agentsStates" item) with
        | Some fs -> fs
        | None -> []
      in
      let prompt = as_str (get "prompt" item) in
      let assignment =
        match prompt with
        | Some p when receivers <> [] && trim p <> "" -> Some p
        | _ -> None
      in
      let preview =
        match assignment with
        | Some p -> assignment_preview p
        | None -> None
      in
      let tool = get "tool" item in
      let model =
        if eq_str tool "spawnAgent" then as_str (get "model" item)
        else None
      in
      let head =
        Rec_agent
          (Act_collaboration
             { tool;
               status = get "status" item;
               sender_thread_id =
                 (match as_str (get "senderThreadId" item) with
                  | Some s -> s | None -> "");
               model;
               assignment_preview = preview;
               assignment_preview_deferred =
                 assignment <> None && preview = None })
      in
      let remaining = ref states in
      let participants =
        List.mapi
          (fun index thread_id ->
            let status =
              match List.assoc_opt thread_id !remaining with
              | Some state ->
                  remaining :=
                    List.filter (fun (k, _) -> k <> thread_id) !remaining;
                  let s = get "status" state in
                  if is_null s then None else Some s
              | None -> None
            in
            Rec_agent
              (Act_participant
                 { thread_id; receiver_index = Some index; status }))
          receivers
      in
      let additional =
        List.sort (fun (a, _) (b, _) -> String.compare a b) !remaining
      in
      let extra =
        List.map
          (fun (thread_id, state) ->
            Rec_agent
              (Act_participant
                 { thread_id;
                   receiver_index = None;
                   status =
                     (let s = get "status" state in
                      if is_null s then None else Some s) }))
          additional
      in
      Some (head :: (participants @ extra))
  | _ -> None

(* ---------- attachments.rs ---------- *)

(* rollout::is_rollout_image_reference: private projection
   token prefix (value in code only, copy-first). *)
let rollout_image_reference_prefix = "@codex-rollout-image:"

let is_rollout_image_reference url =
  starts_with url rollout_image_reference_prefix

let collect_attachments content client_id in_summary : record list option =
  let client_id = ref client_id in
  let take_client_id () =
    let v = !client_id in
    client_id := None;
    v
  in
  (* UserInput::Text deserialization defaults text_elements to
     the empty list, and the steer record re-serializes it. *)
  let normalize_input input =
    match (as_str (get "type" input), input) with
    | Some "text", J.Object fields
      when not (List.mem_assoc "text_elements" fields) ->
        J.Object (fields @ [ ("text_elements", J.Array []) ])
    | _ -> input
  in
  (* client_id.take() happens in content order upstream, so the
     head record is built (and takes the id) before recursing. *)
  let rec go index = function
    | [] -> Some []
    | input :: rest -> (
        let input = normalize_input input in
        let ty = as_str (get "type" input) in
        let head =
          match ty with
          | Some ("audio" | "localAudio") -> None
          | Some "localImage" when in_summary -> (
              match as_str (get "path" input) with
              | Some path -> Some (Some (Rec_attachment { path }))
              | None -> None)
          | _ when in_summary -> Some None
          | Some "image" ->
              let url = as_str (get "url" input) in
              let inline_ok =
                match url with
                | Some u ->
                    is_rollout_image_reference u
                    || (String.length u >= 5
                        && eq_ignore_case (String.sub u 0 5) "data:")
                | None -> false
              in
              if inline_ok then
                Some
                  (Some
                     (Rec_steer_inline_image
                        { image_ref = None;
                          detail =
                            (let d = get "detail" input in
                             if is_null d then None else Some d);
                          content_index = index;
                          client_id = take_client_id () }))
              else
                Some
                  (Some
                     (Rec_steer
                        { content_index = index;
                          client_id = take_client_id ();
                          input }))
          | _ ->
              Some
                (Some
                   (Rec_steer
                      { content_index = index;
                        client_id = take_client_id ();
                        input }))
        in
        match head with
        | None -> None
        | Some head -> (
            match go (index + 1) rest with
            | Some rs ->
                Some
                  (match head with
                   | Some record -> record :: rs
                   | None -> rs)
            | None -> None))
  in
  go 0 content

(* ---------- images.rs / web_search.rs ---------- *)

let collect_image item : record list =
  let image = get "image" item in
  let file_id =
    if eq_str (get "type" image) "file" then as_str (get "fileId" image)
    else None
  in
  let has_panorama =
    match as_str (get "revisedPrompt" item) with
    | None -> None
    | Some prompt ->
        let p = String.lowercase_ascii prompt in
        Some
          (contains_sub p "360" || contains_sub p "equirectangular"
           || contains_sub p "panorama")
  in
  [ Rec_generated_image
      { gi_image_ref = None;
        gi_generation_id = as_str (get "generationId" item);
        gi_status =
          (match as_str (get "status" item) with
           | Some s -> s | None -> "");
        gi_file_id = file_id;
        gi_saved_path = as_str (get "savedPath" item);
        gi_saved_path_uri =
          (let u = get "savedPathUri" item in
           if is_null u then None else Some u);
        gi_has_panorama_prompt = has_panorama;
        gi_failure =
          (let f = get "failure" item in
           if is_null f then None else Some f);
        gi_transparent_background =
          J.as_bool (get "transparentBackground" item) } ]

let collect_web_search item : record list =
  let action = get "action" item in
  let query, queries, viewed_url =
    match as_str (get "type" action) with
    | Some "search" ->
        ( as_str (get "query" action),
          (match as_array (get "queries" action) with
           | Some xs -> List.filter_map as_str xs
           | None -> []),
          None )
    | Some ("openPage" | "findInPage") ->
        (None, [], as_str (get "url" action))
    | _ ->
        ( None,
          (match as_str (get "query" item) with
           | Some q -> [ q ] | None -> []),
          None )
  in
  let results =
    match as_array (get "results" item) with Some xs -> xs | None -> []
  in
  let links =
    List.filter_map
      (fun result ->
        if not (eq_str (get "type" result) "text_result") then None
        else
          match as_str (get "url" result) with
          | None -> None
          | Some url ->
              Some { sl_url = url; sl_title = as_str (get "title" result) })
      results
  in
  [ Rec_web_search
      { ws_query = query; ws_queries = queries;
        ws_viewed_url = viewed_url; ws_links = links } ]

(* ---------- file_edits.rs ---------- *)

type file_patch = {
  fp_ordinal : int64;
  fp_item_id : string;
  fp_cwd : string option;
  mutable fp_files : file_edit list;
  fp_budget : int;
}

(* utils/string serialized_json_bytes (round 18 live). *)
let serialized_json_bytes j =
  Codex_output_truncation_utils.serialized_json_bytes j

let file_patch_new item ordinal cwd : file_patch option =
  (* item = ThreadItem envelope {payload, startedAtMs,
     completedAtMs}; payload bytes measured first. *)
  let payload = get "payload" item in
  let payload_bytes = serialized_json_bytes payload in
  if not (eq_str (get "type" payload) "fileChange") then None
  else if not (eq_str (get "status" payload) "completed") then None
  else
    let id = item_id payload in
    let changes =
      match as_array (get "changes" payload) with
      | Some xs -> xs
      | None -> []
    in
    if id = "" || changes = [] then None
    else
      let files =
        List.map
          (fun change ->
            let kind = get "kind" change in
            let renamed_to =
              if eq_str (get "type" kind) "update" then
                as_str (get "movePath" kind)
              else None
            in
            { fe_path =
                (match as_str (get "path" change) with
                 | Some p -> p | None -> "");
              fe_renamed_to = renamed_to;
              fe_added = None;
              fe_removed = None })
          changes
      in
      let started = get "startedAtMs" item in
      let completed = get "completedAtMs" item in
      let item_envelope =
        J.Object
          [ ( "item",
              J.Object
                [ ("startedAtMs", started); ("completedAtMs", completed) ] );
            ("startedAtMs", started);
            ("completedAtMs", completed) ]
      in
      let record_envelope =
        J.Object
          [ ("sourceItemId", J.String id);
            ("firstSeenOrdinal", J.int64 ordinal);
            ("record", J.int 0) ]
      in
      let overhead =
        max 0
          (serialized_json_bytes record_envelope
           - serialized_json_bytes item_envelope)
      in
      Some
        { fp_ordinal = ordinal;
          fp_item_id = id;
          fp_cwd = cwd;
          fp_files = files;
          fp_budget = max 0 (payload_bytes - overhead) }

let file_patch_record p =
  Rec_file_edits { cwd = p.fp_cwd; files = p.fp_files }

(* finish: attribute net counts to the last occurrence of
   each destination, tracking renames; any ambiguity
   (double rename, duplicate destination, unmatched or
   leftover edit) declines the whole attribution. *)
let file_patch_finish patches edits : bool =
  (* destination -> (origin, patch index, file index) *)
  let last = ref [] in
  let ok = ref true in
  List.iteri
    (fun pi patch ->
      patch.fp_files <-
        List.map
          (fun f -> { f with fe_added = None; fe_removed = None })
          patch.fp_files;
      List.iteri
        (fun fi file ->
          if !ok then (
            let origin, _ =
              match List.assoc_opt file.fe_path !last with
              | Some (origin, _, _) ->
                  last :=
                    List.filter (fun (k, _) -> k <> file.fe_path) !last;
                  (origin, ())
              | None -> (file.fe_path, ())
            in
            if file.fe_renamed_to <> None && origin <> file.fe_path then
              ok := false
            else
              let destination =
                match file.fe_renamed_to with
                | Some d -> d
                | None -> file.fe_path
              in
              if List.mem_assoc destination !last then ok := false
              else last := (destination, (origin, pi, fi)) :: !last))
        patch.fp_files)
    patches;
  if not !ok then false
  else
    let applied = ref true in
    List.iter
      (fun edit ->
        if !applied then
          let destination =
            match edit.fe_renamed_to with
            | Some d -> d
            | None -> edit.fe_path
          in
          match List.assoc_opt destination !last with
          | None -> applied := false
          | Some (origin, pi, fi) ->
              if origin <> edit.fe_path then applied := false
              else (
                last :=
                  List.filter (fun (k, _) -> k <> destination) !last;
                let patch = List.nth patches pi in
                patch.fp_files <-
                  List.mapi
                    (fun i f ->
                      if i = fi then
                        { f with fe_added = edit.fe_added;
                                 fe_removed = edit.fe_removed }
                      else f)
                    patch.fp_files))
      edits;
    !applied && !last = []
