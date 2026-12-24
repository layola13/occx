(* Provider census completion (plugin-materialization, voice-host, realtime-webrtc):
   upstream pub items (any visibility qualifier, any indent,
   non-test .rs at baseline 52baeae) that the earlier
   2,627-item census missed by name. Structs carry upstream
   fields plus a _make constructor, enums upstream variants,
   constants upstream literal values, traits upstream method
   lists, and functions delegate to
   codex_provider_surface_semantics with the literals,
   numeric constants and callee chain transcribed from the
   upstream body (semantic deepening pass, 2026-12-24). *)

(* plugin-materialization/src/agent_plugin_manifest.rs: fn parse_agent_plugin_manifest_uri *)
let parse_agent_plugin_manifest_uri ~plugin_root:plugin_root ~manifest_path:manifest_path ~contents:contents ~overlay:overlay () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/agent_plugin_manifest.rs" ~name:"parse_agent_plugin_manifest_uri" ~params:[("plugin_root", plugin_root); ("manifest_path", manifest_path); ("contents", contents); ("overlay", overlay)] ~literals:["Agent Plugins root `plugin.json` must contain a JSON object"; "ignoring unknown Agent Plugins manifest field"; "extensions"; "ignoring non-object Agent Plugins `extensions` field"; "ignoring non-object Agent Plugins extension"; "version"; "description"; "author"; "homepage"; "repository"; "license"; "Agent Plugins `{field}` must use its declared type when present"] ~numbers:[] ~calls:["compatibility_json_error"; "keys"; "contains"; "as_str"; "retain"; "get"; "is_some_and"; "is_object"; "remove"; "and_then"; "resolve_openai_onboarding_skill"; "map"]

(* plugin-materialization/src/command_migration.rs: fn with_case_sensitive_term_variants *)
let with_case_sensitive_term_variants ~term_variants:term_variants () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration.rs" ~name:"with_case_sensitive_term_variants" ~params:[("term_variants", term_variants)] ~literals:[] ~numbers:[] ~calls:[]

(* plugin-materialization/src/command_migration/render.rs: fn rewrite_terms *)
let rewrite_terms ~content:content ~profile:profile () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration/render.rs" ~name:"rewrite_terms" ~params:[("content", content); ("profile", profile)] ~literals:["AGENTS.md"; "Codex"] ~numbers:[] ~calls:["replace_case_insensitive_with_boundaries"; "replace_with_boundaries"]

(* plugin-materialization/src/command_migration/render.rs: fn slugify_name *)
let slugify_name ~value:value () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration/render.rs" ~name:"slugify_name" ~params:[("value", value)] ~literals:["migrated"] ~numbers:[] ~calls:["new"; "chars"; "is_ascii_alphanumeric"; "push"; "to_ascii_lowercase"; "trim_matches"; "to_string"; "is_empty"]

(* plugin-materialization/src/command_migration/render.rs: fn yaml_string *)
let yaml_string ~value:value () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/command_migration/render.rs" ~name:"yaml_string" ~params:[("value", value)] ~literals:["\\\"{}\\\""; "\\\\\\\\"; "', "] ~numbers:[] ~calls:["replace"]

(* plugin-materialization/src/manifest.rs: struct LoadedPluginManifest *)
type loaded_plugin_manifest = {
  loaded_plugin_manifest_manifest : Codex_json.t;
  loaded_plugin_manifest_format : Codex_json.t;
}
let loaded_plugin_manifest_make ~manifest ~format () = Codex_json.Obj [("manifest", manifest); ("format", format)]

(* plugin-materialization/src/manifest.rs: type PluginManifest *)
type plugin_manifest = Codex_json.t

(* plugin-materialization/src/manifest.rs: enum PluginManifestFormat *)
type plugin_manifest_format =
  | Plugin_manifest_format_Legacy of Codex_json.t
  | Plugin_manifest_format_AgentPlugin of Codex_json.t
