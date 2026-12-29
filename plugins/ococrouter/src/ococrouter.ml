(* ococrouter: occx-side plugin for lion's openairouter, written in OCaml.
   Spec: ococ plugins/openairouter/docs/OCCX-PLUGIN-SPEC.md
   Duties: discovery (GET /v1/relays, /v1/models, /v1/health),
   config generation + byte-exact off restore, /connect model + reasoning
   effort selection. Inference itself is plain Responses; occx core untouched. *)

let efforts = [ "none"; "minimal"; "low"; "medium"; "high"; "xhigh" ]

let fail msg = prerr_endline ("ococrouter: " ^ msg); exit 1

let read_file p =
  let ic = open_in_bin p in
  let n = in_channel_length ic in
  let s = really_input_string ic n in
  close_in ic; s

let write_file p s =
  let oc = open_out_bin p in output_string oc s; close_out oc

let file_exists p = try ignore (Unix.stat p); true with _ -> false

let codex_home () =
  match Sys.getenv_opt "CODEX_HOME" with
  | Some d when d <> "" -> d
  | _ -> Filename.concat (Sys.getenv "HOME") ".codex"

let config_path () = Filename.concat (codex_home ()) "config.toml"
let backup_path () = config_path () ^ ".openairouter.bak"

(* ---- minimal JSON: enough to read router discovery payloads ---- *)
type json = Null | Bool of bool | Num of float | Str of string
          | Arr of json list | Obj of (string * json) list

let parse_json s =
  let n = String.length s and i = ref 0 in
  let peek () = if !i < n then s.[!i] else '\000' in
  let skip () = while !i < n && (match s.[!i] with ' '|'\t'|'\n'|'\r' -> true | _ -> false) do incr i done in
  let expect c = skip (); if peek () <> c then fail ("bad JSON, expected " ^ String.make 1 c); incr i in
  let rec value () =
    skip ();
    match peek () with
    | '{' -> incr i; let rec fields acc =
        skip (); if peek () = '}' then (incr i; Obj (List.rev acc))
        else let k = string_ () in expect ':'; let v = value () in
             skip (); if peek () = ',' then (incr i; fields ((k,v)::acc))
             else (expect '}'; Obj (List.rev ((k,v)::acc)))
      in fields []
    | '[' -> incr i; let rec items acc =
        skip (); if peek () = ']' then (incr i; Arr (List.rev acc))
        else let v = value () in skip ();
             if peek () = ',' then (incr i; items (v::acc))
             else (expect ']'; Arr (List.rev (v::acc)))
      in items []
    | '"' -> Str (string_ ())
    | 't' -> lit "true" (Bool true) | 'f' -> lit "false" (Bool false)
    | 'n' -> lit "null" Null
    | _ -> let st = !i in
           while !i < n && (match s.[!i] with '0'..'9'|'-'|'+'|'.'|'e'|'E' -> true | _ -> false) do incr i done;
           if st = !i then fail "bad JSON value";
           Num (float_of_string (String.sub s st (!i - st)))
  and lit w v =
    if !i + String.length w > n || String.sub s !i (String.length w) <> w then fail "bad JSON literal";
    i := !i + String.length w; v
  and string_ () =
    skip (); expect '"'; let b = Buffer.create 32 in
    let rec go () =
      if !i >= n then fail "unterminated JSON string";
      match s.[!i] with
      | '"' -> incr i
      | '\\' -> incr i; (match peek () with
          | 'n' -> Buffer.add_char b '\n' | 't' -> Buffer.add_char b '\t'
          | 'r' -> Buffer.add_char b '\r' | 'b' -> Buffer.add_char b '\b'
          | 'f' -> Buffer.add_char b '\012' | '/' -> Buffer.add_char b '/'
          | '\\' -> Buffer.add_char b '\\' | '"' -> Buffer.add_char b '"'
          | 'u' -> let hex = String.sub s (!i+1) 4 in
                   let cp = int_of_string ("0x" ^ hex) in
                   i := !i + 4;
                   if cp < 0x80 then Buffer.add_char b (Char.chr cp)
                   else if cp < 0x800 then begin
                     Buffer.add_char b (Char.chr (0xC0 lor (cp lsr 6)));
                     Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F))) end
                   else begin
                     Buffer.add_char b (Char.chr (0xE0 lor (cp lsr 12)));
                     Buffer.add_char b (Char.chr (0x80 lor ((cp lsr 6) land 0x3F)));
                     Buffer.add_char b (Char.chr (0x80 lor (cp land 0x3F))) end
          | c -> fail ("bad JSON escape \\" ^ String.make 1 c));
        incr i; go ()
      | c -> Buffer.add_char b c; incr i; go ()
    in go (); Buffer.contents b
  in let v = value () in skip (); v

