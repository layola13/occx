(* Typed history / analytics / feedback / tool-suggest TOML
   (config/src/types.rs History / HistoryPersistence /
   AnalyticsConfigToml / FeedbackConfigToml /
   ToolSuggestDiscoverableType / ToolSuggestDiscoverable /
   ToolSuggestDisabledTool / ToolSuggestConfig, round 72).

   The config.toml shape checks lived in the generic field-check
   table in Codex_config_toml_types (analytics / feedback /
   tool_suggest) and the hand-rolled decode_history extractor,
   but HistoryPersistence and ToolSuggestDiscoverableType used
   the custom string-only "unit variant" wording instead of the
   derive-enum wording, and decode_history silently kept the
   first sighting of a duplicate field.  Those are fixed in
   Codex_config_toml_types this round; this module carries the
   typed serde surface that had no exact bodies: decode, encode
   and Debug for the whole cluster, plus the
   ToolSuggestDisabledTool plugin / connector constructors and
   normalized().

   Serde shape:
   - Every struct carries only
     #[schemars(deny_unknown_fields)]: unknown keys are ignored
     by serde even repeated or ill-typed, and their values never
     decode.  The Rust field name kind is unknown (the serde
     rename is "type"), so a kind key is ignored even ill-typed.
   - Known fields decode in document order; a duplicate known
     field errors before its second value decodes, and an
     ill-typed first sighting errors first.
   - History carries #[serde(default)] and derives Default:
     persistence defaults to save-all, max_bytes to None.
     AnalyticsConfigToml / FeedbackConfigToml enabled is
     Option<bool> and defaults to None when absent.
     ToolSuggestConfig discoverables / disabled_tools carry
     #[serde(default)] and default to empty vectors.
   - ToolSuggestDiscoverable / ToolSuggestDisabledTool require
     both type and id: a present-field error beats a missing
     one, and when both are missing the missing check reports
     in declaration order (type before id).
   - HistoryPersistence (rename_all = "kebab-case": save-all /
     none, default SaveAll) and ToolSuggestDiscoverableType
     (rename_all = "snake_case": connector / plugin) are derive
     enums: an unknown string is the unknown-variant wording, a
     non-string is "invalid type: ..., expected enum <Name>",
     and a TOML datetime deserializes as its string spelling.
   - max_bytes is Option<usize>: a negative integer is
     "invalid value: integer `-1`, expected usize", any other
     shape is "invalid type: ..., expected usize".  id is a
     String and accepts a datetime spelling.
   - Serialize: History.persistence always materializes,
     max_bytes skips when None; analytics / feedback enabled
     skips when None; ToolSuggestConfig materializes both
     vectors even when empty; entries encode type then id
     (declaration order, renamed key).  Unknown keys drop on
     encode; encode does not re-validate.
   - Debug is derived (the entry structs print the Rust field
     name kind).
   - ToolSuggestDisabledTool::normalized trims the id (Rust
     str::trim, Unicode Pattern_White_Space) and returns None
     when nothing remains; the kind is preserved.

   Reuse note: ococ has no history / analytics / feedback /
   tool-suggest config surface (registration only, no
   linking). *)

module T = Codex_toml
module Apps = Codex_config_apps_config_toml

type history_persistence = Save_all | Persistence_none

(* HistoryPersistence derives Default upstream (SaveAll). *)
let default_history_persistence = Save_all

let history_persistence_to_string = function
  | Save_all -> "save-all"
  | Persistence_none -> "none"

let history_persistence_of_string = function
  | "save-all" -> Some Save_all
  | "none" -> Some Persistence_none
  | _ -> None

let history_persistence_debug = function
  | Save_all -> "SaveAll"
  | Persistence_none -> "None"

type history = {
  h_persistence : history_persistence;
  h_max_bytes : int64 option;
}

(* History derives Default upstream. *)
let default_history = { h_persistence = Save_all; h_max_bytes = None }

type analytics_config = { an_enabled : bool option }

(* AnalyticsConfigToml derives Default upstream. *)
let default_analytics_config = { an_enabled = None }

type feedback_config = { fb_enabled : bool option }

(* FeedbackConfigToml derives Default upstream. *)
let default_feedback_config = { fb_enabled = None }

type tool_suggest_discoverable_type = Connector | Plugin

let tool_suggest_discoverable_type_to_string = function
  | Connector -> "connector"
  | Plugin -> "plugin"

let tool_suggest_discoverable_type_of_string = function
  | "connector" -> Some Connector
  | "plugin" -> Some Plugin
  | _ -> None

let tool_suggest_discoverable_type_debug = function
  | Connector -> "Connector"
  | Plugin -> "Plugin"

