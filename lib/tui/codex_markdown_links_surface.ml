(* Markdown local-link + entry-point surface: location suffix
   parsing, sidebar/bare file links, display path shortening,
   viewport/agent rendering entry points and md-fence table
   unwrapping.
   Upstream: markdown_render/local_links.rs (18) and
   markdown.rs (15) non-test residual bodies at 52baeae.
   The markdown renderer itself is a host hook; link parsing
   and fence unwrapping follow upstream exactly.
   ococ overlap: tui_message markdown shape; policy is codex. *)

let colon_location_suffix_re = ":\\d+(:\\d+)?([-–]\\d+(:\\d+)?)?$"
let hash_location_suffix_re = "^L\\d+(C\\d+)?(-L\\d+(C\\d+)?)?$"

type source_point = { point_line : int; point_column : int option }
type source_location = {
  location_start : source_point;
  location_end : source_point option;
}

let source_location_single line column =
  { location_start =
      { point_line = max 1 line;
        point_column = Option.map (max 1) column };
    location_end = None }

let is_digit c = c >= '0' && c <= '9'
let all_digits s = s <> "" && String.for_all is_digit s

let split_on_chars s chars =
  let parts = ref [] and cur = Buffer.create 8 in
  String.iter
    (fun c ->
      if List.mem c chars then begin
        parts := Buffer.contents cur :: !parts;
        Buffer.clear cur
      end
      else Buffer.add_char cur c)
    s;
  List.rev (Buffer.contents cur :: !parts)

let parse_source_location suffix =
  if String.length suffix = 0 || suffix.[0] <> ':' then None
  else
    let body = String.sub suffix 1 (String.length suffix - 1) in
    (* Split on '-' or the en-dash (3 bytes). *)
    let points =
      let rec go s acc =
        let dash =
          let rec find i =
            if i >= String.length s then None
            else if s.[i] = '-' then Some (i, 1)
            else if i + 2 < String.length s
                    && String.sub s i 3 = "–"
            then Some (i, 3)
            else find (i + 1)
          in
          find 0
        in
        match dash with
        | None -> List.rev (s :: acc)
        | Some (i, len) ->
            go
              (String.sub s (i + len) (String.length s - i - len))
              (String.sub s 0 i :: acc)
      in
      go body []
    in
    (* Rust parses coordinates as usize; overflow is a
       parse failure (None), never a crash. *)
    let parse_coord text =
      if all_digits text then
        try Some (int_of_string text) with Failure _ -> None
      else None
    in
    let parse_point point =
      match String.split_on_char ':' point with
      | [ line ] ->
          Option.map
            (fun point_line -> { point_line; point_column = None })
            (parse_coord line)
      | [ line; column ] -> (
          match (parse_coord line, parse_coord column) with
          | Some point_line, Some column ->
              Some { point_line; point_column = Some column }
          | _ -> None)
      | _ -> None
    in
    match points with
    | [ start ] ->
        Option.map
          (fun start ->
            source_location_single start.point_line start.point_column)
          (parse_point start)
    | [ start; end_ ] -> (
        match (parse_point start, parse_point end_) with
        | Some start, Some end_ ->
            let first =
              (start.point_line, Option.value start.point_column ~default:1)
            in
            let last =
              (end_.point_line, Option.value end_.point_column ~default:max_int)
            in
            if start.point_line = 0 || start.point_column = Some 0
               || end_.point_column = Some 0 || first > last
            then None
            else Some { location_start = start; location_end = Some end_ }
        | _ -> None)
    | _ -> None

type file_link = {
  link_path : string;
  link_location : source_location option;
  link_environment : string option;
}

type preview_target =
  | Preview_unknown
  | Preview_folder
  | Preview_file of source_location option

let preview_target link =
  if String.ends_with ~suffix:"/" link.link_path then Preview_folder
  else if link.link_location <> None then Preview_file link.link_location
  else Preview_unknown

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    Some (String.sub s (String.length prefix) (String.length s - String.length prefix))
  else None

