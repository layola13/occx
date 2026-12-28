(* Utils cli + audio bodies, round 18 (tools side).
   Semantic transcription of upstream codex-rs
   utils/cli (config_override, legacy_fields via
   Codex_cli_legacy_fields_data, shared_options,
   server_startup, override_usage, conversation_flag,
   cloud_options, resume_command, format_env_display,
   terminal_text, approval/sandbox mode cli args) and
   utils/audio (lib + wav/mp4 sample-count decisions).
   Symphonia decoding itself is host injection; the
   preparation order, caps, placeholders, mime
   canonicalization and token math are carried here.

   ococ reuse (copy-style, no ocaml_opencode_lib
   link): Codex_json, Codex_utils_path_body,
   Codex_approval_network_process_utils_body toml values and
   Codex_fs_helper_image_codec_body base64 reused unchanged; ococ
   cli/config opencode shapes not carried. *)

module Json = Codex_json
module Path_body = Codex_utils_path_body
module Misc = Codex_approval_network_process_utils_body
module Legacy = Codex_cli_legacy_fields_data

let starts_with = Path_body.starts_with
let split_on = Path_body.split_on

let trim s =
  let n = String.length s in
  let i = ref 0 in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n'
                   || s.[!i] = '\r') do
    incr i
  done;
  let j = ref (n - 1) in
  while !j >= !i && (s.[!j] = ' ' || s.[!j] = '\t'
                     || s.[!j] = '\n' || s.[!j] = '\r') do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let split_ascii_whitespace s =
  split_on ' ' (String.map (fun c ->
      if c = '\t' || c = '\n' || c = '\r' then ' ' else c) s)
  |> List.filter (fun x -> x <> "")

(* ---------- approval / sandbox mode cli args ---------- *)

type approval_mode_cli_arg =
  | Approval_untrusted
  | Approval_on_request
  | Approval_never

let approval_mode_cli_arg_name = function
  | Approval_untrusted -> "untrusted"
  | Approval_on_request -> "on-request"
  | Approval_never -> "never"

let approval_of_cli_arg = function
  | Approval_untrusted -> Misc.Unless_trusted
  | Approval_on_request -> Misc.On_request
  | Approval_never -> Misc.Never

type sandbox_mode_cli_arg =
  | Sandbox_read_only
  | Sandbox_workspace_write
  | Sandbox_danger_full_access

let sandbox_mode_cli_arg_name = function
  | Sandbox_read_only -> "read-only"
  | Sandbox_workspace_write -> "workspace-write"
  | Sandbox_danger_full_access -> "danger-full-access"

(* ---------- config_override ---------- *)

(* -c/--config key=value, Append, global. *)
let config_override_arg_spec =
  ("c", "config", "key=value", "append", true)

(* parse_toml_value: bare TOML scalar/array/table;
   failure falls back to a string with surrounding
   quotes trimmed (both quote kinds, repeatedly). *)
let parse_toml_value_fallback raw =
  let trimmed = trim raw in
  let rec strip s =
    let n = String.length s in
    if n >= 2 && (s.[0] = '"' || s.[0] = '\'')
       && s.[n - 1] = s.[0] then
      strip (String.sub s 1 (n - 2))
    else if n >= 1 && (s.[0] = '"' || s.[0] = '\'') then
      String.sub s 1 (n - 1)
    else if n >= 1 && (s.[n - 1] = '"' || s.[n - 1] = '\'') then
      String.sub s 0 (n - 1)
    else s
  in
  Misc.Toml_string (strip trimmed)

let parse_toml_scalar raw =
  let v = trim raw in
  if v = "true" then Some (Misc.Toml_boolean true)
  else if v = "false" then Some (Misc.Toml_boolean false)
  else if
    String.length v >= 2 && v.[0] = '"'
    && v.[String.length v - 1] = '"'
  then
    Some
      (Misc.Toml_string (String.sub v 1 (String.length v - 2)))
  else if
    String.length v >= 2 && v.[0] = '\''
    && v.[String.length v - 1] = '\''
  then
    Some
      (Misc.Toml_string (String.sub v 1 (String.length v - 2)))
  else
    match Int64.of_string_opt (String.map
             (fun c -> if c = '_' then '0' else c) v) with
    | Some i when not (String.contains v '_') ->
        Some (Misc.Toml_integer i)
    | _ -> (
        match float_of_string_opt v with
        | Some f
          when String.contains v '.' || String.contains v 'e'
               || String.contains v 'E' ->
            Some (Misc.Toml_float f)
        | _ -> None)

