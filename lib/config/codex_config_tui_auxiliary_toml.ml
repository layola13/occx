(* Typed windows / analytics / feedback / TUI-auxiliary
   config-TOML structs (config/src/types.rs WindowsToml /
   AnalyticsConfigToml / FeedbackConfigToml / Notifications /
   TuiNotificationSettings / ModelAvailabilityNuxConfig /
   QuickDial / StatusLineProviderId / StatusLineSelection /
   BuiltinStatusLine, round 82).

   These structs were only reached through the generic
   field-check table in Codex_config_toml_types, which
   dropped arms: the status_line_provider check accepted any
   string (only "default" decodes upstream), reported a bad
   provider table as "struct StatusLineProviderSelection"
   instead of the untagged-enum wording, rejected datetime
   server / tool spellings, and worded other shapes as
   "enum StatusLineSelection"; a non-table
   model_availability_nux was "a map" instead of
   "struct ModelAvailabilityNuxConfig"; and duplicated
   analytics / feedback / windows / tui fields at the
   ConfigToml root were checked twice and extracted
   first-wins instead of duplicate-field.  Those sites are
   fixed in Codex_config_toml_types; this module carries the
   typed serde surface that had no exact struct-level
   bodies, reusing the round-73 WindowsSandboxModeToml and
   round-75 NotificationMethod / NotificationCondition
   bodies.

   Serde shape:
   - WindowsToml / AnalyticsConfigToml / FeedbackConfigToml
     / TuiNotificationSettings / ModelAvailabilityNuxConfig
     / QuickDial carry only #[schemars(deny_unknown_fields)]:
     unknown keys are ignored by serde even repeated or
     ill-typed, and their values never decode.  Known fields
     decode in document order; a duplicate known field
     errors before its second value decodes, and an
     ill-typed first sighting errors first.
     StatusLineProviderId alone carries a real
     #[serde(deny_unknown_fields)]: an unknown key is
     "unknown field `x`, expected `server` or `tool`" in
     document order among the present-field errors.
   - WindowsToml.sandbox is Option<WindowsSandboxModeToml>
     and allow_mxc Option<bool> (no serde defaults; the
     derived Default is both None).  Analytics / Feedback
     enabled is Option<bool> likewise.
   - Notifications is #[serde(untagged)] Enabled(bool) /
     Custom(Vec<String>): a boolean decodes Enabled, a
     string list (datetime elements as their spellings)
     decodes Custom, and every other shape -- a bare
     string, a mixed list, a table -- is swallowed into
     "data did not match any variant of untagged enum
     Notifications".  Its manual Default is Enabled(true).
   - TuiNotificationSettings renames its fields
     notifications / notification_method /
     notification_condition, each #[serde(default)], so an
     empty table materializes Enabled(true) / Auto /
     Unfocused and all three always encode; upstream it is
     flattened into Tui, so wiring errors report the tui
     path and direct Tui fields check before the buffered
     notification keys.
   - ModelAvailabilityNuxConfig.shown_count is
     #[serde(default, flatten)] HashMap<String, u32>: every
     entry sighting decodes, a duplicated slug's last
     sighting wins, canonical sorted here (HashMap order is
     not observable upstream), u32 range wording, a
     non-table is "struct ModelAvailabilityNuxConfig".
   - QuickDial.input is a required String (a datetime as
     its spelling; present-field errors beat the missing
     check, which names input) and label Option<String>;
     no Default is derived.  quick_dials (renamed presets
     in Tui) is BTreeMap<String, QuickDial>: entries decode
     every sighting, last wins, sorted.  QuickDial::validate
     is the consumer rule: trimmed-empty input, a leading
     '!' after trim_start, and over 8,000 UTF-8 bytes, in
     that order, with Rust char::is_whitespace trimming.
     The single-digit slot rule stays with the consumer.
   - BuiltinStatusLine is a lowercase derive enum with the
     single variant Default ("default"; no derived Default
     despite the variant name).  StatusLineSelection is
     #[serde(untagged)] Builtin(BuiltinStatusLine) /
     Mcp(StatusLineProviderId), boxed in Tui: "default"
     (or its datetime spelling) decodes Builtin, a strict
     {server, tool} table decodes Mcp, and every failure --
     a bogus string, an unknown / missing / duplicated /
     ill-typed provider field, any other shape -- is
     swallowed into "data did not match any variant of
     untagged enum StatusLineSelection".
   - Serialize: Option fields skip when None, present
     fields encode in declaration order, materialized
     notification settings always encode, untagged values
     encode as their payload, unknown keys drop, encode
     does not re-validate.  Debug is derived.

   Reuse note: ococ has no windows / analytics / feedback /
   TUI-auxiliary config-TOML struct surface (registration
   only, no linking). *)