let replace_all s from_ch to_ch =
  String.map (fun c -> if c = from_ch then to_ch else c) s

let normalize_local_link_path_text path_text =
  match strip_prefix ~prefix:"\\\\" path_text with
  | Some rest ->
      let rest = replace_all rest '\\' '/' in
      let rec drop_slashes s =
        if starts_with ~prefix:"/" s then
          drop_slashes (String.sub s 1 (String.length s - 1))
        else s
      in
      "//" ^ drop_slashes rest
  | None -> replace_all path_text '\\' '/'

let is_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

let is_absolute_local_link_path path_text =
  starts_with ~prefix:"/" path_text
  || (String.length path_text >= 3
      && is_alpha path_text.[0] && path_text.[1] = ':'
      && path_text.[2] = '/')

let trim_trailing_local_path_separator path_text =
  if path_text = "/" || path_text = "//" then path_text
  else if String.length path_text = 3 && is_alpha path_text.[0]
          && path_text.[1] = ':' && path_text.[2] = '/'
  then path_text
  else
    let n = ref (String.length path_text) in
    while !n > 0 && path_text.[!n - 1] = '/' do decr n done;
    String.sub path_text 0 !n

let strip_local_path_prefix path_text cwd_text =
  let path_text = trim_trailing_local_path_separator path_text in
  let cwd_text = trim_trailing_local_path_separator cwd_text in
  if path_text = cwd_text then None
  else if cwd_text = "/" || cwd_text = "//" then
    strip_prefix ~prefix:"/" path_text
  else
    Option.bind (strip_prefix ~prefix:cwd_text path_text)
      (strip_prefix ~prefix:"/")

let display_local_link_path path_text cwd =
  let path_text = normalize_local_link_path_text path_text in
  if not (is_absolute_local_link_path path_text) then path_text
  else
    match cwd with
    | Some cwd -> (
        let cwd_text = normalize_local_link_path_text cwd in
        match strip_local_path_prefix path_text cwd_text with
        | Some stripped -> stripped
        | None -> path_text)
    | None -> path_text

(* Hash fragment L12 / L12C3-L14C9 -> colon suffix :12:3-14:9 *)
let normalize_hash_location_suffix_fragment fragment =
  let parse_point point =
    match strip_prefix ~prefix:"L" point with
    | None -> None
    | Some rest -> (
        match String.index_opt rest 'C' with
        | Some i ->
            let line = String.sub rest 0 i in
            let column =
              String.sub rest (i + 1) (String.length rest - i - 1)
            in
            if all_digits line && all_digits column then
              Some (line, Some column)
            else None
        | None ->
            if all_digits rest then Some (rest, None) else None)
  in
  let start, end_ =
    match String.index_opt fragment '-' with
    | Some i ->
        ( String.sub fragment 0 i,
          Some
            (String.sub fragment (i + 1)
               (String.length fragment - i - 1)) )
    | None -> (fragment, None)
  in
  match parse_point start with
  | None -> None
  | Some (line, column) ->
      let base =
        ":" ^ line
        ^ Option.fold ~none:"" ~some:(fun c -> ":" ^ c) column
      in
      (match end_ with
       | None -> Some base
       | Some end_ -> (
           match parse_point end_ with
           | None -> None
           | Some (line, column) ->
               Some
                 (base ^ "-" ^ line
                  ^ Option.fold ~none:"" ~some:(fun c -> ":" ^ c) column)))

