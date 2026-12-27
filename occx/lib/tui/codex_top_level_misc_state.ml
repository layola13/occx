(* Top-level misc state decisions (tui support round 2 E,
   2026-12-27): clipboard copy/paste/html, config update,
   cwd prompt, dynamic tools, experimental features,
   daemon startup/recovery, device login, backend
   banners.  Semantic 1:1 of the upstream top-level
   files; form not copied.  Fail-open first: empty copy
   never touches a backend, unsafe link destinations
   never become hrefs, images never fetch, untrusted
   projects never load local config silently, self
   wait/archive and duplicate targets rejected,
   diagnostics never exposed in bounded errors,
   daemon fallback only for implicit endpoints,
   restart defaults to cancel. *)

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p)
       (String.length p) = p

let trim = String.trim

let lowercase = String.lowercase_ascii

let split_on c s =
  let rec go start i acc =
    if i = String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let lines_of s = if s = "" then [] else split_on '\n' s

let line_count s =
  match lines_of s with
  | [] -> 0
  | ls ->
      let ls =
        if ends_with s "\n" then
          List.filteri (fun i _ -> i < List.length ls - 1) ls
        else ls
      in
      List.length ls

let escape_html s =
  let b = Buffer.create (String.length s) in
  String.iter
    (fun c ->
      match c with
      | '&' -> Buffer.add_string b "&amp;"
      | '<' -> Buffer.add_string b "&lt;"
      | '>' -> Buffer.add_string b "&gt;"
      | c -> Buffer.add_char b c)
    s;
  Buffer.contents b

(* ---- clipboard copy: OSC 52 + backend routing ---- *)

let osc52_max_raw_bytes = 100_000

let unconfirmed_copy_message =
  "Try pasting. If the text isn\226\128\153t there, use /export to save the chat."

type osc52_target = Direct | Escaped_dcs | Chunked_dcs

let base64_encode s =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  in
  let n = String.length s in
  let b = Buffer.create ((n + 2) / 3 * 4) in
  let rec go i =
    if i < n then begin
      let a = Char.code s.[i] in
      let b1 = if i + 1 < n then Char.code s.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code s.[i + 2] else 0 in
      Buffer.add_char b alphabet.[a lsr 2];
      Buffer.add_char b alphabet.[((a land 3) lsl 4) lor (b1 lsr 4)];
      Buffer.add_char b
        (if i + 1 < n then
           alphabet.[((b1 land 15) lsl 2) lor (c lsr 6)]
         else '=');
      Buffer.add_char b
        (if i + 2 < n then alphabet.[c land 63] else '=');
      go (i + 3)
    end
  in
  go 0;
  Buffer.contents b

let osc52_sequence text target =
  let raw = String.length text in
  if raw > osc52_max_raw_bytes then
    Error
      (Printf.sprintf "OSC 52 payload too large (%d bytes; max %d)"
         raw osc52_max_raw_bytes)
  else
    let osc = "\027]52;c;" ^ base64_encode text ^ "\007" in
    Ok
      (match target with
       | Direct -> osc
       | Escaped_dcs -> "\027Ptmux;\027" ^ osc ^ "\027\\"
       | Chunked_dcs ->
           let b = Buffer.create (String.length osc + 16) in
           let rec go i =
             if i < String.length osc then begin
               let len = min 252 (String.length osc - i) in
               Buffer.add_string b "\027P";
               Buffer.add_string b (String.sub osc i len);
               Buffer.add_string b "\027\\";
               go (i + len)
             end
           in
           go 0;
           Buffer.contents b)

(* Writing emits the sequence verbatim; no re-encoding. *)
let write_osc52_verbatim sequence = sequence

type copy_mode =
  | Fallback_osc52
  | Osc52_mode
  | Client_buffer
  | Prefer_terminal of
      { client_buffer : bool; native_for_large : bool }

type copy_format =
  | Plain_text
  | Markdown
  | Markdown_selection of string

type copy_env = {
  mode : copy_mode;
  forwarded_x11 : bool;
  wsl_session : bool;
}

type backend_result = (unit, string) result

type copy_backends = {
  client_buffer : backend_result;
  osc52 : backend_result;
  native : (bool, string) result; (* lease retained *)
  windows : backend_result;
}

type copy_outcome =
  | Copied of bool (* lease *)
  | Unconfirmed of bool

type copy_attempt = {
  outcome : (copy_outcome, string) result;
  attempts : string list;
  html_offered : string option;
}

let render_markdown_html : (string -> string) ref = ref (fun _ -> "")

let html_offered_for format text =
  match format with
  | Plain_text -> None
  | Markdown -> Some (!render_markdown_html text)
  | Markdown_selection source -> Some (!render_markdown_html source)

(* Routing mirrors copy_to_clipboard_with: native (or
   Windows on WSL without forwarded X11) first, terminal
   forwarding independently for non-fallback modes,
   terminal-only success is Unconfirmed, never Copied. *)