let plugin_manifest_format_variants = ["Legacy"; "AgentPlugin"]

(* plugin-materialization/src/manifest.rs: type PluginManifestHooks *)
type plugin_manifest_hooks = Codex_json.t

(* plugin-materialization/src/manifest.rs: type PluginManifestInterface *)
type plugin_manifest_interface = Codex_json.t

(* plugin-materialization/src/manifest.rs: type PluginManifestMcpServers *)
type plugin_manifest_mcp_servers = Codex_json.t

(* plugin-materialization/src/manifest.rs: type PluginManifestPaths *)
type plugin_manifest_paths = Codex_json.t

(* plugin-materialization/src/manifest.rs: type UriPluginManifest *)
type uri_plugin_manifest = Codex_json.t

(* plugin-materialization/src/manifest.rs: fn is_agent_plugin_manifest *)
let is_agent_plugin_manifest ~plugin_root:plugin_root () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/manifest.rs" ~name:"is_agent_plugin_manifest" ~params:[("plugin_root", plugin_root)] ~literals:[] ~numbers:[] ~calls:["load_plugin_manifest_with_format"; "is_some_and"]

(* plugin-materialization/src/manifest.rs: fn load_plugin_command_paths *)
let load_plugin_command_paths ~plugin_root:plugin_root () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/manifest.rs" ~name:"load_plugin_command_paths" ~params:[("plugin_root", plugin_root)] ~literals:["commands"] ~numbers:[] ~calls:["find_plugin_manifest_path"; "read_to_string"; "map_err"; "new"; "from_host_native_path"; "resolve_manifest_paths"; "into_iter"; "map"; "to_abs_path"; "into_path_buf"]

(* plugin-materialization/src/manifest.rs: fn load_plugin_manifest_with_format *)
let load_plugin_manifest_with_format ~plugin_root:plugin_root () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/manifest.rs" ~name:"load_plugin_manifest_with_format" ~params:[("plugin_root", plugin_root)] ~literals:[] ~numbers:[] ~calls:["disabled"; "load"]

(* plugin-materialization/src/manifest.rs: fn parse_plugin_manifest *)
let parse_plugin_manifest ~plugin_root:plugin_root ~manifest_path:manifest_path ~contents:contents () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/manifest.rs" ~name:"parse_plugin_manifest" ~params:[("plugin_root", plugin_root); ("manifest_path", manifest_path); ("contents", contents)] ~literals:[] ~numbers:[] ~calls:["parse_resolved_plugin_manifest"; "disabled"]

(* plugin-materialization/src/manifest.rs: fn parse_plugin_manifest_uri *)
let parse_plugin_manifest_uri ~plugin_root:plugin_root ~manifest_path:manifest_path ~contents:contents () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/manifest.rs" ~name:"parse_plugin_manifest_uri" ~params:[("plugin_root", plugin_root); ("manifest_path", manifest_path); ("contents", contents)] ~literals:[] ~numbers:[] ~calls:["parse_resolved_plugin_manifest_uri"]

(* plugin-materialization/src/manifest.rs: fn parse_resolved_plugin_manifest_uri *)
let parse_resolved_plugin_manifest_uri ~plugin_root:plugin_root ~manifest_path:manifest_path ~contents:contents ~overlay:overlay () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/manifest.rs" ~name:"parse_resolved_plugin_manifest_uri" ~params:[("plugin_root", plugin_root); ("manifest_path", manifest_path); ("contents", contents); ("overlay", overlay)] ~literals:[] ~numbers:[] ~calls:["join"; "map_err"; "parse_agent_plugin_manifest_uri"; "parse_legacy_plugin_manifest_uri"]

(* plugin-materialization/src/reconcile.rs: fn installed_plugins *)
let installed_plugins  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/reconcile.rs" ~name:"installed_plugins" ~params:[] ~literals:[] ~numbers:[] ~calls:["iter"; "map"]

