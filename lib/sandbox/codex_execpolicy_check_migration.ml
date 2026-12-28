(* Execpolicy check command + sandbox migration.

   Upstream: codex-rs/execpolicy/src/{execpolicycheck,
   sandbox_migration,main,lib}.rs. Baseline: openai/codex 52baeae.
   ococ reuse: none -- no execpolicy surface in ococ; JSON string
   escaping is local (protocol line owns the JSON codec). *)

open Codex_execpolicy

(* ---- execpolicycheck.rs ---- *)

type exec_policy_check_command = {
  rules : string list;
  pretty : bool;
  resolve_host_executables : bool;
  command : string list;
}

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | '\x08' -> Buffer.add_string buf "\\b"
      | '\x0c' -> Buffer.add_string buf "\\f"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_string s = "\"" ^ json_escape s ^ "\""

let json_string_list xs =
  "[" ^ String.concat "," (List.map json_string xs) ^ "]"

(* RuleMatch serde shape (execpolicy-rules/src/rule.rs,
   rename_all camelCase): prefix match carries matchedPrefix/
   decision and optional resolvedProgram/justification;
   heuristics match is tagged heuristicsRuleMatch. *)
type json_value =
  | J_string of string
  | J_array of json_value list
  | J_object of (string * json_value) list

let rule_match_to_json_value = function
  | Prefix_rule_match { matched_prefix; decision; resolved_program;
                        justification } ->
      let fields =
        [ ("matchedPrefix",
           J_array (List.map (fun s -> J_string s) matched_prefix));
          ("decision", J_string (decision_to_string decision)) ]
        @ (match resolved_program with
           | Some p -> [ ("resolvedProgram", J_string p) ]
           | None -> [])
        @ (match justification with
           | Some j -> [ ("justification", J_string j) ]
           | None -> [])
      in
      J_object [ ("prefixRuleMatch", J_object fields) ]
  | Heuristics_rule_match { command; decision } ->
      J_object
        [ ( "heuristicsRuleMatch",
            J_object
              [ ("command", J_array (List.map (fun s -> J_string s) command));
                ("decision", J_string (decision_to_string decision)) ] ) ]

let rec render_json_compact = function
  | J_string s -> json_string s
  | J_array items ->
      "[" ^ String.concat "," (List.map render_json_compact items) ^ "]"
  | J_object fields ->
      "{"
      ^ String.concat ","
          (List.map
             (fun (k, v) -> json_string k ^ ":" ^ render_json_compact v)
             fields)
      ^ "}"

(* serde_json::to_string_pretty: 2-space indent at every level,
   empty array/object stay inline. *)
let render_json_pretty json =
  let indent n = String.make (2 * n) ' ' in
  let rec go depth = function
    | J_string s -> json_string s
    | J_array [] -> "[]"
    | J_array items ->
        "[\n"
        ^ String.concat ",\n"
            (List.map (fun v -> indent (depth + 1) ^ go (depth + 1) v) items)
        ^ "\n" ^ indent depth ^ "]"
    | J_object [] -> "{}"
    | J_object fields ->
        "{\n"
        ^ String.concat ",\n"
            (List.map
               (fun (k, v) ->
                 indent (depth + 1) ^ json_string k ^ ": " ^ go (depth + 1) v)
               fields)
        ^ "\n" ^ indent depth ^ "}"
  in
  go 0 json

let rule_match_to_json m = render_json_compact (rule_match_to_json_value m)

(* format_matches_json: {"matchedRules":[...],"decision":...}
   with decision omitted when nothing matched. *)
let format_matches_json matched_rules ~pretty =
  let decision =
    List.fold_left
      (fun acc m ->
        let d = rule_match_decision m in
        match acc with
        | None -> Some d
        | Some cur -> if decision_rank d > decision_rank cur then Some d else acc)
      None matched_rules
  in
  let fields =
    [ ("matchedRules", J_array (List.map rule_match_to_json_value matched_rules)) ]
    @ (match decision with
       | Some d -> [ ("decision", J_string (decision_to_string d)) ]
       | None -> [])
  in
  let json = J_object fields in
  if pretty then render_json_pretty json else render_json_compact json

let read_file path =
  let ic = open_in_bin path in
  let content = really_input_string ic (in_channel_length ic) in
  close_in ic;
  content

(* load_policies: one PolicyParser across all files in argument
   order (not per-file overlays: host_executable definitions and
   pending example validation span files).  read_to_string rejects
   invalid UTF-8 as a read failure; anyhow context wording
   verbatim. *)
