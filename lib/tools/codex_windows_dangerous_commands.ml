(* Windows dangerous-command predicates.
   Upstream: shell-command/src/command_safety/
   windows_dangerous_commands.rs (52baeae).
   Copy-style reuse (fix round 9): transcribed from the
   sandbox line's codex_mount_projection_policy.ml
   windows section so the tools partition no longer
   depends on sandbox-line predicates for entry 14;
   shlex splitting is this library's
   shlex_split.  The sandbox
   original is unchanged (overlap registered, the two
   copies must be kept in sync by differential scans). *)

(* shlex::split, copy-style from codex_shell_snapshot_body. *)
let shlex_split input =
  let n = String.length input in
  let words = ref [] in
  let cur = Buffer.create 16 in
  let has_word = ref false in
  let i = ref 0 in
  let ok = ref true in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let flush () =
    if !has_word then begin
      words := Buffer.contents cur :: !words;
      Buffer.clear cur;
      has_word := false
    end
  in
  while !ok && !i < n do
    let c = input.[!i] in
    if is_ws c then begin
      flush ();
      incr i
    end
    else if c = '\'' then begin
      has_word := true;
      incr i;
      let start = !i in
      while !i < n && input.[!i] <> '\'' do
        incr i
      done;
      if !i >= n then ok := false
      else begin
        Buffer.add_substring cur input start (!i - start);
        incr i
      end
    end
    else if c = '"' then begin
      has_word := true;
      incr i;
      let closed = ref false in
      while (not !closed) && !i < n do
        let ch = input.[!i] in
        if ch = '"' then begin
          closed := true;
          incr i
        end
        else if ch = '\\' && !i + 1 < n then begin
          Buffer.add_char cur input.[!i + 1];
          i := !i + 2
        end
        else begin
          Buffer.add_char cur ch;
          incr i
        end
      done;
      if not !closed then ok := false
    end
    else if c = '\\' then begin
      has_word := true;
      if !i + 1 >= n then ok := false
      else begin
        Buffer.add_char cur input.[!i + 1];
        i := !i + 2
      end
    end
    else begin
      has_word := true;
      Buffer.add_char cur c;
      incr i
    end
  done;
  if not !ok then None
  else begin
    flush ();
    Some (List.rev !words)
  end

(* try_quote: NUL -> Error; empty -> ''; only
   [A-Za-z0-9_@%+=:,./-] passes through bare; otherwise
   single-quoted with '\'' for each quote. *)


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

(* looks_like_url: strip PowerShell punctuation, take the
   substring from the first http(s):// prefix, require a
   parseable http/https URL with a host. *)
let looks_like_url token =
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
  let start =
    match (find "https://", find "http://") with
    | Some i, _ -> i
    | None, Some i -> i
    | None, None -> -1
  in
  if start < 0 then false
  else
    let rest =
      String.sub token start (String.length token - start)
    in
    let stop =
      let rec go i =
        if i >= String.length rest then i
        else if List.mem rest.[i] [ ' '; '\t'; '"'; '\''; ';'; ')'; '(' ]
        then i
        else go (i + 1)
      in
      go 0
    in
    let candidate = String.sub rest 0 stop in
    let scheme_len =
      if contains_substring (lowercase candidate) "https://" then 8
      else 7
    in
    String.length candidate > scheme_len
    && candidate.[scheme_len] <> '/'
    && candidate.[scheme_len] <> '.'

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
                  match shlex_split script with
                  | Some tokens ->
                      Some { tokens; script = Some script }
                  | None -> None)
              | _ -> None)
          | _ when String.length lower > 9
                   && (String.sub lower 0 9 = "-command:"
                       || String.sub lower 0 9 = "/command:") ->
              if rest <> [] then None
              else
                let colon = String.index arg ':' in
                let script =
                  String.sub arg (colon + 1)
                    (String.length arg - colon - 1)
                in
                (match shlex_split script with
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
      | Some parsed ->
          (* Structured lowering is powershell_tree_sitter's;
             without it the opaque word classification is the
             upstream fallback path. *)
          is_dangerous_powershell_words parsed.tokens)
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
                     match shlex_split only with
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