type tool_suggest_discoverable = {
  tsd_kind : tool_suggest_discoverable_type;
  tsd_id : string;
}

type tool_suggest_disabled_tool = {
  tsdt_kind : tool_suggest_discoverable_type;
  tsdt_id : string;
}

(* ToolSuggestDisabledTool::plugin / ::connector *)
let disabled_tool_plugin id = { tsdt_kind = Plugin; tsdt_id = id }
let disabled_tool_connector id = { tsdt_kind = Connector; tsdt_id = id }

(* Rust str::trim: Unicode Pattern_White_Space at both ends. *)
let is_pattern_white_space cp =
  (cp >= 0x09 && cp <= 0x0d)
  || cp = 0x20 || cp = 0x85 || cp = 0xa0 || cp = 0x1680
  || (cp >= 0x2000 && cp <= 0x200a)
  || cp = 0x2028 || cp = 0x2029 || cp = 0x202f || cp = 0x205f
  || cp = 0x3000

let utf8_codepoint s i =
  let b = Char.code s.[i] in
  if b < 0x80 then (b, 1)
  else if b < 0xe0 && i + 1 < String.length s then
    (((b land 0x1f) lsl 6) lor (Char.code s.[i + 1] land 0x3f), 2)
  else if b < 0xf0 && i + 2 < String.length s then
    ( ((b land 0x0f) lsl 12)
      lor ((Char.code s.[i + 1] land 0x3f) lsl 6)
      lor (Char.code s.[i + 2] land 0x3f),
      3 )
  else if i + 3 < String.length s then
    ( ((b land 0x07) lsl 18)
      lor ((Char.code s.[i + 1] land 0x3f) lsl 12)
      lor ((Char.code s.[i + 2] land 0x3f) lsl 6)
      lor (Char.code s.[i + 3] land 0x3f),
      4 )
  else (b, 1)

let rust_trim s =
  let len = String.length s in
  let rec start i =
    if i >= len then i
    else
      let cp, width = utf8_codepoint s i in
      if is_pattern_white_space cp then start (i + width) else i
  in
  let rec stop i =
    (* i is one past the last kept byte *)
    if i <= 0 then i
    else
      let rec lead j =
        if j > 0 && Char.code s.[j] land 0xc0 = 0x80 then lead (j - 1)
        else j
      in
      let j = lead (i - 1) in
      let cp, _ = utf8_codepoint s j in
      if is_pattern_white_space cp then stop j else i
  in
  let lo = start 0 in
  let hi = stop len in
  if hi <= lo then "" else String.sub s lo (hi - lo)

(* ToolSuggestDisabledTool::normalized *)
let disabled_tool_normalized tool =
  let id = rust_trim tool.tsdt_id in
  if id = "" then None else Some { tool with tsdt_id = id }

type tool_suggest_config = {
  tsc_discoverables : tool_suggest_discoverable list;
  tsc_disabled_tools : tool_suggest_disabled_tool list;
}

(* ToolSuggestConfig derives Default upstream. *)
let default_tool_suggest_config =
  { tsc_discoverables = []; tsc_disabled_tools = [] }