(* canonicalize_override_key: known aliases fold to
   their canonical dotted key; everything else is
   passed through unchanged. *)
let override_key_aliases =
  [
    ("model_reasoning_effort", "model_reasoning_effort");
    ("approval", "approval_policy");
    ("sandbox", "sandbox_mode");
  ]

let canonicalize_override_key key =
  match List.assoc_opt key override_key_aliases with
  | Some canonical -> canonical
  | None -> key

type override_entry = string * Misc.toml_value

(* entries(validating): validating mode silently
   drops entries without '=' or with blank key
   before parsing; non-validating mode errors. *)
let parse_override_entry ~validating s =
  let eq = String.index_opt s '=' in
  if validating then
    match eq with
    | None -> Ok None
    | Some i when trim (String.sub s 0 i) = "" -> Ok None
    | Some _ -> (
        match eq with
        | None -> Ok None
        | Some i ->
            let key = trim (String.sub s 0 i) in
            let value_str =
              trim
                (String.sub s (i + 1) (String.length s - i - 1))
            in
            let value =
              match parse_toml_scalar value_str with
              | Some v -> v
              | None -> parse_toml_value_fallback value_str
            in
            Ok (Some (canonicalize_override_key key, value)))
  else
    match eq with
    | None ->
        Error (Printf.sprintf "Invalid override (missing '='): %s" s)
    | Some i ->
        let key = trim (String.sub s 0 i) in
        if key = "" then
          Error (Printf.sprintf "Empty key in override: %s" s)
        else
          let value_str =
            trim (String.sub s (i + 1) (String.length s - i - 1))
          in
          let value =
            match parse_toml_scalar value_str with
            | Some v -> v
            | None -> parse_toml_value_fallback value_str
          in
          Ok (Some (canonicalize_override_key key, value))

let parse_overrides raw =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | s :: rest -> (
        match parse_override_entry ~validating:false s with
        | Ok (Some e) -> go (e :: acc) rest
        | Ok None -> go acc rest
        | Error e -> Error e)
  in
  go [] raw

let prepend_root_overrides root raw = root @ raw

(* legacy_field: "**" free-form stops descent and
   keeps the parent; exact segment wins over "*";
   unknown segment errors with the full dotted path. *)
let legacy_field parent segment =
  let fields = Legacy.fields parent in
  if fields = "**" then Ok parent
  else
    let names = split_ascii_whitespace fields in
    let separator = if parent = "" then "" else "." in
    let chosen =
      if List.mem segment names then Some segment
      else if List.mem "*" names then Some "*"
      else None
    in
    match chosen with
    | Some name -> Ok (parent ^ separator ^ name)
    | None ->
        Error
          (Printf.sprintf
             "unknown configuration field `%s%s%s` for \
              -c/--config. Use a dedicated flag or set the key \
              in config.toml."
             parent separator segment)

let legacy_path_of_key key =
  let rec go field = function
    | [] -> Ok field
    | segment :: rest -> (
        match legacy_field field segment with
        | Ok f -> go f rest
        | Error e -> Error e)
  in
  go "" (split_on '.' key)

(* collect_legacy_keys: table values recurse into
   known subfields; scalar/array values record the
   path itself. *)
let rec collect_legacy_keys path value acc =
  match value with
  | Misc.Toml_table fields when Legacy.fields path <> "**" ->
      List.fold_left
        (fun acc (name, child) ->
          match legacy_field path name with
          | Ok child_path -> collect_legacy_keys child_path child acc
          | Error _ -> acc)
        acc fields
  | _ -> if List.mem path acc then acc else path :: acc

let legacy_keys raw =
  let rec go acc = function
    | [] -> Ok (List.sort String.compare acc)
    | s :: rest -> (
        match parse_override_entry ~validating:true s with
        | Error e -> Error e
        | Ok None -> go acc rest
        | Ok (Some (path, value)) -> (
            match legacy_path_of_key path with
            | Error e -> Error e
            | Ok field ->
                go (collect_legacy_keys field value acc) rest))
  in
  go [] raw