let extract_colon_location_suffix path_text =
  (* :line[:col][-line[:col]] anchored at end; the colon must
     not be a Windows drive colon (digit follows, so safe). *)
  let n = String.length path_text in
  let rec find_colon i =
    if i >= n then None
    else if path_text.[i] = ':' then
      let suffix = String.sub path_text i (n - i) in
      if parse_source_location suffix <> None
         || (let body =
               String.sub suffix 1 (String.length suffix - 1)
             in
             (* A full range-shaped suffix that fails
                validation (reversed/zero/overflow) is
                still the location suffix: scanning to a
                later colon would resurrect it as a
                different valid range. *)
             match split_on_chars body [ '-' ] with
             | [ p1; p2 ] ->
                 let point_ok p =
                   match String.split_on_char ':' p with
                   | [ l ] -> all_digits l
                   | [ l; c ] -> all_digits l && all_digits c
                   | _ -> false
                 in
                 point_ok p1 && point_ok p2
             | _ -> false)
         || (let body = String.sub suffix 1 (String.length suffix - 1) in
             (* single point incl. zero line still matches regex *)
             match split_on_chars body [ '-' ] with
             | [ p ] ->
                 (match String.split_on_char ':' p with
                  | [ l ] -> all_digits l
                  | [ l; c ] -> all_digits l && all_digits c
                  | _ -> false)
             | _ -> false)
      then Some suffix
      else find_colon (i + 1)
    else find_colon (i + 1)
  in
  (* Prefer the leftmost colon that forms a full suffix, but a
     range suffix contains no extra colon before its dash part
     beyond line:col; scanning left-to-right with full-match
     validation mirrors the regex find. *)
  find_colon 0

let has_unparsed_range path =
  let tail =
    let rec last_sep i =
      if i < 0 then 0
      else if path.[i] = '.' || path.[i] = '/' || path.[i] = '\\' then
        i + 1
      else last_sep (i - 1)
    in
    let start = last_sep (String.length path - 1) in
    String.sub path start (String.length path - start)
  in
  let tail =
    match String.rindex_opt tail '#' with
    | Some i -> String.sub tail i (String.length tail - i)
    | None -> tail
  in
  let points = split_on_chars tail [ '-' ] in
  (* points after the first (skip(1) from the right in Rust
     checks every segment except the last). *)
  let check point =
    extract_colon_location_suffix point <> None
    || (match strip_prefix ~prefix:"#" point with
        | Some fragment ->
            normalize_hash_location_suffix_fragment fragment <> None
        | None -> false)
  in
  match List.rev points with
  | [] | [ _ ] -> false
  | _ :: rest -> List.exists check rest

let percent_decode s =
  let hex c =
    if is_digit c then Char.code c - Char.code '0'
    else if c >= 'a' && c <= 'f' then Char.code c - Char.code 'a' + 10
    else if c >= 'A' && c <= 'F' then Char.code c - Char.code 'A' + 10
    else -1
  in
  let buf = Buffer.create (String.length s) in
  let rec go i =
    if i < String.length s then
      if s.[i] = '%' && i + 2 < String.length s
         && hex s.[i + 1] >= 0 && hex s.[i + 2] >= 0
      then begin
        Buffer.add_char buf
          (Char.chr (hex s.[i + 1] * 16 + hex s.[i + 2]));
        go (i + 3)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

let parse_local_link_target dest_url ~for_navigation ~file_url_path =
  if starts_with ~prefix:"file://" dest_url then
    (* Host parses the URL; fragment is the hash location. *)
    match file_url_path dest_url with
    | None -> None
    | Some (path_text, fragment) ->
        let location_suffix =
          Option.bind fragment normalize_hash_location_suffix_fragment
        in
        Some (path_text, location_suffix)
  else
    let path_text, location_suffix =
      match String.rindex_opt dest_url '#' with
      | Some i ->
          let candidate = String.sub dest_url 0 i in
          let fragment =
            String.sub dest_url (i + 1) (String.length dest_url - i - 1)
          in
          (match normalize_hash_location_suffix_fragment fragment with
           | Some normalized -> (candidate, Some normalized)
           | None -> (dest_url, None))
      | None -> (dest_url, None)
    in
    let path_text, location_suffix, rejected =
      if location_suffix = None then
        let path_text, location_suffix =
          match extract_colon_location_suffix path_text with
          | Some suffix ->
              ( String.sub path_text 0
                  (String.length path_text - String.length suffix),
                Some suffix )
          | None -> (path_text, None)
        in
        ( path_text, location_suffix,
          for_navigation && has_unparsed_range path_text )
      else (path_text, location_suffix, false)
    in
    if rejected then None
    else
      Some
        ( normalize_local_link_path_text (percent_decode path_text),
          location_suffix )

