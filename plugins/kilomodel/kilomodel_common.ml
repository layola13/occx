(* kilomodel plugin core: KiloCode free models as a
   standalone plugin, split out of the cxu relay connector.

   Semantics copied from codex-react-ui (freehand branch),
   backends/relay-config/src/relay/omniRouteFree.ts
   (buildKiloCodeGroup / fetchKiloCodeFreeModels /
   eligibleKiloCodeFreeModels) and relayProtocolGateway.ts
   (upstreamHeaders):

   - group id "kilocode", name "KiloCode", ratio x0
   - base URL https://api.kilo.ai/api/openrouter
   - response protocol openai-response (fixed), i.e. the
     @ai-sdk/openai provider package in opencode config
   - authType "none": no Authorization header, no keys
   - User-Agent "opencode-kilo-provider" on every request
     (model fetch and inference alike)
   - a model is eligible when the catalog marks it
     isFree=true or its id ends in ":free" / "-free"
   - default model preference (web runtime): kilo-auto/free,
     then any kilo-auto*, then the first model

   [fetch] pulls <base>/models, keeps the eligible free
   models and syncs them into the opencode config as the
   custom provider "kilocode", so they show up in /model
   like any other provider. Only the "kilocode" entry is
   touched; the rest of the config is preserved. No hooks:
   the system prompt and tool surface are never touched. *)

let provider_id = "kilocode"
let provider_name = "KiloCode"
let user_agent = "opencode-kilo-provider"

let default_base_url = "https://api.kilo.ai/api/openrouter"

let base_url () =
  match Sys.getenv_opt "KILOMODEL_BASE_URL" with
  | Some url when url <> "" ->
      let len = String.length url in
      if len > 0 && url.[len - 1] = '/' then
        String.sub url 0 (len - 1)
      else url
  | _ -> default_base_url

(* Bundled fallback (pi-relay default model spec in cxu),
   used only when the catalog cannot be fetched and no
   earlier fetch is stored. *)
let fallback_models =
  [
    "kilo-auto/free";
    "stepfun/step-3.7-flash:free";
    "nvidia/nemotron-3.5-lightning:free";
  ]

let config_dir () =
  match Sys.getenv_opt "XDG_CONFIG_HOME" with
  | Some dir when dir <> "" -> Filename.concat dir "opencode"
  | _ ->
      Filename.concat
        (Filename.concat (Sys.getenv "HOME") ".config")
        "opencode"

let store_path () =
  match Sys.getenv_opt "KILOMODEL_STORE" with
  | Some path when path <> "" -> path
  | _ -> Filename.concat (config_dir ()) "kilomodel.json"

let opencode_config_path () =
  match Sys.getenv_opt "OPENCODE_CONFIG" with
  | Some path when path <> "" -> path
  | _ -> Filename.concat (config_dir ()) "opencode.json"

let mkdir_p dir =
  let rec go path =
    if path <> "" && path <> "/" && not (Sys.file_exists path)
    then begin
      go (Filename.dirname path);
      try Unix.mkdir path 0o755 with Unix.Unix_error _ -> ()
    end
  in
  go dir

let read_file path =
  let ic = open_in_bin path in
  let buf = Buffer.create 4096 in
  (try
     while true do
       Buffer.add_channel buf ic 4096
     done
   with End_of_file -> ());
  close_in ic;
  Buffer.contents buf

let write_file ~perm path text =
  mkdir_p (Filename.dirname path);
  let tmp = path ^ ".tmp" in
  let oc =
    open_out_gen [ Open_wronly; Open_creat; Open_trunc ] perm tmp
  in
  output_string oc text;
  close_out oc;
  Unix.rename tmp path;
  try Unix.chmod path perm with Unix.Unix_error _ -> ()

(* ---- JSON field helpers ---- *)

let fields_of = function Json.Object fields -> fields | _ -> []
let get name json = List.assoc_opt name (fields_of json)

let get_string name json =
  match get name json with
  | Some (Json.String text) -> Some text
  | _ -> None

let get_string_default name default json =
  Option.value (get_string name json) ~default

let get_int name json =
  match get name json with
  | Some (Json.Number text) -> (
      match int_of_string_opt text with
      | Some _ as value -> value
      | None -> (
          match float_of_string_opt text with
          | Some f -> Some (int_of_float f)
          | None -> None))
  | _ -> None