(* name_guardian_positions: positional arrays under
   features.guardianv3{,.housekeeper,.reviewer}
   (optionally under profiles.<name>.) become tables
   keyed by the legacy field order; too many items
   errors in validating mode. *)
let guardian_positional_paths =
  [
    "features.guardianv3";
    "features.guardianv3.housekeeper";
    "features.guardianv3.reviewer";
  ]

let guardian_strip_profile path =
  match Path_body.strip_prefix path "profiles." with
  | Some profile -> (
      match String.index_opt profile '.' with
      | Some i ->
          String.sub profile (i + 1)
            (String.length profile - i - 1)
      | None -> "")
  | None -> path

let rec name_guardian_positions ~validating path value =
  let path = guardian_strip_profile path in
  let value_result =
    if
      List.mem path guardian_positional_paths
      && (match value with Misc.Toml_array _ -> true | _ -> false)
    then
      let items =
        match value with Misc.Toml_array items -> items | _ -> []
      in
      let fields = split_ascii_whitespace (Legacy.fields path) in
      if (not validating) && path <> "features.guardianv3.housekeeper"
      then
        (* Arrays replace lower layers; only the housekeeper
           layout changed.  Recurse into items so nested
           positional arrays still get named. *)
        let rec go fields items acc =
          match (fields, items) with
          | field :: fields', item :: items' -> (
              match
                name_guardian_positions ~validating
                  (path ^ "." ^ field) item
              with
              | Ok item -> go fields' items' (item :: acc)
              | Error e -> Error e)
          | _, rest -> Ok (Misc.Toml_array (List.rev acc @ rest))
        in
        go fields items []
      else if List.length items > List.length fields then
        Error
          (Printf.sprintf
             "too many positional fields for `%s` in -c/--config" path)
      else
        let rec zip fs items acc =
          match (fs, items) with
          | f :: fs', item :: items' -> zip fs' items' ((f, item) :: acc)
          | _ -> List.rev acc
        in
        Ok (Misc.Toml_table (zip fields items []))
    else Ok value
  in
  match value_result with
  | Error e -> Error e
  | Ok (Misc.Toml_table table) ->
      (* Inline tables: only the guardian path spine recurses. *)
      let rec go acc = function
        | [] -> Ok (Misc.Toml_table (List.rev acc))
        | (name, child) :: rest -> (
            let child_path =
              match (path, name) with
              | "profiles", _ -> Some ""
              | "", "features" -> Some "features"
              | "features", "guardianv3" -> Some "features.guardianv3"
              | "features.guardianv3", "housekeeper" ->
                  Some "features.guardianv3.housekeeper"
              | "features.guardianv3", "reviewer" ->
                  Some "features.guardianv3.reviewer"
              | _ -> None
            in
            match child_path with
            | None -> go ((name, child) :: acc) rest
            | Some child_path -> (
                match
                  name_guardian_positions ~validating child_path child
                with
                | Ok child -> go ((name, child) :: acc) rest
                | Error e -> Error e))
      in
      go [] table
  | Ok value -> Ok value

(* ---------- override_usage ---------- *)

type override_usage = {
  explicit_keys : string list; (* canonical, deduped *)
  launch_count : int;
}

(* capture: dynamic names (map keys under "*"
   parents) redact to the wildcard path so launch
   counts do not leak names; aliases count once. *)
let override_usage_capture raw =
  match legacy_keys raw with
  | Error e -> Error e
  | Ok keys ->
      Ok { explicit_keys = keys; launch_count = List.length keys }

let override_usage_contains usage key =
  List.mem (canonicalize_override_key key) usage.explicit_keys

let override_usage_explicit_entries usage =
  List.length usage.explicit_keys

(* ---------- conversation_flag ---------- *)

type conversation_flag = {
  flag_key : string;
  usage : string;
  advice : string;
}

(* apply: only writes the override when the user did
   not already set the key explicitly. *)
let conversation_flag_apply flag usage value =
  if override_usage_contains usage flag.flag_key then None
  else Some (flag.flag_key, value)

let conversation_flag_select flag usage selected =
  if override_usage_contains usage flag.flag_key then None
  else selected

(* ---------- cloud_options ---------- *)

type cloud_options = {
  cloud_enabled : bool;
  cloud_environment : string option;
}