let field j k = match j with Obj fs -> List.assoc_opt k fs | _ -> None
let as_str = function Some (Str s) -> Some s | _ -> None
let as_arr = function Some (Arr l) -> l | _ -> []
let as_num = function Some (Num f) -> f | _ -> 0.

(* ---- loopback HTTP GET (router is local; no TLS needed) ---- *)
let parse_url u =
  let prefix = "http://" in
  if String.length u <= 7 || String.sub u 0 7 <> prefix then
    fail ("only http:// loopback router URLs supported: " ^ u);
  let rest = String.sub u 7 (String.length u - 7) in
  let slash = try String.index rest '/' with Not_found -> String.length rest in
  let hostport = String.sub rest 0 slash in
  let path = if slash < String.length rest then String.sub rest slash (String.length rest - slash) else "" in
  let host, port = match String.rindex_opt hostport ':' with
    | Some c -> (String.sub hostport 0 c,
                 int_of_string (String.sub hostport (c+1) (String.length hostport - c - 1)))
    | None -> (hostport, 80) in
  (host, port, path)

let http_get ~url ~token =
  let host, port, path = parse_url url in
  let addr = (Unix.gethostbyname host).Unix.h_addr_list.(0) in
  let sock = Unix.socket Unix.PF_INET Unix.SOCK_STREAM 0 in
  (try Unix.connect sock (Unix.ADDR_INET (addr, port))
   with e -> Unix.close sock;
     fail (Printf.sprintf "cannot connect to router at %s (%s); is openairouter running?"
             url (Printexc.to_string e)));
  let req = Printf.sprintf
      "GET %s HTTP/1.1\r\nHost: %s:%d\r\nAuthorization: Bearer %s\r\nAccept: application/json\r\nConnection: close\r\n\r\n"
      path host port token in
  ignore (Unix.write sock (Bytes.of_string req) 0 (String.length req));
  let buf = Buffer.create 8192 and chunk = Bytes.create 8192 in
  let rec rd () = let k = Unix.read sock chunk 0 8192 in
    if k > 0 then (Buffer.add_subbytes buf chunk 0 k; rd ()) in
  rd (); Unix.close sock;
  let raw = Buffer.contents buf in
  let sep = try
      let rec find i = if i + 4 > String.length raw then raise Not_found
        else if String.sub raw i 4 = "\r\n\r\n" then i else find (i+1) in find 0
    with Not_found -> fail "malformed HTTP response from router" in
  let head = String.sub raw 0 sep in
  let body = String.sub raw (sep+4) (String.length raw - sep - 4) in
  let status = try Scanf.sscanf head "HTTP/%s %d" (fun _ c -> c) with _ -> 0 in
  (* dechunk if needed *)
  let body =
    if String.lowercase_ascii head |> fun h ->
       let rec has i = i + 17 <= String.length h &&
         (String.sub h i 17 = "transfer-encoding" || has (i+1)) in has 0
    then begin
      let out = Buffer.create (String.length body) in
      let rec go i =
        if i < String.length body then
          match String.index_from_opt body i '\n' with
          | None -> ()
          | Some nl ->
            let size_s = String.trim (String.sub body i (nl - i)) in
            (match int_of_string_opt ("0x" ^ size_s) with
             | Some 0 | None -> ()
             | Some sz -> Buffer.add_string out (String.sub body (nl+1) sz);
                          go (nl + 1 + sz + 2))
      in go 0; Buffer.contents out
    end else body in
  (status, body)