module Apps = Codex_config_apps_config_toml
module Mode = Codex_config_mode_enums_toml
module T = Codex_toml
module TuiEnums = Codex_config_tui_tools_enums_toml

let ( let* ) = Result.bind

(* ---------- scalar decoders ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

let decode_u32 value =
  match value with
  | T.Integer i ->
      if i >= 0L && i <= 4294967295L then Ok i
      else
        Error
          (Printf.sprintf "invalid value: integer `%Ld`, expected u32" i)
  | _ -> Apps.invalid_type value "u32"

let decode_string_list value =
  match value with
  | T.Array items ->
      let rec go acc = function
        | [] -> Ok (List.rev acc)
        | item :: rest -> (
            match decode_string item with
            | Ok s -> go (s :: acc) rest
            | Error _ as e -> e)
      in
      go [] items
  | _ -> Apps.invalid_type value "a sequence"

(* ---------- WindowsToml / Analytics / Feedback ---------- *)

type windows_toml = {
  wt_sandbox : Mode.windows_sandbox_mode_toml option;
  wt_allow_mxc : bool option;
}

let default_windows_toml = { wt_sandbox = None; wt_allow_mxc = None }

let decode_windows_toml value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_windows_toml
        [
          ( "sandbox",
            Apps.opt_field Mode.decode_windows_sandbox_mode_toml
              (fun acc mode -> { acc with wt_sandbox = mode }) );
          ( "allow_mxc",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with wt_allow_mxc = b }) );
        ]
  | _ -> Apps.invalid_type value "struct WindowsToml"

type analytics_config_toml = { an_enabled : bool option }

let default_analytics_config_toml = { an_enabled = None }

