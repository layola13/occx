(* Typed realtime / audio / tools config-TOML structs
   (config/src/config_toml.rs MicrophoneChannels /
   RealtimeAudioConfig / RealtimeConfig / RealtimeToml /
   RealtimeAudioToml / ToolsToml / NotesToolConfig /
   ExperimentalRequestUserInput / UpdatePlanToolConfig /
   ImageGenerationToolConfig / WebSearchToolConfigInput,
   protocol/src/config_types.rs WebSearchLocation /
   WebSearchToolConfig, round 80).

   These structs were only reached through the generic
   field-check table in Codex_config_toml_types, the flattened
   profile-side ToolsToml bodies in Codex_config_profile_toml
   (round 63) and the hand-rolled tools extractor, which
   mis-worded or dropped arms: tools_web_search_config
   reported a non-bool non-table web_search as "invalid type:
   ..., expected a boolean or struct WebSearchToolConfig"
   instead of the untagged WebSearchToolConfigInput wording
   and returned an ill-typed web_search table unvalidated;
   tools_toml_of_raw silently defaulted an ill-typed
   enabled / storage, dropped a non-table sub-table, an
   ill-typed history and a datetime storage / recent
   spelling, and kept the first sighting of duplicated
   tools / sub-table fields; and duplicated tools / audio /
   realtime fields at the ConfigToml root were checked twice
   and extracted first-wins instead of duplicate-field.
   Those sites are fixed in Codex_config_toml_types; this
   module carries the typed serde surface that had no exact
   struct-level bodies, reusing the round-63 profile-side
   WebSearchLocation / WebSearchToolConfig / NotesToolConfig
   types and decoders, the round-75 ImageGenerationStorage /
   RecentNotes / WebSearchContextSize bodies and the round-76
   realtime enum bodies.

   Serde shape:
   - Every struct carries only #[schemars(deny_unknown_fields)]
     (ToolsToml / RealtimeToml / RealtimeAudioToml /
     RealtimeConfig / NotesToolConfig /
     ExperimentalRequestUserInput / UpdatePlanToolConfig /
     ImageGenerationToolConfig / WebSearchLocation /
     WebSearchToolConfig): unknown keys are ignored by serde
     even repeated or ill-typed, and their values never
     decode.  Known fields decode in document order; a
     duplicate known field errors before its second value
     decodes, and an ill-typed first sighting errors first.
   - MicrophoneChannels is untagged: a NonZeroU16 integer is
     Single, a list of NonZeroU16 is Multiple (the empty list
     is fine); zero, negatives, integers above 65535, floats,
     strings, datetimes, tables, booleans and lists with any
     ill-typed element are "data did not match any variant
     of untagged enum MicrophoneChannels".  as_slice wraps
     Single / passes Multiple through.  Serialize is the
     untagged derive (bare integer / array); Debug is
     derived (Single(3) / Multiple([1, 2]), NonZeroU16 Debug
     being the bare number).  No Default upstream.
   - RealtimeAudioConfig derives no serde at all (Debug /
     Clone / Default / PartialEq / Eq only): the type, its
     all-None Default and its derived Debug are transcribed,
     no decode / encode body is invented.  The core consumer
     builds it from RealtimeAudioToml field by field.
   - RealtimeConfig derives Default (V2 / Conversational /
     WebRtc, from the enum defaults) but its fields carry no
     #[serde(default)]: decoding requires version, type
     (session_type) and transport, a missing one reporting
     "missing field `version` / `type` / `transport`" in
     declaration order after present-field errors.  The
     core consumer resolves RealtimeToml over these
     defaults; that resolution stays with the consumer.
   - RealtimeToml fields are all Option; session_type is
     renamed "type" and legacy_voice is renamed "voice"
     with skip_serializing: voice decodes (a datetime as
     its spelling) and is never encoded, and duplicate /
     missing wording names the deserialize spelling.
   - ToolsToml.web_search carries deserialize_with +
     default: missing is None, a bare boolean (either way)
     is None, a table is the WebSearchToolConfig, and
     anything else -- including a table whose known fields
     are ill-typed or duplicated -- is the untagged
     WebSearchToolConfigInput wording, the inner error
     swallowed.  Encode writes a present config as its
     table and skips None; the legacy boolean is never
     re-emitted.
   - ExperimentalRequestUserInput.enabled defaults true
     (default_true), UpdatePlanToolConfig.enabled defaults
     false and ImageGenerationToolConfig.storage defaults
     codex_home when the sub-table is present but the field
     absent; none of the three derives Default upstream and
     none is invented here.  Their non-Option fields always
     encode.  NotesToolConfig fields stay Option and it
     derives Default (both None).
   - WebSearchLocation / WebSearchToolConfig merge: the
     overlay wins field by field (other.or(self)), location
     merging recursively when both sides carry one.
   - Serialize (structs): Option fields skip when None (the
     toml serializer drops None table values), present
     fields encode in declaration order, unknown keys drop,
     encode does not re-validate.  Debug is derived.

   Reuse note: ococ has no realtime / audio / tools
   config-TOML struct surface (registration only, no
   linking). *)