(* ---- router settings ---- *)
type router = { base : string; token : string }

let router_of_args args =
  let base = ref (match Sys.getenv_opt "OCOCROUTER_URL" with Some u -> u | None -> "") in
  let token = ref (match Sys.getenv_opt "OCOCROUTER_TOKEN" with Some t -> t | None -> "") in
  let rec go = function
    | [] -> []
    | "--url" :: v :: rest -> base := v; go rest
    | "--token" :: v :: rest -> token := v; go rest
    | x :: rest -> x :: go rest in
  let rest = go args in
  if !base = "" then
    fail "router URL unknown: pass --url http://127.0.0.1:<port>/v1 or set OCOCROUTER_URL (port from openairouter config output, not guessed)";
  let b = if String.length !base > 0 && !base.[String.length !base - 1] = '/'
          then String.sub !base 0 (String.length !base - 1) else !base in
  ({ base = b; token = !token }, rest)

let mask t =
  if String.length t <= 4 then "****" else String.sub t 0 2 ^ "****" ^ String.sub t (String.length t - 2) 2

let get_json r path =
  let status, body = http_get ~url:(r.base ^ path) ~token:r.token in
  if status = 401 then fail "router rejected token (401 invalid_token); check OCOCROUTER_TOKEN";
  if status < 200 || status >= 300 then
    fail (Printf.sprintf "router %s -> HTTP %d: %s" path status body);
  parse_json body

type model_entry = { id : string; ctx : float; out_tok : float; msg_tok : float }

let check_positive m =
  if m.ctx <= 0. || m.out_tok <= 0. || m.msg_tok <= 0. then
    fail (Printf.sprintf "router sent non-positive metadata for %s (contextWindow=%g maxOutputTokens=%g maxMessageTokens=%g); refusing (agy zero-cap lesson)"
            m.id m.ctx m.out_tok m.msg_tok)

let entry_of prefix j =
  match as_str (field j "id") with
  | None -> None
  | Some id -> Some { id = prefix ^ id;
                      ctx = as_num (field j "contextWindow");
                      out_tok = as_num (field j "maxOutputTokens");
                      msg_tok = as_num (field j "maxMessageTokens") }

let discover r =
  let health = get_json r "/health" in
  (match as_str (field health "status") with
   | Some "ok" -> ()
   | _ -> fail "router health check not ok; not writing config");
  let relays = get_json r "/relays" in
  let models = ref [] in
  List.iter (fun relay ->
    let provider = Option.value (as_str (field relay "provider")) ~default:"?" in
    let group = Option.value (as_str (field relay "group")) ~default:"?" in
    List.iter (fun m ->
      match entry_of (Printf.sprintf "relay:%s/%s/" provider group) m with
      | Some e -> check_positive e; models := e :: !models | None -> ())
      (as_arr (field relay "models")))
    (as_arr (field relays "relays"));
  List.iter (fun m ->
    match entry_of "free:" m with
    | Some e -> check_positive e; models := e :: !models | None -> ())
    (as_arr (field relays "free"));
  List.rev !models

(* ---- config.toml managed write / byte restore ---- *)
let trim = String.trim
let starts_with s p = String.length s >= String.length p && String.sub s 0 (String.length p) = p

(* Single-owner rule for config.toml (lion dual-plugin conflict table):
   ococrouter and ococ-compat must never write over each other.
   Ownership markers: our managed comment + [model_providers.openairouter]
   section here; the ococ-compat managed block there. connect refuses
   while the compat block is present (its static model/catalog/profile
   surface would double-inject against router prompt/tool mapping);
   off refuses to byte-restore over a compat block added after connect.
   Remediation is explicit: ococ-compat uninstall first, then retry. *)