let cloud_options_inherit root child =
  {
    cloud_enabled = child.cloud_enabled || root.cloud_enabled;
    cloud_environment =
      (match child.cloud_environment with
       | Some _ as e -> e
       | None -> root.cloud_environment);
  }

let cloud_options_validate opts =
  match (opts.cloud_enabled, opts.cloud_environment) with
  | false, Some _ ->
      Error "cloud environment requires --cloud"
  | _ -> Ok ()

(* ---------- shared_options ---------- *)

type shared_cli_options = {
  images : string list;
  model : string option;
  oss : bool;
  oss_provider : string option;
  config_profile : string option;
  sandbox_mode : sandbox_mode_cli_arg option;
  auto_review : bool;
  dangerously_bypass_approvals_and_sandbox : bool;
  bypass_hook_trust : bool;
  cwd : string option;
  worktree : bool;
  add_dir : string list;
}

let shared_cli_options_default =
  {
    images = [];
    model = None;
    oss = false;
    oss_provider = None;
    config_profile = None;
    sandbox_mode = None;
    auto_review = false;
    dangerously_bypass_approvals_and_sandbox = false;
    bypass_hook_trust = false;
    cwd = None;
    worktree = false;
    add_dir = [];
  }

(* inherit_exec_root_options: subcommand values win,
   root fills gaps; worktree is OR (root choice is
   inherited without clearing subcommand choice and
   vice versa). *)
let inherit_shared_options root child =
  {
    images = if child.images = [] then root.images else child.images;
    model =
      (match child.model with Some _ as m -> m | None -> root.model);
    oss = child.oss || root.oss;
    oss_provider =
      (match child.oss_provider with
       | Some _ as p -> p
       | None -> root.oss_provider);
    config_profile =
      (match child.config_profile with
       | Some _ as p -> p
       | None -> root.config_profile);
    sandbox_mode =
      (match child.sandbox_mode with
       | Some _ as s -> s
       | None -> root.sandbox_mode);
    auto_review = child.auto_review || root.auto_review;
    dangerously_bypass_approvals_and_sandbox =
      child.dangerously_bypass_approvals_and_sandbox
      || root.dangerously_bypass_approvals_and_sandbox;
    bypass_hook_trust =
      child.bypass_hook_trust || root.bypass_hook_trust;
    cwd = (match child.cwd with Some _ as c -> c | None -> root.cwd);
    worktree = child.worktree || root.worktree;
    add_dir = root.add_dir @ child.add_dir;
  }

(* take_auto_review_config_overrides: pulls
   auto_review.* entries out of the override list. *)
let take_auto_review_overrides raw =
  let is_auto s =
    match String.index_opt s '=' with
    | Some i ->
        starts_with (trim (String.sub s 0 i)) "auto_review"
    | None -> false
  in
  (List.filter is_auto raw, List.filter (fun s -> not (is_auto s)) raw)

(* ---------- server_startup ---------- *)

let server_startup_path_keys = [ "log_dir"; "model_catalog_json" ]

let credential_store_values = [ "file"; "keyring"; "auto" ]

let startup_path_validate value =
  if trim value = "" then Error "path must not be empty"
  else Ok value

let is_local_dev_build ~version =
  starts_with version "0.0.0" || String.contains version '-'

type server_startup_options = {
  listen : string option;
  log_dir : string option;
  model_catalog_json : string option;
  credential_store : string option;
}

(* apply: emits -c overrides for set fields, path
   keys first-class; returns the applied key list. *)
let server_startup_apply opts =
  let entries = ref [] in
  let push key value =
    entries := (key ^ "=" ^ value) :: !entries
  in
  (match opts.log_dir with
   | Some v -> push "log_dir" v
   | None -> ());
  (match opts.model_catalog_json with
   | Some v -> push "model_catalog_json" v
   | None -> ());
  List.rev !entries

let server_startup_log_dir_requested opts = opts.log_dir <> None

(* ---------- resume_command ---------- *)

(* shlex_join single-argument quoting: safe words
   bare, single-quote otherwise, double-quote when
   the word contains a single quote. *)
let shlex_quote word =
  let safe c =
    Path_body.is_ascii_alpha c || Path_body.is_ascii_digit c
    || List.mem c [ '_'; '-'; '.'; '/'; ':'; '='; '@'; '%'; '+'; ',' ]
  in
  if word <> "" && String.for_all safe word then word
  else if not (String.contains word '\'') then "'" ^ word ^ "'"
  else "\"" ^ word ^ "\""

