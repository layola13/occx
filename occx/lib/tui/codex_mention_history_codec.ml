(* Mention history codec: body transcription (completeness
   round, declaration registry is not implementation).
   Upstream: codex-rs/tui/src/mention_codec.rs at 52baeae,
   whole file: rewrite_mention_elements, cloud/plugin/
   connector link formatting and parsing, inline cloud
   mentions, linked mention elements, history encode/decode
   (standard + cloud modes), plaintext mention boundaries,
   common-env-var gate, tool-path classification, plus the
   21 inline upstream tests as executable bool functions.
   Dependency bodies transcribed where the codec calls them:
   codex_skills::mention_sections (question-quote sections),
   task_mentions::{valid_thread_path,inert_title,
   CLOUD_THREAD_PREFIX,MAX_TASK_TITLE_CHARS},
   core-plugins is_cloud_skill_uri (+ builtin_skill_uri,
   is_valid_skill_name), plugin-materialization
   is_valid_remote_plugin_id, core-plugin-common
   PluginId::parse/validate_plugin_segment, mention_syntax
   sigils ($ tool, @ plugin text).  pulldown-cmark inline
   link / code-span scanning is represented by a source
   scanner with the same observable contract for the link
   shapes this codec accepts: inline links only, code spans
   and fenced blocks never bind, escaped openers never
   bind.  Byte offsets everywhere, as upstream.
   ococ overlap: codex_mentions popup/search surface only;
   no history codec counterpart, no replacement. *)

let tool_mention_sigil = '$'
let plugin_text_mention_sigil = '@'
let cloud_thread_prefix = "thread://cloud/"
let max_task_title_chars = 160
let question_quote_prefix = "> Re: "
let request_heading = "## My request for Codex:"

type mention_binding = { sigil : char; mention : string; path : string }

type text_element = {
  mutable byte_range_start : int;
  mutable byte_range_end : int;
  placeholder : string option;
}

type linked_mention = {
  linked_sigil : char;
  linked_mention : string;
  linked_path : string;
}

type decoded_history_text = {
  decoded_text : string;
  decoded_mentions : linked_mention list;
  linked_mention_ranges : (int * int) list;
}

type history_mention_mode = Standard | Cloud

(* ---- small string helpers (byte semantics) ---- *)

let starts_with_at s at prefix =
  let n = String.length s and m = String.length prefix in
  at >= 0 && at + m <= n && String.sub s at m = prefix

let starts_with s prefix = starts_with_at s 0 prefix

let ends_with s suffix =
  let n = String.length s and m = String.length suffix in
  m <= n && String.sub s (n - m) m = suffix

let strip_prefix s prefix =
  if starts_with s prefix then
    Some (String.sub s (String.length prefix)
            (String.length s - String.length prefix))
  else None

let find_sub_from s needle from =
  let n = String.length s and m = String.length needle in
  let rec go i =
    if i + m > n then None
    else if String.sub s i m = needle then Some i
    else go (i + 1)
  in
  if m = 0 then Some from else go (max 0 from)

let contains_sub s needle = find_sub_from s needle 0 <> None

let replace_all s needle replacement =
  if needle = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let rec go i =
      match find_sub_from s needle i with
      | None ->
          Buffer.add_substring buf s i (String.length s - i);
          Buffer.contents buf
      | Some at ->
          Buffer.add_substring buf s i (at - i);
          Buffer.add_string buf replacement;
          go (at + String.length needle)
    in
    go 0

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let split_on_char c s =
  let rec go start acc =
    match String.index_from_opt s start c with
    | None -> List.rev (String.sub s start (String.length s - start) :: acc)
    | Some i -> go (i + 1) (String.sub s start (i - start) :: acc)
  in
  go 0 []

let is_ascii_alnum c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
  || (c >= '0' && c <= '9')

let ascii_lowercase s =
  String.map
    (fun c -> if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    s

let ascii_uppercase s =
  String.map
    (fun c -> if c >= 'a' && c <= 'z' then Char.chr (Char.code c - 32) else c)
    s

(* UTF-8 codepoint at byte offset: (codepoint, byte length). *)
let utf8_decode s i =
  let n = String.length s in
  if i >= n then None
  else
    let b0 = Char.code s.[i] in
    if b0 < 0x80 then Some (b0, 1)
    else
      let cont j =
        if j < n then
          let b = Char.code s.[j] in
          if b land 0xC0 = 0x80 then Some (b land 0x3F) else None
        else None
      in
      if b0 land 0xE0 = 0xC0 then
        match cont (i + 1) with
        | Some c1 -> Some (((b0 land 0x1F) lsl 6) lor c1, 2)
        | None -> Some (b0, 1)
      else if b0 land 0xF0 = 0xE0 then
        match (cont (i + 1), cont (i + 2)) with
        | Some c1, Some c2 ->
            Some (((b0 land 0x0F) lsl 12) lor (c1 lsl 6) lor c2, 3)
        | _ -> Some (b0, 1)
      else if b0 land 0xF8 = 0xF0 then
        match (cont (i + 1), cont (i + 2), cont (i + 3)) with
        | Some c1, Some c2, Some c3 ->
            Some
              ( ((b0 land 0x07) lsl 18) lor (c1 lsl 12) lor (c2 lsl 6)
                lor c3,
                4 )
        | _ -> Some (b0, 1)
      else Some (b0, 1)

let utf8_encode buf cp =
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
    Buffer.add_char buf (Char.chr (0x80 lor (cp land 0x3F))))

(* char::is_whitespace / is_control approximations over the
   Unicode White_Space set. *)
let is_whitespace_cp cp =
  match cp with
  | 0x09 | 0x0A | 0x0B | 0x0C | 0x0D | 0x20 | 0x85 | 0xA0 | 0x1680
  | 0x2000 | 0x2001 | 0x2002 | 0x2003 | 0x2004 | 0x2005 | 0x2006
  | 0x2007 | 0x2008 | 0x2009 | 0x200A | 0x2028 | 0x2029 | 0x202F
  | 0x205F | 0x3000 ->
      true
  | _ -> false

let is_control_cp cp = cp < 0x20 || (cp >= 0x7F && cp <= 0x9F)

let substring_opt s a b =
  if a < 0 || b < a || b > String.length s then None
  else Some (String.sub s a (b - a))

(* ---- dependency bodies ---- *)

let is_mention_name_char byte =
  let c = Char.chr byte in
  is_ascii_alnum c || c = '_' || c = '-'