let router_marker = "# >>> ococrouter (managed by ococrouter/openairouter) >>>"
let compat_marker = "# >>> ococ-compat"

let contains_sub s sub =
  let n = String.length s and m = String.length sub in
  let rec go i = i + m <= n && (String.sub s i m = sub || go (i + 1)) in
  m = 0 || go 0

let current_config () =
  let cfg = config_path () in
  if file_exists cfg then read_file cfg else ""

(* Top-level TOML string value; both basic ("...") and literal ('...')
   strings count — a single-quoted model_provider = 'openairouter'
   is connected state, not a bypass. *)
let top_level_string content key =
  let rec go = function
    | [] -> None
    | line :: rest ->
        let t = trim line in
        if starts_with t "[" then None
        else match String.index_opt t '=' with
          | Some eq when trim (String.sub t 0 eq) = key ->
              let v = trim (String.sub t (eq + 1)
                              (String.length t - eq - 1)) in
              if String.length v >= 2 && (v.[0] = '"' || v.[0] = '\'') then
                (match String.index_from_opt v 1 v.[0] with
                 | Some e -> Some (String.sub v 1 (e - 1))
                 | None -> None)
              else None
          | _ -> go rest
  in go (String.split_on_char '\n' content)

let router_present content =
  contains_sub content router_marker
  || contains_sub content "[model_providers.openairouter]"
  || top_level_string content "model_provider" = Some "openairouter"

let compat_present content = contains_sub content compat_marker

(* Canonical conflict remediation, identical wording on both plugins:
   uninstall first, off second. Off first would byte-restore over
   (or refuse on) the compat block; uninstall first leaves clean
   router state that off can then restore. *)
let conflict_remediation =
  "remediation order (both plugins agree): 1) ococ-compat uninstall \
   2) ococrouter off 3) retry; do not run off first in conflict state"

let refuse_compat_present action =
  let content = current_config () in
  if compat_present content then
    fail (action ^ " refused: ococ-compat managed block present in "
          ^ config_path ()
          ^ " — config.toml has a single owner; ococ-compat static "
          ^ "models/catalog/profile must be off while openairouter owns "
          ^ "model selection (double prompt/tool injection otherwise). "
          ^ (if router_present content then conflict_remediation
             else "Run ococ-compat uninstall first, then retry")
          ^ ". Nothing written.")

let strip_compat_block content =
  (* Remove the ococ-compat managed block; used so off never revives
     a compat block that only survives inside the router backup. *)
  let in_block = ref false in
  String.concat "\n" (List.filter (fun line ->
    let t = trim line in
    if starts_with t compat_marker then (in_block := true; false)
    else if !in_block then begin
      if starts_with t "# <<< ococ-compat" then in_block := false;
      false
    end else true) (String.split_on_char '\n' content))

let strip_managed ?(keep_effort = false) content =
  (* Remove top-level model/model_provider/model_reasoning_effort keys and
     the [model_providers.openairouter] section; keep everything else. *)
  let lines = String.split_on_char '\n' content in
  let in_top = ref true and in_ours = ref false in
  let kept = List.filter (fun line ->
    let t = trim line in
    if t = router_marker then false
    else if starts_with t "[" then begin
      in_top := false;
      in_ours := (t = "[model_providers.openairouter]");
      not !in_ours
    end else if !in_ours then false
    else if !in_top then
      not (List.exists (fun k ->
        starts_with t (k ^ " ") || starts_with t (k ^ "=") || starts_with t (k ^ "\t"))
        (if keep_effort then [ "model"; "model_provider" ]
         else [ "model"; "model_provider"; "model_reasoning_effort" ]))
    else true) lines in
  String.concat "\n" kept