let copy_route env format text backends =
  if text = "" then
    { outcome =
        Error "nothing to copy: the selected content is empty";
      attempts = []; html_offered = None }
  else
    let attempts = ref [] in
    let note name = attempts := !attempts @ [ name ] in
    let html = html_offered_for format text in
    let terminal () =
      match env.mode with
      | Client_buffer
      | Prefer_terminal { client_buffer = true; _ } ->
          note "tmux";
          let client =
            if String.length text > osc52_max_raw_bytes then
              Error
                (Printf.sprintf
                   "tmux clipboard payload too large (%d bytes; max %d)"
                   (String.length text) osc52_max_raw_bytes)
            else backends.client_buffer
          in
          (match client with
           | Ok () -> Ok ()
           | Error client_error ->
               note "osc52";
               (match backends.osc52 with
                | Ok () -> Ok ()
                | Error osc_error ->
                    Error
                      (Printf.sprintf
                         "tmux clipboard: %s; OSC 52 fallback: %s"
                         client_error osc_error)))
      | _ ->
          note "osc52";
          backends.osc52
    in
    let native () =
      note "native";
      match backends.native with
      | Ok lease -> Ok lease
      | Error e -> Error ("native clipboard: " ^ e)
    in
    match env.mode with
    | Prefer_terminal { native_for_large; _ } ->
        if native_for_large && String.length text > osc52_max_raw_bytes
        then
          { outcome =
              (match native () with
               | Ok lease -> Ok (Unconfirmed lease)
               | Error e -> Error e);
            attempts = !attempts; html_offered = html }
        else
          { outcome =
              (match terminal () with
               | Ok () -> Ok (Unconfirmed false)
               | Error e -> Error e);
            attempts = !attempts; html_offered = html }
    | _ ->
        let native_result =
          if env.wsl_session && not env.forwarded_x11 then begin
            note "windows";
            match backends.windows with
            | Ok () -> Ok false
            | Error windows_error -> (
                match native () with
                | Ok lease -> Ok lease
                | Error native_error ->
                    Error
                      (Printf.sprintf "Windows clipboard: %s; %s"
                         windows_error native_error))
          end
          else native ()
        in
        let terminal_result =
          if env.mode <> Fallback_osc52 then Some (terminal ())
          else None
        in
        let outcome =
          match native_result with
          | Ok lease -> Ok (Copied lease)
          | Error native_error ->
              let t =
                match terminal_result with
                | Some t -> t
                | None -> terminal ()
              in
              (match t with
               | Ok () -> Ok (Unconfirmed false)
               | Error terminal_error ->
                   Error
                     (Printf.sprintf "%s; terminal clipboard: %s"
                        native_error terminal_error))
        in
        { outcome; attempts = !attempts; html_offered = html }

let copy_status_message status label =
  match status with
  | `Confirmed -> "Copied " ^ label ^ " to clipboard"
  | `Unconfirmed -> unconfirmed_copy_message
  | `Pending -> "Copying " ^ label ^ "\226\128\166"
  | `Busy -> "Copy already in progress"

(* ---- clipboard HTML: inert images, safe destinations ---- *)

let web_destination dest =
  let lower = lowercase dest in
  if starts_with lower "https://" || starts_with lower "http://" then
    Some dest
  else None

let decode_entities s =
  let repl = [ ("&#x61;", "a"); ("&quot;", "\""); ("&lt;", "<");
               ("&gt;", ">"); ("&amp;", "&") ] in
  List.fold_left
    (fun acc (from, into) ->
      let rec go i b =
        if i >= String.length acc then Buffer.contents b
        else if
          i + String.length from <= String.length acc
          && String.sub acc i (String.length from) = from
        then begin
          Buffer.add_string b into;
          go (i + String.length from) b
        end
        else begin
          Buffer.add_char b acc.[i];
          go (i + 1) b
        end
      in
      go 0 (Buffer.create (String.length acc)))
    s repl

(* Inline: links/images/bold/italic/strike/code, raw HTML
   escaped.  Unsafe or local destinations stay visible as
   text, never as href; images render alt text only. *)
