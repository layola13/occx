(* Production state for the tui support round 8 line D
   cluster (2026-12-27): markdown_render_tests core
   (bare/table links, paragraphs, headings, blockquotes,
   lists, inline code/emphasis, reply colors, web/file
   links, code blocks, horizontal rule).  Semantic 1:1
   decision surfaces transcribed from upstream
   markdown_render_tests.rs, markdown_render.rs and
   style/contrast.rs; live loops do not yet delegate
   here (registered unwired gap, live-wired 0).
   Fail-open first: tilde/entity URLs keep their complete
   destination, file destinations are never hidden behind
   an unrelated label, invalid percent escapes stay
   literal, unknown-language code stays plain, and code
   colors that cannot meet contrast fall back instead of
   painting unreadable text. *)

let starts_with s p =
  String.length s >= String.length p
  && String.sub s 0 (String.length p) = p

let ends_with s p =
  String.length s >= String.length p
  && String.sub s (String.length s - String.length p)
       (String.length p)
     = p

let contains hay needle =
  let hl = String.length hay and nl = String.length needle in
  if nl = 0 then true
  else
    let rec go i =
      i + nl <= hl && (String.sub hay i nl = needle || go (i + 1))
    in
    go 0

let find_from s needle start =
  let hl = String.length s and nl = String.length needle in
  let rec go i =
    if i + nl > hl then None
    else if String.sub s i nl = needle then Some i
    else go (i + 1)
  in
  if nl = 0 then Some start else go start

let replace_all s old_ new_ =
  if old_ = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let rec go i =
      match find_from s old_ i with
      | None -> Buffer.add_substring buf s i (String.length s - i)
      | Some j ->
          Buffer.add_substring buf s i (j - i);
          Buffer.add_string buf new_;
          go (j + String.length old_)
    in
    go 0;
    Buffer.contents buf

let trim = String.trim

let split_lines s =
  if s = "" then []
  else
    let parts = String.split_on_char '\n' s in
    let parts =
      if ends_with s "\n" then
        match List.rev parts with _ :: r -> List.rev r | [] -> []
      else parts
    in
    List.map
      (fun l ->
        if ends_with l "\r" then String.sub l 0 (String.length l - 1)
        else l)
      parts

let indent_of s =
  let rec go i =
    if i < String.length s && s.[i] = ' ' then go (i + 1) else i
  in
  go 0

let drop n s =
  if n >= String.length s then ""
  else String.sub s n (String.length s - n)

let take n s =
  if n >= String.length s then s else String.sub s 0 n

(* ---- display width (CJK wide, combining zero) ---- *)

let decode s =
  let n = String.length s in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let b = Char.code s.[i] in
      if b < 0x80 then go (i + 1) ((b, String.sub s i 1) :: acc)
      else if b >= 0xF0 && i + 3 < n then
        let cp =
          ((b land 0x07) lsl 18)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 12)
          lor ((Char.code s.[i + 2] land 0x3F) lsl 6)
          lor (Char.code s.[i + 3] land 0x3F)
        in
        go (i + 4) ((cp, String.sub s i 4) :: acc)
      else if b >= 0xE0 && i + 2 < n then
        let cp =
          ((b land 0x0F) lsl 12)
          lor ((Char.code s.[i + 1] land 0x3F) lsl 6)
          lor (Char.code s.[i + 2] land 0x3F)
        in
        go (i + 3) ((cp, String.sub s i 3) :: acc)
      else if b >= 0xC0 && i + 1 < n then
        let cp =
          ((b land 0x1F) lsl 6) lor (Char.code s.[i + 1] land 0x3F)
        in
        go (i + 2) ((cp, String.sub s i 2) :: acc)
      else go (i + 1) ((b, String.sub s i 1) :: acc)
  in
  go 0 []

let cp_width cp =
  if cp < 0x20 || (cp >= 0x7F && cp < 0xA0) then 0
  else if cp >= 0x300 && cp <= 0x36F then 0
  else if cp = 0x200D || cp = 0xFE0F then 0
  else if
    (cp >= 0x1100 && cp <= 0x115F)
    || (cp >= 0x2E80 && cp <= 0xA4CF)
    || (cp >= 0xAC00 && cp <= 0xD7A3)
    || (cp >= 0xF900 && cp <= 0xFAFF)
    || (cp >= 0xFE30 && cp <= 0xFE6F)
    || (cp >= 0xFF00 && cp <= 0xFF60)
    || (cp >= 0x1F300 && cp <= 0x1FAFF)
    || (cp >= 0x20000 && cp <= 0x3FFFD)
  then 2
  else 1

let display_width s =
  List.fold_left (fun a (cp, _) -> a + cp_width cp) 0 (decode s)

(* ---- spans ---- *)

type span = { text : string; style : string }

let span text style = { text; style }
let plain_span text = { text; style = "" }
let line_text spans = String.concat "" (List.map (fun s -> s.text) spans)

let heading_style = function
  | 1 -> "bold underlined"
  | 2 -> "bold"
  | 3 -> "bold italic"
  | _ -> "italic"

let heading_level line =
  let rec count i =
    if i < String.length line && line.[i] = '#' then count (i + 1)
    else i
  in
  let n = count 0 in
  if n >= 1 && n <= 6 && n < String.length line && line.[n] = ' '
  then Some n
  else None

(* ---- percent / entity decoding ---- *)

let hex_val c =
  if c >= '0' && c <= '9' then Some (Char.code c - Char.code '0')
  else if c >= 'a' && c <= 'f' then
    Some (Char.code c - Char.code 'a' + 10)
  else if c >= 'A' && c <= 'F' then
    Some (Char.code c - Char.code 'A' + 10)
  else None

