(* JSONC in-place edits, mirroring jsonc-parser modify/applyEdits
   with formattingOptions {tabSize:2, insertSpaces:true} as used by
   config update (core/src/config.ts), plugin add/remove and mcp
   add. Replacing an existing value only replaces its span.
   Inserting or deleting a property also formats a range around the
   edit (from the line where the previous/last property value ends
   to the parent object's end), which is what jsonc-parser's modify
   edits do: same-line containers expand, existing line breaks and
   blank lines survive, indents normalize to a multiple of the tab
   size, comments survive. *)

let is_ws = function ' ' | '\t' | '\n' | '\r' -> true | _ -> false

let rec skip_ws_comments text i =
  let n = String.length text in
  if i >= n then i
  else if is_ws text.[i] then skip_ws_comments text (i + 1)
  else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '/' then
    let rec eol j = if j >= n || text.[j] = '\n' then j else eol (j + 1) in
    skip_ws_comments text (eol i)
  else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '*' then
    let rec close j =
      if j + 1 >= n then n
      else if text.[j] = '*' && text.[j + 1] = '/' then j + 2
      else close (j + 1)
    in
    skip_ws_comments text (close (i + 2))
  else i

let scan_string text i =
  let n = String.length text in
  if i >= n || text.[i] <> '"' then None
  else
    let buf = Buffer.create 16 in
    let rec go j =
      if j >= n then None
      else
        match text.[j] with
        | '"' -> Some (Buffer.contents buf, j + 1)
        | '\\' when j + 1 < n ->
            Buffer.add_char buf text.[j + 1];
            go (j + 2)
        | c ->
            Buffer.add_char buf c;
            go (j + 1)
    in
    go (i + 1)

let scan_value text i =
  let n = String.length text in
  let i = skip_ws_comments text i in
  if i >= n then n
  else
    match text.[i] with
    | '"' -> ( match scan_string text i with Some (_, j) -> j | None -> n)
    | '{' | '[' ->
        let close = if text.[i] = '{' then '}' else ']' in
        let rec go j depth =
          if j >= n then n
          else
            let j = skip_ws_comments text j in
            if j >= n then n
            else
              match text.[j] with
              | '"' -> (
                  match scan_string text j with
                  | Some (_, k) -> go k depth
                  | None -> n)
              | '{' | '[' -> go (j + 1) (depth + 1)
              | c when c = close ->
                  if depth = 1 then j + 1 else go (j + 1) (depth - 1)
              | '}' | ']' -> go (j + 1) (depth - 1)
              | _ -> go (j + 1) depth
        in
        go (i + 1) 1
    | _ ->
        let rec go j =
          if j >= n then n
          else
            match text.[j] with
            | ',' | '}' | ']' -> j
            | c when is_ws c -> j
            | _ -> go (j + 1)
        in
        go i

let line_start text index =
  let rec go i =
    if i <= 0 then 0 else if text.[i - 1] = '\n' then i else go (i - 1)
  in
  go index

(* Normalized indent width of the line containing [index] when only
   whitespace precedes it on that line; tabs count as the tab size
   and the total rounds down to a multiple of it. *)
let line_indent text index =
  let start = line_start text index in
  let rec go i width =
    if i >= index then Some (width - (width mod 2))
    else
      match text.[i] with
      | ' ' -> go (i + 1) (width + 1)
      | '\t' -> go (i + 1) (width + 2)
      | '\r' -> go (i + 1) width
      | _ -> None
  in
  go start 0

let spaces n = String.make (max 0 n) ' '

type prop = {
  key : string;
  key_start : int;
  value_start : int;
  value_end : int;
}

type object_info = {
  object_start : int;
  object_end : int; (* index of '}', or length when missing *)
  props : prop list;
  trailing_comma : int option;
}

(* Parse the object whose '{' is at or after [start]. Tolerant of a
   missing closing brace (object_end = length). [None] when the
   scanner cannot walk it. *)
let parse_object text start =
  let n = String.length text in
  let i = skip_ws_comments text start in
  if i >= n || text.[i] <> '{' then None
  else
    let rec go j props trailing =
      let j = skip_ws_comments text j in
      if j >= n then
        Some { object_start = i; object_end = n; props = List.rev props; trailing_comma = trailing }
      else if text.[j] = '}' then
        Some { object_start = i; object_end = j; props = List.rev props; trailing_comma = trailing }
      else
        match scan_string text j with
        | None -> None
        | Some (name, after_name) ->
            let colon = skip_ws_comments text after_name in
            if colon >= n || text.[colon] <> ':' then None
            else
              let value_start = skip_ws_comments text (colon + 1) in
              if value_start >= n || text.[value_start] = '}' || text.[value_start] = ',' then None
              else
                let value_end = scan_value text value_start in
                let prop = { key = name; key_start = j; value_start; value_end } in
                let after = skip_ws_comments text value_end in
                if after < n && text.[after] = ',' then
                  let next = skip_ws_comments text (after + 1) in
                  if next < n && text.[next] = '}' then
                    go next (prop :: props) (Some after)
                  else go (after + 1) (prop :: props) None
                else go after (prop :: props) None
    in
    go (i + 1) [] None

let find_prop info key =
  List.fold_left
    (fun acc prop -> if prop.key = key then Some prop else acc)
    None info.props

let replace_span text start stop replacement =
  String.sub text 0 start ^ replacement
  ^ String.sub text stop (String.length text - stop)

(* Format [value] with tabSize 2; the value sits at indent [base]
   (its closing bracket aligns there, children one level in). *)
let rec format_value base = function
  | Json.Array [] -> "[]"
  | Json.Array items ->
      "[\n"
      ^ String.concat ",\n"
          (List.map
             (fun item -> spaces (base + 2) ^ format_value (base + 2) item)
             items)
      ^ "\n" ^ spaces base ^ "]"
  | Json.Object [] -> "{}"
  | Json.Object fields ->
      "{\n"
      ^ String.concat ",\n"
          (List.map
             (fun (key, value) ->
               spaces (base + 2)
               ^ Json.to_string (Json.String key)
               ^ ": " ^ format_value (base + 2) value)
             fields)
      ^ "\n" ^ spaces base ^ "}"
  | value -> Json.to_string value

(* ---- range formatting (jsonc-parser format) ---- *)

type token = {
  raw : string;
  start : int;
  newlines_before : int;
  indent_before : int option; (* normalized, when first on its line *)
}

let tokenize text s e =
  let rec go i newlines indent_width first_on_line acc =
    if i >= e then List.rev acc
    else
      match text.[i] with
      | '\n' -> go (i + 1) (newlines + 1) 0 true acc
      | ' ' -> go (i + 1) newlines (indent_width + 1) first_on_line acc
      | '\t' -> go (i + 1) newlines (indent_width + 2) first_on_line acc
      | '\r' -> go (i + 1) newlines indent_width first_on_line acc
      | _ ->
          let stop =
            if text.[i] = '"' then
              match scan_string text i with Some (_, j) -> min j e | None -> e
            else if i + 1 < e && text.[i] = '/' && text.[i + 1] = '/' then
              let rec eol j =
                if j >= e || text.[j] = '\n' then j else eol (j + 1)
              in
              eol i
            else if i + 1 < e && text.[i] = '/' && text.[i + 1] = '*' then
              let rec close j =
                if j + 1 >= e then e
                else if text.[j] = '*' && text.[j + 1] = '/' then j + 2
                else close (j + 1)
              in
              close (i + 2)
            else if String.contains "{}[]:," text.[i] then i + 1
            else
              let rec lit j =
                if j >= e then j
                else
                  match text.[j] with
                  | c when is_ws c -> j
                  | '{' | '}' | '[' | ']' | ':' | ',' -> j
                  | '/' when j + 1 < e && (text.[j + 1] = '/' || text.[j + 1] = '*') -> j
                  | _ -> lit (j + 1)
              in
              lit i
          in
          let tok =
            {
              raw = String.sub text i (stop - i);
              start = i;
              newlines_before = newlines;
              indent_before =
                (if first_on_line then
                   Some (indent_width - (indent_width mod 2))
                 else None);
            }
          in
          go stop 0 0 false (tok :: acc)
  in
  (* indent of the partial line at [s] *)
  let initial_indent =
    match line_indent text s with Some w -> w | None -> 0
  in
  let at_line_start = line_start text s = s in
  go s 0 initial_indent at_line_start []

let is_comment raw =
  String.length raw >= 2 && raw.[0] = '/' && (raw.[1] = '/' || raw.[1] = '*')

let is_open raw = raw = "{" || raw = "["
let is_close raw = raw = "}" || raw = "]"

type frame = {
  open_indent : int; (* effective indent of the opening line *)
  mutable child_indent : int option;
}

(* Stack of containers opened before [s], with their opening-line
   indents, so closing tokens inside the range align. *)
let initial_stack text s =
  let toks = tokenize text 0 s in
  let rec go stack current_indent = function
    | [] -> stack
    | tok :: rest ->
        let current_indent =
          match tok.indent_before with Some w -> w | None -> current_indent
        in
        if is_open tok.raw then
          go
            ({ open_indent = current_indent; child_indent = None } :: stack)
            current_indent rest
        else if is_close tok.raw then
          go (match stack with _ :: tl -> tl | [] -> []) current_indent rest
        else go stack current_indent rest
  in
  go [] 0 toks

(* Format text[s..e). [inserted] is the span of a newly inserted
   property (key start, span end): its key indent follows the
   sibling child indent the formatter establishes, and the rest of
   the inserted span shifts by the same delta. *)
let format_range_end text s e inserted =
  if s >= e then (text, e)
  else
    let toks = tokenize text s e in
    let buf = Buffer.create (e - s + 64) in
    Buffer.add_substring buf text 0 s;
    let stack = ref (initial_stack text s) in
    let current_indent = ref 0 in
    let inserted_delta = ref 0 in
    let prev = ref None in
    let emit_indent width =
      Buffer.add_string buf (spaces width);
      current_indent := width
    in
    List.iter
      (fun tok ->
        let in_inserted =
          match inserted with
          | Some (a, b) -> tok.start >= a && tok.start < b
          | None -> false
        in
        let is_inserted_key =
          match inserted with Some (a, _) -> tok.start = a | None -> false
        in
        (match !prev with
         | None ->
             (* first token in range: range starts at a line start *)
             let width =
               match tok.indent_before with Some w -> w | None -> 0
             in
             emit_indent width
         | Some prev_tok ->
             if tok.newlines_before >= 1 then begin
               let empty_close =
                 is_open prev_tok.raw && is_close tok.raw
               in
               let count = if empty_close then 1 else tok.newlines_before in
               for _ = 1 to count do
                 Buffer.add_char buf '\n'
               done;
               let width =
                 if is_close tok.raw then
                   match !stack with
                   | frame :: _ -> frame.open_indent
                   | [] -> 0
                 else if is_inserted_key then
                   match !stack with
                   | { child_indent = Some w; _ } :: _ ->
                       inserted_delta :=
                         w
                         - (match tok.indent_before with
                            | Some x -> x
                            | None -> w);
                       w
                   | _ -> (
                       match tok.indent_before with Some w -> w | None -> 0)
                 else
                   match tok.indent_before with
                   | Some w -> if in_inserted then w + !inserted_delta else w
                   | None -> 0
               in
               emit_indent width
             end
             else if is_close tok.raw && is_open prev_tok.raw then ()
             else if is_close tok.raw then begin
               Buffer.add_char buf '\n';
               emit_indent
                 (match !stack with
                  | frame :: _ -> frame.open_indent
                  | [] -> 0)
             end
             else if is_open prev_tok.raw then
               if is_comment tok.raw then Buffer.add_char buf ' '
               else begin
                 Buffer.add_char buf '\n';
                 let width =
                   match !stack with
                   | frame :: _ -> frame.open_indent + 2
                   | [] -> 2
                 in
                 emit_indent width
               end
             else if prev_tok.raw = "," then
               if is_comment tok.raw then Buffer.add_char buf ' '
               else begin
                 Buffer.add_char buf '\n';
                 let width =
                   match !stack with
                   | { child_indent = Some w; _ } :: _ -> w
                   | frame :: _ -> frame.open_indent + 2
                   | [] -> 0
                 in
                 emit_indent width
               end
             else if prev_tok.raw = ":" then Buffer.add_char buf ' '
             else if tok.raw = ":" || tok.raw = "," then ()
             else if is_comment tok.raw then Buffer.add_char buf ' '
             else if is_comment prev_tok.raw then begin
               (* block comment followed by a token on the same line *)
               Buffer.add_char buf '\n';
               let width =
                 match !stack with
                 | { child_indent = Some w; _ } :: _ -> w
                 | frame :: _ -> frame.open_indent + 2
                 | [] -> 0
               in
               emit_indent width
             end
             else Buffer.add_char buf ' ');
        (* record child indent: a token starting a line inside a
           container (not a closing token) sets the sibling indent *)
        (if not (is_close tok.raw) then
           match !stack with
           | frame :: _ ->
               if tok.indent_before <> None || tok.newlines_before >= 1
                  || (match !prev with
                      | Some p -> is_open p.raw || p.raw = ","
                      | None -> false)
               then
                 if not (is_comment tok.raw) then
                   frame.child_indent <- Some !current_indent
           | [] -> ());
        Buffer.add_string buf tok.raw;
        if is_open tok.raw then
          stack :=
            { open_indent = !current_indent; child_indent = None } :: !stack
        else if is_close tok.raw then
          stack := (match !stack with _ :: tl -> tl | [] -> []);
        prev := Some tok)
      toks;
    (match List.rev toks with
     | last :: _ ->
         let stop = last.start + String.length last.raw in
         for i = stop to e - 1 do
           if text.[i] = '\n' then Buffer.add_char buf '\n'
         done
     | [] -> ());
    let range_end = Buffer.length buf in
    Buffer.add_substring buf text e (String.length text - e);
    (Buffer.contents buf, range_end)

let format_range text s e inserted =
  fst (format_range_end text s e inserted)

(* Ancestor closing brackets sitting on the same line as the
   formatted range's end each move to their own line, as the
   original's format edits do. *)
let expand_closings text pos =
  let rec go text pos =
    let n = String.length text in
    let i = skip_ws_comments text pos in
    if i < n && (text.[i] = '}' || text.[i] = ']')
       && line_start text i = line_start text (max 0 (pos - 1))
    then
      let indent =
        match initial_stack text i with
        | frame :: _ -> frame.open_indent
        | [] -> 0
      in
      let updated =
        replace_span text pos i ("\n" ^ spaces indent)
      in
      go updated (pos + 1 + indent + 1)
    else text
  in
  go text pos

(* ---- modify ---- *)

let nest path value =
  List.fold_right (fun key acc -> Json.Object [ (key, acc) ]) path value

(* Insert [key: value] into the object [info]; returns the new text
   with the format range applied. *)
let insert_property text info key value =
  let parent_indent =
    match line_indent text info.object_start with Some w -> w | None -> 0
  in
  let last = match List.rev info.props with p :: _ -> Some p | [] -> None in
  let indent =
    match last with
    | Some prop -> (
        match line_indent text prop.key_start with
        | Some w -> w
        | None ->
            if info.object_end < String.length text
               && line_start text info.object_end > line_start text info.object_start
            then
              match line_indent text info.object_end with
              | Some w -> w
              | None -> parent_indent
            else parent_indent + 2)
    | None -> parent_indent + 2
  in
  let property =
    Json.to_string (Json.String key) ^ ": " ^ format_value indent value
  in
  let point, inserted_text, key_offset =
    match (last, info.trailing_comma) with
    | Some _, Some comma ->
        let text_ins = "\n" ^ spaces indent ^ property ^ "," in
        (comma + 1, text_ins, String.length text_ins - String.length property - 1)
    | Some prop, None ->
        let text_ins = ",\n" ^ spaces indent ^ property in
        (prop.value_end, text_ins, String.length text_ins - String.length property)
    | None, _ ->
        let point = info.object_start + 1 in
        let next = skip_ws_comments text point in
        let _ = next in
        (* a comment right after '{' stays after the new property *)
        let after_ws =
          let rec go i =
            if i < String.length text && is_ws text.[i] then go (i + 1) else i
          in
          go point
        in
        if after_ws + 1 < String.length text && text.[after_ws] = '/'
           && (text.[after_ws + 1] = '*' || text.[after_ws + 1] = '/')
        then
          let text_ins = "\n" ^ spaces indent ^ property ^ " " in
          (point, text_ins, String.length text_ins - String.length property - 1)
        else
          let text_ins =
            "\n" ^ spaces indent ^ property ^ "\n" ^ spaces parent_indent
          in
          ( point,
            text_ins,
            String.length text_ins - String.length property
            - String.length (spaces parent_indent) - 1 )
  in
  let updated =
    match last with
    | None
      when info.object_end < String.length text
           && (let rec only_ws i =
                 i >= info.object_end || (is_ws text.[i] && only_ws (i + 1))
               in
               only_ws point) ->
        replace_span text point info.object_end inserted_text
    | _ -> replace_span text point point inserted_text
  in
  let range_start =
    match last with
    | Some prop -> line_start text (max prop.value_start (prop.value_end - 1))
    | None -> line_start text info.object_start
  in
  let range_end = String.length updated in
  let inserted_span =
    (point + key_offset, point + String.length inserted_text)
  in
  format_range updated range_start range_end (Some inserted_span)

let rec modify_in text start path value =
  match path with
  | [] -> None
  | key :: rest -> (
      match parse_object text start with
      | None -> None
      | Some info -> (
          match find_prop info key with
          | Some prop when rest = [] ->
              let base =
                match line_indent text prop.key_start with
                | Some w -> w
                | None -> 2
              in
              Some
                (replace_span text prop.value_start prop.value_end
                   (format_value base value))
          | Some prop ->
              if text.[prop.value_start] = '{' then
                modify_in text prop.value_start rest value
              else None
          | None -> insert_property text info key (nest rest value) |> Option.some))

(* Leading trivia: BOM, whitespace and comments. Returns the first
   significant index and any comment raws in order. *)
let leading_trivia text =
  let n = String.length text in
  let i =
    if n >= 3 && text.[0] = '\xef' && text.[1] = '\xbb' && text.[2] = '\xbf'
    then 3
    else 0
  in
  let rec go i comments =
    if i >= n then (i, List.rev comments)
    else if is_ws text.[i] then go (i + 1) comments
    else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '/' then
      let rec eol j = if j >= n || text.[j] = '\n' then j else eol (j + 1) in
      let stop = eol i in
      go stop (String.sub text i (stop - i) :: comments)
    else if i + 1 < n && text.[i] = '/' && text.[i + 1] = '*' then
      let rec close j =
        if j + 1 >= n then n
        else if text.[j] = '*' && text.[j + 1] = '/' then j + 2
        else close (j + 1)
      in
      let stop = close (i + 2) in
      go stop (String.sub text i (stop - i) :: comments)
    else (i, List.rev comments)
  in
  go i []

let modify text path value =
  let text =
    if String.length text >= 3 && text.[0] = '\xef' && text.[1] = '\xbb'
       && text.[2] = '\xbf'
    then String.sub text 3 (String.length text - 3)
    else text
  in
  let first, comments = leading_trivia text in
  if first >= String.length text then
    (* empty / comment-only document: jsonc-parser creates the
       object, trailing comments move after it *)
    let property =
      match path with
      | key :: rest ->
          Json.to_string (Json.String key)
          ^ ": " ^ format_value 2 (nest rest value)
      | [] -> ""
    in
    let doc = "{\n  " ^ property ^ "\n}" in
    Some
      (match comments with
       | [] -> doc ^ "\n"
       | _ -> doc ^ " " ^ String.concat " " comments ^ "\n")
  else if text.[first] <> '{' then None
  else
    match modify_in text first path value with
    | Some _ as result -> result
    | None ->
        (* malformed object the scanner cannot walk ({bad): the
           original inserts right after the opening brace *)
        if parse_object text first = None then
          let property =
            match path with
            | key :: rest ->
                Json.to_string (Json.String key)
                ^ ": " ^ format_value 2 (nest rest value)
            | [] -> ""
          in
          Some
            (replace_span text (first + 1) (first + 1)
               ("\n  " ^ property))
        else None

(* ---- remove ---- *)

(* Comment lines immediately preceding [key_start] (alone on their
   lines) are removed with the property. *)
let preceding_comment_start text key_start =
  let rec go start =
    let ls = line_start text start in
    if ls = 0 then start
    else
      let prev_end = ls - 1 in
      let prev_ls = line_start text prev_end in
      let line = String.sub text prev_ls (prev_end - prev_ls) in
      let trimmed =
        let rec l i =
          if i < String.length line && (line.[i] = ' ' || line.[i] = '\t')
          then l (i + 1)
          else i
        in
        let a = l 0 in
        String.sub line a (String.length line - a)
      in
      if String.length trimmed >= 2 && trimmed.[0] = '/'
         && (trimmed.[1] = '/' || trimmed.[1] = '*')
      then go prev_ls
      else start
  in
  go (line_start text key_start)

let rec remove_in text start path =
  match path with
  | [] -> None
  | key :: rest -> (
      match parse_object text start with
      | None -> None
      | Some info -> (
          match find_prop info key with
          | None -> Some text
          | Some prop when rest <> [] ->
              if text.[prop.value_start] = '{' then
                remove_in text prop.value_start rest
              else None
          | Some prop ->
              let props = info.props in
              let rec split before = function
                | [] -> (List.rev before, None, [])
                | p :: tl when p.key_start = prop.key_start ->
                    (List.rev before, Some p, tl)
                | p :: tl -> split (p :: before) tl
              in
              let before, _, after = split [] props in
              let prev = match List.rev before with p :: _ -> Some p | [] -> None in
              let next = match after with p :: _ -> Some p | [] -> None in
              let n = String.length text in
              let delete_start, delete_end =
                match (prev, next) with
                | Some prev_prop, None ->
                    (* last: from the preceding comma (including any
                       comment between it and the key) to the value *)
                    (prev_prop.value_end, prop.value_end)
                | _ ->
                    let start =
                      match line_indent text prop.key_start with
                      | Some _ -> preceding_comment_start text prop.key_start
                      | None -> prop.key_start
                    in
                    let after_value = skip_ws_comments text prop.value_end in
                    let stop =
                      if after_value < n && text.[after_value] = ',' then
                        let comma_end = after_value + 1 in
                        (* swallow the rest of the line when the
                           property sat alone on it *)
                        if line_indent text prop.key_start <> None then
                          let rec go i =
                            if i >= n then i
                            else if text.[i] = '\n' then i + 1
                            else if text.[i] = ' ' || text.[i] = '\t'
                                    || text.[i] = '\r'
                            then go (i + 1)
                            else comma_end
                          in
                          go comma_end
                        else comma_end
                      else prop.value_end
                    in
                    (start, stop)
              in
              let updated = replace_span text delete_start delete_end "" in
              let delta = delete_end - delete_start in
              let range_start, range_end =
                match prev with
                | Some prev_prop ->
                    ( line_start text
                        (max prev_prop.value_start (prev_prop.value_end - 1)),
                      if next <> None then
                        let rec eol i =
                          if i >= String.length updated || updated.[i] = '\n'
                          then i
                          else eol (i + 1)
                        in
                        eol prev_prop.value_end
                      else if info.object_end >= n then String.length updated
                      else info.object_end + 1 - delta )
                | None -> (
                    match next with
                    | Some next_prop ->
                        ( line_start text prop.key_start,
                          let rec eol i =
                            if i >= String.length updated
                               || updated.[i] = '\n'
                            then i
                            else eol (i + 1)
                          in
                          eol (next_prop.value_end - delta) )
                    | None ->
                        ( line_start text info.object_start,
                          if info.object_end >= n then String.length updated
                          else info.object_end + 1 - delta ))
              in
              let formatted, formatted_end =
                format_range_end updated range_start range_end None
              in
              Some (expand_closings formatted formatted_end)))

let remove text path =
  let text =
    if String.length text >= 3 && text.[0] = '\xef' && text.[1] = '\xbb'
       && text.[2] = '\xbf'
    then String.sub text 3 (String.length text - 3)
    else text
  in
  let first, _ = leading_trivia text in
  if first >= String.length text then None
  else if text.[first] <> '{' then None
  else
    match remove_in text first path with
    | Some _ as result -> result
    | None ->
        (* malformed object: deleting leaves it unchanged *)
        if parse_object text first = None then Some text else None