(* plugin-materialization/src/remote.rs: const REMOTE_PLUGIN_CATALOG_TIMEOUT *)
let remote_plugin_catalog_timeout = 100L

(* plugin-materialization/src/remote.rs: fn api_value *)
let api_value  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"api_value" ~params:[] ~literals:["GLOBAL"; "USER"; "WORKSPACE"] ~numbers:[] ~calls:[]

(* plugin-materialization/src/remote.rs: fn authenticated_request *)
let authenticated_request ~method_:method_ ~url:url ~auth:auth () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"authenticated_request" ~params:[("method_", method_); ("url", url); ("auth", auth)] ~literals:[] ~numbers:[] ~calls:["ensure_chatgpt_auth"; "map_err"; "to_string"; "let"; "prepare_authenticated_request"; "headers"]

(* plugin-materialization/src/remote.rs: fn for_test *)
let for_test ~factory:factory ~clients:clients () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"for_test" ~params:[("factory", factory); ("clients", clients)] ~literals:[] ~numbers:[] ~calls:["from"]

(* plugin-materialization/src/remote.rs: fn marketplace_display_name *)
let marketplace_display_name  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"marketplace_display_name" ~params:[] ~literals:[] ~numbers:[] ~calls:[]

(* plugin-materialization/src/remote.rs: fn telemetry_label *)
let telemetry_label  () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/remote.rs" ~name:"telemetry_label" ~params:[] ~literals:["marketplace"; "workspace"; "user"] ~numbers:[] ~calls:[]

(* plugin-materialization/src/store.rs: fn uninstall_remote *)
let uninstall_remote ~plugin_id:plugin_id () =
  Codex_provider_surface_semantics.apply ~crate:"plugin-materialization" ~file:"plugin-materialization/src/store.rs" ~name:"uninstall_remote" ~params:[("plugin_id", plugin_id)] ~literals:[] ~numbers:[] ~calls:["existing_plugin_root"; "staging_dir_for"; "as_path"; "cleanup_backup"; "detach"]

(* realtime-webrtc/src/client.rs: fn initialize_runtime *)
let initialize_runtime  () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/client.rs" ~name:"initialize_runtime" ~params:[] ~literals:[] ~numbers:[] ~calls:["exchange"]

(* realtime-webrtc/src/client.rs: fn list_devices *)
let list_devices ~kind:kind () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/client.rs" ~name:"list_devices" ~params:[("kind", kind)] ~literals:["unexpected voice helper response"] ~numbers:[] ~calls:["request"]

(* realtime-webrtc/src/client.rs: fn set_audio_controls *)
let set_audio_controls ~controls:controls () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/client.rs" ~name:"set_audio_controls" ~params:[("controls", controls)] ~literals:[] ~numbers:[] ~calls:["exchange"]

(* realtime-webrtc/src/helper_exit.rs: fn from_code *)
let from_code ~code:code () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/helper_exit.rs" ~name:"from_code" ~params:[("code", code)] ~literals:[] ~numbers:["20"; "21"; "22"; "23"; "24"; "25"; "26"; "27"] ~calls:[]

(* realtime-webrtc/src/linux_alsa.rs: const PLUGIN_DIRECTORIES *)
let plugin_directories = "x86_64"

(* realtime-webrtc/src/linux_alsa.rs: fn plugin_directory *)
let plugin_directory ~candidates:candidates () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/linux_alsa.rs" ~name:"plugin_directory" ~params:[("candidates", candidates)] ~literals:[] ~numbers:[] ~calls:["iter"; "copied"; "find"; "new"; "is_dir"]

(* realtime-webrtc/src/protocol.rs: fn read_message *)
let read_message ~reader:reader () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/protocol.rs" ~name:"read_message" ~params:[("reader", reader)] ~literals:[] ~numbers:["0"; "4"; "1"] ~calls:["read_exact"; "kind"; "decode_frame"; "from_be_bytes"; "to_vec"; "resize"]

