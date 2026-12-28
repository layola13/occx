(* Typed TUI / tools enum TOML surface (config/src/types.rs
   NotificationMethod / NotificationCondition / TuiPetAnchor /
   RightClickPaste / CopyOnSelect, protocol/src/config_types.rs
   AltScreenMode, config/src/config_toml.rs
   ImageGenerationStorage / RecentNotes,
   protocol/src/config_types.rs WebSearchContextSize, round 75).

   All nine are serde derives consumed by the [tui] table
   (notification_method / notification_condition flattened through
   TuiNotificationSettings, pet_anchor, right_click_paste,
   copy_on_select, alternate_screen) and the [tools] table
   (image_generation.storage, notes.recent, web_search.context_size
   inside the untagged WebSearchToolConfigInput), but every wiring
   site used the custom string-only "unit variant" wording (FEnum /
   FEnumAtParent in the field-check tables, decode_enum in
   Codex_config_profile_toml for the three tools enums), so a
   non-string value reported the wrong error and a TOML datetime
   spelling was not an unknown variant.  Those sites now report
   the derive wording (FDeriveEnum / FDeriveEnumAtParent in the
   tables -- the notification pair keeps its flattened parent
   path -- and decode_derive_enum in the profile module, whose
   decode_enum has no remaining callers); this module carries the
   typed serde surface that had no exact bodies: decode, encode,
   Debug and Default.  The three tools types are the
   Codex_config_profile_toml ones (no duplicate variants).

   Serde shape (all nine):
   - Externally-tagged unit variants only: a string (or a TOML
     datetime, which deserializes as its string spelling) naming a
     variant decodes; any other string is the unknown-variant
     wording listing the canonical spellings in declaration order;
     any non-string shape is "invalid type: ..., expected enum
     <Name>".
   - Rename rules: NotificationMethod / NotificationCondition /
     RightClickPaste / CopyOnSelect / AltScreenMode /
     WebSearchContextSize are rename_all = "lowercase" (Osc9 /
     Osc777 spell osc9 / osc777); TuiPetAnchor is rename_all =
     "kebab-case" (composer / screen-bottom);
     ImageGenerationStorage / RecentNotes are rename_all =
     "snake_case" (codex_home / workspace, none / names /
     content).
   - Defaults: NotificationMethod::Auto,
     NotificationCondition::Unfocused, TuiPetAnchor::Composer,
     RightClickPaste::Auto, CopyOnSelect::Auto,
     AltScreenMode::Auto, ImageGenerationStorage::CodexHome,
     RecentNotes::None.  WebSearchContextSize derives no Default
     upstream and none is invented here.
   - Display exists upstream only for NotificationMethod and
     NotificationCondition (manual impls) and AltScreenMode /
     WebSearchContextSize (strum serialize_all = "lowercase");
     all four print the canonical spelling.  TuiPetAnchor,
     RightClickPaste, CopyOnSelect, ImageGenerationStorage and
     RecentNotes derive no Display and none is invented here;
     their to_string is the serde spelling only.
   - Serialize is the bare canonical variant string; Debug is the
     derived variant name (Osc9 / Osc777, ScreenBottom, CodexHome,
     None for RecentNotes::None).
   - Wiring: the six TUI enums are non-Option fields of the Tui
     struct with #[serde(default)] (notification_method /
     notification_condition flattened via TuiNotificationSettings,
     so their error path stops at the [tui] parent);
     image_generation.storage is a defaulted field of
     ImageGenerationToolConfig, notes.recent is
     Option<RecentNotes>, web_search.context_size is
     Option<WebSearchContextSize> inside the untagged
     WebSearchToolConfigInput (a bad value there surfaces as the
     untagged-variant wording at the web_search path, not the
     enum wording).  The loader-state generic validation wording
     ("expected a string for `pet_anchor`" etc.) is a separate
     surface and stays as is.

   Reuse note: ococ has no TUI / tools config-enum TOML surface
   (registration only, no linking). *)

module Apps = Codex_config_apps_config_toml
module Prof = Codex_config_profile_toml
module T = Codex_toml

(* ---------- NotificationMethod ---------- *)
type notification_method = Notification_auto | Osc9 | Osc777 | Bel

let default_notification_method = Notification_auto

let notification_method_to_string = function
  | Notification_auto -> "auto"
  | Osc9 -> "osc9"
  | Osc777 -> "osc777"
  | Bel -> "bel"

(* NotificationMethod Display (manual impl) *)
let notification_method_display = notification_method_to_string

let notification_method_of_string = function
  | "auto" -> Some Notification_auto
  | "osc9" -> Some Osc9
  | "osc777" -> Some Osc777
  | "bel" -> Some Bel
  | _ -> None

