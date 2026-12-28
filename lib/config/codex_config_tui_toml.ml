(* Typed Tui config-TOML struct (config/src/types.rs Tui /
   TuiPetAnchor / RightClickPaste / CopyOnSelect,
   protocol/src/config_types.rs AltScreenMode,
   config/src/tui_keymap.rs TuiKeymap + context structs,
   config/src/profile_toml.rs ProfileTui, round 83).

   The Tui struct was only reached through the generic
   field-check table in Codex_config_toml_types, which
   dropped arms: duplicated known keymap contexts and
   duplicated known actions inside a context were checked
   twice and passed silently instead of duplicate-field
   (fixed there); the struct itself had no typed
   decode/encode/Debug body, and neither did its four
   enums or ProfileTui.  This module carries that surface,
   reusing the round-59 TuiEffects / TuiRendering /
   mouse-scroll bodies, the round-73 mode enums, the
   round-82 notification-settings / quick-dial / nux /
   status-line-selection bodies and the keybinding
   normalization in Codex_config_tui.

   Serde shape:
   - Tui / ProfileTui / TuiKeymap / the twelve keymap
     context structs carry only
     #[schemars(deny_unknown_fields)]: unknown keys are
     ignored by serde even repeated or ill-typed, and
     their values never decode.  Known fields decode in
     document order; a duplicate known field errors before
     its second value decodes, and an ill-typed first
     sighting errors first.
   - Tui.notification_settings is #[serde(default,
     flatten)] TuiNotificationSettings: the three renamed
     notification keys are buffered and decode after every
     direct field, in document order among themselves, so
     a direct-field error beats a buffered notification
     error however the document interleaves them (the
     round-82 wiring pin); a duplicated notification key
     is duplicate-field in that second pass.
   - Serde defaults differ from the derived Default:
     animations / show_tooltips / show_server_version_notice
     / auto_recap / question_esc_back / fullscreen_transcript
     / collapse_turn_details / status_line_use_colors carry
     #[serde(default = "default_true")], so an empty table
     decodes them true while Tui::default() has them false.
     effects / rendering materialize their all-true
     defaults, copy_on_select / right_click_paste /
     alternate_screen their Auto defaults, pet_anchor
     Composer, agents_overview_grouping Project, the maps
     empty, keymap all-empty contexts, presets empty and
     model_availability_nux empty.  Option fields
     (screen_reader_detection_done, disable_paste_burst,
     max_conversation_width, sidebar_width_percent,
     mouse_scroll_speed, status_line, status_line_provider,
     terminal_title, theme, pet, session_picker_view,
     resume_cwd, terminal_resize_reflow_max_rows) decode
     None when absent; sidebar_width_percent's schemars
     1..=99 range is schema-only, so 0 and 100 decode.
   - max_conversation_width is Option<u16> behind
     deserialize_max_conversation_width: the u16 range
     wording first, then "tui.max_conversation_width must
     be at least 20 columns" below 20.  mouse_scroll_speed
     is Option<f64> behind tui_mouse_scroll::deserialize:
     an integer widens, then the finite-positive custom
     wording.  default_hosts / default_cloud_environments
     are BTreeMap<String, BTreeMap<String, String>>: every
     sighting decodes, last wins, sorted, datetime leaf
     spellings decode as strings.  status_line /
     terminal_title are Vec<String> with datetime elements
     as their spellings.
   - TuiPetAnchor is kebab-case (composer / screen-bottom,
     Default Composer); RightClickPaste and CopyOnSelect
     are lowercase with Auto defaults; AltScreenMode is
     lowercase (auto / always / never, Default Auto) and
     its strum Display is the same spelling.  All four are
     derive enums: unknown-variant wording, a non-string
     is "expected enum <Name>", a datetime deserializes as
     its string spelling.
   - TuiKeymap contexts decode in document order among
     the known twelve; an unknown context (even repeated,
     even ill-typed) is ignored, a known context with a
     non-table value is "struct Tui<Context>Keymap", a
     duplicated known context or known action is
     duplicate-field before the second value.  Action
     bindings normalize at decode (KeybindingsSpec One /
     Many, empty list unbinds); unknown actions are
     ignored.  The single-digit preset slot rule and
     runtime keymap resolution stay with the consumer.
   - ProfileTui is the profile-scoped Tui: only
     session_picker_view, Option, #[serde(default)].
   - Serialize: declaration order, the flattened
     notification keys in the notification_settings slot,
     Option fields skip when None, materialized structs /
     maps / enums / booleans always encode (keymap emits
     all twelve contexts, each with its present actions in
     declaration order; quick_dials encodes under the
     renamed "presets" key), unknown keys drop, encode
     does not re-validate.  Debug is derived (the keymap
     Debug lists every action of every context).

   Reuse note: ococ has no Tui config-TOML struct surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module Aux = Codex_config_tui_auxiliary_toml