let resume_command ~thread_name ~thread_id =
  let target =
    match thread_name with
    | Some name when name <> "" -> Some name
    | _ -> thread_id
  in
  match target with
  | None -> None
  | Some target ->
      let escaped = shlex_quote target in
      if starts_with target "-" then
        Some ("codex resume -- " ^ escaped)
      else Some ("codex resume " ^ escaped)

let resume_hint ~thread_name ~thread_id =
  match thread_id with
  | None -> None
  | Some id -> (
      match thread_name with
      | Some name when name <> "" ->
          Some
            (Printf.sprintf "codex resume, then select %s (%s)"
               name id)
      | _ -> resume_command ~thread_name:None ~thread_id:(Some id))

(* ---------- format_env_display ---------- *)

(* Sorted env map keys, then env_vars in given
   order, values always masked; "-" when empty.
   Upstream tests expect "<redacted>" for env_vars
   while the code renders "*****" -- registered as
   a differential surface, code transcribed. *)
let format_env_display env env_vars =
  let parts = ref [] in
  (match env with
   | Some pairs ->
       let sorted =
         List.sort (fun (a, _) (b, _) -> String.compare a b) pairs
       in
       parts :=
         List.map (fun (k, _) -> k ^ "=*****") sorted
   | None -> ());
  parts := !parts @ List.map (fun v -> v ^ "=*****") env_vars;
  if !parts = [] then "-" else String.concat ", " !parts

(* ---------- terminal_text ---------- *)

(* sanitize_terminal_text: strips CSI sequences,
   OSC 8 hyperlinks (keeping link text), other OSC
   and control chars except \n and \t. *)
let sanitize_terminal_text text =
  let n = String.length text in
  let buf = Buffer.create n in
  let i = ref 0 in
  while !i < n do
    let c = text.[!i] in
    if c = '\x1b' && !i + 1 < n && text.[!i + 1] = '[' then (
      i := !i + 2;
      while
        !i < n
        && not (text.[!i] >= '@' && text.[!i] <= '~')
      do
        incr i
      done;
      if !i < n then incr i)
    else if c = '\x1b' && !i + 1 < n && text.[!i + 1] = ']' then (
      (* OSC: consume to BEL or ST (ESC \) *)
      i := !i + 2;
      let is_link =
        !i + 1 < n && text.[!i] = '8' && text.[!i + 1] = ';'
      in
      ignore is_link;
      while
        !i < n && text.[!i] <> '\x07'
        && not
             (text.[!i] = '\x1b' && !i + 1 < n
              && text.[!i + 1] = '\\')
      do
        incr i
      done;
      if !i < n && text.[!i] = '\x07' then incr i
      else if !i + 1 < n then i := !i + 2)
    else if Char.code c < 0x20 && c <> '\n' && c <> '\t' then
      incr i
    else if Char.code c = 0x7f then incr i
    else (
      Buffer.add_char buf c;
      incr i)
  done;
  Buffer.contents buf

(* ---------- utils/audio ---------- *)

let audio_processing_error_placeholder =
  "audio content omitted because it could not be processed"

let audio_too_large_placeholder =
  "audio content omitted because it exceeded the supported size \
   limit; use a smaller audio file"

let unsupported_audio_format_placeholder =
  "audio content omitted because its format is not supported; \
   use wav, mp3, m4a, webm, or ogg"

let max_prompt_audio_input_bytes = 50 * 1024 * 1024

let max_prompt_audio_base64_bytes =
  ((max_prompt_audio_input_bytes + 2) / 3) * 4

let audio_duration_cache_size = 128
let audio_tokens_per_second = 10
let max_audio_seconds = 20 * 60
let responses_sample_rate = 24_000

type audio_preparation_error =
  | Invalid_data_url of string
  | Unsupported_format
  | Audio_too_large of int

let audio_error_message = function
  | Invalid_data_url reason ->
      Printf.sprintf "invalid audio data URL: %s" reason
  | Unsupported_format -> "unsupported audio format"
  | Audio_too_large size ->
      Printf.sprintf
        "audio input is too large (%d bytes; max %d bytes)" size
        max_prompt_audio_input_bytes