let rec render_inline s =
  let n = String.length s in
  let b = Buffer.create n in
  let find_sub sub start =
    let rec go i =
      if i + String.length sub > n then None
      else if String.sub s i (String.length sub) = sub then Some i
      else go (i + 1)
    in
    go start
  in
  let rec go i =
    if i < n then
      if starts_with (String.sub s i (n - i)) "![" then
        match find_sub "](" (i + 2) with
        | Some close -> (
            match
              (let rec scan j depth =
                 if j >= n then None
                 else if s.[j] = '(' then scan (j + 1) (depth + 1)
                 else if s.[j] = ')' then
                   if depth = 1 then Some j
                   else scan (j + 1) (depth - 1)
                 else scan (j + 1) depth
               in
               scan (close + 2) 1)
            with
            | Some paren ->
                Buffer.add_string b
                  (render_inline (String.sub s (i + 2) (close - i - 2)));
                go (paren + 1)
            | None ->
                Buffer.add_string b (escape_html (String.sub s i 1));
                go (i + 1))
        | None ->
            Buffer.add_string b (escape_html (String.sub s i 1));
            go (i + 1)
      else if s.[i] = '[' then
        (* find ]( with balanced brackets in the label, so
           [![alt](img)](url) parses as one link *)
        let close =
          let rec scan j depth =
            if j >= n then None
            else if s.[j] = '[' then scan (j + 1) (depth + 1)
            else if s.[j] = ']' then
              if depth = 1 then
                if j + 1 < n && s.[j + 1] = '(' then Some j
                else None
              else scan (j + 1) (depth - 1)
            else scan (j + 1) depth
          in
          scan (i + 1) 1
        in
        (match close with
         | Some close -> (
             let dest_start = close + 2 in
             (* destination ends at the balanced closing paren *)
             let paren =
               if dest_start < n && s.[dest_start] = '<' then
                 match find_sub ">)" dest_start with
                 | Some p -> Some (p + 1)
                 | None -> None
               else
                 let rec scan j depth =
                   if j >= n then None
                   else if s.[j] = '(' then scan (j + 1) (depth + 1)
                   else if s.[j] = ')' then
                     if depth = 1 then Some j
                     else scan (j + 1) (depth - 1)
                   else scan (j + 1) depth
                 in
                 scan dest_start 1
             in
             match paren with
             | Some paren ->
                 let raw_dest =
                   String.sub s dest_start (paren - dest_start)
                 in
                 let raw_dest =
                   if starts_with raw_dest "<" && ends_with raw_dest ">"
                   then String.sub raw_dest 1 (String.length raw_dest - 2)
                   else raw_dest
                 in
                 let dest = decode_entities raw_dest in
                 let label =
                   render_inline (String.sub s (i + 1) (close - i - 1))
                 in
                 (match web_destination dest with
                  | Some href ->
                      Buffer.add_string b
                        (Printf.sprintf "<a href=\"%s\">%s</a>"
                           (escape_html (String.concat "&quot;" (split_on '"' href))) label)
                  | None ->
                      Buffer.add_string b label;
                      Buffer.add_string b
                        (" (" ^ escape_html dest ^ ")"));
                 go (paren + 1)
             | None ->
                 Buffer.add_char b '[';
                 go (i + 1))
         | None ->
             Buffer.add_char b '[';
             go (i + 1))
      else if starts_with (String.sub s i (n - i)) "**" then
        match find_sub "**" (i + 2) with
        | Some close ->
            Buffer.add_string b "<strong>";
            Buffer.add_string b
              (render_inline (String.sub s (i + 2) (close - i - 2)));
            Buffer.add_string b "</strong>";
            go (close + 2)
        | None ->
            Buffer.add_char b '*';
            go (i + 1)
      else if starts_with (String.sub s i (n - i)) "~~" then
        match find_sub "~~" (i + 2) with
        | Some close ->
            Buffer.add_string b "<del>";
            Buffer.add_string b
              (render_inline (String.sub s (i + 2) (close - i - 2)));
            Buffer.add_string b "</del>";
            go (close + 2)
        | None ->
            Buffer.add_char b '~';
            go (i + 1)
      else if s.[i] = '*' then
        match find_sub "*" (i + 1) with
        | Some close ->
            Buffer.add_string b "<em>";
            Buffer.add_string b
              (render_inline (String.sub s (i + 1) (close - i - 1)));
            Buffer.add_string b "</em>";
            go (close + 1)
        | None ->
            Buffer.add_char b '*';
            go (i + 1)
      else if s.[i] = '`' then
        match find_sub "`" (i + 1) with
        | Some close ->
            Buffer.add_string b "<code>";
            Buffer.add_string b
              (escape_html (String.sub s (i + 1) (close - i - 1)));
            Buffer.add_string b "</code>";
            go (close + 1)
        | None ->
            Buffer.add_char b '`';
            go (i + 1)
      else if s.[i] = '\\' && i + 1 < n then begin
        Buffer.add_string b (escape_html (String.sub s (i + 1) 1));
        go (i + 2)
      end
      else begin
        Buffer.add_string b (escape_html (String.sub s i 1));
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents b

let unwrap_markdown_fences s =
  let ls = lines_of s in
  match ls with
  | first :: rest
    when starts_with (trim first) "```markdown"
         || trim first = "```md" ->
      let rec drop_last = function
        | [] -> []
        | [ last ] when trim last = "```" -> []
        | x :: xs -> x :: drop_last xs
      in
      String.concat "\n" (drop_last rest) ^ "\n"
  | _ -> s

let render_markdown s =
  let s = unwrap_markdown_fences s in
  let blocks = ref [] in
  let cur = ref [] in
  let flush () =
    if !cur <> [] then begin
      blocks := List.rev !cur :: !blocks;
      cur := []
    end
  in
  List.iter
    (fun line ->
      if trim line = "" then flush () else cur := line :: !cur)
    (lines_of s);
  flush ();
  let render_block lines =
    match lines with
    | [ line ] when starts_with line "# " ->
        "<h1>" ^ render_inline (String.sub line 2 (String.length line - 2))
        ^ "</h1>\n"
    | _ when List.for_all (fun l -> starts_with (trim l) "- ") lines ->
        "<ul>\n"
        ^ String.concat ""
            (List.map
               (fun l ->
                 let t = trim l in
                 "<li>"
                 ^ render_inline (String.sub t 2 (String.length t - 2))
                 ^ "</li>\n")
               lines)
        ^ "</ul>\n"
    | _ when List.for_all (fun l -> starts_with (trim l) "> ") lines ->
        "<blockquote>\n<p>"
        ^ render_inline
            (String.concat " "
               (List.map
                  (fun l ->
                    let t = trim l in
                    String.sub t 2 (String.length t - 2))
                  lines))
        ^ "</p>\n</blockquote>\n"
    | first :: _ when starts_with (trim first) "```" ->
        let body =
          lines
          |> List.filteri (fun i _ -> i > 0)
          |> List.filter (fun l -> trim l <> "```")
          |> String.concat "\n"
        in
        "<pre><code>" ^ escape_html body ^ "\n</code></pre>\n"
    | _ when List.length lines >= 2 && starts_with (trim (List.hd lines)) "|" ->
        let rows =
          List.filter
            (fun l -> not (contains l "---"))
            lines
        in
        let cells l =
          split_on '|' l |> List.map trim
          |> List.filter (fun c -> c <> "")
        in
        "<table><thead><tr>"
        ^ String.concat ""
            (List.map (fun c -> "<th>" ^ render_inline c ^ "</th>")
               (cells (List.hd rows)))
        ^ "</tr></thead><tbody>"
        ^ String.concat ""
            (List.map
               (fun r ->
                 "<tr>"
                 ^ String.concat ""
                     (List.map
                        (fun c -> "<td>" ^ render_inline c ^ "</td>")
                        (cells r))
                 ^ "</tr>")
               (List.tl rows))
        ^ "</tbody></table>\n"
    | _ ->
        (* raw HTML block stays escaped text, no <p> wrap
           when the block is only raw HTML (upstream) *)
        let joined = String.concat "\n" lines in
        if starts_with (trim joined) "<" && not (contains joined " ") then
          escape_html joined ^ "\n"
        else if
          starts_with (trim joined) "<script"
        then escape_html joined ^ "\n"
        else "<p>" ^ render_inline joined ^ "</p>\n"
  in
  String.concat "" (List.map render_block (List.rev !blocks))

