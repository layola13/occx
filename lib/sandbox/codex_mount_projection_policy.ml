(* Sandbox long tail: the remaining semantic surfaces of the T6
   track, transcribed in one place.

   Upstream: linux-sandbox/src/bwrap.rs (verify_pin,
   check_restriction_case, MountSources pinning),
   shell-command/src/command_safety/windows_dangerous_commands.rs
   + bash.rs heredoc handling, core/src/exec_policy.rs
   (ExecPolicyManager load/current/snapshot/amendment update),
   linux-sandbox/src/proxy_routing.rs host bridges,
   sandboxing/src/spawn.rs PTY/pipe spawn,
   protocol/src/permissions.rs ReadDenyMatcher symbolic roots +
   resolve_access precedence, linux-sandbox/src/credential_file.rs
   Projection::apply, helper_mounts.rs HelperMounts::prepare,
   sandboxing/src/linux_credential_files.rs prepare sequence,
   bundled_bwrap.rs seal bounds. Baseline: openai/codex 52baeae.

   Executor wiring that belongs to other lines (tokio tasks,
   guardian review, network-proxy extraction) is carried as
   callbacks with upstream ordering and wording; the state
   machines and decisions here are the transcription.
   ococ reuse: C stub shape from ococ lib/spawn_stubs.c /
   pty_stubs.c; no ococ sandbox code exists to reuse. *)

external statat_identity : int -> string -> string
  = "caml_codex_statat_identity"

external openat_flags : int -> string -> int -> int -> int
  = "caml_codex_openat_flags"

external sealed_memfd_exec : string -> string -> int
  = "caml_codex_sealed_memfd_exec"

external set_rlimit_fsize : int -> int = "caml_codex_set_rlimit_fsize"
external openpty_stub : unit -> int * int = "caml_codex_openpty"

let o_path = 0o10000000
let o_cloexec = 0o2000000
let o_nofollow = 0o400000

(* ---- bwrap.rs verify_pin / MountSources ---- *)

(* verify_pin: the name under the pinned parent must still be
   the pinned inode; a swapped mount source is fatal. *)
let verify_pin ~label ~pin_fd ~parent_fd ~name =
  try
    let identity = statat_identity parent_fd name in
    let pinned = Unix.fstat (Obj.magic pin_fd : Unix.file_descr) in
    match String.split_on_char ' ' identity with
    | dev :: ino :: _ ->
        if int_of_string_opt dev = Some pinned.Unix.st_dev
           && int_of_string_opt ino = Some pinned.Unix.st_ino
        then Ok ()
        else Error (Printf.sprintf "mount source changed: %S" label)
    | _ -> Error (Printf.sprintf "mount source changed: %S" label)
  with Unix.Unix_error (e, _, _) -> Error (Unix.error_message e)

(* A synthetic root distinguishes names that a host filesystem
   may fold together. Let the kernel compare ambiguous prefixes,
   including those whose UTF-8 encodings differ in length:
   components that differ only by ASCII case (or non-ASCII) at
   the same depth require an identity comparison of the common
   -depth prefixes. *)
let restriction_case_needs_kernel_check grant restriction =
  let starts path prefix =
    Codex_sandbox_policy.path_starts_with path prefix
  in
  if starts grant restriction || starts restriction grant then false
  else
    let components path =
      List.filter (fun c -> c <> "") (String.split_on_char '/' path)
    in
    let rec go a b =
      match (a, b) with
      | [], _ | _, [] -> true
      | x :: xs, y :: ys ->
          let ascii s =
            String.for_all (fun c -> Char.code c < 128) s
          in
          if ascii x && ascii y
             && String.lowercase_ascii x <> String.lowercase_ascii y
          then false
          else go xs ys
    in
    go (components grant) (components restriction)

let check_restriction_case grant restriction =
  if not (restriction_case_needs_kernel_check grant restriction) then
    Ok ()
  else
    (* Compare the common-depth prefixes by identity through
       O_PATH pins; equal identity under different spellings is
       the case-folding collision upstream refuses. *)
    let components path =
      List.filter (fun c -> c <> "") (String.split_on_char '/' path)
    in
    let depth =
      min
        (List.length (components grant))
        (List.length (components restriction))
    in
    let prefix path =
      "/"
      ^ String.concat "/"
          (List.filteri (fun i _ -> i < depth) (components path))
    in
    let identity path =
      try
        let fd =
          openat_flags (-100) path (o_path lor o_cloexec) 0
        in
        let st = Unix.fstat (Obj.magic fd : Unix.file_descr) in
        Unix.close (Obj.magic fd : Unix.file_descr);
        Some (st.Unix.st_dev, st.Unix.st_ino)
      with Unix.Unix_error _ -> None
    in
    match (identity (prefix grant), identity (prefix restriction)) with
    | Some a, Some b when a = b ->
        Error
          (Printf.sprintf
             "sandbox restriction %S aliases grant %S on a \
              case-insensitive filesystem"
             restriction grant)
    | _ -> Ok ()

(* MountSources: fd-pinned grant sources with a reuse ceiling.
   Pinning opens O_PATH|O_NOFOLLOW; every later bind through the
   pin re-verifies the name (verify_pin above). *)
type mount_sources = {
  mutable fd_ceiling : int option;
  grants : (string, int) Hashtbl.t;
}

let mount_sources_new ~fd_ceiling =
  { fd_ceiling; grants = Hashtbl.create 32 }

let mount_sources_pin sources path =
  match Hashtbl.find_opt sources.grants path with
  | Some fd -> Ok fd
  | None -> (
      match sources.fd_ceiling with
      | Some ceiling when Hashtbl.length sources.grants >= ceiling ->
          Error "sandbox mount source descriptor limit reached"
      | _ -> (
          try
            let fd =
              openat_flags (-100) path
                (o_path lor o_nofollow lor o_cloexec) 0
            in
            Hashtbl.add sources.grants path fd;
            Ok fd
          with Unix.Unix_error (e, _, _) ->
            Error (Unix.error_message e)))

(* ---- windows_dangerous_commands.rs ---- *)

let lowercase = String.lowercase_ascii

let contains_substring text needle =
  let lt = String.length text and ln = String.length needle in
  let rec go i =
    if i + ln > lt then false
    else if String.sub text i ln = needle then true
    else go (i + 1)
  in
  ln = 0 || go 0

