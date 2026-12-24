(* Completeness deepening round 19: PowerShell AST parser
   process + tree-sitter lowering residual bodies. Semantic 1:1
   transcription against upstream 52baeae of:
   - shell-command/src/command_safety/powershell_parser.rs
     (367 lines), earlier reached only through the embedded
     powershell_parser.ps1 asset and plan projections:
     parse_with_powershell_ast (per-executable cache behind one
     mutex, poison recovery), try_parse_powershell_ast_commands,
     parse_with_cached_process (spawn-on-miss, drop-and-retry
     once), encode_powershell_base64 (UTF-16LE + standard
     base64), encoded_parser_script, PowershellParserProcess
     spawn/parse/Drop, take_child_stdin, take_child_stdout,
     serialize_request, deserialize_response,
     PowershellParserResponse::into_outcome, kill_child;
   - shell-command/src/command_safety/powershell_tree_sitter.rs
     named helpers earlier inlined under other names in
     codex_shell_lowering / codex_tree_sitter_cst_binding:
     is_allowed_named_kind, push_inline_parameter_equals,
     is_rejected_inline_parameter_character,
     is_inline_parameter_token_separator, parse_single_quoted,
     parse_bare_word (with is_rejected_bare_character and
     decode_backtick_escape carried copy-style).
   Host effects enter as injected inputs at the upstream call
   boundary: Command spawn (argv + env scrub flag), child
   stdin/stdout take, write/flush/read_line, kill/wait. The
   request/response JSON codec, UTF-16LE base64, outcome
   filtering, cache retry and lexical helpers execute for real.
   No PowerShell process is spawned here; the live parser arms
   remain unverified on this Linux host (platform_verified =
   false). Approximations registered: serde_json error wording
   inside the two context strings is modelled, not byte-exact;
   deny_unknown_fields and the id/status/commands shape are
   enforced by the local decoder; char handling is over bytes
   (Unicode whitespace/alias arms stay with the tree-sitter
   binding module); the mutex is modelled as a poison flag on
   the cache record. ococ overlap registered only: no ococ
   PowerShell parser; base64 alphabet/padding and backtick
   table reused copy-style from existing occx modules. *)

let platform_verified = false

(* ---- 0. shapes (powershell_parser.rs:45-51, 240-276) ---- *)

type powershell_parse_outcome =
  | Commands of string list list
  | Unsupported
  | Failed

type powershell_parser_request = { request_id : int; payload : string }

type powershell_parser_response = {
  response_id : int;
  status : string;
  commands : string list list option;
}

type io_error = { kind : string; message : string }

let io_error kind message = { kind; message }

(* ---- 1. encode_powershell_base64 / encoded_parser_script ---- *)

let base64_alphabet =
  "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"