module Apps = Codex_config_apps_config_toml
module Policy = Codex_config_policy_realtime_enums_toml
module Prof = Codex_config_profile_toml
module T = Codex_toml
module Tools_enums = Codex_config_tui_tools_enums_toml

let ( let* ) = Result.bind

(* ---------- MicrophoneChannels ---------- *)

type microphone_channels =
  | Single_channel of int64
  | Multiple_channels of int64 list

let microphone_channels_as_slice = function
  | Single_channel channel -> [ channel ]
  | Multiple_channels channels -> channels

let microphone_channels_untagged =
  Error
    "data did not match any variant of untagged enum \
     MicrophoneChannels"

let decode_microphone_channels value =
  let valid i = i > 0L && i <= 65535L in
  match value with
  | T.Integer i when valid i -> Ok (Single_channel i)
  | T.Array items ->
      let rec go acc = function
        | [] -> Ok (Multiple_channels (List.rev acc))
        | T.Integer i :: rest when valid i -> go (i :: acc) rest
        | _ :: _ -> microphone_channels_untagged
      in
      go [] items
  | _ -> microphone_channels_untagged

let encode_microphone_channels = function
  | Single_channel channel -> T.Integer channel
  | Multiple_channels channels ->
      T.Array (List.map (fun channel -> T.Integer channel) channels)

let microphone_channels_debug = function
  | Single_channel channel ->
      Printf.sprintf "Single(%Ld)" channel
  | Multiple_channels channels ->
      Printf.sprintf "Multiple([%s])"
        (String.concat ", " (List.map Int64.to_string channels))

(* ---------- scalar decoders ---------- *)

let decode_string value =
  match Apps.string_of_value value with
  | Some s -> Ok s
  | None -> Apps.invalid_type value "a string"

(* ---------- realtime / audio structs ---------- *)

type realtime_audio_config = {
  rac_microphone_channel : microphone_channels option;
  rac_microphone : string option;
  rac_speaker : string option;
}

let default_realtime_audio_config =
  {
    rac_microphone_channel = None;
    rac_microphone = None;
    rac_speaker = None;
  }

type realtime_config = {
  rc_version : Policy.realtime_ws_version;
  rc_session_type : Policy.realtime_ws_mode;
  rc_transport : Policy.realtime_transport;
}

let default_realtime_config =
  {
    rc_version = Policy.default_realtime_ws_version;
    rc_session_type = Policy.default_realtime_ws_mode;
    rc_transport = Policy.default_realtime_transport;
  }

type realtime_toml = {
  rt_version : Policy.realtime_ws_version option;
  rt_session_type : Policy.realtime_ws_mode option;
  rt_transport : Policy.realtime_transport option;
  rt_legacy_voice : string option;
}

let default_realtime_toml =
  {
    rt_version = None;
    rt_session_type = None;
    rt_transport = None;
    rt_legacy_voice = None;
  }

type realtime_audio_toml = {
  rat_microphone_channel : microphone_channels option;
  rat_microphone : string option;
  rat_speaker : string option;
}

let default_realtime_audio_toml =
  {
    rat_microphone_channel = None;
    rat_microphone = None;
    rat_speaker = None;
  }

(* RealtimeConfig: no #[serde(default)] on the fields, so a
   missing field is a missing-field error (deserialize
   spelling) after every present field has decoded. *)