let set_field name value json =
  Json.Object
    ((name, value)
    :: List.filter (fun (key, _) -> key <> name) (fields_of json))

let remove_field name json =
  Json.Object
    (List.filter (fun (key, _) -> key <> name) (fields_of json))

let now_ms () = int_of_float (Unix.gettimeofday () *. 1000.)

let mask_key key =
  let len = String.length key in
  if len <= 8 then "********"
  else
    String.sub key 0 4 ^ "********"
    ^ String.sub key (len - 4) 4

let shell_quote text =
  "'" ^ String.concat "'\\''" (String.split_on_char '\'' text)
  ^ "'"

let split_words text =
  String.split_on_char ' ' text
  |> List.concat_map (String.split_on_char '\t')
  |> List.filter (fun word -> word <> "")

(* ---- store ---- *)

type model = {
  id : string;
  name : string;
  context : int option;
  output : int option;
  input_modalities : string list;
  tool_call : bool;
  reasoning : bool;
}

let bare_model id =
  {
    id;
    name = id;
    context = None;
    output = None;
    input_modalities = [ "text" ];
    tool_call = false;
    reasoning = false;
  }

let strings_of json =
  match json with
  | Some (Json.Array items) ->
      List.filter_map
        (function Json.String text -> Some text | _ -> None)
        items
  | _ -> []

let model_to_json model =
  Json.Object
    ([ ("id", Json.String model.id);
       ("name", Json.String model.name);
       ( "inputModalities",
         Json.Array
           (List.map (fun m -> Json.String m)
              model.input_modalities) );
       ("toolCall", Json.Bool model.tool_call);
       ("reasoning", Json.Bool model.reasoning) ]
    @ (match model.context with
       | Some context ->
           [ ("context", Json.Number (string_of_int context)) ]
       | None -> [])
    @
    match model.output with
    | Some output ->
        [ ("output", Json.Number (string_of_int output)) ]
    | None -> [])

let model_of_json json =
  match get_string "id" json with
  | Some id when id <> "" ->
      let modalities = strings_of (get "inputModalities" json) in
      Some
        {
          id;
          name = get_string_default "name" id json;
          context = get_int "context" json;
          output = get_int "output" json;
          input_modalities =
            (if modalities = [] then [ "text" ] else modalities);
          tool_call =
            (match get "toolCall" json with
             | Some (Json.Bool value) -> value
             | _ -> false);
          reasoning =
            (match get "reasoning" json with
             | Some (Json.Bool value) -> value
             | _ -> false);
        }
  | _ -> None

let empty_store =
  Json.Object
    [
      ("version", Json.Number "1");
      ("baseUrl", Json.String default_base_url);
      ("models", Json.Array []);
      ("fetchedAt", Json.Number "0");
      ("defaultModel", Json.String "");
      ("apiKey", Json.String "");
      ("source", Json.String "none");
    ]

let load_store () =
  let path = store_path () in
  if Sys.file_exists path then
    match Json.parse (read_file path) with
    | Ok (Json.Object _ as json) -> json
    | _ -> empty_store
  else empty_store

let save_store store =
  write_file ~perm:0o600 (store_path ())
    (Json.to_string_pretty store ^ "\n")

let models_of store =
  match get "models" store with
  | Some (Json.Array items) -> List.filter_map model_of_json items
  | _ -> []

let with_models store models =
  set_field "models"
    (Json.Array (List.map model_to_json models))
    store

(* ---- free-model eligibility (cxu eligibleKiloCodeFreeModels) ---- *)

let ends_with suffix text =
  let len = String.length text in
  let slen = String.length suffix in
  len >= slen && String.sub text (len - slen) slen = suffix

let context_of_entry entry =
  let positive = function
    | Some value when value > 0 -> Some value
    | _ -> None
  in
  match positive (get_int "context_length" entry) with
  | Some _ as value -> value
  | None -> (
      match positive (get_int "contextLength" entry) with
      | Some _ as value -> value
      | None -> (
          match get "limit" entry with
          | Some limit -> positive (get_int "context" limit)
          | None -> None))

let output_of_entry entry =
  let positive = function
    | Some value when value > 0 -> Some value
    | _ -> None
  in
  match positive (get_int "max_completion_tokens" entry) with
  | Some _ as value -> value
  | None -> (
      match get "top_provider" entry with
      | Some top ->
          positive (get_int "max_completion_tokens" top)
      | None -> (
          match get "limit" entry with
          | Some limit -> positive (get_int "output" limit)
          | None -> None))