let is_local_path_like_link dest_url =
  starts_with ~prefix:"file://" dest_url
  || starts_with ~prefix:"/" dest_url
  || starts_with ~prefix:"~/" dest_url
  || starts_with ~prefix:"./" dest_url
  || starts_with ~prefix:"../" dest_url
  || starts_with ~prefix:"\\\\" dest_url
  || (String.length dest_url >= 3 && is_alpha dest_url.[0]
      && dest_url.[1] = ':'
      && (dest_url.[2] = '/' || dest_url.[2] = '\\'))

let render_local_link_target dest_url cwd ~file_url_path =
  Option.map
    (fun (path_text, location_suffix) ->
      display_local_link_path path_text cwd
      ^ Option.value location_suffix ~default:"")
    (parse_local_link_target dest_url ~for_navigation:false
       ~file_url_path)

let looks_like_url path =
  (* Url::parse success approximation: any scheme:... (not
     only scheme://...), so sandbox:/mailto:/https:foo are
     URLs, not local paths.  Absolute local paths (incl.
     C:/...) are exempted by the caller before this test. *)
  match String.index_opt path ':' with
  | Some i when i > 0 ->
      let scheme = String.sub path 0 i in
      is_alpha scheme.[0]
      && String.for_all
           (fun c -> is_alpha c || is_digit c || c = '+' || c = '-' || c = '.')
           scheme
  | _ -> false

let sidebar_file_link destination ~file_url_path ~file_url_has_host =
  if String.length destination > 8192
     || String.contains destination '?'
  then None
  else if starts_with ~prefix:"file://" destination
          && file_url_has_host destination
  then None
  else
    match
      parse_local_link_target destination ~for_navigation:true
        ~file_url_path
    with
    | None -> None
    | Some (path, location_suffix) ->
        if (String.contains destination '#' && location_suffix = None)
           || (String.ends_with ~suffix:"/" path
               && location_suffix <> None)
        then None
        else
          let location =
            match location_suffix with
            | Some suffix -> (
                match parse_source_location suffix with
                | Some loc -> Some (Some loc)
                | None -> None)
            | None -> Some None
          in
          (match location with
           | None -> None
           | Some location ->
               if path <> "" && String.length path <= 4096
                  && not (starts_with ~prefix:"~" path)
                  && not (starts_with ~prefix:"//" path)
                  && not
                       (String.exists
                          (fun c -> Char.code c < 0x20 || Char.code c = 0x7f)
                          path)
                  && (is_absolute_local_link_path path
                      || not (looks_like_url path))
               then
                 Some
                   { link_path = path; link_location = location;
                     link_environment = None }
               else None)

let local_image_path destination cwd ~file_url_path ~file_url_has_host
    ~path_is_absolute =
  match sidebar_file_link destination ~file_url_path ~file_url_has_host with
  | None -> None
  | Some link ->
      if preview_target link <> Preview_unknown
         || is_absolute_local_link_path link.link_path
            <> path_is_absolute link.link_path
      then None
      else
        let resolved =
          match cwd with
          | Some cwd -> cwd ^ "/" ^ link.link_path
          | None -> link.link_path
        in
        if path_is_absolute resolved then Some resolved else None

let bare_file_ranges text prefix ~file_url_path ~file_url_has_host =
  let prefix =
    if String.ends_with ~suffix:"\\" prefix then
      String.sub prefix 0 (String.length prefix - 1)
    else prefix
  in
  let trimmed_prefix =
    let n = ref (String.length prefix) in
    while !n > 0
          && (prefix.[!n - 1] = '*' || prefix.[!n - 1] = '_'
              || prefix.[!n - 1] = '~')
    do
      decr n
    done;
    String.sub prefix 0 !n
  in
  let at_boundary =
    if trimmed_prefix = "" then true
    else
      let ch = trimmed_prefix.[String.length trimmed_prefix - 1] in
      ch = ' ' || ch = '\t' || ch = '\n' || ch = '(' || ch = '['
      || ch = '<' || ch = '|' || ch = '>' || ch = '"' || ch = '\''
  in
  (* Tokens with byte ranges. *)
  let tokens =
    let rec go i acc =
      if i >= String.length text then List.rev acc
      else if text.[i] = ' ' || text.[i] = '\t' || text.[i] = '\n' then
        go (i + 1) acc
      else
        let j = ref i in
        while !j < String.length text
              && not
                   (text.[!j] = ' ' || text.[!j] = '\t' || text.[!j] = '\n')
        do
          incr j
        done;
        go !j ((i, String.sub text i (!j - i)) :: acc)
    in
    go 0 []
  in
  List.filter_map
    (fun (start, token) ->
      if (not at_boundary) && start = 0 then None
      else
        let token =
          let n = ref (String.length token) in
          while !n > 0
                && List.mem token.[!n - 1]
                     [ ')'; ']'; '>'; '"'; '\''; '.'; ','; ';'; ':'; '!';
                       '?' ]
          do
            decr n
          done;
          String.sub token 0 !n
        in
        if token = ""
           || not (is_digit token.[String.length token - 1])
           || not (String.contains token '-' || String.contains token '#'
                   && false)
           || not (String.contains token '-' )
           || not (String.contains token ':' || String.contains token '#')
        then None
        else
          let count ch =
            String.fold_left
              (fun a c -> if c = ch then a + 1 else a)
              0 token
          in
          let paren = ref (max 0 (count '(' - count ')')) in
          let bracket = ref (max 0 (count '[' - count ']')) in
          let i = ref 0 in
          let trimming = ref true in
          while !trimming && !i < String.length token do
            (match token.[!i] with
             | '(' ->
                 if !paren > 0 then begin decr paren; incr i end
                 else trimming := false
             | '[' ->
                 if !bracket > 0 then begin decr bracket; incr i end
                 else trimming := false
             | '<' | '"' | '\'' -> incr i
             | _ -> trimming := false)
          done;
          let candidate =
            String.sub token !i (String.length token - !i)
          in
          match
            sidebar_file_link candidate ~file_url_path ~file_url_has_host
          with
          | None -> None
          | Some link -> (
              match link.link_location with
              | Some { location_end = Some _; _ }
                when (not (String.contains link.link_path ':'
                           && starts_with ~prefix:"://" 
                                (String.sub link.link_path
                                   (String.index link.link_path ':')
                                   (String.length link.link_path
                                    - String.index link.link_path ':'))))
                     && (String.contains link.link_path '.'
                         || String.contains link.link_path '/'
                         || String.contains link.link_path '\\') ->
                  (* Range of candidate within text. *)
                  let rec find_from pos =
                    if pos + String.length candidate > String.length text
                    then None
                    else if String.sub text pos (String.length candidate)
                            = candidate
                    then Some (pos, pos + String.length candidate)
                    else find_from (pos + 1)
                  in
                  Option.map (fun range -> (range, link)) (find_from start)
              | _ -> None))
    tokens

(* ---- markdown.rs ---- *)

type copy_target =
  | Copy_code of { language : string option; content : string }
  | Copy_quote of string

type list_spacing = List_spacing_after_multiline | List_spacing_other

let trim s =
  let n = String.length s in
  let i = ref 0 and j = ref n in
  while !i < n && (s.[!i] = ' ' || s.[!i] = '\t' || s.[!i] = '\n') do
    incr i
  done;
  while !j > !i
        && (s.[!j - 1] = ' ' || s.[!j - 1] = '\t' || s.[!j - 1] = '\n')
  do
    decr j
  done;
  String.sub s !i (!j - !i)

let parse_table_segments line =
  let trimmed = trim line in
  if trimmed = "" then None
  else
    let has_outer =
      starts_with ~prefix:"|" trimmed
      || String.ends_with ~suffix:"|" trimmed
    in
    let content =
      Option.value (strip_prefix ~prefix:"|" trimmed) ~default:trimmed
    in
    let content =
      if String.ends_with ~suffix:"|" content then
        String.sub content 0 (String.length content - 1)
      else content
    in
    let segments =
      let rec go i start acc =
        if i >= String.length content then
          List.rev (String.sub content start (i - start) :: acc)
        else if content.[i] = '\\' then go (i + 2) start acc
        else if content.[i] = '|' then
          go (i + 1) (i + 1)
            (String.sub content start (i - start) :: acc)
        else go (i + 1) start acc
      in
      go 0 0 []
    in
    if (not has_outer) && List.length segments <= 1 then None
    else
      let segments = List.map trim segments in
      if segments = [] then None else Some segments

let is_table_header_line line =
  match parse_table_segments line with
  | Some segments -> List.exists (fun s -> s <> "") segments
  | None -> false

let is_table_delimiter_segment segment =
  let trimmed = trim segment in
  if trimmed = "" then false
  else
    let without_leading =
      Option.value (strip_prefix ~prefix:":" trimmed) ~default:trimmed
    in
    let without_ends =
      if String.ends_with ~suffix:":" without_leading then
        String.sub without_leading 0 (String.length without_leading - 1)
      else without_leading
    in
    String.length without_ends >= 3
    && String.for_all (fun c -> c = '-') without_ends

let is_table_delimiter_line line =
  match parse_table_segments line with
  | Some segments -> List.for_all is_table_delimiter_segment segments
  | None -> false

let strip_blockquote_prefix line =
  let rec go rest =
    let rest = trim rest in
    match strip_prefix ~prefix:">" rest with
    | None -> rest
    | Some stripped ->
        go (Option.value (strip_prefix ~prefix:" " stripped)
              ~default:stripped)
  in
  go line

let markdown_fence_contains_table content is_blockquoted_fence =
  let lines = String.split_on_char '\n' content in
  let rec go previous = function
    | [] -> false
    | line :: rest ->
        let text =
          if is_blockquoted_fence then strip_blockquote_prefix line
          else line
        in
        let trimmed = trim text in
        if trimmed = "" then go None rest
        else
          match previous with
          | Some prev
            when is_table_header_line prev
                 && not (is_table_delimiter_line prev)
                 && is_table_delimiter_line trimmed -> true
          | _ -> go (Some trimmed) rest
  in
  go None lines

let content_from_ranges source ranges =
  String.concat ""
    (List.map
       (fun (start, end_) -> String.sub source start (end_ - start))
       ranges)

type fence_kind = Fence_outside | Fence_markdown | Fence_other

type fence = {
  fence_marker : char;
  fence_len : int;
  fence_is_blockquoted : bool;
  fence_kind : fence_kind;
}

let strip_line_indent line =
  let n = ref 0 in
  while !n < String.length line && line.[!n] = ' ' do incr n done;
  let trimmed = String.sub line !n (String.length line - !n) in
  if !n < 4 && not (starts_with ~prefix:"\t" trimmed) then Some trimmed
  else None

let parse_fence_marker line =
  if line = "" then None
  else
    let first = line.[0] in
    if first <> '`' && first <> '~' then None
    else
      let len = ref 0 in
      while !len < String.length line && line.[!len] = first do
        incr len
      done;
      if !len < 3 then None else Some (first, !len)

let fence_open line =
  match strip_line_indent line with
  | None -> None
  | Some line ->
      let text = strip_blockquote_prefix line in
      Option.map
        (fun (marker, len) ->
          let info =
            let rest =
              String.sub text len (String.length text - len)
            in
            match
              List.filter (fun w -> w <> "")
                (split_on_chars rest [ ' '; '\t'; '\n' ])
            with
            | first :: _ -> first
            | [] -> ""
          in
          { fence_marker = marker; fence_len = len;
            fence_is_blockquoted =
              starts_with ~prefix:">" (trim line);
            fence_kind =
              (if String.lowercase_ascii info = "md"
                  || String.lowercase_ascii info = "markdown"
               then Fence_markdown
               else Fence_other) })
        (parse_fence_marker text)

let fence_closes fence line =
  match strip_line_indent line with
  | None -> false
  | Some line ->
      let text =
        if fence.fence_is_blockquoted then
          if not (starts_with ~prefix:">" (trim line)) then None
          else Some (strip_blockquote_prefix line)
        else Some line
      in
      (match text with
       | None -> false
       | Some text -> (
           match parse_fence_marker text with
           | Some (marker, len) ->
               marker = fence.fence_marker && len >= fence.fence_len
               && trim
                    (String.sub text len (String.length text - len))
                  = ""
           | None -> false))

type markdown_candidate_data = {
  candidate_fence : fence;
  opening_range : int * int;
  content_ranges : (int * int) list;
}

type active_fence =
  | Active_passthrough of fence
  | Active_markdown_candidate of markdown_candidate_data

let split_inclusive_newline s =
  let rec go i start acc =
    if i >= String.length s then
      List.rev
        (if start < String.length s then
           String.sub s start (String.length s - start) :: acc
         else acc)
    else if s.[i] = '\n' then
      go (i + 1) (i + 1) (String.sub s start (i + 1 - start) :: acc)
    else go (i + 1) start acc
  in
  go 0 0 []

let contains_sub s sub =
  let rec go i =
    if i + String.length sub > String.length s then false
    else if String.sub s i (String.length sub) = sub then true
    else go (i + 1)
  in
  go 0

(* Returns (normalized, source blocks (range, code content)). *)
let unwrap_markdown_fences_with_sources markdown_source
    ~extract_code_content =
  if (not (contains_sub markdown_source "```"))
     && not (contains_sub markdown_source "~~~")
  then (markdown_source, [])
  else
    let out = Buffer.create (String.length markdown_source) in
    let sources = ref [] in
    let active = ref None in
    let offset = ref 0 in
    let push_range (start, end_) =
      if end_ > start then
        Buffer.add_substring out markdown_source start (end_ - start)
    in
    List.iter
      (fun line ->
        let line_start = !offset in
        offset := !offset + String.length line;
        let line_range = (line_start, !offset) in
        match !active with
        | Some (Active_passthrough fence) ->
            active := None;
            push_range line_range;
            if not (fence_closes fence line) then
              active := Some (Active_passthrough fence)
        | Some (Active_markdown_candidate data) ->
            active := None;
            if fence_closes data.candidate_fence line then begin
              if
                markdown_fence_contains_table
                  (content_from_ranges markdown_source
                     data.content_ranges)
                  data.candidate_fence.fence_is_blockquoted
              then begin
                let start = Buffer.length out in
                List.iter push_range data.content_ranges;
                let fenced =
                  String.sub markdown_source (fst data.opening_range)
                    (snd line_range - fst data.opening_range)
                in
                match extract_code_content fenced with
                | Some content ->
                    sources :=
                      !sources
                      @ [ ((start, Buffer.length out), content) ]
                | None -> ()
              end
              else begin
                push_range data.opening_range;
                List.iter push_range data.content_ranges;
                push_range line_range
              end
            end
            else
              active :=
                Some
                  (Active_markdown_candidate
                     { data with
                       content_ranges =
                         data.content_ranges @ [ line_range ] })
        | None -> (
            match fence_open line with
            | Some fence when fence.fence_kind = Fence_markdown ->
                active :=
                  Some
                    (Active_markdown_candidate
                       { candidate_fence = fence;
                         opening_range = line_range;
                         content_ranges = [] })
            | Some fence ->
                push_range line_range;
                active := Some (Active_passthrough fence)
            | None -> push_range line_range))
      (split_inclusive_newline markdown_source);
    (match !active with
     | Some (Active_markdown_candidate data) ->
         push_range data.opening_range;
         List.iter push_range data.content_ranges
     | _ -> ());
    (Buffer.contents out, !sources)

let unwrap_markdown_fences markdown_source ~extract_code_content =
  fst
    (unwrap_markdown_fences_with_sources markdown_source
       ~extract_code_content)

let normalize_markdown_for_rendering markdown_source ~tables_enabled
    ~extract_code_content =
  if tables_enabled then
    unwrap_markdown_fences markdown_source ~extract_code_content
  else markdown_source

(* Rendering entry points: [render] is the host markdown
   renderer returning (text, width) lines. *)
type rendered_line = { line_text : string; line_width : int }

let render_markdown_for_viewport_with_list_spacing input width
    list_spacing ~render ~wrap_line =
  let width = max 1 width in
  let lines = render input (Some width) None list_spacing in
  List.concat_map
    (fun line ->
      if line.line_width <= width then [ line ]
      else wrap_line line width)
    lines

let render_markdown_for_viewport input width ~render ~wrap_line =
  render_markdown_for_viewport_with_list_spacing input width
    List_spacing_after_multiline ~render ~wrap_line

let append_markdown markdown_source width cwd lines ~render_text =
  lines @ render_text markdown_source width cwd

let append_markdown_agent markdown_source width lines ~tables_enabled
    ~extract_code_content ~render_text =
  let normalized =
    normalize_markdown_for_rendering markdown_source ~tables_enabled
      ~extract_code_content
  in
  lines @ render_text normalized width None

let render_markdown_agent_with_list_spacing markdown_source width cwd
    list_spacing ~tables_enabled ~extract_code_content
    ~rewrite_visualizations ~render_with_copy_sources =
  let rewritten, trusted = rewrite_visualizations markdown_source in
  let normalized, code_sources =
    if tables_enabled then
      unwrap_markdown_fences_with_sources rewritten
        ~extract_code_content
    else (rewritten, [])
  in
  render_with_copy_sources normalized width cwd list_spacing code_sources
    trusted

let render_markdown_agent_with_links_and_cwd markdown_source width cwd
    ~tables_enabled ~extract_code_content ~rewrite_visualizations
    ~render_with_copy_sources =
  render_markdown_agent_with_list_spacing markdown_source width cwd
    List_spacing_after_multiline ~tables_enabled ~extract_code_content
    ~rewrite_visualizations:(fun _ -> rewrite_visualizations markdown_source)
    ~render_with_copy_sources

type streaming_render = {
  pending_math_start : int option;
  last_top_level_block_start : int option;
  mutable_fence_start : int option;
  streaming_lines : rendered_line list;
}

let render_streaming_markdown_agent_with_links_and_cwd markdown_source
    width cwd list_spacing ~tables_enabled ~extract_code_content
    ~render_streaming =
  let normalized =
    normalize_markdown_for_rendering markdown_source ~tables_enabled
      ~extract_code_content
  in
  let rendered = render_streaming normalized width cwd list_spacing in
  if normalized = markdown_source then rendered
  else
    (* Map normalized boundaries back only when the normalized
       tail is still a raw-source suffix. *)
    let map_boundary boundary =
      let tail =
        String.sub normalized boundary
          (String.length normalized - boundary)
      in
      if String.ends_with ~suffix:tail markdown_source then
        Some (String.length markdown_source - String.length tail)
      else None
    in
    { rendered with
      pending_math_start =
        Option.map
          (fun b -> Option.value (map_boundary b) ~default:0)
          rendered.pending_math_start;
      last_top_level_block_start =
        Option.bind rendered.last_top_level_block_start map_boundary;
      mutable_fence_start =
        Option.map
          (fun b -> Option.value (map_boundary b) ~default:0)
          rendered.mutable_fence_start }