module Mode = Codex_config_mode_enums_toml
module T = Codex_toml
module TuiMod = Codex_config_tui

let ( let* ) = Result.bind

(* ---------- scalar decoders ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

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

let decode_int_range expected lo hi value =
  match value with
  | T.Integer i ->
      if i >= lo && i <= hi then Ok i
      else
        Error
          (Printf.sprintf "invalid value: integer `%Ld`, expected %s" i
             expected)
  | _ -> Apps.invalid_type value expected

let decode_u8 = decode_int_range "u8" 0L 255L
let decode_usize = decode_int_range "usize" 0L Int64.max_int

(* deserialize_max_conversation_width (types.rs): the
   Option<u16> decode first, then the at-least-20 custom
   wording. *)
let decode_max_conversation_width value =
  match decode_int_range "u16" 0L 65535L value with
  | Ok width ->
      if width < 20L then
        Error "tui.max_conversation_width must be at least 20 columns"
      else Ok width
  | Error _ as e -> e

(* BTreeMap<String, BTreeMap<String, String>>: every
   sighting decodes, last wins, canonical sorted. *)
let decode_nested_string_map value =
  match value with
  | T.Table entries ->
      Apps.decode_map entries (fun inner ->
          match inner with
          | T.Table inner_entries ->
              Apps.decode_map inner_entries decode_string
          | _ -> Apps.invalid_type inner "a map")
  | _ -> Apps.invalid_type value "a map"

(* ---------- the four enums ---------- *)

type tui_pet_anchor = Pet_composer | Pet_screen_bottom
type right_click_paste = Paste_auto | Paste_on | Paste_off
type copy_on_select = Copy_auto | Copy_always | Copy_never
type alt_screen_mode = Alt_auto | Alt_always | Alt_never

let default_tui_pet_anchor = Pet_composer
let default_right_click_paste = Paste_auto
let default_copy_on_select = Copy_auto
let default_alt_screen_mode = Alt_auto

let tui_pet_anchor_to_string = function
  | Pet_composer -> "composer"
  | Pet_screen_bottom -> "screen-bottom"

let tui_pet_anchor_of_string = function
  | "composer" -> Some Pet_composer
  | "screen-bottom" -> Some Pet_screen_bottom
  | _ -> None

let tui_pet_anchor_debug = function
  | Pet_composer -> "Composer"
  | Pet_screen_bottom -> "ScreenBottom"

let decode_tui_pet_anchor =
  Apps.decode_derive_enum "TuiPetAnchor" [ "composer"; "screen-bottom" ]
    tui_pet_anchor_of_string

let encode_tui_pet_anchor v = T.String (tui_pet_anchor_to_string v)

let right_click_paste_to_string = function
  | Paste_auto -> "auto"
  | Paste_on -> "on"
  | Paste_off -> "off"

let right_click_paste_of_string = function
  | "auto" -> Some Paste_auto
  | "on" -> Some Paste_on
  | "off" -> Some Paste_off
  | _ -> None

let right_click_paste_debug = function
  | Paste_auto -> "Auto"
  | Paste_on -> "On"
  | Paste_off -> "Off"

let decode_right_click_paste =
  Apps.decode_derive_enum "RightClickPaste" [ "auto"; "on"; "off" ]
    right_click_paste_of_string

let encode_right_click_paste v = T.String (right_click_paste_to_string v)

let copy_on_select_to_string = function
  | Copy_auto -> "auto"
  | Copy_always -> "always"
  | Copy_never -> "never"

let copy_on_select_of_string = function
  | "auto" -> Some Copy_auto
  | "always" -> Some Copy_always
  | "never" -> Some Copy_never
  | _ -> None

let copy_on_select_debug = function
  | Copy_auto -> "Auto"
  | Copy_always -> "Always"
  | Copy_never -> "Never"

let decode_copy_on_select =
  Apps.decode_derive_enum "CopyOnSelect" [ "auto"; "always"; "never" ]
    copy_on_select_of_string

let encode_copy_on_select v = T.String (copy_on_select_to_string v)

let alt_screen_mode_to_string = function
  | Alt_auto -> "auto"
  | Alt_always -> "always"
  | Alt_never -> "never"

(* AltScreenMode Display (strum serialize_all lowercase). *)
let alt_screen_mode_display = alt_screen_mode_to_string

let alt_screen_mode_of_string = function
  | "auto" -> Some Alt_auto
  | "always" -> Some Alt_always
  | "never" -> Some Alt_never
  | _ -> None

let alt_screen_mode_debug = function
  | Alt_auto -> "Auto"
  | Alt_always -> "Always"
  | Alt_never -> "Never"

let decode_alt_screen_mode =
  Apps.decode_derive_enum "AltScreenMode" [ "auto"; "always"; "never" ]
    alt_screen_mode_of_string

let encode_alt_screen_mode v = T.String (alt_screen_mode_to_string v)

(* ---------- TuiKeymap ---------- *)

type tui_keymap = (string * (string * TuiMod.keybindings_spec) list) list

let default_tui_keymap : tui_keymap =
  List.map (fun (context, _) -> (context, [])) TuiMod.keymap_contexts

let order_actions context actions =
  let declared = TuiMod.keymap_actions context in
  List.filter_map
    (fun action ->
      match List.assoc_opt action actions with
      | Some spec -> Some (action, spec)
      | None -> None)
    declared

let decode_keymap_context context struct_name value =
  match value with
  | T.Table entries ->
      let known = TuiMod.keymap_actions context in
      let rec go seen acc = function
        | [] -> Ok (order_actions context (List.rev acc))
        | (action, binding) :: rest ->
            if not (List.mem action known) then go seen acc rest
            else if List.mem action seen then Apps.duplicate_field action
            else (
              match TuiMod.decode_keybindings binding with
              | Ok spec -> go (action :: seen) ((action, spec) :: acc) rest
              | Error _ as e -> e)
      in
      go [] [] entries
  | _ -> Apps.invalid_type value ("struct " ^ struct_name)

let decode_tui_keymap value =
  match value with
  | T.Table entries ->
      let rec go seen acc = function
        | [] ->
            Ok
              (List.map
                 (fun (context, _) ->
                   ( context,
                     Option.value (List.assoc_opt context acc)
                       ~default:[] ))
                 TuiMod.keymap_contexts)
        | (context, context_value) :: rest -> (
            match List.assoc_opt context TuiMod.keymap_contexts with
            | None -> go seen acc rest
            | Some struct_name ->
                if List.mem context seen then
                  Apps.duplicate_field context
                else (
                  match
                    decode_keymap_context context struct_name
                      context_value
                  with
                  | Ok actions ->
                      go (context :: seen) ((context, actions) :: acc)
                        rest
                  | Error _ as e -> e))
      in
      go [] [] entries
  | _ -> Apps.invalid_type value "struct TuiKeymap"

let encode_keybindings_spec = function
  | TuiMod.One spec -> T.String spec
  | TuiMod.Many specs -> T.Array (List.map (fun s -> T.String s) specs)

let encode_tui_keymap keymap =
  T.Table
    (List.map
       (fun (context, _) ->
         let actions =
           Option.value (List.assoc_opt context keymap) ~default:[]
         in
         ( context,
           T.Table
             (List.map
                (fun (action, spec) ->
                  (action, encode_keybindings_spec spec))
                (order_actions context actions)) ))
       TuiMod.keymap_contexts)

let keybindings_spec_debug = function
  | TuiMod.One spec ->
      Printf.sprintf "One(KeybindingSpec(%s))" (T.rust_debug_string spec)
  | TuiMod.Many specs ->
      Printf.sprintf "Many([%s])"
        (String.concat ", "
           (List.map
              (fun spec ->
                Printf.sprintf "KeybindingSpec(%s)"
                  (T.rust_debug_string spec))
              specs))

let tui_keymap_debug keymap =
  let context_debug (context, struct_name) =
    let actions =
      Option.value (List.assoc_opt context keymap) ~default:[]
    in
    Printf.sprintf "%s: %s { %s }" context struct_name
      (String.concat ", "
         (List.map
            (fun action ->
              Printf.sprintf "%s: %s" action
                (match List.assoc_opt action actions with
                | None -> "None"
                | Some spec ->
                    Printf.sprintf "Some(%s)"
                      (keybindings_spec_debug spec)))
            (TuiMod.keymap_actions context)))
  in
  Printf.sprintf "TuiKeymap { %s }"
    (String.concat ", " (List.map context_debug TuiMod.keymap_contexts))

(* ---------- Tui ---------- *)

type tui = {
  tu_default_hosts : (string * (string * string) list) list;
  tu_default_cloud_environments : (string * (string * string) list) list;
  tu_notification_settings : Aux.tui_notification_settings;
  tu_animations : bool;
  tu_screen_reader_detection_done : bool option;
  tu_effects : TuiMod.tui_effects;
  tu_rendering : TuiMod.tui_rendering;
  tu_show_tooltips : bool;
  tu_show_server_version_notice : bool;
  tu_auto_recap : bool;
  tu_recap_2026_seen : bool;
  tu_disable_paste_burst : bool option;
  tu_vim_mode_default : bool;
  tu_question_esc_back : bool;
  tu_raw_output_mode : bool;
  tu_fullscreen_transcript : bool;
  tu_collapse_turn_details : bool;
  tu_max_conversation_width : int64 option;
  tu_sidebar_width_percent : int64 option;
  tu_mouse_scroll_speed : float option;
  tu_copy_on_select : copy_on_select;
  tu_copy_on_select_clear_selection : bool;
  tu_right_click_paste : right_click_paste;
  tu_alternate_screen : alt_screen_mode;
  tu_status_line : string list option;
  tu_status_line_provider : Aux.status_line_selection option;
  tu_status_line_use_colors : bool;
  tu_terminal_title : string list option;
  tu_theme : string option;
  tu_pet : string option;
  tu_pet_anchor : tui_pet_anchor;
  tu_session_picker_view : Mode.session_picker_view_mode option;
  tu_agents_overview_grouping : Mode.agents_overview_grouping;
  tu_close_command_center_on_chat_switch : bool;
  tu_resume_cwd : Mode.resume_cwd_mode option;
  tu_keymap : tui_keymap;
  tu_quick_dials : (string * Aux.quick_dial) list;
  tu_model_availability_nux : Aux.model_availability_nux_config;
  tu_terminal_resize_reflow_max_rows : int64 option;
}

(* The derived Default: the default_true serde fields are
   false here, which is exactly how it differs from an
   empty table's decode. *)
let default_tui =
  {
    tu_default_hosts = [];
    tu_default_cloud_environments = [];
    tu_notification_settings = Aux.default_tui_notification_settings;
    tu_animations = false;
    tu_screen_reader_detection_done = None;
    tu_effects = TuiMod.default_tui_effects;
    tu_rendering = TuiMod.default_tui_rendering;
    tu_show_tooltips = false;
    tu_show_server_version_notice = false;
    tu_auto_recap = false;
    tu_recap_2026_seen = false;
    tu_disable_paste_burst = None;
    tu_vim_mode_default = false;
    tu_question_esc_back = false;
    tu_raw_output_mode = false;
    tu_fullscreen_transcript = false;
    tu_collapse_turn_details = false;
    tu_max_conversation_width = None;
    tu_sidebar_width_percent = None;
    tu_mouse_scroll_speed = None;
    tu_copy_on_select = default_copy_on_select;
    tu_copy_on_select_clear_selection = false;
    tu_right_click_paste = default_right_click_paste;
    tu_alternate_screen = default_alt_screen_mode;
    tu_status_line = None;
    tu_status_line_provider = None;
    tu_status_line_use_colors = false;
    tu_terminal_title = None;
    tu_theme = None;
    tu_pet = None;
    tu_pet_anchor = default_tui_pet_anchor;
    tu_session_picker_view = None;
    tu_agents_overview_grouping = Mode.default_agents_overview_grouping;
    tu_close_command_center_on_chat_switch = false;
    tu_resume_cwd = None;
    tu_keymap = default_tui_keymap;
    tu_quick_dials = [];
    tu_model_availability_nux = Aux.default_model_availability_nux_config;
    tu_terminal_resize_reflow_max_rows = None;
  }

(* An empty table's decode: the default_true fields flip. *)
let serde_default_tui =
  {
    default_tui with
    tu_animations = true;
    tu_show_tooltips = true;
    tu_show_server_version_notice = true;
    tu_auto_recap = true;
    tu_question_esc_back = true;
    tu_fullscreen_transcript = true;
    tu_collapse_turn_details = true;
    tu_status_line_use_colors = true;
  }

let notification_keys =
  [ "notifications"; "notification_method"; "notification_condition" ]

let decode_tui value =
  match value with
  | T.Table entries ->
      let direct, buffered =
        List.partition
          (fun (key, _) -> not (List.mem key notification_keys))
          entries
      in
      let bool_field apply =
        Apps.field Apps.decode_bool apply
      in
      let opt_bool_field apply = Apps.opt_field Apps.decode_bool apply in
      let* decoded =
        Apps.decode_struct direct serde_default_tui
          [
            ( "default_hosts",
              Apps.field decode_nested_string_map (fun acc hosts ->
                  { acc with tu_default_hosts = hosts }) );
            ( "default_cloud_environments",
              Apps.field decode_nested_string_map (fun acc envs ->
                  { acc with tu_default_cloud_environments = envs }) );
            ( "animations",
              bool_field (fun acc b -> { acc with tu_animations = b }) );
            ( "screen_reader_detection_done",
              opt_bool_field (fun acc b ->
                  { acc with tu_screen_reader_detection_done = b }) );
            ( "effects",
              Apps.field TuiMod.decode_tui_effects_toml
                (fun acc effects -> { acc with tu_effects = effects }) );
            ( "rendering",
              Apps.field TuiMod.decode_tui_rendering_toml
                (fun acc rendering ->
                  { acc with tu_rendering = rendering }) );
            ( "show_tooltips",
              bool_field (fun acc b -> { acc with tu_show_tooltips = b })
            );
            ( "show_server_version_notice",
              bool_field (fun acc b ->
                  { acc with tu_show_server_version_notice = b }) );
            ( "auto_recap",
              bool_field (fun acc b -> { acc with tu_auto_recap = b }) );
            ( "recap_2026_seen",
              bool_field (fun acc b ->
                  { acc with tu_recap_2026_seen = b }) );
            ( "disable_paste_burst",
              opt_bool_field (fun acc b ->
                  { acc with tu_disable_paste_burst = b }) );
            ( "vim_mode_default",
              bool_field (fun acc b ->
                  { acc with tu_vim_mode_default = b }) );
            ( "question_esc_back",
              bool_field (fun acc b ->
                  { acc with tu_question_esc_back = b }) );
            ( "raw_output_mode",
              bool_field (fun acc b ->
                  { acc with tu_raw_output_mode = b }) );
            ( "fullscreen_transcript",
              bool_field (fun acc b ->
                  { acc with tu_fullscreen_transcript = b }) );
            ( "collapse_turn_details",
              bool_field (fun acc b ->
                  { acc with tu_collapse_turn_details = b }) );
            ( "max_conversation_width",
              Apps.opt_field decode_max_conversation_width
                (fun acc width ->
                  { acc with tu_max_conversation_width = width }) );
            ( "sidebar_width_percent",
              Apps.opt_field decode_u8 (fun acc percent ->
                  { acc with tu_sidebar_width_percent = percent }) );
            ( "mouse_scroll_speed",
              Apps.field TuiMod.decode_mouse_scroll_speed_toml
                (fun acc speed -> { acc with tu_mouse_scroll_speed = speed })
            );
            ( "copy_on_select",
              Apps.field decode_copy_on_select (fun acc mode ->
                  { acc with tu_copy_on_select = mode }) );
            ( "copy_on_select_clear_selection",
              bool_field (fun acc b ->
                  { acc with tu_copy_on_select_clear_selection = b }) );
            ( "right_click_paste",
              Apps.field decode_right_click_paste (fun acc mode ->
                  { acc with tu_right_click_paste = mode }) );
            ( "alternate_screen",
              Apps.field decode_alt_screen_mode (fun acc mode ->
                  { acc with tu_alternate_screen = mode }) );
            ( "status_line",
              Apps.opt_field decode_string_list (fun acc items ->
                  { acc with tu_status_line = items }) );
            ( "status_line_provider",
              Apps.opt_field Aux.decode_status_line_selection
                (fun acc selection ->
                  { acc with tu_status_line_provider = selection }) );
            ( "status_line_use_colors",
              bool_field (fun acc b ->
                  { acc with tu_status_line_use_colors = b }) );
            ( "terminal_title",
              Apps.opt_field decode_string_list (fun acc items ->
                  { acc with tu_terminal_title = items }) );
            ( "theme",
              Apps.opt_field decode_string (fun acc theme ->
                  { acc with tu_theme = theme }) );
            ( "pet",
              Apps.opt_field decode_string (fun acc pet ->
                  { acc with tu_pet = pet }) );
            ( "pet_anchor",
              Apps.field decode_tui_pet_anchor (fun acc anchor ->
                  { acc with tu_pet_anchor = anchor }) );
            ( "session_picker_view",
              Apps.opt_field Mode.decode_session_picker_view_mode
                (fun acc view -> { acc with tu_session_picker_view = view })
            );
            ( "agents_overview_grouping",
              Apps.field Mode.decode_agents_overview_grouping
                (fun acc grouping ->
                  { acc with tu_agents_overview_grouping = grouping }) );
            ( "close_command_center_on_chat_switch",
              bool_field (fun acc b ->
                  { acc with
                    tu_close_command_center_on_chat_switch = b
                  }) );
            ( "resume_cwd",
              Apps.opt_field Mode.decode_resume_cwd_mode (fun acc mode ->
                  { acc with tu_resume_cwd = mode }) );
            ( "keymap",
              Apps.field decode_tui_keymap (fun acc keymap ->
                  { acc with tu_keymap = keymap }) );
            ( "presets",
              Apps.field Aux.decode_quick_dials (fun acc dials ->
                  { acc with tu_quick_dials = dials }) );
            ( "model_availability_nux",
              Apps.field Aux.decode_model_availability_nux_config
                (fun acc nux ->
                  { acc with tu_model_availability_nux = nux }) );
            ( "terminal_resize_reflow_max_rows",
              Apps.opt_field decode_usize (fun acc rows ->
                  { acc with tu_terminal_resize_reflow_max_rows = rows })
            );
          ]
      in
      let* notification_settings =
        Aux.decode_tui_notification_settings (T.Table buffered)
      in
      Ok { decoded with tu_notification_settings = notification_settings }
  | _ -> Apps.invalid_type value "struct Tui"

(* ---------- ProfileTui ---------- *)

type profile_tui = {
  pt_session_picker_view : Mode.session_picker_view_mode option;
}

let default_profile_tui = { pt_session_picker_view = None }

let decode_profile_tui value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_profile_tui
        [
          ( "session_picker_view",
            Apps.opt_field Mode.decode_session_picker_view_mode
              (fun _acc view -> { pt_session_picker_view = view }) );
        ]
  | _ -> Apps.invalid_type value "struct ProfileTui"

(* ---------- encode (derived Serialize) ---------- *)

let encode_string s = T.String s
let encode_bool b = T.Boolean b
let encode_int n = T.Integer n
let encode_float f = T.Float f
let encode_string_list xs = T.Array (List.map encode_string xs)

let encode_nested_string_map entries =
  T.Table
    (List.map
       (fun (key, inner) ->
         ( key,
           T.Table
             (List.map
                (fun (inner_key, leaf) -> (inner_key, encode_string leaf))
                (Apps.sorted inner)) ))
       (Apps.sorted entries))

let encode_tui config =
  let notification_entries =
    match
      Aux.encode_tui_notification_settings config.tu_notification_settings
    with
    | T.Table entries -> entries
    | _ -> []
  in
  T.Table
    ([ ("default_hosts", encode_nested_string_map config.tu_default_hosts);
       ( "default_cloud_environments",
         encode_nested_string_map config.tu_default_cloud_environments ) ]
    @ notification_entries
    @ [ ("animations", encode_bool config.tu_animations) ]
    @ Apps.opt_entry "screen_reader_detection_done" encode_bool
        config.tu_screen_reader_detection_done
    @ [
        ("effects", TuiMod.encode_tui_effects config.tu_effects);
        ("rendering", TuiMod.encode_tui_rendering config.tu_rendering);
        ("show_tooltips", encode_bool config.tu_show_tooltips);
        ( "show_server_version_notice",
          encode_bool config.tu_show_server_version_notice );
        ("auto_recap", encode_bool config.tu_auto_recap);
        ("recap_2026_seen", encode_bool config.tu_recap_2026_seen);
      ]
    @ Apps.opt_entry "disable_paste_burst" encode_bool
        config.tu_disable_paste_burst
    @ [
        ("vim_mode_default", encode_bool config.tu_vim_mode_default);
        ("question_esc_back", encode_bool config.tu_question_esc_back);
        ("raw_output_mode", encode_bool config.tu_raw_output_mode);
        ( "fullscreen_transcript",
          encode_bool config.tu_fullscreen_transcript );
        ( "collapse_turn_details",
          encode_bool config.tu_collapse_turn_details );
      ]
    @ Apps.opt_entry "max_conversation_width" encode_int
        config.tu_max_conversation_width
    @ Apps.opt_entry "sidebar_width_percent" encode_int
        config.tu_sidebar_width_percent
    @ Apps.opt_entry "mouse_scroll_speed" encode_float
        config.tu_mouse_scroll_speed
    @ [
        ("copy_on_select", encode_copy_on_select config.tu_copy_on_select);
        ( "copy_on_select_clear_selection",
          encode_bool config.tu_copy_on_select_clear_selection );
        ( "right_click_paste",
          encode_right_click_paste config.tu_right_click_paste );
        ( "alternate_screen",
          encode_alt_screen_mode config.tu_alternate_screen );
      ]
    @ Apps.opt_entry "status_line" encode_string_list config.tu_status_line
    @ Apps.opt_entry "status_line_provider"
        Aux.encode_status_line_selection config.tu_status_line_provider
    @ [ ("status_line_use_colors", encode_bool config.tu_status_line_use_colors) ]
    @ Apps.opt_entry "terminal_title" encode_string_list
        config.tu_terminal_title
    @ Apps.opt_entry "theme" encode_string config.tu_theme
    @ Apps.opt_entry "pet" encode_string config.tu_pet
    @ [ ("pet_anchor", encode_tui_pet_anchor config.tu_pet_anchor) ]
    @ Apps.opt_entry "session_picker_view"
        Mode.encode_session_picker_view_mode config.tu_session_picker_view
    @ [
        ( "agents_overview_grouping",
          Mode.encode_agents_overview_grouping
            config.tu_agents_overview_grouping );
        ( "close_command_center_on_chat_switch",
          encode_bool config.tu_close_command_center_on_chat_switch );
      ]
    @ Apps.opt_entry "resume_cwd" Mode.encode_resume_cwd_mode
        config.tu_resume_cwd
    @ [
        ("keymap", encode_tui_keymap config.tu_keymap);
        ("presets", Aux.encode_quick_dials config.tu_quick_dials);
        ( "model_availability_nux",
          Aux.encode_model_availability_nux_config
            config.tu_model_availability_nux );
      ]
    @ Apps.opt_entry "terminal_resize_reflow_max_rows" encode_int
        config.tu_terminal_resize_reflow_max_rows)

let encode_profile_tui config =
  T.Table
    (Apps.opt_entry "session_picker_view"
       Mode.encode_session_picker_view_mode config.pt_session_picker_view)

(* ---------- Debug (derived) ---------- *)

let debug_opt = Apps.debug_opt
let debug_bool b = string_of_bool b
let debug_int n = Int64.to_string n

let debug_float f =
  if Float.is_nan f then "NaN"
  else if f = Float.infinity then "inf"
  else if f = Float.neg_infinity then "-inf"
  else
    let s = string_of_float f in
    if String.length s > 0 && s.[String.length s - 1] = '.' then s ^ "0"
    else s

let debug_string_list xs =
  Printf.sprintf "[%s]"
    (String.concat ", " (List.map T.rust_debug_string xs))

let debug_nested_string_map entries =
  Apps.debug_map (fun inner -> Apps.debug_map T.rust_debug_string inner)
    entries

let tui_debug config =
  Printf.sprintf
    "Tui { default_hosts: %s, default_cloud_environments: %s, \
     notification_settings: %s, animations: %s, \
     screen_reader_detection_done: %s, effects: %s, rendering: %s, \
     show_tooltips: %s, show_server_version_notice: %s, auto_recap: %s, \
     recap_2026_seen: %s, disable_paste_burst: %s, vim_mode_default: %s, \
     question_esc_back: %s, raw_output_mode: %s, \
     fullscreen_transcript: %s, collapse_turn_details: %s, \
     max_conversation_width: %s, sidebar_width_percent: %s, \
     mouse_scroll_speed: %s, copy_on_select: %s, \
     copy_on_select_clear_selection: %s, right_click_paste: %s, \
     alternate_screen: %s, status_line: %s, status_line_provider: %s, \
     status_line_use_colors: %s, terminal_title: %s, theme: %s, pet: %s, \
     pet_anchor: %s, session_picker_view: %s, \
     agents_overview_grouping: %s, \
     close_command_center_on_chat_switch: %s, resume_cwd: %s, \
     keymap: %s, quick_dials: %s, model_availability_nux: %s, \
     terminal_resize_reflow_max_rows: %s }"
    (debug_nested_string_map config.tu_default_hosts)
    (debug_nested_string_map config.tu_default_cloud_environments)
    (Aux.tui_notification_settings_debug config.tu_notification_settings)
    (debug_bool config.tu_animations)
    (debug_opt debug_bool config.tu_screen_reader_detection_done)
    (TuiMod.debug_tui_effects config.tu_effects)
    (TuiMod.debug_tui_rendering config.tu_rendering)
    (debug_bool config.tu_show_tooltips)
    (debug_bool config.tu_show_server_version_notice)
    (debug_bool config.tu_auto_recap)
    (debug_bool config.tu_recap_2026_seen)
    (debug_opt debug_bool config.tu_disable_paste_burst)
    (debug_bool config.tu_vim_mode_default)
    (debug_bool config.tu_question_esc_back)
    (debug_bool config.tu_raw_output_mode)
    (debug_bool config.tu_fullscreen_transcript)
    (debug_bool config.tu_collapse_turn_details)
    (debug_opt debug_int config.tu_max_conversation_width)
    (debug_opt debug_int config.tu_sidebar_width_percent)
    (debug_opt debug_float config.tu_mouse_scroll_speed)
    (copy_on_select_debug config.tu_copy_on_select)
    (debug_bool config.tu_copy_on_select_clear_selection)
    (right_click_paste_debug config.tu_right_click_paste)
    (alt_screen_mode_debug config.tu_alternate_screen)
    (debug_opt debug_string_list config.tu_status_line)
    (debug_opt Aux.status_line_selection_debug
       config.tu_status_line_provider)
    (debug_bool config.tu_status_line_use_colors)
    (debug_opt debug_string_list config.tu_terminal_title)
    (debug_opt T.rust_debug_string config.tu_theme)
    (debug_opt T.rust_debug_string config.tu_pet)
    (tui_pet_anchor_debug config.tu_pet_anchor)
    (debug_opt Mode.session_picker_view_mode_debug
       config.tu_session_picker_view)
    (Mode.agents_overview_grouping_debug config.tu_agents_overview_grouping)
    (debug_bool config.tu_close_command_center_on_chat_switch)
    (debug_opt Mode.resume_cwd_mode_debug config.tu_resume_cwd)
    (tui_keymap_debug config.tu_keymap)
    (Apps.debug_map Aux.quick_dial_debug config.tu_quick_dials)
    (Aux.model_availability_nux_config_debug
       config.tu_model_availability_nux)
    (debug_opt debug_int config.tu_terminal_resize_reflow_max_rows)

let profile_tui_debug config =
  Printf.sprintf "ProfileTui { session_picker_view: %s }"
    (debug_opt Mode.session_picker_view_mode_debug
       config.pt_session_picker_view)
