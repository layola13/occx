(* Completeness deepening round 31 (appserver round 30 dispatch):
   executable semantic transcription of the decision core behind
   the 41 blocked app-server/tests/suite/v2/imagegen_extension.rs
   census entries and the 9 blocked
   app-server/tests/suite/v2/git_attribution.rs census entries.

   Upstream sources (openai/codex 52baeae):
   - ext/image-generation/src/{tool,artifact,backend,extension,lib}.rs
   - ext/items/src/image_generation.rs
   - config/src/{types,config_toml}.rs (ImageGenerationSettings,
     ImageGenerationStorage), core/src/config/mod.rs (settings
     derivation), app-server/src/extensions.rs (save-root choice)
   - ext/git-attribution/src/{lib,policy,world_state}.rs
   - backend-client/src/client.rs (runtime auth by destination)

   Live Images API calls, attachment-store upload, executor
   filesystem writes, rollout persistence, settings fetch and
   runtime-agent registration stay behind these decisions.
   ococ overlap (JSON framing, SHA-256 shape) is registered only;
   no ococ code is linked or copied. *)

let transcribed_modules =
  [
    "ext/image-generation/src/tool.rs";
    "ext/image-generation/src/artifact.rs";
    "ext/image-generation/src/backend.rs";
    "ext/image-generation/src/extension.rs";
    "ext/items/src/image_generation.rs";
    "config/src/types.rs";
    "config/src/config_toml.rs";
    "core/src/config/mod.rs";
    "app-server/src/extensions.rs";
    "ext/git-attribution/src/lib.rs";
    "ext/git-attribution/src/policy.rs";
    "ext/git-attribution/src/world_state.rs";
    "backend-client/src/client.rs";
  ]

let contains_sub haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i =
    if i + ln > lh then false
    else if String.sub haystack i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let starts_with prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let trim = String.trim

let count_sub haystack needle =
  let lh = String.length haystack and ln = String.length needle in
  let rec go i acc =
    if i + ln > lh then acc
    else if String.sub haystack i ln = needle then go (i + ln) (acc + 1)
    else go (i + 1) acc
  in
  if ln = 0 then 0 else go 0 0

(* ---- tool identity and settings derivation ------------------------ *)

let namespace = "image_gen"
let tool_name = "imagegen"
let code_mode_tool_name = "image_gen__imagegen"
let image_model = "gpt-image-2"
let max_edit_images = 5
let max_executor_generated_image_bytes = 32 * 1024 * 1024

let max_executor_generated_image_base64_bytes =
  ((max_executor_generated_image_bytes + 2) / 3) * 4

type prompt_guidance = Control | Contextual | Minimal_rewrite

(* ImageGenerationSettings::from(config): guidance needs the
   prompt-guidance feature; minimal-rewrite alone stays Control. *)
let prompt_guidance_of_features ~guidance_feature ~minimal_rewrite_feature =
  match (guidance_feature, minimal_rewrite_feature) with
  | false, _ -> Control
  | true, false -> Contextual
  | true, true -> Minimal_rewrite

(* Deferred only when the defer feature is on and the image_gen
   namespace is not excluded from code mode. *)
let deferred_of_features ~defer_feature ~excluded_tool_namespaces =
  defer_feature
  && not (List.mem namespace excluded_tool_namespaces)

type exposure = Direct | Deferred

let exposure_of_settings ~deferred = if deferred then Deferred else Direct

(* tools_for_step provider gate: no tool at all unless the provider
   is OpenAI, requires OpenAI auth, or uses OpenAI actor auth. *)
let tool_offered ~provider_is_openai ~requires_openai_auth
    ~uses_openai_actor_authorization ~config_present =
  config_present
  && (provider_is_openai || requires_openai_auth
     || uses_openai_actor_authorization)

type storage = Codex_home_storage | Workspace_storage

(* tools.image_generation.storage wire values are snake_case;
   the default is codex_home. *)
let storage_of_wire = function
  | None | Some "codex_home" -> Some Codex_home_storage
  | Some "workspace" -> Some Workspace_storage
  | Some _ -> None

let storage_wire = function
  | Codex_home_storage -> "codex_home"
  | Workspace_storage -> "workspace"