(* ---------- decode ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

let decode_history_persistence =
  Apps.decode_derive_enum "HistoryPersistence" [ "save-all"; "none" ]
    history_persistence_of_string

let decode_tool_suggest_discoverable_type =
  Apps.decode_derive_enum "ToolSuggestDiscoverableType"
    [ "connector"; "plugin" ] tool_suggest_discoverable_type_of_string

let decode_usize value =
  match value with
  | T.Integer i when i >= 0L -> Ok i
  | T.Integer i ->
      Error
        (Printf.sprintf "invalid value: integer `%Ld`, expected usize" i)
  | _ -> Apps.invalid_type value "usize"

let decode_history value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_history
        [
          ( "persistence",
            Apps.field decode_history_persistence (fun acc p ->
                { acc with h_persistence = p }) );
          ( "max_bytes",
            Apps.opt_field decode_usize (fun acc n ->
                { acc with h_max_bytes = n }) );
        ]
  | _ -> Apps.invalid_type value "struct History"

let decode_analytics_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_analytics_config
        [
          ( "enabled",
            Apps.opt_field Apps.decode_bool (fun _acc b -> { an_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct AnalyticsConfigToml"

let decode_feedback_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_feedback_config
        [
          ( "enabled",
            Apps.opt_field Apps.decode_bool (fun _acc b -> { fb_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct FeedbackConfigToml"

(* Required-field entry walk shared by the two entry structs:
   present fields decode in document order (duplicate before
   its second value), then the missing check runs in
   declaration order (type before id). *)
let decode_entry_parts _struct_name entries =
  match
    Apps.decode_struct entries (None, None)
      [
        ( "type",
          Apps.opt_field decode_tool_suggest_discoverable_type
            (fun (_kind, id) kind -> (kind, id)) );
        ("id", Apps.opt_field decode_string (fun (kind, _id) id -> (kind, id)));
      ]
  with
  | Error _ as e -> e
  | Ok (None, _) -> Error "missing field `type`"
  | Ok (Some _, None) -> Error "missing field `id`"
  | Ok (Some kind, Some id) -> Ok (kind, id)

let decode_discoverable value =
  match value with
  | T.Table entries -> (
      match decode_entry_parts "ToolSuggestDiscoverable" entries with
      | Ok (kind, id) -> Ok { tsd_kind = kind; tsd_id = id }
      | Error _ as e -> e)
  | _ -> Apps.invalid_type value "struct ToolSuggestDiscoverable"

let decode_disabled_tool value =
  match value with
  | T.Table entries -> (
      match decode_entry_parts "ToolSuggestDisabledTool" entries with
      | Ok (kind, id) -> Ok { tsdt_kind = kind; tsdt_id = id }
      | Error _ as e -> e)
  | _ -> Apps.invalid_type value "struct ToolSuggestDisabledTool"

let decode_entry_list decode_entry value =
  match value with
  | T.Array xs ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | x :: rest -> (
            match decode_entry x with
            | Ok entry -> go (entry :: acc) rest
            | Error _ as e -> e)
      in
      go [] xs
  | _ -> Apps.invalid_type value "a sequence"

let decode_tool_suggest_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_tool_suggest_config
        [
          ( "discoverables",
            Apps.field (decode_entry_list decode_discoverable)
              (fun acc xs -> { acc with tsc_discoverables = xs }) );
          ( "disabled_tools",
            Apps.field (decode_entry_list decode_disabled_tool)
              (fun acc xs -> { acc with tsc_disabled_tools = xs }) );
        ]
  | _ -> Apps.invalid_type value "struct ToolSuggestConfig"

(* ---------- encode (derived Serialize) ---------- *)

let encode_history history =
  T.Table
    ([
       ( "persistence",
         T.String (history_persistence_to_string history.h_persistence) );
     ]
    @ Apps.opt_entry "max_bytes" (fun n -> T.Integer n) history.h_max_bytes)

let encode_analytics_config config =
  T.Table
    (Apps.opt_entry "enabled" (fun b -> T.Boolean b) config.an_enabled)

let encode_feedback_config config =
  T.Table
    (Apps.opt_entry "enabled" (fun b -> T.Boolean b) config.fb_enabled)

let encode_discoverable entry =
  T.Table
    [
      ("type", T.String (tool_suggest_discoverable_type_to_string entry.tsd_kind));
      ("id", T.String entry.tsd_id);
    ]

let encode_disabled_tool entry =
  T.Table
    [
      ( "type",
        T.String (tool_suggest_discoverable_type_to_string entry.tsdt_kind) );
      ("id", T.String entry.tsdt_id);
    ]

let encode_tool_suggest_config config =
  T.Table
    [
      ( "discoverables",
        T.Array (List.map encode_discoverable config.tsc_discoverables) );
      ( "disabled_tools",
        T.Array (List.map encode_disabled_tool config.tsc_disabled_tools) );
    ]

(* ---------- Debug (derived) ---------- *)

let debug_history history =
  Printf.sprintf "History { persistence: %s, max_bytes: %s }"
    (history_persistence_debug history.h_persistence)
    (Apps.debug_opt Int64.to_string history.h_max_bytes)

let debug_analytics_config config =
  Printf.sprintf "AnalyticsConfigToml { enabled: %s }"
    (Apps.debug_opt string_of_bool config.an_enabled)

let debug_feedback_config config =
  Printf.sprintf "FeedbackConfigToml { enabled: %s }"
    (Apps.debug_opt string_of_bool config.fb_enabled)

let debug_discoverable entry =
  Printf.sprintf "ToolSuggestDiscoverable { kind: %s, id: %s }"
    (tool_suggest_discoverable_type_debug entry.tsd_kind)
    (T.rust_debug_string entry.tsd_id)

let debug_disabled_tool entry =
  Printf.sprintf "ToolSuggestDisabledTool { kind: %s, id: %s }"
    (tool_suggest_discoverable_type_debug entry.tsdt_kind)
    (T.rust_debug_string entry.tsdt_id)

let debug_tool_suggest_config config =
  Printf.sprintf
    "ToolSuggestConfig { discoverables: [%s], disabled_tools: [%s] }"
    (String.concat ", " (List.map debug_discoverable config.tsc_discoverables))
    (String.concat ", "
       (List.map debug_disabled_tool config.tsc_disabled_tools))