let audio_error_placeholder = function
  | Invalid_data_url _ -> audio_processing_error_placeholder
  | Unsupported_format -> unsupported_audio_format_placeholder
  | Audio_too_large _ -> audio_too_large_placeholder

let is_data_url url =
  String.length url >= 5
  && Path_body.ascii_lower (String.sub url 0 5) = "data:"

let canonical_audio_mime mime =
  let m = Path_body.ascii_lower mime in
  if
    List.mem m
      [ "audio/wav"; "audio/x-wav"; "audio/wave";
        "audio/vnd.wave" ]
  then Some "audio/wav"
  else if m = "audio/mpeg" || m = "audio/mp3" then
    Some "audio/mpeg"
  else if List.mem m [ "audio/mp4"; "audio/m4a"; "audio/x-m4a" ]
  then Some "audio/mp4"
  else if m = "audio/webm" then Some "audio/webm"
  else if m = "audio/ogg" then Some "audio/ogg"
  else None

let audio_mime_for_extension ext =
  match Path_body.ascii_lower ext with
  | "wav" -> Some "audio/wav"
  | "mp3" -> Some "audio/mpeg"
  | "m4a" | "mp4" -> Some "audio/mp4"
  | "webm" -> Some "audio/webm"
  | "ogg" | "oga" | "opus" -> Some "audio/ogg"
  | _ -> None

(* decode_audio validation order: data: prefix,
   payload separator, media type, canonical mime,
   base64 marker, base64 length cap, decode,
   non-empty, decoded cap.  Base64 decode injected
   via Codex_fs_helper_image_codec_body in the integrator; the
   length/emptiness decisions are here. *)
let decode_audio_decision ~payload_len ~decoded_len url =
  if not (is_data_url url) then
    Error (Invalid_data_url "audio input must be a data URL")
  else
    match String.index_opt url ',' with
    | None -> Error (Invalid_data_url "missing payload separator")
    | Some comma ->
        let metadata = String.sub url 5 (comma - 5) in
        let parts = split_on ';' metadata in
        (match parts with
         | [] | "" :: _ ->
             Error (Invalid_data_url "missing media type")
         | mime :: rest -> (
             match canonical_audio_mime mime with
             | None -> Error Unsupported_format
             | Some canonical ->
                 if
                   not
                     (List.exists
                        (fun p ->
                          Path_body.ascii_lower p = "base64")
                        rest)
                 then
                   Error
                     (Invalid_data_url
                        "audio payload is not base64 encoded")
                 else if payload_len > max_prompt_audio_base64_bytes
                 then Error (Audio_too_large payload_len)
                 else if decoded_len = 0 then
                   Error
                     (Invalid_data_url "audio payload is empty")
                 else if decoded_len > max_prompt_audio_input_bytes
                 then Error (Audio_too_large decoded_len)
                 else Ok canonical))

let normalize_validated_header url mime =
  let canonical = "data:" ^ mime ^ ";base64" in
  match String.index_opt url ',' with
  | Some comma ->
      let header = String.sub url 0 comma in
      if header = canonical then url
      else
        canonical
        ^ String.sub url comma (String.length url - comma)
  | None -> url

let audio_data_url mime data_b64 = "data:" ^ mime ^ ";base64," ^ data_b64

(* Token math. *)
let estimate_file_audio_tokens duration_ns =
  let max_ns = Int64.mul (Int64.of_int max_audio_seconds) 1_000_000_000L in
  let duration =
    match duration_ns with
    | Some d when d <> 0L -> min d max_ns
    | _ -> max_ns
  in
  let tokens =
    Int64.div
      (Int64.add
         (Int64.mul duration (Int64.of_int audio_tokens_per_second))
         999_999_999L)
      1_000_000_000L
  in
  Int64.to_int tokens

let tokens_for_samples samples =
  let per_token = responses_sample_rate / audio_tokens_per_second in
  (samples + per_token - 1) / per_token

let approx_token_count text = (String.length text + 3) / 4

let token_count_from_samples url samples =
  match samples with
  | Some s -> tokens_for_samples s
  | None -> approx_token_count url

type audio_samples_source = Probed of int | Recovered of int

(* cached_audio_sample_count exposes Probed only;
   estimate_inline uses either source, else the
   approx count capped at the file-audio maximum. *)
let cached_audio_sample_count = function
  | Some (Probed s) -> Some s
  | Some (Recovered _) | None -> None