(* OpenRouter-style catalog metadata: architecture modalities
   ("text+image->text" or input_modalities list) and
   supported_parameters drive the opencode model entry, so
   vision/tool/reasoning models are not flattened to plain
   text models in /model. *)
let modalities_of_entry entry =
  let from_list =
    match get "architecture" entry with
    | Some arch -> strings_of (get "input_modalities" arch)
    | None -> []
  in
  if from_list <> [] then from_list
  else
    match get "architecture" entry with
    | Some arch -> (
        match get_string "modality" arch with
        | Some modality ->
            let input =
              match String.split_on_char '-' modality with
              | head :: _ -> head
              | [] -> modality
            in
            let parts =
              String.split_on_char '+' input
              |> List.map String.trim
              |> List.filter (fun part -> part <> "")
            in
            if parts = [] then [ "text" ] else parts
        | None -> [ "text" ])
    | None -> [ "text" ]

let supported_parameters entry =
  strings_of (get "supported_parameters" entry)

let eligible_models json =
  let entries =
    match json with
    | Json.Array items -> items
    | _ -> (
        match get "data" json with
        | Some (Json.Array items) -> items
        | _ -> [])
  in
  let seen = Hashtbl.create 64 in
  List.filter_map
    (fun entry ->
      let entry =
        match entry with
        | Json.String id -> Json.Object [ ("id", Json.String id) ]
        | _ -> entry
      in
      match get_string "id" entry with
      | None -> None
      | Some raw ->
          let id = String.trim raw in
          let normalized = String.lowercase_ascii id in
          let is_free =
            match get "isFree" entry with
            | Some (Json.Bool true) -> true
            | _ -> false
          in
          if
            id = "" || Hashtbl.mem seen normalized
            || not
                 (is_free || ends_with ":free" normalized
                 || ends_with "-free" normalized)
          then None
          else begin
            Hashtbl.add seen normalized ();
            let name =
              match get_string "name" entry with
              | Some name when String.trim name <> "" ->
                  String.trim name
              | _ -> id
            in
            let params = supported_parameters entry in
            Some
              {
                id;
                name;
                context = context_of_entry entry;
                output = output_of_entry entry;
                input_modalities = modalities_of_entry entry;
                tool_call =
                  List.mem "tools" params
                  || List.mem "tool_choice" params;
                reasoning =
                  List.mem "reasoning" params
                  || List.mem "include_reasoning" params;
              }
          end)
    entries

(* cxu web runtime default pick: kilo-auto/free, then any
   kilo-auto*, then the first model. *)
let preferred_model models =
  let ids = List.map (fun model -> model.id) models in
  match
    List.find_opt
      (fun id ->
        ends_with "kilo-auto/free" (String.lowercase_ascii id))
      ids
  with
  | Some _ as found -> found
  | None -> (
      match
        List.find_opt
          (fun id ->
            let lower = String.lowercase_ascii id in
            let needle = "kilo-auto" in
            let rec contains i =
              i + String.length needle <= String.length lower
              && (String.sub lower i (String.length needle)
                  = needle
                 || contains (i + 1))
            in
            contains 0)
          ids
      with
      | Some _ as found -> found
      | None -> List.nth_opt ids 0)

(* ---- catalog fetch ---- *)

let fetch_catalog () =
  let url = base_url () ^ "/models" in
  let command =
    String.concat " "
      [
        "curl";
        "-sS";
        "-m";
        "10";
        "-w";
        shell_quote "\nCXU_HTTP_STATUS:%{http_code}";
        "-H";
        shell_quote "Accept: application/json";
        "-H";
        shell_quote ("User-Agent: " ^ user_agent);
        shell_quote url;
        "2>/dev/null";
      ]
  in
  let ic = Unix.open_process_in command in
  let buf = Buffer.create 8192 in
  (try
     while true do
       Buffer.add_channel buf ic 8192
     done
   with End_of_file -> ());
  let status = Unix.close_process_in ic in
  let body = Buffer.contents buf in
  let body, http_status =
    let marker = "\nCXU_HTTP_STATUS:" in
    let mlen = String.length marker in
    let blen = String.length body in
    let rec find i =
      if i + mlen > blen then None
      else if String.sub body i mlen = marker then Some i
      else find (i + 1)
    in
    match find 0 with
    | Some index ->
        ( String.sub body 0 index,
          int_of_string_opt
            (String.trim
               (String.sub body (index + mlen)
                  (blen - index - mlen))) )
    | None -> (body, None)
  in
  match status with
  | Unix.WEXITED 0 -> (
      match http_status with
      | Some code when code < 200 || code >= 300 ->
          Error
            (Printf.sprintf
               "KiloCode Free models returned HTTP %d" code)
      | _ -> (
      match Json.parse body with
      | Ok json -> (
          match eligible_models json with
          | [] ->
              Error
                "KiloCode Free returned no eligible free models"
          | models -> Ok models)
      | Error error ->
          Error
            ("KiloCode models parse failed: "
            ^ Json.error_to_string error)))
  | _ -> Error ("curl failed fetching " ^ url)