let toml_escape s =
  let b = Buffer.create (String.length s) in
  String.iter (fun c -> match c with
    | '"' -> Buffer.add_string b "\\\"" | '\\' -> Buffer.add_string b "\\\\"
    | c -> Buffer.add_char b c) s;
  Buffer.contents b

let write_config r ~model ~effort =
  refuse_compat_present "connect";
  let cfg = config_path () in
  let dir = codex_home () in
  if not (file_exists dir) then Unix.mkdir dir 0o755;
  let original = if file_exists cfg then read_file cfg else "" in
  let bak = backup_path () in
  if file_exists cfg && not (file_exists bak) then write_file bak original;
  let rest = strip_managed original in
  let head = Printf.sprintf "%s\nmodel = \"%s\"\nmodel_provider = \"openairouter\"\n%s"
      router_marker
      (toml_escape model)
      (match effort with Some e -> Printf.sprintf "model_reasoning_effort = \"%s\"\n" e | None -> "") in
  let section = Printf.sprintf
      "\n[model_providers.openairouter]\nname = \"openairouter\"\nbase_url = \"%s\"\nexperimental_bearer_token = \"%s\"\nrequires_openai_auth = false\nwire_api = \"responses\"\n"
      (toml_escape r.base) (toml_escape r.token) in
  write_file cfg (head ^ rest ^ section);
  Printf.printf "connected: model=%s%s provider=openairouter base_url=%s token=%s\n"
    model (match effort with Some e -> " effort=" ^ e | None -> "") r.base (mask r.token);
  print_endline "takes effect for new occx sessions/turns reading config.toml; current shell needs no alias/env (none installed)"

let cmd_off () =
  let cfg = config_path () and bak = backup_path () in
  (* Never byte-restore over a compat block: that would silently wipe
     the other plugin's managed state. Canonical order is uninstall
     first, off second — even when the backup also holds a compat
     block, which is stripped on restore so uninstall never revives
     it. Explicit /effort changes made while connected were mirrored
     into the backup by set_effort, so they survive off; the effort
     chosen at connect time alone does not. *)
  if compat_present (current_config ())
  then fail ("off refused: ococ-compat managed block present in " ^ cfg
             ^ "; byte-restore would silently wipe it. "
             ^ conflict_remediation ^ ". Nothing written.");
  if file_exists bak then begin
    let saved = read_file bak in
    let restored = strip_compat_block saved in
    write_file cfg restored; Unix.unlink bak;
    print_endline (if restored = saved
      then "off: config.toml byte-restored from backup (explicit /effort changes made while connected are preserved in it), backup removed, no alias/env residue"
      else "off: config.toml restored from backup with ococ-compat block stripped (uninstall does not revive it), backup removed, no alias/env residue")
  end else if file_exists cfg && router_present (read_file cfg) then begin
    write_file cfg (strip_managed ~keep_effort:true (read_file cfg));
    print_endline "off: no backup found; removed openairouter section and model keys, kept model_reasoning_effort (not a byte restore)"
  end else print_endline "off: not connected, nothing to do (idempotent)"

let parse_connect_args args =
  let model = ref None and effort = ref None in
  let rec go = function
    | [] -> ()
    | "--effort" :: e :: rest -> effort := Some e; go rest
    | "--model" :: m :: rest -> model := Some m; go rest
    | x :: rest when starts_with x "--effort=" ->
        effort := Some (String.sub x 9 (String.length x - 9)); go rest
    | x :: rest -> if !model = None then model := Some x else fail ("unexpected argument: " ^ x); go rest
  in go args;
  (match !effort with Some e when not (List.mem e efforts) ->
     fail ("bad reasoning effort '" ^ e ^ "'; use one of: " ^ String.concat " " efforts) | _ -> ());
  (!model, !effort)