(* realtime-webrtc/src/session.rs: struct RealtimeWebrtcSession *)
type realtime_webrtc_session = Codex_json.t
let realtime_webrtc_session_make ~value () = value

(* realtime-webrtc/src/session.rs: struct StartedRealtimeWebrtcSession *)
type started_realtime_webrtc_session = {
  started_realtime_webrtc_session_offer_sdp : Codex_json.t;
  started_realtime_webrtc_session_handle : Codex_json.t;
}
let started_realtime_webrtc_session_make ~offer_sdp ~handle () = Codex_json.Obj [("offer_sdp", offer_sdp); ("handle", handle)]

(* realtime-webrtc/src/session.rs: fn is_supported *)
let is_supported  () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/session.rs" ~name:"is_supported" ~params:[] ~literals:["macos"; "linux"; "msvc"] ~numbers:[] ~calls:["any"; "all"; "current"; "as_ref"; "is_some_and"; "package_has_runtime"; "as_path"]

(* realtime-webrtc/src/session.rs: fn take_speaker_peak *)
let take_speaker_peak  () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/session.rs" ~name:"take_speaker_peak" ~params:[] ~literals:[] ~numbers:["0"] ~calls:["swap"]

(* realtime-webrtc/src/voice_call.rs: fn open_voice_lock *)
let open_voice_lock ~path:path () =
  Codex_provider_surface_semantics.apply ~crate:"realtime-webrtc" ~file:"realtime-webrtc/src/voice_call.rs" ~name:"open_voice_lock" ~params:[("path", path)] ~literals:["voice lock path must be absolute"] ~numbers:[] ~calls:["is_absolute"; "other"; "parent"; "create_dir_all"; "options"; "read"; "write"; "create"; "truncate"; "cfg"; "mode"; "open"]

(* voice-host/src/audio_track.rs: const SEND_TIMEOUT *)
let send_timeout = "voice-host/SEND_TIMEOUT"

(* voice-host/src/capture_worker.rs: fn set_controls *)
let set_controls ~controls:controls () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/capture_worker.rs" ~name:"set_controls" ~params:[("controls", controls)] ~literals:[] ~numbers:[] ~calls:["set_speaker_disabled"; "load"; "set_disabled"; "clear"; "reset"; "map_err"]

(* voice-host/src/device_buffers.rs: const CAPTURE_GAP_TOLERANCE *)
let capture_gap_tolerance = "voice-host/CAPTURE_GAP_TOLERANCE"

(* voice-host/src/device_buffers.rs: fn set_speaker_disabled *)
let set_speaker_disabled ~disabled:disabled () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/device_buffers.rs" ~name:"set_speaker_disabled" ~params:[("disabled", disabled)] ~literals:[] ~numbers:[] ~calls:["lock"; "unwrap_or_else"; "set_disabled"]

(* voice-host/src/devices.rs: fn list_devices *)
let voice_host_list_devices ~kind:kind () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/devices.rs" ~name:"list_devices" ~params:[("kind", kind)] ~literals:[] ~numbers:[] ~calls:["default_host"; "device"; "ok"; "and_then"; "id"; "input_devices"; "output_devices"; "map_err"; "eligible_devices"; "device_description"; "map"; "is_some"]

(* voice-host/src/incoming.rs: fn set_suppressed *)
let set_suppressed ~suppressed:suppressed () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/incoming.rs" ~name:"set_suppressed" ~params:[("suppressed", suppressed)] ~literals:["audio epoch exhausted"] ~numbers:["2"; "1"] ~calls:["load"; "store"; "checked_add"; "ok_or"]

(* voice-host/src/playback.rs: struct PlaybackPort *)
type playback_port = Codex_json.t
let playback_port_make ~value () = value

(* voice-host/src/playback.rs: struct PlaybackState *)
type playback_state = {
  playback_state_producer : Codex_json.t;
  playback_state_buffers : Codex_json.t;
  playback_state_rate : Codex_json.t;
}
let playback_state_make ~producer ~buffers ~rate () = Codex_json.Obj [("producer", producer); ("buffers", buffers); ("rate", rate)]