(* ---- sync into opencode config ---- *)

let load_config () =
  let path = opencode_config_path () in
  if Sys.file_exists path then
    match Json.parse (read_file path) with
    | Ok (Json.Object _ as json) -> Ok json
    | Ok _ -> Error (path ^ " is not a JSON object")
    | Error error ->
        Error
          (path ^ " parse failed: " ^ Json.error_to_string error)
  else Ok (Json.Object [])

let save_config config =
  write_file ~perm:0o600 (opencode_config_path ())
    (Json.to_string_pretty config ^ "\n")

let provider_entry store models =
  let api_key = get_string_default "apiKey" "" store in
  Json.Object
    [
      (* openai-response protocol, fixed (cxu buildKiloCodeGroup) *)
      ("npm", Json.String "@ai-sdk/openai");
      ("name", Json.String provider_name);
      ( "options",
        Json.Object
          ([ ("baseURL", Json.String (base_url ())) ]
          @
          (* authType none by default: no apiKey unless the
             user explicitly set one *)
          (if api_key = "" then []
           else [ ("apiKey", Json.String api_key) ])
          @ [
              ( "headers",
                Json.Object
                  [ ("User-Agent", Json.String user_agent) ] );
            ]) );
      ( "models",
        Json.Object
          (List.map
             (fun model ->
               ( model.id,
                 Json.Object
                   ([ ("name", Json.String model.name);
                      ("tool_call", Json.Bool model.tool_call);
                      ("reasoning", Json.Bool model.reasoning);
                      ( "modalities",
                        Json.Object
                          [
                            ( "input",
                              Json.Array
                                (List.map
                                   (fun m -> Json.String m)
                                   model.input_modalities) );
                            ( "output",
                              Json.Array [ Json.String "text" ] );
                          ] );
                      (* ratio x0: free *)
                      ( "cost",
                        Json.Object
                          [
                            ("input", Json.Number "0");
                            ("output", Json.Number "0");
                          ] ) ]
                   @
                   let limit_fields =
                     (match model.context with
                      | Some context ->
                          [
                            ( "context",
                              Json.Number
                                (string_of_int context) );
                          ]
                      | None -> [])
                     @
                     match model.output with
                     | Some output ->
                         [
                           ( "output",
                             Json.Number (string_of_int output) );
                         ]
                     | None -> []
                   in
                   if limit_fields = [] then []
                   else [ ("limit", Json.Object limit_fields) ]) ))
             models) );
    ]

let sync store =
  match load_config () with
  | Error _ as error -> error
  | Ok config ->
      let models = models_of store in
      if models = [] then
        Error "no KiloCode free models yet (run /kilomodel-fetch)"
      else
        let existing =
          match get "provider" config with
          | Some (Json.Object fields) -> fields
          | _ -> []
        in
        let kept =
          List.filter
            (fun (name, _) -> name <> provider_id)
            existing
        in
        let config =
          set_field "provider"
            (Json.Object
               (kept
               @ [ (provider_id, provider_entry store models) ]))
            config
        in
        save_config config;
        Ok ()

let unsync () =
  match load_config () with
  | Error _ as error -> error
  | Ok config ->
      let existing =
        match get "provider" config with
        | Some (Json.Object fields) -> fields
        | _ -> []
      in
      let kept =
        List.filter (fun (name, _) -> name <> provider_id) existing
      in
      let config =
        set_field "provider" (Json.Object kept) config
      in
      let config =
        match get_string "model" config with
        | Some model
          when String.length model > String.length provider_id
               && String.sub model 0
                    (String.length provider_id + 1)
                  = provider_id ^ "/" ->
            remove_field "model" config
        | _ -> config
      in
      save_config config;
      Ok ()

