(* Cli round-20 utils/cli body semantics (2026-12-23,
   no-network/no-debug; hard rule to 2026-12-24 07:36 CST).

   The flag shapes of codex-utils-cli were flattened into
   codex_cli_spec in earlier rounds; this module
   transcribes the crate's non-flag bodies 1:1 from
   upstream 52baeae (utils/cli/src/*.rs):

   - format_env_display.rs: sorted env map keys masked,
     env_vars appended in order, "-" when empty.  Note:
     the upstream unit tests in that file expect a
     different env_vars rendering than the body produces;
     the body is transcribed verbatim and the divergence
     is registered in the round-20 scan list, not
     silently reconciled (lion policy).
   - terminal_text.rs: sanitize_terminal_text -- strip
     CSI sequences, OSC 8 hyperlink markup and controls
     except tab/newline, visible text intact.
   - resume_command.rs: resume_command / resume_hint
     with shlex_join quoting and the leading-dash
     double-dash rule.
   - override_usage.rs: OverrideUsage capture/record --
     analytics gate, single/multiple key tag, wildcard
     masking in per-key counter tags, counter names
     copied 1:1 into code (telemetry, copy rule).
   - conversation_flag.rs: the frozen migrating-key
     table with flag usages, apply/select deprecation
     warning wording.
   - config_override.rs: CliConfigOverrides entries
     (first-= split, trim, TOML-or-literal-string value,
     quote stripping, use_legacy_landlock
     canonicalisation), legacy_keys over the frozen
     schema (Codex_cli_legacy_fields), guardian
     positional naming, prepend_root_overrides, and the
     collect_config_overrides localisation plan.
   - server_startup.rs: option key/flag table, apply
     deprecation warnings, tui_migration_hint and
     warn_about_server_options wording.
   - approval_mode_cli_arg.rs / sandbox_mode_cli_arg.rs /
     cloud_options.rs / shared_options.rs: value-enum
     wire names and field inventories (flag shapes
     already in codex_cli_spec).

   Reuse: ococ lib/cli.ml and lib/json.ml checked --
   opencode flag/config semantics, no codex utils-cli
   wording, nothing carried verbatim per lion criterion;
   no link to ocaml_opencode_lib.  In-library reuse:
   Codex_cli_legacy_fields (frozen schema).
   New-write share: 100%. *)

module L = Codex_cli_legacy_fields

let trim = String.trim

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix in
  String.length s >= n
  && String.sub s (String.length s - n) n = suffix

(* ---- format_env_display.rs ---- *)

let format_env_display env env_vars =
  let parts = ref [] in
  (match env with
   | Some map ->
       let pairs =
         List.sort (fun (a, _) (b, _) -> compare a b) map
       in
       parts :=
         !parts @ List.map (fun (key, _) -> key ^ "=*****") pairs
   | None -> ());
  if env_vars <> [] then
    parts :=
      !parts @ List.map (fun var -> var ^ "=*****") env_vars;
  match !parts with [] -> "-" | ps -> String.concat ", " ps

(* ---- terminal_text.rs ---- *)

(* Decode UTF-8 into (codepoint, byte substring) pairs;
   invalid bytes become single-byte control-class units. *)
let utf8_units s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      let cont j =
        j < n && Char.code s.[j] >= 0x80 && Char.code s.[j] <= 0xBF
      in
      let len, cp =
        if b < 0x80 then (1, b)
        else if b >= 0xC2 && b <= 0xDF && cont (i + 1) then
          (2, ((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F))
        else if b >= 0xE0 && b <= 0xEF && cont (i + 1) && cont (i + 2)
        then
          ( 3,
            ((b land 0x0F) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
            lor (Char.code s.[i + 2] land 0x3F) )
        else if
          b >= 0xF0 && b <= 0xF4 && cont (i + 1) && cont (i + 2)
          && cont (i + 3)
        then
          ( 4,
            ((b land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
            lor (Char.code s.[i + 3] land 0x3F) )
        else (1, b)
      in
      go (i + len) ((cp, String.sub s i len) :: acc)
  in
  go 0 []

let is_control_cp cp =
  cp < 0x20 || (cp >= 0x7F && cp <= 0x9F)

let sanitize_terminal_text text =
  let units = Array.of_list (utf8_units text) in
  let n = Array.length units in
  let buf = Buffer.create (String.length text) in
  let i = ref 0 in
  while !i < n do
    let cp, raw = units.(!i) in
    if not (is_control_cp cp) || cp = 0x0A || cp = 0x09 then (
      Buffer.add_string buf raw;
      incr i)
    else if
      (* CSI: ESC [ ... final byte @..~ , or single-char CSI *)
      (cp = 0x1B && !i + 1 < n && fst units.(!i + 1) = 0x5B)
      || cp = 0x9B
    then (
      i := !i + if cp = 0x1B then 2 else 1;
      while
        !i < n
        &&
        let c = fst units.(!i) in
        not (c >= 0x40 && c <= 0x7E)
      do
        incr i
      done;
      if !i < n then incr i)
    else if
      (* OSC 8: ESC ] 8 ; ... BEL | ST(ESC \) | U+009C *)
      (cp = 0x1B && !i + 3 < n
       && fst units.(!i + 1) = 0x5D
       && fst units.(!i + 2) = 0x38
       && fst units.(!i + 3) = 0x3B)
      || (cp = 0x9D && !i + 2 < n
          && fst units.(!i + 1) = 0x38
          && fst units.(!i + 2) = 0x3B)
    then (
      i := !i + if cp = 0x1B then 4 else 3;
      let closed = ref false in
      while !i < n && not !closed do
        let c = fst units.(!i) in
        if c = 0x07 || c = 0x9C then (
          incr i;
          closed := true)
        else if
          c = 0x1B && !i + 1 < n && fst units.(!i + 1) = 0x5C
        then (
          i := !i + 2;
          closed := true)
        else incr i
      done)
    else
      (* lone control: drop it *)
      incr i
  done;
  Buffer.contents buf

(* ---- resume_command.rs ---- *)

let shlex_join_one target =
  let safe c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || String.contains "_@%+=:,./-" c
  in
  if target <> "" && String.for_all safe target then target
  else if not (String.contains target '\'') then
    "'" ^ target ^ "'"
  else
    "\""
    ^ String.concat ""
        (List.map
           (fun c ->
             if c = '"' || c = '\\' || c = '$' || c = '`' then
               "\\" ^ String.make 1 c
             else String.make 1 c)
           (List.init (String.length target)
              (String.get target)))
    ^ "\""

let resume_command thread_name thread_id =
  let target =
    match thread_name with
    | Some name when name <> "" -> Some name
    | _ -> thread_id
  in
  Option.map
    (fun target ->
      let escaped = shlex_join_one target in
      if starts_with target "-" then
        "codex resume -- " ^ escaped
      else "codex resume " ^ escaped)
    target

let resume_hint thread_name thread_id =
  match thread_id with
  | None -> None
  | Some id -> (
      match thread_name with
      | Some name when name <> "" ->
          Some
            (Printf.sprintf "codex resume, then select %s (%s)"
               name id)
      | _ -> resume_command None (Some id))

(* ---- config_override.rs: TOML value (subset grammar) ---- *)

type toml_value =
  | TString of string
  | TInt of int64
  | TFloat of float
  | TBool of bool
  | TArray of toml_value list
  | TTable of (string * toml_value) list
  | TDatetime of string

(* TOML basic-string rendering (toml::Value Display): quote,
   backslash and the named control escapes, other controls as
   \uXXXX, non-ASCII kept readable -- OCaml %S would escape
   every UTF-8 byte as a decimal escape TOML cannot parse. *)
let toml_render_string s =
  let buf = Buffer.create (String.length s + 2) in
  Buffer.add_char buf '"';
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\b' -> Buffer.add_string buf "\\b"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\012' -> Buffer.add_string buf "\\f"
      | '\r' -> Buffer.add_string buf "\\r"
      | c when Char.code c < 0x20 || Char.code c = 0x7F ->
          Buffer.add_string buf (Printf.sprintf "\\u%04X" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.add_char buf '"';
  Buffer.contents buf

let toml_render_float f =
  if f <> f then "nan"
  else if f = infinity then "inf"
  else if f = neg_infinity then "-inf"
  else
    let s = string_of_float f in
    if s.[String.length s - 1] = '.' then s ^ "0" else s

let rec toml_render = function
  | TString s -> toml_render_string s
  | TInt i -> Int64.to_string i
  | TFloat f -> toml_render_float f
  | TBool b -> string_of_bool b
  | TArray items ->
      "[" ^ String.concat ", " (List.map toml_render items) ^ "]"
  | TTable pairs ->
      "{"
      ^ String.concat ", "
          (List.map
             (fun (k, v) -> k ^ " = " ^ toml_render v)
             pairs)
      ^ "}"
  | TDatetime s -> s

(* Minimal TOML value parser: strings ('...' / "..."),
   bool, int (dec/hex/oct/bin, underscores), float,
   array, inline table, bare datetime token.  Failure
   mirrors upstream parse_toml_value Err, which entries()
   turns into a literal string. *)
let parse_toml_value raw =
  let s = trim raw in
  let n = String.length s in
  let pos = ref 0 in
  let fail () = raise Exit in
  let peek () = if !pos < n then s.[!pos] else '\000' in
  let skip_ws () =
    while !pos < n && (s.[!pos] = ' ' || s.[!pos] = '\t') do
      incr pos
    done
  in
  let rec value () =
    skip_ws ();
    match peek () with
    | '"' ->
        incr pos;
        let buf = Buffer.create 16 in
        let rec go () =
          if !pos >= n then fail ()
          else
            match s.[!pos] with
            | '"' -> incr pos
            | '\\' ->
                incr pos;
                if !pos >= n then fail ();
                Buffer.add_char buf
                  (match s.[!pos] with
                   | 'n' -> '\n'
                   | 't' -> '\t'
                   | 'r' -> '\r'
                   | c -> c);
                incr pos;
                go ()
            | c ->
                Buffer.add_char buf c;
                incr pos;
                go ()
        in
        go ();
        TString (Buffer.contents buf)
    | '\'' ->
        incr pos;
        let start = !pos in
        while !pos < n && s.[!pos] <> '\'' do
          incr pos
        done;
        if !pos >= n then fail ();
        let v = String.sub s start (!pos - start) in
        incr pos;
        TString v
    | '[' ->
        incr pos;
        let rec items acc =
          skip_ws ();
          if peek () = ']' then (
            incr pos;
            TArray (List.rev acc))
          else
            let v = value () in
            skip_ws ();
            if peek () = ',' then (
              incr pos;
              items (v :: acc))
            else if peek () = ']' then (
              incr pos;
              TArray (List.rev (v :: acc)))
            else fail ()
        in
        items []
    | '{' ->
        incr pos;
        let rec pairs acc =
          skip_ws ();
          if peek () = '}' then (
            incr pos;
            TTable (List.rev acc))
          else
            let key = key_token () in
            skip_ws ();
            if peek () <> '=' then fail ();
            incr pos;
            let v = value () in
            skip_ws ();
            if peek () = ',' then (
              incr pos;
              pairs ((key, v) :: acc))
            else if peek () = '}' then (
              incr pos;
              TTable (List.rev ((key, v) :: acc)))
            else fail ()
        in
        pairs []
    | _ ->
        let start = !pos in
        while
          !pos < n
          && (not (String.contains ",]} \t" s.[!pos]))
        do
          incr pos
        done;
        let tok = String.sub s start (!pos - start) in
        if tok = "" then fail ();
        bare tok
  and key_token () =
    skip_ws ();
    match peek () with
    | '"' | '\'' -> (
        match value () with TString k -> k | _ -> fail ())
    | _ ->
        let start = !pos in
        while
          !pos < n
          && (let c = s.[!pos] in
              (c >= 'a' && c <= 'z')
              || (c >= 'A' && c <= 'Z')
              || (c >= '0' && c <= '9')
              || c = '_' || c = '-')
        do
          incr pos
        done;
        if !pos = start then fail ();
        String.sub s start (!pos - start)
  and bare tok =
    match tok with
    | "true" -> TBool true
    | "false" -> TBool false
    | _ -> (
        let clean =
          String.concat "" (String.split_on_char '_' tok)
        in
        match Int64.of_string_opt clean with
        | Some i -> TInt i
        | None -> (
            match float_of_string_opt clean with
            | Some f
              when String.contains clean '.'
                   || String.contains clean 'e'
                   || String.contains clean 'E' ->
                TFloat f
            | _ ->
                if
                  String.length tok >= 10
                  && tok.[4] = '-'
                  && tok.[7] = '-'
                then TDatetime tok
                else fail ()))
  in
  try
    let v = value () in
    skip_ws ();
    if !pos <> n then None else Some v
  with Exit -> None

let canonicalize_override_key key =
  if key = "use_legacy_landlock" then
    "features.use_legacy_landlock"
  else key

(* guardian positional naming (config_override.rs
   name_guardian_positions): array positions under the three
   guardianv3 paths become named table fields in frozen-schema
   order; too many positions is an error.  Non-validating
   (parse_overrides) keeps guardianv3/reviewer arrays positional
   -- only the housekeeper layout changed -- recursing into
   items so a nested housekeeper array is still named;
   validating (legacy_keys) names every level.  Nested tables
   recurse only along profiles/features/guardianv3/
   housekeeper/reviewer, upstream match table verbatim. *)
let guardian_paths =
  [
    "features.guardianv3";
    "features.guardianv3.housekeeper";
    "features.guardianv3.reviewer";
  ]

let rec name_guardian_positions_gen ~validating path value =
  let path =
    if starts_with path "profiles." then
      let rest = String.sub path 9 (String.length path - 9) in
      match String.index_opt rest '.' with
      | Some idx ->
          String.sub rest (idx + 1)
            (String.length rest - idx - 1)
      | None -> ""
    else path
  in
  let named =
    match value with
    | TArray items when List.mem path guardian_paths ->
        let fields = L.legacy_field_names path in
        if (not validating)
           && path <> "features.guardianv3.housekeeper"
        then
          let rec zip items fields =
            match (items, fields) with
            | [], _ -> Ok []
            | item :: rest, field :: frest -> (
                match
                  name_guardian_positions_gen ~validating
                    (path ^ "." ^ field) item
                with
                | Ok item -> (
                    match zip rest frest with
                    | Ok rest -> Ok (item :: rest)
                    | Error _ as e -> e)
                | Error _ as e -> e)
            | items, [] -> Ok items
          in
          (match zip items fields with
           | Ok items -> Ok (TArray items)
           | Error _ as e -> e)
        else if List.length items > List.length fields then
          Error
            (Printf.sprintf
               "too many positional fields for `%s` in \
                -c/--config"
               path)
        else
          Ok
            (TTable
               (List.map2
                  (fun field item -> (field, item))
                  (List.filteri
                     (fun i _ -> i < List.length items)
                     fields)
                  items))
    | other -> Ok other
  in
  match named with
  | Error _ as e -> e
  | Ok (TTable pairs) ->
      let child_path name =
        match (path, name) with
        | "profiles", _ -> Some ""
        | "", "features" -> Some "features"
        | "features", "guardianv3" ->
            Some "features.guardianv3"
        | "features.guardianv3", "housekeeper" ->
            Some "features.guardianv3.housekeeper"
        | "features.guardianv3", "reviewer" ->
            Some "features.guardianv3.reviewer"
        | _ -> None
      in
      let rec go acc = function
        | [] -> Ok (TTable (List.rev acc))
        | (name, child) :: rest -> (
            match child_path name with
            | None -> go ((name, child) :: acc) rest
            | Some cp -> (
                match
                  name_guardian_positions_gen ~validating cp
                    child
                with
                | Ok child -> go ((name, child) :: acc) rest
                | Error _ as e -> e))
      in
      go [] pairs
  | Ok other -> Ok other

let name_guardian_positions path value =
  name_guardian_positions_gen ~validating:true path value

(* entries(): (key, value) or error string, upstream order *)
let override_entry ?(validating = false) s =
  match String.index_opt s '=' with
  | None ->
      Error (Printf.sprintf "Invalid override (missing '='): %s" s)
  | Some idx ->
      let key = trim (String.sub s 0 idx) in
      let value_str =
        trim
          (String.sub s (idx + 1) (String.length s - idx - 1))
      in
      if key = "" then
        Error (Printf.sprintf "Empty key in override: %s" s)
      else
        let value =
          match parse_toml_value value_str with
          | Some v -> v
          | None ->
              let stripped =
                trim value_str
                |> String.trim
              in
              let stripped =
                let rec strip s =
                  if
                    String.length s >= 2
                    && (s.[0] = '"' || s.[0] = '\'')
                    && s.[String.length s - 1] = s.[0]
                  then
                    strip
                      (String.sub s 1 (String.length s - 2))
                  else if
                    String.length s >= 1
                    && (s.[0] = '"' || s.[0] = '\'')
                  then
                    strip
                      (String.sub s 1 (String.length s - 1))
                  else if
                    String.length s >= 1
                    && (s.[String.length s - 1] = '"'
                       || s.[String.length s - 1] = '\'')
                  then
                    strip
                      (String.sub s 0 (String.length s - 1))
                  else s
                in
                strip stripped
              in
              TString stripped
        in
        (match
           name_guardian_positions_gen ~validating key value
         with
         | Ok value ->
             Ok (canonicalize_override_key key, value)
         | Error e -> Error e)

let parse_overrides raw_overrides =
  let rec go acc = function
    | [] -> Ok (List.rev acc)
    | s :: rest -> (
        match override_entry s with
        | Ok kv -> go (kv :: acc) rest
        | Error e -> Error e)
  in
  go [] raw_overrides

let prepend_root_overrides ~root subcommand =
  root @ subcommand

(* legacy_field / collect_legacy_keys over the frozen schema *)
let legacy_field parent segment =
  let fields = L.legacy_fields parent in
  if fields = "**" then Ok parent
  else
    let separator = if parent = "" then "" else "." in
    let names = L.legacy_field_names parent in
    let found =
      match List.find_opt (fun name -> name = segment) names with
      | Some _ as hit -> hit
      | None -> List.find_opt (fun name -> name = "*") names
    in
    match found with
    | Some name -> Ok (parent ^ separator ^ name)
    | None ->
        Error
          (Printf.sprintf
             "unknown configuration field `%s%s%s` for \
              -c/--config. Use a dedicated flag or set the \
              key in config.toml."
             parent separator segment)

let legacy_alias_coalesce = function
  | "agents.max_threads" ->
      "agents.max_concurrent_threads_per_session"
  | "memories.no_memories_if_mcp_or_web_search" ->
      "memories.disable_on_external_context"
  | "tui.whimsy" -> "tui.effects.starfield"
  | "ghost_snapshot.ignore_untracked_files_over_bytes" ->
      "ghost_snapshot.ignore_large_untracked_files"
  | "ghost_snapshot.large_untracked_dir_warning_threshold" ->
      "ghost_snapshot.ignore_large_untracked_dirs"
  | path -> path

let rec collect_legacy_keys path value acc =
  match value with
  | TTable pairs
    when pairs <> [] && L.legacy_fields path <> "**" ->
      List.fold_left
        (fun acc (name, child) ->
          match acc with
          | Error _ as e -> e
          | Ok keys -> (
              match legacy_field path name with
              | Ok field -> collect_legacy_keys field child (Ok keys)
              | Error e -> Error e))
        acc pairs
  | TArray items when items <> [] ->
      List.fold_left
        (fun acc item ->
          match acc with
          | Error _ as e -> e
          | Ok _ -> collect_legacy_keys path item acc)
        acc items
  | _ -> (
      match acc with
      | Error _ as e -> e
      | Ok keys -> Ok (legacy_alias_coalesce path :: keys))

let legacy_keys raw_overrides =
  (* validating entries: entries without '=' or with an
     empty key are skipped, syntax errors deferred *)
  let validating =
    List.filter
      (fun s ->
        match String.index_opt s '=' with
        | Some idx -> trim (String.sub s 0 idx) <> ""
        | None -> false)
      raw_overrides
  in
  let rec go keys = function
    | [] -> Ok (List.sort_uniq compare keys)
    | s :: rest -> (
        match override_entry ~validating:true s with
        | Error e -> Error e
        | Ok (key, value) -> (
            let segments = String.split_on_char '.' key in
            let field =
              List.fold_left
                (fun acc segment ->
                  match acc with
                  | Error _ as e -> e
                  | Ok parent -> legacy_field parent segment)
                (Ok "") segments
            in
            match field with
            | Error e -> Error e
            | Ok field -> (
                match
                  collect_legacy_keys field value (Ok keys)
                with
                | Ok keys -> go keys rest
                | Error e -> Error e)))
  in
  go [] validating

(* collect_config_overrides localisation plan: clap keeps
   the deepest global arg's values, so upstream reparses
   with raw_overrides made local at every scope and
   concatenates root-to-leaf. *)
let collect_config_overrides_plan =
  [
    "localize raw_overrides (global=false) at root and \
     every subcommand, adding the arg where absent";
    "reparse argv with the localised command";
    "concatenate raw_overrides root scope to deepest \
     subcommand scope, in argument order";
  ]

(* ---- override_usage.rs ---- *)

type override_usage = {
  ou_keys : string list; (* sorted, deduplicated *)
  ou_explicit_entries : int;
}

let override_usage_capture raw_overrides =
  match legacy_keys raw_overrides with
  | Ok keys ->
      Ok
        {
          ou_keys = keys;
          ou_explicit_entries = List.length raw_overrides;
        }
  | Error e -> Error e

let override_usage_contains usage key =
  List.mem key usage.ou_keys

(* record(): returns the counter calls upstream would make *)
let override_usage_record usage ~analytics_enabled ~command
    ~sole_exclusion =
  if analytics_enabled = Some false || usage.ou_keys = [] then
    []
  else
    let tags =
      [
        ("command", command);
        ("sole_daemon_exclusion", sole_exclusion);
        ( "keys",
          if List.length usage.ou_keys = 1 then "single"
          else "multiple" );
      ]
    in
    ("codex.cli.config_override.launch", tags)
    :: List.map
         (fun key ->
           let key =
             String.map
               (fun c -> if c = '*' then '_' else c)
               key
           in
           ( "codex.cli.config_override.key",
             tags @ [ ("key", key) ] ))
         usage.ou_keys

(* ---- conversation_flag.rs ---- *)

type conversation_flag = {
  cf_key : string;
  cf_usage : string; (* "" for bare keys *)
}

let conversation_flags =
  [
    { cf_key = "agents.enabled";
      cf_usage = "--subagents or --no-subagents" };
    { cf_key = "approvals_reviewer";
      cf_usage = "--approvals-reviewer <VALUE>" };
    { cf_key = "memories.use_memories";
      cf_usage = "--read-memories or --no-read-memories" };
    { cf_key = "model"; cf_usage = "" };
    { cf_key = "model_reasoning_effort";
      cf_usage = "--effort <LEVEL>" };
    { cf_key = "model_reasoning_summary";
      cf_usage = "--reasoning-summary <VALUE>" };
    { cf_key = "model_verbosity";
      cf_usage = "--verbosity <VALUE>" };
    { cf_key = "service_tier";
      cf_usage = "--service-tier <TIER>" };
    { cf_key = "web_search";
      cf_usage = "--web-search <MODE>" };
  ]

let conversation_flag_keys =
  List.map (fun f -> f.cf_key) conversation_flags

let conversation_flag_warning usage flag =
  if override_usage_contains usage flag.cf_key then
    Some
      (Printf.sprintf
         "Warning: -c/--config for %s is deprecated. Use %s."
         flag.cf_key flag.cf_usage)
  else None

let conversation_flag_apply usage flag value raw_overrides =
  match value with
  | Some v ->
      ( conversation_flag_warning usage flag,
        raw_overrides
        @ [ Printf.sprintf "%s=%s" flag.cf_key (toml_render v) ]
      )
  | None -> (conversation_flag_warning usage flag, raw_overrides)

(* ---- server_startup.rs ---- *)

(* (config key, flag guidance) in upstream options() order;
   value rendering is the caller's typed option. *)
(* options() order upstream *)
let server_startup_options ~local_dev_build =
  [
    ("log_dir", "--log-dir <DIR>");
    ("forced_login_method", "--forced-login-method <METHOD>");
    ( "model_catalog_json",
      "--model-catalog-file <PATH> to select a catalog from \
       the launch directory. For a trusted project's \
       threads, set model_catalog_json in its \
       .codex/config.toml instead (paths are relative to \
       .codex). By default, model/list uses the launch \
       catalog" );
    ("model_provider", "--model-provider <ID>");
    ( "cli_auth_credentials_store",
      if local_dev_build then
        "--auth-credentials-store <STORE>. In this \
         development build, --auth-credentials-store file \
         preserves the file fallback for keyring"
      else "--auth-credentials-store <STORE>" );
  ]

let server_startup_option_keys =
  List.map fst (server_startup_options ~local_dev_build:false)

(* credential_stores(): keyring only offered when the
   server can honor it (not a local dev build, version
   0.0.0); startup_path lets ~ paths through for the
   config loader, absolutizes the rest, UTF-8 required. *)
let credential_store_values ~local_dev_build =
  if local_dev_build then [ "file"; "auto"; "ephemeral" ]
  else [ "file"; "keyring"; "auto"; "ephemeral" ]

let startup_path_decision value =
  (* Path::starts_with("~") is component-wise upstream: only
     "~" itself and "~/..." pass through; "~user/..." is a
     plain relative path and absolutizes. *)
  if value = "~" || starts_with value "~/" then `Passthrough value
  else `Absolutize value

let server_startup_path_keys = [ "log_dir"; "model_catalog_json" ]

let server_startup_apply_warnings raw_overrides options =
  List.filter_map
    (fun (key, flag, _value) ->
      let present =
        List.exists
          (fun raw ->
            match String.index_opt raw '=' with
            | Some idx ->
                trim (String.sub raw 0 idx) = key
            | None -> false)
          raw_overrides
      in
      if present then
        Some
          (Printf.sprintf
             "-c/--config for %s is deprecated. Use %s." key
             flag)
      else None)
    options

let tui_migration_hint usage =
  let keys =
    List.filter
      (override_usage_contains usage)
      (conversation_flag_keys @ server_startup_option_keys)
  in
  match keys with
  | [] -> None
  | _ ->
      let hint =
        Printf.sprintf "-c/--config is deprecated for %s."
          (String.concat ", " keys)
      in
      let hint =
        if override_usage_contains usage "model" then
          hint
          ^ " Use --model <MODEL> for new conversations."
        else hint
      in
      let hint =
        if keys <> [ "model" ] then
          hint ^ " Save defaults in config.toml."
        else hint
      in
      let paths =
        List.filter
          (override_usage_contains usage)
          server_startup_path_keys
      in
      let hint =
        match paths with
        | [] -> hint
        | _ ->
            hint
            ^ Printf.sprintf
                " Use an absolute path for %s. Relative \
                 paths start in the folder containing \
                 config.toml."
                (String.concat " and " paths)
      in
      Some hint

let warn_about_server_options_lines usage =
  List.filter_map
    (fun key ->
      if not (override_usage_contains usage key) then None
      else
        let path_hint =
          if List.mem key server_startup_path_keys then
            " Use an absolute path to keep the same \
             location. Relative paths resolve from the \
             directory containing config.toml."
          else ""
        in
        let config_hint =
          if key = "model_catalog_json" then
            "config.toml. A trusted project's catalog takes \
             precedence over --profile NAME. To override \
             that catalog, keep using -c for now."
          else
            "config.toml on the client or server that uses \
             it. Restart a shared server after changing its \
             startup settings. For a separate local launch, \
             use a named profile (--profile NAME)."
        in
        Some
          (Printf.sprintf
             "Warning: -c/--config for %s is deprecated. \
              Set %s in %s%s"
             key key config_hint path_hint))
    server_startup_option_keys

(* ---- value enums / field inventories ---- *)

let approval_mode_cli_arg_values = [ "on-request"; "never" ]

let sandbox_mode_cli_arg_values =
  [ "read-only"; "workspace-write"; "danger-full-access" ]

(* SandboxModeCliArg -> protocol SandboxMode (same kebab
   wire names); unknown spellings are not a mode. *)
let sandbox_mode_cli_arg_to_protocol = function
  | "read-only" -> Some "read-only"
  | "workspace-write" -> Some "workspace-write"
  | "danger-full-access" -> Some "danger-full-access"
  | _ -> None

let cloud_options_fields = [ "enabled"; "environment" ]

let shared_cli_options_fields =
  [
    "override_usage"; "images"; "model"; "oss";
    "oss_provider"; "config_profile_v2"; "sandbox_mode";
    "auto_review";
    "dangerously_bypass_approvals_and_sandbox";
    "bypass_hook_trust"; "cwd"; "worktree"; "add_dir";
  ]

type shared_options = {
  so_images : string list;
  so_model : string option;
  so_oss : bool;
  so_oss_provider : string option;
  so_config_profile_v2 : string option;
  so_sandbox_mode : string option;
  so_auto_review : bool;
  so_dangerously_bypass : bool;
  so_bypass_hook_trust : bool;
  so_cwd : string option;
  so_worktree : bool;
  so_add_dir : string list;
}

let shared_selected_sandbox o =
  o.so_sandbox_mode <> None || o.so_auto_review
  || o.so_dangerously_bypass

(* take_auto_review_config_overrides: expands the preset
   into three raw overrides and clears the flag. *)
let take_auto_review_config_overrides o raw =
  if not o.so_auto_review then (o, raw)
  else
    ( { o with so_auto_review = false },
      raw
      @ [
          "approvals_reviewer=\"auto_review\"";
          "approval_policy=\"on-request\"";
          "sandbox_mode=\"workspace-write\"";
        ] )

(* inherit_exec_root_options: root fills gaps; sandbox
   trio inherited only when self selected none; images
   and add_dir root-first concatenation. *)
let inherit_exec_root_options self root =
  let inherit_sandbox = not (shared_selected_sandbox self) in
  {
    so_images = root.so_images @ self.so_images;
    so_model =
      (match self.so_model with
       | Some _ as m -> m
       | None -> root.so_model);
    so_oss = self.so_oss || root.so_oss;
    so_oss_provider =
      (match self.so_oss_provider with
       | Some _ as m -> m
       | None -> root.so_oss_provider);
    so_config_profile_v2 =
      (match self.so_config_profile_v2 with
       | Some _ as m -> m
       | None -> root.so_config_profile_v2);
    so_sandbox_mode =
      (if inherit_sandbox then root.so_sandbox_mode
       else self.so_sandbox_mode);
    so_auto_review =
      (if inherit_sandbox then root.so_auto_review
       else self.so_auto_review);
    so_dangerously_bypass =
      (if inherit_sandbox then root.so_dangerously_bypass
       else self.so_dangerously_bypass);
    so_bypass_hook_trust =
      self.so_bypass_hook_trust || root.so_bypass_hook_trust;
    so_cwd =
      (match self.so_cwd with
       | Some _ as m -> m
       | None -> root.so_cwd);
    so_worktree = self.so_worktree || root.so_worktree;
    so_add_dir = root.so_add_dir @ self.so_add_dir;
  }

(* apply_subcommand_overrides: subcommand wins where set;
   sandbox trio replaced only when subcommand selected;
   images replaced, add_dir extended. *)
let apply_subcommand_overrides self sub =
  let replace_sandbox = shared_selected_sandbox sub in
  {
    so_images =
      (if sub.so_images <> [] then sub.so_images
       else self.so_images);
    so_model =
      (match sub.so_model with
       | Some _ as m -> m
       | None -> self.so_model);
    so_oss = self.so_oss || sub.so_oss;
    so_oss_provider =
      (match sub.so_oss_provider with
       | Some _ as m -> m
       | None -> self.so_oss_provider);
    so_config_profile_v2 =
      (match sub.so_config_profile_v2 with
       | Some _ as m -> m
       | None -> self.so_config_profile_v2);
    so_sandbox_mode =
      (if replace_sandbox then sub.so_sandbox_mode
       else self.so_sandbox_mode);
    so_auto_review =
      (if replace_sandbox then sub.so_auto_review
       else self.so_auto_review);
    so_dangerously_bypass =
      (if replace_sandbox then sub.so_dangerously_bypass
       else self.so_dangerously_bypass);
    so_bypass_hook_trust =
      self.so_bypass_hook_trust || sub.so_bypass_hook_trust;
    so_cwd =
      (match sub.so_cwd with
       | Some _ as m -> m
       | None -> self.so_cwd);
    so_worktree = self.so_worktree || sub.so_worktree;
    so_add_dir = self.so_add_dir @ sub.so_add_dir;
  }

let utils_cli_public_exports =
  [
    "ApprovalModeCliArg"; "CloudOptions"; "ProfileV2Name";
    "CliConfigOverrides"; "collect_config_overrides";
    "ConversationFlag"; "format_env_display";
    "OverrideUsage"; "resume_command"; "resume_hint";
    "SandboxModeCliArg"; "ServerStartupOptions";
    "SharedCliOptions"; "sanitize_terminal_text";
  ]

let utils20_goldens_check () =
  [
    ("env display empty is dash",
     format_env_display None [] = "-");
    ( "env display sorted masked",
      format_env_display
        (Some [ ("B", "two"); ("A", "one") ])
        []
      = "A=*****, B=*****" );
    ( "sanitize strips CSI",
      sanitize_terminal_text "a\x1b[31mb\x1b[0mc" = "abc" );
    ( "sanitize keeps tab/newline",
      sanitize_terminal_text "a\tb\nc" = "a\tb\nc" );
    ( "resume prefers name",
      resume_command (Some "my-thread") (Some "id")
      = Some "codex resume my-thread" );
    ( "resume dash name double-dash",
      resume_command (Some "-starts-with-dash") None
      = Some "codex resume -- -starts-with-dash" );
    ( "resume quotes spaces",
      resume_command (Some "two words") None
      = Some "codex resume 'two words'" );
    ( "legacy landlock canonicalised",
      parse_overrides [ "use_legacy_landlock=true" ]
      = Ok [ ("features.use_legacy_landlock", TBool true) ] );
    ( "unknown legacy field errors",
      match legacy_keys [ "future_setting=true" ] with
      | Error _ -> true
      | Ok _ -> false );
    ( "conversation flag table size",
      List.length conversation_flags = 9 );
  ]