let is_mention_name_char_char cp =
  cp < 128 && is_mention_name_char cp

let is_common_env_var name =
  match ascii_uppercase name with
  | "PATH" | "HOME" | "USER" | "SHELL" | "PWD" | "TMPDIR" | "TEMP"
  | "TMP" | "LANG" | "TERM" | "XDG_CONFIG_HOME" ->
      true
  | _ -> false

let is_valid_remote_plugin_id plugin_id =
  plugin_id <> ""
  && String.for_all
       (fun c -> is_ascii_alnum c || c = '-' || c = '_' || c = '~')
       plugin_id

let validate_plugin_segment segment kind =
  let allow_dots = kind = "plugin name" in
  if segment = "" then Error (Printf.sprintf "invalid %s: must not be empty" kind)
  else if allow_dots && (segment = "." || segment = "..") then
    Error (Printf.sprintf "invalid %s: path traversal is not allowed" kind)
  else if
    allow_dots
    && (starts_with segment "." || ends_with segment "."
       || contains_sub segment "..")
  then
    Error
      (Printf.sprintf "invalid %s: dots must separate non-empty name segments"
         kind)
  else if
    not
      (String.for_all
         (fun c ->
           is_ascii_alnum c || c = '-' || c = '_' || (allow_dots && c = '.'))
         segment)
  then
    let allowed =
      if allow_dots then "ASCII letters, digits, `.`, `_`, and `-`"
      else "ASCII letters, digits, `_`, and `-`"
    in
    Error (Printf.sprintf "invalid %s: only %s are allowed" kind allowed)
  else Ok ()

type plugin_id = { plugin_name : string; marketplace_name : string }

let plugin_id_new plugin_name marketplace_name =
  match validate_plugin_segment plugin_name "plugin name" with
  | Error e -> Error e
  | Ok () -> (
      match validate_plugin_segment marketplace_name "marketplace name" with
      | Error e -> Error e
      | Ok () -> Ok { plugin_name; marketplace_name })

let plugin_id_parse plugin_key =
  match String.rindex_opt plugin_key '@' with
  | None ->
      Error
        (Printf.sprintf
           "invalid plugin key `%s`; expected <plugin>@<marketplace>"
           plugin_key)
  | Some at ->
      let plugin_name = String.sub plugin_key 0 at in
      let marketplace_name =
        String.sub plugin_key (at + 1) (String.length plugin_key - at - 1)
      in
      if plugin_name = "" || marketplace_name = "" then
        Error
          (Printf.sprintf
             "invalid plugin key `%s`; expected <plugin>@<marketplace>"
             plugin_key)
      else
        match plugin_id_new plugin_name marketplace_name with
        | Ok id -> Ok id
        | Error message -> Error (Printf.sprintf "%s in `%s`" message plugin_key)

let plugin_id_as_key id = id.plugin_name ^ "@" ^ id.marketplace_name

let is_valid_skill_name name =
  String.length name <= 64
  && List.for_all
       (fun part ->
         part <> ""
         && String.for_all
              (fun c -> (c >= 'a' && c <= 'z') || (c >= '0' && c <= '9'))
              part)
       (split_on_char '-' name)

let builtin_skill_uri id name =
  match strip_prefix id "system_" with
  | Some suffix
    when suffix <> "" && String.length id <= 256
         && String.for_all
              (fun c -> is_ascii_alnum c || c = '_' || c = '-')
              id
         && is_valid_skill_name name ->
      Some (Printf.sprintf "skill://system/%s/%s" id name)
  | _ -> None

(* is_cloud_skill_uri: skill:// URI, <=1024 bytes, no
   whitespace/control/<>()/backslash, canonical URL with no
   query/fragment/userinfo/port; host system (builtin
   id/name), user (2 path segments), or a remote plugin id
   with plugin_/Plugin_/plugins_/plugins~Plugin_ prefix
   (1 path segment). *)
let is_cloud_skill_uri uri =
  if not (starts_with uri "skill://") then false
  else if String.length uri > 1024 then false
  else
    let rec bad_chars i =
      match utf8_decode uri i with
      | None -> false
      | Some (cp, len) ->
          is_whitespace_cp cp || is_control_cp cp
          || cp = Char.code '<' || cp = Char.code '>'
          || cp = Char.code '(' || cp = Char.code ')'
          || cp = Char.code '\\'
          || bad_chars (i + len)
    in
    if bad_chars 0 then false
    else
      let rest = String.sub uri 8 (String.length uri - 8) in
      if contains_sub rest "?" || contains_sub rest "#" then false
      else
        match String.index_opt rest '/' with
        | None -> false
        | Some slash ->
            let host = String.sub rest 0 slash in
            let path =
              String.sub rest slash (String.length rest - slash)
            in
            if
              host = "" || contains_sub host "@" || contains_sub host ":"
              || host <> ascii_lowercase host
            then false
            else
              let segments =
                match split_on_char '/' path with
                | "" :: segs -> segs
                | segs -> segs
              in
              if
                List.exists
                  (fun seg -> seg = "" || seg = "." || seg = "..")
                  segments
              then false
              else if host = "system" then
                match segments with
                | [ id; name ] -> builtin_skill_uri id name = Some uri
                | _ -> false
              else
                let count =
                  if host = "user" then Some 2
                  else if
                    is_valid_remote_plugin_id host
                    && List.exists
                         (fun prefix ->
                           match strip_prefix host prefix with
                           | Some id -> id <> ""
                           | None -> false)
                         [ "plugin_"; "Plugin_"; "plugins_";
                           "plugins~Plugin_" ]
                  then Some 1
                  else None
                in
                (match count with
                 | Some count -> List.length segments = count
                 | None -> false)

let valid_thread_path path =
  let thread_id =
    match strip_prefix path cloud_thread_prefix with
    | Some id -> Some id
    | None -> strip_prefix path "thread://"
  in
  match thread_id with
  | Some id
    when id <> "" && String.length id <= 64
         && String.for_all
              (fun c -> is_ascii_alnum c || c = '_' || c = '-')
              id ->
      Some id
  | _ -> None

let inert_title title =
  title
  |> (fun t -> replace_all t "$" "\xef\xbc\x84")
  |> (fun t ->
       replace_all t request_heading
         "## My request for Codex\xef\xbc\x9a")
  |> (fun t -> replace_all t "[@" "\xef\xbc\xbb@")
  |> fun t -> replace_all t "](" "]\xef\xbc\x88"

(* mention_sections: editable stretches outside generated
   question quotes ("> Re: " at a line start, quote lines
   continue while they start with "> " or are ">"). *)
