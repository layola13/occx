(* External-agent config migration slice: semantic 1:1 of
   codex-rs/external-agent-migration/src/{config_values,mcp,
   rewrite,scope,utils}.rs (upstream 52baeae), the config
   translation half of that crate (external settings / MCP JSON
   -> codex config.toml values, migrated-text term rewriting,
   migration scope boundary).  Detection, hooks, plugins,
   sessions, memory and service orchestration stay with their
   owning tracks and are not claimed here.

   Adaptations are harness-shape only: mutable TOML tables
   become value-returning functions, io::Error becomes its
   message string, serde_json::Value reuses
   Codex_config_json_value_conversion.json_value (object keys
   sorted, serde_json's default BTreeMap Map; workspace
   feature unification may enable preserve_order upstream,
   table equality there is order-insensitive), and linkify's
   LinkFinder (url_must_have_scheme = false) is emulated for
   scheme / www / bare-domain / email links with trailing
   punctuation and unbalanced-bracket trimming. *)

module Toml = Codex_toml
module Json = Codex_config_json_value_conversion

type json_value = Json.json_value

let external_agent_mcp_config_file = ".mcp.json"
let external_agent_project_config_file = ".claude.json"

(* ---------- JSON parsing (serde_json::from_str shape) ---------- *)

exception Json_error of string