let load_policies policy_paths =
  let builder = new_policy_builder () in
  let read_policy_file path =
    try
      let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
      let buf = Buffer.create 4096 in
      let chunk = Bytes.create 4096 in
      let rec fill () =
        let read = Unix.read fd chunk 0 4096 in
        if read > 0 then begin
          Buffer.add_subbytes buf chunk 0 read;
          fill ()
        end
      in
      fill ();
      Unix.close fd;
      let contents = Buffer.contents buf in
      if Codex_sandbox_launch.path_is_valid_utf8 contents then Ok contents
      else
        Error
          (Printf.sprintf
             "failed to read policy at %s\n\nCaused by:\n    stream did not \
              contain valid UTF-8"
             path)
    with Unix.Unix_error (error, _, _) ->
      Error
        (Printf.sprintf "failed to read policy at %s\n\nCaused by:\n    %s \
                         (os error %d)"
           path (Unix.error_message error)
           (Codex_managed_proxy_bridge.errno_of_unix_error error))
  in
  let rec go = function
    | [] -> Ok (builder_build builder)
    | path :: rest -> (
        match read_policy_file path with
        | Error _ as error -> error
        | Ok contents -> (
            match parse_into builder ~policy_identifier:path contents with
            | Ok () -> go rest
            | Error e ->
                Error
                  (Printf.sprintf
                     "failed to parse policy at %s\n\nCaused by:\n    %s" path
                     (error_to_string e))))
  in
  go policy_paths

let run_check cmd =
  match load_policies cmd.rules with
  | Error e -> Error e
  | Ok policy ->
      let matched =
        matches_for_command_with_options policy cmd.command
          ~heuristics_fallback:None
          { resolve_host_executables = cmd.resolve_host_executables }
      in
      Ok (format_matches_json matched ~pretty:cmd.pretty)

(* ---- sandbox_migration.rs ---- *)

let migration_marker_filename = ".sandbox_migration"

(* serde_json::from_str::<Vec<String>>: strict JSON string array.
   Whitespace is space/tab/CR/LF; strings take the JSON escapes
   including \uXXXX with surrogate pairs; unescaped control
   characters, trailing commas, missing commas, non-string
   elements and trailing garbage all fail (the line is kept). *)