let mention_sections text =
  let n = String.length text in
  let occurrences =
    let rec go from acc =
      match find_sub_from text question_quote_prefix from with
      | None -> List.rev acc
      | Some at -> go (at + 1) (at :: acc)
    in
    go 0 []
  in
  let quote_end at =
    let rec lines pos =
      if pos >= n then pos
      else
        let line_end =
          match String.index_from_opt text pos '\n' with
          | Some i -> i + 1
          | None -> n
        in
        let line = String.sub text pos (line_end - pos) in
        let trimmed_end =
          let rec strip i =
            if i > 0 && (line.[i - 1] = '\n' || line.[i - 1] = '\r'
                         || line.[i - 1] = ' ' || line.[i - 1] = '\t')
            then strip (i - 1)
            else i
          in
          String.sub line 0 (strip (String.length line))
        in
        if starts_with line "> " || trimmed_end = ">" then lines line_end
        else pos
    in
    lines at
  in
  let start = ref 0 in
  let sections = ref [] in
  List.iter
    (fun at ->
      if at >= !start && (at = 0 || text.[at - 1] = '\n') then (
        let section = (!start, at) in
        start := quote_end at;
        if fst section < snd section then sections := section :: !sections))
    occurrences;
  if !start < n then sections := (!start, n) :: !sections;
  List.rev !sections

let mention_position text =
  let sections = ref (mention_sections text) in
  fun at ->
    let rec drop () =
      match !sections with
      | (_, e) :: rest when e <= at ->
          sections := rest;
          drop ()
      | _ -> ()
    in
    drop ();
    match !sections with
    | (s, e) :: _ -> s <= at && at < e
    | [] -> false

(* ---- codec body ---- *)

let rewrite_mention_elements original text_elements bindings render =
  let encoded = Buffer.create (String.length original) in
  let ordered = ref bindings in
  let offset = ref 0 in
  List.iter
    (fun element ->
      let range_start = element.byte_range_start in
      let range_end = element.byte_range_end in
      match
        ( substring_opt original !offset range_start,
          substring_opt original range_start range_end )
      with
      | Some prefix, Some value ->
          Buffer.add_string encoded prefix;
          let start = Buffer.length encoded in
          let placeholder =
            match element.placeholder with Some p -> p | None -> value
          in
          let replacement =
            match !ordered with
            | binding :: rest
              when String.length placeholder > 0
                   && placeholder.[0] = binding.sigil
                   && String.sub placeholder 1
                        (String.length placeholder - 1)
                      = binding.mention ->
                ordered := rest;
                render binding range_start
            | _ -> None
          in
          (match replacement with
           | Some replacement -> Buffer.add_string encoded replacement
           | None -> Buffer.add_string encoded value);
          element.byte_range_start <- start;
          element.byte_range_end <- Buffer.length encoded;
          offset := range_end
      | _ -> ())
    text_elements;
  if !offset <= String.length original then
    Buffer.add_substring encoded original !offset
      (String.length original - !offset);
  Buffer.contents encoded

let cloud_skill_mention_name name =
  let all_name_chars =
    let rec go i =
      i >= String.length name
      || (is_mention_name_char (Char.code name.[i]) && go (i + 1))
    in
    go 0
  in
  if all_name_chars then name
  else
    let buf = Buffer.create (String.length name) in
    let rec go i =
      match utf8_decode name i with
      | None -> ()
      | Some (cp, len) ->
          if is_mention_name_char_char cp then
            Buffer.add_substring buf name i len
          else Buffer.add_char buf '-';
          go (i + len)
    in
    go 0;
    let alias = Buffer.contents buf in
    let rec trim_dashes s =
      let s =
        if starts_with s "-" then String.sub s 1 (String.length s - 1)
        else s
      in
      if ends_with s "-" && s <> "" then
        trim_dashes (String.sub s 0 (String.length s - 1))
      else s
    in
    match trim_dashes alias with
    | "" -> "skill"
    | alias when is_common_env_var alias -> "skill-" ^ alias
    | alias -> alias

let format_cloud_skill_link binding =
  if binding.sigil <> tool_mention_sigil
     || not (is_cloud_skill_uri binding.path)
  then None
  else
    let label =
      if is_common_env_var binding.mention then "skill-" ^ binding.mention
      else binding.mention
    in
    Some (Printf.sprintf "[$%s](%s)" label binding.path)

let plugin_link_name name =
  if is_common_env_var name then "plugin-" ^ name else name

let plugin_mention_target path =
  match strip_prefix path "plugin://" with
  | None -> None
  | Some target ->
      let id =
        match String.index_opt target '?' with
        | Some i -> String.sub target 0 i
        | None -> target
      in
      if id = "" then None else Some id

let is_cloud_plugin_mention_path path =
  match plugin_mention_target path with
  | Some id ->
      is_valid_remote_plugin_id id
      || (match plugin_id_parse id with Ok _ -> true | Error _ -> false)
  | None -> false

let is_connector_path path =
  match strip_prefix path "app://" with
  | Some id ->
      id <> ""
      && String.for_all
           (fun c -> is_mention_name_char (Char.code c))
           id
  | None -> false

let is_cloud_mention_path path =
  is_connector_path path || is_cloud_plugin_mention_path path
  || is_cloud_skill_uri path

let format_at_mention_link title path =
  let escaped =
    title
    |> (fun t -> replace_all t "\\" "\\\\")
    |> (fun t -> replace_all t "[" "\\[")
    |> (fun t -> replace_all t "](" "]\\(")
    |> fun t -> replace_all t "]" "\\]"
  in
  Printf.sprintf "[@%s](%s)" escaped path

let format_cloud_mention_link binding =
  if binding.sigil = tool_mention_sigil && is_connector_path binding.path
  then Some (Printf.sprintf "[$%s](%s)" binding.mention binding.path)
  else if is_cloud_skill_uri binding.path then
    format_cloud_skill_link binding
  else
    match plugin_mention_target binding.path with
    | None -> None
    | Some _ ->
        let name = plugin_link_name binding.mention in
        Some (format_at_mention_link name binding.path)