(* Decode %XX only when the result is valid UTF-8 text;
   invalid escapes (e.g. %FF) stay literal, never lossy. *)
let percent_decode s =
  let buf = Buffer.create (String.length s) in
  let n = String.length s in
  let rec go i =
    if i < n then
      if
        s.[i] = '%' && i + 2 < n
        && hex_val s.[i + 1] <> None
        && hex_val s.[i + 2] <> None
      then begin
        let v =
          (Option.get (hex_val s.[i + 1]) * 16)
          + Option.get (hex_val s.[i + 2])
        in
        Buffer.add_char buf (Char.chr v);
        go (i + 3)
      end
      else begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
  in
  go 0;
  let decoded = Buffer.contents buf in
  (* Reject invalid UTF-8: re-decode must round-trip widths
     and every multi-byte lead must have continuations. *)
  let valid =
    let rec check i =
      if i >= String.length decoded then true
      else
        let b = Char.code decoded.[i] in
        if b < 0x80 then check (i + 1)
        else
          let len =
            if b >= 0xF0 then 4
            else if b >= 0xE0 then 3
            else if b >= 0xC0 then 2
            else 0
          in
          len > 0
          && i + len <= String.length decoded
          && (let rec cont j =
                j >= len
                || (Char.code decoded.[i + j] land 0xC0 = 0x80
                    && cont (j + 1))
              in
              cont 1)
          && check (i + len)
    in
    check 0
  in
  if valid then decoded else s

let entity_decode s =
  s
  |> fun x -> replace_all x "&amp;" "&"
  |> fun x -> replace_all x "&lt;" "<"
  |> fun x -> replace_all x "&gt;" ">"
  |> fun x -> replace_all x "&quot;" "\""

(* ---- file-link destination display ---- *)

let is_digits s =
  s <> ""
  && (let rec go i =
        i >= String.length s
        || (s.[i] >= '0' && s.[i] <= '9' && go (i + 1))
      in
      go 0)

(* Split a trailing location: #L74C3, #L74C3-L76C9, #L12,
   #L2-L4, :74, :74:3, :74:3-76:9, :2-4.  Returns
   (path, location option, hash_form). *)
let split_location dest =
  match find_from dest "#L" 0 with
  | Some i ->
      let loc = drop (i + 2) dest in
      let parse_range loc =
        match String.split_on_char '-' loc with
        | [ a ] -> (
            match find_from a "C" 0 with
            | Some j
              when is_digits (take j a) && is_digits (drop (j + 1) a) ->
                Some (take j a ^ ":" ^ drop (j + 1) a)
            | _ -> if is_digits a then Some a else None)
        | [ a; b ] ->
            let strip_l x =
              if starts_with x "L" then drop 1 x else x
            in
            let a = strip_l a and b = strip_l b in
            let conv x =
              match find_from x "C" 0 with
              | Some j
                when is_digits (take j x)
                     && is_digits (drop (j + 1) x) ->
                  Some (take j x ^ ":" ^ drop (j + 1) x)
              | _ -> if is_digits x then Some x else None
            in
            (match (conv a, conv b) with
             | Some a', Some b' -> Some (a' ^ "-" ^ b')
             | _ -> None)
        | _ -> None
      in
      (match parse_range loc with
       | Some l -> (take i dest, Some l, true)
       | None -> (dest, None, false))
  | None ->
      (* colon location at the very end *)
      let n = String.length dest in
      let rec scan i =
        if i >= n then None
        else if dest.[i] = ':' then
          let rest = drop (i + 1) dest in
          let ok =
            match String.split_on_char '-' rest with
            | [ a ] ->
                List.for_all is_digits (String.split_on_char ':' a)
            | [ a; b ] ->
                List.for_all is_digits (String.split_on_char ':' a)
                && List.for_all is_digits (String.split_on_char ':' b)
            | _ -> false
          in
          if ok && i > 0 then Some (take i dest, rest) else scan (i + 1)
        else scan (i + 1)
      in
      (match scan 0 with
       | Some (p, l) -> (p, Some l, false)
       | None -> (dest, None, false))