let decode_realtime_config value =
  match value with
  | T.Table entries ->
      let version = ref None in
      let session_type = ref None in
      let transport = ref None in
      let* () =
        Apps.decode_struct entries ()
          [
            ( "version",
              Apps.field Policy.decode_realtime_ws_version
                (fun () v -> version := Some v) );
            ( "type",
              Apps.field Policy.decode_realtime_ws_mode (fun () v ->
                  session_type := Some v) );
            ( "transport",
              Apps.field Policy.decode_realtime_transport (fun () v ->
                  transport := Some v) );
          ]
      in
      (match (!version, !session_type, !transport) with
      | None, _, _ -> Error "missing field `version`"
      | _, None, _ -> Error "missing field `type`"
      | _, _, None -> Error "missing field `transport`"
      | Some rc_version, Some rc_session_type, Some rc_transport ->
          Ok { rc_version; rc_session_type; rc_transport })
  | _ -> Apps.invalid_type value "struct RealtimeConfig"

let decode_realtime_toml value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_realtime_toml
        [
          ( "version",
            Apps.opt_field Policy.decode_realtime_ws_version
              (fun acc v -> { acc with rt_version = v }) );
          ( "type",
            Apps.opt_field Policy.decode_realtime_ws_mode (fun acc v ->
                { acc with rt_session_type = v }) );
          ( "transport",
            Apps.opt_field Policy.decode_realtime_transport
              (fun acc v -> { acc with rt_transport = v }) );
          ( "voice",
            Apps.opt_field decode_string (fun acc s ->
                { acc with rt_legacy_voice = s }) );
        ]
  | _ -> Apps.invalid_type value "struct RealtimeToml"

let decode_realtime_audio_toml value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_realtime_audio_toml
        [
          ( "microphone_channel",
            Apps.opt_field decode_microphone_channels (fun acc v ->
                { acc with rat_microphone_channel = v }) );
          ( "microphone",
            Apps.opt_field decode_string (fun acc s ->
                { acc with rat_microphone = s }) );
          ( "speaker",
            Apps.opt_field decode_string (fun acc s ->
                { acc with rat_speaker = s }) );
        ]
  | _ -> Apps.invalid_type value "struct RealtimeAudioToml"

(* ---------- web search tool config ---------- *)

type web_search_location = Prof.web_search_location = {
  location_country : string option;
  location_region : string option;
  location_city : string option;
  location_timezone : string option;
}

let default_web_search_location = Prof.default_web_search_location
let decode_web_search_location = Prof.decode_web_search_location
let encode_web_search_location = Prof.web_search_location_to_value
let web_search_location_debug = Prof.web_search_location_debug

(* WebSearchLocation::merge: the overlay wins per field. *)
let web_search_location_merge self other =
  let pick overlay base =
    match overlay with Some _ -> overlay | None -> base
  in
  {
    location_country = pick other.location_country self.location_country;
    location_region = pick other.location_region self.location_region;
    location_city = pick other.location_city self.location_city;
    location_timezone =
      pick other.location_timezone self.location_timezone;
  }

type web_search_tool_config = Prof.web_search_tool = {
  ws_context_size : Prof.web_search_context_size option;
  ws_allowed_domains : string list option;
  ws_location : web_search_location option;
}

let default_web_search_tool_config = Prof.default_web_search_tool

(* The table arm of the untagged input, inner wording kept;
   decode_web_search_tool_input below is the ToolsToml
   deserialize_with surface that swallows it. *)
let decode_web_search_tool_config value =
  match Prof.decode_web_search_tool value with
  | Ok (Some config) -> Ok config
  | Ok None -> Apps.invalid_type value "struct WebSearchToolConfig"
  | Error _ as e -> e

let encode_web_search_tool_config = Prof.web_search_tool_to_value
let web_search_tool_config_debug = Prof.web_search_tool_debug

(* WebSearchToolConfig::merge: the overlay wins per field,
   location merging recursively when both sides carry one. *)
let web_search_tool_config_merge self other =
  let pick overlay base =
    match overlay with Some _ -> overlay | None -> base
  in
  {
    ws_context_size = pick other.ws_context_size self.ws_context_size;
    ws_allowed_domains =
      pick other.ws_allowed_domains self.ws_allowed_domains;
    ws_location =
      (match (self.ws_location, other.ws_location) with
      | Some location, Some other_location ->
          Some (web_search_location_merge location other_location)
      | location, None -> location
      | None, other_location -> other_location);
  }