let parse_sigil_mention_link text start sigil =
  let n = String.length text in
  if start < 0 || start + 1 >= n || text.[start] <> '['
     || text.[start + 1] <> sigil
  then None
  else
    let remaining_start = start + 2 in
    let title = Buffer.create 32 in
    let depth = ref 0 in
    let rec go index count =
      if count > max_task_title_chars then None
      else
        match utf8_decode text index with
        | None -> None
        | Some (cp, len) ->
            if cp = Char.code '\\' then
              match utf8_decode text (index + len) with
              | None -> None
              | Some (_, len2) ->
                  Buffer.add_substring title text (index + len) len2;
                  go (index + len + len2) (count + 1)
            else if cp = Char.code '[' && sigil = tool_mention_sigil then (
              incr depth;
              Buffer.add_char title '[';
              go (index + len) (count + 1))
            else if cp = Char.code ']' && !depth > 0 then (
              decr depth;
              Buffer.add_char title ']';
              go (index + len) (count + 1))
            else if cp = Char.code ']' && Buffer.length title > 0 then
              let suffix_start = index + len in
              if suffix_start < n && text.[suffix_start] = '(' then
                match String.index_from_opt text (suffix_start + 1) ')' with
                | None -> None
                | Some close ->
                    let path =
                      String.sub text (suffix_start + 1)
                        (close - suffix_start - 1)
                    in
                    Some
                      ( Buffer.contents title,
                        path,
                        start + (index - remaining_start) + String.length path
                        + 5 )
              else None
            else if cp = Char.code ']' then None
            else (
              Buffer.add_substring title text index len;
              go (index + len) (count + 1))
    in
    go remaining_start 0

let parse_at_mention_link text start =
  parse_sigil_mention_link text start '@'

let parse_linked_tool_mention text start sigil =
  let n = String.length text in
  let sigil_index = start + 1 in
  if start < 0 || sigil_index >= n || text.[start] <> '['
     || text.[sigil_index] <> sigil
  then None
  else
    let name_start = sigil_index + 1 in
    if name_start >= n
       || not (is_mention_name_char (Char.code text.[name_start]))
    then None
    else
      let rec name_end i =
        if i < n && is_mention_name_char (Char.code text.[i]) then
          name_end (i + 1)
        else i
      in
      let name_end = name_end (name_start + 1) in
      if name_end >= n || text.[name_end] <> ']' then None
      else
        let rec skip_ws i =
          if i < n
             && (text.[i] = ' ' || text.[i] = '\t' || text.[i] = '\n'
                || text.[i] = '\r' || text.[i] = '\x0b' || text.[i] = '\x0c')
          then skip_ws (i + 1)
          else i
        in
        let path_start = skip_ws (name_end + 1) in
        if path_start >= n || text.[path_start] <> '(' then None
        else
          match String.index_from_opt text (path_start + 1) ')' with
          | None -> None
          | Some path_end ->
              let path =
                trim
                  (String.sub text (path_start + 1)
                     (path_end - path_start - 1))
              in
              if path = "" then None
              else
                Some
                  ( String.sub text name_start (name_end - name_start),
                    path,
                    path_end + 1 )

let parse_cloud_skill_link text start =
  match parse_linked_tool_mention text start tool_mention_sigil with
  | Some (name, path, end_) -> Some (name, path, end_)
  | None -> (
      match parse_sigil_mention_link text start tool_mention_sigil with
      | Some (name, path, end_)
        when is_cloud_skill_uri path
             && not (starts_with path "skill://user/")
             && not (starts_with path "skill://system/") ->
          Some (name, path, end_)
      | _ -> None)

(* Markdown code ranges: fenced blocks (whole lines) and
   inline code spans (backtick runs).  Inline links inside
   either never bind, mirroring pulldown-cmark events. *)
let code_ranges text =
  let n = String.length text in
  let lines =
    let rec go pos acc =
      if pos >= n then List.rev acc
      else
        let e =
          match String.index_from_opt text pos '\n' with
          | Some i -> i + 1
          | None -> n
        in
        go e ((pos, e) :: acc)
    in
    go 0 []
  in
  let fence_of_line (a, b) =
    let rec spaces i =
      if i < b && text.[i] = ' ' then spaces (i + 1) else i
    in
    let i = spaces a in
    if i - a >= 4 || i >= b then None
    else
      let c = text.[i] in
      if c <> '`' && c <> '~' then None
      else
        let rec run j = if j < b && text.[j] = c then run (j + 1) else j in
        let j = run i in
        if j - i < 3 then None else Some (c, j - i, j)
  in
  let fenced = ref [] in
  let in_fence = ref None in
  List.iter
    (fun ((a, b) as line) ->
      match !in_fence with
      | None -> (
          match fence_of_line line with
          | Some (c, len, _) ->
              in_fence := Some (c, len, a)
          | None -> ())
      | Some (c, len, start) -> (
          match fence_of_line line with
          | Some (c2, len2, after)
            when c2 = c && len2 >= len
                 && trim (String.sub text after (b - after)) = "" ->
              fenced := (start, b) :: !fenced;
              in_fence := None
          | _ -> ()))
    lines;
  (match !in_fence with
   | Some (_, _, start) -> fenced := (start, n) :: !fenced
   | None -> ());
  let in_fenced pos =
    List.exists (fun (a, b) -> a <= pos && pos < b) !fenced
  in
  let spans = ref [] in
  let rec scan i =
    if i < n then
      if text.[i] = '\\' then scan (i + 2)
      else if text.[i] = '`' && not (in_fenced i) then
        let rec run j =
          if j < n && text.[j] = '`' then run (j + 1) else j
        in
        let j = run i in
        let ticks = j - i in
        let rec find_close k =
          if k >= n then None
          else if text.[k] = '`' then
            let e = run k in
            if e - k = ticks then Some e else find_close e
          else find_close (k + 1)
        in
        (match find_close j with
         | Some e ->
             spans := (i, e) :: !spans;
             scan e
         | None -> scan j)
      else scan (i + 1)
  in
  scan 0;
  !fenced @ !spans

let in_code_ranges ranges at =
  List.exists (fun (a, b) -> a <= at && at < b) ranges