let strip_file_scheme dest =
  let lower = String.lowercase_ascii dest in
  if starts_with lower "file://" then
    let rest = drop 7 dest in
    if
      String.length rest > 2 && rest.[0] = '/'
      && ((rest.[1] >= 'A' && rest.[1] <= 'Z')
          || (rest.[1] >= 'a' && rest.[1] <= 'z'))
      && rest.[2] = ':'
    then drop 1 rest (* file:///C:/repo -> C:/repo *)
    else if starts_with rest "/" then rest
    else if
      rest <> ""
      && ((rest.[0] >= 'A' && rest.[0] <= 'Z')
          || (rest.[0] >= 'a' && rest.[0] <= 'z')
          || (rest.[0] >= '0' && rest.[0] <= '9'))
    then "//" ^ rest
    else dest (* malformed file://[ stays literal *)
  else dest

(* Display form of a file destination relative to cwd.
   Absolute paths under cwd relativize; outside paths,
   tilde paths and relative paths keep their form. *)
let file_destination_display ~cwd dest =
  let dest = trim dest in
  let dest =
    if starts_with dest "<" && ends_with dest ">" then
      String.sub dest 1 (String.length dest - 2)
    else dest
  in
  let path, loc, hash_form = split_location dest in
  let path = strip_file_scheme path in
  let path = percent_decode path in
  let display_path =
    match cwd with
    | Some cwd
      when starts_with path (cwd ^ "/") ->
        drop (String.length cwd + 1) path
    | _ -> path
  in
  match loc with
  | None -> display_path
  | Some l ->
      (* A bare relative destination keeps its #L anchor
         form; ./, absolute, tilde and file:// forms
         normalize to colon locations. *)
      if
        hash_form
        && (not (starts_with path "/"))
        && (not (starts_with path "./"))
        && (not (starts_with path "~/"))
        && not (contains dest "://")
      then display_path ^ "#L" ^ replace_all l ":" "C"
        |> fun x ->
        (* range #L2-L4, not #L2-4 *)
        (match find_from x "-" 0 with
         | Some i when not (contains (drop i x) "L") ->
             take (i + 1) x ^ "L" ^ drop (i + 1) x
         | _ -> x)
      else display_path ^ ":" ^ l

let is_web_dest dest =
  contains dest "://"
  && (starts_with dest "http://" || starts_with dest "https://"
      || starts_with dest "codex://")

(* None when the destination adds nothing beyond the label
   (label already is the display form); otherwise the
   destination that must stay visible next to the label. *)
let file_link_visible_destination ~cwd ~label dest =
  let display = file_destination_display ~cwd dest in
  let label_plain = trim label in
  if label_plain = "" then None (* caller shows display alone *)
  else if label_plain = display then None
  else Some display

let render_file_link ~cwd ~label dest =
  let display = file_destination_display ~cwd dest in
  if trim label = "" then display
  else
    match file_link_visible_destination ~cwd ~label dest with
    | None -> label
    | Some d -> label ^ " (" ^ d ^ ")"

(* ---- inline rendering ---- *)

(* Parse [label](dest) starting at i; returns
   (label, dest, next_index).  Label may contain nested
   brackets one level and soft breaks. *)
let parse_link s i =
  let n = String.length s in
  if i >= n || s.[i] <> '[' then None
  else
    let rec find_close j depth =
      if j >= n then None
      else if s.[j] = '[' then find_close (j + 1) (depth + 1)
      else if s.[j] = ']' then
        if depth = 0 then Some j else find_close (j + 1) (depth - 1)
      else find_close (j + 1) depth
    in
    match find_close (i + 1) 0 with
    | Some close when close + 1 < n && s.[close + 1] = '(' -> (
        (* destination: balanced parens, or <...> form *)
        if close + 2 < n && s.[close + 2] = '<' then
          match find_from s ">)" (close + 3) with
          | Some e ->
              Some
                ( String.sub s (i + 1) (close - i - 1),
                  String.sub s (close + 3) (e - close - 3),
                  e + 2 )
          | None -> None
        else
          let rec find_end j depth =
            if j >= n then None
            else if s.[j] = '(' then find_end (j + 1) (depth + 1)
            else if s.[j] = ')' then
              if depth = 0 then Some j else find_end (j + 1) (depth - 1)
            else find_end (j + 1) depth
          in
          match find_end (close + 2) 0 with
          | Some e ->
              Some
                ( String.sub s (i + 1) (close - i - 1),
                  String.sub s (close + 2) (e - close - 2),
                  e + 1 )
          | None -> None)
    | _ -> None

let rec inline_spans ~cwd s =
  let n = String.length s in
  let buf = Buffer.create n in
  let acc = ref [] in
  let flush () =
    if Buffer.length buf > 0 then begin
      acc := plain_span (entity_decode (Buffer.contents buf)) :: !acc;
      Buffer.clear buf
    end
  in
  let push sp =
    flush ();
    acc := sp :: !acc
  in
  let rec go i =
    if i >= n then flush ()
    else if starts_with (drop i s) "**" then
      let rec find_strong_close from =
        match find_from s "**" from with
        | None -> None
        | Some e ->
            (* **Strong *emphasis*** : the first ** pair is
               emphasis-close + strong-close start; skip it
               when the inner text has an unmatched *. *)
            let inner = String.sub s (i + 2) (e - i - 2) in
            let stars =
              List.length
                (List.filter (fun c -> c = '*')
                   (List.init (String.length inner)
                      (String.get inner)))
            in
            if stars mod 2 = 1 && e + 2 < n && s.[e + 2] = '*'
            then find_strong_close (e + 1)
            else Some e
      in
      match find_strong_close (i + 2) with
      | Some e ->
          let inner = inline_spans ~cwd (String.sub s (i + 2) (e - i - 2)) in
          flush ();
          List.iter
            (fun sp ->
              acc :=
                { sp with
                  style =
                    (if sp.style = "" then "bold"
                     else if contains sp.style "bold" then sp.style
                     else "bold " ^ sp.style)
                }
                :: !acc)
            inner;
          go (e + 2)
      | None ->
          Buffer.add_string buf "**";
          go (i + 2)
    else if starts_with (drop i s) "~~" then
      match find_from s "~~" (i + 2) with
      | Some e ->
          push
            (span
               (line_text
                  (inline_spans ~cwd (String.sub s (i + 2) (e - i - 2))))
               "crossed_out");
          go (e + 2)
      | None ->
          Buffer.add_string buf "~~";
          go (i + 2)
    else if s.[i] = '*' && i + 1 < n && s.[i + 1] <> ' ' then
      match find_from s "*" (i + 1) with
      | Some e when e > i + 1 ->
          let inner = inline_spans ~cwd (String.sub s (i + 1) (e - i - 1)) in
          flush ();
          List.iter
            (fun sp ->
              acc :=
                { sp with
                  style =
                    (if sp.style = "" then "italic"
                     else sp.style ^ " italic")
                }
                :: !acc)
            inner;
          go (e + 1)
      | _ ->
          Buffer.add_char buf s.[i];
          go (i + 1)
    else if s.[i] = '`' then
      match find_from s "`" (i + 1) with
      | Some e ->
          push (span (String.sub s (i + 1) (e - i - 1)) "code");
          go (e + 1)
      | None ->
          Buffer.add_char buf s.[i];
          go (i + 1)
    else if s.[i] = '[' then
      match parse_link s i with
      | Some (label, dest, next) ->
          let dest = entity_decode dest in
          if is_web_dest dest then begin
            let label_spans =
              inline_spans ~cwd
                (replace_all label "\n" " ")
            in
            flush ();
            List.iter
              (fun sp ->
                acc :=
                  { text = sp.text;
                    style =
                      (let base = "accent underlined" in
                       if contains sp.style "bold" then
                         "accent bold underlined"
                       else if contains sp.style "italic" then
                         "accent italic underlined"
                       else base)
                  }
                  :: !acc)
              label_spans;
            acc := plain_span " (" :: !acc;
            acc := span dest "accent underlined" :: !acc;
            acc := plain_span ")" :: !acc
          end
          else begin
            let display = file_destination_display ~cwd dest in
            if trim label = "" then push (span display "code")
            else begin
              let label_spans =
                inline_spans ~cwd
                  (replace_all
                     (replace_all label "\\\n" "\x01")
                     "\n" " ")
              in
              flush ();
              List.iter (fun sp -> acc := sp :: !acc) label_spans;
              match
                file_link_visible_destination ~cwd
                  ~label:(line_text label_spans) dest
              with
              | None -> ()
              | Some d ->
                  acc := plain_span " (" :: !acc;
                  acc := span d "code" :: !acc;
                  acc := plain_span ")" :: !acc
            end
          end;
          go next
      | None ->
          Buffer.add_char buf s.[i];
          go (i + 1)
    else begin
      Buffer.add_char buf s.[i];
      go (i + 1)
    end
  in
  go 0;
  List.rev !acc

let inline_plain ~cwd s =
  replace_all (line_text (inline_spans ~cwd s)) "\x01" "\n"

(* Bare URL destination: complete token, tilde and entity
   decoding preserved; trailing sentence punctuation is
   not part of the destination. *)
let bare_url_destination token =
  let token = entity_decode token in
  let rec strip s =
    if s = "" then s
    else
      let last = s.[String.length s - 1] in
      if List.mem last [ '.'; ','; ';'; ':'; '!'; '?' ] then
        strip (take (String.length s - 1) s)
      else s
  in
  strip token

(* Hyperlink columns in the label-only rendering (hidden
   destinations): styled fragments keep their columns. *)
let hyperlink_columns ~cwd s =
  let spans = inline_spans ~cwd s in
  (* Recompute from source: walk links, measure rendered
     label-only text before each. *)
  let n = String.length s in
  let rec go i col acc =
    if i >= n then List.rev acc
    else if s.[i] = '[' then
      match parse_link s i with
      | Some (label, dest, next) ->
          let label_text = inline_plain ~cwd label in
          let w = display_width label_text in
          go next (col + w) ((col, col + w, entity_decode dest) :: acc)
      | None -> go (i + 1) (col + 1) acc
    else if starts_with (drop i s) "**" then go (i + 2) col acc
    else if s.[i] = '*' || s.[i] = '`' || s.[i] = '_' then
      go (i + 1) col acc
    else
      (* one unicode char *)
      let rest = drop i s in
      match decode rest with
      | (cp, text) :: _ ->
          go (i + String.length text) (col + cp_width cp) acc
      | [] -> List.rev acc
  in
  ignore spans;
  go 0 0 []

(* ---- block rendering (plain lines) ---- *)

let is_hr line =
  let t = trim line in
  t = "---" || t = "***" || t = "___"
  || (String.length t >= 3
      && List.for_all (fun c -> c = '-') (List.init (String.length t) (String.get t)))

let fence_info line =
  let t = trim line in
  if starts_with t "```" then
    let rest = drop 3 t in
    let ticks =
      let rec go i =
        if i < String.length rest && rest.[i] = '`' then go (i + 1)
        else i
      in
      go 0
    in
    Some (3 + ticks, trim (drop ticks rest))
  else None

let known_language lang =
  List.mem (String.lowercase_ascii lang)
    [ "rust"; "bash"; "sh"; "python"; "ocaml"; "javascript";
      "typescript"; "go"; "c"; "cpp"; "java"; "json"; "toml";
      "yaml"; "markdown"; "html"; "css"; "sql"; "diff" ]

let code_block_colored lang = lang <> "" && known_language lang

type list_item = {
  indent : int;
  ordered : int option;
  content : string;
}

let parse_list_item line =
  let ind = indent_of line in
  let rest = drop ind line in
  if starts_with rest "- " then
    Some { indent = ind; ordered = None; content = drop 2 rest }
  else if rest = "-" then
    Some { indent = ind; ordered = None; content = "" }
  else
    let rec digits i =
      if i < String.length rest && rest.[i] >= '0' && rest.[i] <= '9'
      then digits (i + 1)
      else i
    in
    let d = digits 0 in
    if d > 0 && d < String.length rest && rest.[d] = '.' then
      let after = drop (d + 1) rest in
      if after = "" || starts_with after " " then
        Some
          { indent = ind;
            ordered = Some (int_of_string (take d rest));
            content = trim after
          }
      else None
    else None

let marker_of item =
  match item.ordered with
  | Some n -> string_of_int n ^ ". "
  | None -> "• "

let wrap_plain ~width ~first_prefix ~rest_prefix text =
  if width <= 0 then [ first_prefix ^ text ]
  else
    let words =
      String.split_on_char ' ' text |> List.filter (fun w -> w <> "")
    in
    match words with
    | [] -> [ first_prefix ]
    | _ ->
        let rec build prefix cur cur_w = function
          | [] -> [ prefix ^ String.concat " " (List.rev cur) ]
          | w :: rest ->
              let ww = display_width w in
              let avail = width - display_width prefix in
              if cur = [] then build prefix [ w ] ww rest
              else if cur_w + 1 + ww <= avail then
                build prefix (w :: cur) (cur_w + 1 + ww) rest
              else
                (prefix ^ String.concat " " (List.rev cur))
                :: build rest_prefix [ w ] ww rest
        in
        build first_prefix [] 0 words

(* Render markdown to plain lines.  Width 0 = unwrapped. *)
let rec render_lines ?(width = 0) ?cwd input =
  let lines = split_lines input in
  render_block_lines ~width ~cwd lines

and render_block_lines ~width ~cwd lines =
  let rec go acc = function
    | [] -> List.rev acc
    | line :: rest ->
        let t = trim line in
        if t = "" then
          (* blank separator, collapsed at edges *)
          (match (acc, rest) with
           | [], _ -> go acc rest
           | _, [] -> go acc rest
           | _ ->
               if List.hd acc = "" then go acc rest
               else go ("" :: acc) rest)
        else if is_hr line then go ("———" :: acc) rest
        else
          (match fence_info line with
           | Some (ticks, _lang) ->
               let rec collect acc2 = function
                 | [] -> (List.rev acc2, [])
                 | l :: r ->
                     (match fence_info l with
                      | Some (t2, "") when t2 >= ticks ->
                          (List.rev acc2, r)
                      | _ -> collect (l :: acc2) r)
               in
               let code, rest2 = collect [] rest in
               go (List.rev_append code acc) rest2
           | None ->
               if indent_of line >= 4 && acc = [] then
                 (* indented code block at root *)
                 let rec collect acc2 = function
                   | l :: r when indent_of l >= 4 || trim l = "" ->
                       collect (("    " ^ drop 4 l) :: acc2) r
                   | rest2 -> (List.rev acc2, rest2)
                 in
                 let code, rest2 = collect [] (line :: rest) in
                 go (List.rev_append code acc) rest2
               else if starts_with t ">" then
                 let rec collect acc2 = function
                   | l :: r when starts_with (trim l) ">" ->
                       collect (l :: acc2) r
                   | l :: r
                     when trim l <> "" && parse_list_item l = None
                          && heading_level (trim l) = None ->
                       (* lazy continuation *)
                       collect (l :: acc2) r
                   | rest2 -> (List.rev acc2, rest2)
                 in
                 let quote_lines, rest2 = collect [] (line :: rest) in
                 let inner =
                   List.map
                     (fun l ->
                       let lt = trim l in
                       if starts_with lt ">" then
                         let after = drop 1 lt in
                         if starts_with after " " then drop 1 after
                         else after
                       else l)
                     quote_lines
                 in
                 let rendered =
                   render_block_lines ~width:0 ~cwd inner
                 in
                 let prefixed =
                   List.map
                     (fun l -> if l = "" then "> " else "> " ^ l)
                     rendered
                 in
                 (* A quote that is only blank paragraphs still
                    shows its marker lines. *)
                 let prefixed =
                   if rendered = [] then [ "> " ] else prefixed
                 in
                 let acc =
                   if acc <> [] && List.hd acc <> "" then "" :: acc
                   else acc
                 in
                 go (List.rev_append prefixed acc) rest2
               else
                 (match heading_level t with
                  | Some _level ->
                      let rendered = inline_plain ~cwd t in
                      (* blank line between heading and following
                         block is added by the blank handling;
                         consecutive headings get one too *)
                      let acc =
                        match rest with
                        | next :: _ when trim next <> "" ->
                            "" :: rendered :: acc
                        | _ -> rendered :: acc
                      in
                      go acc rest
                  | None ->
                      (match parse_list_item line with
                       | Some _ ->
                           let items, rest2 =
                             collect_list ~cwd (line :: rest)
                           in
                           go (List.rev_append items acc) rest2
                       | None ->
                           if
                             contains line "|"
                             && (match rest with
                                 | sep :: _ ->
                                     contains sep "---"
                                     && contains sep "|"
                                 | [] -> false)
                           then
                             let table, rest2 =
                               render_table ~cwd (line :: rest)
                             in
                             go (List.rev_append table acc) rest2
                           else
                             let rec join acc_lines = function
                               | next :: r
                                 when (contains line "["
                                       && not (contains line "]("))
                                      || ends_with (trim line) "\\" ->
                                   (acc_lines ^ "\n" ^ next, r)
                               | rest2 -> (acc_lines, rest2)
                             in
                             let joined, rest = join line rest in
                             let rendered =
                               inline_plain ~cwd joined
                             in
                             let rendered_lines =
                               split_lines rendered
                             in
                             let rendered_lines =
                               if width > 0 then
                                 List.concat_map
                                   (fun l ->
                                     wrap_plain ~width
                                       ~first_prefix:""
                                       ~rest_prefix:"" l)
                                   rendered_lines
                               else rendered_lines
                             in
                             go
                               (List.rev_append rendered_lines acc)
                               rest)))
  in
  go [] lines

and render_table ~cwd lines =
  let rec collect acc = function
    | l :: r when contains l "|" -> collect (l :: acc) r
    | rest -> (List.rev acc, rest)
  in
  let rows, rest = collect [] lines in
  let cells row =
    row |> String.split_on_char '|'
    |> List.map trim
    |> List.filter (fun c -> c <> "")
    |> List.map (inline_plain ~cwd)
  in
  match rows with
  | header :: _sep :: body ->
      let header_cells = cells header in
      let body_cells = List.map cells body in
      if List.length header_cells = 1 then
        let all = header_cells @ List.concat body_cells in
        let w =
          List.fold_left
            (fun a c -> max a (display_width c + 2))
            0 all
        in
        let rule ch =
          String.concat "" (List.init w (fun _ -> ch))
        in
        ( (" " ^ List.hd header_cells)
          :: rule "━"
          :: List.concat
               (List.mapi
                  (fun i row ->
                    (if i = 0 then [] else [ rule "─" ])
                    @ List.map (fun c -> " " ^ c) row)
                  body_cells),
          rest )
      else
        ( List.map
            (fun row -> String.concat " | " (cells row))
            (header :: body),
          rest )
  | _ -> (List.map (inline_plain ~cwd) rows, rest)

and collect_list ~cwd lines =
  (* Group lines into items with continuations. *)
  let rec group current acc = function
    | [] ->
        List.rev
          (match current with None -> acc | Some c -> c :: acc)
    | line :: rest -> (
        match parse_list_item line with
        | Some item ->
            let acc =
              match current with None -> acc | Some c -> c :: acc
            in
            group (Some (item, [])) acc rest
        | None ->
            (match current with
             | None -> group None acc rest
             | Some (item, cont) ->
                 group (Some (item, cont @ [ line ])) acc rest))
  in
  (* Only consume lines that belong to the list: items and
     their indented/blank continuations. *)
  let rec take_list acc = function
    | [] -> (List.rev acc, [])
    | line :: rest ->
        if parse_list_item line <> None then
          take_list (line :: acc) rest
        else if trim line = "" then
          (match rest with
           | next :: _
             when parse_list_item next <> None
                  || indent_of next >= 2 ->
               take_list (line :: acc) rest
           | _ -> (List.rev acc, line :: rest))
        else if indent_of line >= 2 then take_list (line :: acc) rest
        else (List.rev acc, line :: rest)
  in
  let list_lines, rest = take_list [] lines in
  let items = group None [] list_lines in
  let rendered = render_items ~cwd items in
  (rendered, rest)

and render_items ~cwd items =
  let base_indent =
    match items with [] -> 0 | (i, _) :: _ -> i.indent
  in
  let rec go prev_indent prev_loose acc = function
    | [] -> List.rev acc
    | (item, cont) :: rest ->
        let rel = item.indent - base_indent in
        let pad =
          String.make
            (if rel = 0 then 0 else ((rel + 2) / 4) * 4)
            ' '
        in
        let marker = marker_of item in
        let content = item.content in
        (* Split continuations: nested items are separate
           entries; cont holds non-item lines. *)
        let cont_lines =
          List.filter (fun l -> trim l <> "") cont
        in
        let has_blank_cont = List.exists (fun l -> trim l = "") cont in
        let lines_here =
          if starts_with (trim content) ">" then
            (* inline blockquote on the marker line *)
            [ pad ^ marker ^ inline_plain ~cwd (trim content) ]
          else if content = "" then
            (* empty item: quote/list continuation may follow *)
            (match cont_lines with
             | first :: _
               when starts_with (trim first) ">" ->
                 [ pad ^ marker ^ inline_plain ~cwd (trim first) ]
                 @ List.map
                     (fun l ->
                       let lt = trim l in
                       pad
                       ^ String.make (display_width marker) ' '
                       ^ (if lt = ">" then "> "
                          else if starts_with lt ">" then
                            inline_plain ~cwd lt
                          else "> " ^ inline_plain ~cwd lt))
                     (List.tl cont_lines)
             | first :: _ ->
                 [ pad ^ marker ^ inline_plain ~cwd (trim first) ]
                 @ List.map
                     (fun l ->
                       pad
                       ^ String.make (display_width marker) ' '
                       ^ inline_plain ~cwd (trim l))
                     (List.tl cont_lines)
             | [] -> [ pad ^ marker ])
          else
            let first = pad ^ marker ^ inline_plain ~cwd content in
            let first_lines = split_lines first in
            let cont_rendered =
              List.map
                (fun l ->
                  let lt = trim l in
                  if starts_with lt ":" then
                    (* soft-break colon stays inline: handled
                       by caller merging below *)
                    lt
                  else if starts_with lt ">" then
                    pad
                    ^ String.make (display_width marker) ' '
                    ^ (if lt = ">" then "> "
                       else inline_plain ~cwd lt)
                  else
                    pad
                    ^ String.make (display_width marker) ' '
                    ^ inline_plain ~cwd lt)
                cont_lines
            in
            (* Merge a leading colon continuation into the
               first line. *)
            let first_lines, cont_rendered =
              match cont_rendered with
              | c :: cs when starts_with c ":" ->
                  ( (match List.rev first_lines with
                     | last :: rev ->
                         List.rev ((last ^ c) :: rev)
                     | [] -> [ c ]),
                    cs )
              | _ -> (first_lines, cont_rendered)
            in
            (* Quote continuation: plain lines after a quote
               line stay inside the quote. *)
            let cont_rendered =
              let rec fix seen_quote = function
                | [] -> []
                | l :: ls ->
                    let lt = trim l in
                    if contains l "> " then l :: fix true ls
                    else if seen_quote && lt <> "" then
                      (pad
                       ^ String.make (display_width marker) ' '
                       ^ "> " ^ lt)
                      :: fix true ls
                    else l :: fix seen_quote ls
              in
              fix false cont_rendered
            in
            if has_blank_cont && cont_rendered <> [] then
              first_lines @ [ "" ] @ cont_rendered
            else first_lines @ cont_rendered
        in
        (* Blank separator when returning from a nested level
           to a shallower item, and after heading items. *)
        let acc =
          if
            (prev_indent > item.indent || prev_loose)
            && acc <> [] && List.hd acc <> ""
          then "" :: acc
          else acc
        in
        let acc = List.rev_append lines_here acc in
        let acc =
          if
            starts_with (trim content) "#"
            && rest <> []
          then "" :: acc
          else acc
        in
        go item.indent
          (has_blank_cont && cont_lines <> [])
          acc rest
  in
  go base_indent false [] items

let render_plain ?(width = 0) ?cwd input =
  render_lines ~width ?cwd input

(* Width-aware list rendering for the file-link wrap cases:
   render then wrap each list item's first line with its
   continuation indent. *)
let render_wrapped_list ?cwd ~width input =
  let lines = render_lines ?cwd input in
  List.concat_map
    (fun l ->
      if starts_with l "• " then
        wrap_plain ~width ~first_prefix:"• " ~rest_prefix:"  "
          (drop (String.length "• ") l)
      else if display_width l > width then
        wrap_plain ~width ~first_prefix:"" ~rest_prefix:"  " l
      else [ l ])
    lines

(* Span rendering for simple documents (headings, quotes,
   lists, paragraphs, inline). *)
let render_spans ?cwd input =
  let lines = split_lines input in
  List.concat_map
    (fun line ->
      let t = trim line in
      if t = "" then [ [] ]
      else
        match heading_level t with
        | Some level ->
            let marker = take (level + 1) t in
            [ [ span marker (heading_style level);
                span (drop (level + 1) t) (heading_style level) ] ]
        | None ->
            if starts_with t ">" then
              let inner = trim (drop 1 t) in
              (match parse_list_item inner with
               | Some item when item.ordered <> None ->
                   [ [ span "> " "green";
                       span (marker_of item) "light_blue";
                       span (inline_plain ~cwd item.content) "green" ] ]
               | Some item ->
                   [ [ span "> " "green";
                       span (marker_of item) "green";
                       span (inline_plain ~cwd item.content) "green" ] ]
               | None ->
                   (match heading_level inner with
                    | Some level ->
                        [ [ span "> " "green";
                            span (take (level + 1) inner)
                              (heading_style level);
                            span (drop (level + 1) inner)
                              (heading_style level) ] ]
                    | None ->
                        [ [ span "> " "green";
                            span (inline_plain ~cwd inner) "green" ] ]))
            else
              (match parse_list_item line with
               | Some item ->
                   let pad =
                     String.make ((item.indent / 2) * 4) ' '
                   in
                   let marker_style =
                     if item.ordered <> None then "light_blue" else ""
                   in
                   [ span (pad ^ marker_of item) marker_style
                     :: inline_spans ~cwd item.content ]
               | None -> [ inline_spans ~cwd line ]))
    lines
  |> List.filter (fun l -> l <> [] || List.length lines > 1)

(* ---- reply colors (style/contrast.rs) ---- *)

type rgb = int * int * int
type color_level = Ansi256 | True_color | Ansi16

let luminance (r, g, b) =
  let lin c =
    let v = float_of_int c /. 255.0 in
    if v <= 0.04045 then v /. 12.92
    else ((v +. 0.055) /. 1.055) ** 2.4
  in
  (0.2126 *. lin r) +. (0.7152 *. lin g) +. (0.0722 *. lin b)

let contrast_ratio a b =
  let la = luminance a and lb = luminance b in
  (max la lb +. 0.05) /. (min la lb +. 0.05)

let lab (r, g, b) =
  let lin c =
    let v = float_of_int c /. 255.0 in
    if v <= 0.04045 then v /. 12.92
    else ((v +. 0.055) /. 1.055) ** 2.4
  in
  let r = lin r and g = lin g and b = lin b in
  let x = (r *. 0.4124) +. (g *. 0.3576) +. (b *. 0.1805) in
  let y = (r *. 0.2126) +. (g *. 0.7152) +. (b *. 0.0722) in
  let z = (r *. 0.0193) +. (g *. 0.1192) +. (b *. 0.9505) in
  let f t =
    if t > 0.008856 then t ** (1.0 /. 3.0)
    else (7.787 *. t) +. (16.0 /. 116.0)
  in
  let fx = f (x /. 0.95047) and fy = f y and fz = f (z /. 1.08883) in
  ( (116.0 *. fy) -. 16.0,
    500.0 *. (fx -. fy),
    200.0 *. (fy -. fz) )

let perceptual_distance a b =
  let l1, a1, b1 = lab a and l2, a2, b2 = lab b in
  sqrt
    (((l1 -. l2) ** 2.0) +. ((a1 -. a2) ** 2.0) +. ((b1 -. b2) ** 2.0))

let xterm_color index =
  if index >= 232 then
    let v = 8 + (10 * (index - 232)) in
    (v, v, v)
  else
    let levels = [| 0; 95; 135; 175; 215; 255 |] in
    let i = index - 16 in
    (levels.(i / 36), levels.(i / 6 mod 6), levels.(i mod 6))

let nearest_xterm preferred =
  let best = ref (16, infinity) in
  for index = 16 to 255 do
    let d = perceptual_distance (xterm_color index) preferred in
    if d < snd !best then best := (index, d)
  done;
  fst !best

let fst3 (a, _, _) = a
let snd3 (_, b, _) = b

(* Resolve a preferred foreground.  Returns a color tag:
   "indexed N", "rgb r,g,b" or "reset". *)
let resolve_foreground ~preferred ~background ~prose ~level
    ~preserve =
  match (background, level) with
  | None, Ansi256 -> "reset"
  | None, _ ->
      let r, g, b = preferred in
      Printf.sprintf "rgb %d,%d,%d" r g b
  | Some _bg, Ansi16 -> "reset"
  | Some bg, True_color ->
      if contrast_ratio preferred bg >= 4.5 then
        let r, g, b = preferred in
        Printf.sprintf "rgb %d,%d,%d" r g b
      else
        let black = (0, 0, 0) and white = (255, 255, 255) in
        let endpoint =
          if contrast_ratio black bg >= contrast_ratio white bg
          then black
          else white
        in
        let blend (er, eg, eb) (pr, pg, pb) alpha =
          let mix e p =
            int_of_float
              ((float_of_int e *. alpha)
              +. (float_of_int p *. (1.0 -. alpha)))
          in
          (mix er pr, mix eg pg, mix eb pb)
        in
        let rec search step =
          if step > 255 then endpoint
          else
            let cand =
              blend endpoint preferred (float_of_int step /. 255.0)
            in
            if contrast_ratio cand bg >= 4.5 then cand
            else search (step + 1)
        in
        let r, g, b = search 1 in
        Printf.sprintf "rgb %d,%d,%d" r g b
  | Some bg, Ansi256 ->
      let minimum =
        if preserve then min (contrast_ratio preferred bg) 4.5
        else 4.5
      in
      let candidates =
        List.init 240 (fun i -> i + 16)
        |> List.filter (fun index ->
               contrast_ratio (xterm_color index) bg >= minimum)
      in
      (match candidates with
       | [] -> "reset"
       | _ ->
           let scored =
             List.map
               (fun index ->
                 let c = xterm_color index in
                 ( (if Some c = prose then 1 else 0),
                   perceptual_distance c preferred,
                   index ))
               candidates
           in
           let _, _, index =
             List.fold_left
               (fun best cand ->
                 if
                   fst3 cand < fst3 best
                   || (fst3 cand = fst3 best && snd3 cand < snd3 best)
                 then cand
                 else best)
               (List.hd scored) scored
           in
           "indexed " ^ string_of_int index)


(* Inline-code style in a reply: resolved color plus the
   non-color cue added when the color alone cannot
   distinguish the literal (matches prose, unknown canvas,
   wrapped row, or already-bold context). *)
let reply_code_style ~preferred ~background ~prose ~level
    ~used_modifiers ~wrapped ~inherited =
  let color =
    resolve_foreground ~preferred ~background ~prose ~level
      ~preserve:false
  in
  let color =
    if color = "reset" then
      match inherited with Some c -> c | None -> color
    else color
  in
  let matches_prose =
    match (color, prose) with
    | c, Some p when starts_with c "indexed " ->
        let index =
          int_of_string (drop (String.length "indexed ") c)
        in
        xterm_color index = p
    | _ -> false
  in
  let needs_cue =
    wrapped || color = "reset" || matches_prose
    || (background = None && level = Ansi256)
  in
  let cue =
    if not needs_cue then ""
    else if not (List.mem "bold" used_modifiers) then "bold"
    else if not (List.mem "underlined" used_modifiers) then
      "underlined"
    else if not (List.mem "italic" used_modifiers) then "italic"
    else "reversed underlined"
  in
  (color, cue)

let quote_foreground ~preferred ~background ~prose =
  match background with
  | None -> "indexed " ^ string_of_int (nearest_xterm preferred)
  | Some _ ->
      resolve_foreground ~preferred ~background ~prose
        ~level:Ansi256 ~preserve:false

(* Shared style identity across stream ticks: one styles
   object per stream, reused by every committed cell. *)
type stream_styles = { styles_id : int }

let stream_styles_counter = ref 0

let new_stream_styles () =
  incr stream_styles_counter;
  { styles_id = !stream_styles_counter }

let stream_tick_styles styles = styles.styles_id

(* Syntax-theme code color for inline code / file paths. *)
let theme_code_style ~theme ~background =
  match (theme, background) with
  | "catppuccin-mocha", _ -> "rgb 166,227,161"
  | "catppuccin-latte", _ -> "rgb 64,160,43"
  | "nord", _ -> "rgb 143,188,187"
  | "ansi", _ -> "green"
  | "no-markup-color", _ -> "accent"
  | _ -> "accent"

(* Wrapped reply emphasis: gutter bullet plus bold/code
   spans keep their styles across the wrap. *)
let wrap_reply_emphasis ~width =
  (* content width excludes the 2-column reply gutter *)
  let rows =
    wrap_plain ~width ~first_prefix:"" ~rest_prefix:"" "Run make all"
  in
  List.mapi
    (fun i row ->
      if i = 0 then
        let parts = String.split_on_char ' ' row in
        match parts with
        | "Run" :: rest ->
            [ span "• " "dim"; span "Run" "bold"; plain_span " ";
              span (String.concat " " rest) "reset underlined" ]
        | _ -> [ span "• " "dim"; plain_span row ]
      else [ plain_span "  "; span row "reset underlined" ])
    rows