let notification_method_debug = function
  | Notification_auto -> "Auto"
  | Osc9 -> "Osc9"
  | Osc777 -> "Osc777"
  | Bel -> "Bel"

let decode_notification_method =
  Apps.decode_derive_enum "NotificationMethod"
    [ "auto"; "osc9"; "osc777"; "bel" ] notification_method_of_string

let encode_notification_method v = T.String (notification_method_to_string v)

(* ---------- NotificationCondition ---------- *)
type notification_condition = Unfocused | Condition_always

let default_notification_condition = Unfocused

let notification_condition_to_string = function
  | Unfocused -> "unfocused"
  | Condition_always -> "always"

(* NotificationCondition Display (manual impl) *)
let notification_condition_display = notification_condition_to_string

let notification_condition_of_string = function
  | "unfocused" -> Some Unfocused
  | "always" -> Some Condition_always
  | _ -> None

let notification_condition_debug = function
  | Unfocused -> "Unfocused"
  | Condition_always -> "Always"

let decode_notification_condition =
  Apps.decode_derive_enum "NotificationCondition" [ "unfocused"; "always" ]
    notification_condition_of_string

let encode_notification_condition v =
  T.String (notification_condition_to_string v)

(* ---------- TuiPetAnchor ---------- *)
type tui_pet_anchor = Composer | Screen_bottom

let default_tui_pet_anchor = Composer

let tui_pet_anchor_to_string = function
  | Composer -> "composer"
  | Screen_bottom -> "screen-bottom"

let tui_pet_anchor_of_string = function
  | "composer" -> Some Composer
  | "screen-bottom" -> Some Screen_bottom
  | _ -> None

let tui_pet_anchor_debug = function
  | Composer -> "Composer"
  | Screen_bottom -> "ScreenBottom"

let decode_tui_pet_anchor =
  Apps.decode_derive_enum "TuiPetAnchor" [ "composer"; "screen-bottom" ]
    tui_pet_anchor_of_string

let encode_tui_pet_anchor v = T.String (tui_pet_anchor_to_string v)

(* ---------- RightClickPaste ---------- *)
type right_click_paste = Paste_auto | Paste_on | Paste_off

let default_right_click_paste = Paste_auto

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

(* ---------- CopyOnSelect ---------- *)
type copy_on_select = Copy_auto | Copy_always | Copy_never

let default_copy_on_select = Copy_auto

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

(* ---------- AltScreenMode ---------- *)
type alt_screen_mode = Alt_auto | Alt_always | Alt_never

let default_alt_screen_mode = Alt_auto

let alt_screen_mode_to_string = function
  | Alt_auto -> "auto"
  | Alt_always -> "always"
  | Alt_never -> "never"

(* AltScreenMode Display (strum serialize_all) *)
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

(* ---------- ImageGenerationStorage ---------- *)
type image_generation_storage = Prof.image_generation_storage =
  | Storage_codex_home
  | Storage_workspace

let default_image_generation_storage = Storage_codex_home

let image_generation_storage_to_string = Prof.image_generation_storage_to_string

let image_generation_storage_of_string = Prof.image_generation_storage_of_string

let image_generation_storage_debug = Prof.image_generation_storage_debug

let decode_image_generation_storage =
  Apps.decode_derive_enum "ImageGenerationStorage"
    [ "codex_home"; "workspace" ] image_generation_storage_of_string

let encode_image_generation_storage v =
  T.String (image_generation_storage_to_string v)

(* ---------- RecentNotes ---------- *)
type recent_notes = Prof.recent_notes =
  | Recent_none
  | Recent_names
  | Recent_content

let default_recent_notes = Recent_none

let recent_notes_to_string = Prof.recent_notes_to_string

let recent_notes_of_string = Prof.recent_notes_of_string

let recent_notes_debug = Prof.recent_notes_debug

let decode_recent_notes =
  Apps.decode_derive_enum "RecentNotes" [ "none"; "names"; "content" ]
    recent_notes_of_string

let encode_recent_notes v = T.String (recent_notes_to_string v)

(* ---------- WebSearchContextSize ---------- *)
type web_search_context_size = Prof.web_search_context_size =
  | Context_low
  | Context_medium
  | Context_high

let web_search_context_size_to_string = Prof.web_search_context_size_to_string

(* WebSearchContextSize Display (strum serialize_all) *)
let web_search_context_size_display = web_search_context_size_to_string

let web_search_context_size_of_string = Prof.web_search_context_size_of_string

let web_search_context_size_debug = Prof.web_search_context_size_debug

let decode_web_search_context_size =
  Apps.decode_derive_enum "WebSearchContextSize" [ "low"; "medium"; "high" ]
    web_search_context_size_of_string

let encode_web_search_context_size v =
  T.String (web_search_context_size_to_string v)