(* Inline markdown link candidates at unescaped '[' outside
   code: (start, label_end_path_end) discovered by the
   codec's own link parsers; dest must match exactly. *)
let inline_cloud_mentions text plugins_enabled =
  let may_bind = mention_position text in
  let ranges = code_ranges text in
  let n = String.length text in
  let results = ref [] in
  let rec scan i =
    if i < n then
      if text.[i] = '\\' then scan (i + 2)
      else if
        text.[i] = '[' && may_bind i && not (in_code_ranges ranges i)
        && not (i > 0 && text.[i - 1] = '!')
      then (
        let candidate =
          (* dest classification mirrors upstream branch order *)
          let try_cloud_skill () =
            match parse_cloud_skill_link text i with
            | Some (name, path, end_) when is_cloud_skill_uri path ->
                let display_name =
                  match strip_prefix name "skill-" with
                  | Some original
                    when is_common_env_var original
                         && (match
                               List.rev (split_on_char '/' path)
                             with
                             | last :: _ -> last = original
                             | [] -> false) ->
                      original
                  | _ -> name
                in
                Some
                  ( "$" ^ cloud_skill_mention_name display_name,
                    path, end_ )
            | _ -> None
          in
          let try_connector () =
            match parse_linked_tool_mention text i '$' with
            | Some (name, path, end_) when is_connector_path path ->
                Some ("$" ^ name, path, end_)
            | _ -> None
          in
          let try_plugin () =
            if not plugins_enabled then None
            else
              match parse_at_mention_link text i with
              | Some (name, path, end_)
                when is_cloud_plugin_mention_path path ->
                  Some ("@" ^ name, path, end_)
              | _ -> None
          in
          match try_cloud_skill () with
          | Some _ as r -> r
          | None -> (
              match try_connector () with
              | Some _ as r -> r
              | None -> try_plugin ())
        in
        match candidate with
        | Some (label, _path, end_) ->
            results := ((i, end_), label) :: !results;
            scan end_
        | None -> scan (i + 1))
      else scan (i + 1)
  in
  scan 0;
  List.rev !results

let linked_mention_element text (range_start, range_end) placeholder =
  match substring_opt text range_start range_end with
  | None -> None
  | Some value ->
      if placeholder = "" then None
      else
        let sigil = placeholder.[0] in
        let mention =
          String.sub placeholder 1 (String.length placeholder - 1)
        in
        let cloud_skill =
          if sigil = tool_mention_sigil && starts_with value "[" then
            match parse_cloud_skill_link value 0 with
            | Some (name, path, end_)
              when end_ = String.length value && is_cloud_skill_uri path
                   && (cloud_skill_mention_name name = mention
                      || (is_common_env_var mention
                         && strip_prefix name "skill-" = Some mention)) ->
                Some { sigil; mention; path }
            | _ -> None
          else None
        in
        (match cloud_skill with
         | Some _ as r -> r
         | None ->
             let parsed =
               match parse_at_mention_link value 0 with
               | Some (name, path, end_) ->
                   let matches =
                     if sigil = '@' && valid_thread_path path <> None then
                       name = mention
                     else if sigil = '@' || sigil = '$' then
                       is_cloud_plugin_mention_path path
                       && (name = mention || name = plugin_link_name mention)
                     else false
                   in
                   if matches then Some (path, end_) else None
               | None -> (
                   match parse_linked_tool_mention value 0 '$' with
                   | Some (name, path, end_)
                     when sigil = tool_mention_sigil && name = mention
                          && is_connector_path path ->
                       Some (path, end_)
                   | _ -> None)
             in
             (match parsed with
              | Some (path, end_) when end_ = String.length value ->
                  Some { sigil; mention; path }
              | _ -> None))

let plugin_tokens mentions =
  List.filter_map
    (fun m ->
      if is_cloud_plugin_mention_path m.linked_path then
        Some (m.linked_sigil, m.linked_mention)
      else None)
    mentions

let starts_plaintext_mention text index =
  if index = 0 then true
  else
    (* previous char *)
    let rec prev_start i =
      if i <= 0 then 0
      else if Char.code text.[i - 1] land 0xC0 = 0x80 then prev_start (i - 1)
      else i - 1
    in
    let a = prev_start index in
    match utf8_decode text a with
    | Some (cp, _) -> is_whitespace_cp cp || not (is_mention_name_char_char cp)
    | None -> false

let ends_plaintext_mention text index =
  let n = String.length text in
  if index >= n then true
  else
    let byte = text.[index] in
    let ascii_ws =
      byte = ' ' || byte = '\t' || byte = '\n' || byte = '\r'
      || byte = '\x0b' || byte = '\x0c'
    in
    ascii_ws
    || (byte = '.'
       && (index + 1 >= n
          || (let next = text.[index + 1] in
              next = ' ' || next = '\t' || next = '\n' || next = '\r'
              || next = '\x0b' || next = '\x0c'
              || (not (is_ascii_alnum next) && next <> '_' && next <> '-'))))
    || (byte <> '.' && byte <> '/' && byte <> '\\'
       && not (is_ascii_alnum byte) && byte <> '_' && byte <> '-')

let is_tool_path path =
  starts_with path "app://" || starts_with path "mcp://"
  || starts_with path "plugin://" || starts_with path "skill://"
  ||
  let base =
    let rec last_sep i acc =
      if i >= String.length path then acc
      else if path.[i] = '/' || path.[i] = '\\' then last_sep (i + 1) i
      else last_sep (i + 1) acc
    in
    match last_sep 0 (-1) with
    | -1 -> path
    | i -> String.sub path (i + 1) (String.length path - i - 1)
  in
  ascii_lowercase base = "skill.md"

let encode_history_mentions_at_elements text mentions elements mode =
  if mentions = [] || text = "" then text
  else
    let uses_span path =
      match mode with
      | Standard ->
          is_cloud_skill_uri path || is_cloud_plugin_mention_path path
      | Cloud -> is_cloud_mention_path path
    in
    let may_bind = mention_position text in
    let plugin_toks = plugin_tokens mentions in
    (* mentions_by_token: ordered queues keyed (sigil,name) *)
    let queues = ref [] in
    List.iter
      (fun m ->
        if m.linked_sigil = tool_mention_sigil
           || m.linked_sigil = plugin_text_mention_sigil
        then
          let key = (m.linked_sigil, m.linked_mention) in
          match List.assoc_opt key !queues with
          | Some q -> q := !q @ [ m.linked_path ]
          | None -> queues := (key, ref [ m.linked_path ]) :: !queues)
      mentions;
    let front key =
      match List.assoc_opt key !queues with
      | Some { contents = p :: _ } -> Some p
      | _ -> None
    in
    let pop_front key =
      match List.assoc_opt key !queues with
      | Some ({ contents = p :: rest } as q) ->
          q := rest;
          Some p
      | _ -> None
    in
    let n = String.length text in
    let out = Buffer.create n in
    let index = ref 0 in
    while !index < n do
      let i = !index in
      let byte = text.[i] in
      let handled = ref false in
      if
        (byte = tool_mention_sigil || byte = plugin_text_mention_sigil)
        && may_bind i
      then (
        let sigil = byte in
        (* element-anchored path *)
        let element =
          List.find_opt (fun e -> e.byte_range_start = i) elements
        in
        (match element with
         | Some element -> (
             match substring_opt text (i + 1) element.byte_range_end with
             | Some name -> (
                 match front (sigil, name) with
                 | Some path
                   when uses_span path
                        || List.mem (sigil, name) plugin_toks
                        || (sigil = plugin_text_mention_sigil
                           && valid_thread_path path <> None) -> (
                     match pop_front (sigil, name) with
                     | Some path ->
                         if starts_with path cloud_thread_prefix then (
                           Buffer.add_char out sigil;
                           Buffer.add_string out (inert_title name))
                         else if sigil = tool_mention_sigil then
                           Buffer.add_string out
                             (Printf.sprintf "[%c%s](%s)" sigil name path)
                         else
                           Buffer.add_string out
                             (format_at_mention_link name path);
                         index := i + 1 + String.length name;
                         handled := true
                     | None -> ())
                 | _ -> ())
             | None -> ())
         | None -> ());
        if
          (not !handled)
          && (sigil = tool_mention_sigil
             || starts_plaintext_mention text i)
        then
          let name_start = i + 1 in
          if
            name_start < n
            && is_mention_name_char (Char.code text.[name_start])
          then
            let rec name_end j =
              if j < n && is_mention_name_char (Char.code text.[j]) then
                name_end (j + 1)
              else j
            in
            let name_end = name_end (name_start + 1) in
            let name = String.sub text name_start (name_end - name_start) in
            if
              (sigil = tool_mention_sigil
              || ends_plaintext_mention text name_end)
              &&
              match front (sigil, name) with
              | Some path ->
                  valid_thread_path path = None
                  && ((not (uses_span path)
                      && not (List.mem (sigil, name) plugin_toks))
                     || (elements = [] && not (is_cloud_skill_uri path)))
              | None -> false
            then
              match pop_front (sigil, name) with
              | Some path ->
                  Buffer.add_char out '[';
                  Buffer.add_char out sigil;
                  Buffer.add_string out name;
                  Buffer.add_string out "](";
                  Buffer.add_string out path;
                  Buffer.add_char out ')';
                  index := name_end;
                  handled := true
              | None -> ());
      if not !handled then (
        match utf8_decode text i with
        | Some (_, len) ->
            Buffer.add_substring out text i len;
            index := i + len
        | None -> index := n)
    done;
    Buffer.contents out

let encode_history_mentions text mentions =
  encode_history_mentions_at_elements text mentions [] Standard

let parse_history_linked_mention text start at_mentions_enabled =
  let dollar =
    match parse_linked_tool_mention text start tool_mention_sigil with
    | Some (name, path, end_)
      when (not (is_common_env_var name) || is_cloud_mention_path path)
           && is_tool_path path ->
        Some (tool_mention_sigil, name, path, end_)
    | _ -> None
  in
  match dollar with
  | Some _ as r -> r
  | None ->
      if at_mentions_enabled then
        match
          parse_linked_tool_mention text start plugin_text_mention_sigil
        with
        | Some (name, path, end_)
          when (not (is_common_env_var name) || is_cloud_mention_path path)
               && is_tool_path path ->
            Some (plugin_text_mention_sigil, name, path, end_)
        | _ -> None
      else
        match
          parse_linked_tool_mention text start plugin_text_mention_sigil
        with
        | Some (name, path, end_)
          when (not (is_common_env_var name) || is_cloud_mention_path path)
               && starts_with path "plugin://" ->
            Some (tool_mention_sigil, name, path, end_)
        | _ -> None

let decode_history_mentions_with_at_mentions text at_mentions_enabled =
  let n = String.length text in
  let out = Buffer.create n in
  let mentions = ref [] in
  let linked_ranges = ref [] in
  let hosted_links =
    if contains_sub text "skill://" then
      List.filter_map
        (fun ((range_start, range_end), label) ->
          match
            linked_mention_element text (range_start, range_end) label
          with
          | Some binding -> Some (range_start, (range_end, binding))
          | None -> None)
        (inline_cloud_mentions text false)
    else []
  in
  let may_bind = mention_position text in
  let ranges = lazy (code_ranges text) in
  let in_code at = in_code_ranges (Lazy.force ranges) at in
  let index = ref 0 in
  while !index < n do
    let i = !index in
    if text.[i] = '[' && not (may_bind i) then (
      Buffer.add_char out '[';
      index := i + 1)
    else
      let at_link =
        if at_mentions_enabled then
          match parse_at_mention_link text i with
          | Some (name, path, end_)
            when not (starts_with path cloud_thread_prefix)
                 && (valid_thread_path path <> None
                    || (is_cloud_plugin_mention_path path
                       && not (in_code i))) ->
              Some (name, path, end_)
          | _ -> None
        else None
      in
      match at_link with
      | Some (name, path, end_) ->
          let start = Buffer.length out in
          Buffer.add_char out '@';
          Buffer.add_string out name;
          linked_ranges := (start, Buffer.length out) :: !linked_ranges;
          mentions :=
            { linked_sigil = '@'; linked_mention = name;
              linked_path = path }
            :: !mentions;
          index := end_
      | None -> (
          let history_link =
            if text.[i] = '[' then
              match parse_history_linked_mention text i at_mentions_enabled with
              | Some (sigil, name, path, end_)
                when (not
                        (starts_with path "plugin://"
                        || is_connector_path path)
                     || not (in_code i))
                     && (not (is_cloud_skill_uri path)
                        || List.mem_assoc i hosted_links) ->
                  Some (sigil, name, path, end_)
              | _ -> None
            else None
          in
          match history_link with
          | Some (sigil, name, path, end_) ->
              let start = Buffer.length out in
              Buffer.add_char out sigil;
              Buffer.add_string out name;
              linked_ranges :=
                (start, Buffer.length out) :: !linked_ranges;
              mentions :=
                { linked_sigil = sigil; linked_mention = name;
                  linked_path = path }
                :: !mentions;
              index := end_
          | None -> (
              match List.assoc_opt i hosted_links with
              | Some (end_, binding) ->
                  let start = Buffer.length out in
                  Buffer.add_char out binding.sigil;
                  Buffer.add_string out binding.mention;
                  linked_ranges :=
                    (start, Buffer.length out) :: !linked_ranges;
                  mentions :=
                    { linked_sigil = binding.sigil;
                      linked_mention = binding.mention;
                      linked_path = binding.path }
                    :: !mentions;
                  index := end_
              | None -> (
                  match utf8_decode text i with
                  | Some (_, len) ->
                      Buffer.add_substring out text i len;
                      index := i + len
                  | None -> index := n)))
  done;
  let mentions = List.rev !mentions in
  let linked_ranges = List.rev !linked_ranges in
  let plugin_toks = plugin_tokens mentions in
  let linked_mention_ranges =
    List.filter_map
      (fun (range, mention) ->
        if
          is_cloud_mention_path mention.linked_path
          || valid_thread_path mention.linked_path <> None
          || List.mem (mention.linked_sigil, mention.linked_mention)
               plugin_toks
        then Some range
        else None)
      (List.combine linked_ranges mentions)
  in
  { decoded_text = Buffer.contents out; decoded_mentions = mentions;
    linked_mention_ranges }

(* ---- upstream inline tests as executable checks ---- *)

let lm sigil mention path =
  { linked_sigil = sigil; linked_mention = mention; linked_path = path }

let parse_linked_mentions_preserves_byte_offsets_and_trims_paths () =
  let prefix = "before \xf0\x9f\xa6\x80 " in
  List.for_all
    (fun sigil ->
      let text =
        Printf.sprintf "%s[%ctool_1-name] \n\t( skill://\xe8\xb7\xaf\xe5\xbe\x84/SKILL.md ) trailing"
          prefix sigil
      in
      parse_linked_tool_mention text (String.length prefix) sigil
      = Some
          ( "tool_1-name",
            "skill://\xe8\xb7\xaf\xe5\xbe\x84/SKILL.md",
            String.length text - String.length " trailing" ))
    [ tool_mention_sigil; plugin_text_mention_sigil ]

let parse_linked_mentions_rejects_malformed_links () =
  List.for_all
    (fun text ->
      parse_linked_tool_mention text 0 tool_mention_sigil = None)
    [ "["; "[$"; "[$](app://tool)"; "[$tool.name](app://tool)";
      "[$tool(app://tool)"; "[$tool]app://tool)"; "[$tool](app://tool";
      "[$tool]()"; "[$tool]( \t )"; "[@tool](app://tool)" ]

let decode_history_mentions_restores_visible_tokens () =
  let decoded =
    decode_history_mentions_with_at_mentions
      "Use [$figma](app://figma-1), [$sample](plugin://sample@test), and [$figma](/tmp/figma/SKILL.md)."
      true
  in
  decoded.decoded_text = "Use $figma, $sample, and $figma."
  && decoded.decoded_mentions
     = [ lm '$' "figma" "app://figma-1";
         lm '$' "sample" "plugin://sample@test";
         lm '$' "figma" "/tmp/figma/SKILL.md" ]

let decode_history_mentions_restores_plugin_links_with_at_sigil () =
  let decoded =
    decode_history_mentions_with_at_mentions
      "Use [@sample](plugin://sample@test) and [$figma](app://figma-1)."
      true
  in
  decoded.decoded_text = "Use @sample and $figma."
  && decoded.decoded_mentions
     = [ lm '@' "sample" "plugin://sample@test";
         lm '$' "figma" "app://figma-1" ]

let decode_history_mentions_without_at_mentions_uses_legacy_plugin_fallback
    () =
  let decoded =
    decode_history_mentions_with_at_mentions
      "Use [@sample](plugin://sample@test) and [$figma](app://figma-1)."
      false
  in
  decoded.decoded_text = "Use $sample and $figma."
  && decoded.decoded_mentions
     = [ lm '$' "sample" "plugin://sample@test";
         lm '$' "figma" "app://figma-1" ]

let cloud_history_keeps_selected_range_next_to_text () =
  let mention = lm '@' "Team Site" "plugin://sites@custom" in
  let text = "@Team Site x@Team Site2" in
  let element =
    { byte_range_start = 12; byte_range_end = 22; placeholder = None }
  in
  let saved =
    encode_history_mentions_at_elements text [ mention ] [ element ] Cloud
  in
  saved = "@Team Site x[@Team Site](plugin://sites@custom)2"
  && decode_history_mentions_with_at_mentions saved true
     = { decoded_text = text; decoded_mentions = [ mention ];
         linked_mention_ranges = [ (12, 22) ] }

let recalled_question_links_stay_literal_and_do_not_take_the_answers_binding
    () =
  let quote = "> Re: Try [@Site](plugin://sites@custom) or $route?\n\n" in
  let text = quote ^ "$route" in
  let mention = lm '$' "route" "/tmp/route/SKILL.md" in
  let saved = encode_history_mentions text [ mention ] in
  saved = quote ^ "[$route](/tmp/route/SKILL.md)"
  &&
  let decoded = decode_history_mentions_with_at_mentions saved true in
  decoded.decoded_text = text && decoded.decoded_mentions = [ mention ]
  && inline_cloud_mentions quote true = []

let saved_account_links_in_code_remain_literal () =
  let examples =
    "`[@Team Site](plugin://sites@custom)` `[$HOME](app://connector_sites)`\n```\n[@Sites](plugin://sites@custom)\n[$sites](app://connector_sites)\n```\n"
  in
  let saved = examples ^ "[@Team Site](plugin://sites@custom)" in
  let text = examples ^ "@Team Site" in
  decode_history_mentions_with_at_mentions saved true
  = { decoded_text = text;
      decoded_mentions = [ lm '@' "Team Site" "plugin://sites@custom" ];
      linked_mention_ranges =
        [ (String.length examples, String.length text) ] }

let plugin_labels_matching_environment_variables_survive_saved_history () =
  List.for_all
    (fun (sigil, at_enabled, path) ->
      let mention = lm sigil "Path" path in
      let text = Printf.sprintf "%cPath" sigil in
      let saved = encode_history_mentions text [ mention ] in
      decode_history_mentions_with_at_mentions saved at_enabled
      = { decoded_text = text; decoded_mentions = [ mention ];
          linked_mention_ranges = [ (0, String.length text) ] })
    [ ('@', true, "plugin://plugins~Plugin_path");
      ('$', false, "plugin://plugins~Plugin_path");
      ('@', true, "plugin://path@openai-curated-remote");
      ('@', true, "plugin://path@local") ]

let decode_history_mentions_without_at_mentions_ignores_at_non_plugin_paths
    () =
  let decoded =
    decode_history_mentions_with_at_mentions "Use [@figma](app://figma-1)."
      false
  in
  decoded.decoded_text = "Use [@figma](app://figma-1)."
  && decoded.decoded_mentions = []

let decode_history_mentions_restores_at_sigil_for_tool_paths () =
  let decoded =
    decode_history_mentions_with_at_mentions "Use [@figma](app://figma-1)."
      true
  in
  decoded.decoded_text = "Use @figma."
  && decoded.decoded_mentions = [ lm '@' "figma" "app://figma-1" ]

let encode_history_mentions_links_bound_mentions_in_order () =
  encode_history_mentions "$figma then $sample then $figma then $other"
    [ lm '$' "figma" "app://figma-app";
      lm '$' "sample" "plugin://sample@test";
      lm '$' "figma" "/tmp/figma/SKILL.md" ]
  = "[$figma](app://figma-app) then [$sample](plugin://sample@test) then [$figma](/tmp/figma/SKILL.md) then $other"

let encode_history_mentions_links_dollar_mentions_after_punctuation () =
  encode_history_mentions "($figma)" [ lm '$' "figma" "app://figma" ]
  = "([$figma](app://figma))"

let encode_history_mentions_links_dollar_mentions_with_path_like_suffixes
    () =
  let mention = lm '$' "figma" "app://figma" in
  encode_history_mentions "$figma/docs" [ mention ]
  = "[$figma](app://figma)/docs"
  && encode_history_mentions "$figma.suffix" [ mention ]
     = "[$figma](app://figma).suffix"
  && encode_history_mentions "$figma\\docs" [ mention ]
     = "[$figma](app://figma)\\docs"

let encode_history_mentions_preserves_at_sigils () =
  encode_history_mentions "@figma then @sample then $other"
    [ lm '@' "figma" "/tmp/figma/SKILL.md";
      lm '@' "sample" "plugin://sample@test" ]
  = "[@figma](/tmp/figma/SKILL.md) then [@sample](plugin://sample@test) then $other"

let encode_history_mentions_links_both_sigils_for_same_name () =
  encode_history_mentions "@figma then $figma"
    [ lm '@' "figma" "plugin://figma@test"; lm '$' "figma" "app://figma" ]
  = "[@figma](plugin://figma@test) then [$figma](app://figma)"

let encode_history_mentions_does_not_let_at_token_steal_later_tool_binding
    () =
  encode_history_mentions "@figma then $figma"
    [ lm '$' "figma" "app://figma-app" ]
  = "@figma then [$figma](app://figma-app)"

let encode_history_mentions_links_at_mentions_after_unicode_whitespace () =
  encode_history_mentions "foo\xe3\x80\x80@sample"
    [ lm '@' "sample" "plugin://sample@test" ]
  = "foo\xe3\x80\x80[@sample](plugin://sample@test)"

let encode_history_mentions_links_sentence_ending_at_mentions () =
  encode_history_mentions "Please ask @figma."
    [ lm '@' "figma" "/tmp/figma/SKILL.md" ]
  = "Please ask [@figma](/tmp/figma/SKILL.md)."

let encode_history_mentions_links_parenthesized_at_mentions () =
  encode_history_mentions "Please ask (@figma)"
    [ lm '@' "figma" "plugin://figma@test" ]
  = "Please ask ([@figma](plugin://figma@test))"

let encode_history_mentions_skips_embedded_at_substrings () =
  encode_history_mentions "foo@sample.com npx @sample/pkg then @sample"
    [ lm '@' "sample" "plugin://sample@test" ]
  = "foo@sample.com npx @sample/pkg then [@sample](plugin://sample@test)"

let upstream_tests =
  [ ("parse_linked_mentions_preserves_byte_offsets_and_trims_paths",
     parse_linked_mentions_preserves_byte_offsets_and_trims_paths);
    ("parse_linked_mentions_rejects_malformed_links",
     parse_linked_mentions_rejects_malformed_links);
    ("decode_history_mentions_restores_visible_tokens",
     decode_history_mentions_restores_visible_tokens);
    ("decode_history_mentions_restores_plugin_links_with_at_sigil",
     decode_history_mentions_restores_plugin_links_with_at_sigil);
    ( "decode_history_mentions_without_at_mentions_uses_legacy_plugin_fallback",
      decode_history_mentions_without_at_mentions_uses_legacy_plugin_fallback
    );
    ("cloud_history_keeps_selected_range_next_to_text",
     cloud_history_keeps_selected_range_next_to_text);
    ( "recalled_question_links_stay_literal_and_do_not_take_the_answers_binding",
      recalled_question_links_stay_literal_and_do_not_take_the_answers_binding
    );
    ("saved_account_links_in_code_remain_literal",
     saved_account_links_in_code_remain_literal);
    ( "plugin_labels_matching_environment_variables_survive_saved_history",
      plugin_labels_matching_environment_variables_survive_saved_history );
    ( "decode_history_mentions_without_at_mentions_ignores_at_non_plugin_paths",
      decode_history_mentions_without_at_mentions_ignores_at_non_plugin_paths
    );
    ("decode_history_mentions_restores_at_sigil_for_tool_paths",
     decode_history_mentions_restores_at_sigil_for_tool_paths);
    ("encode_history_mentions_links_bound_mentions_in_order",
     encode_history_mentions_links_bound_mentions_in_order);
    ("encode_history_mentions_links_dollar_mentions_after_punctuation",
     encode_history_mentions_links_dollar_mentions_after_punctuation);
    ( "encode_history_mentions_links_dollar_mentions_with_path_like_suffixes",
      encode_history_mentions_links_dollar_mentions_with_path_like_suffixes
    );
    ("encode_history_mentions_preserves_at_sigils",
     encode_history_mentions_preserves_at_sigils);
    ("encode_history_mentions_links_both_sigils_for_same_name",
     encode_history_mentions_links_both_sigils_for_same_name);
    ( "encode_history_mentions_does_not_let_at_token_steal_later_tool_binding",
      encode_history_mentions_does_not_let_at_token_steal_later_tool_binding
    );
    ( "encode_history_mentions_links_at_mentions_after_unicode_whitespace",
      encode_history_mentions_links_at_mentions_after_unicode_whitespace );
    ("encode_history_mentions_links_sentence_ending_at_mentions",
     encode_history_mentions_links_sentence_ending_at_mentions);
    ("encode_history_mentions_links_parenthesized_at_mentions",
     encode_history_mentions_links_parenthesized_at_mentions);
    ("encode_history_mentions_skips_embedded_at_substrings",
     encode_history_mentions_skips_embedded_at_substrings) ]