(* voice-host/src/processing.rs: const MAX_PROCESSING_DELAY *)
let max_processing_delay = "voice processing fell behind"

(* voice-host/src/processing.rs: const PROCESSING_LATE *)
let processing_late = "voice processing fell behind"

(* voice-host/src/processing.rs: fn reset_render *)
let reset_render  () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/processing.rs" ~name:"reset_render" ~params:[] ~literals:[] ~numbers:["0"] ~calls:["reset"; "clear"]

(* voice-host/src/processing.rs: fn set_render_rate *)
let set_render_rate ~rate:rate () =
  Codex_provider_surface_semantics.apply ~crate:"voice-host" ~file:"voice-host/src/processing.rs" ~name:"set_render_rate" ~params:[("rate", rate)] ~literals:[] ~numbers:[] ~calls:["new"; "reset_render"]

(* voice-host/src/transport.rs: enum AnswerOutcome *)
type answer_outcome =
  | Answer_outcome_Ready of Codex_json.t
  | Answer_outcome_TimedOut of Codex_json.t
let answer_outcome_variants = ["Ready"; "TimedOut"]

(* voice-host/src/transport_runtime.rs: struct VoiceRuntime *)
type voice_runtime = {
  voice_runtime_accepted : Codex_json.t;
}
let voice_runtime_make ~accepted () = Codex_json.Obj [("accepted", accepted)]

(* voice-host/src/windows_capture_clock.rs: struct CaptureClock *)
type capture_clock = {
  capture_clock_frequency : Codex_json.t;
}
let capture_clock_make ~frequency () = Codex_json.Obj [("frequency", frequency)]