let base64_encode bytes =
  let n = String.length bytes in
  let buf = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let b0 = Char.code bytes.[i] in
      let b1 = if i + 1 < n then Char.code bytes.[i + 1] else 0 in
      let b2 = if i + 2 < n then Char.code bytes.[i + 2] else 0 in
      Buffer.add_char buf base64_alphabet.[b0 lsr 2];
      Buffer.add_char buf base64_alphabet.[((b0 land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char buf
        (if i + 1 < n then
           base64_alphabet.[((b1 land 15) lsl 2) lor (b2 lsr 6)]
         else '=');
      Buffer.add_char buf
        (if i + 2 < n then base64_alphabet.[b2 land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents buf

(* UTF-8 decode to code points; invalid sequences become U+FFFD
   (Rust &str input is always valid UTF-8). *)
let utf8_code_points s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) (b :: acc)
      else if b < 0xE0 && i + 1 < n then
        go (i + 2)
          ((((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F)) :: acc)
      else if b < 0xF0 && i + 2 < n then
        go (i + 3)
          ((((b land 0x0F) lsl 12)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
            lor (Char.code s.[i + 2] land 0x3F))
           :: acc)
      else if i + 3 < n then
        go (i + 4)
          ((((b land 0x07) lsl 18)
            lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
            lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
            lor (Char.code s.[i + 3] land 0x3F))
           :: acc)
      else go (i + 1) (0xFFFD :: acc)
  in
  go 0 []

let encode_powershell_base64 script =
  let buf = Buffer.create (String.length script * 2) in
  let push_unit u =
    Buffer.add_char buf (Char.chr (u land 0xFF));
    Buffer.add_char buf (Char.chr ((u lsr 8) land 0xFF))
  in
  List.iter
    (fun cp ->
      if cp < 0x10000 then push_unit cp
      else begin
        let v = cp - 0x10000 in
        push_unit (0xD800 lor (v lsr 10));
        push_unit (0xDC00 lor (v land 0x3FF))
      end)
    (utf8_code_points script);
  base64_encode (Buffer.contents buf)

(* POWERSHELL_PARSER_SCRIPT is the include_str! asset carried in
   codex_embedded_assets; encoded once (LazyLock). *)
let encoded_parser_script_cache = ref None

let encoded_parser_script () =
  match !encoded_parser_script_cache with
  | Some encoded -> encoded
  | None ->
      let encoded =
        encode_powershell_base64
          Codex_embedded_assets.powershell_parser_ps1
      in
      encoded_parser_script_cache := Some encoded;
      encoded

(* ---- 2. request/response codec (216-276) ---- *)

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
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

(* serialize_request: serde_json::to_string, field order id,
   payload; failure wraps as InvalidData with context. Encoding
   a u64 + String cannot fail, so the Ok arm is the live one. *)
let serialize_request request =
  Ok
    (Printf.sprintf "{\"id\":%d,\"payload\":\"%s\"}" request.request_id
       (json_escape request.payload))

(* Minimal JSON decoder for the response shape; unknown fields
   rejected (deny_unknown_fields). *)
type json =
  | JNull
  | JNum of int
  | JStr of string
  | JArr of json list
  | JObj of (string * json) list

let parse_json s =
  let n = String.length s in
  let pos = ref 0 in
  let fail msg = raise (Failure msg) in
  let peek () = if !pos < n then Some s.[!pos] else None in
  let skip_ws () =
    while
      !pos < n
      && (s.[!pos] = ' ' || s.[!pos] = '\t' || s.[!pos] = '\n'
         || s.[!pos] = '\r')
    do
      incr pos
    done
  in
  let expect c =
    skip_ws ();
    if peek () = Some c then incr pos else fail "expected delimiter"
  in
  let rec value () =
    skip_ws ();
    match peek () with
    | Some '{' ->
        incr pos;
        let rec fields acc =
          skip_ws ();
          if peek () = Some '}' then begin
            incr pos;
            JObj (List.rev acc)
          end
          else begin
            let key = string () in
            expect ':';
            let v = value () in
            skip_ws ();
            if peek () = Some ',' then begin
              incr pos;
              fields ((key, v) :: acc)
            end
            else fields ((key, v) :: acc)
          end
        in
        fields []
    | Some '[' ->
        incr pos;
        let rec items acc =
          skip_ws ();
          if peek () = Some ']' then begin
            incr pos;
            JArr (List.rev acc)
          end
          else begin
            let v = value () in
            skip_ws ();
            if peek () = Some ',' then incr pos;
            items (v :: acc)
          end
        in
        items []
    | Some '"' -> JStr (string ())
    | Some 'n' ->
        if String.length s - !pos >= 4 && String.sub s !pos 4 = "null" then begin
          pos := !pos + 4;
          JNull
        end
        else fail "expected value"
    | Some c when c >= '0' && c <= '9' ->
        let start = !pos in
        while !pos < n && s.[!pos] >= '0' && s.[!pos] <= '9' do
          incr pos
        done;
        JNum (int_of_string (String.sub s start (!pos - start)))
    | _ -> fail "expected value"
  and string () =
    skip_ws ();
    if peek () <> Some '"' then fail "expected string";
    incr pos;
    let buf = Buffer.create 16 in
    let rec go () =
      if !pos >= n then fail "unterminated string";
      match s.[!pos] with
      | '"' ->
          incr pos;
          Buffer.contents buf
      | '\\' ->
          incr pos;
          if !pos >= n then fail "unterminated escape";
          (match s.[!pos] with
           | 'n' -> Buffer.add_char buf '\n'
           | 'r' -> Buffer.add_char buf '\r'
           | 't' -> Buffer.add_char buf '\t'
           | 'b' -> Buffer.add_char buf '\008'
           | 'f' -> Buffer.add_char buf '\012'
           | 'u' when !pos + 4 < n ->
               let hex = String.sub s (!pos + 1) 4 in
               pos := !pos + 4;
               Buffer.add_char buf
                 (Char.chr (int_of_string ("0x" ^ hex) land 0xFF))
           | c -> Buffer.add_char buf c);
          incr pos;
          go ()
      | c ->
          Buffer.add_char buf c;
          incr pos;
          go ()
    in
    go ()
  in
  try
    let v = value () in
    skip_ws ();
    if !pos <> n then Error "trailing characters" else Ok v
  with Failure msg -> Error msg

let deserialize_response response_line =
  let wrap msg =
    Error
      (io_error "InvalidData"
         ("failed to parse PowerShell parser response: " ^ msg))
  in
  match parse_json response_line with
  | Error msg -> wrap msg
  | Ok (JObj fields) -> (
      let unknown =
        List.exists
          (fun (k, _) -> k <> "id" && k <> "status" && k <> "commands")
          fields
      in
      if unknown then wrap "unknown field"
      else
        match
          ( List.assoc_opt "id" fields,
            List.assoc_opt "status" fields,
            List.assoc_opt "commands" fields )
        with
        | Some (JNum id), Some (JStr status), commands_field ->
            let commands =
              match commands_field with
              | None | Some JNull -> Ok None
              | Some (JArr rows) ->
                  let row = function
                    | JArr words ->
                        let rec words_of acc = function
                          | [] -> Ok (List.rev acc)
                          | JStr w :: rest -> words_of (w :: acc) rest
                          | _ -> Error "invalid type: expected a string"
                        in
                        words_of [] words
                    | _ -> Error "invalid type: expected a sequence"
                  in
                  let rec rows_of acc = function
                    | [] -> Ok (Some (List.rev acc))
                    | r :: rest -> (
                        match row r with
                        | Ok words -> rows_of (words :: acc) rest
                        | Error _ as e -> e)
                  in
                  rows_of [] rows
              | Some _ -> Error "invalid type: expected a sequence"
            in
            (match commands with
             | Ok commands ->
                 Ok { response_id = id; status; commands }
             | Error msg -> wrap msg)
        | _ -> wrap "missing field")
  | Ok _ -> wrap "invalid type: expected struct PowershellParserResponse"

(* PowershellParserResponse::into_outcome *)
let into_outcome response =
  match response.status with
  | "ok" -> (
      match response.commands with
      | Some commands
        when commands <> []
             && List.for_all
                  (fun cmd ->
                    cmd <> [] && List.for_all (fun word -> word <> "") cmd)
                  commands ->
          Commands commands
      | _ -> Unsupported)
  | "unsupported" -> Unsupported
  | _ -> Failed

(* ---- 3. parser process (103-214, 278-281) ---- *)

type host = {
  spawn_child :
    executable:string -> args:string list -> scrub_env:bool ->
    (string, io_error) result;
  take_stdin : string -> string option;
  take_stdout : string -> string option;
  write_all : string -> string -> (unit, io_error) result;
  flush : string -> (unit, io_error) result;
  read_line : string -> (string, io_error) result;
  kill : string -> unit;
  wait : string -> unit;
}

(* kill_child: kill + wait, both results ignored. *)
let kill_child host child =
  host.kill child;
  host.wait child

let take_child_stdin host child =
  match host.take_stdin child with
  | Some stdin -> Ok stdin
  | None ->
      Error
        (io_error "BrokenPipe"
           "PowerShell parser child did not expose stdin")

let take_child_stdout host child =
  match host.take_stdout child with
  | Some stdout -> Ok stdout
  | None ->
      Error
        (io_error "BrokenPipe"
           "PowerShell parser child did not expose stdout")

type powershell_parser_process = {
  child : string;
  stdin : string;
  stdout : string;
  mutable next_request_id : int;
}

(* PowershellParserProcess::spawn *)
let spawn_parser_process host executable =
  let args =
    [ "-NoLogo"; "-NoProfile"; "-NonInteractive"; "-EncodedCommand";
      encoded_parser_script () ]
  in
  match host.spawn_child ~executable ~args ~scrub_env:true with
  | Error _ as e -> e
  | Ok child -> (
      match take_child_stdin host child with
      | Error error ->
          kill_child host child;
          Error error
      | Ok stdin -> (
          match take_child_stdout host child with
          | Error error ->
              kill_child host child;
              Error error
          | Ok stdout ->
              Ok { child; stdin; stdout; next_request_id = 0 }))

(* PowershellParserProcess::parse *)
let parse_with_process host process script =
  let request =
    { request_id = process.next_request_id;
      payload = encode_powershell_base64 script }
  in
  process.next_request_id <- process.next_request_id + 1;
  match serialize_request request with
  | Error _ as e -> e
  | Ok request_json -> (
      match host.write_all process.stdin (request_json ^ "\n") with
      | Error _ as e -> e
      | Ok () -> (
          match host.flush process.stdin with
          | Error _ as e -> e
          | Ok () -> (
              match host.read_line process.stdout with
              | Error _ as e -> e
              | Ok "" ->
                  Error
                    (io_error "UnexpectedEof"
                       "PowerShell parser closed stdout")
              | Ok response_line -> (
                  match deserialize_response response_line with
                  | Error _ as e -> e
                  | Ok response ->
                      if response.response_id <> request.request_id then
                        Error
                          (io_error "InvalidData"
                             (Printf.sprintf
                                "PowerShell parser returned response id \
                                 %d for request %d"
                                response.response_id request.request_id))
                      else Ok (into_outcome response)))))

(* Drop for PowershellParserProcess *)
let drop_parser_process host process = kill_child host process.child

(* ---- 4. cache (28-92) ---- *)

type parser_cache = {
  processes : (string, powershell_parser_process) Hashtbl.t;
  mutable poisoned : bool;
}

let make_parser_cache () =
  { processes = Hashtbl.create 4; poisoned = false }

(* parse_with_cached_process: spawn on miss; on parse error drop
   the cached child and retry once with a fresh one. *)
let parse_with_cached_process host cache executable script =
  let parser_key = executable in
  let rec attempt attempt_no =
    if attempt_no > 1 then Failed
    else begin
      let spawn_failed =
        if Hashtbl.mem cache.processes parser_key then false
        else
          match spawn_parser_process host executable with
          | Ok process ->
              Hashtbl.replace cache.processes parser_key process;
              false
          | Error _ -> true
      in
      if spawn_failed then Failed
      else
      match Hashtbl.find_opt cache.processes parser_key with
      | None -> Failed
      | Some process -> (
          match parse_with_process host process script with
          | Ok outcome -> outcome
          | Error _ when attempt_no = 0 ->
              Hashtbl.remove cache.processes parser_key;
              drop_parser_process host process;
              attempt 1
          | Error _ -> Failed)
    end
  in
  attempt 0

(* parse_with_powershell_ast: static cache behind one mutex;
   poisoned lock recovered via PoisonError::into_inner. *)
let global_parser_cache = make_parser_cache ()

let parse_with_powershell_ast host executable script =
  if global_parser_cache.poisoned then
    global_parser_cache.poisoned <- false;
  parse_with_cached_process host global_parser_cache executable script

let try_parse_powershell_ast_commands host executable script =
  match parse_with_powershell_ast host executable script with
  | Commands commands -> Some commands
  | Unsupported | Failed -> None

(* ---- 5. tree-sitter lowering residual helpers ---- *)

(* is_allowed_named_kind: the CST allowlist verbatim. *)
let is_allowed_named_kind kind =
  List.mem kind
    [ "program"; "statement_list"; "pipeline"; "pipeline_chain";
      "pipeline_chain_tail"; "command"; "command_name";
      "command_elements"; "command_argument_sep"; "command_parameter";
      "generic_token"; "array_literal_expression"; "unary_expression";
      "string_literal"; "verbatim_string_characters";
      "expandable_string_literal"; "integer_literal";
      "decimal_integer_literal"; "comment"; "empty_statement";
      "expression_with_unary_operator" ]

let is_rejected_bare_character c =
  List.mem c
    [ '$'; '@'; '\''; '"'; '('; ')'; '{'; '}'; '['; ']'; ';'; '|'; '&';
      '>'; '<'; ',' ]

let is_whitespace c =
  c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\011' || c = '\012'

let is_inline_parameter_token_separator c =
  is_whitespace c || List.mem c [ '|'; '&'; ';'; '#'; '>'; '<'; '('; ')'; '{'; '}' ]

let is_rejected_inline_parameter_character c =
  is_whitespace c || is_rejected_bare_character c || c = '`' || c = '#'

(* push_inline_parameter_equals: bare --flag=value only, equals
   strictly inside the token. *)
let push_inline_parameter_equals equals script start end_ =
  let token = String.sub script start (end_ - start) in
  if
    String.length token >= 2
    && token.[0] = '-' && token.[1] = '-'
    && String.for_all
         (fun c -> not (is_rejected_inline_parameter_character c))
         token
  then
    match String.index_opt token '=' with
    | Some relative
      when relative > 2 && relative + 1 < String.length token ->
        (start + relative) :: equals
    | _ -> equals
  else equals

let inline_double_dash_parameter_equals script =
  let n = String.length script in
  let rec scan i start equals =
    if i >= n then push_inline_parameter_equals equals script start n
    else if is_inline_parameter_token_separator script.[i] then
      scan (i + 1) (i + 1)
        (push_inline_parameter_equals equals script start i)
    else scan (i + 1) start equals
  in
  List.rev (scan 0 0 [])

let decode_backtick_escape = function
  | '0' -> '\000'
  | 'a' -> '\007'
  | 'b' -> '\008'
  | 'f' -> '\012'
  | 'n' -> '\n'
  | 'r' -> '\r'
  | 't' -> '\t'
  | 'v' -> '\011'
  | other -> other

(* parse_single_quoted over a char array; '' is an escaped '. *)
let parse_single_quoted chars start =
  let n = Array.length chars in
  let buf = Buffer.create 16 in
  let rec go i =
    if i >= n then Error "unterminated single-quoted string"
    else if chars.(i) = '\'' then
      if i + 1 < n && chars.(i + 1) = '\'' then begin
        Buffer.add_char buf '\'';
        go (i + 2)
      end
      else Ok (Buffer.contents buf, i + 1)
    else begin
      Buffer.add_char buf chars.(i);
      go (i + 1)
    end
  in
  go (start + 1)

(* parse_bare_word: backtick escapes decoded, `e refused,
   dynamic/structural characters refused. *)
let parse_bare_word chars start =
  let n = Array.length chars in
  let buf = Buffer.create 16 in
  let rec go i =
    if i >= n || is_whitespace chars.(i) then
      if Buffer.length buf = 0 then Error "empty bare word"
      else Ok (Buffer.contents buf, i)
    else
      let c = chars.(i) in
      if c = '`' then
        if i + 1 >= n then Error "trailing PowerShell escape"
        else if chars.(i + 1) = 'e' then
          Error "PowerShell-version-dependent escape"
        else begin
          Buffer.add_char buf (decode_backtick_escape chars.(i + 1));
          go (i + 2)
        end
      else if is_rejected_bare_character c then
        Error (Printf.sprintf "dynamic or structural bare character: '%c'" c)
      else begin
        Buffer.add_char buf c;
        go (i + 1)
      end
  in
  go start

let deepened_count = 21
