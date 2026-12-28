(* Top-level misc / terminal / theme-adjacent state
   decisions (tui support round 7 line F, 2026-12-27):
   terminal_hyperlinks, debug_config, tooltips,
   update_versions, additional_dirs, branch_summary,
   git_action_directives, exec_command, external_editor,
   npm_registry.  Semantic 1:1 of the upstream top-level
   files; form not copied.  Fail-open first: only web
   destinations receive OSC 8, plain file links never
   promote, trusted workspace files must stay confined
   regular inert sources, malformed directives never
   materialize actions, unknown versions never produce
   notices, stale npm dist-tags never read as ready,
   secrets never surface in debug config rendering. *)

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
  && String.sub s (String.length s - String.length p) (String.length p)
     = p

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let i = ref 0 and j = ref (n - 1) in
  while !i < n && is_ws s.[!i] do incr i done;
  while !j >= !i && is_ws s.[!j] do decr j done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let split_char c s =
  let rec go start i acc =
    if i = String.length s then
      List.rev (String.sub s start (i - start) :: acc)
    else if s.[i] = c then
      go (i + 1) (i + 1) (String.sub s start (i - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let find_sub_from hay needle start =
  let hl = String.length hay and nl = String.length needle in
  let rec go i =
    if i + nl > hl then None
    else if String.sub hay i nl = needle then Some i
    else go (i + 1)
  in
  if start < 0 then go 0 else go start

(* ---------- terminal_hyperlinks ---------- *)

(* Display width of one UTF-8 codepoint: wide CJK and
   emoji count 2, halfwidth kana and combining marks
   count 1 / 0 in the upstream cell model used here. *)
let decode_utf8 s i =
  let b = Char.code s.[i] in
  if b < 0x80 then (b, 1)
  else if b >= 0xF0 then
    ( ((b land 0x07) lsl 18)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
      lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
      lor (Char.code s.[i + 3] land 0x3F),
      4 )
  else if b >= 0xE0 then
    ( ((b land 0x0F) lsl 12)
      lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
      lor (Char.code s.[i + 2] land 0x3F),
      3 )
  else
    (((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F), 2)

let codepoint_width cp =
  if cp < 0x20 then 0
  else if cp >= 0x1100
          && (cp <= 0x115F || cp = 0x2329 || cp = 0x232A
              || (cp >= 0x2E80 && cp <= 0x303E)
              || (cp >= 0x3040 && cp <= 0xA4CF)
              || (cp >= 0xAC00 && cp <= 0xD7A3)
              || (cp >= 0xF900 && cp <= 0xFAFF)
              || (cp >= 0xFE30 && cp <= 0xFE6F)
              || (cp >= 0xFF00 && cp <= 0xFF60)
              || (cp >= 0x1F300 && cp <= 0x1FAFF)
              || (cp >= 0x20000 && cp <= 0x3FFFD))
  then 2
  else 1

let cell_width s =
  let rec go i acc =
    if i >= String.length s then acc
    else
      let cp, len = decode_utf8 s i in
      go (i + len) (acc + codepoint_width cp)
  in
  go 0 0

let graphemes s =
  (* Halfwidth dakuten/handakuten join the previous
     grapheme, matching the upstream cell grouping. *)
  let rec go i acc =
    if i >= String.length s then List.rev acc
    else
      let cp, len = decode_utf8 s i in
      let g = String.sub s i len in
      if (cp = 0xFF9E || cp = 0xFF9F) && acc <> [] then
        go (i + len) ((List.hd acc ^ g) :: List.tl acc)
      else go (i + len) (g :: acc)
  in
  go 0 []

let strip_controls s =
  let buf = Buffer.create (String.length s) in
  String.iter
    (fun c -> if Char.code c >= 0x20 && Char.code c <> 0x7F then Buffer.add_char buf c)
    s;
  Buffer.contents buf

let web_destination dest =
  let dest = strip_controls dest in
  if (starts_with dest "https://" || starts_with dest "http://")
     && String.length dest <= 8 * 1024
  then Some dest
  else None

let osc8_hyperlink dest label =
  match web_destination dest with
  | Some dest -> "\x1b]8;;" ^ dest ^ "\x07" ^ label ^ "\x1b]8;;\x07"
  | None -> label

let trusted_osc8_hyperlink dest label =
  if starts_with dest "file://" then
    "\x1b]8;;" ^ strip_controls dest ^ "\x07" ^ label ^ "\x1b]8;;\x07"
  else osc8_hyperlink dest label

let strip_osc8 s =
  let rec go i acc =
    if i >= String.length s then acc
    else if starts_with (String.sub s i (String.length s - i)) "\x1b]8;;"
    then
      match find_sub_from s "\x07" i with
      | Some j -> go (j + 1) acc
      | None -> acc
    else go (i + 1) (acc ^ String.make 1 s.[i])
  in
  go 0 ""

type hyperlink = { columns : int * int; destination : string }

let web_links_in_text text =
  let rec scan from acc =
    let starts =
      List.filter_map
        (fun scheme ->
          match find_sub_from text scheme from with
          | Some i -> Some i
          | None -> None)
        [ "https://"; "http://" ]
    in
    match starts with
    | [] -> List.rev acc
    | _ ->
        let start = List.fold_left min max_int starts in
        let stop = ref start in
        while
          !stop < String.length text
          && (let c = text.[!stop] in
              c <> ' ' && c <> '\t' && c <> '\n' && c <> '"'
              && c <> '<' && c <> '>')
        do
          incr stop
        done;
        let raw = String.sub text start (!stop - start) in
        (* Trim trailing punctuation; keep balanced closing
           parentheses that belong to the URL itself. *)
        let rec trim_end s =
          let n = String.length s in
          if n = 0 then s
          else
            let last = s.[n - 1] in
            if List.mem last [ '.'; ','; ';'; ':' ] then
              trim_end (String.sub s 0 (n - 1))
            else if List.mem last [ '!'; '?' ]
                    && not
                         (n >= 2 && s.[n - 2] = ')'
                          && (let body = String.sub s 0 (n - 1) in
                              let opens =
                                String.fold_left
                                  (fun a c ->
                                    if c = '(' then a + 1 else a)
                                  0 body
                              in
                              let closes =
                                String.fold_left
                                  (fun a c ->
                                    if c = ')' then a + 1 else a)
                                  0 body
                              in
                              opens > 0 && opens = closes))
            then trim_end (String.sub s 0 (n - 1))
            else if last = ')' then
              let opens =
                String.fold_left
                  (fun a c -> if c = '(' then a + 1 else a) 0 s
              in
              let closes =
                String.fold_left
                  (fun a c -> if c = ')' then a + 1 else a) 0 s
              in
              if closes > opens then trim_end (String.sub s 0 (n - 1))
              else s
            else s
        in
        let url = trim_end raw in
        let col_start = cell_width (String.sub text 0 start) in
        let link =
          { columns = (col_start, col_start + cell_width url);
            destination = url }
        in
        scan (start + String.length url) (link :: acc)
  in
  scan 0 []

let posix_file_url path =
  if not (starts_with path "/") then None
  else
    (* A literal C| must not be reinterpreted as a drive. *)
    let buf = Buffer.create (String.length path + 8) in
    Buffer.add_string buf "file://";
    String.iter
      (fun c ->
        if c = '|' then Buffer.add_string buf "%7C"
        else if c = ':' then Buffer.add_string buf "%3A"
        else Buffer.add_char buf c)
      path;
    Some (Buffer.contents buf)

let posix_file_url_reopen url =
  if not (starts_with url "file://") then None
  else
    let path = String.sub url 7 (String.length url - 7) in
    let buf = Buffer.create (String.length path) in
    let rec go i =
      if i < String.length path then
        if i + 2 < String.length path && path.[i] = '%'
           && String.sub path (i + 1) 2 = "7C"
        then (Buffer.add_char buf '|'; go (i + 3))
        else if i + 2 < String.length path && path.[i] = '%'
                && String.sub path (i + 1) 2 = "3A"
        then (Buffer.add_char buf ':'; go (i + 3))
        else (Buffer.add_char buf path.[i]; go (i + 1))
    in
    go 0;
    Some (Buffer.contents buf)

let decorate_line text links =
  match links with
  | [] -> [ text ]
  | [ link ] ->
      let a, b = link.columns in
      if a = 0 && b = cell_width text then
        [ osc8_hyperlink link.destination text ]
      else [ text ]
  | _ -> [ text ]

(* Remap source-column links onto wrapped lines by
   occurrence order: each wrapped line is searched from
   the previous match, so repeated labels keep their
   source position identity. *)
let remap_wrapped ~source_text ~links wrapped_lines =
  let label_of link =
    let a, b = link.columns in
    let col = ref 0 in
    graphemes source_text
    |> List.filter (fun g ->
           let start = !col in
           col := !col + cell_width g;
           start >= a && start < b)
    |> String.concat ""
  in
  (* Occurrence index of each label in the source, so a
     repeated label maps to the same occurrence wrapped. *)
  let occurrence_of link =
    let label = label_of link in
    let a, _ = link.columns in
    let rec count from acc =
      match find_sub_from source_text label from with
      | None -> acc
      | Some byte_i ->
          let col = cell_width (String.sub source_text 0 byte_i) in
          if col < a then count (byte_i + 1) (acc + 1) else acc
    in
    count 0 0
  in
  let pending =
    ref (List.map (fun l -> (l, occurrence_of l)) links)
  in
  List.map
    (fun line ->
      let found = ref [] in
      let still = ref [] in
      List.iter
        (fun (link, occurrence) ->
          let label = label_of link in
          let rec nth from k =
            match find_sub_from line label from with
            | None -> None
            | Some byte_i ->
                if k = 0 then Some byte_i else nth (byte_i + 1) (k - 1)
          in
          match nth 0 occurrence with
          | Some byte_i ->
              let col = cell_width (String.sub line 0 byte_i) in
              found :=
                { link with columns = (col, col + cell_width label) }
                :: !found
          | None -> still := (link, occurrence) :: !still)
        !pending;
      pending := List.rev !still;
      (line, List.rev !found))
    wrapped_lines

(* Word-wrap a line into rows of at most [width] cells,
   breaking long words by grapheme; returns rows as
   (text, linked_destination option) cell runs. *)
let wrap_rows ~width segments =
  let cells =
    List.concat_map
      (fun (text, dest) ->
        List.map (fun g -> (g, cell_width g, dest)) (graphemes text))
      segments
  in
  (* Split into words (space-terminated) then pack. *)
  let words =
    let rec go cells cur acc =
      match cells with
      | [] -> List.rev (if cur = [] then acc else List.rev cur :: acc)
      | ((g, _, _) as cell) :: rest ->
          if g = " " then go rest [] (List.rev (cell :: cur) :: acc)
          else go rest (cell :: cur) acc
    in
    go cells [] []
  in
  let word_width w = List.fold_left (fun a (_, cw, _) -> a + cw) 0 w in
  let rows = ref [] in
  let cur = ref [] in
  let cur_w = ref 0 in
  let flush () =
    if !cur <> [] then (rows := List.rev !cur :: !rows; cur := []; cur_w := 0)
  in
  let push_cell ((_, cw, _) as cell) =
    if !cur_w + cw > width && !cur <> [] then flush ();
    cur := cell :: !cur;
    cur_w := !cur_w + cw
  in
  List.iter
    (fun word ->
      let ww = word_width word in
      if !cur_w + ww > width && !cur <> [] then flush ();
      List.iter push_cell word)
    words;
  flush ();
  List.rev !rows

let linked_text_of_rows rows =
  List.concat_map
    (fun row ->
      List.filter_map
        (fun (g, _, dest) -> if dest <> None then Some g else None)
        row)
    rows
  |> String.concat ""

let buffer_linked_text ~width ~scroll segments =
  let rows = wrap_rows ~width segments in
  let visible = List.filteri (fun i _ -> i >= scroll) rows in
  linked_text_of_rows visible

let buffer_linked_text_lines ~width ~height ~scroll lines =
  let rows = List.concat_map (wrap_rows ~width) lines in
  let visible =
    rows
    |> List.filteri (fun i _ -> i >= scroll && i < scroll + height)
  in
  linked_text_of_rows visible

(* Visible-cell width preserved for diffing: a linked
   grapheme keeps its forced width, and the diff lists
   only cells whose visible symbol changed. *)
let diff_cells ~previous ~next_linked =
  (* next_linked: (grapheme, destination option) list *)
  let rec go col prev cells acc =
    match cells with
    | [] -> List.rev acc
    | (g, _dest) :: rest ->
        let w = cell_width g in
        let prev_g =
          if col < String.length previous then
            String.make 1 previous.[col]
          else ""
        in
        let acc =
          if prev_g = g && _dest = None then acc else (col, g) :: acc
        in
        go (col + w) prev rest acc
  in
  go 0 previous next_linked []

let safe_workspace_extensions =
  [ "rs"; "go"; "c"; "cc"; "cpp"; "h"; "hpp"; "java"; "kt";
    "swift"; "toml"; "json"; "yaml"; "yml"; "md"; "txt"; "css" ]

type workspace_entry = {
  exists : bool;
  is_file : bool;
  resolved_extension : string option;
  escapes_workspace : bool;
  resolved_hidden : bool;
}

let extension_of path =
  match String.rindex_opt path '.' with
  | Some i when i + 1 < String.length path ->
      Some (String.sub path (i + 1) (String.length path - i - 1))
  | _ -> None

let validate_trusted_workspace_file ~workspace candidate entry =
  let has_control =
    String.exists (fun c -> Char.code c < 0x20) candidate
  in
  if candidate = "" || String.length candidate > 512
     || contains candidate ":" || has_control
  then None
  else
    let normalized =
      String.map (fun c -> if c = '\\' then '/' else c) candidate
    in
    let parts = split_char '/' normalized in
    if starts_with normalized "/"
       || List.exists (fun p -> p = "" || starts_with p ".") parts
    then None
    else
      match extension_of normalized with
      | None -> None
      | Some ext ->
          if not (List.mem ext safe_workspace_extensions) then None
          else if not entry.exists || not entry.is_file
                  || entry.escapes_workspace || entry.resolved_hidden
                  || entry.resolved_extension <> Some ext
          then None
          else Some ("file://" ^ workspace ^ "/" ^ normalized)

(* ---------- debug_config ---------- *)

type config_layer = {
  label : string;
  enabled : bool;
  disabled_reason : string option;
  entries : (string * string) list;
  raw_value_heading : string option;
  raw_value : string option;
}

let render_debug_config ~layers ~requirements =
  let buf = Buffer.create 1024 in
  List.iter
    (fun layer ->
      Buffer.add_string buf layer.label;
      Buffer.add_string buf
        (if layer.enabled then " (enabled)\n" else " (disabled)\n");
      (match layer.disabled_reason with
       | Some reason ->
           Buffer.add_string buf ("  reason: " ^ reason ^ "\n")
       | None -> ());
      List.iter
        (fun (k, v) ->
          Buffer.add_string buf ("     - " ^ k ^ " = " ^ v ^ "\n"))
        layer.entries;
      match (layer.raw_value_heading, layer.raw_value) with
      | Some heading, Some raw ->
          Buffer.add_string buf (heading ^ "\n" ^ raw ^ "\n")
      | _ -> ())
    layers;
  Buffer.add_string buf "Requirements:\n";
  if requirements = [] then Buffer.add_string buf "  <none>\n"
  else
    List.iter
      (fun line -> Buffer.add_string buf ("  - " ^ line ^ "\n"))
      requirements;
  Buffer.contents buf

let requirement_line name value source =
  name ^ ": " ^ value ^ " (source: " ^ source ^ ")"

(* Sandbox modes blocked by deny-read requirements are
   filtered out of the rendered allowed list. *)
let filter_sandbox_modes ~allowed ~deny_read =
  if deny_read then
    List.filter
      (fun m -> m <> "danger-full-access" && m <> "external-sandbox")
      allowed
  else allowed

let normalize_web_search_modes modes =
  if modes = [] then [ "disabled" ] else modes

let session_all_proxy_url ~http_addr ~socks_addr ~socks_enabled =
  if socks_enabled then "socks5h://" ^ socks_addr
  else "http://" ^ http_addr

(* ---------- tooltips ---------- *)

let macos_app_tooltip =
  "Use the **desktop app**. Run `codex app` to open it. It installs automatically if needed."

let windows_app_tooltip =
  "Use the **desktop app**. Install it from https://chatgpt.com/codex?app-landing-page=true and run `codex app`."

let linux_app_tooltip_text =
  "Use the **desktop app**. Install it from https://learn.chatgpt.com/docs/linux/linux-app and run `chatgpt`."

let linux_app_tooltip ~has_display ~is_wsl =
  if has_display && not is_wsl then Some linux_app_tooltip_text
  else None

let app_tooltip ~platform ~has_display ~is_wsl =
  match platform with
  | "macos" -> Some macos_app_tooltip
  | "windows" -> Some windows_app_tooltip
  | _ -> linux_app_tooltip ~has_display ~is_wsl

(* Deterministic seeded pick: same seed, same tip. *)
let pick_tooltip ~seed tips =
  match tips with
  | [] -> None
  | _ ->
      let h = (seed * 2654435761 + 97) land 0x3FFFFFFF in
      Some (List.nth tips (h mod List.length tips))

(* 8-in-10 promotion gate over seeds, before local tips. *)
let preferred_tooltip ~seed ~announcement ~app_tip =
  match announcement with
  | Some tip -> Some tip
  | None ->
      let h = (seed * 1103515245 + 12345) land 0x3FFFFFFF in
      if h mod 10 < 8 then app_tip else None

type announcement = {
  content : string;
  from_date : string option;
  to_date : string option;
  version_regex : string option;
  target_app : string;
  target_plan_types : string list option;
  target_oses : string list option;
}

let known_plan_types =
  [ "free"; "go"; "plus"; "pro"; "team"; "business"; "enterprise";
    "edu"; "unknown" ]

let parse_toml_string_value raw =
  let raw = trim raw in
  if String.length raw >= 2 && raw.[0] = '"'
     && raw.[String.length raw - 1] = '"'
  then Some (String.sub raw 1 (String.length raw - 2))
  else None

let parse_toml_string_list raw =
  let raw = trim raw in
  if starts_with raw "[" && ends_with raw "]" then
    let inner = trim (String.sub raw 1 (String.length raw - 2)) in
    if inner = "" then Some []
    else
      let parts = split_char ',' inner in
      let values = List.map parse_toml_string_value parts in
      if List.exists (fun v -> v = None) values then None
      else Some (List.filter_map (fun v -> v) values)
  else None

(* Mini announcement TOML: [[announcements]] tables with
   string / string-list values; comments ignored.  A
   non-string content fails the whole document, matching
   upstream deserialization. *)
let parse_announcements text =
  let lines = split_char '\n' text in
  let entries = ref [] in
  let current = ref None in
  let failed = ref false in
  let flush () =
    match !current with
    | Some fields -> entries := fields :: !entries; current := None
    | None -> ()
  in
  List.iter
    (fun line ->
      let line = trim line in
      if line = "" || starts_with line "#" then ()
      else if line = "[[announcements]]" then (
        flush ();
        current := Some [])
      else
        match find_sub_from line "=" 0 with
        | None -> failed := true
        | Some eq ->
            let key = trim (String.sub line 0 eq) in
            let value =
              trim (String.sub line (eq + 1) (String.length line - eq - 1))
            in
            (match !current with
             | None -> current := Some [ (key, value) ]
             | Some fields -> current := Some ((key, value) :: fields)))
    lines;
  flush ();
  if !failed then None
  else
    let build fields =
      let get k = List.assoc_opt k fields in
      match get "content" with
      | None -> `Skip
      | Some raw -> (
          match parse_toml_string_value raw with
          | None -> `Fail
          | Some content ->
              let content = trim content in
              if content = "" then `Skip
              else
                let str_field k =
                  match get k with
                  | None -> None
                  | Some v -> parse_toml_string_value v
                in
                let list_field k =
                  match get k with
                  | None -> None
                  | Some v -> parse_toml_string_list v
                in
                let plans = list_field "target_plan_types" in
                let oses = list_field "target_oses" in
                (* Unknown plan/os values deserialize to the
                   Unknown variant and drop the entry. *)
                let bad_plan =
                  match plans with
                  | Some ps ->
                      List.exists
                        (fun p -> not (List.mem p known_plan_types))
                        ps
                  | None -> false
                in
                let bad_os =
                  match oses with
                  | Some os ->
                      List.exists
                        (fun o ->
                          not (List.mem o [ "linux"; "macos"; "windows" ]))
                        os
                  | None -> false
                in
                if bad_plan || bad_os then `Skip
                else
                  `Ok
                    { content;
                      from_date = str_field "from_date";
                      to_date = str_field "to_date";
                      version_regex = str_field "version_regex";
                      target_app =
                        (match str_field "target_app" with
                         | Some app -> String.lowercase_ascii app
                         | None -> "cli");
                      target_plan_types = plans;
                      target_oses = oses })
    in
    let built = List.map build (List.rev !entries) in
    if List.exists (fun b -> b = `Fail) built then None
    else
      Some
        (List.filter_map
           (function `Ok a -> Some a | _ -> None)
           built)

let version_regex_matches pattern version =
  (* The pinned patterns: match-all, anchored literal,
     and plain literals that simply do not match. *)
  if pattern = ".*" then true
  else if starts_with pattern "^" && ends_with pattern "$" then
    let inner =
      String.sub pattern 1 (String.length pattern - 2)
    in
    let literal =
      let buf = Buffer.create (String.length inner) in
      let rec go i =
        if i < String.length inner then
          if inner.[i] = '\\' && i + 1 < String.length inner then (
            Buffer.add_char buf inner.[i + 1];
            go (i + 2))
          else (Buffer.add_char buf inner.[i]; go (i + 1))
      in
      go 0;
      Buffer.contents buf
    in
    literal = version
  else contains version pattern

let select_announcement tips ~plan ~os ~today ~version =
  List.rev tips
  |> List.find_opt (fun tip ->
         let plan_matches =
           match tip.target_plan_types with
           | None -> true
           | Some plans -> (
               match plan with
               | Some p -> List.mem p plans
               | None -> false)
         in
         let os_matches =
           match tip.target_oses with
           | None -> true
           | Some oses -> List.mem os oses
         in
         let date_matches =
           (match tip.from_date with
            | Some from -> today >= from
            | None -> true)
           && (match tip.to_date with
               | Some upto -> today < upto
               | None -> true)
         in
         let version_matches =
           match tip.version_regex with
           | None -> true
           | Some pattern -> version_regex_matches pattern version
         in
         version_matches && date_matches && tip.target_app = "cli"
         && plan_matches && os_matches)
  |> Option.map (fun tip -> tip.content)

(* ---------- update_versions ---------- *)

let parse_plain_version v =
  match split_char '.' (trim v) with
  | [ a; b; c ] -> (
      match
        ( int_of_string_opt a,
          int_of_string_opt b,
          int_of_string_opt c )
      with
      | Some a, Some b, Some c -> Some (a, b, c)
      | _ -> None)
  | _ -> None

let is_newer ~latest ~current =
  match (parse_plain_version latest, parse_plain_version current) with
  | Some l, Some c -> Some (l > c)
  | _ -> None

let extract_version_from_latest_tag tag =
  if starts_with tag "rust-v" then
    Ok (String.sub tag 6 (String.length tag - 6))
  else Error ("Failed to parse latest tag name '" ^ tag ^ "'")

let is_source_build_version v = parse_plain_version v = Some (0, 0, 0)

type semver = {
  major : int;
  minor : int;
  patch : int;
  pre : string list;
  build : string;
}

let is_numeric_id s =
  s <> ""
  && String.for_all (fun c -> c >= '0' && c <= '9') s

let valid_id s =
  s <> ""
  && String.for_all
       (fun c ->
         (c >= '0' && c <= '9')
         || (c >= 'a' && c <= 'z')
         || (c >= 'A' && c <= 'Z')
         || c = '-')
       s

let parse_semver v =
  let core_pre, build =
    match split_char '+' v with
    | [ core ] -> (core, "")
    | [ core; build ] when build <> "" -> (core, build)
    | _ -> ("", "")
  in
  if core_pre = "" then None
  else
    let core, pre =
      match find_sub_from core_pre "-" 0 with
      | Some i ->
          ( String.sub core_pre 0 i,
            Some
              (String.sub core_pre (i + 1)
                 (String.length core_pre - i - 1)) )
      | None -> (core_pre, None)
    in
    let no_leading_zero s =
      s = "0" || not (starts_with s "0")
    in
    match split_char '.' core with
    | [ a; b; c ]
      when is_numeric_id a && is_numeric_id b && is_numeric_id c
           && no_leading_zero a && no_leading_zero b
           && no_leading_zero c -> (
        let pre_ids =
          match pre with
          | None -> Some []
          | Some p ->
              let ids = split_char '.' p in
              if
                List.for_all
                  (fun id ->
                    valid_id id
                    && (not (is_numeric_id id) || no_leading_zero id))
                  ids
              then Some ids
              else None
        in
        match pre_ids with
        | Some pre ->
            Some
              { major = int_of_string a;
                minor = int_of_string b;
                patch = int_of_string c;
                pre;
                build }
        | None -> None)
    | _ -> None

let compare_pre a b =
  match (a, b) with
  | [], [] -> 0
  | [], _ -> 1 (* release outranks prerelease *)
  | _, [] -> -1
  | _ ->
      let rec go a b =
        match (a, b) with
        | [], [] -> 0
        | [], _ -> -1
        | _, [] -> 1
        | x :: xs, y :: ys ->
            let c =
              match (is_numeric_id x, is_numeric_id y) with
              | true, true -> compare (int_of_string x) (int_of_string y)
              | true, false -> -1
              | false, true -> 1
              | false, false -> compare x y
            in
            if c <> 0 then c else go xs ys
      in
      go a b

let compare_semver a b =
  let c =
    compare (a.major, a.minor, a.patch) (b.major, b.minor, b.patch)
  in
  if c <> 0 then c else compare_pre a.pre b.pre

let daemon_supports_search_mcp ~client ~server =
  match server with
  | None -> false
  | Some server ->
      if client = "0.0.0" then server = client
      else
        match (parse_semver client, parse_semver server) with
        | Some c, Some s -> compare_semver s c >= 0
        | _ -> false

type notice_kind = Older | Different

let server_version_notice_kind ~client ~server =
  match (parse_semver client, parse_semver server) with
  | None, _ | _, None -> None
  | Some c, Some s ->
      let client_release = (c.major, c.minor, c.patch) in
      let server_release = (s.major, s.minor, s.patch) in
      let client_is_local =
        client_release = (0, 0, 0) || c.build <> ""
      in
      if client_is_local
         || (c.pre <> [] && client_release <> server_release)
      then if client <> server then Some Different else None
      else if
        s.build = "" && server_release <> (0, 0, 0)
        && compare_semver c s > 0
      then Some Older
      else None

(* ---------- additional_dirs ---------- *)

type permission_profile =
  | Workspace_write
  | Danger_full_access
  | External_sandbox
  | Read_only
  | Managed_write_elsewhere

let add_dir_warning ~dirs ~profile =
  if dirs = [] then None
  else
    match profile with
    | Danger_full_access | External_sandbox | Workspace_write -> None
    | Read_only | Managed_write_elsewhere ->
        Some
          ("Ignoring --add-dir (" ^ String.concat ", " dirs
           ^ ") because the effective permissions do not allow \
              additional writable roots. Switch to workspace-write \
              or danger-full-access to allow them.")

(* ---------- branch_summary ---------- *)

type command_response = {
  argv : string list;
  exit_code : int;
  stdout : string;
}

type fake_runner = {
  responses : command_response list;
  mutable seen : (string list * string option) list;
}

let make_runner responses = { responses; seen = [] }

let run_fake runner ~profile argv =
  runner.seen <- runner.seen @ [ (argv, profile) ];
  List.find_opt (fun r -> r.argv = argv) runner.responses

let runner_saw runner argv =
  List.exists (fun (seen, _) -> seen = argv) runner.seen

let json_string_field json field =
  let needle = "\"" ^ field ^ "\":\"" in
  match find_sub_from json needle 0 with
  | None -> None
  | Some i -> (
      let start = i + String.length needle in
      match find_sub_from json "\"" start with
      | Some j -> Some (String.sub json start (j - start))
      | None -> None)

let json_int_field json field =
  let needle = "\"" ^ field ^ "\":" in
  match find_sub_from json needle 0 with
  | None -> None
  | Some i ->
      let start = i + String.length needle in
      let stop = ref start in
      while
        !stop < String.length json
        && json.[!stop] >= '0' && json.[!stop] <= '9'
      do
        incr stop
      done;
      if !stop = start then None
      else int_of_string_opt (String.sub json start (!stop - start))

type pull_request = { number : int; url : string }

let pull_request_from_view_output output =
  match
    ( json_int_field output "number",
      json_string_field output "url",
      json_string_field output "state" )
  with
  | Some number, Some url, Some "OPEN" -> Some { number; url }
  | _ -> None

let repo_search_order_from_output output =
  match json_string_field output "nameWithOwner" with
  | None -> None
  | Some own -> (
      (* parent nameWithOwner follows the first occurrence *)
      let needle = "\"nameWithOwner\":\"" in
      match find_sub_from output needle 0 with
      | None -> Some [ own ]
      | Some first -> (
          match
            find_sub_from output needle (first + String.length needle)
          with
          | Some second -> (
              let start = second + String.length needle in
              match find_sub_from output "\"" start with
              | Some j ->
                  Some [ String.sub output start (j - start); own ]
              | None -> Some [ own ])
          | None -> Some [ own ]))

let branch_diff_stats runner =
  let git args = "git" :: "-c" :: "safe.bareRepository=explicit" :: args in
  let ok argv =
    match run_fake runner ~profile:None argv with
    | Some r when r.exit_code = 0 -> Some (trim r.stdout)
    | _ -> None
  in
  match ok (git [ "rev-parse"; "--git-dir" ]) with
  | None -> None
  | Some _ -> (
      match ok (git [ "remote" ]) with
      | None -> None
      | Some remote -> (
          let remote = List.hd (split_char '\n' remote) in
          match
            ok
              (git
                 [ "symbolic-ref"; "--quiet";
                   "refs/remotes/" ^ remote ^ "/HEAD" ])
          with
          | None -> None
          | Some default_ref -> (
              match
                ok (git [ "rev-parse"; "--verify"; "--quiet"; default_ref ])
              with
              | None -> None
              | Some _ -> (
                  match ok (git [ "merge-base"; "HEAD"; default_ref ]) with
                  | None -> None
                  | Some base -> (
                      match
                        ok (git [ "diff"; "--numstat"; base ^ "..HEAD" ])
                      with
                      | None -> None
                      | Some numstat ->
                          let additions = ref 0 and deletions = ref 0 in
                          List.iter
                            (fun line ->
                              match split_char '\t' line with
                              | a :: d :: _ ->
                                  additions :=
                                    !additions
                                    + Option.value
                                        (int_of_string_opt a) ~default:0;
                                  deletions :=
                                    !deletions
                                    + Option.value
                                        (int_of_string_opt d) ~default:0
                              | _ -> ())
                            (split_char '\n' numstat);
                          Some (!additions, !deletions))))))

type pr_lookup = Daemon_default | Profile of string | Stalled_policy

let open_pull_request runner lookup =
  match lookup with
  | Stalled_policy ->
      (* Policy read never answers: no gh, no fallback. *)
      runner.seen <-
        runner.seen @ [ ([ "config-requirements-read" ], None) ];
      None
  | Daemon_default | Profile _ ->
      let profile =
        match lookup with Profile p -> Some p | _ -> None
      in
      let gh args = "gh" :: args in
      let view =
        run_fake runner ~profile
          (gh [ "pr"; "view"; "--json"; "number,url,state" ])
      in
      match view with
      | Some r when r.exit_code = 0 -> (
          match pull_request_from_view_output r.stdout with
          | Some pr -> Some pr
          | None -> None)
      | _ -> (
          let git args =
            "git" :: "-c" :: "safe.bareRepository=explicit" :: args
          in
          match run_fake runner ~profile:None (git [ "rev-parse"; "HEAD" ]) with
          | Some head when head.exit_code = 0 -> (
              let sha = trim head.stdout in
              match
                run_fake runner ~profile
                  (gh [ "repo"; "view"; "--json"; "nameWithOwner,parent" ])
              with
              | Some repo when repo.exit_code = 0 -> (
                  match repo_search_order_from_output repo.stdout with
                  | Some (first_repo :: _) -> (
                      match
                        run_fake runner ~profile
                          (gh
                             [ "api"; "-H";
                               "Accept: application/vnd.github+json";
                               "repos/" ^ first_repo ^ "/commits/" ^ sha
                               ^ "/pulls" ])
                      with
                      | Some r when r.exit_code = 0 -> (
                          match
                            ( json_int_field r.stdout "number",
                              json_string_field r.stdout "html_url",
                              json_string_field r.stdout "state" )
                          with
                          | Some number, Some url, Some "open" ->
                              Some { number; url }
                          | _ -> None)
                      | _ -> None)
                  | _ -> None)
              | _ -> None)
          | _ -> None)

(* ---------- git_action_directives ---------- *)

type git_action =
  | Stage of string
  | Commit of string
  | Create_branch of string * string
  | Push of string * string
  | Create_pr of string * string * string option * bool

type directive = {
  name : string;
  attributes : (string * string) list;
  raw_length : int;
}

let is_name_byte c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9') || c = '_' || c = '-'

(* Parse ::name{key=value ...} at the start of [source].
   [backslash] selects quote escaping for code comments;
   git receipts keep backslashes literal. *)
let parse_directive ~backslash source =
  let n = String.length source in
  let colons = ref 0 in
  while !colons < n && source.[!colons] = ':' do incr colons done;
  if !colons < 1 || !colons > 3 then None
  else
    let i = ref !colons in
    let name_start = !i in
    while !i < n && is_name_byte source.[!i] do incr i done;
    let name = String.sub source name_start (!i - name_start) in
    if name = "" || not (source.[name_start] >= 'a'
                         && source.[name_start] <= 'z'
                         || source.[name_start] >= 'A'
                            && source.[name_start] <= 'Z')
    then None
    else if !i >= n || source.[!i] <> '{' then None
    else (
      incr i;
      let attributes = ref [] in
      let ok = ref true in
      let finished = ref false in
      while !ok && not !finished do
        while !i < n && (source.[!i] = ' ' || source.[!i] = '\t') do
          incr i
        done;
        if !i < n && source.[!i] = '}' then (
          incr i;
          finished := true)
        else if !i >= n then ok := false
        else
          let key_start = !i in
          while !i < n && is_name_byte source.[!i] do incr i done;
          let key = String.sub source key_start (!i - key_start) in
          if key = "" || List.mem_assoc key !attributes then ok := false
          else (
            while !i < n && (source.[!i] = ' ' || source.[!i] = '\t') do
              incr i
            done;
            if !i >= n || source.[!i] <> '=' then ok := false
            else (
              incr i;
              while !i < n && (source.[!i] = ' ' || source.[!i] = '\t')
              do
                incr i
              done;
              if !i < n && (source.[!i] = '"' || source.[!i] = '\'') then
                let delim = source.[!i] in
                incr i;
                let buf = Buffer.create 32 in
                let closed = ref false in
                while !i < n && not !closed do
                  let c = source.[!i] in
                  if c = delim then (closed := true; incr i)
                  else if c = '\n' || c = '\r' then (
                    ok := false;
                    closed := true)
                  else if c = '\\' && backslash && !i + 1 < n
                          && source.[!i + 1] = delim
                  then (
                    Buffer.add_char buf delim;
                    i := !i + 2)
                  else (Buffer.add_char buf c; incr i)
                done;
                if not !closed then ok := false
                else attributes := (key, Buffer.contents buf) :: !attributes
              else
                let value_start = !i in
                while
                  !i < n
                  && not
                       (List.mem source.[!i]
                          [ ' '; '\t'; '}'; '\n'; '\r' ])
                do
                  incr i
                done;
                if !i = value_start then ok := false
                else
                  attributes :=
                    (key, String.sub source value_start (!i - value_start))
                    :: !attributes))
      done;
      if !ok && !finished then
        Some { name; attributes = List.rev !attributes; raw_length = !i }
      else None)

let parse_git_action directive =
  let get k = List.assoc_opt k directive.attributes in
  match (directive.name, get "cwd") with
  | _, None -> None
  | "git-stage", Some cwd -> Some (Stage cwd)
  | "git-commit", Some cwd -> Some (Commit cwd)
  | "git-create-branch", Some cwd ->
      Option.map (fun branch -> Create_branch (cwd, branch)) (get "branch")
  | "git-push", Some cwd ->
      Option.map (fun branch -> Push (cwd, branch)) (get "branch")
  | "git-create-pr", Some cwd ->
      Option.map
        (fun branch ->
          Create_pr (cwd, branch, get "url", get "isDraft" = Some "true"))
        (get "branch")
  | _ -> None

let strip_line_directives line =
  let visible = Buffer.create (String.length line) in
  let actions = ref [] in
  let rec go remaining =
    match find_sub_from remaining "::git-" 0 with
    | None -> Buffer.add_string visible remaining
    | Some start ->
        Buffer.add_string visible (String.sub remaining 0 start);
        let source =
          String.sub remaining start (String.length remaining - start)
        in
        (match parse_directive ~backslash:false source with
         | Some directive ->
             (match parse_git_action directive with
              | Some action -> actions := action :: !actions
              | None -> ());
             go
               (String.sub source directive.raw_length
                  (String.length source - directive.raw_length))
         | None -> (
             match find_sub_from source "{" 0 with
             | Some brace -> (
                 let after =
                   String.sub source (brace + 1)
                     (String.length source - brace - 1)
                 in
                 match find_sub_from after "}" 0 with
                 | Some close ->
                     go
                       (String.sub after (close + 1)
                          (String.length after - close - 1))
                 | None -> Buffer.add_string visible source)
             | None -> Buffer.add_string visible source))
  in
  go line;
  (Buffer.contents visible, List.rev !actions)

let directive_integer directive name =
  match List.assoc_opt name directive.attributes with
  | None -> None
  | Some raw ->
      let raw = trim raw in
      let raw =
        if starts_with raw "P" || starts_with raw "p" then
          String.sub raw 1 (String.length raw - 1)
        else raw
      in
      int_of_string_opt raw

let title_has_priority title =
  let t = trim title in
  String.length t >= 4 && t.[0] = '['
  && (t.[1] = 'P' || t.[1] = 'p')
  && t.[2] >= '0' && t.[2] <= '9' && t.[3] = ']'

let rewrite_code_comment_line line cwd =
  let indent_len = ref 0 in
  while
    !indent_len < String.length line
    && (line.[!indent_len] = ' ' || line.[!indent_len] = '\t')
  do
    incr indent_len
  done;
  let indent = String.sub line 0 !indent_len in
  let content =
    String.sub line !indent_len (String.length line - !indent_len)
  in
  match parse_directive ~backslash:true content with
  | Some directive when directive.name = "code-comment" -> (
      let get k = List.assoc_opt k directive.attributes in
      match (get "title", get "body", get "file") with
      | Some title, Some body, Some file ->
          let title = trim title and body = trim body in
          let file = trim file in
          if title = "" || body = "" || file = "" then None
          else
            let start =
              max 1 (Option.value (directive_integer directive "start") ~default:1)
            in
            let finish =
              max start
                (Option.value (directive_integer directive "end") ~default:start)
            in
            let title =
              if title_has_priority title then title
              else
                match directive_integer directive "priority" with
                | Some p when p >= 0 && p <= 3 ->
                    "[P" ^ string_of_int p ^ "] " ^ title
                | _ -> title
            in
            let file =
              let prefix = cwd ^ "/" in
              let f =
                if starts_with file prefix then
                  String.sub file (String.length prefix)
                    (String.length file - String.length prefix)
                else file
              in
              String.map (fun c -> if c = '\\' then '/' else c) f
            in
            let location =
              if start = finish then file ^ ":" ^ string_of_int start
              else
                file ^ ":" ^ string_of_int start ^ "-"
                ^ string_of_int finish
            in
            let suffix =
              String.sub content directive.raw_length
                (String.length content - directive.raw_length)
            in
            let suffix, actions = strip_line_directives suffix in
            Some
              ( indent ^ "- " ^ title ^ " \xe2\x80\x94 " ^ location
                ^ "\n" ^ indent ^ "  " ^ body ^ suffix,
                actions )
      | _ -> None)
  | _ -> None

let parse_assistant_markdown markdown cwd =
  let actions = ref [] in
  let visible_lines =
    List.map
      (fun line ->
        let visible, line_actions =
          match rewrite_code_comment_line line cwd with
          | Some result -> result
          | None -> strip_line_directives line
        in
        List.iter
          (fun action ->
            if not (List.mem action !actions) then
              actions := !actions @ [ action ])
          line_actions;
        if visible = line then visible
        else
          (* trim_end *)
          let j = ref (String.length visible - 1) in
          while
            !j >= 0
            && (visible.[!j] = ' ' || visible.[!j] = '\t')
          do
            decr j
          done;
          String.sub visible 0 (!j + 1))
      (split_char '\n' markdown)
  in
  let rec drop_trailing_blank = function
    | [] -> []
    | lines ->
        let last = List.nth lines (List.length lines - 1) in
        if trim last = "" then
          drop_trailing_blank
            (List.filteri (fun i _ -> i < List.length lines - 1) lines)
        else lines
  in
  (String.concat "\n" (drop_trailing_blank visible_lines), !actions)

let last_created_branch_cwd actions =
  List.rev actions
  |> List.find_map (function
       | Create_branch (cwd, _) -> Some cwd
       | _ -> None)

(* ---------- exec_command ---------- *)

let shlex_quote arg =
  if arg = "" then "''"
  else if
    String.for_all
      (fun c ->
        (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
        || (c >= '0' && c <= '9')
        || List.mem c [ '_'; '-'; '.'; '/'; ':'; '='; ','; '+'; '@' ])
      arg
  then arg
  else
    "'" ^ String.concat "'\\''" (split_char '\'' arg) ^ "'"

let escape_command args = String.concat " " (List.map shlex_quote args)

let shlex_split command =
  let n = String.length command in
  let parts = ref [] in
  let cur = Buffer.create 16 in
  let in_token = ref false in
  let i = ref 0 in
  let ok = ref true in
  while !i < n && !ok do
    let c = command.[!i] in
    if c = ' ' || c = '\t' then (
      if !in_token then (
        parts := Buffer.contents cur :: !parts;
        Buffer.clear cur;
        in_token := false);
      incr i)
    else if c = '\'' then (
      in_token := true;
      incr i;
      let closed = ref false in
      while !i < n && not !closed do
        if command.[!i] = '\'' then (closed := true; incr i)
        else (Buffer.add_char cur command.[!i]; incr i)
      done;
      if not !closed then ok := false)
    else if c = '"' then (
      in_token := true;
      incr i;
      let closed = ref false in
      while !i < n && not !closed do
        let c = command.[!i] in
        if c = '"' then (closed := true; incr i)
        else if c = '\\' && !i + 1 < n
                && List.mem command.[!i + 1] [ '"'; '\\'; '$'; '`' ]
        then (
          Buffer.add_char cur command.[!i + 1];
          i := !i + 2)
        else (Buffer.add_char cur c; incr i)
      done;
      if not !closed then ok := false)
    else if c = '\\' && !i + 1 < n then (
      in_token := true;
      Buffer.add_char cur command.[!i + 1];
      i := !i + 2)
    else (
      in_token := true;
      Buffer.add_char cur c;
      incr i)
  done;
  if not !ok then None
  else (
    if !in_token then parts := Buffer.contents cur :: !parts;
    Some (List.rev !parts))

let strip_bash_lc_and_escape args =
  match args with
  | [ shell; flag; script ]
    when (flag = "-lc" || flag = "-c")
         && (let base =
               match String.rindex_opt shell '/' with
               | Some i ->
                   String.sub shell (i + 1) (String.length shell - i - 1)
               | None -> shell
             in
             List.mem base [ "bash"; "zsh"; "sh" ]) ->
      script
  | _ -> escape_command args

let split_command_string command =
  match shlex_split command with
  | None -> [ command ]
  | Some parts ->
      let round_trip = escape_command parts in
      if round_trip = command
         || (not (contains command ":\\")
             && shlex_split round_trip = Some parts)
      then parts
      else [ command ]

(* ---------- external_editor ---------- *)

type editor_error = Missing_editor | Parse_failed | Empty_command

let resolve_editor_command ~visual ~editor =
  match (visual, editor) with
  | None, None -> Error Missing_editor
  | Some raw, _ | None, Some raw -> (
      match shlex_split raw with
      | None -> Error Parse_failed
      | Some [] -> Error Empty_command
      | Some parts -> Ok parts)

(* Mock-IO run: the editor script effect transforms the
   seeded temp file contents. *)
let run_editor ~seed ~command ~effect =
  if command = [] then Error "editor command is empty"
  else Ok (effect seed)

(* ---------- npm_registry ---------- *)

type npm_package = {
  latest_dist_tag : string option;
  versions : (string * (string option * string option) option) list;
}

let ensure_version_ready package version =
  let version = trim version in
  match package.latest_dist_tag with
  | None -> Error "npm package is missing latest dist-tag"
  | Some latest when latest <> version ->
      Error
        ("npm latest dist-tag points to " ^ latest
         ^ ", expected GitHub release " ^ version)
  | Some _ -> (
      match List.assoc_opt version package.versions with
      | None -> Error ("npm package version " ^ version ^ " is missing")
      | Some None ->
          Error ("npm package version " ^ version ^ " is missing dist metadata")
      | Some (Some (tarball, integrity)) ->
          if tarball = None || tarball = Some "" then
            Error
              ("npm package version " ^ version ^ " is missing dist.tarball")
          else if integrity = None || integrity = Some "" then
            Error
              ("npm package version " ^ version
               ^ " is missing dist.integrity")
          else Ok ())
