(* Completeness deepening round 21 (appserver line): executable
   core<->wire conversion semantics for the 23 census entries in
   app-server-protocol/src/protocol/v2/tests.rs that stayed Blocked
   on "core conversion / schema generation / platform path backend"
   (openai/codex 52baeae).  Each conversion below mirrors the
   upstream type pair it names: experimental-api marking reasons,
   foreign (Windows/UNC) path-URI <-> native-path conversion with
   legacy app-path strings preserved verbatim, MCP elicitation
   schema primitives (2025-11-25) and core elicitation requests,
   user-input media references, agent-message moderation display
   normalization, dynamic-tool native result variants, guardian
   review actions, additional-permission localization (relative
   paths rejected, [macos] unknown field), model access programs
   (snake_case core vs camelCase app-server, unknown availability
   normalized to default), background-terminal foreign cwds, the
   undated live-voice item shape, and agent-message file
   environments without a saved cwd.  Live backends stay pending
   per COVERAGE.md.  ococ overlap registered only. *)

module J = Codex_json

let transcribed_modules =
  [
    ("app-server-protocol/src/protocol/v2/tests.rs", 6050);
    ("app-server-protocol/src/experimental_api.rs", 195);
  ]

(* ---------- small helpers ---------- *)

let starts_with prefix s =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let replace_all ~from ~into s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c -> if c = from then Buffer.add_string buf into else Buffer.add_char buf c)
    s;
  Buffer.contents buf

let string_list_field key json =
  match J.find key json with
  | Some (J.Array items) ->
      Some
        (List.filter_map
           (function J.String s -> Some s | _ -> None)
           items)
  | _ -> None

(* ---------- experimental-api marking ---------- *)

type ask_for_approval =
  | Untrusted
  | On_failure
  | On_request
  | Never
  | Granular of {
      sandbox_approval : bool;
      rules : bool;
      skill_approval : bool;
      request_permissions : bool;
      mcp_elicitations : bool;
    }

(* Only the granular variant is experimental, whatever its flags. *)
let ask_for_approval_experimental_reason = function
  | Granular _ -> Some "askForApproval.granular"
  | Untrusted | On_failure | On_request | Never -> None

(* Config: a present approvalsReviewer marks the whole config read
   experimental; absent stays stable. *)
let config_experimental_reason ~approvals_reviewer =
  match approvals_reviewer with
  | Some _ -> Some "config/read.approvalsReviewer"
  | None -> None

(* ---------- path URIs and foreign native paths ---------- *)

(* Percent-decode one URI path segment run (%XX, UTF-8 bytes kept). *)
let percent_decode s =
  let hex c =
    match c with
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'a' .. 'f' -> Char.code c - Char.code 'a' + 10
    | 'A' .. 'F' -> Char.code c - Char.code 'A' + 10
    | _ -> -1
  in
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      if
        s.[i] = '%' && i + 2 < String.length s
        && hex s.[i + 1] >= 0 && hex s.[i + 2] >= 0
      then begin
        Buffer.add_char buf (Char.chr ((hex s.[i + 1] * 16) + hex s.[i + 2]));
        go (i + 3)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let percent_encode_path s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      if c = ' ' then Buffer.add_string buf "%20" else Buffer.add_char buf c)
    s;
  Buffer.contents buf

type path_uri = { uri : string }

(* PathUri::parse accepts file:// URIs only; the stored form is the
   URI text itself, so foreign paths survive a round trip. *)
let path_uri_parse uri =
  if starts_with "file://" uri then Some { uri } else None

let is_windows_drive_path s =
  String.length s >= 3
  && s.[1] = ':'
  && (s.[2] = '\\' || s.[2] = '/')
  && ((s.[0] >= 'A' && s.[0] <= 'Z') || (s.[0] >= 'a' && s.[0] <= 'z'))