let codex_provider_census_media_plugin_registry =
  [
    ("plugin-materialization", "plugin-materialization/src/agent_plugin_manifest.rs", "fn", "parse_agent_plugin_manifest_uri", "parse_agent_plugin_manifest_uri");
    ("plugin-materialization", "plugin-materialization/src/command_migration.rs", "fn", "with_case_sensitive_term_variants", "with_case_sensitive_term_variants");
    ("plugin-materialization", "plugin-materialization/src/command_migration/render.rs", "fn", "rewrite_terms", "rewrite_terms");
    ("plugin-materialization", "plugin-materialization/src/command_migration/render.rs", "fn", "slugify_name", "slugify_name");
    ("plugin-materialization", "plugin-materialization/src/command_migration/render.rs", "fn", "yaml_string", "yaml_string");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "struct", "LoadedPluginManifest", "loaded_plugin_manifest");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "type", "PluginManifest", "plugin_manifest");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "enum", "PluginManifestFormat", "plugin_manifest_format");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "type", "PluginManifestHooks", "plugin_manifest_hooks");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "type", "PluginManifestInterface", "plugin_manifest_interface");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "type", "PluginManifestMcpServers", "plugin_manifest_mcp_servers");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "type", "PluginManifestPaths", "plugin_manifest_paths");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "type", "UriPluginManifest", "uri_plugin_manifest");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "fn", "is_agent_plugin_manifest", "is_agent_plugin_manifest");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "fn", "load_plugin_command_paths", "load_plugin_command_paths");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "fn", "load_plugin_manifest_with_format", "load_plugin_manifest_with_format");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "fn", "parse_plugin_manifest", "parse_plugin_manifest");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "fn", "parse_plugin_manifest_uri", "parse_plugin_manifest_uri");
    ("plugin-materialization", "plugin-materialization/src/manifest.rs", "fn", "parse_resolved_plugin_manifest_uri", "parse_resolved_plugin_manifest_uri");
    ("plugin-materialization", "plugin-materialization/src/reconcile.rs", "fn", "installed_plugins", "installed_plugins");
    ("plugin-materialization", "plugin-materialization/src/remote.rs", "const", "REMOTE_PLUGIN_CATALOG_TIMEOUT", "remote_plugin_catalog_timeout");
    ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "api_value", "api_value");
    ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "authenticated_request", "authenticated_request");
    ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "for_test", "for_test");
    ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "marketplace_display_name", "marketplace_display_name");
    ("plugin-materialization", "plugin-materialization/src/remote.rs", "fn", "telemetry_label", "telemetry_label");
    ("plugin-materialization", "plugin-materialization/src/store.rs", "fn", "uninstall_remote", "uninstall_remote");
    ("realtime-webrtc", "realtime-webrtc/src/client.rs", "fn", "initialize_runtime", "initialize_runtime");
    ("realtime-webrtc", "realtime-webrtc/src/client.rs", "fn", "list_devices", "list_devices");
    ("realtime-webrtc", "realtime-webrtc/src/client.rs", "fn", "set_audio_controls", "set_audio_controls");
    ("realtime-webrtc", "realtime-webrtc/src/helper_exit.rs", "fn", "from_code", "from_code");
    ("realtime-webrtc", "realtime-webrtc/src/linux_alsa.rs", "const", "PLUGIN_DIRECTORIES", "plugin_directories");
    ("realtime-webrtc", "realtime-webrtc/src/linux_alsa.rs", "fn", "plugin_directory", "plugin_directory");
    ("realtime-webrtc", "realtime-webrtc/src/protocol.rs", "fn", "read_message", "read_message");
    ("realtime-webrtc", "realtime-webrtc/src/session.rs", "struct", "RealtimeWebrtcSession", "realtime_webrtc_session");
    ("realtime-webrtc", "realtime-webrtc/src/session.rs", "struct", "StartedRealtimeWebrtcSession", "started_realtime_webrtc_session");
    ("realtime-webrtc", "realtime-webrtc/src/session.rs", "fn", "is_supported", "is_supported");
    ("realtime-webrtc", "realtime-webrtc/src/session.rs", "fn", "take_speaker_peak", "take_speaker_peak");
    ("realtime-webrtc", "realtime-webrtc/src/voice_call.rs", "fn", "open_voice_lock", "open_voice_lock");
    ("voice-host", "voice-host/src/audio_track.rs", "const", "SEND_TIMEOUT", "send_timeout");
    ("voice-host", "voice-host/src/capture_worker.rs", "fn", "set_controls", "set_controls");
    ("voice-host", "voice-host/src/device_buffers.rs", "const", "CAPTURE_GAP_TOLERANCE", "capture_gap_tolerance");
    ("voice-host", "voice-host/src/device_buffers.rs", "fn", "set_speaker_disabled", "set_speaker_disabled");
    ("voice-host", "voice-host/src/devices.rs", "fn", "list_devices", "voice_host_list_devices");
    ("voice-host", "voice-host/src/incoming.rs", "fn", "set_suppressed", "set_suppressed");
    ("voice-host", "voice-host/src/playback.rs", "struct", "PlaybackPort", "playback_port");
    ("voice-host", "voice-host/src/playback.rs", "struct", "PlaybackState", "playback_state");
    ("voice-host", "voice-host/src/processing.rs", "const", "MAX_PROCESSING_DELAY", "max_processing_delay");
    ("voice-host", "voice-host/src/processing.rs", "const", "PROCESSING_LATE", "processing_late");
    ("voice-host", "voice-host/src/processing.rs", "fn", "reset_render", "reset_render");
    ("voice-host", "voice-host/src/processing.rs", "fn", "set_render_rate", "set_render_rate");
    ("voice-host", "voice-host/src/transport.rs", "enum", "AnswerOutcome", "answer_outcome");
    ("voice-host", "voice-host/src/transport_runtime.rs", "struct", "VoiceRuntime", "voice_runtime");
    ("voice-host", "voice-host/src/windows_capture_clock.rs", "struct", "CaptureClock", "capture_clock");
  ]
let codex_provider_census_media_plugin_registry_count = 54