let decode_analytics_config_toml value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_analytics_config_toml
        [
          ( "enabled",
            Apps.opt_field Apps.decode_bool (fun _acc b ->
                { an_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct AnalyticsConfigToml"

type feedback_config_toml = { fb_enabled : bool option }

let default_feedback_config_toml = { fb_enabled = None }

let decode_feedback_config_toml value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_feedback_config_toml
        [
          ( "enabled",
            Apps.opt_field Apps.decode_bool (fun _acc b ->
                { fb_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct FeedbackConfigToml"

(* ---------- Notifications / TuiNotificationSettings ---------- *)

type notifications = Enabled of bool | Custom of string list

let default_notifications = Enabled true

let untagged_notifications =
  Error "data did not match any variant of untagged enum Notifications"

let decode_notifications value =
  match value with
  | T.Boolean b -> Ok (Enabled b)
  | T.Array _ -> (
      match decode_string_list value with
      | Ok xs -> Ok (Custom xs)
      | Error _ -> untagged_notifications)
  | _ -> untagged_notifications

type tui_notification_settings = {
  tns_notifications : notifications;
  tns_method : TuiEnums.notification_method;
  tns_condition : TuiEnums.notification_condition;
}

let default_tui_notification_settings =
  {
    tns_notifications = default_notifications;
    tns_method = TuiEnums.default_notification_method;
    tns_condition = TuiEnums.default_notification_condition;
  }

let decode_tui_notification_settings value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_tui_notification_settings
        [
          ( "notifications",
            Apps.field decode_notifications (fun acc notifications ->
                { acc with tns_notifications = notifications }) );
          ( "notification_method",
            Apps.field TuiEnums.decode_notification_method
              (fun acc method_ -> { acc with tns_method = method_ }) );
          ( "notification_condition",
            Apps.field TuiEnums.decode_notification_condition
              (fun acc condition -> { acc with tns_condition = condition })
          );
        ]
  | _ -> Apps.invalid_type value "struct TuiNotificationSettings"

(* ---------- ModelAvailabilityNuxConfig ---------- *)

type model_availability_nux_config = {
  man_shown_count : (string * int64) list;
}

let default_model_availability_nux_config = { man_shown_count = [] }

let decode_model_availability_nux_config value =
  match value with
  | T.Table entries ->
      let* shown_count = Apps.decode_map entries decode_u32 in
      Ok { man_shown_count = shown_count }
  | _ -> Apps.invalid_type value "struct ModelAvailabilityNuxConfig"

(* ---------- QuickDial ---------- *)

type quick_dial = { qd_input : string; qd_label : string option }

let decode_quick_dial value =
  match value with
  | T.Table entries ->
      let* input, label =
        Apps.decode_struct entries (None, None)
          [
            ( "input",
              Apps.opt_field decode_string (fun (_, label) input ->
                  (input, label)) );
            ( "label",
              Apps.opt_field decode_string (fun (input, _) label ->
                  (input, label)) );
          ]
      in
      (match input with
      | Some qd_input -> Ok { qd_input; qd_label = label }
      | None -> Error "missing field `input`")
  | _ -> Apps.invalid_type value "struct QuickDial"

(* Tui.quick_dials, renamed "presets": BTreeMap<String,
   QuickDial>, every sighting decodes, last wins, sorted. *)
let decode_quick_dials value =
  match value with
  | T.Table entries -> Apps.decode_map entries decode_quick_dial
  | _ -> Apps.invalid_type value "a map"

(* Rust char::is_whitespace codepoints, as UTF-8 prefixes. *)
let whitespace_prefixes =
  [
    "\t"; "\n"; "\x0b"; "\x0c"; "\r"; " ";
    "\xc2\x85"; (* U+0085 NEL *)
    "\xc2\xa0"; (* U+00A0 NBSP *)
    "\xe1\x9a\x80"; (* U+1680 *)
    "\xe2\x80\x80"; "\xe2\x80\x81"; "\xe2\x80\x82"; "\xe2\x80\x83";
    "\xe2\x80\x84"; "\xe2\x80\x85"; "\xe2\x80\x86"; "\xe2\x80\x87";
    "\xe2\x80\x88"; "\xe2\x80\x89"; "\xe2\x80\x8a"; (* U+2000..U+200A *)
    "\xe2\x80\xa8"; (* U+2028 *)
    "\xe2\x80\xa9"; (* U+2029 *)
    "\xe2\x80\xaf"; (* U+202F *)
    "\xe2\x81\x9f"; (* U+205F *)
    "\xe3\x80\x80"; (* U+3000 *)
  ]

let trim_start_whitespace s =
  let rec go s =
    match
      List.find_opt
        (fun prefix ->
          String.length s >= String.length prefix
          && String.sub s 0 (String.length prefix) = prefix)
        whitespace_prefixes
    with
    | Some prefix ->
        go
          (String.sub s (String.length prefix)
             (String.length s - String.length prefix))
    | None -> s
  in
  go s

let trim_whitespace s =
  (* trim().is_empty() and the '!' probe only need the
     leading edge: an all-whitespace string trims to empty
     from the start alone. *)
  trim_start_whitespace s

(* QuickDial::validate (types.rs), checks in upstream
   order; the 8,000 limit counts UTF-8 bytes of the raw
   input. *)
let validate_quick_dial dial =
  let trimmed = trim_whitespace dial.qd_input in
  if trimmed = "" then Error "Preset input cannot be empty."
  else if trimmed.[0] = '!' then
    Error "Presets support prompts and slash commands, not shell commands."
  else if String.length dial.qd_input > 8000 then
    Error "Preset input cannot exceed 8,000 UTF-8 bytes."
  else Ok ()

(* ---------- StatusLineProviderId / Selection ---------- *)

type status_line_provider_id = { slp_server : string; slp_tool : string }

let decode_status_line_provider_id value =
  match value with
  | T.Table entries ->
      (* real #[serde(deny_unknown_fields)]: unknown,
         duplicate and present-field errors interleave in
         document order; missing fields name the first
         absent field in declaration order *)
      let rec go seen server tool = function
        | [] -> (
            match (server, tool) with
            | Some slp_server, Some slp_tool ->
                Ok { slp_server; slp_tool }
            | None, _ -> Error "missing field `server`"
            | _, None -> Error "missing field `tool`")
        | (key, v) :: rest -> (
            match key with
            | "server" | "tool" ->
                if List.mem key seen then Apps.duplicate_field key
                else (
                  match decode_string v with
                  | Ok s ->
                      if key = "server" then
                        go (key :: seen) (Some s) tool rest
                      else go (key :: seen) server (Some s) rest
                  | Error _ as e -> e)
            | _ ->
                Error
                  (Printf.sprintf
                     "unknown field `%s`, expected `server` or `tool`"
                     key))
      in
      go [] None None entries
  | _ -> Apps.invalid_type value "struct StatusLineProviderId"

type builtin_status_line = Builtin_default

let builtin_status_line_to_string = function Builtin_default -> "default"

let builtin_status_line_of_string = function
  | "default" -> Some Builtin_default
  | _ -> None

let builtin_status_line_debug = function Builtin_default -> "Default"

let decode_builtin_status_line =
  Apps.decode_derive_enum "BuiltinStatusLine" [ "default" ]
    builtin_status_line_of_string

let encode_builtin_status_line v =
  T.String (builtin_status_line_to_string v)

type status_line_selection =
  | Builtin of builtin_status_line
  | Mcp of status_line_provider_id

let untagged_status_line_selection =
  Error
    "data did not match any variant of untagged enum StatusLineSelection"

let decode_status_line_selection value =
  match decode_builtin_status_line value with
  | Ok builtin -> Ok (Builtin builtin)
  | Error _ -> (
      match decode_status_line_provider_id value with
      | Ok provider -> Ok (Mcp provider)
      | Error _ -> untagged_status_line_selection)

(* ---------- encode (derived Serialize) ---------- *)

let encode_string s = T.String s
let encode_bool b = T.Boolean b
let encode_int n = T.Integer n

let encode_windows_toml config =
  T.Table
    (Apps.opt_entry "sandbox" Mode.encode_windows_sandbox_mode_toml
       config.wt_sandbox
    @ Apps.opt_entry "allow_mxc" encode_bool config.wt_allow_mxc)

let encode_analytics_config_toml config =
  T.Table (Apps.opt_entry "enabled" encode_bool config.an_enabled)

let encode_feedback_config_toml config =
  T.Table (Apps.opt_entry "enabled" encode_bool config.fb_enabled)

let encode_notifications = function
  | Enabled b -> T.Boolean b
  | Custom xs -> T.Array (List.map encode_string xs)

let encode_tui_notification_settings settings =
  T.Table
    [
      ("notifications", encode_notifications settings.tns_notifications);
      ( "notification_method",
        TuiEnums.encode_notification_method settings.tns_method );
      ( "notification_condition",
        TuiEnums.encode_notification_condition settings.tns_condition );
    ]

let encode_model_availability_nux_config config =
  T.Table
    (List.map
       (fun (slug, count) -> (slug, encode_int count))
       (Apps.sorted config.man_shown_count))

let encode_quick_dial dial =
  T.Table
    ([ ("input", encode_string dial.qd_input) ]
    @ Apps.opt_entry "label" encode_string dial.qd_label)

let encode_quick_dials dials =
  T.Table
    (List.map
       (fun (slot, dial) -> (slot, encode_quick_dial dial))
       (Apps.sorted dials))

let encode_status_line_provider_id provider =
  T.Table
    [
      ("server", encode_string provider.slp_server);
      ("tool", encode_string provider.slp_tool);
    ]

let encode_status_line_selection = function
  | Builtin builtin -> encode_builtin_status_line builtin
  | Mcp provider -> encode_status_line_provider_id provider

(* ---------- Debug (derived) ---------- *)

let debug_opt = Apps.debug_opt
let debug_bool b = string_of_bool b
let debug_int n = Int64.to_string n

let windows_toml_debug config =
  Printf.sprintf "WindowsToml { sandbox: %s, allow_mxc: %s }"
    (debug_opt Mode.windows_sandbox_mode_toml_debug config.wt_sandbox)
    (debug_opt debug_bool config.wt_allow_mxc)

let analytics_config_toml_debug config =
  Printf.sprintf "AnalyticsConfigToml { enabled: %s }"
    (debug_opt debug_bool config.an_enabled)

let feedback_config_toml_debug config =
  Printf.sprintf "FeedbackConfigToml { enabled: %s }"
    (debug_opt debug_bool config.fb_enabled)

let notifications_debug = function
  | Enabled b -> Printf.sprintf "Enabled(%s)" (debug_bool b)
  | Custom xs ->
      Printf.sprintf "Custom([%s])"
        (String.concat ", " (List.map T.rust_debug_string xs))

let tui_notification_settings_debug settings =
  Printf.sprintf
    "TuiNotificationSettings { notifications: %s, method: %s, \
     condition: %s }"
    (notifications_debug settings.tns_notifications)
    (TuiEnums.notification_method_debug settings.tns_method)
    (TuiEnums.notification_condition_debug settings.tns_condition)

let model_availability_nux_config_debug config =
  Printf.sprintf "ModelAvailabilityNuxConfig { shown_count: %s }"
    (Apps.debug_map debug_int config.man_shown_count)

let quick_dial_debug dial =
  Printf.sprintf "QuickDial { input: %s, label: %s }"
    (T.rust_debug_string dial.qd_input)
    (debug_opt T.rust_debug_string dial.qd_label)

let status_line_provider_id_debug provider =
  Printf.sprintf "StatusLineProviderId { server: %s, tool: %s }"
    (T.rust_debug_string provider.slp_server)
    (T.rust_debug_string provider.slp_tool)

let status_line_selection_debug = function
  | Builtin builtin ->
      Printf.sprintf "Builtin(%s)" (builtin_status_line_debug builtin)
  | Mcp provider ->
      Printf.sprintf "Mcp(%s)" (status_line_provider_id_debug provider)