let parse_json_string_array text =
  let n = String.length text in
  let i = ref 0 in
  let skip_ws () =
    while
      !i < n
      && (text.[!i] = ' ' || text.[!i] = '\t' || text.[!i] = '\n'
          || text.[!i] = '\r')
    do
      incr i
    done
  in
  let hex4 () =
    if !i + 4 > n then None
    else
      let value = ref 0 in
      let ok = ref true in
      for k = 0 to 3 do
        let c = text.[!i + k] in
        let digit =
          if c >= '0' && c <= '9' then Char.code c - Char.code '0'
          else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
          else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
          else -1
        in
        if digit < 0 then ok := false else value := (!value * 16) + digit
      done;
      if !ok then begin
        i := !i + 4;
        Some !value
      end
      else None
  in
  let add_utf8 buf codepoint =
    if codepoint < 0x80 then Buffer.add_char buf (Char.chr codepoint)
    else if codepoint < 0x800 then begin
      Buffer.add_char buf (Char.chr (0xC0 lor (codepoint lsr 6)));
      Buffer.add_char buf (Char.chr (0x80 lor (codepoint land 0x3F)))
    end
    else if codepoint < 0x10000 then begin
      Buffer.add_char buf (Char.chr (0xE0 lor (codepoint lsr 12)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((codepoint lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (codepoint land 0x3F)))
    end
    else begin
      Buffer.add_char buf (Char.chr (0xF0 lor (codepoint lsr 18)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((codepoint lsr 12) land 0x3F)));
      Buffer.add_char buf
        (Char.chr (0x80 lor ((codepoint lsr 6) land 0x3F)));
      Buffer.add_char buf (Char.chr (0x80 lor (codepoint land 0x3F)))
    end
  in
  let parse_string () =
    if !i >= n || text.[!i] <> '"' then None
    else begin
      incr i;
      let buf = Buffer.create 16 in
      let rec go () =
        if !i >= n then None
        else
          match text.[!i] with
          | '"' ->
              incr i;
              Some (Buffer.contents buf)
          | '\\' -> (
              if !i + 1 >= n then None
              else
                match text.[!i + 1] with
                | '"' -> Buffer.add_char buf '"'; i := !i + 2; go ()
                | '\\' -> Buffer.add_char buf '\\'; i := !i + 2; go ()
                | '/' -> Buffer.add_char buf '/'; i := !i + 2; go ()
                | 'b' -> Buffer.add_char buf '\x08'; i := !i + 2; go ()
                | 'f' -> Buffer.add_char buf '\x0c'; i := !i + 2; go ()
                | 'n' -> Buffer.add_char buf '\n'; i := !i + 2; go ()
                | 'r' -> Buffer.add_char buf '\r'; i := !i + 2; go ()
                | 't' -> Buffer.add_char buf '\t'; i := !i + 2; go ()
                | 'u' -> (
                    i := !i + 2;
                    match hex4 () with
                    | None -> None
                    | Some high when high >= 0xD800 && high <= 0xDBFF -> (
                        if
                          !i + 1 < n && text.[!i] = '\\'
                          && text.[!i + 1] = 'u'
                        then begin
                          i := !i + 2;
                          match hex4 () with
                          | Some low when low >= 0xDC00 && low <= 0xDFFF ->
                              add_utf8 buf
                                (0x10000
                                 + ((high - 0xD800) lsl 10)
                                 + (low - 0xDC00));
                              go ()
                          | _ -> None
                        end
                        else None)
                    | Some low when low >= 0xDC00 && low <= 0xDFFF -> None
                    | Some codepoint ->
                        add_utf8 buf codepoint;
                        go ())
                | _ -> None)
          | c when Char.code c < 0x20 -> None
          | c ->
              Buffer.add_char buf c;
              incr i;
              go ()
      in
      go ()
    end
  in
  skip_ws ();
  if !i >= n || text.[!i] <> '[' then None
  else begin
    incr i;
    skip_ws ();
    let rec elements acc =
      skip_ws ();
      match parse_string () with
      | None -> None
      | Some token -> (
          skip_ws ();
          if !i < n && text.[!i] = ',' then begin
            incr i;
            elements (token :: acc)
          end
          else if !i < n && text.[!i] = ']' then begin
            incr i;
            Some (List.rev (token :: acc))
          end
          else None)
    in
    let result =
      if !i < n && text.[!i] = ']' then begin
        incr i;
        Some []
      end
      else elements []
    in
    match result with
    | None -> None
    | Some tokens ->
        skip_ws ();
        if !i = n then Some tokens else None
  end

(* should_remove_rule: exact banned allow rule line. *)
let should_remove_rule line banned =
  let strip_suffix suffix s =
    let ls = String.length s and lf = String.length suffix in
    if ls >= lf && String.sub s (ls - lf) lf = suffix then
      Some (String.sub s 0 (ls - lf))
    else None
  in
  let line =
    match strip_suffix "\n" line with Some s -> s | None -> line
  in
  let line =
    match strip_suffix "\r" line with Some s -> s | None -> line
  in
  let prefix = "prefix_rule(pattern=" in
  let lp = String.length prefix in
  if String.length line <= lp || String.sub line 0 lp <> prefix then false
  else
    match
      strip_suffix ", decision=\"allow\")"
        (String.sub line lp (String.length line - lp))
    with
    | None -> false
    | Some pattern_json -> (
        match parse_json_string_array pattern_json with
        | None -> false
        | Some tokens ->
            let lowered = List.map String.lowercase_ascii tokens in
            List.exists
              (fun banned_prefix ->
                List.map String.lowercase_ascii banned_prefix = lowered)
              banned)

let strip_banned_allow_rules contents banned =
  (* split_inclusive '\n' *)
  let lines = ref [] in
  let start = ref 0 in
  for i = 0 to String.length contents - 1 do
    if contents.[i] = '\n' then begin
      lines := String.sub contents !start (i - !start + 1) :: !lines;
      start := i + 1
    end
  done;
  if !start < String.length contents then
    lines :=
      String.sub contents !start (String.length contents - !start)
      :: !lines;
  List.rev !lines
  |> List.filter (fun line -> not (should_remove_rule line banned))
  |> String.concat ""

(* io::Error Display: message plus "(os error N)". *)
let io_error_string error =
  Printf.sprintf "%s (os error %d)" (Unix.error_message error)
    (Codex_managed_proxy_bridge.errno_of_unix_error error)

let read_file_result path =
  try
    let fd = Unix.openfile path [ Unix.O_RDONLY ] 0 in
    let buf = Buffer.create 4096 in
    let chunk = Bytes.create 4096 in
    let rec fill () =
      let read = Unix.read fd chunk 0 4096 in
      if read > 0 then begin
        Buffer.add_subbytes buf chunk 0 read;
        fill ()
      end
    in
    fill ();
    Unix.close fd;
    let contents = Buffer.contents buf in
    if Codex_sandbox_launch.path_is_valid_utf8 contents then Ok contents
    else Error "stream did not contain valid UTF-8"
  with Unix.Unix_error (Unix.ENOENT, _, _) -> Error "not-found"
       | Unix.Unix_error (error, _, _) -> Error (io_error_string error)

(* clean_rules_file: a missing policy file is Ok, every other read
   failure (including invalid UTF-8) propagates; the rewrite
   re-reads through a read/write handle and seek+write+set_len in
   place, preserving the inode. *)
let clean_rules_file policy_path banned_prefixes =
  match read_file_result policy_path with
  | Error "not-found" -> Ok ()
  | Error _ as error -> error
  | Ok contents ->
      if strip_banned_allow_rules contents banned_prefixes = contents then
        Ok ()
      else
        try
          let fd = Unix.openfile policy_path [ Unix.O_RDWR ] 0 in
          let buf = Buffer.create 4096 in
          let chunk = Bytes.create 4096 in
          let rec fill () =
            let read = Unix.read fd chunk 0 4096 in
            if read > 0 then begin
              Buffer.add_subbytes buf chunk 0 read;
              fill ()
            end
          in
          fill ();
          let contents = Buffer.contents buf in
          if not (Codex_sandbox_launch.path_is_valid_utf8 contents) then begin
            Unix.close fd;
            Error "stream did not contain valid UTF-8"
          end
          else
            let retained =
              strip_banned_allow_rules contents banned_prefixes
            in
            if retained = contents then begin
              Unix.close fd;
              Ok ()
            end
            else begin
              ignore (Unix.lseek fd 0 Unix.SEEK_SET);
              let bytes = Bytes.of_string retained in
              let rec write_all offset =
                if offset < Bytes.length bytes then
                  let written =
                    Unix.write fd bytes offset (Bytes.length bytes - offset)
                  in
                  write_all (offset + written)
              in
              write_all 0;
              Unix.ftruncate fd (String.length retained);
              Unix.close fd;
              Ok ()
            end
        with Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ()
             | Unix.Unix_error (error, _, _) -> Error (io_error_string error)

let rec create_dir_all path =
  if path = "" || path = "." || path = "/" then Ok ()
  else
    try
      Unix.mkdir path 0o755;
      Ok ()
    with
    | Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
    | Unix.Unix_error (Unix.ENOENT, _, _) -> (
        match create_dir_all (Filename.dirname path) with
        | Error _ as error -> error
        | Ok () -> (
            try
              Unix.mkdir path 0o755;
              Ok ()
            with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
                 | Unix.Unix_error (error, _, _) ->
                     Error (io_error_string error)))
    | Unix.Unix_error (error, _, _) -> Error (io_error_string error)

(* write_migration_marker: create_dir_all, then a noclobber
   persist of "v1\n"; AlreadyExists is Ok. *)
let write_migration_marker codex_home marker =
  match create_dir_all codex_home with
  | Error _ as error -> error
  | Ok () -> (
      try
        let fd =
          Unix.openfile marker
            [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_EXCL ]
            0o600
        in
        let bytes = Bytes.of_string "v1\n" in
        ignore (Unix.write fd bytes 0 (Bytes.length bytes));
        Unix.close fd;
        Ok ()
      with Unix.Unix_error (Unix.EEXIST, _, _) -> Ok ()
           | Unix.Unix_error (error, _, _) -> Error (io_error_string error))

(* prefix_rule_migration: one-shot, marker in codex_home.
   try_exists errors propagate (only ENOENT means absent). *)
let prefix_rule_migration ~codex_home ~policy_path ~banned_prefixes =
  let marker = Filename.concat codex_home migration_marker_filename in
  let marker_exists =
    try
      ignore (Unix.stat marker);
      Ok true
    with Unix.Unix_error (Unix.ENOENT, _, _) -> Ok false
         | Unix.Unix_error (error, _, _) -> Error (io_error_string error)
  in
  match marker_exists with
  | Error _ as error -> error
  | Ok true -> Ok ()
  | Ok false -> (
      match clean_rules_file policy_path banned_prefixes with
      | Error _ as error -> error
      | Ok () -> write_migration_marker codex_home marker)