let parse_json text : (json_value, string) result =
  let n = String.length text in
  let pos = ref 0 in
  let fail msg = raise (Json_error msg) in
  let peek () = if !pos < n then Some text.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (text.[!pos] = ' ' || text.[!pos] = '\t' || text.[!pos] = '\n'
        || text.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect_literal lit value =
    let m = String.length lit in
    if !pos + m <= n && String.sub text !pos m = lit then (
      pos := !pos + m;
      value)
    else fail "expected value"
  in
  let utf8_of_codepoint cp =
    let buf = Buffer.create 4 in
    if cp < 0x80 then Buffer.add_char buf (Char.chr cp)
    else if cp < 0x800 then (
      Buffer.add_char buf (Char.chr (0xC0 lor (cp lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
    else if cp < 0x10000 then (
      Buffer.add_char buf (Char.chr (0xE0 lor (cp lsr 12)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))
    else (
      Buffer.add_char buf (Char.chr (0xF0 lor (cp lsr 18)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 12) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))));
    Buffer.contents buf
  in
  let parse_string () =
    (* assumes opening quote at pos *)
    incr pos;
    let buf = Buffer.create 32 in
    let rec loop () =
      if !pos >= n then fail "EOF while parsing a string";
      match text.[!pos] with
      | '"' -> incr pos
      | '\\' ->
          incr pos;
          if !pos >= n then fail "EOF while parsing a string";
          (match text.[!pos] with
          | '"' -> Buffer.add_char buf '"'
          | '\\' -> Buffer.add_char buf '\\'
          | '/' -> Buffer.add_char buf '/'
          | 'b' -> Buffer.add_char buf '\b'
          | 'f' -> Buffer.add_char buf '\012'
          | 'n' -> Buffer.add_char buf '\n'
          | 'r' -> Buffer.add_char buf '\r'
          | 't' -> Buffer.add_char buf '\t'
          | 'u' ->
              if !pos + 4 >= n then fail "EOF while parsing a string";
              let hex = String.sub text (!pos + 1) 4 in
              let cp =
                match int_of_string_opt ("0x" ^ hex) with
                | Some v -> v
                | None -> fail "invalid escape"
              in
              pos := !pos + 4;
              if cp >= 0xD800 && cp <= 0xDBFF then (
                (* surrogate pair *)
                if
                  !pos + 6 < n && text.[!pos + 1] = '\\'
                  && text.[!pos + 2] = 'u'
                then (
                  let hex2 = String.sub text (!pos + 3) 4 in
                  match int_of_string_opt ("0x" ^ hex2) with
                  | Some lo when lo >= 0xDC00 && lo <= 0xDFFF ->
                      pos := !pos + 6;
                      Buffer.add_string buf
                        (utf8_of_codepoint
                           (0x10000 + ((cp - 0xD800) lsl 10) + (lo - 0xDC00)))
                  | _ -> fail "unexpected end of hex escape")
                else fail "unexpected end of hex escape")
              else Buffer.add_string buf (utf8_of_codepoint cp)
          | _ -> fail "invalid escape");
          incr pos;
          loop ()
      | c when c < '\x20' -> fail "control character in string"
      | c ->
          Buffer.add_char buf c;
          incr pos;
          loop ()
    in
    loop ();
    Buffer.contents buf
  in
  let parse_number () =
    let start = !pos in
    if peek () = Some '-' then incr pos;
    (match peek () with
    | Some '0' -> incr pos
    | Some c when c >= '1' && c <= '9' ->
        while
          match peek () with
          | Some c -> c >= '0' && c <= '9'
          | None -> false
        do
          incr pos
        done
    | _ -> fail "invalid number");
    if peek () = Some '.' then (
      incr pos;
      match peek () with
      | Some c when c >= '0' && c <= '9' ->
          while
            match peek () with
            | Some c -> c >= '0' && c <= '9'
            | None -> false
          do
            incr pos
          done
      | _ -> fail "invalid number");
    (match peek () with
    | Some ('e' | 'E') ->
        incr pos;
        (match peek () with Some ('+' | '-') -> incr pos | _ -> ());
        (match peek () with
        | Some c when c >= '0' && c <= '9' ->
            while
              match peek () with
              | Some c -> c >= '0' && c <= '9'
              | None -> false
            do
              incr pos
            done
        | _ -> fail "invalid number")
    | _ -> ());
    Json.Json_number (String.sub text start (!pos - start))
  in
  let rec parse_value () =
    skip_ws ();
    match peek () with
    | None -> fail "EOF while parsing a value"
    | Some '{' ->
        incr pos;
        skip_ws ();
        if peek () = Some '}' then (
          incr pos;
          Json.Json_object [])
        else
          let rec entries acc =
            skip_ws ();
            (match peek () with
            | Some '"' -> ()
            | _ -> fail "key must be a string");
            let key = parse_string () in
            skip_ws ();
            (match peek () with
            | Some ':' -> incr pos
            | _ -> fail "expected `:`");
            let value = parse_value () in
            (* serde_json Map insert: repeated key, last wins *)
            let acc =
              (key, value) :: List.remove_assoc key acc
            in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                entries acc
            | Some '}' ->
                incr pos;
                Json.Json_object
                  (List.sort (fun (a, _) (b, _) -> compare a b) acc)
            | _ -> fail "expected `,` or `}`"
          in
          entries []
    | Some '[' ->
        incr pos;
        skip_ws ();
        if peek () = Some ']' then (
          incr pos;
          Json.Json_array [])
        else
          let rec items acc =
            let value = parse_value () in
            skip_ws ();
            match peek () with
            | Some ',' ->
                incr pos;
                items (value :: acc)
            | Some ']' ->
                incr pos;
                Json.Json_array (List.rev (value :: acc))
            | _ -> fail "expected `,` or `]`"
          in
          items []
    | Some '"' -> Json.Json_string (parse_string ())
    | Some 't' -> expect_literal "true" (Json.Json_bool true)
    | Some 'f' -> expect_literal "false" (Json.Json_bool false)
    | Some 'n' -> expect_literal "null" Json.Json_null
    | Some ('-' | '0' .. '9') -> parse_number ()
    | Some _ -> fail "expected value"
  in
  try
    let value = parse_value () in
    skip_ws ();
    if !pos <> n then fail "trailing characters";
    Ok value
  with Json_error msg -> Error msg

let json_get value key =
  match value with
  | Json.Json_object entries -> List.assoc_opt key entries
  | _ -> None

let json_as_object = function
  | Json.Json_object entries -> Some entries
  | _ -> None

(* serde_json::Value Display, for the json_string fallback
   (value.to_string() on non-string scalars / containers). *)
let rec json_display = function
  | Json.Json_null -> "null"
  | Json.Json_bool b -> if b then "true" else "false"
  | Json.Json_number spelling -> spelling
  | Json.Json_string s -> "\"" ^ s ^ "\""
  | Json.Json_array items ->
      "[" ^ String.concat "," (List.map json_display items) ^ "]"
  | Json.Json_object entries ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) -> "\"" ^ k ^ "\":" ^ json_display v)
             entries)
      ^ "}"

(* ---------- config_values.rs ---------- *)

let rec merge_missing_toml_values existing incoming :
    (Toml.value * bool, string) result =
  match (existing, incoming) with
  | Toml.Table existing_table, Toml.Table incoming_table ->
      let rec go table changed = function
        | [] -> Ok (Toml.Table table, changed)
        | (key, incoming_value) :: rest -> (
            match List.assoc_opt key table with
            | Some (Toml.Table _ as existing_value) -> (
                match incoming_value with
                | Toml.Table _ -> (
                    match
                      merge_missing_toml_values existing_value incoming_value
                    with
                    | Error e -> Error e
                    | Ok (merged, sub_changed) ->
                        let table =
                          List.map
                            (fun (k, v) ->
                              if k = key then (k, merged) else (k, v))
                            table
                        in
                        go table (changed || sub_changed) rest)
                | _ -> go table changed rest)
            | Some _ -> go table changed rest
            | None -> go (table @ [ (key, incoming_value) ]) true rest)
      in
      go existing_table false incoming_table
  | _ ->
      Error "expected TOML table while merging migrated config values"

let merge_missing_mcp_servers existing incoming :
    (Toml.value * string list, string) result =
  match (existing, incoming) with
  | Toml.Table existing_root, Toml.Table incoming_root -> (
      match List.assoc_opt "mcp_servers" incoming_root with
      | None -> Ok (existing, [])
      | Some (Toml.Table incoming_servers) -> (
          match List.assoc_opt "mcp_servers" existing_root with
          | None ->
              Ok
                ( Toml.Table
                    (existing_root
                    @ [ ("mcp_servers", Toml.Table incoming_servers) ]),
                  List.map fst incoming_servers )
          | Some (Toml.Table existing_servers) ->
              let merged, names =
                List.fold_left
                  (fun (servers, names) (name, server) ->
                    if List.mem_assoc name servers then (servers, names)
                    else (servers @ [ (name, server) ], names @ [ name ]))
                  (existing_servers, []) incoming_servers
              in
              let root =
                List.map
                  (fun (k, v) ->
                    if k = "mcp_servers" then (k, Toml.Table merged)
                    else (k, v))
                  existing_root
              in
              Ok (Toml.Table root, names)
          | Some _ ->
              (* existing mcp_servers is not a table: upstream
                 returns Ok(empty) and leaves it untouched *)
              Ok (existing, []))
      | Some _ ->
          Error "expected migrated MCP servers to be a TOML table")
  | Toml.Table _, _ -> Error "expected migrated MCP config to be a TOML table"
  | _ -> Error "expected existing config to be a TOML table"

let trim_end s =
  let rec go i =
    if i > 0 then
      match s.[i - 1] with
      | ' ' | '\t' | '\n' | '\r' -> go (i - 1)
      | _ -> i
    else i
  in
  String.sub s 0 (go (String.length s))

let write_toml_file path value : (unit, string) result =
  let serialized = Toml.to_string value in
  let contents = trim_end serialized ^ "\n" in
  try
    let oc = open_out_bin path in
    output_string oc contents;
    close_out oc;
    Ok ()
  with Sys_error msg -> Error msg

let migrated_mcp_server_names value =
  match value with
  | Toml.Table root -> (
      match List.assoc_opt "mcp_servers" root with
      | Some (Toml.Table servers) -> List.map fst servers
      | _ -> [])
  | _ -> []

let is_empty_toml_table = function
  | Toml.Table table -> table = []
  | Toml.String _ | Toml.Integer _ | Toml.Float _ | Toml.Boolean _
  | Toml.Datetime _ | Toml.Array _ ->
      false

(* ---------- mcp.rs ---------- *)

let parse_env_placeholder value =
  let n = String.length value in
  if n < 3 || String.sub value 0 2 <> "${" || value.[n - 1] <> '}' then None
  else
    let inner = String.sub value 2 (n - 3) in
    let name =
      match String.index_opt inner ':' with
      | Some i
        when i + 1 < String.length inner && inner.[i + 1] = '-' ->
          String.sub inner 0 i
      | _ -> inner
    in
    let m = String.length name in
    if m = 0 then None
    else
      let first = name.[0] in
      if not (first = '_' || (first >= 'a' && first <= 'z')
              || (first >= 'A' && first <= 'Z'))
      then None
      else
        let rec ok i =
          i >= m
          ||
          let c = name.[i] in
          (c = '_' || (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
          || (c >= '0' && c <= '9'))
          && ok (i + 1)
        in
        if ok 1 then Some name else None

let contains_env_placeholder value =
  let n = String.length value in
  let rec go i =
    i + 1 < n && ((value.[i] = '$' && value.[i + 1] = '{') || go (i + 1))
  in
  go 0

let json_string = function
  | Json.Json_null -> None
  | Json.Json_string s -> Some s
  | Json.Json_bool b -> Some (if b then "true" else "false")
  | Json.Json_number spelling -> Some spelling
  | Json.Json_array _ | Json.Json_object _ -> None

let json_string_vec = function
  | Json.Json_array values -> List.filter_map json_string values
  | value -> ( match json_string value with Some s -> [ s ] | None -> [])

let append_env_config table env =
  let rec go table static_env env_vars = function
    | [] ->
        let table =
          if env_vars = [] then table
          else
            table
            @ [ ( "env_vars",
                  Toml.Array (List.map (fun s -> Toml.String s) env_vars) )
              ]
        in
        let table =
          if static_env = [] then table
          else table @ [ ("env", Toml.Table static_env) ]
        in
        Some table
    | (key, value) :: rest ->
        let env_value =
          match json_string value with
          | Some s -> s
          | None -> json_display value
        in
        if parse_env_placeholder env_value = Some key then
          go table static_env (env_vars @ [ key ]) rest
        else if contains_env_placeholder env_value then None
        else go table (static_env @ [ (key, Toml.String env_value) ]) env_vars rest
  in
  go table [] [] env

let append_header_config table headers =
  let rec go table static_headers env_headers = function
    | [] ->
        let table =
          if static_headers = [] then table
          else table @ [ ("http_headers", Toml.Table static_headers) ]
        in
        let table =
          if env_headers = [] then table
          else table @ [ ("env_http_headers", Toml.Table env_headers) ]
        in
        Some table
    | (key, value) :: rest ->
        let header_value =
          match json_string value with
          | Some s -> s
          | None -> json_display value
        in
        let bearer_env =
          if String.lowercase_ascii key = "authorization" then
            let prefix = "Bearer " in
            let plen = String.length prefix in
            if
              String.length header_value >= plen
              && String.sub header_value 0 plen = prefix
            then
              parse_env_placeholder
                (String.sub header_value plen
                   (String.length header_value - plen))
            else None
          else None
        in
        (match bearer_env with
        | Some token_env ->
            go
              (table @ [ ("bearer_token_env_var", Toml.String token_env) ])
              static_headers env_headers rest
        | None -> (
            match parse_env_placeholder header_value with
            | Some env_var ->
                go table static_headers
                  (env_headers @ [ (key, Toml.String env_var) ])
                  rest
            | None ->
                if contains_env_placeholder header_value then None
                else
                  go table
                    (static_headers @ [ (key, Toml.String header_value) ])
                    env_headers rest))
  in
  go table [] [] headers

let mcp_server_is_disabled server_name server_config enabled_servers
    disabled_servers =
  (match List.assoc_opt "enabled" server_config with
  | Some (Json.Json_bool enabled) -> not enabled
  | _ -> false)
  || (match List.assoc_opt "disabled" server_config with
     | Some (Json.Json_bool disabled) -> disabled
     | _ -> false)
  || (enabled_servers <> [] && not (List.mem server_name enabled_servers))
  || List.mem server_name disabled_servers

let mcp_server_toml_table server_name server_config enabled_servers
    disabled_servers =
  match server_config with
  | None -> None
  | Some server_config ->
      let transport_type =
        match List.assoc_opt "type" server_config with
        | Some (Json.Json_string s) -> Some s
        | _ -> None
      in
      if
        mcp_server_is_disabled server_name server_config enabled_servers
          disabled_servers
      then None
      else
        let command =
          match List.assoc_opt "command" server_config with
          | Some v -> json_string v
          | None -> None
        in
        (match command with
        | Some command ->
            if
              not
                (transport_type = None || transport_type = Some "stdio")
            then None
            else if contains_env_placeholder command then None
            else
              let table = [ ("command", Toml.String command) ] in
              let table =
                match List.assoc_opt "args" server_config with
                | None -> Some table
                | Some args ->
                    let args = json_string_vec args in
                    if List.exists contains_env_placeholder args then None
                    else if args = [] then Some table
                    else
                      Some
                        (table
                        @ [ ( "args",
                              Toml.Array
                                (List.map (fun s -> Toml.String s) args) )
                          ])
              in
              (match table with
              | None -> None
              | Some table -> (
                  match List.assoc_opt "env" server_config with
                  | Some (Json.Json_object env) ->
                      append_env_config table env
                  | _ -> Some table))
        | None -> (
            let url =
              match List.assoc_opt "url" server_config with
              | Some v -> json_string v
              | None -> None
            in
            match url with
            | None -> None
            | Some url ->
                if
                  not
                    (transport_type = None
                    || transport_type = Some "http"
                    || transport_type = Some "streamable_http")
                then None
                else if contains_env_placeholder url then None
                else
                  let table = [ ("url", Toml.String url) ] in
                  match List.assoc_opt "headers" server_config with
                  | Some (Json.Json_object headers) ->
                      append_header_config table headers
                  | _ -> Some table))

(* BTreeMap<String, JsonValue>: sorted by server name *)
let sort_servers servers =
  List.sort (fun (a, _) (b, _) -> compare a b) servers

let build_mcp_config mcp_servers settings =
  if mcp_servers = [] then Toml.Table []
  else
    let enabled_servers =
      match settings with
      | Some settings -> (
          match json_get settings "enabledMcpjsonServers" with
          | Some v -> json_string_vec v
          | None -> [])
      | None -> []
    in
    let disabled_servers =
      match settings with
      | Some settings -> (
          match json_get settings "disabledMcpjsonServers" with
          | Some v -> json_string_vec v
          | None -> [])
      | None -> []
    in
    let servers =
      List.filter_map
        (fun (server_name, server_config) ->
          match
            mcp_server_toml_table server_name
              (json_as_object server_config)
              enabled_servers disabled_servers
          with
          | Some table -> Some (server_name, Toml.Table table)
          | None -> None)
        (sort_servers mcp_servers)
    in
    if servers = [] then Toml.Table []
    else Toml.Table [ ("mcp_servers", Toml.Table servers) ]

type mcp_server_merge = Overwrite | Preserve_existing

let append_mcp_servers_from_value value servers merge =
  match json_get value "mcpServers" with
  | Some (Json.Json_object mcp_servers) ->
      List.fold_left
        (fun servers (name, config) ->
          match merge with
          | Overwrite -> (name, config) :: List.remove_assoc name servers
          | Preserve_existing ->
              if List.mem_assoc name servers then servers
              else (name, config) :: servers)
        servers mcp_servers
  | _ -> servers

let project_path_matches_source_root project_path source_root =
  if project_path = source_root then true
  else
    match
      ( (try Some (Unix.realpath project_path) with Unix.Unix_error _ -> None),
        try Some (Unix.realpath source_root) with Unix.Unix_error _ -> None )
    with
    | Some a, Some b -> a = b
    | _ -> false

let read_file path =
  try
    let ic = open_in_bin path in
    let len = in_channel_length ic in
    let contents = really_input_string ic len in
    close_in ic;
    Ok contents
  with Sys_error msg -> Error msg

let is_file path =
  try (Unix.stat path).Unix.st_kind = Unix.S_REG
  with Unix.Unix_error _ -> false

let read_mcp_json_file source_file =
  match read_file source_file with
  | Error e -> Error e
  | Ok raw -> (
      match parse_json raw with
      | Ok parsed -> Ok parsed
      | Error e -> Error ("invalid MCP config: " ^ e))

let append_external_agent_project_mcp_servers source_file source_root servers =
  if not (is_file source_file) then Ok servers
  else
    match read_mcp_json_file source_file with
    | Error e -> Error e
    | Ok parsed -> (
        match json_get parsed "projects" with
        | Some (Json.Json_object projects) ->
            Ok
              (List.fold_left
                 (fun servers (project_path, project_config) ->
                   if project_path_matches_source_root project_path source_root
                   then
                     append_mcp_servers_from_value project_config servers
                       Preserve_existing
                   else servers)
                 servers projects)
        | _ -> Ok servers)

let read_external_mcp_servers source_root external_agent_home =
  let rec go servers = function
    | [] -> Ok servers
    | relative_path :: rest ->
        let source_file = Filename.concat source_root relative_path in
        if not (is_file source_file) then go servers rest
        else
          match read_mcp_json_file source_file with
          | Error e -> Error e
          | Ok parsed ->
              let servers =
                append_mcp_servers_from_value parsed servers Overwrite
              in
              let servers =
                if relative_path = external_agent_project_config_file then
                  match json_get parsed "projects" with
                  | Some (Json.Json_object projects) ->
                      List.fold_left
                        (fun servers (project_path, project_config) ->
                          if
                            project_path_matches_source_root project_path
                              source_root
                          then
                            append_mcp_servers_from_value project_config
                              servers Overwrite
                          else servers)
                        servers projects
                  | _ -> servers
                else servers
              in
              go servers rest
  in
  match
    go []
      [ external_agent_mcp_config_file; external_agent_project_config_file ]
  with
  | Error e -> Error e
  | Ok servers -> (
      match external_agent_home with
      | Some home -> (
          let root = Filename.dirname home in
          (* Path::parent of a bare name is Some("") upstream;
             Filename.dirname agrees.  Root itself has no parent. *)
          if home = "/" || root = source_root then Ok servers
          else
            append_external_agent_project_mcp_servers
              (Filename.concat root external_agent_project_config_file)
              source_root servers)
      | None -> Ok servers)

let build_mcp_config_from_external source_root external_agent_home settings =
  match read_external_mcp_servers source_root external_agent_home with
  | Error e -> Error e
  | Ok servers -> Ok (build_mcp_config servers settings)

let build_mcp_config_from_json_file source_file =
  if not (is_file source_file) then Ok (Toml.Table [])
  else
    match read_mcp_json_file source_file with
    | Error e -> Error e
    | Ok parsed ->
        let servers =
          append_mcp_servers_from_value parsed [] Overwrite
        in
        Ok (build_mcp_config servers None)

(* ---------- rewrite.rs (linkify emulation) ---------- *)

type rewrite_profile = {
  doc_file_name : string;
  term_variants : string list;
  case_sensitive_term_variants : string list;
}

let rewrite_profile doc_file_name term_variants =
  { doc_file_name; term_variants; case_sensitive_term_variants = [] }

let with_case_sensitive_term_variants profile variants =
  { profile with case_sensitive_term_variants = variants }

let is_word_byte c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_'

let replace_with_boundaries ~case_insensitive input needle replacement =
  if needle = "" then input
  else
    let haystack =
      if case_insensitive then String.lowercase_ascii input else input
    in
    let needle_cmp =
      if case_insensitive then String.lowercase_ascii needle else needle
    in
    let n = String.length input and m = String.length needle in
    let buf = Buffer.create n in
    let last_emitted = ref 0 in
    let search_start = ref 0 in
    let find_from start =
      let rec go i =
        if i + m > n then None
        else if String.sub haystack i m = needle_cmp then Some i
        else go (i + 1)
      in
      go start
    in
    let rec loop () =
      match find_from !search_start with
      | None -> ()
      | Some start ->
          let stop = start + m in
          let boundary_before =
            start = 0 || not (is_word_byte input.[start - 1])
          in
          let boundary_after =
            stop = n || not (is_word_byte input.[stop])
          in
          if boundary_before && boundary_after then (
            Buffer.add_substring buf input !last_emitted
              (start - !last_emitted);
            Buffer.add_string buf replacement;
            last_emitted := stop);
          search_start := if case_insensitive then start + 1 else stop;
          loop ()
    in
    loop ();
    if !last_emitted = 0 then input
    else (
      Buffer.add_substring buf input !last_emitted (n - !last_emitted);
      Buffer.contents buf)

let rewrite_terms profile content =
  let rewritten =
    replace_with_boundaries ~case_insensitive:true content
      profile.doc_file_name "AGENTS.md"
  in
  let rewritten =
    List.fold_left
      (fun acc from ->
        replace_with_boundaries ~case_insensitive:true acc from "Codex")
      rewritten profile.term_variants
  in
  List.fold_left
    (fun acc from ->
      replace_with_boundaries ~case_insensitive:false acc from "Codex")
    rewritten profile.case_sensitive_term_variants

(* Link spans (start, stop) as linkify with
   url_must_have_scheme = false finds them: scheme:// URLs,
   mailto:, www. hosts, bare domains with a known TLD, and
   email addresses.  Trailing punctuation and unbalanced
   closing brackets are trimmed from the span. *)
let known_tlds =
  [ "com"; "org"; "net"; "io"; "dev"; "md"; "rs"; "ai"; "co"; "app";
    "edu"; "gov"; "info"; "me"; "tv"; "us"; "uk"; "de"; "jp"; "cn";
    "xyz"; "site"; "online"; "tech"; "blog"; "page"; "sh"; "gg" ]

let find_links content =
  let n = String.length content in
  let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') in
  let is_alnum c = is_alpha c || (c >= '0' && c <= '9') in
  let lower = String.lowercase_ascii content in
  let starts_with_at i prefix =
    let m = String.length prefix in
    i + m <= n && String.sub lower i m = prefix
  in
  (* URL body: runs until whitespace or a delimiter that can
     never appear unescaped in a linkified URL.  Non-ASCII
     letters stay (linkify keeps é in a path); unicode quotes
     and brackets terminate. *)
  let url_stop_at i =
    let c = content.[i] in
    if
      c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '<' || c = '>'
      || c = '"' || c = '`' || c = '|'
    then true
    else if Char.code c >= 0x80 then
      (* UTF-8 lead bytes for ‘’“”«»‹› and CJK punctuation *)
      let seq len = if i + len <= n then String.sub content i len else "" in
      List.mem (seq 3)
        [ "\xe2\x80\x98"; "\xe2\x80\x99"; "\xe2\x80\x9c"; "\xe2\x80\x9d";
          "\xe3\x80\x82"; "\xef\xbc\x8c"; "\xe3\x80\x81" ]
      || List.mem (seq 2) [ "\xc2\xab"; "\xc2\xbb" ]
    else false
  in
  let trim_link_end start stop =
    let count c upto =
      let rec go i acc =
        if i >= upto then acc
        else go (i + 1) (if content.[i] = c then acc + 1 else acc)
      in
      go start 0
    in
    let rec go stop =
      if stop <= start then stop
      else
        let c = content.[stop - 1] in
        if
          List.mem c [ '.'; ','; ';'; ':'; '!'; '?'; '\''; '"'; '*'; '~' ]
        then go (stop - 1)
        else if c = ')' && count ')' stop > count '(' stop then go (stop - 1)
        else if c = ']' && count ']' stop > count '[' stop then go (stop - 1)
        else if c = '}' && count '}' stop > count '{' stop then go (stop - 1)
        else stop
    in
    go stop
  in
  let scan_url_body start =
    let rec go i = if i < n && not (url_stop_at i) then go (i + 1) else i in
    trim_link_end start (go start)
  in
  (* domain labels starting at i: returns (stop, last_label) *)
  let scan_domain i =
    let label_start = ref i in
    let last_label = ref "" in
    let labels = ref 0 in
    let stop = ref i in
    let rec loop () =
      let j = ref !label_start in
      while !j < n && (is_alnum content.[!j] || content.[!j] = '-') do
        incr j
      done;
      if !j = !label_start then ()
      else (
        last_label :=
          String.lowercase_ascii
            (String.sub content !label_start (!j - !label_start));
        incr labels;
        stop := !j;
        if !j < n && content.[!j] = '.' then (
          label_start := !j + 1;
          loop ()))
    in
    loop ();
    (!stop, !labels, !last_label)
  in
  let boundary_before i =
    i = 0
    ||
    let c = content.[i - 1] in
    not (is_alnum c || c = '_' || c = '@' || c = '.' || c = '-' || c = '/')
  in
  let try_link_at i =
    if not (boundary_before i) then None
    else if starts_with_at i "mailto:" then
      let stop = scan_url_body i in
      if stop > i + 7 then Some stop else None
    else if starts_with_at i "www." then
      let stop, labels, _ = scan_domain (i + 4) in
      if labels >= 2 then Some (scan_url_body i) else (
        ignore stop;
        None)
    else if is_alpha content.[i] then (
      (* scheme:// *)
      let j = ref i in
      while
        !j < n
        && (is_alnum content.[!j] || content.[!j] = '+'
           || content.[!j] = '-' || content.[!j] = '.')
      do
        incr j
      done;
      if
        !j + 2 < n && content.[!j] = ':' && content.[!j + 1] = '/'
        && content.[!j + 2] = '/'
      then Some (scan_url_body i)
      else
        (* email: local@domain.tld *)
        let k = ref i in
        while
          !k < n
          && (is_alnum content.[!k]
             || List.mem content.[!k] [ '.'; '_'; '%'; '+'; '-' ])
        do
          incr k
        done;
        if !k < n && content.[!k] = '@' && !k > i then
          let stop, labels, tld = scan_domain (!k + 1) in
          if labels >= 2 && String.length tld >= 2 then Some stop else None
        else
          (* bare domain with a known TLD, optional path/query *)
          let stop, labels, tld = scan_domain i in
          if labels >= 2 && List.mem tld known_tlds then
            if
              stop < n
              && List.mem content.[stop] [ '/'; '?'; '#'; ':' ]
            then Some (scan_url_body i)
            else Some stop
          else None)
    else None
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      match try_link_at i with
      | Some stop when stop > i -> go stop ((i, stop) :: acc)
      | _ -> go (i + 1) acc
  in
  go 0 []

let rewrite profile content =
  let links = find_links content in
  let buf = Buffer.create (String.length content) in
  let start = ref 0 in
  List.iter
    (fun (link_start, link_end) ->
      let link = String.sub content link_start (link_end - link_start) in
      (* The .md suffix is also a TLD, but this filename must
         still migrate, including :line / :line:column. *)
      let path =
        let cut =
          match
            ( String.index_opt link '?', String.index_opt link '#' )
          with
          | Some a, Some b -> min a b
          | Some a, None -> a
          | None, Some b -> b
          | None, None -> String.length link
        in
        String.sub link 0 cut
      in
      let is_doc_file =
        match String.split_on_char ':' path with
        | name :: rest ->
            String.lowercase_ascii name
            = String.lowercase_ascii profile.doc_file_name
            && List.length rest <= 2
            && List.for_all
                 (fun part ->
                   part <> ""
                   && String.for_all
                        (fun c -> c >= '0' && c <= '9')
                        part)
                 rest
        | [] -> false
      in
      if not is_doc_file then (
        Buffer.add_string buf
          (rewrite_terms profile
             (String.sub content !start (link_start - !start)));
        Buffer.add_string buf link;
        start := link_end))
    links;
  Buffer.add_string buf
    (rewrite_terms profile
       (String.sub content !start (String.length content - !start)));
  Buffer.contents buf

(* ---------- scope.rs ---------- *)

type migration_scope = Home | Repository of string

let scope_home = Home

let is_redirected_destination path : (bool, string) result =
  try
    let st = Unix.lstat path in
    Ok (st.Unix.st_kind = Unix.S_LNK)
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok false
  | Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)

let repository_scope root : (migration_scope option, string) result =
  let relatives =
    [ ".codex"; ".codex/config.toml"; ".codex/agents"; ".codex/hooks";
      ".agents"; ".agents/skills" ]
  in
  let rec go = function
    | [] -> Ok (Some (Repository root))
    | relative :: rest -> (
        match
          is_redirected_destination (Filename.concat root relative)
        with
        | Error e -> Error e
        | Ok true -> Ok None
        | Ok false -> go rest)
  in
  go relatives

let scope_from_cwd cwd : (migration_scope option, string) result =
  match cwd with
  | None -> Ok (Some Home)
  | Some "" -> Ok (Some Home)
  | Some cwd ->
      let current =
        if Filename.is_relative cwd then
          Filename.concat (Unix.getcwd ()) cwd
        else cwd
      in
      if not (Sys.file_exists current) then Ok None
      else
        let current =
          if is_file current then Filename.dirname current else current
        in
        if current = "." || current = "" then Ok None
        else
          let fallback = current in
          let rec walk dir =
            let git_path = Filename.concat dir ".git" in
            if Sys.file_exists git_path then repository_scope dir
            else
              let parent = Filename.dirname dir in
              if parent = dir then repository_scope fallback
              else walk parent
          in
          walk current

let scope_repo_root = function Home -> None | Repository root -> Some root
let scope_cwd scope = scope_repo_root scope
let scope_is_home = function Home -> true | Repository _ -> false

(* ---------- utils.rs ---------- *)

let display_source_paths paths = String.concat ", " paths

let read_json_file path : (json_value option, string) result =
  if not (is_file path) then Ok None
  else
    match read_file path with
    | Error e -> Error e
    | Ok raw -> (
        match parse_json raw with
        | Ok value -> Ok (Some value)
        | Error e -> Error e)

let is_missing_or_empty_text_file path : (bool, string) result =
  try
    let st = Unix.lstat path in
    if st.Unix.st_kind <> Unix.S_REG then Ok false
    else
      match read_file path with
      | Error e -> Error e
      | Ok contents -> Ok (trim_end (String.trim contents) = "")
  with
  | Unix.Unix_error (Unix.ENOENT, _, _) -> Ok true
  | Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)

let is_skill_md path =
  String.lowercase_ascii (Filename.basename path) = "skill.md"

let rec copy_dir_recursive source target profile excluded_directory :
    (unit, string) result =
  let mkdir_all dir =
    let rec go d =
      if d = "." || d = "/" || Sys.file_exists d then ()
      else (
        go (Filename.dirname d);
        try Unix.mkdir d 0o777 with Unix.Unix_error (Unix.EEXIST, _, _) -> ())
    in
    go dir
  in
  try
    mkdir_all target;
    let entries = Sys.readdir source in
    Array.sort compare entries;
    let rec go i =
      if i >= Array.length entries then Ok ()
      else
        let name = entries.(i) in
        let source_path = Filename.concat source name in
        let target_path = Filename.concat target name in
        let st = Unix.lstat source_path in
        match st.Unix.st_kind with
        | Unix.S_DIR ->
            if excluded_directory = Some name then go (i + 1)
            else
              (match
                 copy_dir_recursive source_path target_path profile
                   excluded_directory
               with
              | Error e -> Error e
              | Ok () -> go (i + 1))
        | Unix.S_REG ->
            let result =
              if is_skill_md source_path then
                match read_file source_path with
                | Error e -> Error e
                | Ok contents -> (
                    try
                      let oc = open_out_bin target_path in
                      output_string oc (rewrite profile contents);
                      close_out oc;
                      Ok ()
                    with Sys_error msg -> Error msg)
              else
                match read_file source_path with
                | Error e -> Error e
                | Ok contents -> (
                    try
                      let oc = open_out_bin target_path in
                      output_string oc contents;
                      close_out oc;
                      Ok ()
                    with Sys_error msg -> Error msg)
            in
            (match result with Error e -> Error e | Ok () -> go (i + 1))
        | _ ->
            (* symlinks and special files are silently skipped
               upstream (file_type is neither dir nor file) *)
            go (i + 1)
    in
    go 0
  with
  | Sys_error msg -> Error msg
  | Unix.Unix_error (err, _, _) -> Error (Unix.error_message err)

let rewrite_external_agent_terms content profile = rewrite profile content