(* deserialize_optional_web_search_tool_config over the
   untagged WebSearchToolConfigInput: a boolean is None
   either way, a table is the config, anything else (a
   failing table included) is the untagged wording. *)
let decode_web_search_tool_input = Prof.decode_web_search_tool

(* ---------- tool sub-structs ---------- *)

type experimental_request_user_input = { erui_enabled : bool }

type update_plan_tool_config = { uptc_enabled : bool }

type image_generation_tool_config = {
  igtc_storage : Tools_enums.image_generation_storage;
}

type notes_tool_config = Prof.notes_tool = {
  notes_enabled : bool option;
  notes_recent : Prof.recent_notes option;
}

let default_notes_tool_config = Prof.default_notes_tool
let decode_notes_tool_config = Prof.decode_notes_tool
let encode_notes_tool_config = Prof.notes_tool_to_value
let notes_tool_config_debug = Prof.notes_tool_debug

let decode_experimental_request_user_input value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries { erui_enabled = true }
        [
          ( "enabled",
            Apps.field Apps.decode_bool (fun _acc b ->
                { erui_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct ExperimentalRequestUserInput"

let decode_update_plan_tool_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries { uptc_enabled = false }
        [
          ( "enabled",
            Apps.field Apps.decode_bool (fun _acc b ->
                { uptc_enabled = b }) );
        ]
  | _ -> Apps.invalid_type value "struct UpdatePlanToolConfig"

let decode_image_generation_tool_config value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries
        { igtc_storage = Tools_enums.default_image_generation_storage }
        [
          ( "storage",
            Apps.field Tools_enums.decode_image_generation_storage
              (fun _acc storage -> { igtc_storage = storage }) );
        ]
  | _ -> Apps.invalid_type value "struct ImageGenerationToolConfig"

(* ---------- ToolsToml ---------- *)

type tools_toml = {
  tt_web_search : web_search_tool_config option;
  tt_experimental_request_user_input :
    experimental_request_user_input option;
  tt_update_plan : update_plan_tool_config option;
  tt_image_generation : image_generation_tool_config option;
  tt_history : bool option;
  tt_notes : notes_tool_config option;
}

let default_tools_toml =
  {
    tt_web_search = None;
    tt_experimental_request_user_input = None;
    tt_update_plan = None;
    tt_image_generation = None;
    tt_history = None;
    tt_notes = None;
  }

let decode_tools_toml value =
  match value with
  | T.Table entries ->
      Apps.decode_struct entries default_tools_toml
        [
          ( "web_search",
            Apps.field decode_web_search_tool_input (fun acc v ->
                { acc with tt_web_search = v }) );
          ( "experimental_request_user_input",
            Apps.opt_field decode_experimental_request_user_input
              (fun acc v ->
                { acc with tt_experimental_request_user_input = v }) );
          ( "update_plan",
            Apps.opt_field decode_update_plan_tool_config (fun acc v ->
                { acc with tt_update_plan = v }) );
          ( "image_generation",
            Apps.opt_field decode_image_generation_tool_config
              (fun acc v -> { acc with tt_image_generation = v }) );
          ( "history",
            Apps.opt_field Apps.decode_bool (fun acc b ->
                { acc with tt_history = b }) );
          ( "notes",
            Apps.opt_field decode_notes_tool_config (fun acc v ->
                { acc with tt_notes = v }) );
        ]
  | _ -> Apps.invalid_type value "struct ToolsToml"

(* ---------- encode (derived Serialize) ---------- *)

let encode_realtime_config config =
  T.Table
    [
      ("version", Policy.encode_realtime_ws_version config.rc_version);
      ("type", Policy.encode_realtime_ws_mode config.rc_session_type);
      ("transport", Policy.encode_realtime_transport config.rc_transport);
    ]

(* legacy_voice is skip_serializing: voice never encodes. *)
let encode_realtime_toml realtime =
  T.Table
    (Apps.opt_entry "version" Policy.encode_realtime_ws_version
       realtime.rt_version
    @ Apps.opt_entry "type" Policy.encode_realtime_ws_mode
        realtime.rt_session_type
    @ Apps.opt_entry "transport" Policy.encode_realtime_transport
        realtime.rt_transport)

let encode_realtime_audio_toml audio =
  T.Table
    (Apps.opt_entry "microphone_channel" encode_microphone_channels
       audio.rat_microphone_channel
    @ Apps.opt_entry "microphone" (fun s -> T.String s)
        audio.rat_microphone
    @ Apps.opt_entry "speaker" (fun s -> T.String s) audio.rat_speaker)

let encode_experimental_request_user_input input =
  T.Table [ ("enabled", T.Boolean input.erui_enabled) ]

let encode_update_plan_tool_config config =
  T.Table [ ("enabled", T.Boolean config.uptc_enabled) ]

let encode_image_generation_tool_config config =
  T.Table
    [
      ( "storage",
        Tools_enums.encode_image_generation_storage config.igtc_storage
      );
    ]

let encode_tools_toml tools =
  T.Table
    (Apps.opt_entry "web_search" encode_web_search_tool_config
       tools.tt_web_search
    @ Apps.opt_entry "experimental_request_user_input"
        encode_experimental_request_user_input
        tools.tt_experimental_request_user_input
    @ Apps.opt_entry "update_plan" encode_update_plan_tool_config
        tools.tt_update_plan
    @ Apps.opt_entry "image_generation"
        encode_image_generation_tool_config tools.tt_image_generation
    @ Apps.opt_entry "history" (fun b -> T.Boolean b) tools.tt_history
    @ Apps.opt_entry "notes" encode_notes_tool_config tools.tt_notes)

(* ---------- Debug (derived) ---------- *)

let debug_opt = Apps.debug_opt
let debug_bool b = string_of_bool b

let realtime_audio_config_debug config =
  Printf.sprintf
    "RealtimeAudioConfig { microphone_channel: %s, microphone: %s, \
     speaker: %s }"
    (debug_opt microphone_channels_debug config.rac_microphone_channel)
    (debug_opt T.rust_debug_string config.rac_microphone)
    (debug_opt T.rust_debug_string config.rac_speaker)

let realtime_config_debug config =
  Printf.sprintf
    "RealtimeConfig { version: %s, session_type: %s, transport: %s }"
    (Policy.realtime_ws_version_debug config.rc_version)
    (Policy.realtime_ws_mode_debug config.rc_session_type)
    (Policy.realtime_transport_debug config.rc_transport)

let realtime_toml_debug realtime =
  Printf.sprintf
    "RealtimeToml { version: %s, session_type: %s, transport: %s, \
     legacy_voice: %s }"
    (debug_opt Policy.realtime_ws_version_debug realtime.rt_version)
    (debug_opt Policy.realtime_ws_mode_debug realtime.rt_session_type)
    (debug_opt Policy.realtime_transport_debug realtime.rt_transport)
    (debug_opt T.rust_debug_string realtime.rt_legacy_voice)

let realtime_audio_toml_debug audio =
  Printf.sprintf
    "RealtimeAudioToml { microphone_channel: %s, microphone: %s, \
     speaker: %s }"
    (debug_opt microphone_channels_debug audio.rat_microphone_channel)
    (debug_opt T.rust_debug_string audio.rat_microphone)
    (debug_opt T.rust_debug_string audio.rat_speaker)

let experimental_request_user_input_debug input =
  Printf.sprintf "ExperimentalRequestUserInput { enabled: %s }"
    (debug_bool input.erui_enabled)

let update_plan_tool_config_debug config =
  Printf.sprintf "UpdatePlanToolConfig { enabled: %s }"
    (debug_bool config.uptc_enabled)

let image_generation_tool_config_debug config =
  Printf.sprintf "ImageGenerationToolConfig { storage: %s }"
    (Tools_enums.image_generation_storage_debug config.igtc_storage)

let tools_toml_debug tools =
  Printf.sprintf
    "ToolsToml { web_search: %s, experimental_request_user_input: %s, \
     update_plan: %s, image_generation: %s, history: %s, notes: %s }"
    (debug_opt web_search_tool_config_debug tools.tt_web_search)
    (debug_opt experimental_request_user_input_debug
       tools.tt_experimental_request_user_input)
    (debug_opt update_plan_tool_config_debug tools.tt_update_plan)
    (debug_opt image_generation_tool_config_debug
       tools.tt_image_generation)
    (debug_opt debug_bool tools.tt_history)
    (debug_opt notes_tool_config_debug tools.tt_notes)