let cmd_connect args =
  let r, rest = router_of_args args in
  let model, effort = parse_connect_args rest in
  let models = discover r in
  if models = [] then fail "router catalog empty (no enabled relay groups, no free models); not writing config";
  let model = match model with
    | Some m ->
        if not (List.exists (fun e -> e.id = m) models) then
          fail ("model not in router catalog: " ^ m ^ "\nrun: ococrouter models --url " ^ r.base);
        m
    | None ->
        print_endline "available models (pick one: ococrouter connect <model> [--effort low|medium|high|xhigh]):";
        List.iter (fun e -> Printf.printf "  %s  ctx=%d out=%d\n" e.id (int_of_float e.ctx) (int_of_float e.out_tok)) models;
        exit 0 in
  write_config r ~model ~effort

(* /effort, ococ usage: alias of the variant picker (tui_slash.ml
   variant.list, aliases thinking/effort, no argument opens the picker).
   Levels are the OpenAI effort vocabulary ococ variant.ml defaults to:
   none/minimal/low/medium/high/xhigh. Here the picker is text: no arg
   shows current + levels, one arg sets model_reasoning_effort. *)
let current_effort () =
  top_level_string (current_config ()) "model_reasoning_effort"

let effort_in_content e original =
  let lines = String.split_on_char '\n' original in
  let in_top = ref true and done_ = ref false in
  let out = List.concat_map (fun line ->
    let t = trim line in
    if starts_with t "[" then begin
      let pre = if !in_top && not !done_ then
          (done_ := true; [ Printf.sprintf "model_reasoning_effort = \"%s\"" e ]) else [] in
      in_top := false; pre @ [ line ]
    end else if !in_top && (starts_with t "model_reasoning_effort " ||
                            starts_with t "model_reasoning_effort=" ||
                            starts_with t "model_reasoning_effort\t") then begin
      done_ := true; [ Printf.sprintf "model_reasoning_effort = \"%s\"" e ]
    end else [ line ]) lines in
  let out = if !done_ then out
    else (match out with
          | [] | [ "" ] -> [ Printf.sprintf "model_reasoning_effort = \"%s\"" e; "" ]
          | _ -> Printf.sprintf "model_reasoning_effort = \"%s\"" e :: out) in
  String.concat "\n" out

(* Effort write path owner guard (lion bypass review): /effort is an
   ococrouter write to config.toml like connect, so it obeys the
   single-owner rule. Compat-owned config: refuse, write nothing.
   Conflict state: refuse with the canonical remediation order.
   Router-connected: allowed, and the change is mirrored into the
   openairouter backup so a later off byte-restore preserves this
   explicit /effort choice instead of silently wiping it (the effort
   picked at connect time alone still restores away with off).
   No owner: allowed as a plain codex config preference. *)
let set_effort e =
  let cfg = config_path () in
  let original = current_config () in
  if compat_present original && router_present original then
    fail ("effort refused: config.toml is in conflict state "
          ^ "(ococrouter + ococ-compat both present). "
          ^ conflict_remediation ^ ". Nothing written.")
  else if compat_present original then
    fail ("effort refused: ococ-compat owns " ^ cfg
          ^ " (managed block present); /effort writes only while "
          ^ "openairouter is connected or no plugin owns config.toml. "
          ^ "Run ococ-compat uninstall first, then ococrouter connect, "
          ^ "then /effort. Nothing written.");
  let dir = codex_home () in
  if not (file_exists dir) then Unix.mkdir dir 0o755;
  write_file cfg (effort_in_content e original);
  Printf.printf "effort=%s (model_reasoning_effort written to %s; rest of config preserved)\n" e cfg;
  if router_present original then begin
    let bak = backup_path () in
    if file_exists bak then
      write_file bak (effort_in_content e (read_file bak));
    print_endline "router connected: this explicit /effort change is preserved across ococrouter off (mirrored into the restore backup)"
  end;
  print_endline "takes effect for new occx sessions/turns reading config.toml"