(* LegacyAppPathString / native rendering of a PathUri:
   file:///home/alice/repo          -> /home/alice/repo
   file:///C:/Users/Alice%20Smith   -> C:\Users\Alice Smith
   file://server/share/repo         -> \\server\share\repo *)
let path_uri_to_native { uri } =
  let rest = String.sub uri 7 (String.length uri - 7) in
  if starts_with "/" rest then
    let decoded = percent_decode rest in
    if
      String.length decoded >= 3
      && decoded.[0] = '/' && decoded.[2] = ':'
    then
      replace_all ~from:'/' ~into:"\\"
        (String.sub decoded 1 (String.length decoded - 1))
    else decoded
  else
    (* authority form: UNC *)
    "\\\\" ^ replace_all ~from:'/' ~into:"\\" (percent_decode rest)

let native_to_path_uri native =
  if starts_with "\\\\" native then
    let rest = String.sub native 2 (String.length native - 2) in
    {
      uri =
        "file://" ^ percent_encode_path (replace_all ~from:'\\' ~into:"/" rest);
    }
  else if is_windows_drive_path native then
    {
      uri =
        "file:///"
        ^ percent_encode_path (replace_all ~from:'\\' ~into:"/" native);
    }
  else { uri = "file://" ^ percent_encode_path native }

(* A legacy app path string is preserved verbatim on the wire, even
   when it names a foreign platform convention. *)
let legacy_app_path_of_string s = s
let legacy_app_path_to_string s = s

(* ConfigRequirementsReadResponse: sqliteHome/logDir/modelCatalogJson
   accept foreign file:// URIs and keep them as PathUris. *)
type config_requirements_paths = {
  sqlite_home : path_uri option;
  log_dir : path_uri option;
  model_catalog_json : path_uri option;
}

let config_requirements_paths_of_json json =
  match J.find "requirements" json with
  | Some requirements ->
      let field key =
        match J.string_field key requirements with
        | Some uri -> path_uri_parse uri
        | None -> None
      in
      Some
        {
          sqlite_home = field "sqliteHome";
          log_dir = field "logDir";
          model_catalog_json = field "modelCatalogJson";
        }
  | None -> None

(* ---------- agent message file environment / voice item ---------- *)

type message_file_environment = {
  environment_id : string;
  cwd : string option;
  workspace_roots : string list;
}

(* A saved agentMessage without cwd keeps cwd = None and preserves
   its workspace roots exactly. *)
let agent_message_file_environment_of_json json =
  match J.find "fileEnvironment" json with
  | Some env ->
      Some
        {
          environment_id =
            Option.value (J.string_field "environmentId" env) ~default:"";
          cwd = J.string_field "cwd" env;
          workspace_roots =
            Option.value (string_list_field "workspaceRoots" env) ~default:[];
        }
  | None -> None

type realtime_item = {
  id : string;
  realtime_session_id : string;
  observed_at_ms : int option;
  content_type : string;
  role : string option;
  text : string option;
}

(* ThreadRealtimeItem: observedAtMs defaults absent and is skipped
   when None, so an undated transcript segment keeps its wire shape. *)
let realtime_item_of_json json =
  {
    id = Option.value (J.string_field "id" json) ~default:"";
    realtime_session_id =
      Option.value (J.string_field "realtimeSessionId" json) ~default:"";
    observed_at_ms =
      (match J.find "observedAtMs" json with
       | Some value -> J.as_int value
       | None -> None);
    content_type = Option.value (J.string_field "type" json) ~default:"";
    role = J.string_field "role" json;
    text = J.string_field "text" json;
  }

let realtime_item_to_json item =
  J.obj
    ([ ("id", J.str item.id);
       ("realtimeSessionId", J.str item.realtime_session_id) ]
    @ (match item.observed_at_ms with
       | Some ms -> [ ("observedAtMs", J.int ms) ]
       | None -> [])
    @ [ ("type", J.str item.content_type) ]
    @ (match item.role with Some role -> [ ("role", J.str role) ] | None -> [])
    @ match item.text with Some text -> [ ("text", J.str text) ] | None -> [])

(* ---------- agent-message moderation display ---------- *)

(* Core AgentMessageModeration drops unknown display fields (a
   future additionalV1Field is not preserved) and the app-server
   form always carries promptWellbeingResults (null when unset).
   Known display shapes: show+annotation, hide+replacement,
   block+reason; a null display stays null with moderated=false. *)
let moderation_display_known_keys =
  [ "version"; "mode"; "trustedContacts"; "annotation"; "replacement"; "reason" ]

let moderation_of_core_json json =
  let display =
    match J.find "display" json with
    | Some (J.Object fields) ->
        J.Object
          (List.filter
             (fun (key, _) -> List.mem key moderation_display_known_keys)
             fields)
    | Some other -> other
    | None -> J.Null
  in
  let moderated =
    match J.find "moderated" json with
    | Some (J.Bool value) -> value
    | _ -> display <> J.Null
  in
  J.obj
    [
      ("moderated", J.bool moderated);
      ("display", display);
      ("promptWellbeingResults", J.Null);
    ]

(* ---------- dynamic-tool native result ---------- *)

type dynamic_tool_result =
  | Content_items of { content_items : J.t; success : bool }
  | Structured_content of { structured_content : J.t; success : bool }
  | Tool_error of { error_message : string }

(* Untagged native variants, discriminated by their required keys;
   extension fields such as _meta are dropped on decode.  The
   generated schema has one anyOf variant per shape whose required
   set is exactly the wire keys. *)
let dynamic_tool_result_schema_required =
  [
    [ "success"; "structuredContent" ];
    [ "success"; "errorMessage" ];
    [ "success"; "contentItems" ];
  ]

let dynamic_tool_result_of_json json =
  let success = Option.value (J.bool_field "success" json) ~default:false in
  match J.find "structuredContent" json with
  | Some structured_content ->
      Some (Structured_content { structured_content; success })
  | None -> (
      match J.string_field "errorMessage" json with
      | Some error_message -> Some (Tool_error { error_message })
      | None -> (
          match J.find "contentItems" json with
          | Some content_items -> Some (Content_items { content_items; success })
          | None -> None))

let dynamic_tool_result_to_json = function
  | Structured_content { structured_content; success } ->
      J.obj
        [ ("success", J.bool success); ("structuredContent", structured_content) ]
  | Tool_error { error_message } ->
      J.obj [ ("success", J.bool false); ("errorMessage", J.str error_message) ]
  | Content_items { content_items; success } ->
      J.obj [ ("success", J.bool success); ("contentItems", content_items) ]

(* ---------- guardian approval review actions ---------- *)

type guardian_action =
  | Guardian_command of { source : string; command : string; cwd : string }
  | Guardian_write_stdin of {
      approval_id : string;
      process_id : string;
      stdin : string;
      cwd : string;
    }

(* Command actions keep a foreign cwd verbatim (LegacyAppPathString);
   writeStdin actions convert core PathUri <-> native cwd. *)
let guardian_action_of_json json =
  match J.string_field "type" json with
  | Some "command" ->
      Some
        (Guardian_command
           {
             source = Option.value (J.string_field "source" json) ~default:"";
             command = Option.value (J.string_field "command" json) ~default:"";
             cwd =
               legacy_app_path_of_string
                 (Option.value (J.string_field "cwd" json) ~default:"");
           })
  | Some "writeStdin" ->
      Some
        (Guardian_write_stdin
           {
             approval_id =
               Option.value (J.string_field "approvalId" json) ~default:"";
             process_id =
               Option.value (J.string_field "processId" json) ~default:"";
             stdin = Option.value (J.string_field "stdin" json) ~default:"";
             cwd = Option.value (J.string_field "cwd" json) ~default:"";
           })
  | _ -> None

let guardian_action_to_json = function
  | Guardian_command { source; command; cwd } ->
      J.obj
        [
          ("type", J.str "command");
          ("source", J.str source);
          ("command", J.str command);
          ("cwd", J.str (legacy_app_path_to_string cwd));
        ]
  | Guardian_write_stdin { approval_id; process_id; stdin; cwd } ->
      J.obj
        [
          ("type", J.str "writeStdin");
          ("approvalId", J.str approval_id);
          ("processId", J.str process_id);
          ("stdin", J.str stdin);
          ("cwd", J.str cwd);
        ]

(* Core WriteStdin carries cwd as a PathUri; the wire form is the
   native path, and converting back restores the URI. *)
let guardian_write_stdin_of_core ~approval_id ~process_id ~stdin ~cwd_uri =
  Guardian_write_stdin
    {
      approval_id;
      process_id;
      stdin;
      cwd = path_uri_to_native cwd_uri;
    }

let guardian_write_stdin_to_core_cwd = function
  | Guardian_write_stdin { cwd; _ } -> Some (native_to_path_uri cwd)
  | Guardian_command _ -> None

(* ---------- additional permissions / granted profile ---------- *)

type additional_permissions = {
  network_enabled : bool option;
  read : string list option;
  write : string list option;
}

let is_absolute_native_path path =
  starts_with "/" path || is_windows_drive_path path || starts_with "\\\\" path

(* PermissionsRequestApprovalParams denies unknown fields: a macos
   permissions block is rejected at decode time. *)
let permissions_request_of_json json =
  match J.find "permissions" json with
  | Some permissions when J.find "macos" permissions <> None ->
      Error "unknown field `macos`"
  | Some permissions ->
      let file_system = J.find "fileSystem" permissions in
      Ok
        {
          network_enabled =
            (match J.find "network" permissions with
             | Some network -> J.bool_field "enabled" network
             | None -> None);
          read =
            (match file_system with
             | Some fs -> string_list_field "read" fs
             | None -> None);
          write =
            (match file_system with
             | Some fs -> string_list_field "write" fs
             | None -> None);
        }
  | None -> Ok { network_enabled = None; read = None; write = None }

(* Localization to the core profile rejects relative additional
   permission paths with InvalidInput; API paths deserialize first. *)
let additional_permissions_to_core permissions =
  let paths =
    Option.value permissions.read ~default:[]
    @ Option.value permissions.write ~default:[]
  in
  if List.exists (fun path -> not (is_absolute_native_path path)) paths then
    Error `Invalid_input
  else Ok permissions

(* GrantedPermissionProfile (response) has no macos arm; absolute
   read/write roots convert to the core profile unchanged. *)
let granted_permissions_response_of_json json =
  match J.find "permissions" json with
  | Some _ -> permissions_request_of_json json
  | None -> Error "missing field `permissions`"

(* ---------- user-input media references ---------- *)

(* App-server UserInput and core UserInput differ only in field
   names for inline media (url vs image_url/audio_url); durable
   file identity (fileId) and detail survive both directions.
   Legacy audio durationMs is dropped. *)
type user_input =
  | Image_inline of { url : string; detail : string option }
  | Image_file of { file_id : string; detail : string option }
  | Local_image of { path : string; detail : string option }
  | Audio_inline of { url : string }
  | Audio_file of { file_id : string }
  | Local_audio of { path : string }

type core_user_input =
  | Core_image_inline of { image_url : string; detail : string option }
  | Core_image_file of { file_id : string; detail : string option }
  | Core_local_image of { path : string; detail : string option }
  | Core_audio_inline of { audio_url : string }
  | Core_audio_file of { file_id : string }
  | Core_local_audio of { path : string }

let user_input_into_core = function
  | Image_inline { url; detail } -> Core_image_inline { image_url = url; detail }
  | Image_file { file_id; detail } -> Core_image_file { file_id; detail }
  | Local_image { path; detail } -> Core_local_image { path; detail }
  | Audio_inline { url } -> Core_audio_inline { audio_url = url }
  | Audio_file { file_id } -> Core_audio_file { file_id }
  | Local_audio { path } -> Core_local_audio { path }

let user_input_from_core = function
  | Core_image_inline { image_url; detail } ->
      Image_inline { url = image_url; detail }
  | Core_image_file { file_id; detail } -> Image_file { file_id; detail }
  | Core_local_image { path; detail } -> Local_image { path; detail }
  | Core_audio_inline { audio_url } -> Audio_inline { url = audio_url }
  | Core_audio_file { file_id } -> Audio_file { file_id }
  | Core_local_audio { path } -> Local_audio { path }

let detail_field json = J.string_field "detail" json

let user_input_of_json json =
  match J.string_field "type" json with
  | Some "image" -> (
      match (J.string_field "url" json, J.string_field "fileId" json) with
      | Some url, _ -> Some (Image_inline { url; detail = detail_field json })
      | None, Some file_id ->
          Some (Image_file { file_id; detail = detail_field json })
      | None, None -> None)
  | Some "localImage" ->
      Option.map
        (fun path -> Local_image { path; detail = detail_field json })
        (J.string_field "path" json)
  | Some "audio" -> (
      (* durationMs from older clients is ignored *)
      match (J.string_field "url" json, J.string_field "fileId" json) with
      | Some url, _ -> Some (Audio_inline { url })
      | None, Some file_id -> Some (Audio_file { file_id })
      | None, None -> None)
  | Some "localAudio" ->
      Option.map
        (fun path -> Local_audio { path })
        (J.string_field "path" json)
  | _ -> None

let user_input_to_json input =
  let detail = function
    | Some value -> [ ("detail", J.str value) ]
    | None -> []
  in
  match input with
  | Image_inline { url; detail = d } ->
      J.obj ([ ("type", J.str "image"); ("url", J.str url) ] @ detail d)
  | Image_file { file_id; detail = d } ->
      J.obj ([ ("type", J.str "image"); ("fileId", J.str file_id) ] @ detail d)
  | Local_image { path; detail = d } ->
      J.obj ([ ("type", J.str "localImage"); ("path", J.str path) ] @ detail d)
  | Audio_inline { url } ->
      J.obj [ ("type", J.str "audio"); ("url", J.str url) ]
  | Audio_file { file_id } ->
      J.obj [ ("type", J.str "audio"); ("fileId", J.str file_id) ]
  | Local_audio { path } ->
      J.obj [ ("type", J.str "localAudio"); ("path", J.str path) ]

(* ---------- MCP elicitation schema primitives ---------- *)

(* McpElicitationSchema (MCP 2025-11-25): object schema whose
   properties are primitive schemas discriminated by [type]:
   string (optional format/min/max/default), integer/number
   (minimum/maximum/default), boolean (default), and the legacy
   titled-enum string form (enum + enumNames). *)
type elicitation_primitive =
  | Prim_string of {
      title : string option;
      description : string option;
      min_length : int option;
      max_length : int option;
      format : string option;
      default : string option;
    }
  | Prim_number of {
      number_type : string;
      title : string option;
      description : string option;
      minimum : int option;
      maximum : int option;
      default : int option;
    }
  | Prim_boolean of {
      title : string option;
      description : string option;
      default : bool option;
    }
  | Prim_legacy_enum of {
      title : string option;
      description : string option;
      enum_values : string list;
      enum_names : string list option;
      default : string option;
    }

type elicitation_schema = {
  schema_uri : string option;
  properties : (string * elicitation_primitive) list;
  required : string list option;
}

let int_field key json =
  match J.find key json with Some value -> J.as_int value | None -> None

let elicitation_primitive_of_json json =
  let title = J.string_field "title" json in
  let description = J.string_field "description" json in
  match J.string_field "type" json with
  | Some "string" -> (
      match string_list_field "enum" json with
      | Some enum_values ->
          Some
            (Prim_legacy_enum
               {
                 title;
                 description;
                 enum_values;
                 enum_names = string_list_field "enumNames" json;
                 default = J.string_field "default" json;
               })
      | None ->
          Some
            (Prim_string
               {
                 title;
                 description;
                 min_length = int_field "minLength" json;
                 max_length = int_field "maxLength" json;
                 format = J.string_field "format" json;
                 default = J.string_field "default" json;
               }))
  | Some ("integer" | "number") as number_type ->
      Some
        (Prim_number
           {
             number_type = Option.get number_type;
             title;
             description;
             minimum = int_field "minimum" json;
             maximum = int_field "maximum" json;
             default = int_field "default" json;
           })
  | Some "boolean" ->
      Some
        (Prim_boolean
           { title; description; default = J.bool_field "default" json })
  | _ -> None

let elicitation_schema_of_json json =
  match J.string_field "type" json with
  | Some "object" ->
      let properties =
        match J.find "properties" json with
        | Some (J.Object fields) ->
            List.filter_map
              (fun (name, value) ->
                Option.map
                  (fun primitive -> (name, primitive))
                  (elicitation_primitive_of_json value))
              fields
            |> List.sort (fun (a, _) (b, _) -> String.compare a b)
        | _ -> []
      in
      Some
        {
          schema_uri = J.string_field "$schema" json;
          properties;
          required = string_list_field "required" json;
        }
  | _ -> None

(* ---------- core elicitation requests ---------- *)

type elicitation_request =
  | Elicitation_form of {
      meta : J.t option;
      message : string;
      requested_schema : elicitation_schema;
    }
  | Elicitation_openai_form of {
      meta : J.t option;
      message : string;
      requested_schema : J.t;
    }
  | Elicitation_url of {
      meta : J.t option;
      message : string;
      url : string;
      elicitation_id : string;
    }
  | Elicitation_user_verification of {
      meta : J.t option;
      title : string;
      description : string;
      challenge : string;
    }

(* Core form requests carry the schema as raw JSON; conversion
   parses it into the typed primitive schema.  OpenAI form schemas
   (openai/imagePicker etc.) pass through untyped. *)
let elicitation_request_of_core ~mode ~meta ~message ~requested_schema ~url
    ~elicitation_id ~title ~description ~challenge =
  match mode with
  | "form" ->
      Option.map
        (fun schema ->
          Elicitation_form { meta; message; requested_schema = schema })
        (elicitation_schema_of_json requested_schema)
  | "openai/form" ->
      Some (Elicitation_openai_form { meta; message; requested_schema })
  | "url" -> Some (Elicitation_url { meta; message; url; elicitation_id })
  | "openai/userVerification" ->
      Some (Elicitation_user_verification { meta; title; description; challenge })
  | _ -> None

(* User-verification wire form always carries _meta (null when the
   core request had none). *)
let user_verification_to_json = function
  | Elicitation_user_verification { meta; title; description; challenge } ->
      Some
        (J.obj
           [
             ("mode", J.str "openai/userVerification");
             ("title", J.str title);
             ("description", J.str description);
             ("challenge", J.str challenge);
             ("_meta", Option.value meta ~default:J.Null);
           ])
  | _ -> None

let user_verification_of_json json =
  match J.string_field "mode" json with
  | Some "openai/userVerification" ->
      Some
        (Elicitation_user_verification
           {
             meta =
               (match J.find "_meta" json with
                | Some J.Null | None -> None
                | Some meta -> Some meta);
             title = Option.value (J.string_field "title" json) ~default:"";
             description =
               Option.value (J.string_field "description" json) ~default:"";
             challenge =
               Option.value (J.string_field "challenge" json) ~default:"";
           })
  | _ -> None

(* ---------- model access programs / cyber program ---------- *)

(* Core catalog wire is snake_case, app-server wire is camelCase;
   unknown availability (future_status/futureStatus) normalizes to
   default, and a missing availability (legacy catalog) defaults. *)
let cyber_program_core_to_app = function
  | "standard" -> "standard"
  | "daybreak_blue" -> "daybreakBlue"
  | "daybreak_red" -> "daybreakRed"
  | other -> other

let cyber_program_app_to_core = function
  | "standard" -> "standard"
  | "daybreakBlue" -> "daybreak_blue"
  | "daybreakRed" -> "daybreak_red"
  | other -> other

let daybreak_availability_normalize = function
  | "available" -> "available"
  | "enrollment_required" | "enrollmentRequired" -> "enrollmentRequired"
  | "unavailable_for_model" | "unavailableForModel" -> "unavailableForModel"
  | _ -> "default"

type model_access_programs = {
  cyber : string list;
  daybreak_availability : string;
}

let model_access_programs_of_core_json json =
  {
    cyber =
      List.map cyber_program_core_to_app
        (Option.value (string_list_field "cyber" json) ~default:[]);
    daybreak_availability =
      daybreak_availability_normalize
        (Option.value
           (J.string_field "daybreak_availability" json)
           ~default:"default");
  }

let model_access_programs_of_app_json json =
  {
    cyber = Option.value (string_list_field "cyber" json) ~default:[];
    daybreak_availability =
      daybreak_availability_normalize
        (Option.value
           (J.string_field "daybreakAvailability" json)
           ~default:"default");
  }

let model_access_programs_to_app_json programs =
  J.obj
    [
      ("cyber", J.Array (List.map J.str programs.cyber));
      ("daybreakAvailability", J.str programs.daybreak_availability);
    ]

let model_access_programs_to_core_json programs =
  let availability =
    match programs.daybreak_availability with
    | "enrollmentRequired" -> "enrollment_required"
    | "unavailableForModel" -> "unavailable_for_model"
    | other -> other
  in
  J.obj
    [
      ( "cyber",
        J.Array
          (List.map (fun p -> J.str (cyber_program_app_to_core p)) programs.cyber)
      );
      ("daybreak_availability", J.str availability);
    ]

(* TurnStartParams.cyberAccessProgram uses the app-server format;
   the core CyberAccessProgram serializes snake_case. *)
let turn_start_cyber_program ~app_value =
  (app_value, cyber_program_app_to_core app_value)

(* ---------- background terminals foreign cwd ---------- *)

type background_terminal = {
  item_id : string;
  process_id : string;
  command : string;
  cwd_uri : path_uri;
  os_pid : int option;
  cpu_percent : J.t option;
  rss_kb : int option;
}

(* The list response renders cwd as the native path for the URI's
   platform convention and parses it back to the same URI. *)
let background_terminals_list_response_json terminals ~next_cursor =
  J.obj
    [
      ( "data",
        J.Array
          (List.map
             (fun terminal ->
               J.obj
                 [
                   ("itemId", J.str terminal.item_id);
                   ("processId", J.str terminal.process_id);
                   ("command", J.str terminal.command);
                   ("cwd", J.str (path_uri_to_native terminal.cwd_uri));
                   ( "osPid",
                     match terminal.os_pid with
                     | Some pid -> J.int pid
                     | None -> J.Null );
                   ( "cpuPercent",
                     Option.value terminal.cpu_percent ~default:J.Null );
                   ( "rssKb",
                     match terminal.rss_kb with
                     | Some kb -> J.int kb
                     | None -> J.Null );
                 ])
             terminals) );
      ( "nextCursor",
        match next_cursor with Some cursor -> J.str cursor | None -> J.Null );
    ]

let background_terminals_list_response_of_json json =
  match J.find "data" json with
  | Some (J.Array items) ->
      Some
        (List.map
           (fun item ->
             {
               item_id = Option.value (J.string_field "itemId" item) ~default:"";
               process_id =
                 Option.value (J.string_field "processId" item) ~default:"";
               command = Option.value (J.string_field "command" item) ~default:"";
               cwd_uri =
                 native_to_path_uri
                   (Option.value (J.string_field "cwd" item) ~default:"");
               os_pid = int_field "osPid" item;
               cpu_percent =
                 (match J.find "cpuPercent" item with
                  | Some J.Null | None -> None
                  | Some value -> Some value);
               rss_kb = int_field "rssKb" item;
             })
           items)
  | _ -> None