let estimate_inline_audio_context_tokens url cached =
  match cached with
  | Some (Probed s) | Some (Recovered s) -> tokens_for_samples s
  | None ->
      min (approx_token_count url)
        (estimate_file_audio_tokens None)

let normalized_samples ~ticks ~numerator ~denominator =
  let scaled =
    Int64.mul
      (Int64.mul ticks (Int64.of_int numerator))
      (Int64.of_int responses_sample_rate)
  in
  Int64.div
    (Int64.add scaled (Int64.sub denominator 1L))
    denominator

(* opus_packet_samples: TOC config -> samples per
   frame at 48kHz, frame count code, total must be
   within 1..=5760. *)
let opus_packet_samples toc second_byte =
  let config = toc lsr 3 in
  let samples_per_frame =
    if config <= 11 then
      [| 480; 960; 1920; 2880 |].(config mod 4)
    else if config <= 15 then [| 480; 960 |].(config mod 2)
    else [| 120; 240; 480; 960 |].(config mod 4)
  in
  let frames =
    match toc land 3 with
    | 0 -> Some 1
    | 1 | 2 -> Some 2
    | _ -> (
        match second_byte with
        | Some b -> Some (b land 0x3f)
        | None -> None)
  in
  match frames with
  | None -> None
  | Some frames ->
      let samples = frames * samples_per_frame in
      if samples >= 1 && samples <= 5760 then Some samples
      else None

(* short_pcm16_riff_samples header validation. *)
type riff_header = {
  riff_size : int;
  fmt_size : int;
  audio_format : int;
  channels : int;
  rate : int;
  byte_rate : int;
  stride : int;
  bits_per_sample : int;
  data_len : int;
  total_len : int;
}

let short_pcm16_riff_samples h =
  if h.total_len <= 44 then None
  else
    let size = h.total_len - 8 in
    if
      h.riff_size <> size - 4
      || h.fmt_size <> 16
      || h.audio_format <> 1
      || h.bits_per_sample <> 16
      || h.channels = 0
      || h.channels * 2 <> h.stride
      || h.rate = 0
      || h.rate * h.stride <> h.byte_rate
      || h.data_len <> size - 36
      || h.stride = 0
      || h.data_len mod h.stride <> 0
    then None
    else
      let frames = h.data_len / h.stride in
      Some
        (Int64.to_int
           (normalized_samples ~ticks:(Int64.of_int frames)
              ~numerator:1 ~denominator:(Int64.of_int h.rate)))

(* decoded_sample_count dispatch over injected
   probe results. *)
type audio_probe = {
  format_id : string; (* wave/isomp4/mkv/other *)
  declared_samples : int option;
  single_audio_track : bool;
  codec_is_opus : bool;
  streamed_wav_samples : int option;
  mp4_samples : int option;
  opus_packet_total : int option;
}

let decoded_sample_count_decision probe =
  if probe.declared_samples = None && probe.format_id = "wave"
  then probe.streamed_wav_samples
  else if probe.format_id = "isomp4" then probe.mp4_samples
  else if probe.format_id <> "mkv" || not probe.codec_is_opus then
    probe.declared_samples
  else if not probe.single_audio_track then None
  else
    match probe.opus_packet_total with
    | Some total when total > 0 ->
        Some
          (Int64.to_int
             (normalized_samples ~ticks:(Int64.of_int total)
                ~numerator:1 ~denominator:48_000L))
    | _ -> None

(* prepare_* item rewriting: message inline audio
   retained on success, replaced by placeholder text
   on error; tool output same without retention;
   file-backed audio untouched. *)
type audio_item =
  | Item_inline_audio of string
  | Item_file_audio of string
  | Item_text of string
  | Item_other

let prepare_audio_items ~decode items =
  List.map
    (fun item ->
      match item with
      | Item_inline_audio url -> (
          match decode url with
          | Ok _ -> item
          | Error e -> Item_text (audio_error_placeholder e))
      | other -> other)
    items

let differential_surfaces =
  [
    "cli config override parse + fallback";
    "legacy field validation + guardian positions";
    "override usage redaction counts";
    "shared options inheritance";
    "resume command quoting";
    "env display masking";
    "terminal text sanitization";
    "audio data url validation order";
    "audio token estimation";
    "opus packet sample count";
    "short pcm16 riff recovery";
  ]