let cmd_effort = function
  | [] ->
      let cur = current_effort () in
      Printf.printf "current reasoning effort: %s\n"
        (match cur with Some e -> e | None -> "(unset, model default)");
      print_endline "pick one (ococ /effort levels):";
      List.iter (fun e -> Printf.printf "  %s%s\n" e
                   (if cur = Some e then "  <- current" else "")) efforts;
      print_endline "set with: ococrouter effort <level>   (/effort <level> in occx)";
      let content = current_config () in
      if compat_present content && router_present content then
        print_endline ("note: conflict state; setting effort will refuse. "
                       ^ conflict_remediation)
      else if compat_present content then
        print_endline "note: ococ-compat owns config.toml; setting effort will refuse until uninstall + connect"
  | [ e ] ->
      if not (List.mem e efforts) then
        fail ("bad reasoning effort '" ^ e ^ "'; use one of: " ^ String.concat " " efforts);
      set_effort e
  | _ -> fail "usage: ococrouter effort [<level>]"

let cmd_models args =
  let r, _ = router_of_args args in
  List.iter (fun e -> Printf.printf "%s\tctx=%d\tout=%d\tmsg=%d\n"
               e.id (int_of_float e.ctx) (int_of_float e.out_tok) (int_of_float e.msg_tok))
    (discover r)

let cmd_status args =
  let cfg = config_path () in
  Printf.printf "config: %s (%s)\nbackup: %s\n" cfg
    (if file_exists cfg then "present" else "absent")
    (if file_exists (backup_path ()) then "present (off will byte-restore)" else "absent");
  let content = current_config () in
  let ours = router_present content in
  let theirs = compat_present content in
  Printf.printf "config owner: %s\n"
    (match ours, theirs with
     | true, true -> "CONFLICT (ococrouter + ococ-compat both present; "
                     ^ conflict_remediation ^ ")"
     | true, false -> "ococrouter/openairouter"
     | false, true -> "ococ-compat (connect/effort will refuse until uninstall)"
     | false, false -> "none");
  if file_exists cfg then
    List.iter (fun line ->
      let t = trim line in
      if starts_with t "model " || starts_with t "model=" || starts_with t "model_provider"
         || starts_with t "model_reasoning_effort" then print_endline ("  " ^ t))
      (String.split_on_char '\n' (read_file cfg));
  match args with
  | [] -> ()
  | _ -> let r, _ = router_of_args args in
         let h = get_json r "/health" in
         Printf.printf "router: %s status=%s relays=%g free=%g\n" r.base
           (Option.value (as_str (field h "status")) ~default:"?")
           (as_num (field h "relays")) (as_num (field h "free"))

let usage () =
  print_endline {|ococrouter — occx plugin for openairouter (OCaml)

  ococrouter models  --url http://127.0.0.1:<port>/v1 [--token T]
  ococrouter connect [<model>] [--effort none|minimal|low|medium|high|xhigh] --url ... [--token T]
                     no model: list catalog. With model: health+discovery,
                     verify model, write config.toml (backup first).
                     /connect in occx maps to this command.
  ococrouter effort  [<level>]  /effort (ococ variant picker): no level
                     shows current + levels none|minimal|low|medium|high|xhigh;
                     with level sets model_reasoning_effort, rest preserved
  ococrouter off     byte-restore config.toml from backup, no residue
  ococrouter status  [--url ...] show config + router health

Env: OCOCROUTER_URL, OCOCROUTER_TOKEN, CODEX_HOME.
Token is masked in output and never logged.|}

let () =
  match Array.to_list Sys.argv with
  | _ :: "models" :: args -> cmd_models args
  | _ :: "connect" :: args -> cmd_connect args
  | _ :: "on" :: args -> cmd_connect args
  | _ :: ("effort" | "thinking" | "variants") :: args -> cmd_effort args
  | _ :: "off" :: _ -> cmd_off ()
  | _ :: "status" :: args -> cmd_status args
  | _ :: ("help" | "--help" | "-h") :: _ -> usage ()
  | _ -> usage (); exit 2