let in_config () =
  match load_config () with
  | Ok config -> (
      match get "provider" config with
      | Some (Json.Object fields) ->
          List.mem_assoc provider_id fields
      | _ -> false)
  | Error _ -> false

(* ---- commands ---- *)

let help_lines =
  [
    "kilomodel - KiloCode free models (x0), split out of cxu";
    "  /kilomodel            fetch free models + sync + show";
    "  /kilomodel-fetch      fetch <base>/models, keep free, sync";
    "  /kilomodel-list       list stored free models";
    "  /kilomodel-sync       write provider kilocode into config";
    "  /kilomodel-use [id]   set default model (default kilo-auto/free)";
    "  /kilomodel-status     show state";
    "  /kilomodel-key [key]  optional api key (default: none)";
    "  /kilomodel-remove     remove provider kilocode from config";
    "  /kilomodel-test [id]  probe the model (POST /responses hi)";
    "base: " ^ default_base_url ^ "  protocol: openai-response";
    "auth: none  User-Agent: " ^ user_agent;
  ]

let command_names =
  [
    ("kilomodel", "KiloCode free models: fetch + sync + show");
    ("kilomodel-fetch", "Fetch KiloCode free models and sync");
    ("kilomodel-list", "List KiloCode free models");
    ("kilomodel-sync", "Sync KiloCode provider into config");
    ("kilomodel-use", "Use a KiloCode free model as default");
    ("kilomodel-status", "KiloCode free model status");
    ("kilomodel-key", "Set/clear optional KiloCode api key");
    ("kilomodel-remove", "Remove KiloCode provider from config");
    ("kilomodel-test", "Probe a KiloCode free model with hi");
    ("kilomodel-help", "KiloCode free model help");
  ]

let list_lines store =
  let models = models_of store in
  let default = get_string_default "defaultModel" "" store in
  if models = [] then
    [ "no KiloCode free models yet (run /kilomodel-fetch)" ]
  else
    Printf.sprintf "KiloCode free models (%d, x0):"
      (List.length models)
    :: List.map
         (fun model ->
           (if model.id = default then "* " else "  ")
           ^ provider_id ^ "/" ^ model.id
           ^
           (match model.context with
            | Some context ->
                Printf.sprintf "  (context %d)" context
            | None -> "")
           ^ (if model.tool_call then " [tools]" else "")
           ^ (if model.reasoning then " [reasoning]" else "")
           ^ if List.mem "image" model.input_modalities then
               " [vision]"
             else "")
         models

let do_fetch () =
  let store = load_store () in
  match fetch_catalog () with
  | Ok models ->
      let default =
        match get_string_default "defaultModel" "" store with
        | current
          when List.exists
                 (fun model -> model.id = current)
                 models ->
            current
        | _ -> Option.value (preferred_model models) ~default:""
      in
      let store =
        store |> (fun s -> with_models s models)
        |> set_field "baseUrl" (Json.String (base_url ()))
        |> set_field "fetchedAt"
             (Json.Number (string_of_int (now_ms ())))
        |> set_field "defaultModel" (Json.String default)
        |> set_field "source" (Json.String "catalog")
      in
      save_store store;
      (match sync store with
       | Ok () ->
           Ok
             (Printf.sprintf
                "fetched %d KiloCode free models, synced provider %s"
                (List.length models) provider_id
             :: list_lines store)
       | Error message -> Error message)
  | Error message ->
      (* keep a previously fetched catalog; otherwise fall
         back to the bundled cxu pi-relay defaults *)
      if models_of store <> [] then
        Error
          (message ^ " (kept previously fetched models)")
      else
        let models =
          List.map bare_model fallback_models
        in
        let store =
          store |> (fun s -> with_models s models)
          |> set_field "baseUrl" (Json.String (base_url ()))
          |> set_field "defaultModel"
               (Json.String
                  (Option.value (preferred_model models)
                     ~default:""))
          |> set_field "source" (Json.String "fallback")
        in
        save_store store;
        (match sync store with
         | Ok () ->
             Ok
               ((message
                ^ "; using bundled fallback free models, synced provider "
                ^ provider_id)
               :: list_lines store)
         | Error sync_error -> Error sync_error)