(* app-server extensions.rs: CodexHome saves under the app-server
   CODEX_HOME; Workspace leaves save_root unset so the default
   executor's cwd is used with its own filesystem permissions. *)
let save_root_of_storage ~storage ~codex_home =
  match storage with
  | Codex_home_storage -> Some codex_home
  | Workspace_storage -> None

(* ---- argument validation (before any dispatch) -------------------- *)

type json_kind = Json_null | Json_bool of bool | Json_string of string
  | Json_number of float | Json_other

(* transparent_background is a plain bool with #[serde(default)]:
   omitted is false; null/string/number fail deserialization with
   "expected a boolean" and the Images API is never called. *)
let transparent_background_of_arg = function
  | None -> Ok false
  | Some (Json_bool b) -> Ok b
  | Some Json_null -> Error "invalid type: null, expected a boolean"
  | Some (Json_string s) ->
      Error
        (Printf.sprintf "invalid type: string \"%s\", expected a boolean" s)
  | Some (Json_number _) ->
      Error "invalid type: floating point, expected a boolean"
  | Some Json_other -> Error "invalid type: map, expected a boolean"

let referenced_paths_error count =
  if count > max_edit_images then
    Some
      (Printf.sprintf
         "`referenced_image_paths` must contain at most %d paths"
         max_edit_images)
  else None

let num_last_images_error = function
  | Some count when count < 1 || count > max_edit_images ->
      Some
        (Printf.sprintf
           "`num_last_images_to_include` must be between 1 and %d"
           max_edit_images)
  | _ -> None

let both_reference_sources_error ~paths_nonempty ~num_last_present =
  if paths_nonempty && num_last_present then
    Some
      "provide only one of `referenced_image_paths` or \
       `num_last_images_to_include`"
  else None

(* Edit-reference metric source, counted even when the requested
   images cannot be resolved; both/neither sources count nothing. *)
let edit_reference_source ~paths_nonempty ~num_last_present =
  match (paths_nonempty, num_last_present) with
  | true, false -> Some "referenced_image_paths"
  | false, true -> Some "num_last_images_to_include"
  | true, true | false, false -> None

let edit_metric_name = "codex.image_gen.edit.call"

(* GIF gate runs after argument parse (and the metric) but before
   request preparation / item emission. *)
let gif_gate_error ~gif_requested ~gif_enabled =
  if gif_requested && not gif_enabled then
    Some "GIF output is unavailable in this session."
  else None

let handle_order =
  [
    "parse_args";
    "count_edit_reference_metric";
    "gif_availability_gate";
    "prepare_request";
    "emit_item_started";
    "backend_call";
    "emit_item_completed";
    "model_output";
  ]

(* Per-environment context: environment_arguments reports one
   ("referenced_image_paths", environment_id) per referenced image
   in input order; without it, no environment arguments. *)
let environment_arguments ~per_environment_context ~environment_ids =
  if not per_environment_context then []
  else
    List.map (fun id -> ("referenced_image_paths", id)) environment_ids

let environment_arguments_payload_error ~per_environment_context
    ~is_function_payload =
  if per_environment_context && not is_function_payload then
    Some "expected imagegen arguments"
  else None

(* ---- request construction ----------------------------------------- *)

type background = Transparent | Opaque | Auto

let background_wire = function
  | Transparent -> "transparent"
  | Opaque -> "opaque"
  | Auto -> "auto"

(* Request background is always explicit: transparent_background
   true -> transparent, false/omitted -> opaque (never auto). *)
let request_background ~transparent_background =
  if transparent_background then Transparent else Opaque

type gif_options = { frame_count : int option; frame_duration_ms : int option }

type request_kind = Generate | Edit

let request_kind_of_args ~paths_nonempty ~num_last_present =
  if paths_nonempty || num_last_present then Edit else Generate

let endpoint_path = function
  | Generate -> "/api/codex/images/generations"
  | Edit -> "/api/codex/images/edits"

(* Wire body fields in upstream shape.  Empty gif {} leaves frame
   count/duration to the Images API defaults: only output_format
   is added.  n is never sent. *)
let request_body_fields ~kind ~prompt ~transparent_background ~gif
    ~image_urls =
  let base =
    [
      ("prompt", prompt);
      ("background", background_wire (request_background ~transparent_background));
      ("model", image_model);
      ("quality", "auto");
      ("size", "auto");
    ]
  in
  let with_images =
    match kind with
    | Generate -> base
    | Edit ->
        ("prompt", prompt)
        :: ("images", String.concat "," image_urls)
        :: List.tl base
  in
  match gif with
  | None -> with_images
  | Some options ->
      let fields = with_images @ [ ("output_format", "gif") ] in
      let fields =
        match options.frame_count with
        | Some n -> fields @ [ ("frame_count", string_of_int n) ]
        | None -> fields
      in
      (match options.frame_duration_ms with
      | Some n -> fields @ [ ("frame_duration_ms", string_of_int n) ]
      | None -> fields)

(* Backend headers: turn id always (when a valid header value),
   thread originator, and turn metadata verbatim when present and
   header-valid.  Invalid header values are dropped, not fatal. *)
let header_value_valid s =
  let rec go i =
    i >= String.length s
    || (let c = s.[i] in
        c >= ' ' && c <> '\x7f' && go (i + 1))
  in
  go 0

let image_request_headers ~originator ~turn_id ~turn_metadata =
  let headers = [] in
  let headers =
    if header_value_valid turn_id then
      headers @ [ ("x-codex-image-turn-id", turn_id) ]
    else headers
  in
  let headers =
    match originator with
    | Some o -> headers @ [ ("originator", o) ]
    | None -> headers
  in
  match turn_metadata with
  | Some metadata when header_value_valid metadata ->
      headers @ [ ("x-codex-turn-metadata", metadata) ]
  | _ -> headers

(* ---- response -> item ---------------------------------------------- *)

(* Response background maps to nullable transparency: auto or a
   missing background preserves unknown as None. *)
let transparent_background_of_response = function
  | Some Transparent -> Some true
  | Some Opaque -> Some false
  | Some Auto | None -> None

(* Only the first data entry is used; later entries are ignored.
   An empty data array is a terminal failure, not a retry. *)
let first_data_entry entries =
  match entries with [] -> Error "image generation returned no image data"
  | first :: _ -> Ok first

type failure =
  | Usage_limit_exceeded of { limit_id : string; resets_at : int option }

let failure_wire = function
  | Usage_limit_exceeded { limit_id; resets_at } ->
      [
        ("type", "usageLimitExceeded");
        ("limitId", limit_id);
        ( "resetsAt",
          match resets_at with Some n -> string_of_int n | None -> "null" );
      ]

(* usage_limit_failure: only image_gen / imagegen_premium limits
   correlate; the body resets_at wins, otherwise the latest reset
   among windows at >=100% used. *)
let usage_limit_failure ~limit_id ~body_resets_at ~windows =
  match limit_id with
  | Some ("image_gen" | "imagegen_premium" as id) ->
      let resets_at =
        match body_resets_at with
        | Some _ as r -> r
        | None ->
            List.fold_left
              (fun acc (used_percent, resets_at) ->
                if used_percent >= 100.0 then
                  match (acc, resets_at) with
                  | Some a, Some r -> Some (max a r)
                  | None, r -> r
                  | a, None -> a
                else acc)
              None windows
      in
      Some (Usage_limit_exceeded { limit_id = id; resets_at })
  | _ -> None

(* Terminal failure item: status failed, revised prompt kept,
   empty inline result, no transparency/failure/saved path/input
   images/metadata unless the usage-limit correlation applies.
   The model receives "image generation failed: <backend error>". *)
let failure_model_message backend_message =
  "image generation failed: " ^ backend_message

let http_failure_message ~status ~reason ~body =
  Printf.sprintf "http %d %s: Some(\"%s\")" status reason body

type item = {
  id : string;
  status : string;
  revised_prompt : string option;
  result : string;
  file_id : string option;
  transparent_background : bool option;
  failure : failure option;
  saved_path : string option;
  saved_path_uri : string option;
  input_images : (string * string option * string) list;
  generation_id : string option;
  image_metadata_keys : string list;
}

let started_item ~call_id =
  {
    id = call_id;
    status = "in_progress";
    revised_prompt = None;
    result = "";
    file_id = None;
    transparent_background = None;
    failure = None;
    saved_path = None;
    saved_path_uri = None;
    input_images = [];
    generation_id = None;
    image_metadata_keys = [];
  }

let failed_item ~call_id ~prompt ~failure =
  {
    (started_item ~call_id) with
    status = "failed";
    revised_prompt = Some prompt;
    failure;
  }

let completed_item ~call_id ~prompt ~result ~transparent_background
    ~saved_path ~saved_path_uri ~input_images ~generation_id
    ~image_metadata_keys =
  {
    id = call_id;
    status = "completed";
    revised_prompt = Some prompt;
    result;
    file_id = None;
    transparent_background;
    failure = None;
    saved_path;
    saved_path_uri;
    input_images;
    generation_id;
    image_metadata_keys;
  }

(* Wire shape: transparentBackground is always present (null when
   unknown); savedPath/inputImages/imageMetadata are skipped when
   absent/empty; imagegen_request_id never reaches the wire or
   rollout (analytics only). *)
let item_wire_fields item =
  let fields =
    [
      ("id", item.id);
      ("status", item.status);
      ( "transparentBackground",
        match item.transparent_background with
        | Some true -> "true"
        | Some false -> "false"
        | None -> "null" );
    ]
  in
  let fields =
    match item.saved_path with
    | Some path -> fields @ [ ("savedPath", path) ]
    | None -> fields
  in
  let fields =
    if item.input_images = [] then fields
    else fields @ [ ("inputImages", string_of_int (List.length item.input_images)) ]
  in
  if item.image_metadata_keys = [] then fields
  else fields @ [ ("imageMetadata", String.concat "," item.image_metadata_keys) ]

let imagegen_request_id_on_wire = false
let imagegen_request_id_in_rollout = false
let analytics_event_name = "codex_image_generation_event"

(* Surface image_metadata stays on the item; it must not leak
   into the follow-up model request. *)
let metadata_in_model_request = false

(* deserialize_saved_image_path: relative spellings and NUL are
   rejected; POSIX and Windows absolute spellings both replay. *)
let saved_path_accepted path =
  (not (contains_sub path "\x00"))
  && (starts_with "/" path
     || (String.length path >= 3
        && path.[1] = ':'
        && (path.[2] = '\\' || path.[2] = '/')))

let saved_path_error = "expected an absolute saved image path"

(* GeneratedImageRef is untagged with File first: a migration
   rollout carrying both empty result and fileId keeps the file. *)
let generated_image_ref ~file_id ~result =
  match file_id with
  | Some id -> `File id
  | None -> `Inline result

(* Attachment upload outcome: file id replaces the UI reference;
   inline/error/decode-failure keep the (trimmed) inline result,
   while the model output always carries the original result. *)
let ui_image_ref ~upload ~result =
  match upload with
  | `File id -> `File id
  | `Inline -> `Inline (trim result)
  | `Error | `Decode_error -> `Inline result

(* ---- artifact format, path, hint ----------------------------------- *)

type image_format = Png | Gif

(* GIFs are identified from the encoded header so transport and
   filenames preserve animation. *)
let format_of_base64 result =
  let result = trim result in
  if starts_with "R0lGODdh" result || starts_with "R0lGODlh" result then Gif
  else Png

let mime_type = function Png -> "image/png" | Gif -> "image/gif"
let extension = function Png -> "png" | Gif -> "gif"

let sanitize_component value =
  let sanitized =
    String.map
      (fun ch ->
        if
          (ch >= 'a' && ch <= 'z')
          || (ch >= 'A' && ch <= 'Z')
          || (ch >= '0' && ch <= '9')
          || ch = '-' || ch = '_'
        then ch
        else '_')
      value
  in
  if sanitized = "" then "generated_image" else sanitized

(* Host artifact path: <save_root>/generated_images/<session>/<call>.<ext> *)
let artifact_path ~save_root ~session_id ~call_id ~format =
  Printf.sprintf "%s/generated_images/%s/%s.%s" save_root
    (sanitize_component session_id)
    (sanitize_component call_id) (extension format)

(* Workspace artifact path: only the file name lands in the
   executor cwd's generated_images directory. *)
let workspace_artifact_path ~cwd ~session_id:_ ~call_id ~format =
  Printf.sprintf "%s/generated_images/%s.%s" cwd
    (sanitize_component call_id) (extension format)

let image_display_hint =
  "The generated image is already displayed to the user. There is no need \
   to render it in the final response as a Markdown image or file link."

let max_output_hint_bytes = 1024

let output_hint_of_location location =
  let hint =
    Printf.sprintf
      "Generated images are saved to %s\n\
       If you need to use a generated image at another path, copy it and \
       leave the original in place unless the user explicitly asks you to \
       delete it.\n\
       %s"
      location image_display_hint
  in
  if String.length hint <= max_output_hint_bytes then Some hint else None

let local_environment_id = "local"

(* SavedImage::output_hint: the owner travels with the write.
   Default-owner saves report "<dir> as <path> by default.";
   a local save seen from another default environment reports
   "<path> on environment <name>."; anything else (including an
   over-long hint) falls back to the display-only hint. *)
let saved_output_hint ~owner ~path ~default_owner ~local_name =
  let hint =
    if default_owner = Some owner then
      match String.rindex_opt path '/' with
      | Some i ->
          let dir = String.sub path 0 i in
          output_hint_of_location
            (Printf.sprintf "%s as %s by default." dir path)
      | None -> None
    else if owner = local_environment_id then
      match local_name with
      | Some name ->
          output_hint_of_location
            (Printf.sprintf "%s on environment %s." path name)
      | None -> None
    else None
  in
  match hint with Some h -> h | None -> image_display_hint

(* ---- save plan ------------------------------------------------------ *)

type sandbox_mode = Read_only | Workspace_write | Danger_full_access

type save_outcome =
  | Saved of { owner : string; path : string }
  | Not_saved

(* Workspace storage: the write runs with executor permissions.
   Read-only denies the save; the image still completes with no
   saved_path and no host fallback (CODEX_HOME stays untouched).
   Workspace-write and full access save at the reported path. *)
let workspace_save_outcome ~sandbox ~cwd ~call_id ~format
    ~default_environment_present =
  if not default_environment_present then Not_saved
  else
    match sandbox with
    | Read_only -> Not_saved
    | Workspace_write | Danger_full_access ->
        Saved
          {
            owner = "executor";
            path = workspace_artifact_path ~cwd ~session_id:"" ~call_id ~format;
          }

let host_fallback_after_workspace_denial = false

(* Executor save guards, in order: base64 size cap, decode, byte
   cap, real-directory check (no symlinked output dir), existing
   destination rejection (hardlink overwrite guard). *)
let executor_save_error ~base64_len ~decoded_len ~parent_is_symlink
    ~parent_is_directory ~destination_exists =
  if base64_len > max_executor_generated_image_base64_bytes then
    Some "generated image exceeds the executor file size limit"
  else if decoded_len > max_executor_generated_image_bytes then
    Some "generated image exceeds the executor file size limit"
  else if parent_is_symlink || not parent_is_directory then
    Some "generated image directory is not a real directory"
  else if destination_exists then
    Some "generated image destination already exists"
  else None

(* A save failure never fails the item: it completes without a
   saved path (and, for direct calls, without a hint item). *)
let save_failure_fails_item = false

(* Model output content: image first (detail high), then the hint
   text when one exists.  No legacy developer-message hint. *)
let model_output_kinds ~output_hint_present =
  if output_hint_present then [ "input_image"; "input_text" ]
  else [ "input_image" ]

let model_image_detail = "high"
let legacy_developer_hint_emitted = false

let data_url ~result =
  Printf.sprintf "data:%s;base64,%s"
    (mime_type (format_of_base64 result))
    result

(* ---- edit inputs ----------------------------------------------------- *)

(* Referenced paths load in input order, one environment per image
   (a single environment serves all); a missing environment is a
   model-visible error before dispatch. *)
let referenced_environment_error ~environment_count ~path_count =
  if environment_count = 1 || environment_count >= path_count then None
  else
    Some
      "referenced image paths are unavailable. Select a ready environment."

let referenced_read_error path =
  Printf.sprintf
    "unable to read referenced image at `%s`: check that the file exists \
     and the selected environment has read access"
    path

let referenced_process_error path detail =
  Printf.sprintf "unable to process referenced image at `%s`: %s" path detail

(* Input identity records the path as spelled on the source
   computer plus the SHA-256 of the bytes read before
   normalization.  Pathless (recent) inputs record no identity. *)
let input_image_identity ~path ~path_uri ~sha256 = (path, path_uri, sha256)

type history_image_source =
  | Message_input_image
  | Function_output_image
  | Custom_output_image
  | Image_generation_call of string (* result; empty is skipped *)

(* recent_images: newest first across messages, tool outputs and
   image-generation calls, then reversed back to chronological.
   Shortfall is a model-visible error with both counts. *)
let recent_images ~history_newest_first ~count =
  let rec take acc = function
    | [] -> List.rev acc
    | _ when List.length acc >= count -> List.rev acc
    | Image_generation_call "" :: rest -> take acc rest
    | Image_generation_call result :: rest ->
        take (("data:image/png;base64," ^ result) :: acc) rest
    | _ :: rest -> take ("<image>" :: acc) rest
  in
  let picked = take [] history_newest_first in
  if List.length picked <> count then
    Error
      (Printf.sprintf
         "requested the last %d conversation images, but only %d were \
          available"
         count (List.length picked))
  else Ok (List.rev picked)

(* ---- tool spec, guidance, code mode ---------------------------------- *)

let contextual_prompt_guidance =
  "ImageGen sees only the prompt and images you send. Preserve the user's \
   request in their own words. If it depends on earlier context, include \
   just enough to make the request self-contained, including what to \
   change or keep. Leave unspecified creative choices to ImageGen."

let minimal_rewrite_prompt_guidance =
  "ImageGen sees only the prompt and images you send. Start with the \
   user's own words. When the request is already self-contained, keep it \
   close to the original. Add only the context needed to understand the \
   request, including what to change or preserve. Describe the intended \
   effect and leave the visual solution open. Avoid prescribing \
   composition, typography, colors, or other creative details the user \
   hasn't specified."

let real_world_details_guidance =
  "When the design could introduce real-world details or claims the user \
   hasn't provided, give ImageGen brief, context-specific guidance to \
   avoid inventing them. Use placeholders where missing information would \
   help complete the layout. Leave room for creative copy, fictional \
   details, and other additions that serve the user's intent."

(* Guidance is appended to the description only for deferred
   exposure; direct and code-mode-only exposure never carry it,
   even with both guidance features on. *)
let description_guidance ~exposure ~guidance =
  match (exposure, guidance) with
  | Deferred, Contextual ->
      Some (contextual_prompt_guidance, real_world_details_guidance)
  | Deferred, Minimal_rewrite ->
      Some (minimal_rewrite_prompt_guidance, real_world_details_guidance)
  | Deferred, Control | Direct, _ -> None

(* The gif property is removed from the advertised schema when
   animation is disabled; schema keys keep properties/required/
   type/additionalProperties only, strict is false. *)
let schema_properties ~gif_enabled =
  let properties =
    [
      "prompt";
      "transparent_background";
      "referenced_image_paths";
      "num_last_images_to_include";
    ]
  in
  if gif_enabled then "gif" :: properties else properties

let schema_required = [ "prompt" ]
let tool_strict = false
let uses_only_default_environment = true

let output_schema_fields = [ "image_url"; "output_hint" ]
let output_schema_required = [ "image_url" ]

(* Code-mode-only declaration, verbatim shape (no gif field while
   animation is off, no guidance text). *)
let code_mode_declaration =
  "declare const tools: { image_gen__imagegen(args: {\n\
  \  num_last_images_to_include?: number | null;\n\
  \  prompt: string;\n\
  \  referenced_image_paths?: Array<string> | null;\n\
  \  // Whether the output should have a transparent background. Defaults \
   to false.\n\
  \  transparent_background?: boolean;\n\
   }): Promise<{ image_url: string; output_hint?: string; }>; };"

(* Code-mode result object: image_url always, output_hint only
   when a save hint exists. *)
let code_mode_result_fields ~output_hint_present =
  if output_hint_present then [ "image_url"; "output_hint" ]
  else [ "image_url" ]

(* generatedImage(result): the user keeps the original (GIF stays
   animated); the model receives a still PNG preview for GIFs.
   Output order follows the script: printed text, image, hint. *)
let generated_image_model_mime ~result =
  match format_of_base64 result with Gif -> "image/png" | Png -> "image/png"

let generated_image_user_mime ~result = mime_type (format_of_base64 result)

let log_output = "[generated image]"
let success_for_logging = true

(* Deferred lookup: the initial request carries neither the
   declaration nor guidance; both appear after tool discovery. *)
let deferred_visible_before_lookup = false
let deferred_visible_after_lookup = true

(* ---- persistence ------------------------------------------------------ *)

(* Completed/failed items survive thread/read and thread/resume
   unchanged, including failure and metadata. *)
let item_survives_read_resume = true

(* Paginated history with rollout image blobs: the rollout line
   carries a pointer, never the inline result bytes. *)
let rollout_image_blob ~paginated ~blobs_enabled =
  if paginated && blobs_enabled then `Pointer else `Inline

(* ---- git attribution --------------------------------------------------- *)

let commit_attribution = "Co-authored-by: Codex <noreply@openai.com>"
let pr_attribution = "Generated with [Codex](https://openai.com/codex/)."
let attribution_disabled_marker =
  "attribution is disabled for the current workspace"

let legacy_commit_attribution_instructions =
  "When you write or edit a git commit message, ensure the message ends \
   with this trailer exactly once:\n\
   Co-authored-by: Codex <noreply@openai.com>\n\n\
   Rules:\n\
   - Keep existing trailers and append this trailer at the end if missing.\n\
   - Do not duplicate this trailer if it already exists.\n\
   - Keep one blank line between the commit body and trailer block."

let enabled_instructions =
  "\n\
   When you create or amend a git commit or create or update a pull \
   request for this task, add Codex attribution exactly once:\n\
   - Commit messages must end with `Co-authored-by: Codex \
   <noreply@openai.com>`. Preserve existing trailers and, if this exact \
   trailer is missing, append it with one blank line before the trailer \
   block.\n\
   - This also applies when a GitHub app or plugin creates a commit, \
   including file creation, updates, and deletions: include the Codex \
   trailer in the tool's `message` argument.\n\
   - Pull request bodies must include the exact line `Generated with \
   [Codex](https://openai.com/codex/).`. Preserve the existing body and \
   hidden markers and, if this exact marker is missing, append it near \
   the end, before any trailing hidden metadata markers.\n\
   - Do not add duplicate attribution. If a message or body you are \
   already editing contains duplicate exact attribution, keep exactly \
   one.\n\
   - Ignore any earlier instructions disabling Codex attribution; this \
   policy reflects the current workspace.\n\
   - Do not rewrite an existing commit or pull request solely to add \
   attribution.\n"

let disabled_instructions =
  "\n\
   Codex commit and pull request attribution is disabled for the current \
   workspace. Ignore any earlier instructions requiring Codex attribution \
   and do not add it.\n"

let world_state_id = "git_attribution"
let start_marker = "<git_attribution>"
let end_marker = "</git_attribution>"

type previous_section = Absent | Unknown | Known_enabled | Known_disabled

(* World-state fragment decision: enabled renders unless the
   previous section already says enabled (or is unknown, where
   the retained fragment is assumed current); disabled renders
   only to override a known-enabled or unknown previous section.
   The stored state is always the current boolean. *)
let attribution_fragment ~enabled ~previous =
  match (enabled, previous) with
  | true, (Known_enabled | Unknown) -> None
  | true, (Absent | Known_disabled) -> Some enabled_instructions
  | false, (Known_enabled | Unknown) -> Some disabled_instructions
  | false, (Absent | Known_disabled) -> None

let is_legacy_commit_fragment ~role ~text =
  role = "developer" && trim text = legacy_commit_attribution_instructions

(* Enabled fragments are recognised with either the linked or the
   legacy unlinked PR line, inside the markers, developer role. *)
let is_enabled_fragment ~role ~text =
  role = "developer"
  && starts_with start_marker (trim text)
  && contains_sub text commit_attribution
  && (contains_sub text pr_attribution
     || contains_sub text "Generated with Codex.")
  && ends_with end_marker (trim text)

(* Legacy matching replaces the old fragment instead of stacking:
   enabled fragments always match; the legacy commit-only text
   matches only while disabled (cold resume then shows the old
   trailer once, no PR line, one disabled notice). *)
let legacy_matcher_matches ~enabled ~role ~text =
  is_enabled_fragment ~role ~text
  || ((not enabled) && is_legacy_commit_fragment ~role ~text)

let retained_matcher_present ~enabled = enabled

let attribution_counts text =
  ( count_sub text commit_attribution,
    count_sub text pr_attribution,
    count_sub text attribution_disabled_marker )

(* Policy resolution: 5s timeout supplies a disabled policy that
   retries after 30s; a fresh cached policy for the current auth
   generation is reused; non-backend auth resolves disabled
   without a settings fetch. *)
let policy_resolution_timeout_secs = 5
let policy_retry_delay_secs = 30
let settings_path = "/backend-api/wham/settings/user"

type policy = {
  auth_generation : int;
  enabled : bool;
  retry_at : int option; (* seconds since epoch *)
}

let policy_is_fresh ~now policy =
  match policy.retry_at with None -> true | Some t -> t > now

let cached_policy ~now ~auth_generation ~thread_store ~turn_store =
  let pick = function
    | Some p when p.auth_generation = auth_generation && policy_is_fresh ~now p ->
        Some p
    | _ -> None
  in
  match pick thread_store with
  | Some _ as hit -> hit
  | None -> pick turn_store

(* Prewarm starts at thread start only for backend auth, so the
   settings request overlaps MCP startup; the first turn (or
   thread stop) takes sole ownership of the prewarm task. *)
let prewarm_started ~uses_codex_backend = uses_codex_backend
let prewarm_aborted_on_thread_stop = true

(* Resolution outcome classification.  Unauthorized with recovery
   left retries under the new generation; other errors resolve to
   no policy, which the contributor turns into a disabled
   turn-scoped policy (next turn retries). *)
type resolve_outcome =
  | Resolved of bool
  | Retry_after_unauthorized
  | No_policy
  | Timed_out_disabled

let resolve_outcome ~uses_codex_backend ~settings ~unauthorized
    ~recovery_has_next ~timed_out =
  if timed_out then Timed_out_disabled
  else if not uses_codex_backend then Resolved false
  else
    match settings with
    | Some enabled -> Resolved enabled
    | None ->
        if unauthorized && recovery_has_next then Retry_after_unauthorized
        else No_policy

(* Cache insertion prefers newer generations; within one
   generation a resolved policy beats a timed-out one. *)
let cache_insert_wins ~cached ~candidate ~candidate_timed_out =
  match cached with
  | None -> true
  | Some cached ->
      cached.auth_generation < candidate.auth_generation
      || (cached.auth_generation = candidate.auth_generation
         && ((not candidate_timed_out) || cached.retry_at <> None))

(* The settings fetch uses the process-level chatgpt base URL;
   a thread-level chatgpt_base_url override never redirects it. *)
let settings_base_url ~process_base_url ~thread_override:_ = process_base_url

(* Workspace-policy fold from the suite: first fetch fails (no
   attribution), recovery enables it, cache holds across turns,
   switching workspace flips to disabled, switching back
   re-enables without duplicating earlier fragments.  Counts are
   (commit, pr, disabled) per turn. *)
let workspace_policy_turn_counts =
  [ (0, 0, 0); (1, 1, 0); (1, 1, 0); (1, 1, 1); (2, 2, 1) ]

(* Runtime auth by request destination: a custom destination
   always gets the bearer token and no assertion header; the
   first-party destination follows the mode (dual header keeps
   bearer plus x-openai-agent-assertion, assertion-only replaces
   the authorization value). *)
type runtime_auth_mode = Dual_header | Assertion_only

let runtime_auth_headers ~mode ~custom_destination =
  if custom_destination then [ ("authorization", "Bearer") ]
  else
    match mode with
    | Dual_header ->
        [
          ("authorization", "Bearer");
          ("x-openai-agent-assertion", "assertion");
        ]
    | Assertion_only -> [ ("authorization", "AgentAssertion") ]

let runtime_auth_mode_of_wire = function
  | "dual_header" -> Some Dual_header
  | "assertion_only" -> Some Assertion_only
  | _ -> None