let () = render_markdown_html := render_markdown

(* ---- clipboard paste: search/path/image format ---- *)

let normalize_pasted_search_query pasted =
  let words =
    split_on ' ' (String.map (fun c ->
      if c = '\n' || c = '\t' || c = '\r' then ' ' else c) pasted)
    |> List.filter (fun w -> w <> "")
  in
  match words with
  | [] -> None
  | _ -> Some (String.concat " " words)

let is_windows_drive_path s =
  String.length s >= 3
  && (let c = s.[0] in
      (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z'))
  && s.[1] = ':' && (s.[2] = '\\' || s.[2] = '/')

(* POSIX shlex: returns tokens + had_error (unmatched quote) *)
let shlex_split s =
  let n = String.length s in
  let rec go i cur tokens in_single in_double had_error =
    if i >= n then
      let tokens =
        if cur = "" && tokens = [] then tokens
        else if cur <> "" then tokens @ [ cur ]
        else tokens
      in
      (tokens, had_error || in_single || in_double)
    else
      let c = s.[i] in
      if in_single then
        if c = '\'' then go (i + 1) cur tokens false in_double had_error
        else go (i + 1) (cur ^ String.make 1 c) tokens true in_double had_error
      else if in_double then
        if c = '"' then go (i + 1) cur tokens in_single false had_error
        else if c = '\\' && i + 1 < n then
          go (i + 2) (cur ^ String.make 1 s.[i + 1]) tokens in_single true had_error
        else go (i + 1) (cur ^ String.make 1 c) tokens in_single true had_error
      else if c = '\'' then go (i + 1) cur tokens true in_double had_error
      else if c = '"' then go (i + 1) cur tokens in_single true had_error
      else if c = '\\' && i + 1 < n then
        go (i + 2) (cur ^ String.make 1 s.[i + 1]) tokens in_single in_double had_error
      else if c = ' ' || c = '\t' || c = '\n' then
        if cur = "" then go (i + 1) cur tokens in_single in_double had_error
        else go (i + 1) "" (tokens @ [ cur ]) in_single in_double had_error
      else go (i + 1) (cur ^ String.make 1 c) tokens in_single in_double had_error
  in
  go 0 "" [] false false false

let strip_surrounding_quotes s =
  let n = String.length s in
  if n >= 2 && ((s.[0] = '"' && s.[n - 1] = '"')
                || (s.[0] = '\'' && s.[n - 1] = '\''))
  then String.sub s 1 (n - 2)
  else s

let normalize_pasted_path pasted =
  let pasted = trim pasted in
  let unquoted = strip_surrounding_quotes pasted in
  if starts_with unquoted "file://" then
    let rest = String.sub unquoted 7 (String.length unquoted - 7) in
    if starts_with rest "/" then Some rest else None
  else if is_windows_drive_path unquoted || starts_with unquoted "\\\\"
  then Some unquoted
  else
    let tokens, had_error = shlex_split pasted in
    if had_error then Some pasted
    else
      match tokens with
      | [ single ] -> Some single
      | _ -> None

type image_format = Png | Jpeg | Other_image

let pasted_image_format path =
  let base =
    let rec last_sep i acc =
      if i >= String.length path then acc
      else if path.[i] = '/' || path.[i] = '\\' then last_sep (i + 1) i
      else last_sep (i + 1) acc
    in
    let sep = last_sep 0 (-1) in
    String.sub path (sep + 1) (String.length path - sep - 1)
  in
  match String.rindex_opt base '.' with
  | None -> Other_image
  | Some dot ->
      let ext =
        lowercase
          (String.sub base (dot + 1) (String.length base - dot - 1))
      in
      (match ext with
       | "png" -> Png
       | "jpg" | "jpeg" -> Jpeg
       | _ -> Other_image)

(* WSL fallback only when wslpath is missing AND the drive
   is a real default mount in mountinfo; .. cannot escape. *)
let windows_path_on_default_mount input mountinfo =
  if not (is_windows_drive_path input) then None
  else
    let drive = Char.lowercase_ascii input.[0] in
    let mount_point = Printf.sprintf "/mnt/%c" drive in
    let mounted =
      lines_of mountinfo
      |> List.exists (fun line ->
             match split_on ' ' line with
             | _ :: _ :: _ :: _ :: mp :: _ -> mp = mount_point
             | _ -> false)
    in
    if not mounted then None
    else
      let rest = String.sub input 2 (String.length input - 2) in
      let parts =
        String.map (fun c -> if c = '\\' then '/' else c) rest
        |> split_on '/'
      in
      let rec go acc = function
        | [] -> Some (mount_point ^ String.concat "" (List.rev acc))
        | ("" | ".") :: xs -> go acc xs
        | ".." :: xs ->
            (match acc with
             | [] -> None
             | _ :: acc' -> go acc' xs)
        | part :: xs -> go (("/" ^ part) :: acc) xs
      in
      go [] parts

let convert_windows_path ~wslpath_exists input mountinfo =
  if wslpath_exists then None (* helper path is IO, mocked *)
  else windows_path_on_default_mount input mountinfo

(* Decodable files in clipboard order win; bitmap only
   when no file decodes (never duplicates a copied file). *)
let clipboard_images files bitmap =
  let decodable =
    List.filter_map (fun (name, ok) -> if ok then Some name else None)
      files
  in
  match decodable with
  | _ :: _ -> decodable
  | [] -> (match bitmap with Some b -> [ b ] | None -> [])

let max_pasted_image_bytes = 1024 * 1024 * 1024

(* ---- config update ---- *)

let quote_key_segment s =
  "\""
  ^ String.concat "\\\""
      (split_on '"' s)
  ^ "\""

let app_scoped_key_path app_id key =
  "apps." ^ quote_key_segment app_id ^ "." ^ key

type config_edit = {
  key_path : string;
  value : string;
  merge_strategy : string;
}

let trusted_project_edit path =
  { key_path =
      "projects." ^ quote_key_segment path ^ ".trust_level";
    value = "trusted"; merge_strategy = "replace" }

let format_config_error chain = String.concat ": " chain

(* Foreign (Windows) layer paths are accepted verbatim;
   defaults do not reject another host's spelling. *)
let effective_defaults_accept ~model ~layers =
  (model, layers)

type trust_level = Trusted | Untrusted

type trust_outcome =
  | No_prompt
  | Prompt of trust_level option * string (* level, target *)
  | Trust_error of string

type trust_scenario = {
  host_remote : bool;
  valid_utf8 : bool;
  is_project : bool; (* marker or git/gitfile present *)
  root_level : trust_level option;
  child_level : trust_level option;
  child_has_config : bool;
  canonical_level : trust_level option;
  legacy_level : trust_level option;
  root_key : string;
  cwd_key : string;
}

(* Repository decisions are preserved: a child decision
   wins only with its own config; canonical key wins over
   legacy alias; remote host refuses to let a subdir
   override an explicitly untrusted repository. *)
let resolve_project_trust s =
  if not s.valid_utf8 then
    Trust_error "directory path is not valid UTF-8"
  else if not s.is_project then No_prompt
  else
    let effective =
      match s.canonical_level with
      | Some _ as c -> c
      | None -> (
          match s.legacy_level with
          | Some _ as l -> l
          | None ->
              if s.child_has_config && s.child_level <> None then
                s.child_level
              else s.root_level)
    in
    let child_decides =
      s.child_has_config && s.child_level <> None
      && s.canonical_level = None && s.legacy_level = None
    in
    match effective with
    | Some Trusted -> No_prompt
    | Some Untrusted ->
        if s.host_remote && not child_decides
           && not s.child_has_config
        then Trust_error "explicitly untrusted project"
        else if child_decides then Prompt (Some Untrusted, s.cwd_key)
        else Prompt (Some Untrusted, s.root_key)
    | None -> Prompt (None, s.root_key)

let untrusted_warning project =
  Printf.sprintf
    "\226\154\160 %s is marked as untrusted in the effective configuration. To load project-local config, hooks, and exec policies, update its trust setting. If that setting is managed by your organization, contact your administrator."
    project

(* ---- cwd prompt ---- *)

type cwd_action = Resume | Fork

type cwd_selection =
  | Session_sel
  | Current_sel
  | Session_and_remember
  | Current_and_remember

type cwd_prompt = {
  action : cwd_action;
  current_cwd : string;
  session_cwd : string;
  remembered_current_cwd : string;
  allow_remember_current : bool;
  highlighted : cwd_selection;
  selection : cwd_selection option;
  should_exit : bool;
}

let cwd_prompt_new action current session remembered allow =
  { action; current_cwd = current; session_cwd = session;
    remembered_current_cwd = remembered;
    allow_remember_current = allow;
    highlighted = Session_sel; selection = None;
    should_exit = false }

let cwd_next = function
  | Session_sel -> Current_sel
  | Current_sel -> Session_and_remember
  | Session_and_remember -> Current_and_remember
  | Current_and_remember -> Session_sel

let cwd_prev = function
  | Session_sel -> Current_and_remember
  | Current_sel -> Session_sel
  | Session_and_remember -> Current_sel
  | Current_and_remember -> Session_and_remember

type cwd_key =
  | Key_enter | Key_esc | Key_up | Key_down
  | Key_char of char | Key_ctrl_c | Key_ctrl_d | Key_release

let cwd_handle_key screen key =
  let select sel =
    { screen with highlighted = sel; selection = Some sel }
  in
  match key with
  | Key_release -> screen
  | Key_ctrl_c | Key_ctrl_d ->
      { screen with selection = None; should_exit = true }
  | Key_up | Key_char 'k' ->
      let h = cwd_prev screen.highlighted in
      let h =
        if (not screen.allow_remember_current)
           && h = Current_and_remember
        then cwd_prev h else h
      in
      { screen with highlighted = h }
  | Key_down | Key_char 'j' ->
      let h = cwd_next screen.highlighted in
      let h =
        if (not screen.allow_remember_current)
           && h = Current_and_remember
        then cwd_next h else h
      in
      { screen with highlighted = h }
  | Key_char '1' -> select Session_sel
  | Key_char '2' -> select Current_sel
  | Key_char '3' -> select Session_and_remember
  | Key_char '4' when screen.allow_remember_current ->
      select Current_and_remember
  | Key_enter -> select screen.highlighted
  | Key_esc -> select Session_sel
  | Key_char _ -> screen

let cwd_labels screen =
  let base =
    [ Printf.sprintf "Use session directory (%s)" screen.session_cwd;
      Printf.sprintf "Use current directory (%s)" screen.current_cwd;
      "Always use session directory" ]
  in
  if screen.allow_remember_current then
    base
    @ [ if screen.remembered_current_cwd = screen.current_cwd then
          "Always use current directory"
        else
          Printf.sprintf "Always use current directory (%s)"
            screen.remembered_current_cwd ]
  else base

let cwd_wording screen =
  let verb, past =
    match screen.action with
    | Resume -> ("resume", "resumed")
    | Fork -> ("fork", "forked")
  in
  [ Printf.sprintf "Working directory \194\183 %s" verb;
    Printf.sprintf
      "Session = latest cwd recorded in the %s session" past;
    "Current = your current working directory" ]
  @ cwd_labels screen
  @ [ "enter continue \194\183 esc use session \194\183 ctrl+c quit" ]

let cwd_remembered_mode = function
  | Current_sel | Session_sel -> None
  | Current_and_remember -> Some "current"
  | Session_and_remember -> Some "session"

let cwd_selected_cwd sel current session remembered =
  match sel with
  | Current_sel -> current
  | Current_and_remember -> remembered
  | Session_sel | Session_and_remember -> session

let cwd_persist selection ~write_ok =
  match cwd_remembered_mode selection with
  | None -> None
  | Some _ ->
      if write_ok then None
      else Some "Failed to save working directory preference."

(* ---- dynamic tools ---- *)

let max_response_bytes = 8_000
let max_input_bytes = 1_000
let max_delegated_input_bytes = max_input_bytes + 256
let max_error_chars = 248
let default_output_chars = 2_000

let truncate_chars s limit =
  if String.length s <= limit then (s, false)
  else (String.sub s 0 limit, true)

let validate_prompt prompt limit =
  if String.length prompt > limit then
    Error "prompt exceeds the input limit"
  else Ok ()

let delegated_prompt thread_id input =
  Printf.sprintf
    "<codex_delegation>\n  <source_thread_id>%s</source_thread_id>\n  <input>%s</input>\n</codex_delegation>"
    thread_id (escape_html input)

(* Only trusted namespaces/kinds parse as delegation;
   untrusted or automation/tool-result never does. *)
let parse_delegated ~namespace ~kind ~name output =
  let trusted =
    match (namespace, kind) with
    | "codex_tui", Some "delegation" -> true
    | "codex_app", None -> name = "send_message_to_thread"
    | "codex_app", Some "delegation" -> true
    | "tasks", Some "delegation" -> true
    | _ -> false
  in
  if not trusted then None
  else if contains output "<codex_delegation>" then
    let extract tag =
      let open_tag = "<" ^ tag ^ ">" in
      let close_tag = "</" ^ tag ^ ">" in
      let find sub start =
        let rec go i =
          if i + String.length sub > String.length output then None
          else if String.sub output i (String.length sub) = sub
          then Some i
          else go (i + 1)
        in
        go start
      in
      match find open_tag 0 with
      | None -> None
      | Some i -> (
          match find close_tag (i + String.length open_tag) with
          | None -> None
          | Some j ->
              Some
                (String.sub output (i + String.length open_tag)
                   (j - i - String.length open_tag)))
    in
    (match (extract "source_thread_id", extract "input") with
     | Some id, Some input ->
         Some (id, decode_entities input)
     | _ -> None)
  else if kind = Some "delegation" then Some ("", output)
  else None

(* Activity summary: metadata retained, outputs only when
   requested and bounded; assistant text always retained. *)
type activity_item = {
  item_type : string;
  item_id : string;
  metadata : (string * string) list;
  output : string option;
}

let summarize_activity ~include_outputs ~output_chars items =
  List.map
    (fun item ->
      let base = item.metadata in
      match item.output with
      | None -> base
      | Some text ->
          if item.item_type = "agentMessage" then
            base @ [ ("text", text) ]
          else if not include_outputs then base
          else
            let kept, truncated = truncate_chars text output_chars in
            base
            @ [ ("output_text", kept);
                ("output_truncated", string_of_bool truncated);
                ("output_original_chars",
                 string_of_int (String.length text)) ])
    items

(* Remote history selectors never export: env://machine
   URIs are stripped, owner groups are response-local. *)
let strip_remote_selector uri =
  if starts_with uri "env://" then
    let rest = String.sub uri 6 (String.length uri - 6) in
    match String.index_opt rest '/' with
    | Some i ->
        "file://" ^ String.sub rest i (String.length rest - i)
    | None -> "file:///"
  else uri

let read_newest items limit =
  let n = List.length items in
  List.filteri (fun i _ -> i >= n - limit) items

(* Bounded serialization: every target/entry preserved,
   only text/title/summary/message shortened, marked. *)
let bound_texts ~overhead texts =
  let total kept =
    overhead + List.fold_left (fun a t -> a + String.length t) 0 kept
  in
  if total texts <= max_response_bytes then (texts, false)
  else
    let rec search low high best =
      if low > high then best
      else
        let limit = low + (high - low) / 2 in
        let kept =
          List.map (fun t -> fst (truncate_chars t limit)) texts
        in
        if total kept <= max_response_bytes then
          search (limit + 1) high kept
        else if limit = 0 then best
        else search low (limit - 1) best
    in
    (search 0 max_response_bytes
       (List.map (fun _ -> "") texts), true)

(* Subscription ownership: cancellation/failure releases
   only the requested subscription, after the UI check;
   a live UI subscriber retains ownership. *)
type subscription_outcome = {
  released : bool;
  ownership_retained : bool;
  registered : bool;
}

let subscription_cancel ~resumed ~ui_claims =
  if resumed && ui_claims then
    { released = false; ownership_retained = true;
      registered = true }
  else
    { released = true; ownership_retained = false;
      registered = false }

let registration_cancel ~accepted ~ui_claims =
  if accepted then
    { released = false; ownership_retained = true;
      registered = true }
  else if ui_claims then
    { released = false; ownership_retained = true;
      registered = false }
  else
    { released = true; ownership_retained = false;
      registered = false }

(* Background validation error wording, fail-closed. *)
let background_validation_error ~mismatch ~saved ~required
    ~account =
  if mismatch then "different thread"
  else if saved = Some true && account = "apiKey" then
    "Could not verify Daybreak API-key forwarding"
  else if required then "test requires Daybreak"
  else if saved <> None then
    "Could not verify the saved Daybreak choice"
  else "Could not verify Standard access"

let background_program ~provider ~daybreak_enabled ~attached
    ~discovery =
  if provider <> "openai" then Ok None (* skip discovery *)
  else
    match discovery with
    | `Stalled ->
        if attached then
          Error "Could not verify Standard access"
        else Error "Account discovery timed out"
    | `Config_stalled -> Ok None (* host keeps automatic *)
    | `Ready program -> Ok program
    | `Disabled -> Ok (if daybreak_enabled then None else None)

let same_thread a b = lowercase a = lowercase b

let wait_targets_ok ~source targets =
  let lowered = List.map lowercase targets in
  (not (List.mem (lowercase source) lowered))
  && List.length lowered
     = List.length (List.sort_uniq String.compare lowered)

let archive_ok ~source target = not (same_thread source target)

let create_thread_ok ~ephemeral ~prompt ~model =
  (not ephemeral)
  && Result.is_ok (validate_prompt prompt max_input_bytes)
  && Result.is_ok
       (validate_prompt (delegated_prompt "source" prompt)
          max_delegated_input_bytes)
  && model <> Some ""

let bounded_error message =
  fst (truncate_chars message max_error_chars)

(* ---- experimental features ---- *)

let experimental_page_limit = 10
let experimental_page_size = 100

let experimental_paginate pages =
  (* pages: (cursor_in, next_cursor) list in request order *)
  let rec go seen count = function
    | [] -> Ok count
    | (_, next) :: rest ->
        if count + 1 > experimental_page_limit then
          Error "Experimental feature discovery exceeded 10 pages"
        else
          (match next with
           | None -> Ok (count + 1)
           | Some cursor ->
               if List.mem cursor seen then
                 Error
                   "Experimental feature pagination repeated a cursor"
               else go (cursor :: seen) (count + 1) rest)
  in
  go [] 0 pages

let experimental_fetch_outcome scenario =
  match scenario with
  | `Pages -> Ok [ "feature-1"; "feature-2" ]
  | `Cycle ->
      Error "Experimental feature pagination repeated a cursor"
  | `Limit ->
      Error "Experimental feature discovery exceeded 10 pages"
  | `Error -> Error "Experimental feature request failed"
  | `Timeout -> Error "Experimental feature discovery timed out"

(* Writes use server defaults: setting a feature to its
   default writes null (clears override), filePath null,
   reloadUserConfig true. *)
let experimental_write_edits features =
  List.map
    (fun (name, wanted, default) ->
      ( Printf.sprintf "features.%s" (quote_key_segment name),
        (* daemon_auto_start is always written explicitly *)
        if name = "daemon_auto_start" then Some wanted
        else if wanted = default then None
        else Some wanted ))
    features

let experimental_write_outcome scenario =
  match scenario with
  | `Overridden -> Ok (Some "overridden warning")
  | `Write_error -> Error "Failed to save experimental features."
  | `Write_timeout ->
      Error "Failed to save experimental features: write may still finish"
  | `Readback_error ->
      Error
        "Experimental features saved, but configured values could not be refreshed"

(* ---- daemon startup / recovery ---- *)

let daemon_failure_hint =
  "To work without the background server, rerun the same command with --no-daemon (including resume or fork and its arguments)."

let daemon_config_override_exclusion =
  "command-line config overrides"
let daemon_wsl_drvfs_exclusion =
  "a Windows-mounted WSL CODEX_HOME (DrvFS/9p)"
let daemon_oss_endpoint_exclusion =
  "--oss with CODEX_OSS_BASE_URL or CODEX_OSS_PORT"
let daemon_custom_oss_provider_exclusion =
  "--oss with a custom provider"
let daemon_gateway_sign_in_exclusion =
  "custom provider or gateway sign-in"

(* Only boolean feature overrides (and the two known
   boolean tables) keep daemon eligibility; arbitrary
   config, string booleans, nested feature tables and
   empty feature tables exclude. *)
let daemon_config_eligible raw =
  let is_bool v = v = "true" || v = "false" in
  match String.index_opt raw '=' with
  | Some eq ->
      let key = String.sub raw 0 eq in
      let value =
        String.sub raw (eq + 1) (String.length raw - eq - 1)
      in
      let key = trim key and value = trim value in
      if starts_with key "features." then
        let rest =
          String.sub key 9 (String.length key - 9)
        in
        (not (contains rest ".")) && is_bool value
      else if key = "features" then
        starts_with value "{" && value <> "{}"
        && (split_on ',' (String.sub value 1 (String.length value - 2))
            |> List.for_all (fun pair ->
                   match split_on '=' pair with
                   | [ _; v ] -> is_bool (trim v)
                   | _ -> false))
      else if key = "suppress_unstable_features_warning" then
        is_bool value
      else if key = "tui.fullscreen_transcript" then is_bool value
      else if key = "tui" then
        value = "{fullscreen_transcript=true}"
        || value = "{fullscreen_transcript=false}"
      else false
  | None -> false

type daemon_cli = {
  no_daemon : bool;
  profile : bool;
  strict_config : bool;
  bypass_hook_trust : bool;
  oss : bool;
  custom_provider : bool;
  oss_env : bool;
  config_overrides : bool;
  custom_loader : bool;
  workload_identity : bool;
  executor_env : bool;
}

let daemon_exclusion cli =
  if cli.no_daemon then Some "--no-daemon"
  else if cli.profile then Some "--profile"
  else if cli.strict_config then Some "--strict-config"
  else if cli.bypass_hook_trust then
    Some "--dangerously-bypass-hook-trust"
  else if cli.oss && cli.oss_env then
    Some daemon_oss_endpoint_exclusion
  else if cli.oss && cli.custom_provider then
    Some daemon_custom_oss_provider_exclusion
  else if cli.config_overrides then
    Some daemon_config_override_exclusion
  else if cli.custom_loader then Some "custom configuration loader"
  else if cli.workload_identity then Some "workload identity"
  else if cli.executor_env then
    Some "executor selection (CODEX_EXEC_SERVER_URL)"
  else None

let daemon_warning exclusion =
  Printf.sprintf
    "Running without the shared background server: %s requires embedded mode."
    exclusion

(* Telemetry: one counter, unknown OS codes bucketed. *)
let daemon_telemetry_tags ~known_os_code =
  [ ("outcome", "failed"); ("failure_reason", "other");
    ("failure_stage", "unknown");
    ("os_error_kind", if known_os_code then "known" else "other") ]

let daemon_launch_record mode =
  [ match mode with Some m -> m | None -> "unconfirmed" ]

type daemon_compat =
  | Compat_ok
  | Compat_warning of string
  | Compat_error of string * bool (* reason, restartable *)

let daemon_compatibility ~allow_fallback ~scenario =
  match scenario with
  | `Matching | `Search_preference | `Managed | `Legacy_managed ->
      Compat_ok
  | `Unreachable ->
      if allow_fallback then
        Compat_warning
          "Running without the shared background server: daemon unreachable."
      else Compat_error ("daemon unreachable", false)
  | `Unsupported_rpc ->
      let reason = "Experimental feature request failed" in
      if allow_fallback then
        Compat_warning
          (Printf.sprintf
             "Running without the shared background server: %s."
             reason)
      else Compat_error (reason, false)
  | `Explicit_enable ->
      Compat_error
        ("This session requires api_key_model_discovery to be enabled",
         true)
  | `Missing_enabled ->
      Compat_error ("This session requires zz_missing to be enabled", true)
  | `Conflicting | `Old_requirements | `Mixed_flags ->
      Compat_error
        ("This session requires api_key_model_discovery to be disabled",
         true)

let daemon_compat_message = function
  | Compat_ok -> None
  | Compat_warning w -> Some w
  | Compat_error (reason, _) ->
      Some
        (Printf.sprintf "Cannot use the shared background server: %s.\n%s"
           reason daemon_failure_hint)

(* Fallback only for implicit endpoints; explicit or
   required daemon failure is an error, target unchanged. *)
let daemon_startup_outcome ~explicit ~required ~connect_ok =
  if connect_ok then `Connected
  else if explicit || required then `Error_unchanged
  else `Embedded_fallback

(* Recovery: explicit restart only when managed and
   restartable, confirmation required, default cancel. *)
type recovery_view = {
  managed : bool;
  restartable : bool;
  selected : int option;
  confirming : bool;
}

let recovery_new ~managed ~restartable =
  { managed; restartable; selected = None; confirming = false }

let recovery_default_index = 2

let recovery_key view key =
  match key with
  | `Enter ->
      if view.confirming then
        { view with selected = Some 1; confirming = false }
      else { view with selected = Some recovery_default_index }
  | `Char '2' ->
      if view.managed && view.restartable then
        { view with confirming = true }
      else { view with selected = Some recovery_default_index }
  | `Char c when c >= '1' && c <= '9' ->
      { view with selected = Some (Char.code c - Char.code '0') }
  | _ -> view

let recovery_wording view =
  [ "shared background server";
    (if view.managed && view.restartable then
       "Restart the shared background server"
     else "Restart is not available");
    "Cancel" ]

(* ---- device login ---- *)

let device_prompt_wording ~url ~code =
  [ "Enter this code"; code; url;
    "Press Esc to cancel" ]

type device_event =
  | Login_succeeded of string
  | Login_failed of string
  | Approval_request
  | Disconnected
  | Other_event

(* Success for the current login id is never lost while
   waiting; stale failures ignored; approvals during
   setup are rejected, not executed. *)
let device_login_event ~login_id event =
  match event with
  | Login_succeeded id when id = login_id -> `Done
  | Login_succeeded _ -> `Waiting
  | Login_failed _ -> `Waiting
  | Approval_request -> `Reject_approval (-32000)
  | Disconnected ->
      `Error
        "Codex lost its connection during setup. Restart Codex to continue."
  | Other_event -> `Waiting

let device_login_needed ~provider ~required ~supports_device_auth
    ~legacy =
  if provider = "openai" && not required then `Skip
  else if legacy && supports_device_auth = None then `Skip
  else if required then `Prompt
  else `Skip

let device_login_provider ~override_provider ~saved_provider
    ~resuming =
  if resuming then saved_provider else override_provider

(* ---- backend banners ---- *)

type banner = {
  title : string;
  description : string;
  cta_labels : string list;
  presentation : string option;
  blocked_model_slug : string option;
  fallback_model_slugs : string list;
}

let valid_slug slug =
  trim slug <> "" && String.length slug <= 256
  && not
       (String.exists
          (fun c -> Char.code c < 32 || Char.code c = 127)
          slug)

let banner_parse b =
  let presentation_ok =
    match b.presentation with
    | None -> false (* explicit null rejected upstream *)
    | Some ("inline" | "dismissible") -> true
    | Some _ -> false
  in
  if
    presentation_ok
    && String.length b.title <= 1024
    && String.length b.description <= 4096
    && List.length b.cta_labels <= 8
    && trim b.title <> ""
    && line_count b.title <= 3
    && line_count b.description <= 12
    && (match b.blocked_model_slug with
        | None -> true
        | Some slug -> valid_slug slug)
    && List.length b.fallback_model_slugs <= 16
    && List.for_all valid_slug b.fallback_model_slugs
  then Some b.cta_labels
  else None