let do_use input =
  let store = load_store () in
  let store =
    if models_of store = [] then
      match do_fetch () with
      | Ok _ -> load_store ()
      | Error _ -> store
    else store
  in
  let models = models_of store in
  if models = [] then
    Error "no KiloCode free models yet (run /kilomodel-fetch)"
  else
    let wanted =
      match split_words input with
      | [] -> preferred_model models
      | word :: _ ->
          let bare =
            if
              String.length word > String.length provider_id
              && String.sub word 0
                   (String.length provider_id + 1)
                 = provider_id ^ "/"
            then
              String.sub word
                (String.length provider_id + 1)
                (String.length word - String.length provider_id
               - 1)
            else word
          in
          if
            List.exists (fun model -> model.id = bare) models
          then Some bare
          else None
    in
    match wanted with
    | None ->
        Error
          ("unknown KiloCode free model: " ^ String.trim input
         ^ " (see /kilomodel-list)")
    | Some model_id -> (
        let store =
          set_field "defaultModel" (Json.String model_id) store
        in
        save_store store;
        match sync store with
        | Error _ as error -> error
        | Ok () -> (
            match load_config () with
            | Error _ as error -> error
            | Ok config ->
                let full = provider_id ^ "/" ^ model_id in
                save_config
                  (set_field "model" (Json.String full) config);
                Ok [ "default model: " ^ full ]))

let status_lines () =
  let store = load_store () in
  let models = models_of store in
  let fetched_at =
    Option.value (get_int "fetchedAt" store) ~default:0
  in
  [
    "KiloCode free models (kilomodel plugin)";
    "  base: " ^ base_url ();
    "  protocol: openai-response (@ai-sdk/openai), ratio x0";
    "  auth: "
    ^ (if get_string_default "apiKey" "" store = "" then "none"
       else "api key " ^ mask_key (get_string_default "apiKey" "" store));
    "  User-Agent: " ^ user_agent;
    Printf.sprintf "  models: %d (source %s)" (List.length models)
      (get_string_default "source" "none" store);
    "  default: "
    ^ (match get_string_default "defaultModel" "" store with
       | "" -> "(none)"
       | model -> provider_id ^ "/" ^ model);
    "  fetchedAt: "
    ^ (if fetched_at = 0 then "never"
       else string_of_int fetched_at);
    "  in config: " ^ if in_config () then "yes" else "no";
    "  store: " ^ store_path ();
  ]

(* Real probe: POST <base>/responses (openai-response
   protocol) with the same headers inference uses; reports
   status, latency and the reply text snippet. *)