let executable_basename exe =
  let cut =
    max
      (match String.rindex_opt exe '/' with Some i -> i | None -> -1)
      (match String.rindex_opt exe '\\' with Some i -> i | None -> -1)
  in
  let name =
    if cut >= 0 then
      String.sub exe (cut + 1) (String.length exe - cut - 1)
    else exe
  in
  let name =
    if String.length name >= 2 && name.[1] = ':'
       && ((name.[0] >= 'a' && name.[0] <= 'z')
           || (name.[0] >= 'A' && name.[0] <= 'Z'))
    then String.sub name 2 (String.length name - 2)
    else name
  in
  if name = "" then None else Some (lowercase name)

let is_powershell_executable exe =
  match executable_basename exe with
  | Some ("powershell" | "powershell.exe" | "pwsh" | "pwsh.exe") -> true
  | _ -> false

let is_browser_executable name =
  List.mem name
    [ "chrome"; "chrome.exe"; "msedge"; "msedge.exe"; "firefox";
      "firefox.exe"; "iexplore"; "iexplore.exe" ]

(* looks_like_url: upstream regex capture
   ^[ "'\(\s]*([^\s"'\);]+)[\s;\)]*$ over the substring
   starting at the first http(s):// prefix (or the whole token),
   then Url::parse with scheme http/https.  The capture only
   succeeds when the token is punctuation around one
   whitespace-free core; otherwise the whole urlish string is
   parsed, so embedded spaces reach the URL parser (space in
   the authority fails, space in the path is encoded).  The
   parser below mirrors the WHATWG special-scheme rules that
   decide acceptance: tab/LF/CR are stripped everywhere,
   leading C0/space trimmed, backslash is a slash, the scheme
   colon need not be followed by slashes (http:example.com,
   http:///example.com both parse), userinfo ends at the last
   @, the port must be empty or <= 65535, bracketed hosts must
   be valid IPv6, and a host ending in a number must be a
   valid IPv4 address. *)
let url_candidate token =
  let lower = lowercase token in
  let find needle =
    let ln = String.length needle in
    let rec go i =
      if i + ln > String.length lower then None
      else if String.sub lower i ln = needle then Some i
      else go (i + 1)
    in
    go 0
  in
  let urlish =
    match (find "https://", find "http://") with
    | Some i, _ -> String.sub token i (String.length token - i)
    | None, Some i -> String.sub token i (String.length token - i)
    | None, None -> token
  in
  let n = String.length urlish in
  let is_space c =
    List.mem c [ ' '; '\t'; '\n'; '\r'; '\x0b'; '\x0c' ]
  in
  let lead = ref 0 in
  while
    !lead < n
    && (urlish.[!lead] = ' ' || urlish.[!lead] = '\''
       || urlish.[!lead] = '(' || is_space urlish.[!lead])
  do
    incr lead
  done;
  let core_end = ref !lead in
  while
    !core_end < n
    && (not (is_space urlish.[!core_end]))
    && (not (List.mem urlish.[!core_end] [ '"'; '\''; ')'; ';' ]))
  do
    incr core_end
  done;
  let trail = ref !core_end in
  while
    !trail < n
    && (is_space urlish.[!trail] || urlish.[!trail] = ';'
       || urlish.[!trail] = ')')
  do
    incr trail
  done;
  if !core_end > !lead && !trail = n then
    String.sub urlish !lead (!core_end - !lead)
  else urlish

let parse_http_url candidate =
  (* Strip ASCII tab/LF/CR everywhere, trim leading/trailing
     C0 control or space (WHATWG input preprocessing). *)
  let stripped =
    String.concat ""
      (List.filter_map
         (fun c ->
           if List.mem c [ '\t'; '\n'; '\r' ] then None
           else Some (String.make 1 c))
         (List.of_seq (String.to_seq candidate)))
  in
  let n0 = String.length stripped in
  let lo = ref 0 and hi = ref n0 in
  while !lo < !hi && stripped.[!lo] <= ' ' do incr lo done;
  while !hi > !lo && stripped.[!hi - 1] <= ' ' do decr hi done;
  let s = String.sub stripped !lo (!hi - !lo) in
  let n = String.length s in
  let lower = lowercase s in
  let scheme_len =
    if n >= 6 && String.sub lower 0 6 = "https:" then Some 6
    else if n >= 5 && String.sub lower 0 5 = "http:" then Some 5
    else None
  in
  match scheme_len with
  | None -> false
  | Some scheme_len ->
      let rest = String.sub s scheme_len (n - scheme_len) in
      (* Special scheme: slashes and backslashes before the
         authority are all separators and are skipped in any
         number (http:example.com, http:\\example.com,
         http:///example.com). *)
      let i = ref 0 in
      while
        !i < String.length rest
        && (rest.[!i] = '/' || rest.[!i] = '\\')
      do
        incr i
      done;
      let authority_and_path =
        String.sub rest !i (String.length rest - !i)
      in
      let authority_end =
        let rec go j =
          if j >= String.length authority_and_path then j
          else if
            List.mem authority_and_path.[j] [ '/'; '\\'; '?'; '#' ]
          then j
          else go (j + 1)
        in
        go 0
      in
      let authority =
        String.sub authority_and_path 0 authority_end
      in
      if authority = "" then false
      else
        (* Userinfo ends at the last @; forbidden host code
           points in what remains fail the parse. *)
        let host_port =
          match String.rindex_opt authority '@' with
          | Some at ->
              String.sub authority (at + 1)
                (String.length authority - at - 1)
          | None -> authority
        in
        let valid_port port =
          port = ""
          || (String.for_all
                (fun c -> c >= '0' && c <= '9')
                port
              && (match int_of_string_opt port with
                  | Some value -> value <= 65535
                  | None -> false))
        in
        let valid_ipv6 host =
          (* Bracketed host: hex groups, at most one ::, an
             optional trailing IPv4 part. *)
          let inner =
            String.sub host 1 (String.length host - 2)
          in
          inner <> ""
          && String.for_all
               (fun c ->
                 (c >= '0' && c <= '9')
                 || (c >= 'a' && c <= 'f')
                 || (c >= 'A' && c <= 'F')
                 || List.mem c [ ':'; '.' ])
               inner
          && contains_substring inner ":"
          && (let rec count_double j acc =
                if j + 1 >= String.length inner then acc
                else if inner.[j] = ':' && inner.[j + 1] = ':' then
                  count_double (j + 2) (acc + 1)
                else count_double (j + 1) acc
              in
              count_double 0 0 <= 1)
          && List.for_all
               (fun group ->
                 String.length group <= 4
                 && (group = ""
                     || String.for_all
                          (fun c ->
                            (c >= '0' && c <= '9')
                            || (c >= 'a' && c <= 'f')
                            || (c >= 'A' && c <= 'F'))
                          group
                     || contains_substring group "."))
               (String.split_on_char ':' inner)
        in
        let valid_host host =
          if host = "" then false
          else if host.[0] = '[' then
            String.length host >= 3
            && host.[String.length host - 1] = ']'
            && valid_ipv6 host
          else if
            String.exists
              (fun c ->
                c <= ' ' || List.mem c [ '#'; '/'; ':'; '<'; '>'; '?';
                                         '@'; '['; '\\'; ']'; '^';
                                         '|'; '%' ])
              host
          then false
          else
            (* A host whose last label is numeric (decimal or
               0x hex) must parse as IPv4: 1-4 parts, each in
               range for its position. *)
            let labels = String.split_on_char '.' host in
            let labels =
              match List.rev labels with
              | "" :: rest -> List.rev rest
              | _ -> labels
            in
            if labels = [] || List.exists (fun l -> l = "") labels
            then false
            else
              let numeric_label label =
                label <> ""
                && (String.for_all
                      (fun c -> c >= '0' && c <= '9')
                      label
                    || (String.length label > 2
                        && label.[0] = '0'
                        && (label.[1] = 'x' || label.[1] = 'X')
                        && String.for_all
                             (fun c ->
                               (c >= '0' && c <= '9')
                               || (c >= 'a' && c <= 'f')
                               || (c >= 'A' && c <= 'F'))
                             (String.sub label 2
                                (String.length label - 2))))
              in
              let last = List.hd (List.rev labels) in
              if not (numeric_label last) then true
              else if List.length labels > 4 then false
              else
                let value label =
                  if
                    String.length label > 2 && label.[0] = '0'
                    && (label.[1] = 'x' || label.[1] = 'X')
                  then
                    int_of_string_opt
                      ("0x"
                      ^ String.sub label 2 (String.length label - 2))
                  else int_of_string_opt label
                in
                let count = List.length labels in
                List.for_all
                  (fun (index, label) ->
                    numeric_label label
                    &&
                    match value label with
                    | None -> false
                    | Some v ->
                        if index = count - 1 then
                          v < 256 lsl (8 * (4 - count))
                        else v <= 255)
                  (List.mapi (fun i l -> (i, l)) labels)
        in
        if host_port <> "" && host_port.[0] = '[' then
          match String.index_opt host_port ']' with
          | None -> false
          | Some close ->
              let host = String.sub host_port 0 (close + 1) in
              let after =
                String.sub host_port (close + 1)
                  (String.length host_port - close - 1)
              in
              valid_host host
              && (after = ""
                  || (String.length after >= 1 && after.[0] = ':'
                      && valid_port
                           (String.sub after 1
                              (String.length after - 1))))
        else
          (match String.rindex_opt host_port ':' with
           | Some colon ->
               let host = String.sub host_port 0 colon in
               let port =
                 String.sub host_port (colon + 1)
                   (String.length host_port - colon - 1)
               in
               (* A second colon would be inside the host and
                  fails valid_host. *)
               valid_host host && valid_port port
           | None -> valid_host host_port)

let looks_like_url token = parse_http_url (url_candidate token)

let args_have_url args = List.exists looks_like_url args

let trim_quotes token =
  let trim_char c text =
    let start = ref 0 and stop = ref (String.length text) in
    while !start < !stop && text.[!start] = c do
      incr start
    done;
    while !stop > !start && text.[!stop - 1] = c do
      decr stop
    done;
    String.sub text !start (!stop - !start)
  in
  trim_char '"' (trim_char '\'' token)

let has_force_delete_cmdlet tokens =
  let delete_cmdlets =
    [ "remove-item"; "ri"; "rm"; "del"; "erase"; "rd"; "rmdir" ]
  in
  let segments = ref [ [] ] in
  List.iter
    (fun token ->
      let current = Buffer.create 16 in
      let flush () =
        let text = String.trim (Buffer.contents current) in
        Buffer.clear current;
        if text <> "" then
          match !segments with
          | segment :: rest -> segments := (segment @ [ text ]) :: rest
          | [] -> segments := [ [ text ] ]
      in
      String.iter
        (fun c ->
          if List.mem c [ ';'; '|'; '&'; '\n'; '\r'; '\t' ] then begin
            flush ();
            match !segments with
            | segment :: _ when segment <> [] ->
                segments := [] :: !segments
            | _ -> ()
          end
          else Buffer.add_char current c)
        token;
      flush ())
    tokens;
  List.exists
    (fun segment ->
      let atoms =
        List.concat_map
          (fun token ->
            let parts = ref [ "" ] in
            String.iter
              (fun c ->
                if List.mem c [ '{'; '}'; '('; ')'; '['; ']'; ','; ';' ]
                then parts := "" :: !parts
                else
                  match !parts with
                  | head :: rest ->
                      parts := (head ^ String.make 1 c) :: rest
                  | [] -> parts := [ String.make 1 c ])
              token;
            List.filter
              (fun atom -> String.trim atom <> "")
              (List.map String.trim (List.rev !parts)))
          segment
      in
      let has_delete =
        List.exists
          (fun atom -> List.mem (lowercase atom) delete_cmdlets)
          atoms
      in
      let has_force =
        List.exists
          (fun atom ->
            let atom = lowercase atom in
            atom = "-force"
            || (String.length atom >= 7
                && String.sub atom 0 7 = "-force:"))
          atoms
      in
      has_delete && has_force)
    !segments

type powershell_command_kind = Opaque | Independent_literal

let classify_powershell_words words kind =
  let tokens_lc =
    List.map (fun t -> lowercase (trim_quotes t)) words
  in
  let has_url = args_have_url words in
  if has_url
     && List.exists
          (fun (index, token) ->
            ((index = 0 || kind = Opaque)
             && List.mem token
                  [ "start-process"; "start"; "saps"; "invoke-item";
                    "ii" ])
            || contains_substring token "start-process"
            || contains_substring token "invoke-item")
          (List.mapi (fun i t -> (i, t)) tokens_lc)
  then true
  else if has_url
          && List.exists
               (fun token ->
                 contains_substring token "shellexecute"
                 || contains_substring token "shell.application")
               tokens_lc
  then true
  else
    match tokens_lc with
    | first :: _ ->
        if first = "rundll32"
           && List.exists
                (fun t ->
                  contains_substring t "url.dll,fileprotocolhandler")
                tokens_lc
           && has_url
        then true
        else if first = "mshta" && has_url then true
        else if is_browser_executable first && has_url then true
        else if List.mem first [ "explorer"; "explorer.exe" ] && has_url
        then true
        else has_force_delete_cmdlet tokens_lc
    | [] -> has_force_delete_cmdlet tokens_lc

let is_dangerous_powershell_words words =
  classify_powershell_words words Opaque

let is_dangerous_powershell_literal_words words =
  (* Shell and terminal wrappers can interpret later words as
     commands, including start. *)
  let kind =
    match words with
    | first :: _
      when is_powershell_executable first
           || (match executable_basename first with
               | Some ("cmd" | "cmd.exe" | "wt" | "wt.exe") -> true
               | _ -> false) ->
        Opaque
    | _ -> Independent_literal
  in
  classify_powershell_words words kind

(* Whether strictly lowered commands can be classified
   independently of the rest of the script. Deliberately keep
   even quoted pipes and || chains on the existing path. *)
let powershell_commands_are_independent script commands =
  (not (String.contains script '|'))
  && List.for_all
       (fun words ->
         let first_ok =
           match words with
           | first :: _ -> (
               match executable_basename first with
               | Some
                   ( "set-alias" | "sal" | "new-alias" | "nal"
                   | "set-item" | "si" | "new-item" | "ni" ) ->
                   false
               | _ -> true)
           | [] -> true
         in
         first_ok
         && not
              (List.exists
                 (fun word ->
                   let word = lowercase word in
                   List.exists
                     (contains_substring word)
                     [ "start-process"; "invoke-item"; "shellexecute";
                       "shell.application" ])
                 (match words with _ :: rest -> rest | [] -> [])))
       commands

type parsed_powershell = { tokens : string list; script : string option }

let parse_powershell_invocation args =
  if args = [] then None
  else
    let rec go = function
      | [] -> None
      | arg :: rest -> (
          let lower = lowercase arg in
          match lower with
          | "-command" | "/command" | "-c" -> (
              match rest with
              | [ script ] -> (
                  match Codex_execpolicy.shlex_split script with
                  | Some tokens ->
                      Some { tokens; script = Some script }
                  | None -> None)
              | _ -> None)
          | _ when String.length lower >= 9
                   && (String.sub lower 0 9 = "-command:"
                       || String.sub lower 0 9 = "/command:") ->
              if rest <> [] then None
              else
                let colon = String.index arg ':' in
                let script =
                  String.sub arg (colon + 1)
                    (String.length arg - colon - 1)
                in
                (match Codex_execpolicy.shlex_split script with
                 | Some tokens -> Some { tokens; script = Some script }
                 | None -> None)
          | "-nologo" | "-noprofile" | "-noninteractive" | "-mta"
          | "-sta" ->
              go rest
          | _ when String.length lower > 0 && lower.[0] = '-' -> go rest
          | _ -> Some { tokens = arg :: rest; script = None })
    in
    go args

let is_dangerous_powershell command =
  match command with
  | exe :: rest when is_powershell_executable exe -> (
      match parse_powershell_invocation rest with
      | None -> false
      | Some parsed -> (
          (* Structured lowering first: independently lowered
             literal commands are classified per command, so a
             dangerous word in a non-head position (echo start
             <url>) is not flagged; anything else keeps the
             opaque word classification. *)
          match parsed.script with
          | Some script -> (
              match
                Codex_shell_lowering.try_parse_powershell_commands
                  script
              with
              | Some commands
                when powershell_commands_are_independent script
                       commands ->
                  List.exists is_dangerous_powershell_literal_words
                    commands
              | _ -> is_dangerous_powershell_words parsed.tokens)
          | None -> is_dangerous_powershell_words parsed.tokens))
  | _ -> false

let split_embedded_cmd_operators token =
  let parts = ref [] in
  let start = ref 0 in
  let i = ref 0 in
  while !i < String.length token do
    let c = token.[!i] in
    if c = '&' || c = '|' then begin
      if !i > !start then
        parts :=
          String.sub token !start (!i - !start) :: !parts;
      let op_len =
        if !i + 1 < String.length token && token.[!i + 1] = c then 2
        else 1
      in
      parts := String.sub token !i op_len :: !parts;
      i := !i + op_len;
      start := !i
    end
    else incr i
  done;
  if !start < String.length token then
    parts :=
      String.sub token !start (String.length token - !start) :: !parts;
  List.filter
    (fun part -> String.trim part <> "")
    (List.rev !parts)

let is_dangerous_cmd command =
  match command with
  | exe :: rest -> (
      match executable_basename exe with
      | Some ("cmd" | "cmd.exe") ->
          let rec skip_flags = function
            | [] -> None
            | arg :: rest -> (
                match lowercase arg with
                | "/c" | "/r" | "-c" -> Some rest
                | flag when String.length flag > 0 && flag.[0] = '/' ->
                    skip_flags rest
                | _ -> None)
          in
          (match skip_flags rest with
           | None | Some [] -> false
           | Some remaining ->
               let cmd_tokens =
                 match remaining with
                 | [ only ] -> (
                     match Codex_execpolicy.shlex_split only with
                     | Some tokens -> tokens
                     | None -> [ only ])
                 | _ -> remaining
               in
               let tokens =
                 List.concat_map split_embedded_cmd_operators cmd_tokens
               in
               let segments = ref [ [] ] in
               List.iter
                 (fun token ->
                   if List.mem token [ "&"; "&&"; "|"; "||" ] then
                     segments := [] :: !segments
                   else
                     match !segments with
                     | segment :: rest ->
                         segments := (segment @ [ token ]) :: rest
                     | [] -> segments := [ [ token ] ])
                 tokens;
               List.exists
                 (fun segment ->
                   match segment with
                   | [] -> false
                   | cmd :: _ ->
                       let cmd = lowercase cmd in
                       let has_flag flag =
                         List.exists
                           (fun arg -> lowercase arg = flag)
                           segment
                       in
                       (cmd = "start" && args_have_url segment)
                       || ((cmd = "del" || cmd = "erase")
                           && has_flag "/f")
                       || ((cmd = "rd" || cmd = "rmdir")
                           && has_flag "/s" && has_flag "/q"))
                 !segments)
      | _ -> false)
  | [] -> false

let is_direct_gui_launch command =
  match command with
  | exe :: rest -> (
      match executable_basename exe with
      | Some base ->
          (List.mem base [ "explorer"; "explorer.exe" ]
           && args_have_url rest)
          || (List.mem base [ "mshta"; "mshta.exe" ]
              && args_have_url rest)
          || ((base = "rundll32" || base = "rundll32.exe")
              && List.exists
                   (fun t ->
                     contains_substring (lowercase t)
                       "url.dll,fileprotocolhandler")
                   rest
              && args_have_url rest)
          || (is_browser_executable base && args_have_url rest)
      | None -> false)
  | [] -> false

(* Prefer structured parsing for PowerShell/CMD so URL-bearing
   ShellExecute-style entry points are spotted before falling
   back to simple argv heuristics. *)
let is_dangerous_command_windows command =
  is_dangerous_powershell command || is_dangerous_cmd command
  || is_direct_gui_launch command

(* bash.rs heredoc bodies: the body lines of <<[-]DELIM are data,
   not commands; strip them (and the delimiter line) before the
   literal-command tokeniser walks the script. Quoted delimiters
   and <<- tab stripping follow bash. *)
let strip_heredoc_bodies script =
  let lines = String.split_on_char '\n' script in
  let heredoc_delimiter line =
    let rec find i =
      if i + 1 >= String.length line then None
      else if line.[i] = '<' && line.[i + 1] = '<'
              && not (i + 2 < String.length line && line.[i + 2] = '<')
      then
        let j = ref (i + 2) in
        let strip_tabs =
          if !j < String.length line && line.[!j] = '-' then begin
            incr j;
            true
          end
          else false
        in
        while
          !j < String.length line
          && List.mem line.[!j] [ ' '; '\t' ]
        do
          incr j
        done;
        if !j < String.length line
           && List.mem line.[!j] [ '\''; '"' ]
        then incr j;
        let start = !j in
        while
          !j < String.length line
          && ((line.[!j] >= 'a' && line.[!j] <= 'z')
              || (line.[!j] >= 'A' && line.[!j] <= 'Z')
              || (line.[!j] >= '0' && line.[!j] <= '9')
              || line.[!j] = '_')
        do
          incr j
        done;
        if !j = start then None
        else
          Some
            ( String.sub line start (!j - start),
              strip_tabs )
      else find (i + 1)
    in
    find 0
  in
  let rec go acc pending = function
    | [] -> List.rev acc
    | line :: rest -> (
        match pending with
        | Some (delimiter, strip_tabs) ->
            let candidate =
              if strip_tabs then
                let i = ref 0 in
                while
                  !i < String.length line && line.[!i] = '\t'
                do
                  incr i
                done;
                String.sub line !i (String.length line - !i)
              else line
            in
            if candidate = delimiter then go acc None rest
            else go acc pending rest
        | None ->
            go (line :: acc) (heredoc_delimiter line) rest)
  in
  String.concat "\n" (go [] None lines)

(* ---- core/src/exec_policy.rs ExecPolicyManager ---- *)

type exec_policy_manager = {
  mutable policy : Codex_execpolicy.policy;
  mutable requirements_policy : Codex_execpolicy.policy option;
  mutable policy_path : string option;
}

let exec_policy_manager_new policy =
  { policy; requirements_policy = None; policy_path = None }

let exec_policy_manager_from_snapshot policy requirements_policy =
  { policy; requirements_policy; policy_path = None }

let exec_policy_manager_current manager = manager.policy

let exec_policy_manager_snapshot manager =
  (manager.policy, manager.requirements_policy)

(* load_exec_policy: policy files from every config layer folder
   (rules/*.rules under each), parsed in order into one builder;
   a missing folder contributes nothing. *)
let collect_policy_files dir =
  let rules_dir = Filename.concat dir "rules" in
  match (try Some (Sys.readdir rules_dir) with Sys_error _ -> None) with
  | None -> []
  | Some names ->
      names |> Array.to_list
      |> List.filter (fun name -> Filename.check_suffix name ".rules")
      |> List.sort String.compare
      |> List.map (Filename.concat rules_dir)

let load_exec_policy config_folders =
  let builder = Codex_execpolicy.new_policy_builder () in
  let files = List.concat_map collect_policy_files config_folders in
  let rec go = function
    | [] -> Ok (Codex_execpolicy.builder_build builder)
    | path :: rest -> (
        match
          (try
             let ic = open_in_bin path in
             let contents =
               really_input_string ic (in_channel_length ic)
             in
             close_in ic;
             Ok contents
           with Sys_error msg -> Error msg)
        with
        | Error msg -> Error msg
        | Ok contents -> (
            match
              Codex_execpolicy.parse_into builder
                ~policy_identifier:path contents
            with
            | Ok () -> go rest
            | Error (Codex_execpolicy.Starlark msg) -> Error msg
            | Error (Codex_execpolicy.Rule e) ->
                Error (Codex_execpolicy.rule_error_to_string e)))
  in
  go files

let exec_policy_manager_load config_folders =
  match load_exec_policy config_folders with
  | Ok policy -> Ok (exec_policy_manager_new policy)
  | Error e -> Error e

(* append_amendment_and_update: persist the amendment line, then
   reload so current() reflects it; a persistence failure leaves
   the in-memory policy untouched. *)
let append_amendment_and_update manager ~policy_path ~amendment_line
    ~config_folders =
  match Codex_execpolicy.append_rule_line policy_path amendment_line with
  | Error e -> Error (Codex_execpolicy.amend_error_to_string e)
  | Ok () -> (
      match load_exec_policy config_folders with
      | Ok policy ->
          manager.policy <- policy;
          manager.policy_path <- Some policy_path;
          Ok ()
      | Error e -> Error e)

(* apply_network_rule_and_persist: same persist-then-reload
   ordering for network amendments. *)
let apply_network_rule_and_persist manager ~policy_path
    ~network_rule_line ~config_folders =
  append_amendment_and_update manager ~policy_path
    ~amendment_line:network_rule_line ~config_folders

type exec_approval_requirement =
  | Skip_approval (* policy allows, or heuristics allow *)
  | Needs_approval of { reason : string option }
  | Forbidden of { reason : string option }

(* create_exec_approval_requirement_for_parsed_commands decision
   core: evaluate every parsed command; the most restrictive
   decision wins (Forbidden > Prompt > Allow); unmatched
   commands fall to the heuristics fallback supplied by the
   caller (dangerous-command + unmatched rendering live in
   Codex_approval / Codex_dangerous_command). *)
let create_exec_approval_requirement manager commands
    ~heuristics_fallback =
  let evaluation =
    Codex_execpolicy.check_multiple_with_options manager.policy commands
      ~heuristics_fallback Codex_execpolicy.default_match_options
  in
  match evaluation.Codex_execpolicy.decision with
  | Codex_execpolicy.Allow -> Skip_approval
  | Codex_execpolicy.Prompt | Codex_execpolicy.Prompt_user ->
      Needs_approval { reason = None }
  | Codex_execpolicy.Forbidden -> Forbidden { reason = None }

(* ---- proxy_routing.rs host bridges ---- *)

(* Bidirectional copy with the 1s stall timeout: pump both
   directions until either side EOFs, then half-close the peer.
   Returns bytes copied each way. *)
let bridge_copy_bidirectional ~left ~right =
  Unix.set_nonblock left;
  Unix.set_nonblock right;
  let copied = ref (0, 0) in
  let open_left = ref true and open_right = ref true in
  let pump src dst =
    let buf = Bytes.create 16384 in
    match
      (try Ok (Unix.read src buf 0 (Bytes.length buf))
       with Unix.Unix_error (e, _, _) -> Error e)
    with
    | Ok 0 -> `Eof
    | Ok n ->
        let rec write_all offset =
          if offset < n then
            match
              (try Ok (Unix.write dst buf offset (n - offset))
               with Unix.Unix_error (e, _, _) -> Error e)
            with
            | Ok written -> write_all (offset + written)
            | Error (Unix.EAGAIN | Unix.EWOULDBLOCK) ->
                ignore (Unix.select [] [ dst ] [] 1.0);
                write_all offset
            | Error _ -> ()
        in
        write_all 0;
        `Bytes n
    | Error (Unix.EAGAIN | Unix.EWOULDBLOCK) -> `Idle
    | Error _ -> `Eof
  in
  while !open_left || !open_right do
    let read_fds =
      (if !open_left then [ left ] else [])
      @ if !open_right then [ right ] else []
    in
    (try ignore (Unix.select read_fds [] [] 1.0)
     with Unix.Unix_error (Unix.EINTR, _, _) -> ());
    if !open_left then
      (match pump left right with
       | `Bytes n ->
           let a, b = !copied in
           copied := (a + n, b)
       | `Eof ->
           open_left := false;
           (try Unix.shutdown right Unix.SHUTDOWN_SEND
            with Unix.Unix_error _ -> ())
       | `Idle -> ());
    if !open_right then
      (match pump right left with
       | `Bytes n ->
           let a, b = !copied in
           copied := (a, b + n)
       | `Eof ->
           open_right := false;
           (try Unix.shutdown left Unix.SHUTDOWN_SEND
            with Unix.Unix_error _ -> ())
       | `Idle -> ())
  done;
  !copied

(* Bridge thread spawn: a forked child runs the copy loop (the
   executor's thread is core-line wiring; the copy semantics and
   panic wording are upstream's). *)
let bridge_thread_panicked = "bridge thread panicked"

let spawn_host_bridge ~left ~right =
  match Unix.fork () with
  | 0 ->
      (try ignore (bridge_copy_bidirectional ~left ~right)
       with _ -> prerr_endline bridge_thread_panicked);
      exit 0
  | pid -> pid

(* ---- spawn.rs PTY/pipe spawn ---- *)

type spawned_process = {
  pid : int;
  stdin_fd : Unix.file_descr option;
  stdout_fd : Unix.file_descr option;
  pty_master : Unix.file_descr option;
}

(* pipe::spawn_process / spawn_process_no_stdin: stdin pipe when
   open, stdout+stderr merged into one pipe, cwd + env applied,
   inherited fds kept (CLOEXEC cleared by the caller binding). *)
let spawn_pipe ~program ~args ~cwd ~env ~stdin_open =
  let stdin_read, stdin_write =
    if stdin_open then
      let r, w = Unix.pipe () in
      (Some r, Some w)
    else (None, None)
  in
  let stdout_read, stdout_write = Unix.pipe () in
  match Unix.fork () with
  | 0 ->
      (try
         Unix.chdir cwd;
         (match stdin_read with
          | Some fd -> Unix.dup2 fd Unix.stdin
          | None ->
              let devnull =
                Unix.openfile "/dev/null" [ Unix.O_RDONLY ] 0
              in
              Unix.dup2 devnull Unix.stdin);
         Unix.dup2 stdout_write Unix.stdout;
         Unix.dup2 stdout_write Unix.stderr;
         Unix.execvpe program (Array.of_list (program :: args))
           (Array.of_list
              (List.map (fun (k, v) -> k ^ "=" ^ v) env))
       with _ -> exit 127)
  | pid ->
      (match stdin_read with
       | Some fd -> Unix.close fd
       | None -> ());
      Unix.close stdout_write;
      { pid;
        stdin_fd = stdin_write;
        stdout_fd = Some stdout_read;
        pty_master = None
      }

(* pty::spawn_process: new session, controlling terminal on the
   slave, stdio bound to it; the master is the terminal-query
   responder's channel. *)
let spawn_pty ~program ~args ~cwd ~env =
  let master, slave = openpty_stub () in
  let master = (Obj.magic master : Unix.file_descr) in
  let slave = (Obj.magic slave : Unix.file_descr) in
  match Unix.fork () with
  | 0 ->
      (try
         ignore (Unix.setsid ());
         Unix.chdir cwd;
         Unix.dup2 slave Unix.stdin;
         Unix.dup2 slave Unix.stdout;
         Unix.dup2 slave Unix.stderr;
         Unix.close master;
         if slave <> Unix.stdin && slave <> Unix.stdout
            && slave <> Unix.stderr
         then Unix.close slave;
         Unix.execvpe program (Array.of_list (program :: args))
           (Array.of_list
              (List.map (fun (k, v) -> k ^ "=" ^ v) env))
       with _ -> exit 127)
  | pid ->
      Unix.close slave;
      { pid; stdin_fd = None; stdout_fd = None; pty_master = Some master }

(* ---- permissions.rs ReadDenyMatcher symbolic roots ---- *)

(* Symbolic roots expand against the policy context: :root,
   :workspace_roots[/sub], :tmpdir, :slash_tmp, :minimal
   platform defaults, ~/ home-relative. Unknown symbolic roots
   fail closed (invalid pattern). *)
type policy_context = {
  cwd : string;
  workspace_roots : string list;
  tmpdir : string option;
  home : string option;
  platform_default_roots : string list;
}

let expand_symbolic_root context root =
  let split_subpath text =
    match String.index_opt text '/' with
    | Some i ->
        ( String.sub text 0 i,
          Some
            (String.sub text (i + 1) (String.length text - i - 1)) )
    | None -> (text, None)
  in
  let join_sub base = function
    | None -> [ base ]
    | Some sub -> [ Filename.concat base sub ]
  in
  if String.length root >= 2 && String.sub root 0 2 = "~/" then
    match context.home with
    | Some home ->
        Ok
          [ Filename.concat home
              (String.sub root 2 (String.length root - 2)) ]
    | None -> Error "home-relative path without a home directory"
  else if root = "~" then
    match context.home with
    | Some home -> Ok [ home ]
    | None -> Error "home-relative path without a home directory"
  else if String.length root > 0 && root.[0] = ':' then
    let name, subpath = split_subpath root in
    match name with
    | ":root" -> Ok (join_sub "/" subpath)
    | ":workspace_roots" | ":project_roots" ->
        Ok
          (List.concat_map
             (fun base -> join_sub base subpath)
             context.workspace_roots)
    | ":tmpdir" -> (
        match context.tmpdir with
        | Some tmpdir -> Ok (join_sub tmpdir subpath)
        | None -> Ok [])
    | ":slash_tmp" -> Ok (join_sub "/tmp" subpath)
    | ":minimal" -> Ok context.platform_default_roots
    | other -> Error (Printf.sprintf "unknown symbolic root %s" other)
  else if String.length root > 0 && root.[0] = '/' then Ok [ root ]
  else Ok [ Filename.concat context.cwd root ]

type prepared_read_deny_matcher = {
  denied_roots : string list;
  deny_globs : string list;
  invalid_pattern : bool;
}

(* prepare_deny_read_matcher: denied roots are the resolved Deny
   entries (the filesystem root itself excluded); deny globs are
   compiled with symbolic expansion; a malformed glob or unknown
   symbolic root fails closed (invalid_pattern denies reads). *)
let prepare_read_deny_matcher entries context =
  let denied_roots = ref [] in
  let deny_globs = ref [] in
  let invalid = ref false in
  List.iter
    (fun (entry : Codex_sandbox_integrity.file_system_sandbox_entry) ->
      if entry.Codex_sandbox_integrity.access
         = Codex_sandbox_integrity.Deny
      then
        match entry.Codex_sandbox_integrity.path with
        | Codex_sandbox_integrity.Path path
        | Codex_sandbox_integrity.Special path -> (
            match expand_symbolic_root context path with
            | Ok roots ->
                List.iter
                  (fun root ->
                    if root <> "/" then
                      denied_roots := root :: !denied_roots)
                  roots
            | Error _ -> invalid := true)
        | Codex_sandbox_integrity.Glob_pattern pattern -> (
            (* Expand a symbolic prefix before the first wildcard. *)
            let wildcard =
              let rec find i =
                if i >= String.length pattern then None
                else if List.mem pattern.[i] [ '*'; '?'; '[' ]
                then Some i
                else find (i + 1)
              in
              find 0
            in
            let prefix, suffix =
              match wildcard with
              | None -> (pattern, "")
              | Some i ->
                  let slash =
                    match
                      String.rindex_from_opt pattern (i - 1) '/'
                    with
                    | Some s -> s
                    | None -> -1
                  in
                  if slash < 0 then ("", pattern)
                  else
                    ( String.sub pattern 0 slash,
                      String.sub pattern slash
                        (String.length pattern - slash) )
            in
            if prefix = "" then
              deny_globs :=
                Filename.concat context.cwd pattern :: !deny_globs
            else
              match expand_symbolic_root context prefix with
              | Ok roots ->
                  List.iter
                    (fun root ->
                      deny_globs := (root ^ suffix) :: !deny_globs)
                    roots
              | Error _ -> invalid := true))
    entries;
  { denied_roots = List.rev !denied_roots;
    deny_globs = List.rev !deny_globs;
    invalid_pattern = !invalid
  }

let prepared_is_read_denied matcher path =
  matcher.invalid_pattern
  || List.exists
       (fun root -> Codex_sandbox_policy.path_starts_with path root)
       matcher.denied_roots
  || List.exists
       (fun pattern ->
         Codex_sandbox_integrity.glob_match pattern path)
       matcher.deny_globs

(* resolve_access precedence (PathAccessMatcher): the deepest
   covering entry wins; at equal depth upstream max() over
   (depth, access) with derived Ord Read < Write < Deny decides
   (deny beats write, write beats read); a deny glob match
   forces Deny; no covering entry is Deny.  Depth is lexical
   component count, never string length (round 65). *)
let access_rank = function
  | Codex_sandbox_integrity.Read -> 0
  | Codex_sandbox_integrity.Write -> 1
  | Codex_sandbox_integrity.Deny -> 2

let resolve_access entries context path =
  let matcher = prepare_read_deny_matcher entries context in
  if List.exists
       (fun pattern ->
         Codex_sandbox_integrity.glob_match pattern path)
       matcher.deny_globs
     || matcher.invalid_pattern
  then Codex_sandbox_integrity.Deny
  else
    let covering =
      List.filter_map
        (fun (entry : Codex_sandbox_integrity.file_system_sandbox_entry) ->
          match entry.Codex_sandbox_integrity.path with
          | Codex_sandbox_integrity.Glob_pattern _ -> None
          | Codex_sandbox_integrity.Path root
          | Codex_sandbox_integrity.Special root -> (
              match expand_symbolic_root context root with
              | Ok roots ->
                  let depths =
                    List.filter_map
                      (fun root ->
                        if Codex_sandbox_policy.path_starts_with path
                             root
                        then Some
                               (List.length
                                  (snd
                                     (Codex_sandbox_policy.path_components
                                        root)))
                        else None)
                      roots
                  in
                  (match depths with
                   | [] -> None
                   | _ ->
                       Some
                         ( List.fold_left max 0 depths,
                           entry.Codex_sandbox_integrity.access ))
              | Error _ -> None))
        entries
    in
    match covering with
    | [] -> Codex_sandbox_integrity.Deny
    | _ ->
        let deepest =
          List.fold_left (fun acc (depth, _) -> max acc depth) 0 covering
        in
        covering
        |> List.filter (fun (depth, _) -> depth = deepest)
        |> List.map snd
        |> List.fold_left
             (fun acc access ->
               if access_rank access > access_rank acc then access else acc)
             Codex_sandbox_integrity.Read

(* ---- credential_file.rs Projection::apply ---- *)

(* The private tmpfs tree rebuild over the planner's mount list:
   each credential path's directory chain is recreated as tmpfs
   (0o555, remount-ro after children land), sibling entries are
   rebound read-only, and the credential file itself is masked
   with its sealed replacement. Mounts not under a credential
   ancestor pass through in order; the splice lands where the
   first covered mount was. *)
let credential_projection_apply mounts ~credential_files =
  let ancestors path =
    let rec go acc p =
      let parent = Filename.dirname p in
      if parent = p then acc else go (parent :: acc) parent
    in
    go [] path
  in
  let credential_dirs =
    List.sort_uniq String.compare
      (List.concat_map
         (fun (path, _) -> ancestors path)
         credential_files)
  in
  let covered dest =
    List.exists
      (fun dir -> Codex_sandbox_policy.path_starts_with dest dir)
      credential_dirs
  in
  let tree_mounts =
    let dirs =
      List.sort
        (fun a b -> compare (String.length a) (String.length b))
        credential_dirs
    in
    List.concat_map
      (fun dir ->
        [ Codex_bwrap.at (Codex_bwrap.Tmpfs (Some 0o555)) dir ])
      dirs
    @ List.map
        (fun (path, replacement_fd) ->
          Codex_bwrap.at
            (* Op::Data(masked, 0o400) upstream: owner-read only,
               never world-readable inside the sandbox. *)
            (Codex_bwrap.Data
               ((Obj.magic replacement_fd : Unix.file_descr), 0o400))
            path)
        credential_files
    @ List.map
        (fun dir -> Codex_bwrap.at Codex_bwrap.Remount_read_only dir)
        (List.rev dirs)
  in
  let rec splice acc inserted = function
    | [] -> List.rev acc @ if inserted then [] else tree_mounts
    | (mount : Codex_bwrap.mount) :: rest ->
        if covered mount.Codex_bwrap.dest then
          if inserted then splice acc inserted rest
          else splice (List.rev_append tree_mounts acc) true rest
        else splice (mount :: acc) inserted rest
  in
  splice [] false mounts

(* ---- helper_mounts.rs HelperMounts::prepare ---- *)

(* Plan creation: snapshot the planner's mount list, digest it,
   and bind launcher + child verification to the same snapshot
   (configure_launch flag). Synthetic targets refuse reuse. *)
let helper_mounts_prepare ~mountinfo ~synthetic_mount_targets mounts
    command =
  match
    Codex_linux_helper_mounts.mount_snapshot_from_plan ~mountinfo
      ~synthetic_mount_targets mounts
  with
  | None -> Error "helper mounts cannot be reused with synthetic targets"
  | Some snapshot ->
      let command, checks_json =
        Codex_linux_helper_mounts.helper_configure_launch snapshot command
      in
      Ok (snapshot, command, checks_json)

(* ---- linux_credential_files.rs prepare sequence ---- *)

(* Synchronous validation order with the async proxy extraction
   as a callback: sandbox/arg0 gate, path validation, sealed
   replacement extraction, projection shape validation. *)
let credential_files_prepare ~sandbox_is_linux_seccomp ~arg0_present
    ~has_managed_network ~files ~extract_replacements =
  match
    Codex_linux_helper_mounts.credential_prepare_args
      ~sandbox_is_linux_seccomp ~arg0_present ~has_managed_network files
  with
  | Error e -> Error e
  | Ok _args -> (
      let paths = List.map (fun (path, _, _, _) -> path) files in
      match extract_replacements paths with
      | Error e -> Error e
      | Ok (sources, replacements) ->
          Codex_linux_helper_mounts
          .credential_projection_validate_shape ~paths ~sources
            ~replacements)

(* ---- bundled_bwrap.rs seal bounds ---- *)

(* seal with RLIMIT_FSIZE bound and MFD_EXEC: the copy is size
   -bounded by the rlimit while sealing (unsupported-after-auth
   kernels surface the setrlimit error), digest-verified, and
   sealed executable. Restores the previous limit. *)
let seal_bundled_bwrap_bounded ~contents ~expected ~path =
  match
    Codex_linux_helper_mounts.verify_bundled_digest ~expected:(Some expected)
      ~path contents
  with
  | Error e -> Error e
  | Ok () -> (
      try
        let previous =
          set_rlimit_fsize
            Codex_linux_helper_mounts.bundled_bwrap_max_bytes
        in
        let result =
          try Ok (sealed_memfd_exec "codex-bwrap" contents)
          with Unix.Unix_error (e, _, _) ->
            Error (Unix.error_message e)
        in
        (try ignore (set_rlimit_fsize previous)
         with Unix.Unix_error _ -> ());
        result
      with Unix.Unix_error (e, _, _) ->
        Error (Unix.error_message e))