let do_test input =
  let store = load_store () in
  let models = models_of store in
  let model_id =
    match split_words input with
    | word :: _ ->
        let bare =
          if
            String.length word > String.length provider_id
            && String.sub word 0 (String.length provider_id + 1)
               = provider_id ^ "/"
          then
            String.sub word (String.length provider_id + 1)
              (String.length word - String.length provider_id - 1)
          else word
        in
        Some bare
    | [] -> (
        match get_string_default "defaultModel" "" store with
        | "" -> preferred_model models
        | default -> Some default)
  in
  match model_id with
  | None ->
      Error "no KiloCode free models yet (run /kilomodel-fetch)"
  | Some model_id ->
      let payload =
        Json.to_string
          (Json.Object
             [
               ("model", Json.String model_id);
               ("input", Json.String "hi");
               ("max_output_tokens", Json.Number "64");
             ])
      in
      let api_key = get_string_default "apiKey" "" store in
      let command =
        String.concat " "
          ([
             "curl";
             "-sS";
             "-m";
             "60";
             "-w";
             shell_quote "\nCXU_HTTP_STATUS:%{http_code}";
             "-H";
             shell_quote "Content-Type: application/json";
             "-H";
             shell_quote ("User-Agent: " ^ user_agent);
           ]
          @ (if api_key = "" then []
             else
               [
                 "-H";
                 shell_quote ("Authorization: Bearer " ^ api_key);
               ])
          @ [
              "--data-binary";
              shell_quote payload;
              shell_quote (base_url () ^ "/responses");
              "2>/dev/null";
            ])
      in
      let started = Unix.gettimeofday () in
      let ic = Unix.open_process_in command in
      let buf = Buffer.create 8192 in
      (try
         while true do
           Buffer.add_channel buf ic 8192
         done
       with End_of_file -> ());
      let status = Unix.close_process_in ic in
      let elapsed_ms =
        int_of_float ((Unix.gettimeofday () -. started) *. 1000.)
      in
      let raw = Buffer.contents buf in
      let marker = "\nCXU_HTTP_STATUS:" in
      let mlen = String.length marker in
      let rlen = String.length raw in
      let rec find i =
        if i + mlen > rlen then None
        else if String.sub raw i mlen = marker then Some i
        else find (i + 1)
      in
      let body, http_status =
        match find 0 with
        | Some index ->
            ( String.sub raw 0 index,
              int_of_string_opt
                (String.trim
                   (String.sub raw (index + mlen)
                      (rlen - index - mlen))) )
        | None -> (raw, None)
      in
      (match (status, http_status) with
       | Unix.WEXITED 0, Some code when code >= 200 && code < 300
         ->
           let text =
             match Json.parse body with
             | Ok json -> (
                 match get_string "output_text" json with
                 | Some text -> text
                 | None -> (
                     match get "output" json with
                     | Some (Json.Array items) ->
                         List.concat_map
                           (fun item ->
                             match get "content" item with
                             | Some (Json.Array parts) ->
                                 List.filter_map
                                   (get_string "text")
                                   parts
                             | _ -> [])
                           items
                         |> String.concat ""
                     | _ -> ""))
             | Error _ -> ""
           in
           let snippet =
             let text = String.trim text in
             if String.length text > 120 then
               String.sub text 0 120 ^ "..."
             else text
           in
           Ok
             [
               Printf.sprintf
                 "kilomodel test ok: %s/%s HTTP %d in %dms%s"
                 provider_id model_id code elapsed_ms
                 (if snippet = "" then ""
                  else " reply: " ^ snippet);
             ]
       | _, Some code ->
           let snippet =
             let text = String.trim body in
             if String.length text > 200 then
               String.sub text 0 200 ^ "..."
             else text
           in
           Error
             (Printf.sprintf
                "kilomodel test failed: %s/%s HTTP %d in %dms: %s"
                provider_id model_id code elapsed_ms snippet)
       | _ ->
           Error
             (Printf.sprintf
                "kilomodel test failed: %s/%s curl error in %dms"
                provider_id model_id elapsed_ms))

let exec name input =
  match name with
  | "kilomodel" | "kilomodel-fetch" -> do_fetch ()
  | "kilomodel-list" -> Ok (list_lines (load_store ()))
  | "kilomodel-sync" -> (
      let store = load_store () in
      match sync store with
      | Ok () ->
          Ok
            [
              Printf.sprintf
                "synced provider %s (%d free models) into %s"
                provider_id
                (List.length (models_of store))
                (opencode_config_path ());
            ]
      | Error _ as error -> error)
  | "kilomodel-use" -> do_use input
  | "kilomodel-status" -> Ok (status_lines ())
  | "kilomodel-key" -> (
      let store = load_store () in
      match split_words input with
      | [] ->
          let key = get_string_default "apiKey" "" store in
          Ok
            [
              "api key: "
              ^ if key = "" then "none (authType none)"
                else mask_key key;
            ]
      | [ "clear" ] | [ "none" ] ->
          let store = set_field "apiKey" (Json.String "") store in
          save_store store;
          (match sync store with
           | Ok () -> Ok [ "api key cleared (authType none)" ]
           | Error _ -> Ok [ "api key cleared (authType none)" ])
      | key :: _ ->
          let store =
            set_field "apiKey" (Json.String key) store
          in
          save_store store;
          (match sync store with
           | Ok () ->
               Ok [ "api key set: " ^ mask_key key ]
           | Error _ ->
               Ok
                 [
                   "api key set: " ^ mask_key key
                   ^ " (sync pending /kilomodel-fetch)";
                 ]))
  | "kilomodel-remove" -> (
      match unsync () with
      | Ok () ->
          Ok
            [
              "removed provider " ^ provider_id ^ " from "
              ^ opencode_config_path ();
            ]
      | Error _ as error -> error)
  | "kilomodel-test" -> do_test input
  | "kilomodel-help" -> Ok help_lines
  | _ -> Error ("unknown kilomodel command: " ^ name)
