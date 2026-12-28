(* Comment-preserving TOML document editor + config write-back
   (OCCX-023).

   Upstream correspondence (baseline 52baeae):
   - Document model: the Rust `toml_edit` crate (DocumentMut) as used by
     codex-rs/config/src/plugin_edit.rs, marketplace_edit.rs and
     core/src/config/edit.rs.  Upstream edits preserve comments, key
     order and untouched formatting (decor preservation in
     plugin_edit::preserve_decor); a value replacement only replaces
     that value's span.
   - set_user_plugin_enabled / clear_user_plugin /
     apply_user_plugin_config_edits / PluginConfigEdit:
     config/src/plugin_edit.rs (empty edit list is a no-op and does not
     create the file; no mutation => no write).
   - record_user_marketplace / remove_user_marketplace(_config) /
     MarketplaceConfigUpdate / RemoveMarketplaceConfigOutcome:
     config/src/marketplace_edit.rs (re-adding the same source keeps
     auto_update only; removing the last marketplace removes the
     [marketplaces] table; case-mismatched name is reported, not
     removed).
   - load_global_mcp_servers / ensure_no_inline_bearer_tokens:
     config/src/mcp_edit.rs (error wording verbatim).
   - set_project_trust_level: core/src/config/edit.rs (writes
     trust_level under [projects."<path>"]).

   Reuse note: ococ lib/jsonc_edit.ml is the same idea for JSONC
   (span replacement, comments survive, insert/delete formatting) and
   its approach is followed here, but its code cannot be carried over:
   it tokenizes JSONC objects, not TOML tables/dotted keys, and carries
   opencode config-update semantics (lion criterion).  ococ
   lib/config_update.ml likewise writes opencode JSON config.  This
   module is therefore new code over Codex_toml values; atomic write
   follows the write_atomically shape (temp file + rename) used
   upstream via codex_utils_path.

   Depth pass (vertical): the full ConfigEdit persistence engine of
   core/src/config/edit.rs + edit/document_helpers.rs + edit/bedrock.rs
   is transcribed below (all 19 edit variants, ConfigEditsBuilder,
   syntax_theme/tui_pet/session_picker/status_line/terminal_title/
   keymap/model_availability_nux constructors), multiline values are
   replaced as a whole span, inline-table entries are spliced in place
   preserving sibling decor byte-for-byte, [[skills.config]] /
   [[tool_suggest.disabled_tools]] array-of-tables are edited in place,
   and resolve_symlink_write_paths follows the full symlink chain with
   cycle detection (utils/path-utils).  preserve_decor recursion
   (core edit.rs) is transcribed: table-vs-table replacement keeps
   surviving keys' decor recursively, for inline tables entry by
   entry and for section tables line by line. *)

module T = Codex_toml

(* ---------- line model ---------- *)

let split_lines s =
  let lines = String.split_on_char '\n' s in
  (* drop the artificial final empty element from a trailing newline *)
  match List.rev lines with
  | "" :: rest -> List.rev rest
  | _ -> lines

(* An emptied document is the empty string (toml_edit renders a
   document with no items as ""), not a lone newline. *)
let join_lines = function
  | [] -> ""
  | lines -> String.concat "\n" lines ^ "\n"

let trim = String.trim

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

(* Document-style fidelity (toml_edit DocumentMut): a UTF-8 BOM,
   CRLF line endings and a missing final newline survive an edit;
   inserted lines adopt the document's line ending.  The line
   engine below works on LF text without a BOM. *)
let utf8_bom = "\xef\xbb\xbf"

let strip_bom text =
  if starts_with text utf8_bom then
    (String.sub text 3 (String.length text - 3), true)
  else (text, false)

let document_uses_crlf text =
  let rec go i crlf lf =
    if i >= String.length text then crlf > 0 && crlf >= lf
    else if text.[i] = '\n' then
      if i > 0 && text.[i - 1] = '\r' then go (i + 1) (crlf + 1) lf
      else go (i + 1) crlf (lf + 1)
    else go (i + 1) crlf lf
  in
  go 0 0 0

let to_crlf text =
  let buf = Buffer.create (String.length text + 16) in
  String.iteri
    (fun i c ->
      if c = '\n' && (i = 0 || text.[i - 1] <> '\r') then
        Buffer.add_string buf "\r\n"
      else Buffer.add_char buf c)
    text;
  Buffer.contents buf

let preserve_document_style original edit =
  let stripped, had_bom = strip_bom original in
  let result, changed = edit stripped in
  if not changed then (original, false)
  else
    let result =
      if document_uses_crlf stripped then to_crlf result else result
    in
    let result =
      if
        stripped <> ""
        && stripped.[String.length stripped - 1] <> '\n'
        && result <> ""
        && result.[String.length result - 1] = '\n'
      then
        let result = String.sub result 0 (String.length result - 1) in
        if result <> "" && result.[String.length result - 1] = '\r' then
          String.sub result 0 (String.length result - 1)
        else result
      else result
    in
    ((if had_bom then utf8_bom ^ result else result), true)

(* Parse a table header line "[a.b.\"c d\"]" / "[[a.b]]" into its key
   path, ignoring a trailing comment.  None for non-header lines. *)
let header_path line =
  let t = trim line in
  if starts_with t "[[" then None (* array-of-tables: not an edit target *)
  else if starts_with t "[" then
    match String.index_opt t ']' with
    | None -> None
    | Some close ->
        let inner = String.sub t 1 (close - 1) in
        (* reuse the TOML parser: "[inner]\nx=1" is not parseable for
           arbitrary inner, so parse dotted key via a synthetic doc *)
        let probe = "[" ^ inner ^ "]\n__occx_probe__ = 1\n" in
        (match T.parse probe with
        | Ok (T.Table entries) ->
            (* nested: walk down single-child tables to the probe *)
            let rec walk acc = function
              | [ ("__occx_probe__", _) ] -> Some (List.rev acc)
              | [ (k, T.Table sub) ] -> walk (k :: acc) sub
              | _ -> None
            in
            walk [] entries
        | _ -> None)
  else None

let is_header line = header_path line <> None || starts_with (trim line) "[["

(* Split "key.path = value # comment" into (key_path, value_text,
   comment_suffix).  The '=' search skips quoted key segments. *)
let split_assignment line =
  let n = String.length line in
  let rec find_eq i in_str =
    if i >= n then None
    else
      match line.[i] with
      | '"' -> find_eq (i + 1) (not in_str)
      | '\\' when in_str -> find_eq (i + 2) in_str
      | '=' when not in_str -> Some i
      | '#' when not in_str -> None
      | _ -> find_eq (i + 1) in_str
  in
  match find_eq 0 false with
  | None -> None
  | Some eq ->
      let key_text = trim (String.sub line 0 eq) in
      let rest = String.sub line (eq + 1) (n - eq - 1) in
      (* key path via synthetic document *)
      let probe = key_text ^ " = 1\n" in
      let key_path =
        match T.parse probe with
        | Ok (T.Table entries) ->
            let rec walk acc = function
              | [ (k, T.Integer _) ] -> Some (List.rev (k :: acc))
              | [ (k, T.Table sub) ] -> walk (k :: acc) sub
              | _ -> None
            in
            walk [] entries
        | _ -> None
      in
      (match key_path with
      | None -> None
      | Some kp ->
          (* trailing comment: '#' outside strings/brackets *)
          let m = String.length rest in
          let rec find_hash i in_str depth =
            if i >= m then None
            else
              match rest.[i] with
              | '"' -> find_hash (i + 1) (not in_str) depth
              | '\\' when in_str -> find_hash (i + 2) in_str depth
              | '[' | '{' when not in_str -> find_hash (i + 1) in_str (depth + 1)
              | ']' | '}' when not in_str ->
                  find_hash (i + 1) in_str (max 0 (depth - 1))
              | '#' when (not in_str) && depth = 0 -> Some i
              | _ -> find_hash (i + 1) in_str depth
          in
          let value_text, comment =
            match find_hash 0 false 0 with
            | Some h ->
                ( trim (String.sub rest 0 h),
                  " " ^ trim (String.sub rest h (m - h)) )
            | None -> (trim rest, "")
          in
          Some (kp, value_text, comment))

let key_to_string = T.key_to_string

let header_line path =
  "[" ^ String.concat "." (List.map key_to_string path) ^ "]"

let assignment_line key value comment =
  key_to_string key ^ " = " ^ T.value_to_string value ^ comment

(* Sections: (path, header_index option, first_line, last_line_exclusive)
   Root section has path [] and no header. *)
type section = {
  path : string list;
  header_idx : int option;
  start_idx : int; (* first content line *)
  end_idx : int; (* exclusive *)
}

let sections lines =
  let arr = Array.of_list lines in
  let n = Array.length arr in
  let rec go i current_path header_idx start acc =
    if i >= n then
      List.rev
        ({ path = current_path; header_idx; start_idx = start; end_idx = n }
         :: acc)
    else
      match header_path arr.(i) with
      | Some p ->
          let acc =
            { path = current_path; header_idx; start_idx = start; end_idx = i }
            :: acc
          in
          go (i + 1) p (Some i) (i + 1) acc
      | None ->
          if starts_with (trim arr.(i)) "[[" then
            (* array-of-tables starts an opaque section *)
            let acc =
              {
                path = current_path;
                header_idx;
                start_idx = start;
                end_idx = i;
              }
              :: acc
            in
            go (i + 1) [ "\000array" ] (Some i) (i + 1) acc
          else go (i + 1) current_path header_idx start acc
  in
  go 0 [] None 0 []

let find_section secs path = List.find_opt (fun s -> s.path = path) secs

let replace_line lines idx new_line =
  List.mapi (fun i l -> if i = idx then new_line else l) lines

let insert_at lines idx new_lines =
  let rec go i = function
    | [] -> if i = idx then new_lines else []
    | l :: rest ->
        if i = idx then new_lines @ (l :: rest) else l :: go (i + 1) rest
  in
  if idx >= List.length lines then lines @ new_lines else go 0 lines

let remove_range lines start stop =
  List.filteri (fun i _ -> i < start || i >= stop) lines


(* ---------- value span scanning (multiline values) ---------- *)

(* Last line index (inclusive) of the assignment starting at [idx]:
   tracks basic/literal/multiline strings, bracket depth and comments
   so multiline strings and arrays are replaced/removed as one span. *)
let assignment_end_line lines idx =
  let arr = Array.of_list lines in
  let n = Array.length arr in
  let state = ref `Normal in
  let depth = ref 0 in
  let rec scan_line i =
    if i >= n then n - 1
    else
      let line = arr.(i) in
      let len = String.length line in
      let rec go j =
        if j >= len then ()
        else
          match !state with
          | `Comment -> ()
          | `Basic -> (
              match line.[j] with
              | '\\' -> go (j + 2)
              | '"' ->
                  state := `Normal;
                  go (j + 1)
              | _ -> go (j + 1))
          | `Literal -> (
              match line.[j] with
              | '\'' ->
                  state := `Normal;
                  go (j + 1)
              | _ -> go (j + 1))
          | `Ml_basic ->
              if j + 2 < len && String.sub line j 3 = "\"\"\"" then (
                state := `Normal;
                go (j + 3))
              else if line.[j] = '\\' then go (j + 2)
              else go (j + 1)
          | `Ml_literal ->
              if j + 2 < len && String.sub line j 3 = "'''" then (
                state := `Normal;
                go (j + 3))
              else go (j + 1)
          | `Normal -> (
              match line.[j] with
              | '#' -> state := `Comment
              | '"' ->
                  if j + 2 < len && String.sub line j 3 = "\"\"\"" then (
                    state := `Ml_basic;
                    go (j + 3))
                  else (
                    state := `Basic;
                    go (j + 1))
              | '\'' ->
                  if j + 2 < len && String.sub line j 3 = "'''" then (
                    state := `Ml_literal;
                    go (j + 3))
                  else (
                    state := `Literal;
                    go (j + 1))
              | '[' | '{' ->
                  incr depth;
                  go (j + 1)
              | ']' | '}' ->
                  depth := max 0 (!depth - 1);
                  go (j + 1)
              | _ -> go (j + 1))
      in
      go 0;
      (match !state with
      | `Comment | `Basic | `Literal -> state := `Normal
      | _ -> ());
      if !state = `Normal && !depth = 0 then i else scan_line (i + 1)
  in
  scan_line idx

let span_trailing_comment lines idx =
  let arr = Array.of_list lines in
  let last = assignment_end_line lines idx in
  if last = idx then
    match split_assignment arr.(idx) with
    | Some (_, _, comment) -> comment
    | None -> ""
  else
    let line = arr.(last) in
    let len = String.length line in
    let rec find_hash j in_str =
      if j >= len then None
      else
        match line.[j] with
        | '"' -> find_hash (j + 1) (not in_str)
        | '\\' when in_str -> find_hash (j + 2) in_str
        | '#' when not in_str -> Some j
        | _ -> find_hash (j + 1) in_str
    in
    match find_hash 0 false with
    | Some h -> " " ^ trim (String.sub line h (len - h))
    | None -> ""

(* Find the assignment for exactly [path] (section or dotted key). *)
let find_assignment lines path =
  let arr = Array.of_list lines in
  let secs = sections lines in
  let found = ref None in
  List.iter
    (fun sec ->
      if !found = None then
        let plen = List.length sec.path in
        let rec take_drop n l =
          if n = 0 then ([], l)
          else
            match l with
            | [] -> ([], [])
            | x :: xs ->
                let a, b = take_drop (n - 1) xs in
                (x :: a, b)
        in
        let prefix, rel = take_drop plen path in
        if prefix = sec.path && rel <> [] then
          let i = ref sec.start_idx in
          while !found = None && !i < sec.end_idx do
            (match split_assignment arr.(!i) with
            | Some (kp, _, _) when kp = rel -> found := Some (sec, !i, rel)
            | _ -> ());
            incr i
          done)
    secs;
  !found

let assignment_value lines idx =
  let last = assignment_end_line lines idx in
  let span =
    List.filteri (fun i _ -> i >= idx && i <= last) lines
    |> String.concat "\n"
  in
  match T.parse (span ^ "\n") with
  | Ok doc -> (
      match split_assignment (List.nth lines idx) with
      | Some (kp, _, _) -> T.get_path kp doc
      | None -> None)
  | Error _ -> None

(* ---------- inline-table splicing (sibling decor preserved) ---------- *)

let top_level_spans s =
  let n = String.length s in
  let spans = ref [] in
  let start = ref 0 in
  let depth = ref 0 in
  let state = ref `Normal in
  let i = ref 0 in
  while !i < n do
    let c = s.[!i] in
    (match !state with
    | `Basic ->
        if c = '\\' then incr i else if c = '"' then state := `Normal
    | `Literal -> if c = '\'' then state := `Normal
    | `Normal -> (
        match c with
        | '"' -> state := `Basic
        | '\'' -> state := `Literal
        | '[' | '{' -> incr depth
        | ']' | '}' -> depth := max 0 (!depth - 1)
        | ',' when !depth = 0 ->
            spans := (!start, !i) :: !spans;
            start := !i + 1
        | _ -> ()));
    incr i
  done;
  if trim (String.sub s !start (n - !start)) <> "" then
    spans := (!start, n) :: !spans;
  List.rev !spans

let rec nested_inline rel value =
  match rel with
  | [] -> T.value_to_string value
  | [ k ] -> "{ " ^ key_to_string k ^ " = " ^ T.value_to_string value ^ " }"
  | k :: rest ->
      "{ " ^ key_to_string k ^ " = " ^ nested_inline rest value ^ " }"

let rec inline_set s rel value =
  let t = trim s in
  let n = String.length t in
  if n < 2 || t.[0] <> '{' || t.[n - 1] <> '}' then None
  else
    let inner = String.sub t 1 (n - 2) in
    match rel with
    | [] -> Some (T.value_to_string value)
    | key :: rest ->
        let entries = top_level_spans inner in
        let hit =
          List.find_map
            (fun (a, b) ->
              let entry = String.sub inner a (b - a) in
              match split_assignment (trim entry) with
              | Some (kp, _, _) when kp = [ key ] -> Some (a, b, entry)
              | _ -> None)
            entries
        in
        (match hit with
        | Some (a, b, entry) ->
            let eq = String.index entry '=' in
            let value_text =
              trim (String.sub entry (eq + 1) (String.length entry - eq - 1))
            in
            let new_value_text =
              if rest = [] then T.value_to_string value
              else
                match inline_set value_text rest value with
                | Some v -> v
                | None -> nested_inline rest value
            in
            let lead =
              let rec count i =
                if i < String.length entry && entry.[i] = ' ' then
                  count (i + 1)
                else i
              in
              String.make (count 0) ' '
            in
            (* preserve the entry's trailing decor whitespace *)
            let trail =
              let rec count i =
                if i >= 0 && (entry.[i] = ' ' || entry.[i] = '\t') then
                  count (i - 1)
                else String.length entry - 1 - i
              in
              String.make (count (String.length entry - 1)) ' '
            in
            let new_entry =
              lead ^ key_to_string key ^ " = " ^ new_value_text ^ trail
            in
            Some
              ("{"
              ^ String.sub inner 0 a
              ^ new_entry
              ^ String.sub inner b (String.length inner - b)
              ^ "}")
        | None ->
            let addition =
              key_to_string key ^ " = "
              ^ if rest = [] then T.value_to_string value
                else nested_inline rest value
            in
            if trim inner = "" then Some ("{ " ^ addition ^ " }")
            else Some ("{" ^ inner ^ ", " ^ addition ^ " }"))

let rec inline_remove s rel =
  let t = trim s in
  let n = String.length t in
  if n < 2 || t.[0] <> '{' || t.[n - 1] <> '}' then None
  else
    let inner = String.sub t 1 (n - 2) in
    match rel with
    | [] -> None
    | key :: rest ->
        let entries = top_level_spans inner in
        let hit =
          List.find_map
            (fun (a, b) ->
              let entry = String.sub inner a (b - a) in
              match split_assignment (trim entry) with
              | Some (kp, _, _) when kp = [ key ] -> Some (a, b, entry)
              | _ -> None)
            entries
        in
        (match hit with
        | None -> None
        | Some (a, b, entry) ->
            if rest <> [] then
              let eq = String.index entry '=' in
              let value_text =
                trim
                  (String.sub entry (eq + 1) (String.length entry - eq - 1))
              in
              match inline_remove value_text rest with
              | None -> None
              | Some new_value ->
                  let new_entry = " " ^ key_to_string key ^ " = " ^ new_value in
                  Some
                    ("{"
                    ^ String.sub inner 0 a
                    ^ new_entry
                    ^ String.sub inner b (String.length inner - b)
                    ^ "}")
            else
              if List.length entries = 1 then Some "{}"
              else
                (* splice the entry out with its comma, preserving
                   sibling decor (toml_edit retain): removing the
                   last entry takes the trailing decor with it *)
                let is_last =
                  match List.rev entries with
                  | (a', _) :: _ -> a' = a
                  | [] -> false
                in
                let inner' =
                  if is_last then String.sub inner 0 (a - 1)
                  else
                    String.sub inner 0 a
                    ^ String.sub inner (b + 1)
                        (String.length inner - b - 1)
                in
                Some ("{" ^ inner' ^ "}"))

let proper_prefixes path =
  let rec go acc = function
    | [] | [ _ ] -> List.rev acc
    | k :: rest ->
        let prefix = (match acc with [] -> [ k ] | p :: _ -> p @ [ k ]) in
        go (prefix :: acc) rest
  in
  List.rev (go [] path)

let drop_n n l =
  let rec go n = function
    | [] -> []
    | _ :: xs when n > 0 -> go (n - 1) xs
    | l -> l
  in
  go n l

(* Edit [path] through an inline-table (or scalar, upstream
   ensure_table_for_write) ancestor assignment. *)
let try_ancestor_set text path value =
  let lines = split_lines text in
  List.find_map
    (fun prefix ->
      let rel = drop_n (List.length prefix) path in
      match find_assignment lines prefix with
      | None -> None
      | Some (_sec, idx, rel_key) -> (
          let arr = Array.of_list lines in
          match split_assignment arr.(idx) with
          | None -> None
          | Some (_, value_text, comment) -> (
              match inline_set value_text rel value with
              | Some new_value ->
                  let key_text =
                    String.concat "." (List.map key_to_string rel_key)
                  in
                  Some
                    ( join_lines
                        (replace_line lines idx
                           (key_text ^ " = " ^ new_value ^ comment)),
                      true )
              | None ->
                  let toggle =
                    Codex_config_merge.structured_feature_toggle_field prefix
                  in
                  let preserved =
                    match (toggle, assignment_value lines idx) with
                    | Some toggle, Some (T.Boolean enabled)
                      when rel <> [ toggle ] ->
                        [
                          String.concat "."
                            (List.map key_to_string (rel_key @ [ toggle ]))
                          ^ " = " ^ string_of_bool enabled;
                        ]
                    | _ -> []
                  in
                  let dotted =
                    String.concat "."
                      (List.map key_to_string (rel_key @ rel))
                    ^ " = " ^ T.value_to_string value ^ comment
                  in
                  let last = assignment_end_line lines idx in
                  let lines =
                    insert_at (remove_range lines idx (last + 1)) idx
                      (preserved @ [ dotted ])
                  in
                  Some (join_lines lines, true))))
    (proper_prefixes path)

let try_ancestor_remove text path =
  let lines = split_lines text in
  List.find_map
    (fun prefix ->
      let rel = drop_n (List.length prefix) path in
      match find_assignment lines prefix with
      | None -> None
      | Some (_sec, idx, rel_key) -> (
          let arr = Array.of_list lines in
          match split_assignment arr.(idx) with
          | None -> None
          | Some (_, value_text, comment) -> (
              match inline_remove value_text rel with
              | None -> None
              | Some new_value ->
                  let key_text =
                    String.concat "." (List.map key_to_string rel_key)
                  in
                  Some
                    ( join_lines
                        (replace_line lines idx
                           (key_text ^ " = " ^ new_value ^ comment)),
                      true ))))
    (proper_prefixes path)

(* ----- array-of-tables blocks ([[path]]) ----- *)

type aot_block = {
  aot_path : string list;
  aot_header_idx : int;
  aot_end_idx : int; (* exclusive *)
}

let aot_header_path line =
  let t = trim line in
  if starts_with t "[[" then
    match String.index_opt t ']' with
    | Some close when close >= 2 ->
        let inner = String.sub t 2 (close - 2) in
        let probe = "[" ^ inner ^ "]\n__occx_probe__ = 1\n" in
        (match T.parse probe with
        | Ok (T.Table entries) ->
            let rec walk acc = function
              | [ ("__occx_probe__", _) ] -> Some (List.rev acc)
              | [ (k, T.Table sub) ] -> walk (k :: acc) sub
              | _ -> None
            in
            walk [] entries
        | _ -> None)
    | _ -> None
  else None

let aot_blocks lines =
  let arr = Array.of_list lines in
  let n = Array.length arr in
  let starts =
    List.filter_map
      (fun i ->
        match aot_header_path arr.(i) with
        | Some path -> Some (i, path)
        | None -> if is_header arr.(i) then Some (i, []) else None)
      (List.init n (fun i -> i))
  in
  List.filter_map
    (fun (i, path) ->
      if path = [] then None
      else
        let end_idx =
          match List.find_opt (fun (j, _) -> j > i) starts with
          | Some (j, _) -> j
          | None -> n
        in
        Some { aot_path = path; aot_header_idx = i; aot_end_idx = end_idx })
    starts

let aot_block_value lines block =
  let body =
    List.filteri
      (fun i _ -> i > block.aot_header_idx && i < block.aot_end_idx)
      lines
    |> String.concat "\n"
  in
  match T.parse (body ^ "\n") with Ok v -> v | Error _ -> T.Table []


(* ---------- preserve_decor recursion (core edit.rs) ----------
   Table-vs-table replacement keeps each surviving key's decor
   (leaf/dotted spacing, key spelling, trailing comment) and
   recurses into nested tables; value-vs-value keeps the value
   decor.  Here: inline tables recurse entry by entry, section
   tables recurse line by line. *)

let rec preserve_decor_value existing_text value =
  let t = trim existing_text in
  match value with
  | T.Table entries
    when String.length t >= 2 && t.[0] = '{'
         && t.[String.length t - 1] = '}' ->
      let inner = String.sub t 1 (String.length t - 2) in
      let existing_entries =
        List.filter_map
          (fun (a, b) ->
            let entry = String.sub inner a (b - a) in
            match split_assignment (trim entry) with
            | Some ([ key ], _, _) -> Some (key, entry)
            | _ -> None)
          (top_level_spans inner)
      in
      if entries = [] then "{}"
      else
        let rendered =
          List.map
            (fun (key, new_value) ->
              match List.assoc_opt key existing_entries with
              | None -> key_to_string key ^ " = " ^ T.value_to_string new_value
              | Some entry -> (
                  match String.index_opt entry '=' with
                  | None ->
                      key_to_string key ^ " = "
                      ^ T.value_to_string new_value
                  | Some eq ->
                      let prefix = String.sub entry 0 (eq + 1) in
                      let rest =
                        String.sub entry (eq + 1)
                          (String.length entry - eq - 1)
                      in
                      let lead_len =
                        let rec count i =
                          if i < String.length rest && rest.[i] = ' '
                          then count (i + 1)
                          else i
                        in
                        count 0
                      in
                      let old_value_text =
                        trim
                          (String.sub rest lead_len
                             (String.length rest - lead_len))
                      in
                      trim prefix ^ " "
                      ^ preserve_decor_value old_value_text new_value))
            entries
        in
        "{ " ^ String.concat ", " rendered ^ " }"
  | T.Array values when String.length t >= 2 && t.[0] = '[' ->
      (* array decor: elementwise recursion when lengths match *)
      let inner = String.sub t 1 (String.length t - 2) in
      let existing =
        List.map
          (fun (a, b) -> trim (String.sub inner a (b - a)))
          (top_level_spans inner)
      in
      if List.length existing = List.length values && values <> [] then
        "[ "
        ^ String.concat ", "
            (List.map2 preserve_decor_value existing values)
        ^ " ]"
      else T.value_to_string value
  | _ -> T.value_to_string value

(* Lookup [key_path] in replacement [entries] (nested tables). *)
let lookup_entries entries key_path =
  let rec go entries = function
    | [] -> None
    | [ key ] -> List.assoc_opt key entries
    | key :: rest -> (
        match List.assoc_opt key entries with
        | Some (T.Table sub) -> go sub rest
        | _ -> None)
  in
  go entries key_path

(* Flatten a replacement table to dotted leaf assignments, skipping
   leaves already rendered from existing dotted lines ([seen] holds
   full relative paths).  Empty tables render as {} leaves. *)
let dotted_additions seen prefix entries =
  let rec go prefix entries =
    List.concat_map
      (fun (key, value) ->
        let path = prefix @ [ key ] in
        match value with
        | T.Table (_ :: _ as sub) -> go path sub
        | _ ->
            if List.mem path seen then []
            else
              [
                String.concat "." (List.map key_to_string path)
                ^ " = " ^ T.value_to_string value;
              ])
      entries
  in
  go prefix entries

(* Rewrite one table body (section or [[array]] element) against
   replacement [entries]: surviving single and dotted assignments
   keep their key spelling/spacing (dotted_decor/leaf_decor) and
   trailing comment, removed keys drop, new keys append (as dotted
   leaves when the head key already renders dotted).  [has_nested]
   reports whether a nested [section]/[[array]] exists for a key,
   in which case that key renders there, not in this body.
   Returns (body_lines, keys_rendered_in_nested). *)
let rewrite_table_body lines start_idx end_idx entries has_nested =
  let arr = Array.of_list lines in
  let kept = ref [] in
  let seen = ref [] in
  let dotted_seen = ref [] in
  let dotted_heads = ref [] in
  let nested_keys = ref [] in
  let i = ref start_idx in
  while !i < end_idx do
    let line = arr.(!i) in
    match split_assignment line with
    | Some (key_path, _value_text, comment) -> (
        let last = assignment_end_line lines !i in
        let rewrite new_value =
          let span_text =
            List.filteri (fun j _ -> j >= !i && j <= last) lines
            |> String.concat "\n"
          in
          let old_value_text =
            match String.index_opt span_text '=' with
            | Some eq ->
                trim
                  (String.sub span_text (eq + 1)
                     (String.length span_text - eq - 1))
            | None -> ""
          in
          let key_prefix =
            match String.index_opt line '=' with
            | Some eq -> String.sub line 0 (eq + 1)
            | None ->
                String.concat "." (List.map key_to_string key_path)
                ^ " ="
          in
          kept :=
            (key_prefix ^ " "
            ^ preserve_decor_value old_value_text new_value
            ^ comment)
            :: !kept
        in
        (match key_path with
        | [ key ] -> (
            match List.assoc_opt key entries with
            | Some ((T.Table _ | T.Array _) as _value)
              when has_nested key ->
                nested_keys := key :: !nested_keys;
                seen := key :: !seen
            | Some new_value ->
                seen := key :: !seen;
                rewrite new_value
            | None -> ())
        | head :: _ -> (
            (* dotted assignment: preserve_decor keeps the dotted
               key decor; the leaf survives iff it exists in the
               replacement table *)
            match lookup_entries entries key_path with
            | Some new_value
              when (match List.assoc_opt head entries with
                   | Some (T.Table _) -> true
                   | _ -> false) ->
                dotted_seen := key_path :: !dotted_seen;
                if not (List.mem head !dotted_heads) then
                  dotted_heads := head :: !dotted_heads;
                rewrite new_value
            | _ -> ())
        | [] -> ());
        i := last + 1)
    | None ->
        kept := line :: !kept;
        incr i
  done;
  let additions =
    List.concat_map
      (fun (key, value) ->
        if List.mem key !seen then []
        else if has_nested key then begin
          nested_keys := key :: !nested_keys;
          []
        end
        else
          match value with
          | T.Table sub when List.mem key !dotted_heads ->
              dotted_additions !dotted_seen [ key ] sub
          | _ -> [ assignment_line key value "" ])
      entries
  in
  (List.rev !kept @ additions, !nested_keys)

(* Replace [[path]] array-of-tables blocks with [tables],
   preserving each surviving element's header line and body decor
   (preserve_decor recursion into TomlItem::ArrayOfTables),
   including nested [path.sub] sections and [[path.sub]]
   array-of-tables that belong to an element: those chunks are
   rewritten against the element's replacement table (dropped
   when their key is removed or their element is surplus).
   Surplus blocks drop; extra tables append new blocks after the
   last existing one, rendering nested tables as sections.
   None when no such blocks. *)
let replace_array_of_tables text path tables =
  let lines = split_lines text in
  let arr = Array.of_list lines in
  let n = Array.length arr in
  let header_of line =
    match aot_header_path line with
    | Some p -> Some (`Aot, p)
    | None -> (
        match header_path line with
        | Some p -> Some (`Section, p)
        | None -> None)
  in
  let is_prefix prefix p =
    let rec go = function
      | [], _ -> true
      | _ :: _, [] -> false
      | a :: rest, b :: rest' -> a = b && go (rest, rest')
    in
    go (prefix, p)
  in
  let drop_prefix prefix p =
    let rec go = function
      | [], rest -> rest
      | _ :: rest, _ :: rest' -> go (rest, rest')
      | _ -> []
    in
    go (prefix, p)
  in
  (* element spans: [[path]] header plus following nested
     [path.*] / [[path.*]] chunks, up to the next header that is
     not nested under [path] *)
  let element_starts =
    List.filter
      (fun i -> header_of arr.(i) = Some (`Aot, path))
      (List.init n (fun i -> i))
  in
  match element_starts with
  | [] -> None
  | _ ->
      let span_end start =
        let rec go i =
          if i >= n then n
          else
            match header_of arr.(i) with
            | Some (_, p)
              when p <> path && is_prefix path p
                   && List.length p > List.length path ->
                go (i + 1)
            | Some _ -> i
            | None -> go (i + 1)
        in
        go (start + 1)
      in
      let spans =
        List.map (fun start -> (start, span_end start)) element_starts
      in
      let tables_arr = Array.of_list tables in
      let out = ref [] in
      let emit line = out := line :: !out in
      let render_appended_element index =
        emit
          ("[["
          ^ String.concat "." (List.map key_to_string path)
          ^ "]]");
        let rec render_table prefix entries =
          List.iter
            (fun (key, value) ->
              match value with
              | T.Table sub ->
                  emit (header_line (prefix @ [ key ]));
                  render_table (prefix @ [ key ]) sub
              | T.Array values
                when values <> []
                     && List.for_all
                          (function T.Table _ -> true | _ -> false)
                          values ->
                  List.iter
                    (fun value ->
                      match value with
                      | T.Table sub ->
                          emit
                            ("[["
                            ^ String.concat "."
                                (List.map key_to_string
                                   (prefix @ [ key ]))
                            ^ "]]");
                          render_table (prefix @ [ key ]) sub
                      | _ -> ())
                    values
              | _ -> emit (assignment_line key value ""))
            entries
        in
        (* scalar/array leaves first so sections follow, as
           toml_edit renders a fresh table *)
        let leaves, nested =
          List.partition
            (fun (_, value) ->
              match value with
              | T.Table _ -> false
              | T.Array values ->
                  not
                    (values <> []
                    && List.for_all
                         (function T.Table _ -> true | _ -> false)
                         values)
              | _ -> true)
            tables_arr.(index)
        in
        render_table path leaves;
        render_table path nested
      in
      let rewrite_element index start stop =
        let entries = tables_arr.(index) in
        emit arr.(start);
        (* chunks inside the span: (kind, rel_path, header_idx,
           body_start, body_end) *)
        let chunk_starts =
          List.filter
            (fun i ->
              i > start && i < stop && header_of arr.(i) <> None)
            (List.init (stop - start) (fun i -> start + i))
        in
        let first_chunk =
          match chunk_starts with [] -> stop | i :: _ -> i
        in
        let chunks =
          List.mapi
            (fun ci header_idx ->
              let kind, p =
                Option.get (header_of arr.(header_idx))
              in
              let body_end =
                if ci + 1 < List.length chunk_starts then
                  List.nth chunk_starts (ci + 1)
                else stop
              in
              (kind, drop_prefix path p, header_idx, body_end))
            chunk_starts
        in
        let has_nested rel key =
          List.exists
            (fun (_, chunk_rel, _, _) -> chunk_rel = rel @ [ key ])
            chunks
        in
        let body, _ =
          rewrite_table_body lines (start + 1) first_chunk entries
            (has_nested [])
        in
        List.iter emit body;
        (* nested chunks in document order; [[path.k]] chunks
           consume replacement tables element by element *)
        let aot_counts = Hashtbl.create 8 in
        List.iter
          (fun (kind, rel, header_idx, body_end) ->
            match (kind, lookup_entries entries rel) with
            | `Section, Some (T.Table sub) ->
                emit arr.(header_idx);
                let body, _ =
                  rewrite_table_body lines (header_idx + 1) body_end
                    sub (has_nested rel)
                in
                List.iter emit body
            | `Aot, Some (T.Array values) ->
                let sub_tables =
                  List.filter_map
                    (function T.Table e -> Some e | _ -> None)
                    values
                in
                let occurrence =
                  Option.value
                    (Hashtbl.find_opt aot_counts rel)
                    ~default:0
                in
                Hashtbl.replace aot_counts rel (occurrence + 1);
                if occurrence < List.length sub_tables then begin
                  emit arr.(header_idx);
                  let body, _ =
                    rewrite_table_body lines (header_idx + 1)
                      body_end
                      (List.nth sub_tables occurrence)
                      (has_nested rel)
                  in
                  List.iter emit body
                end
            | _ -> (* key removed or shape changed: drop chunk *)
                ())
          chunks;
        (* replacement [[path.k]] tables beyond the existing
           chunk count append at the end of the element *)
        List.iter
          (fun (key, value) ->
            match value with
            | T.Array values
              when List.exists
                     (fun (_, rel, _, _) -> rel = [ key ])
                     chunks ->
                let sub_tables =
                  List.filter_map
                    (function T.Table e -> Some e | _ -> None)
                    values
                in
                let existing =
                  Option.value
                    (Hashtbl.find_opt aot_counts [ key ])
                    ~default:0
                in
                for i = existing to List.length sub_tables - 1 do
                  emit
                    ("[["
                    ^ String.concat "."
                        (List.map key_to_string (path @ [ key ]))
                    ^ "]]");
                  List.iter
                    (fun (k, v) -> emit (assignment_line k v ""))
                    (List.nth sub_tables i)
                done
            | _ -> ())
          entries
      in
      let element_index = ref 0 in
      let i = ref 0 in
      let last_span_end = snd (List.hd (List.rev spans)) in
      while !i < n do
        match List.find_opt (fun (start, _) -> start = !i) spans with
        | Some (start, stop) ->
            let index = !element_index in
            incr element_index;
            if index < Array.length tables_arr then
              rewrite_element index start stop;
            i := stop;
            if !i = last_span_end then
              for index = List.length spans
                  to Array.length tables_arr - 1 do
                render_appended_element index
              done
        | None ->
            emit arr.(!i);
            incr i
      done;
      Some (join_lines (List.rev !out))

(* Replace the [path] section table with [entries], preserving
   surviving keys' line decor and comments (preserve_decor for
   TomlItem::Table), including dotted assignments.  Returns None
   when no such section. *)
let rec replace_section_table text path entries =
  let lines = split_lines text in
  let secs = sections lines in
  match find_section secs path with
  | None -> None
  | Some sec ->
      let has_nested key =
        find_section secs (path @ [ key ]) <> None
        || List.exists
             (fun b -> b.aot_path = path @ [ key ])
             (aot_blocks lines)
      in
      let body, _nested_keys =
        rewrite_table_body lines sec.start_idx sec.end_idx entries
          has_nested
      in
      let new_lines =
        List.filteri (fun j _ -> j < sec.start_idx) lines
        @ body
        @ List.filteri (fun j _ -> j >= sec.end_idx) lines
      in
      let text = join_lines new_lines in
      (* recurse into surviving nested sections and [[arrays]] *)
      let text =
        List.fold_left
          (fun text (key, value) ->
            match value with
            | T.Table sub_entries -> (
                match
                  replace_section_table text (path @ [ key ])
                    sub_entries
                with
                | Some replaced -> replaced
                | None -> text)
            | T.Array values
              when List.for_all
                     (function T.Table _ -> true | _ -> false)
                     values -> (
                let tables =
                  List.filter_map
                    (function T.Table e -> Some e | _ -> None)
                    values
                in
                match
                  replace_array_of_tables text (path @ [ key ]) tables
                with
                | Some replaced -> replaced
                | None -> text)
            | _ -> text)
          text entries
      in
      Some text

(* ---------- core edit operations (pure, on document text) ---------- *)

(* Set [path] (full key path, length >= 1) to [value].  Returns
   (new_text, mutated).  Existing single-line assignment: replace the
   value span, preserving the line's key spelling and trailing comment
   (upstream decor preservation).  Missing key in an existing section:
   append at the section end.  Missing section: append header + key at
   document end (implicit parents, as toml_edit). *)
let rec set_value_unstyled text path value =
  match path with
  | [] -> (text, false)
  | _ -> (
      match value with
      | T.Table entries -> (
          match replace_section_table text path entries with
          | Some replaced -> (replaced, replaced <> text)
          | None -> set_value_assignment text path value)
      | T.Array values
        when values <> []
             && List.for_all
                  (function T.Table _ -> true | _ -> false)
                  values -> (
          let tables =
            List.filter_map
              (function T.Table e -> Some e | _ -> None)
              values
          in
          match replace_array_of_tables text path tables with
          | Some replaced -> (replaced, replaced <> text)
          | None -> set_value_assignment text path value)
      | _ -> set_value_assignment text path value)

and set_value_assignment text path value =
  match path with
  | [] -> (text, false)
  | _ ->
      let lines = split_lines text in
      let arr = Array.of_list lines in
      let secs = sections lines in
      let parent_path, key =
        let rec split acc = function
          | [ k ] -> (List.rev acc, k)
          | k :: rest -> split (k :: acc) rest
          | [] -> (List.rev acc, "")
        in
        split [] path
      in
      (* 1. existing assignment, in its section or as a dotted key in an
            ancestor section *)
      let found = ref None in
      List.iter
        (fun sec ->
          if !found = None then
            let plen = List.length sec.path in
            let rec take n = function
              | [] -> []
              | x :: xs -> if n = 0 then [] else x :: take (n - 1) xs
            in
            if take plen path = sec.path then
              let rel =
                let rec drop n = function
                  | [] -> []
                  | _ :: xs as l -> if n = 0 then l else drop (n - 1) xs
                in
                drop plen path
              in
              for i = sec.start_idx to sec.end_idx - 1 do
                if !found = None then
                  match split_assignment arr.(i) with
                  | Some (kp, _v, comment) when kp = rel ->
                      found := Some (i, comment, kp)
                  | _ -> ()
              done)
        secs;
      (match !found with
      | Some (idx, _comment, kp) ->
          let comment = span_trailing_comment lines idx in
          let key_text =
            String.concat "." (List.map key_to_string kp)
          in
          let last0 = assignment_end_line lines idx in
          let span_text =
            List.filteri (fun j _ -> j >= idx && j <= last0) lines
            |> String.concat "\n"
          in
          let old_value_text =
            match String.index_opt span_text '=' with
            | Some eq ->
                trim
                  (String.sub span_text (eq + 1)
                     (String.length span_text - eq - 1))
            | None -> ""
          in
          (* Single-line assignment: preserve_decor keeps the
             original key spelling/spacing and the value decor
             (prefix spaces after '=', suffix before the comment),
             replacing only the value token (plugin_edit.rs
             preserve_decor / toml_edit decor). *)
          let new_line =
            let last1 = assignment_end_line lines idx in
            if last1 <> idx then
              key_text ^ " = "
              ^ preserve_decor_value old_value_text value
              ^ comment
            else
              let line = arr.(idx) in
              match split_assignment line with
              | Some (_, value_text, _) -> (
                  match String.index_opt line '=' with
                  | Some eq ->
                      let after_eq =
                        String.sub line (eq + 1)
                          (String.length line - eq - 1)
                      in
                      let lead =
                        let rec count i =
                          if
                            i < String.length after_eq
                            && (after_eq.[i] = ' ' || after_eq.[i] = '\t')
                          then count (i + 1)
                          else i
                        in
                        count 0
                      in
                      let value_start = eq + 1 + lead in
                      if
                        value_start + String.length value_text
                        <= String.length line
                        && String.sub line value_start
                             (String.length value_text)
                           = value_text
                      then
                        String.sub line 0 value_start
                        ^ preserve_decor_value value_text value
                        ^ String.sub line
                            (value_start + String.length value_text)
                            (String.length line - value_start
                           - String.length value_text)
                      else
                        key_text ^ " = "
                        ^ preserve_decor_value old_value_text value
                        ^ comment
                  | None ->
                      key_text ^ " = "
                      ^ preserve_decor_value old_value_text value
                      ^ comment)
              | None ->
                  key_text ^ " = "
                  ^ preserve_decor_value old_value_text value
                  ^ comment
          in
          let last = assignment_end_line lines idx in
          if last = idx && new_line = arr.(idx) then (text, false)
          else
            ( join_lines
                (insert_at (remove_range lines idx (last + 1)) idx
                   [ new_line ]),
              true )
      | None -> (
          match try_ancestor_set text path value with
          | Some result -> result
          | None -> (
          match find_section secs parent_path with
          | Some sec ->
              (* insert before trailing blank lines of the section *)
              let rec back i =
                if i > sec.start_idx && trim arr.(i - 1) = "" then back (i - 1)
                else i
              in
              let at = back sec.end_idx in
              ( join_lines
                  (insert_at lines at [ assignment_line key value "" ]),
                true )
          | None ->
              let prefix = if lines = [] || trim (List.nth lines (List.length lines - 1)) = "" then [] else [ "" ] in
              ( join_lines
                  (lines @ prefix
                  @ [ header_line parent_path; assignment_line key value "" ]),
                true ))))

(* toml_edit decor (oracle-probed via `mcp remove`): the
   blank/comment block immediately above a [table] header is that
   table's decor prefix and is removed with the table (the
   separator blank its own `mcp add` inserted, an attached comment
   block, a document-leading comment above the first table).  The
   blank/comment block at the end of the removed section's body is
   the following section's decor prefix (or the document trailing
   decor at EOF) and survives -- except when the following section
   is a sibling under the same parent table: removing the first
   sibling drops that block entirely (the new first child's decor
   is normalized away), and removing a later sibling drops its
   comment lines but keeps its blank lines. *)
let is_decor_line line =
  let t = trim line in
  t = "" || starts_with t "#"

let table_decor_prefix_start lines header_idx =
  let arr = Array.of_list lines in
  let rec go i =
    if i <= 0 then 0
    else if is_decor_line arr.(i - 1) then go (i - 1)
    else i
  in
  go header_idx

(* Line indices to drop when removing section [sec] from [lines]
   (whose section list is [secs]): decor prefix + header + body,
   with the trailing decor block handled as above. *)
let table_removal_drop_lines lines secs sec =
  let arr = Array.of_list lines in
  let start =
    match sec.header_idx with
    | Some h -> table_decor_prefix_start lines h
    | None -> sec.start_idx
  in
  let rec trailing_start i =
    if i > sec.start_idx && is_decor_line arr.(i - 1) then
      trailing_start (i - 1)
    else i
  in
  let trailing = trailing_start sec.end_idx in
  let parent_path path =
    match List.rev path with _ :: rest -> List.rev rest | [] -> []
  in
  let next_section =
    List.find_opt
      (fun s ->
        match s.header_idx with
        | Some h -> h >= sec.end_idx
        | None -> false)
      secs
  in
  let sibling_next =
    match next_section with
    | Some next ->
        parent_path next.path = parent_path sec.path
        && next.path <> sec.path
    | None -> false
  in
  let first_sibling =
    not
      (List.exists
         (fun s ->
           s.path <> sec.path
           && parent_path s.path = parent_path sec.path
           && (match s.header_idx with
               | Some h -> h < sec.start_idx
               | None -> false))
         secs)
  in
  let stop, drop_trailing_comments =
    if sibling_next && first_sibling then (sec.end_idx, false)
    else if sibling_next then (trailing, true)
    else (trailing, false)
  in
  let rec range i acc =
    if i >= stop then acc else range (i + 1) (i :: acc)
  in
  let dropped = range start [] in
  if drop_trailing_comments then
    let rec comments i acc =
      if i >= sec.end_idx then acc
      else
        comments (i + 1)
          (if starts_with (trim arr.(i)) "#" then i :: acc else acc)
    in
    comments trailing dropped
  else dropped

(* Remove the assignment at [path]; also removes the section header if
   the section becomes empty and [prune_empty_section].  Returns
   (new_text, removed). *)
let remove_key_unstyled ?(prune_empty_section = false) text path =
  match path with
  | [] -> (text, false)
  | _ ->
      let lines = split_lines text in
      let arr = Array.of_list lines in
      let secs = sections lines in
      let found = ref None in
      List.iter
        (fun sec ->
          if !found = None then
            let plen = List.length sec.path in
            let rec take_drop n l =
              if n = 0 then ([], l)
              else
                match l with
                | [] -> ([], [])
                | x :: xs ->
                    let a, b = take_drop (n - 1) xs in
                    (x :: a, b)
            in
            let prefix, rel = take_drop plen path in
            if prefix = sec.path then
              for i = sec.start_idx to sec.end_idx - 1 do
                if !found = None then
                  match split_assignment arr.(i) with
                  | Some (kp, _, _) when kp = rel -> found := Some (sec, i)
                  | _ -> ()
              done)
        secs;
      (match !found with
      | None -> (
          match try_ancestor_remove text path with
          | Some result -> result
          | None -> (text, false))
      | Some (sec, idx) ->
          let lines =
            remove_range lines idx (assignment_end_line lines idx + 1)
          in
          if prune_empty_section && sec.path <> [] then
            (* re-scan: if the section now has no assignments, drop it *)
            let secs2 = sections lines in
            match find_section secs2 sec.path with
            | Some sec2 ->
                let arr2 = Array.of_list lines in
                let has_assignment = ref false in
                for i = sec2.start_idx to sec2.end_idx - 1 do
                  if split_assignment arr2.(i) <> None then
                    has_assignment := true
                done;
                if not !has_assignment then
                  let drop = table_removal_drop_lines lines secs2 sec2 in
                  ( join_lines
                      (List.filteri
                         (fun i _ -> not (List.mem i drop))
                         lines),
                    true )
                else (join_lines lines, true)
            | None -> (join_lines lines, true)
          else (join_lines lines, true))

(* Remove a whole [table] section (header + body), plus any nested
   sub-sections.  Returns (new_text, removed). *)
let remove_table_unstyled text path =
  let lines = split_lines text in
  let secs = sections lines in
  let is_prefix p =
    let rec go a b =
      match (a, b) with
      | [], _ -> true
      | x :: xs, y :: ys -> x = y && go xs ys
      | _ -> false
    in
    go path p
  in
  let targets = List.filter (fun s -> s.path <> [] && is_prefix s.path) secs in
  (* A table can also be spelled as dotted assignments under an
     ancestor section (multi_agent_v2.enabled = ... under
     [features]) or as an inline-table assignment; toml_edit
     removal drops those entries too, so clearing a structured
     feature actually clears it. *)
  let arr = Array.of_list lines in
  let dotted_drop = ref [] in
  List.iter
    (fun sec ->
      for i = sec.start_idx to sec.end_idx - 1 do
        match split_assignment arr.(i) with
        | Some (kp, _, _) ->
            let full = sec.path @ kp in
            if
              is_prefix full
              && (full <> path
                 ||
                 match assignment_value lines i with
                 | Some (T.Table _) -> true
                 | _ -> false)
            then
              for j = i to assignment_end_line lines i do
                dotted_drop := j :: !dotted_drop
              done
        | None -> ()
      done)
    secs;
  match (targets, !dotted_drop) with
  | [], [] -> (text, false)
  | _ ->
      let drop = Array.make (List.length lines) false in
      List.iter (fun i -> drop.(i) <- true) !dotted_drop;
      List.iter
        (fun s ->
          List.iter
            (fun i -> drop.(i) <- true)
            (table_removal_drop_lines lines secs s))
        targets;
      ( join_lines (List.filteri (fun i _ -> not drop.(i)) lines),
        true )

let get_value text path =
  match T.parse text with
  | Ok doc -> T.get_path path doc
  | Error _ -> None

let set_value text path value =
  preserve_document_style text (fun text -> set_value_unstyled text path value)

let remove_key ?(prune_empty_section = false) text path =
  preserve_document_style text (fun text ->
      remove_key_unstyled ~prune_empty_section text path)

let remove_table text path =
  preserve_document_style text (fun text -> remove_table_unstyled text path)

(* ---------- file IO (upstream read_or_create + atomic write) ---------- *)

let config_toml_file = "config.toml"

(* std::io::Error Display shape: "<strerror> (os error <errno>)". *)
let errno_of_unix_error = function
  | Unix.EPERM -> 1
  | Unix.ENOENT -> 2
  | Unix.EINTR -> 4
  | Unix.EIO -> 5
  | Unix.EACCES -> 13
  | Unix.EEXIST -> 17
  | Unix.ENOTDIR -> 20
  | Unix.EISDIR -> 21
  | Unix.EINVAL -> 22
  | Unix.ENOSPC -> 28
  | Unix.EROFS -> 30
  | Unix.ENAMETOOLONG -> 36
  | Unix.ELOOP -> 40
  | _ -> 1

let io_error_string err =
  Printf.sprintf "%s (os error %d)" (Unix.error_message err)
    (errno_of_unix_error err)

(* read_or_create_document (plugin_edit.rs / marketplace_edit.rs):
   NotFound reads as an empty document; every other io error
   (ENOTDIR under a file, EISDIR, EACCES, ELOOP) propagates, and a
   parse failure is InvalidData carrying the toml error. *)
let read_or_create path =
  match Unix.openfile path [ Unix.O_RDONLY ] 0 with
  | exception Unix.Unix_error (Unix.ENOENT, _, _) -> Ok ""
  | exception Unix.Unix_error (err, _, _) -> Error (io_error_string err)
  | fd -> (
      let buf = Buffer.create 4096 in
      let chunk = Bytes.create 8192 in
      let rec loop () =
        match Unix.read fd chunk 0 (Bytes.length chunk) with
        | 0 -> Ok (Buffer.contents buf)
        | n ->
            Buffer.add_subbytes buf chunk 0 n;
            loop ()
        | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
        | exception Unix.Unix_error (err, _, _) ->
            Error (io_error_string err)
      in
      let result = loop () in
      Unix.close fd;
      match result with
      | Error _ as e -> e
      | Ok raw -> (
          match T.parse raw with
          | Ok _ -> Ok raw
          | Error e -> Error e.message))

(* create_dir_all: an existing directory is fine, an existing
   file is an error. *)
let ensure_dir dir =
  let rec go d =
    if d <> "" && d <> "." then
      if Sys.file_exists d then (
        if not (Sys.is_directory d) then
          raise (Unix.Unix_error (Unix.EEXIST, "create_dir_all", d)))
      else (
        go (Filename.dirname d);
        try Unix.mkdir d 0o755
        with Unix.Unix_error (Unix.EEXIST, _, _) ->
          if not (Sys.is_directory d) then
            raise (Unix.Unix_error (Unix.EEXIST, "create_dir_all", d)))
  in
  go dir

(* write_atomically (utils/path-utils): create_dir_all(parent),
   temp file in the parent, rename over the destination. *)
let write_atomically path contents =
  let dir = Filename.dirname path in
  ensure_dir dir;
  let tmp = Filename.temp_file ~temp_dir:dir ".config.toml." ".tmp" in
  let oc = open_out_bin tmp in
  output_string oc contents;
  close_out oc;
  Unix.rename tmp path

(* Plain fs::write (marketplace_edit.rs): truncate/create in
   place, following a symlink at the destination. *)
let write_plain path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let with_io_errors f =
  match f () with
  | result -> result
  | exception Unix.Unix_error (err, _, _) -> Error (io_error_string err)
  | exception Sys_error message -> Error message

(* ---------- symlink write paths (utils/path-utils) ---------- *)

type symlink_write_paths = { read_path : string option; write_path : string }

(* resolve_symlink_write_paths: follow the symlink chain guarding
   against cycles; on cycle / metadata error, read_path is None and
   write_path is the original root. *)
let resolve_symlink_write_paths path =
  let root =
    if Filename.is_relative path then Filename.concat (Sys.getcwd ()) path
    else path
  in
  let normalize p =
    let parts = String.split_on_char '/' p in
    let rec go acc = function
      | [] -> List.rev acc
      | ("" | ".") :: rest -> go acc rest
      | ".." :: rest -> (
          match acc with _ :: acc' -> go acc' rest | [] -> go acc rest)
      | part :: rest -> go (part :: acc) rest
    in
    "/" ^ String.concat "/" (go [] parts)
  in
  let root = normalize root in
  let rec loop visited current =
    match Unix.lstat current with
    | exception Unix.Unix_error (Unix.ENOENT, _, _) ->
        { read_path = Some current; write_path = current }
    | exception Unix.Unix_error _ -> { read_path = None; write_path = root }
    | stats ->
        if stats.Unix.st_kind <> Unix.S_LNK then
          { read_path = Some current; write_path = current }
        else if List.mem current visited then
          { read_path = None; write_path = root }
        else
          match Unix.readlink current with
          | exception Unix.Unix_error _ ->
              { read_path = None; write_path = root }
          | target ->
              let next =
                if Filename.is_relative target then
                  normalize (Filename.concat (Filename.dirname current) target)
                else normalize target
              in
              loop (current :: visited) next
  in
  loop [] root

(* ---------- assoc / reconstruction helpers for edit bodies ---------- *)

let assoc_replace_or_append key value entries =
  if List.mem_assoc key entries then
    List.map (fun (k, v) -> if k = key then (k, value) else (k, v)) entries
  else entries @ [ (key, value) ]

let assoc_remove key entries =
  List.filter (fun (k, _) -> k <> key) entries

let table_entries_of = function T.Table entries -> entries | _ -> []

(* Value-level reconstruction fallback for document shapes the
   line surgery cannot splice (dotted/inline/array-of-tables
   ancestors): the parsed state is exact, comments/formatting of
   the exotic shape are not (registered long tail). *)
let reconstruct_document text transform =
  match T.parse text with
  | Ok (T.Table entries) -> T.to_string (T.Table (transform entries))
  | _ -> text

let parsed_root_entries text =
  match T.parse text with Ok (T.Table entries) -> Some entries | _ -> None

let has_aot_path text path =
  List.exists
    (fun block -> block.aot_path = path)
    (aot_blocks (split_lines text))

(* ---------- plugin_edit.rs ---------- *)

type plugin_config_edit =
  | Set_enabled of { plugin_key : string; enabled : bool }
  | Clear of { plugin_key : string }

(* set_plugin_enabled (plugin_edit.rs): ensure_table_for_write
   converts a non-table [plugins] / plugin entry value (scalar,
   array, inline table) into a table, but an array-of-tables
   ancestor is not a table and the edit is a no-op returning
   false.  A successful set always reports mutated, even when
   [enabled] already holds the value (the assignment is
   rewritten with its decor preserved). *)
let set_plugin_enabled_text text plugin_key enabled =
  if
    has_aot_path text [ "plugins" ]
    || has_aot_path text [ "plugins"; plugin_key ]
  then (text, false)
  else
    let intended root =
      let plugins = table_entries_of (List.assoc_opt "plugins" root |> Option.value ~default:(T.Table [])) in
      let existing =
        table_entries_of
          (Option.value (List.assoc_opt plugin_key plugins)
             ~default:(T.Table []))
      in
      let entry =
        T.Table
          (assoc_replace_or_append "enabled" (T.Boolean enabled) existing)
      in
      assoc_replace_or_append "plugins"
        (T.Table (assoc_replace_or_append plugin_key entry plugins))
        root
    in
    let candidate, _ =
      set_value text [ "plugins"; plugin_key; "enabled" ]
        (T.Boolean enabled)
    in
    let state_ok =
      match (parsed_root_entries text, parsed_root_entries candidate) with
      | Some before, Some after ->
          let want = intended before in
          List.map fst after = List.map fst want
          && T.equal (T.Table after) (T.Table want)
          &&
          (match List.assoc_opt "plugins" after with
          | Some (T.Table plugins) ->
              List.map fst plugins
              = List.map fst
                  (table_entries_of
                     (Option.value (List.assoc_opt "plugins" want)
                        ~default:(T.Table [])))
          | _ -> false)
      | _ -> false
    in
    if state_ok then (candidate, true)
    else (reconstruct_document text intended, true)

(* clear_plugin (plugin_edit.rs): ensure_table_for_read converts
   an inline [plugins] table, but a scalar/array/array-of-tables
   [plugins] or a missing entry is a no-op returning false;
   removing the entry reports true even when it empties
   [plugins] (the implicit table then renders away). *)
let clear_plugin_text text plugin_key =
  match parsed_root_entries text with
  | None -> (text, false)
  | Some root -> (
      match List.assoc_opt "plugins" root with
      | Some (T.Table plugins) when List.mem_assoc plugin_key plugins ->
          let kept = assoc_remove plugin_key plugins in
          let intended root =
            if kept = [] then assoc_remove "plugins" root
            else
              assoc_replace_or_append "plugins" (T.Table kept) root
          in
          let candidate, _ = remove_table text [ "plugins"; plugin_key ] in
          let candidate =
            match get_value candidate [ "plugins"; plugin_key ] with
            | None -> candidate
            | Some _ -> fst (remove_key candidate [ "plugins"; plugin_key ])
          in
          let state_ok =
            match parsed_root_entries candidate with
            | Some after ->
                let want = intended root in
                (* an explicit [plugins] header may survive empty;
                   an implicit/inline/dotted empty [plugins] renders
                   away upstream *)
                let explicit_plugins_header =
                  List.exists
                    (fun sec ->
                      sec.path = [ "plugins" ] && sec.header_idx <> None)
                    (sections (split_lines text))
                in
                let after =
                  match List.assoc_opt "plugins" after with
                  | Some (T.Table []) when kept = [] ->
                      if explicit_plugins_header then
                        assoc_remove "plugins" after
                      else after
                  | _ -> after
                in
                List.map fst after = List.map fst want
                && T.equal (T.Table after) (T.Table want)
            | None -> false
          in
          if state_ok then (candidate, true)
          else (reconstruct_document text intended, true)
      | _ -> (text, false))

(* apply_user_plugin_config_edits_blocking: empty edits touch
   nothing; otherwise read through the resolved symlink chain
   (read_path None on a cycle reads as an empty document), apply
   in order, and write_atomically to the write path only when
   mutated. *)
let apply_user_plugin_config_edits ~codex_home edits =
  if edits = [] then Ok ()
  else
    with_io_errors (fun () ->
        let config_path = Filename.concat codex_home config_toml_file in
        let paths = resolve_symlink_write_paths config_path in
        let raw =
          match paths.read_path with
          | None -> Ok ""
          | Some read_path -> read_or_create read_path
        in
        match raw with
        | Error e -> Error e
        | Ok raw ->
            let text, mutated =
              List.fold_left
                (fun (text, mutated) edit ->
                  let text, m =
                    match edit with
                    | Set_enabled { plugin_key; enabled } ->
                        set_plugin_enabled_text text plugin_key enabled
                    | Clear { plugin_key } ->
                        clear_plugin_text text plugin_key
                  in
                  (text, mutated || m))
                (raw, false) edits
            in
            if not mutated then Ok ()
            else (
              write_atomically paths.write_path text;
              Ok ()))

let set_user_plugin_enabled ~codex_home ~plugin_key ~enabled =
  apply_user_plugin_config_edits ~codex_home
    [ Set_enabled { plugin_key; enabled } ]

let clear_user_plugin ~codex_home ~plugin_key =
  apply_user_plugin_config_edits ~codex_home [ Clear { plugin_key } ]

(* ---------- marketplace_edit.rs ---------- *)

type marketplace_config_update = {
  source_type : string;
  source : string;
  ref_name : string option;
  sparse_paths : string list;
}

type remove_marketplace_config_outcome =
  | Removed
  | Not_found
  | Name_case_mismatch of { configured_name : string }

(* paths_match_after_normalization (utils/path-utils):
   identical spellings match without touching the filesystem;
   otherwise both sides canonicalize (symlinks, "." / ".."
   resolved against the real filesystem) and compare, and any
   canonicalize failure falls back to Rust Path component
   equality (separators collapse, "." drops except a leading
   CurDir, ".." never resolves lexically, rooted != relative).
   The WSL /mnt/<drive> lowering stays with
   Codex_config_path_utilities' injected-facts body. *)
let path_component_equal a b =
  let components path =
    let rooted = starts_with path "/" in
    let parts =
      List.filter (fun part -> part <> "") (String.split_on_char '/' path)
    in
    let rec go first acc = function
      | [] -> List.rev acc
      | "." :: rest ->
          if first && not rooted then go false ("./" :: acc) rest
          else go false acc rest
      | part :: rest -> go false (part :: acc) rest
    in
    (if rooted then "/" else "") :: go true [] parts
  in
  components a = components b

let paths_match_after_normalization a b =
  if a = b then true
  else
    match (Unix.realpath a, Unix.realpath b) with
    | left, right -> path_component_equal left right
    | exception Unix.Unix_error _ -> path_component_equal a b

(* upsert_marketplace (marketplace_edit.rs): the entry is rebuilt
   wholesale in auto_update?, source_type, source, ref?,
   sparse_paths? order (auto_update cloned only when re-adding
   the same source_type+source, local sources compared after
   normalization; every other existing field is dropped), and
   inserted at its existing position among [marketplaces] or
   appended.  A non-table [marketplaces] is replaced by an
   implicit table; an inline one converts to sections. *)
let upsert_marketplace_text text name update =
  let existing = get_value text [ "marketplaces"; name ] in
  let keep_auto_update =
    match existing with
    | Some (T.Table _ as entry) ->
        let same =
          T.get "source_type" entry = Some (T.String update.source_type)
          &&
          match T.get "source" entry with
          | Some (T.String s) ->
              if update.source_type = "local" then
                paths_match_after_normalization s update.source
              else s = update.source
          | _ -> false
        in
        if same then T.get "auto_update" entry else None
    | _ -> None
  in
  let entry_entries =
    (match keep_auto_update with
     | Some v -> [ ("auto_update", v) ]
     | None -> [])
    @ [
        ("source_type", T.String update.source_type);
        ("source", T.String update.source);
      ]
    @ (match update.ref_name with
       | Some r -> [ ("ref", T.String r) ]
       | None -> [])
    @
    if update.sparse_paths = [] then []
    else
      [
        ( "sparse_paths",
          T.Array (List.map (fun s -> T.String s) update.sparse_paths) );
      ]
  in
  let intended root =
    let marketplaces =
      table_entries_of
        (Option.value (List.assoc_opt "marketplaces" root)
           ~default:(T.Table []))
    in
    assoc_replace_or_append "marketplaces"
      (T.Table
         (assoc_replace_or_append name (T.Table entry_entries)
            marketplaces))
      root
  in
  (* An existing [marketplaces.<name>] section (plus its nested
     sub-sections) is replaced in place, preserving its position
     and the decor above its header; otherwise section surgery in
     entry order (auto_update first creates the section in
     upstream order for a fresh entry). *)
  let candidate, replaced_in_place =
    let lines = split_lines text in
    let secs = sections lines in
    let is_entry_path path =
      match path with
      | "marketplaces" :: entry :: _ -> entry = name
      | _ -> false
    in
    match
      List.find_opt
        (fun sec -> sec.path = [ "marketplaces"; name ])
        secs
    with
    | Some sec when sec.header_idx <> None ->
        let header_idx = Option.get sec.header_idx in
        let span_end =
          List.fold_left
            (fun acc sec ->
              if is_entry_path sec.path then max acc sec.end_idx else acc)
            sec.end_idx secs
        in
        (* trailing blank/comment lines are the next header's
           decor prefix (or document trailing decor), not the
           replaced entry's body *)
        let span_end =
          let arr = Array.of_list lines in
          let rec trim_decor i =
            if i > header_idx + 1 && is_decor_line arr.(i - 1) then
              trim_decor (i - 1)
            else i
          in
          trim_decor span_end
        in
        let contiguous =
          List.for_all
            (fun sec ->
              sec.end_idx <= header_idx || sec.start_idx >= span_end
              || is_entry_path sec.path
              || (match sec.header_idx with
                  | Some h -> h < header_idx || h >= span_end
                  | None -> true))
            secs
        in
        if contiguous then
          ( join_lines
            (List.filteri (fun i _ -> i < header_idx) lines
            @ (header_line [ "marketplaces"; name ]
               :: List.map
                    (fun (key, value) -> assignment_line key value "")
                    entry_entries)
            @ List.filteri (fun i _ -> i >= span_end) lines),
            true )
        else (text, false)
    | _ -> (text, false)
  in
  let candidate =
    if replaced_in_place then candidate
    else
      let candidate, _ = remove_table text [ "marketplaces"; name ] in
      List.fold_left
        (fun text (key, value) ->
          fst (set_value text [ "marketplaces"; name; key ] value))
        candidate entry_entries
  in
  let state_ok =
    match (parsed_root_entries text, parsed_root_entries candidate) with
    | Some before, Some after ->
        let want = intended before in
        List.map fst after = List.map fst want
        && T.equal (T.Table after) (T.Table want)
        &&
        (match
           ( List.assoc_opt "marketplaces" after,
             List.assoc_opt "marketplaces" want )
         with
        | Some (T.Table got), Some (T.Table want_m) ->
            List.map fst got = List.map fst want_m
            &&
            (match List.assoc_opt name got with
            | Some (T.Table entry) ->
                List.map fst entry = List.map fst entry_entries
            | _ -> false)
        | _ -> false)
    | _ -> false
  in
  if state_ok then candidate else reconstruct_document text intended

(* record_user_marketplace: read-or-create, upsert,
   create_dir_all(codex_home), plain fs::write (always writes,
   follows a config symlink). *)
let record_user_marketplace ~codex_home ~marketplace_name update =
  with_io_errors (fun () ->
      let config_path = Filename.concat codex_home config_toml_file in
      match read_or_create config_path with
      | Error e -> Error e
      | Ok raw ->
          let text = upsert_marketplace_text raw marketplace_name update in
          ensure_dir codex_home;
          write_plain config_path text;
          Ok ())

(* remove_marketplace: exact key wins; otherwise the first
   ASCII-case-insensitive key in document order is reported as
   Name_case_mismatch and nothing is removed; a non-table
   [marketplaces] is Not_found; removing the last entry removes
   [marketplaces] itself. *)
let remove_marketplace_text text name =
  match get_value text [ "marketplaces" ] with
  | Some (T.Table entries) ->
      if List.mem_assoc name entries then
        let remaining = assoc_remove name entries in
        let intended root =
          if remaining = [] then assoc_remove "marketplaces" root
          else
            assoc_replace_or_append "marketplaces" (T.Table remaining)
              root
        in
        let candidate, _ = remove_table text [ "marketplaces"; name ] in
        let candidate =
          match get_value candidate [ "marketplaces"; name ] with
          | None -> candidate
          | Some _ ->
              if remaining = [] then
                fst (remove_key candidate [ "marketplaces" ])
              else
                fst
                  (set_value candidate [ "marketplaces" ]
                     (T.Table remaining))
        in
        let candidate =
          match get_value candidate [ "marketplaces" ] with
          | Some (T.Table []) ->
              fst (remove_table candidate [ "marketplaces" ])
          | _ -> candidate
        in
        let state_ok =
          match (parsed_root_entries text, parsed_root_entries candidate)
          with
          | Some before, Some after ->
              let want = intended before in
              List.map fst after = List.map fst want
              && T.equal (T.Table after) (T.Table want)
          | _ -> false
        in
        if state_ok then (candidate, Removed)
        else (reconstruct_document text intended, Removed)
      else
        let mismatch =
          List.find_opt
            (fun (k, _) ->
              k <> name
              && String.lowercase_ascii k = String.lowercase_ascii name)
            entries
        in
        (match mismatch with
        | Some (configured_name, _) ->
            (text, Name_case_mismatch { configured_name })
        | None -> (text, Not_found))
  | _ -> (text, Not_found)

(* remove_user_marketplace_config: a missing file is Not_found
   without creating anything; only a Removed outcome writes
   (create_dir_all + plain fs::write). *)
let remove_user_marketplace_config ~codex_home ~marketplace_name =
  with_io_errors (fun () ->
      let config_path = Filename.concat codex_home config_toml_file in
      match
        (try
           let fd = Unix.openfile config_path [ Unix.O_RDONLY ] 0 in
           Unix.close fd;
           `Exists
         with Unix.Unix_error (Unix.ENOENT, _, _) -> `Missing)
      with
      | `Missing -> Ok Not_found
      | `Exists -> (
          match read_or_create config_path with
          | Error e -> Error e
          | Ok raw ->
              let text, outcome =
                remove_marketplace_text raw marketplace_name
              in
              if outcome <> Removed then Ok outcome
              else (
                ensure_dir codex_home;
                write_plain config_path text;
                Ok Removed)))

let remove_user_marketplace ~codex_home ~marketplace_name =
  match remove_user_marketplace_config ~codex_home ~marketplace_name with
  | Ok outcome -> Ok (outcome = Removed)
  | Error e -> Error e

(* Local marketplace add resolution supply (cli plugin_cmd +
   core-plugins marketplace.rs, fix round 14 cfg-63): root
   currently stubs marketplace add; the pure steps are here
   -- canonicalize the source (oracle error wording on a
   missing path), locate a supported manifest, read its
   name, record the config entry, and render the added
   lines.  Git sources stay with root/cli. *)
let marketplace_manifest_relative_paths =
  [
    ".agents/plugins/marketplace.json";
    ".agents/plugins/api_marketplace.json";
    ".claude-plugin/marketplace.json";
    ".cursor-plugin/marketplace.json";
  ]

let find_marketplace_manifest_path root =
  List.find_map
    (fun relative ->
      let path = Filename.concat root relative in
      if Sys.file_exists path && not (Sys.is_directory path) then
        Some path
      else None)
    marketplace_manifest_relative_paths

type local_marketplace_resolution = {
  marketplace_root : string;
  marketplace_manifest_path : string;
  resolved_marketplace_name : string;
}

let resolve_local_marketplace_source ~cwd ~source =
  let joined =
    if Filename.is_relative source then
      Filename.concat cwd source
    else source
  in
  match Unix.realpath joined with
  | exception Unix.Unix_error (err, _, _) ->
      Error
        (Printf.sprintf
           "failed to resolve local marketplace source path: %s \
            (os error %d)"
           (Unix.error_message err)
           (match err with
           | Unix.ENOENT -> 2
           | Unix.ENOTDIR -> 20
           | Unix.EACCES -> 13
           | _ -> 1))
  | root -> (
      match find_marketplace_manifest_path root with
      | None ->
          Error
            (Printf.sprintf
               "invalid marketplace file `%s`: marketplace root \
                does not contain a supported manifest"
               root)
      | Some manifest_path -> (
          let contents =
            let ic = open_in_bin manifest_path in
            let len = in_channel_length ic in
            let buf = Bytes.create len in
            really_input ic buf 0 len;
            close_in ic;
            Bytes.to_string buf
          in
          match
            Codex_config_cloud_bundle_delivery.json_parse contents
          with
          | Ok json -> (
              match
                Codex_config_cloud_bundle_delivery.json_get "name"
                  json
              with
              | Some
                  (Codex_config_cloud_bundle_delivery.Json_string
                     name)
                when String.trim name <> "" ->
                  Ok
                    {
                      marketplace_root = root;
                      marketplace_manifest_path = manifest_path;
                      resolved_marketplace_name = name;
                    }
              | _ ->
                  Error
                    (Printf.sprintf
                       "invalid marketplace file `%s`: marketplace \
                        manifest is missing a name"
                       manifest_path))
          | Error message ->
              Error
                (Printf.sprintf "invalid marketplace file `%s`: %s"
                   manifest_path message)))

(* One-call local add: resolve, record, render.  Lines are
   oracle byte shape (fix round 14/15 probes).  Re-adding the
   same local source answers already_added without rewriting;
   the same name from a different source is an error (core-
   plugins add_marketplace).  Error strings are bare: the
   root/cli dispatcher adds the "Error: " prefix. *)
type marketplace_add_outcome = {
  marketplace_name : string;
  installed_root : string;
  source_display : string;
  already_added : bool;
}

let marketplace_add_text outcome =
  if outcome.already_added then
    Printf.sprintf
      "Marketplace `%s` is already added from %s.\n\
       Installed marketplace root: %s"
      outcome.marketplace_name outcome.source_display
      outcome.installed_root
  else
    Printf.sprintf
      "Added marketplace `%s` from %s.\n\
       Installed marketplace root: %s"
      outcome.marketplace_name outcome.source_display
      outcome.installed_root

let json_escape_string value =
  let buf = Buffer.create (String.length value + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf
            (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    value;
  Buffer.contents buf

(* JsonMarketplaceAddOutput (cli marketplace_cmd.rs), serde
   pretty shape. *)
let marketplace_add_json outcome =
  Printf.sprintf
    "{\n  \"marketplaceName\": \"%s\",\n  \"installedRoot\": \
     \"%s\",\n  \"alreadyAdded\": %s\n}"
    (json_escape_string outcome.marketplace_name)
    (json_escape_string outcome.installed_root)
    (if outcome.already_added then "true" else "false")

let marketplace_remove_json ~name ~installed_root =
  Printf.sprintf
    "{\n  \"marketplaceName\": \"%s\",\n  \"installedRoot\": %s\n}"
    (json_escape_string name)
    (match installed_root with
    | None -> "null"
    | Some root ->
        Printf.sprintf "\"%s\"" (json_escape_string root))

(* marketplace list --json: {"marketplaces":[{name,root,
   marketplaceSource:{sourceType,source}}]} (oracle probe). *)
let marketplace_list_json entries =
  let entry (name, root, source_type, source) =
    Printf.sprintf
      "    {\n      \"name\": \"%s\",\n      \"root\": \"%s\",\n      \
       \"marketplaceSource\": {\n        \"sourceType\": \"%s\",\n        \
       \"source\": \"%s\"\n      }\n    }"
      (json_escape_string name) (json_escape_string root)
      (json_escape_string source_type)
      (json_escape_string source)
  in
  match entries with
  | [] -> "{\n  \"marketplaces\": []\n}"
  | _ ->
      Printf.sprintf "{\n  \"marketplaces\": [\n%s\n  ]\n}"
        (String.concat ",\n" (List.map entry entries))

let marketplace_remove_missing_error name =
  Printf.sprintf
    "marketplace `%s` is not configured or installed" name

let marketplace_upgrade_not_git_error name =
  Printf.sprintf
    "marketplace `%s` is not configured as a Git marketplace"
    name

let add_local_marketplace ~codex_home ~cwd ~source =
  match resolve_local_marketplace_source ~cwd ~source with
  | Error _ as err -> err
  | Ok resolution -> (
      let name = resolution.resolved_marketplace_name in
      let config_path =
        Filename.concat codex_home config_toml_file
      in
      let existing =
        if Sys.file_exists config_path then
          match read_or_create config_path with
          | Ok raw -> get_value raw [ "marketplaces"; name ]
          | Error _ -> None
        else None
      in
      let existing_source =
        match existing with
        | Some (T.Table _ as entry) -> (
            match
              (T.get "source_type" entry, T.get "source" entry)
            with
            | Some (T.String source_type), Some (T.String src) ->
                Some (source_type, src)
            | _ -> None)
        | _ -> None
      in
      match existing_source with
      | Some ("local", src)
        when paths_match_after_normalization src
               resolution.marketplace_root ->
          Ok
            {
              marketplace_name = name;
              installed_root = resolution.marketplace_root;
              source_display = resolution.marketplace_root;
              already_added = true;
            }
      | Some _ ->
          Error
            (Printf.sprintf
               "marketplace '%s' is already added from a \
                different source; remove it before adding this \
                source"
               name)
      | None -> (
          match
            record_user_marketplace ~codex_home
              ~marketplace_name:name
              {
                source_type = "local";
                source = resolution.marketplace_root;
                ref_name = None;
                sparse_paths = [];
              }
          with
          | Error _ as err -> err
          | Ok () ->
              Ok
                {
                  marketplace_name = name;
                  installed_root = resolution.marketplace_root;
                  source_display = resolution.marketplace_root;
                  already_added = false;
                }))

(* ---------- project trust (core/src/config/edit.rs) ---------- *)

(* ---------- mcp_edit.rs ---------- *)

let ensure_no_inline_bearer_tokens servers_value =
  match servers_value with
  | T.Table servers ->
      let rec go = function
        | [] -> Ok ()
        | (server_name, T.Table fields) :: rest ->
            if List.mem_assoc "bearer_token" fields then
              Error
                (Printf.sprintf
                   "mcp_servers.%s uses unsupported `bearer_token`; set \
                    `bearer_token_env_var`."
                   server_name)
            else go rest
        | _ :: rest -> go rest
      in
      go servers
  | _ -> Ok ()

(* load_global_mcp_servers (mcp_edit.rs), raw-table arm: a
   missing file or missing [mcp_servers] reads empty; parse and
   io errors propagate (NotFound only is empty); the bearer-token
   gate runs before the typed decode, and a non-table
   [mcp_servers] fails that decode as a BTreeMap
   ("invalid type: ..., expected a map").  Typed per-server
   decode is Codex_config_mcp /
   Codex_config_toml_types.decode_mcp_server. *)
let load_global_mcp_servers_raw ~codex_home =
  let config_path = Filename.concat codex_home config_toml_file in
  match read_or_create config_path with
  | Error e -> Error e
  | Ok raw -> (
      match T.parse raw with
      | Error e -> Error e.message
      | Ok doc -> (
          match T.get "mcp_servers" doc with
          | None -> Ok []
          | Some (T.Table entries as servers) -> (
              match ensure_no_inline_bearer_tokens servers with
              | Ok () -> Ok entries
              | Error e -> Error e)
          | Some other ->
              Error
                (Printf.sprintf "invalid type: %s, expected a map"
                   (T.unexpected other))))

(* ---------- core/src/config/edit.rs: ConfigEdit ---------- *)

type tool_suggest_disabled_tool = { kind : string; id : string }
(* kind: "connector" | "plugin" (ToolSuggestDiscoverableType) *)

type config_edit =
  | Set_model of { model : string option; effort : string option }
  | Set_subagent_limit of int (* NonZeroUsize *)
  | Set_service_tier of { service_tier : string option }
  | Set_notice_hide_full_access_warning of bool
  | Set_notice_hide_rate_limit_model_nudge of bool
  | Set_notice_hide_model_migration_prompt of string * bool
  | Set_notice_hide_external_config_migration_prompt_home of bool
  | Set_notice_external_config_migration_prompt_home_last_prompted_at of int64
  | Set_notice_hide_external_config_migration_prompt_project of string * bool
  | Set_notice_external_config_migration_prompt_project_last_prompted_at of
      string * int64
  | Record_model_migration_seen of { from : string; to_ : string }
  | Edit_mcp_server of { name : string; entry : T.value option }
  | Replace_mcp_servers of (string * T.value) list
  | Add_tool_suggest_disabled_tool of tool_suggest_disabled_tool
  | Set_skill_config of { path : string; enabled : bool }
  | Set_skill_config_by_name of { name : string; enabled : bool }
  | Set_tui_notifications_enabled of { enabled : bool }
  | Set_project_trust_level_edit of { path : string; level : string }
  | Set_path of { segments : string list; value : T.value }
  | Clear_path of { segments : string list }
  | Disable_root_async_messages

let notice_table_key = "notice"

(* Constructors (edit.rs free functions) *)
let syntax_theme_edit name =
  Set_path { segments = [ "tui"; "theme" ]; value = T.String name }

let tui_pet_edit name =
  Set_path { segments = [ "tui"; "pet" ]; value = T.String name }

let session_picker_view_edit mode =
  Set_path
    { segments = [ "tui"; "session_picker_view" ]; value = T.String mode }

let status_line_items_edit items =
  Set_path
    {
      segments = [ "tui"; "status_line" ];
      value = T.Array (List.map (fun s -> T.String s) items);
    }

let status_line_use_colors_edit enabled =
  Set_path
    {
      segments = [ "tui"; "status_line_use_colors" ];
      value = T.Boolean enabled;
    }

let terminal_title_items_edit items =
  Set_path
    {
      segments = [ "tui"; "terminal_title" ];
      value = T.Array (List.map (fun s -> T.String s) items);
    }

let keymap_binding_value = function
  | [ key ] -> T.String key
  | keys -> T.Array (List.map (fun s -> T.String s) keys)

let keymap_bindings_edit ~context ~action keys =
  Set_path
    {
      segments = [ "tui"; "keymap"; context; action ];
      value = keymap_binding_value keys;
    }

let keymap_binding_edit ~context ~action key =
  keymap_bindings_edit ~context ~action [ key ]

let keymap_binding_clear_edit ~context ~action =
  Clear_path { segments = [ "tui"; "keymap"; context; action ] }

let model_availability_nux_count_edits shown_count =
  let entries =
    List.sort (fun (a, _) (b, _) -> String.compare a b) shown_count
  in
  Clear_path { segments = [ "tui"; "model_availability_nux" ] }
  :: List.map
       (fun (model_slug, count) ->
         Set_path
           {
             segments = [ "tui"; "model_availability_nux"; model_slug ];
             value = T.Integer (Int64.of_int count);
           })
       entries

(* ----- document_helpers.rs: MCP server table serialization ----- *)

(* serialize_mcp_server_table over a raw table: upstream typed
   serialization drops empty/default fields and orders transport
   fields first, then auth/enabled/environment/required/... *)
let serialize_mcp_server_table entry =
  match entry with
  | T.Table fields ->
      let get k = List.assoc_opt k fields in
      let nonempty_array k =
        match get k with
        | Some (T.Array (_ :: _) as v) -> Some (k, v)
        | _ -> None
      in
      (* table_from_pairs: HashMap pairs serialize sorted by key *)
      let sorted_table k =
        match get k with
        | Some (T.Table ((_ :: _) as entries)) ->
            Some
              ( k,
                T.Table
                  (List.sort
                     (fun (a, _) (b, _) -> String.compare a b)
                     entries) )
        | _ -> None
      in
      (* oauth sub-table: canonical field order, empty client_id
         dropped, unknown fields dropped, empty table dropped *)
      let oauth_table =
        match get "oauth" with
        | Some (T.Table entries) ->
            let pick k =
              match List.assoc_opt k entries with
              | Some (T.String "") when k = "client_id" -> None
              | Some v -> Some (k, v)
              | None -> None
            in
            let kept =
              List.filter_map pick
                [
                  "client_id";
                  "client_secret";
                  "token_endpoint_auth_method";
                  "callback_url";
                  "authorization_server_issuer";
                  "callback_port";
                ]
            in
            if kept = [] then None else Some ("oauth", T.Table kept)
        | _ -> None
      in
      (* tools sub-table: sorted by tool name, canonical per-tool
         field order, unknown fields dropped *)
      let tools_table =
        match get "tools" with
        | Some (T.Table ((_ :: _) as entries)) ->
            let tool (name, cfg) =
              match cfg with
              | T.Table fields ->
                  ( name,
                    T.Table
                      (List.filter_map
                         (fun k ->
                           Option.map
                             (fun v -> (k, v))
                             (List.assoc_opt k fields))
                         [ "approval_mode"; "output_token_limit" ]) )
              | other -> (name, other)
            in
            Some
              ( "tools",
                T.Table
                  (List.sort
                     (fun (a, _) (b, _) -> String.compare a b)
                     (List.map tool entries)) )
        | _ -> None
      in
      let present k = Option.map (fun v -> (k, v)) (get k) in
      let transport =
        if get "url" <> None then
          List.filter_map
            (fun f -> f)
            [
              present "url";
              present "bearer_token_env_var";
              sorted_table "http_headers";
              sorted_table "env_http_headers";
              present "http_headers_helper";
              present "http_headers_helper_env_vars";
            ]
        else
          List.filter_map
            (fun f -> f)
            [
              present "command";
              nonempty_array "args";
              sorted_table "env";
              nonempty_array "env_vars";
              present "cwd";
            ]
      in
      let rest =
        List.filter_map
          (fun f -> f)
          [
            (match get "auth" with
            | Some (T.String ("chatgpt" | "ema_auth") as v) -> Some ("auth", v)
            | _ -> None);
            (match get "enabled" with
            | Some (T.Boolean false) -> Some ("enabled", T.Boolean false)
            | _ -> None);
            (match get "environment_id" with
            | Some (T.String s) when s <> "local" ->
                Some ("environment_id", T.String s)
            | _ -> None);
            (match get "required" with
            | Some (T.Boolean true) -> Some ("required", T.Boolean true)
            | _ -> None);
            (match get "startup_readiness" with
            | Some (T.String "catalog" as v) -> Some ("startup_readiness", v)
            | _ -> None);
            (match get "supports_parallel_tool_calls" with
            | Some (T.Boolean true) ->
                Some ("supports_parallel_tool_calls", T.Boolean true)
            | _ -> None);
            present "tool_input_schema_max_bytes";
            present "omit_tools_from";
            present "startup_timeout_sec";
            present "tool_timeout_sec";
            present "default_tools_approval_mode";
            nonempty_array "enabled_tools";
            nonempty_array "disabled_tools";
            nonempty_array "scopes";
            oauth_table;
            (match get "oauth_resource" with
            | Some (T.String s) when s <> "" -> Some ("oauth_resource", T.String s)
            | _ -> None);
            tools_table;
          ]
      in
      T.Table (transport @ rest)
  | other -> other

(* Write a whole table value at [path] as an explicit [path] section,
   replacing any existing section/inline entry (toml_edit Table
   replacement; sibling sections untouched). *)
let set_table_section text path table =
  match table with
  | T.Table fields ->
      let text, _ = remove_table text path in
      let text, _ = remove_key text path in
      let lines = split_lines text in
      (* toml_edit renders a fresh table's scalar leaves before
         its sub-tables regardless of insertion order (e.g.
         oauth_resource, inserted after the oauth table,
         prints in the parent section; oracle-probed fix
         round 12) *)
      (* recursive section rendering: a sub-table whose entries
         are all tables is implicit (no header of its own, e.g.
         [mcp_servers.docs.tools.search] without a tools header);
         scalar leaves print in their parent section before any
         sub-section *)
      let rec render path fields =
        let leaves, nested =
          List.partition
            (fun (_, v) -> match v with T.Table _ -> false | _ -> true)
            fields
        in
        List.map (fun (k, v) -> assignment_line k v "") leaves
        @ List.concat_map
            (fun (k, v) ->
              match v with
              | T.Table sub ->
                  let sub_leaves, _ =
                    List.partition
                      (fun (_, v2) ->
                        match v2 with T.Table _ -> false | _ -> true)
                      sub
                  in
                  if sub <> [] && sub_leaves = [] then
                    List.concat_map
                      (fun (k2, v2) ->
                        match v2 with
                        | T.Table sub2 ->
                            "" :: header_line (path @ [ k; k2 ])
                            :: render (path @ [ k; k2 ]) sub2
                        | _ -> [ assignment_line k2 v2 "" ])
                      sub
                  else
                    "" :: header_line (path @ [ k ])
                    :: render (path @ [ k ]) sub
              | _ -> [ assignment_line k v "" ])
            nested
      in
      let body = render path fields in
      let prefix =
        if lines = [] || trim (List.nth lines (List.length lines - 1)) = ""
        then []
        else [ "" ]
      in
      join_lines (lines @ prefix @ (header_line path :: body))
  | _ -> fst (set_value text path table)

let set_mcp_server_entry_text text name entry =
  let entry = serialize_mcp_server_table entry in
  (* an inline assignment merges in place (merge_inline_table:
     retain only replacement keys, splice each, preserving
     comments/decor); an explicit section is replaced whole.
     The assignment check must come first: get_value cannot tell
     an inline table from a section. *)
  match find_assignment (split_lines text) [ "mcp_servers"; name ] with
  | Some _ -> (
      match entry with
      | T.Table fields ->
          let existing_keys =
            match get_value text [ "mcp_servers"; name ] with
            | Some (T.Table entries) -> List.map fst entries
            | _ -> []
          in
          let text =
            List.fold_left
              (fun text k ->
                if List.mem_assoc k fields then text
                else fst (remove_key text [ "mcp_servers"; name; k ]))
              text existing_keys
          in
          let text =
            List.fold_left
              (fun text (k, v) ->
                fst (set_value text [ "mcp_servers"; name; k ] v))
              text fields
          in
          (text, true)
      | _ -> (text, false))
  | None -> (set_table_section text [ "mcp_servers"; name ] entry, true)

(* ----- tool_suggest / skills ----- *)

let parse_tool_suggest_disabled_tool value =
  match value with
  | T.Table fields -> (
      match (List.assoc_opt "type" fields, List.assoc_opt "id" fields) with
      | Some (T.String ("connector" | "plugin" as kind)), Some (T.String id) ->
          Some { kind; id }
      | _ -> None)
  | _ -> None

let normalize_disabled_tool tool =
  let id = trim tool.id in
  if id = "" then None else Some { tool with id }

let add_tool_suggest_disabled_tool_text text tool =
  let existing_from_array =
    match get_value text [ "tool_suggest"; "disabled_tools" ] with
    | Some (T.Array xs) -> List.filter_map parse_tool_suggest_disabled_tool xs
    | _ -> []
  in
  let lines = split_lines text in
  let existing_from_tables =
    aot_blocks lines
    |> List.filter (fun b -> b.aot_path = [ "tool_suggest"; "disabled_tools" ])
    |> List.filter_map (fun b ->
           parse_tool_suggest_disabled_tool (aot_block_value lines b))
  in
  let seen = ref [] in
  let disabled_tools =
    List.filter_map normalize_disabled_tool
      (existing_from_array @ existing_from_tables @ [ tool ])
    |> List.filter (fun t ->
           if List.mem t !seen then false
           else (
             seen := t :: !seen;
             true))
  in
  let value =
    T.Array
      (List.map
         (fun t ->
           T.Table [ ("type", T.String t.kind); ("id", T.String t.id) ])
         disabled_tools)
  in
  (* drop any [[tool_suggest.disabled_tools]] blocks first *)
  let drop = Array.make (List.length lines) false in
  List.iter
    (fun b ->
      if b.aot_path = [ "tool_suggest"; "disabled_tools" ] then
        for i = b.aot_header_idx to b.aot_end_idx - 1 do
          drop.(i) <- true
        done)
    (aot_blocks lines);
  let text =
    join_lines (List.filteri (fun i _ -> not drop.(i)) lines)
  in
  set_value text [ "tool_suggest"; "disabled_tools" ] value

let normalize_skill_config_path path =
  match Unix.realpath path with
  | resolved -> resolved
  | exception Unix.Unix_error _ -> path

(* set_skill_config: enabled=true removes the override entry;
   enabled=false upserts [[skills.config]] with selector + enabled=false.
   Returns (text, mutated). *)
let set_skill_config_text text selector enabled =
  let selector_key, selector_value =
    match selector with
    | `Name name -> ("name", trim name)
    | `Path path -> ("path", normalize_skill_config_path path)
  in
  if selector_key = "name" && selector_value = "" then (text, false)
  else
    let lines = split_lines text in
    let blocks =
      List.filter
        (fun b -> b.aot_path = [ "skills"; "config" ])
        (aot_blocks lines)
    in
    let matches block =
      let value = aot_block_value lines block in
      let by_path =
        match T.get "path" value with
        | Some (T.String p) ->
            Some ("path", normalize_skill_config_path p)
        | _ -> None
      in
      let by_name =
        match T.get "name" value with
        | Some (T.String n) when trim n <> "" -> Some ("name", trim n)
        | _ -> None
      in
      match (by_path, by_name) with
      | Some s, None | None, Some s -> s = (selector_key, selector_value)
      | _ -> false
    in
    let existing = List.find_opt matches blocks in
    if enabled then
      match existing with
      | None -> (text, false)
      | Some block ->
          let lines =
            remove_range lines block.aot_header_idx block.aot_end_idx
          in
          let text = join_lines lines in
          (* prune now-empty [skills] section *)
          let text =
            match get_value text [ "skills" ] with
            | Some (T.Table []) -> fst (remove_table text [ "skills" ])
            | _ -> text
          in
          (text, true)
    else
      match existing with
      | Some block ->
          (* rewrite selector + enabled=false inside the block *)
          let body =
            List.filteri
              (fun i _ -> i > block.aot_header_idx && i < block.aot_end_idx)
              lines
          in
          let body_text = String.concat "\n" body ^ "\n" in
          let body_text, _ =
            remove_key body_text
              [ if selector_key = "name" then "path" else "name" ]
          in
          let body_text, _ =
            set_value body_text [ selector_key ] (T.String selector_value)
          in
          let body_text, _ =
            set_value body_text [ "enabled" ] (T.Boolean false)
          in
          let new_body = split_lines body_text in
          let lines =
            insert_at
              (remove_range lines (block.aot_header_idx + 1) block.aot_end_idx)
              (block.aot_header_idx + 1) new_body
          in
          (join_lines lines, true)
      | None ->
          let entry =
            [
              "[[skills.config]]";
              assignment_line selector_key (T.String selector_value) "";
              "enabled = false";
            ]
          in
          let prefix =
            if
              lines = []
              || trim (List.nth lines (List.length lines - 1)) = ""
            then []
            else [ "" ]
          in
          (join_lines (lines @ prefix @ entry), true)

(* ----- project trust (set_project_trust_level_inner) ----- *)

(* Inline [projects] / per-project inline tables migrate to explicit
   [projects."<path>"] tables, preserving other entries. *)
let set_project_trust_level_inner_text text ~project_path ~trust_level =
  let existing_projects = get_value text [ "projects" ] in
  let text =
    match find_assignment (split_lines text) [ "projects" ] with
    | Some _ -> (
        (* projects = { ... } inline: migrate entries to sections *)
        match existing_projects with
        | Some (T.Table entries) ->
            let text, _ = remove_key text [ "projects" ] in
            List.fold_left
              (fun text (k, v) ->
                match v with
                | T.Table _ -> set_table_section text [ "projects"; k ] v
                | _ -> text)
              text entries
        | _ -> text)
    | None -> text
  in
  let text =
    match find_assignment (split_lines text) [ "projects"; project_path ] with
    | Some _ -> (
        match get_value text [ "projects"; project_path ] with
        | Some (T.Table fields) ->
            let text, _ = remove_key text [ "projects"; project_path ] in
            set_table_section text [ "projects"; project_path ] (T.Table fields)
        | _ -> text)
    | None -> text
  in
  set_value text
    [ "projects"; project_path; "trust_level" ]
    (T.String trust_level)

(* ----- apply one edit (ConfigDocument::apply) ----- *)

let write_optional text segments = function
  | Some value -> set_value text segments value
  | None -> remove_key text segments

let apply_config_edit text edit =
  match edit with
  | Set_model { model; effort } ->
      let text, m1 =
        write_optional text [ "model" ] (Option.map (fun s -> T.String s) model)
      in
      let text, m2 =
        write_optional text [ "model_reasoning_effort" ]
          (Option.map (fun s -> T.String s) effort)
      in
      Ok (text, m1 || m2)
  | Set_subagent_limit limit ->
      if limit <= 0 then Error "subagent limit must be non-zero"
      else
        let key = "max_concurrent_threads_per_session" in
        (match
           get_value text [ "features"; "multi_agent_v2"; key ]
         with
        | Some _ ->
            (* existing v2 override counts the lead *)
            Ok
              (set_value text
                 [ "features"; "multi_agent_v2"; key ]
                 (T.Integer (Int64.of_int (limit + 1))))
        | None ->
            let text, _ = remove_key text [ "agents"; "max_threads" ] in
            let text, _ =
              set_value text [ "agents"; key ] (T.Integer (Int64.of_int limit))
            in
            Ok (text, true))
  | Set_service_tier { service_tier } ->
      let config_value =
        Option.map
          (fun tier ->
            (* legacy config spelling: priority is stored as fast *)
            match tier with
            | "priority" | "fast" -> "fast"
            | "flex" -> "flex"
            | other -> other)
          service_tier
      in
      Ok
        (write_optional text [ "service_tier" ]
           (Option.map (fun s -> T.String s) config_value))
  | Set_notice_hide_full_access_warning acknowledged ->
      Ok
        (set_value text
           [ notice_table_key; "hide_full_access_warning" ]
           (T.Boolean acknowledged))
  | Set_notice_hide_rate_limit_model_nudge acknowledged ->
      Ok
        (set_value text
           [ notice_table_key; "hide_rate_limit_model_nudge" ]
           (T.Boolean acknowledged))
  | Set_notice_hide_model_migration_prompt (migration_config, acknowledged) ->
      Ok
        (set_value text
           [ notice_table_key; migration_config ]
           (T.Boolean acknowledged))
  | Set_notice_hide_external_config_migration_prompt_home acknowledged ->
      Ok
        (set_value text
           [ notice_table_key; "external_config_migration_prompts"; "home" ]
           (T.Boolean acknowledged))
  | Set_notice_external_config_migration_prompt_home_last_prompted_at ts ->
      Ok
        (set_value text
           [
             notice_table_key;
             "external_config_migration_prompts";
             "home_last_prompted_at";
           ]
           (T.Integer ts))
  | Set_notice_hide_external_config_migration_prompt_project
      (project, acknowledged) ->
      Ok
        (set_value text
           [
             notice_table_key;
             "external_config_migration_prompts";
             "projects";
             project;
           ]
           (T.Boolean acknowledged))
  | Set_notice_external_config_migration_prompt_project_last_prompted_at
      (project, ts) ->
      Ok
        (set_value text
           [
             notice_table_key;
             "external_config_migration_prompts";
             "project_last_prompted_at";
             project;
           ]
           (T.Integer ts))
  | Record_model_migration_seen { from; to_ } ->
      Ok
        (set_value text
           [ notice_table_key; "model_migrations"; from ]
           (T.String to_))
  | Edit_mcp_server { name; entry } -> (
      match entry with
      | Some entry -> Ok (set_mcp_server_entry_text text name entry)
      | None ->
          let text, removed = remove_table text [ "mcp_servers"; name ] in
          let text, removed =
            if removed then (text, true)
            else remove_key text [ "mcp_servers"; name ]
          in
          (* Removing the last server drops the now-empty
             [mcp_servers] table itself (oracle-probed: an explicit
             parent header does not survive). *)
          if not removed then Ok (text, false)
          else
            match get_value text [ "mcp_servers" ] with
            | Some (T.Table []) ->
                let text, _ = remove_table text [ "mcp_servers" ] in
                let text, _ = remove_key text [ "mcp_servers" ] in
                Ok (text, true)
            | _ -> Ok (text, true))
  | Replace_mcp_servers servers ->
      if servers = [] then Ok (remove_table text [ "mcp_servers" ])
      else
        let existing =
          match get_value text [ "mcp_servers" ] with
          | Some (T.Table entries) -> List.map fst entries
          | _ -> []
        in
        let text =
          List.fold_left
            (fun text name ->
              if List.mem_assoc name servers then text
              else
                let text, removed =
                  remove_table text [ "mcp_servers"; name ]
                in
                if removed then text
                else fst (remove_key text [ "mcp_servers"; name ]))
            text existing
        in
        let text =
          List.fold_left
            (fun text (name, entry) ->
              fst (set_mcp_server_entry_text text name entry))
            text servers
        in
        Ok (text, true)
  | Add_tool_suggest_disabled_tool tool ->
      Ok (add_tool_suggest_disabled_tool_text text tool)
  | Set_skill_config { path; enabled } ->
      Ok (set_skill_config_text text (`Path path) enabled)
  | Set_skill_config_by_name { name; enabled } ->
      Ok (set_skill_config_text text (`Name name) enabled)
  | Set_tui_notifications_enabled { enabled } -> (
      match get_value text [ "tui"; "notifications" ] with
      | Some (T.Array _) ->
          Error
            "Event-specific notifications are configured. Edit those \
             filters in the config file."
      | _ -> Ok (set_value text [ "tui"; "notifications" ] (T.Boolean enabled)))
  | Set_path { segments; value } ->
      let segments =
        match value with
        | T.Boolean _ -> (
            match
              Codex_config_merge.structured_feature_toggle_field segments
            with
            | Some toggle -> (
                match get_value text segments with
                | Some (T.Table _) -> segments @ [ toggle ]
                | _ -> segments)
            | None -> segments)
        | _ -> segments
      in
      if segments = [] then
        Error "could not set config path ``"
      else Ok (set_value text segments value)
  | Disable_root_async_messages ->
      let key = "send_message_to_user_async" in
      if get_value text [ "features"; key; "subagents" ] <> None then
        Ok
          (set_value text
             [ "features"; key; Codex_config_toml_field_tables.feature_toggle_field key ]
             (T.Boolean false))
      else Ok (remove_key text [ "features"; key ])
  | Clear_path { segments } ->
      let preserves_broker_settings =
        Codex_config_merge.is_structured_feature_path segments
        && (match List.rev segments with
           | "network_proxy" :: _ -> true
           | _ -> false)
        &&
        match get_value text segments with
        | Some (T.Table fields) ->
            List.mem_assoc "credential_broker" fields
            || List.mem_assoc "credentials" fields
        | _ -> false
      in
      if preserves_broker_settings then
        Ok (set_value text (segments @ [ "enabled" ]) (T.Boolean false))
      else
        let text, removed = remove_key text segments in
        if removed then Ok (text, true)
        else Ok (remove_table text segments)
  | Set_project_trust_level_edit { path; level } ->
      let text, _ =
        set_project_trust_level_inner_text text ~project_path:path
          ~trust_level:level
      in
      Ok (text, true)

let apply_config_edits_text text edits =
  List.fold_left
    (fun acc edit ->
      match acc with
      | Error _ as e -> e
      | Ok (text, mutated) -> (
          match apply_config_edit text edit with
          | Ok (text, m) -> Ok (text, mutated || m)
          | Error e -> Error e))
    (Ok (text, false)) edits

(* apply_blocking_to_resolved_file: empty edits / no mutation => no
   write (and no file creation); parse errors propagate. *)
let apply_blocking_to_file config_path edits =
  if edits = [] then Ok false
  else
    let paths = resolve_symlink_write_paths config_path in
    let serialized =
      match paths.read_path with
      | None -> ""
      | Some path -> (
          match read_or_create path with
          | Ok raw -> raw
          | Error e -> raise (Failure e))
    in
    match apply_config_edits_text serialized edits with
    | Error e -> Error e
    | Ok (_, false) -> Ok false
    | Ok (text, true) -> (
        match T.parse text with
        | Error e -> Error e.message
        | Ok _ ->
            ensure_dir (Filename.dirname paths.write_path);
            (try write_atomically paths.write_path text
             with Unix.Unix_error (err, _, _) ->
               raise
                 (Failure
                    (Printf.sprintf "failed to persist config at %s: %s"
                       paths.write_path (Unix.error_message err))));
            Ok true)

let apply_blocking ~codex_home edits =
  match
    apply_blocking_to_file (Filename.concat codex_home config_toml_file) edits
  with
  | Ok _ -> Ok ()
  | Error e -> Error e
  | exception Failure e -> Error e

(* ---------- ConfigEditsBuilder ---------- *)

type config_edits_builder = {
  builder_config_path : string;
  builder_edits : config_edit list;
}

let builder_new ~codex_home =
  {
    builder_config_path = Filename.concat codex_home config_toml_file;
    builder_edits = [];
  }

let builder_for_config_path config_path =
  { builder_config_path = config_path; builder_edits = [] }

(* ConfigEditsBuilder::for_config: the layer stack's selected user
   config file wins; without one, edits land in
   codex_home/config.toml. *)
let builder_for_config ~codex_home ~user_config_file =
  match user_config_file with
  | Some path -> builder_for_config_path path
  | None -> builder_new ~codex_home

let builder_push builder edit =
  { builder with builder_edits = builder.builder_edits @ [ edit ] }

let builder_set_model builder ~model ~effort =
  builder_push builder (Set_model { model; effort })

let builder_set_service_tier builder service_tier =
  builder_push builder (Set_service_tier { service_tier })

let builder_set_hide_full_access_warning builder acknowledged =
  builder_push builder (Set_notice_hide_full_access_warning acknowledged)

let builder_set_hide_rate_limit_model_nudge builder acknowledged =
  builder_push builder (Set_notice_hide_rate_limit_model_nudge acknowledged)

let builder_record_model_migration_seen builder ~from ~to_ =
  builder_push builder (Record_model_migration_seen { from; to_ })

let builder_set_model_availability_nux_count builder shown_count =
  {
    builder with
    builder_edits =
      builder.builder_edits @ model_availability_nux_count_edits shown_count;
  }

let builder_set_mcp_server builder ~name ~entry =
  builder_push builder
    (Edit_mcp_server { name; entry = Some (serialize_mcp_server_table entry) })

let builder_remove_mcp_server builder ~name =
  builder_push builder (Edit_mcp_server { name; entry = None })

let builder_replace_mcp_servers builder servers =
  builder_push builder (Replace_mcp_servers servers)

let builder_set_project_trust_level builder ~project_path ~trust_level =
  builder_push builder
    (Set_project_trust_level_edit { path = project_path; level = trust_level })

(* FEATURES default_enabled=true keys, mechanically extracted from
   codex-rs/features/src/lib.rs at baseline 52baeae (94 keys;
   statsig_gates is env-dependent and secret_auth_storage is
   cfg!(windows), both default false on Linux). *)
let default_enabled_feature_keys =
  [
    "analytics_plan_history"; "daemon_auto_start"; "tui_workspace";
    "tui_multi_backend"; "tui_extensions_statusline"; "shell_tool";
    "view_image"; "sleep_tool"; "unified_exec"; "unified_exec_tty";
    "shell_snapshot"; "content_item_kinds"; "untrusted_as_tool_output";
    "code_mode_host"; "code_mode_host_output_truncation";
    "code_mode_interrupt"; "instant_interrupt"; "terminal_resize_reflow";
    "sqlite"; "external_agent_memory_import"; "write_stdin_approval";
    "hooks"; "api_key_model_discovery"; "cli_daybreak";
    "api_key_cyber_access_programs"; "enable_request_compression";
    "unbounded_connection_retries"; "worktrees"; "system_proxy_fallback";
    "multi_agent"; "hide_model_catalog_in_context";
    "model_catalog_in_context"; "model_catalog_lookup"; "apps";
    "truncate_mcp_arguments"; "mcp_connection_sharing";
    "mcp_shared_repl_cwd"; "mcp_lazy_stdio_startup";
    "mcp_oauth_refresh_coordination"; "tool_search_always_defer_mcp_tools";
    "deferred_tool_world_state"; "command_sessions_world_state";
    "incremental_tools"; "incremental_tools_legacy";
    "prediction_preserve_parent_tools"; "incremental_exec_tools";
    "tool_suggest"; "plugins"; "in_app_browser";
    "browser_annotation_api"; "in_app_chat"; "in_app_dictation";
    "in_app_voice"; "pets"; "pets_creation"; "in_app_local_automation";
    "in_app_updates"; "daemon_updates"; "browser_use";
    "browser_use_full_cdp_access"; "browser_use_external"; "computer_use";
    "remote_plugin"; "plugin_sharing"; "image_generation";
    "proactive_audio_history_trimming"; "unified_image_budget";
    "resize_all_images"; "item_ids"; "concurrent_reasoning_summaries";
    "skill_mcp_dependency_install"; "omit_skill_descriptions";
    "mentions_v2"; "steer"; "defer_async_user_messaging";
    "guardian_approval"; "guardian_include_additional_context";
    "guardian_reuse_parent_compaction"; "goals"; "defer_goal_tools";
    "reasoning_effort_override"; "collaboration_modes";
    "tool_call_mcp_elicitation"; "auth_elicitation";
    "bedrock_setup_wizard"; "gcp_setup_wizard"; "gateway_setup_wizard";
    "fast_mode"; "ultrafast_mode"; "realtime_conversation";
    "tui_app_server"; "compaction_image_budget";
    "retain_client_tool_outputs"; "workspace_dependencies";
  ]

let builder_set_feature_enabled builder ~key ~enabled =
  if key = "multi_agent_v2" && not enabled then
    builder_push builder
      (Set_path
         {
           segments = [ "features"; key; "enabled" ];
           value = T.Boolean false;
         })
  else
    (* unknown keys persist disabled (shared config with a build that
       knows the key); statsig_gates always persists *)
    let persist_disabled =
      (not (Codex_config_toml_field_tables.is_known_feature_key key))
      || List.mem key default_enabled_feature_keys
      || key = "statsig_gates"
    in
    if enabled || persist_disabled then
      builder_push builder
        (Set_path
           { segments = [ "features"; key ]; value = T.Boolean enabled })
    else if key = "send_message_to_user_async" then
      builder_push builder Disable_root_async_messages
    else builder_push builder (Clear_path { segments = [ "features"; key ] })

let builder_set_windows_sandbox_mode builder mode =
  builder_push builder
    (Set_path { segments = [ "windows"; "sandbox" ]; value = T.String mode })

let builder_set_optional_path builder segments = function
  | Some v -> builder_push builder (Set_path { segments; value = T.String v })
  | None -> builder_push builder (Clear_path { segments })

let builder_set_realtime_microphone builder microphone =
  builder_set_optional_path builder [ "audio"; "microphone" ] microphone

let builder_set_realtime_speaker builder speaker =
  builder_set_optional_path builder [ "audio"; "speaker" ] speaker

let builder_set_realtime_voice builder voice =
  builder_set_optional_path builder [ "realtime"; "voice" ] voice

let builder_clear_legacy_windows_sandbox_keys builder =
  List.fold_left
    (fun builder key ->
      builder_push builder (Clear_path { segments = [ "features"; key ] }))
    builder
    [
      "experimental_windows_sandbox";
      "elevated_windows_sandbox";
      "enable_experimental_windows_sandbox";
    ]

let builder_set_session_picker_view builder mode =
  builder_push builder (session_picker_view_edit mode)

let builder_set_resume_cwd builder mode =
  builder_push builder
    (Set_path
       { segments = [ "tui"; "resume_cwd" ]; value = T.String mode })

let builder_with_edits builder edits =
  { builder with builder_edits = builder.builder_edits @ edits }

let builder_apply_blocking builder =
  match apply_blocking_to_file builder.builder_config_path builder.builder_edits with
  | Ok _ -> Ok ()
  | Error e -> Error e
  | exception Failure e -> Error e

let builder_apply_and_report_change builder =
  match apply_blocking_to_file builder.builder_config_path builder.builder_edits with
  | Ok changed -> Ok changed
  | Error e -> Error e
  | exception Failure e -> Error e

(* edit/bedrock.rs: paths to clear for the selected Bedrock provider,
   when the user layer itself selected it. *)
let bedrock_provider_config_paths_to_clear ~model_provider_id
    ~user_layer_config =
  if
    model_provider_id <> "amazon-bedrock"
    && model_provider_id <> "amazon-bedrock-runtime"
  then None
  else
    match T.get "model_provider" user_layer_config with
    | Some (T.String selected) when selected = model_provider_id ->
        Some
          [
            [ "model_provider" ];
            [ "model_providers"; model_provider_id; "aws" ];
            [ "model" ];
          ]
    | _ -> None

(* The trust write-back above predates the ConfigEdit engine; the
   exported entry points route through set_project_trust_level_inner
   (inline-table migration) + symlink-resolved atomic write. *)
let set_project_trust_level_text = set_project_trust_level_inner_text

let set_project_trust_level ~codex_home ~project_path ~trust_level =
  apply_blocking ~codex_home
    [ Set_project_trust_level_edit { path = project_path; level = trust_level } ]

(* validate_oss_provider (config/src/config_toml.rs) +
   set_default_oss_provider (core/src/config/mod.rs): only the two
   bundled OSS provider ids persist; the legacy ollama-chat id is
   rejected with the removal wording, anything else with the
   invalid-provider wording, both io InvalidInput and neither
   touching config.toml. *)
type oss_provider_error = {
  oss_error_kind : string;
  oss_error_message : string;
}

let ollama_chat_provider_removed_error =
  "`ollama-chat` is no longer supported.\n\
   How to fix: replace `ollama-chat` with `ollama` in `model_provider`, \
   `oss_provider`, or `--local-provider`.\n\
   More info: https://github.com/openai/codex/discussions/7782"

let validate_oss_provider provider =
  match provider with
  | "lmstudio" | "ollama" -> Ok ()
  | "ollama-chat" ->
      Error
        {
          oss_error_kind = "InvalidInput";
          oss_error_message = ollama_chat_provider_removed_error;
        }
  | _ ->
      Error
        {
          oss_error_kind = "InvalidInput";
          oss_error_message =
            Printf.sprintf
              "Invalid OSS provider '%s'. Must be one of: lmstudio, ollama"
              provider;
        }

let set_default_oss_provider ~codex_home provider =
  match validate_oss_provider provider with
  | Error _ as e -> e
  | Ok () -> (
      match
        builder_apply_blocking
          (builder_with_edits (builder_new ~codex_home)
             [
               Set_path
                 { segments = [ "oss_provider" ]; value = T.String provider };
             ])
      with
      | Ok () -> Ok ()
      | Error e ->
          Error
            {
              oss_error_kind = "Other";
              oss_error_message =
                Printf.sprintf "failed to persist config.toml: %s" e;
            })

(* ---------- CLI write-back entry points (features / mcp) ----------

   The library half of `codex features enable|disable` and
   `codex mcp add|remove`: validation wording and the config.toml
   mutation, ready for the CLI dispatch to call.  Messages are the
   exact stdout/stderr lines upstream prints (cli/src/main.rs
   features_cmd, cli/src/mcp_cmd.rs); errors carry the "Error: "
   prefix anyhow adds, so a fatal-printing caller matches byte for
   byte. *)

let set_feature_enabled ~codex_home ~key ~enabled =
  if not (Codex_config_toml_field_tables.is_known_feature_key key) then
    Error (Printf.sprintf "Error: Unknown feature flag: %s" key)
  else
    let builder =
      builder_set_feature_enabled (builder_new ~codex_home) ~key ~enabled
    in
    match builder_apply_blocking builder with
    | Ok () ->
        Ok
          (Printf.sprintf "%s feature `%s` in config.toml."
             (if enabled then "Enabled" else "Disabled")
             key)
    | Error e -> Error e

(* `codex mcp add` outcome (cli/src/mcp_cmd.rs run_add): the Added
   line plus the OAuth login hint, printed only when login support
   is Unknown.  Stdio servers and bearer-token HTTP servers are
   Unsupported (no hint); a plain streamable-HTTP server is Unknown
   until OAuth discovery runs (Supported discovery and the
   mcp_oauth_credentials_store = "disabled" suppression are the
   caller's/provider's arms). *)
type mcp_add_outcome = { message : string; login_hint : string option }

(* validate_server_name (cli/src/mcp_cmd.rs): run_add and
   run_remove both gate on it before touching config; the error
   carries the anyhow "Error: " prefix.  Oracle-probed fix
   round 12: 'bad name!' rejected rc1, 'a:b@c/d.e-f_g' accepted. *)
let validate_mcp_server_name name =
  let valid_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '-' || c = '_' || c = ':' || c = '@' || c = '/' || c = '.'
  in
  if name <> "" && String.for_all valid_char name then Ok ()
  else
    Error
      (Printf.sprintf
         "Error: invalid server name '%s' (use letters, numbers, \
          '-', '_', ':', '@', '/', '.')"
         name)

(* parse_env_pair (cli/src/mcp_cmd.rs, clap value_parser for
   --env): split on the first '=', key trimmed and non-empty,
   value verbatim (oracle-probed: ' K = v ' writes K = " v "). *)
let parse_env_pair raw =
  match String.index_opt raw '=' with
  | None -> Error "environment entries must be in KEY=VALUE form"
  | Some index ->
      let key = String.trim (String.sub raw 0 index) in
      if key = "" then
        Error "environment entries must be in KEY=VALUE form"
      else
        Ok
          ( key,
            String.sub raw (index + 1)
              (String.length raw - index - 1) )

let mcp_login_hint name =
  Printf.sprintf
    "MCP server may or may not require login. Run `codex mcp login %s` \
     to login."
    name

let add_mcp_server_entry ~codex_home ~name ~entry ~login_hint =
  match validate_mcp_server_name name with
  | Error e -> Error e
  | Ok () ->
      let builder =
        builder_set_mcp_server (builder_new ~codex_home) ~name ~entry
      in
      (match builder_apply_blocking builder with
       | Ok () ->
           Ok
             {
               message =
                 Printf.sprintf "Added global MCP server '%s'." name;
               login_hint;
             }
       | Error e -> Error e)

(* Stdio add, including `--env KEY=VALUE` pairs (written as the
   [mcp_servers.<name>.env] sub-table; upstream
   document_helpers::table_from_pairs sorts pairs by key, so the
   written order is alphabetical, not flag order -- oracle-probed
   fix round 4). *)
let add_mcp_server_full ~codex_home ~name ~command ~args ~env =
  (* upstream collects --env pairs into a HashMap first: a repeated
     key keeps the last value *)
  let env =
    List.fold_left
      (fun acc (k, v) -> (k, v) :: List.remove_assoc k acc)
      [] env
  in
  let entry =
    T.Table
      ((("command", T.String command)
       :: (if args = [] then []
           else
             [
               ( "args",
                 T.Array (List.map (fun arg -> T.String arg) args) );
             ]))
      @
      if env = [] then []
      else
        [
          ( "env",
            T.Table
              (List.map
                 (fun (k, v) -> (k, T.String v))
                 (List.sort
                    (fun (a, _) (b, _) -> String.compare a b)
                    env)) );
        ])
  in
  add_mcp_server_entry ~codex_home ~name ~entry ~login_hint:None

let add_mcp_server ~codex_home ~name ~command ~args =
  match add_mcp_server_full ~codex_home ~name ~command ~args ~env:[] with
  | Ok outcome -> Ok outcome.message
  | Error e -> Error e

(* Streamable-HTTP add (`--url`, optional `--bearer-token-env-var`). *)
let add_mcp_server_url ~codex_home ~name ~url ~bearer_token_env_var =
  let entry =
    T.Table
      ((("url", T.String url)
       ::
       (match bearer_token_env_var with
        | Some env_var -> [ ("bearer_token_env_var", T.String env_var) ]
        | None -> [])))
  in
  add_mcp_server_entry ~codex_home ~name ~entry
    ~login_hint:
      (match bearer_token_env_var with
       | Some _ -> None
       | None -> Some (mcp_login_hint name))

(* Removing a missing server is not an error upstream: it prints
   the not-found line and exits 0. *)
let remove_mcp_server ~codex_home ~name =
  match validate_mcp_server_name name with
  | Error e -> Error e
  | Ok () -> (
      match load_global_mcp_servers_raw ~codex_home with
  | Error e -> Error e
  | Ok servers ->
      if not (List.mem_assoc name servers) then
        Ok (Printf.sprintf "No MCP server named '%s' found." name)
      else
        let builder =
          builder_remove_mcp_server (builder_new ~codex_home) ~name
        in
        (match builder_apply_blocking builder with
         | Ok () ->
             Ok (Printf.sprintf "Removed global MCP server '%s'." name)
         | Error e -> Error e)
      )

(* ---------- mcp add login decision + oauth write-back ----------
   run_add (cli/src/mcp_cmd.rs) after the write: the callback
   line prints whenever an oauth client id produced a callback
   URL; with mcp_oauth_credentials_store = "disabled" nothing
   else prints; otherwise Supported starts the OAuth flow,
   Unknown prints the may-or-may-not hint, Unsupported prints
   nothing.  Discovery itself (oauth_login_support in
   codex-mcp/src/mcp/auth.rs) is the caller's network arm; the
   candidate gate and the post-write decision are supplied
   here.  Oracle-probed fix round 12: plain --url to a host
   whose discovery answers Unsupported prints no hint, an
   unparseable URL (discovery error = Unknown) prints it, so
   root must not print the hint unconditionally. *)

type mcp_login_support = Login_supported | Login_unsupported | Login_unknown

type mcp_add_login_action =
  | Start_oauth_login
  | Print_login_hint
  | No_login_action

(* oauth_login_candidate + run_add discovery gate: discovery
   runs only for streamable-HTTP without a bearer env var, and
   only when local login is enabled or an oauth client id is
   present (the id needs the issuer-bound callback mode). *)
let mcp_add_discovery_needed ~is_http ~bearer_token_env_var
    ~store_disabled ~oauth_client_id =
  is_http && bearer_token_env_var = None
  && ((not store_disabled) || oauth_client_id <> None)

(* resolve_mcp_oauth_callback_url (rmcp-client
   oauth_callback.rs, CallbackSpecific arm -- the oracle arm;
   source-newer IssuerBound keeps the configured URL verbatim
   and is registered drift, cfg-288): the callback id is
   base64url-no-pad of the first 9 bytes of SHA-256 over the
   WHATWG-normalized server URL minus fragment, appended as
   the last path segment of the configured global callback
   URL (default http://127.0.0.1/callback), preserving query
   and fragment.  Normalization transcribed for the arms
   oracle-probed fix round 15: scheme/host lowercased,
   default port dropped, empty path becomes "/", extra
   leading slashes on special schemes collapse into the
   authority.  Error strings are bare (dispatcher adds
   "Error: ") with the anyhow cause chain inline. *)
let url_parse_normalized raw =
  let is_scheme_char c =
    (c >= 'a' && c <= 'z')
    || (c >= 'A' && c <= 'Z')
    || (c >= '0' && c <= '9')
    || c = '+' || c = '-' || c = '.'
  in
  match String.index_opt raw ':' with
  | None -> Error "relative URL without a base"
  | Some colon ->
      let scheme =
        String.lowercase_ascii (String.sub raw 0 colon)
      in
      if
        colon = 0
        || not (String.for_all is_scheme_char scheme)
        || String.contains raw ' '
      then Error "relative URL without a base"
      else
        let rest =
          String.sub raw (colon + 1)
            (String.length raw - colon - 1)
        in
        let special =
          List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp" ]
        in
        if not special then
          (* opaque-path URL: no host (source host_str gate) *)
          Ok (scheme, None, rest, None, None)
        else
          let rest =
            let rec strip s =
              if String.length s > 0 && s.[0] = '/' then
                strip (String.sub s 1 (String.length s - 1))
              else if String.length s > 0 && s.[0] = '\\' then
                strip (String.sub s 1 (String.length s - 1))
              else s
            in
            strip rest
          in
          let authority_end =
            let rec find i =
              if i >= String.length rest then i
              else if
                rest.[i] = '/' || rest.[i] = '?' || rest.[i] = '#'
              then i
              else find (i + 1)
            in
            find 0
          in
          let authority = String.sub rest 0 authority_end in
          let tail =
            String.sub rest authority_end
              (String.length rest - authority_end)
          in
          if authority = "" then Error "empty host"
          else
            let userinfo, host_port =
              match String.rindex_opt authority '@' with
              | Some at ->
                  ( Some (String.sub authority 0 at),
                    String.sub authority (at + 1)
                      (String.length authority - at - 1) )
              | None -> (None, authority)
            in
            let host, port =
              match String.rindex_opt host_port ':' with
              | Some c
                when c + 1 < String.length host_port
                     && String.for_all
                          (fun ch -> ch >= '0' && ch <= '9')
                          (String.sub host_port (c + 1)
                             (String.length host_port - c - 1)) ->
                  ( String.sub host_port 0 c,
                    Some
                      (int_of_string
                         (String.sub host_port (c + 1)
                            (String.length host_port - c - 1))) )
              | _ -> (host_port, None)
            in
            let default_port =
              match scheme with
              | "http" | "ws" -> Some 80
              | "https" | "wss" -> Some 443
              | "ftp" -> Some 21
              | _ -> None
            in
            let port =
              if port = default_port then None else port
            in
            let authority =
              (match userinfo with
              | Some u -> u ^ "@"
              | None -> "")
              ^ String.lowercase_ascii host
              ^ match port with
                | Some p -> ":" ^ string_of_int p
                | None -> ""
            in
            let path, query, fragment =
              let frag_at = String.index_opt tail '#' in
              let before_frag, fragment =
                match frag_at with
                | Some i ->
                    ( String.sub tail 0 i,
                      Some
                        (String.sub tail (i + 1)
                           (String.length tail - i - 1)) )
                | None -> (tail, None)
              in
              match String.index_opt before_frag '?' with
              | Some i ->
                  ( String.sub before_frag 0 i,
                    Some
                      (String.sub before_frag (i + 1)
                         (String.length before_frag - i - 1)),
                    fragment )
              | None -> (before_frag, None, fragment)
            in
            let path = if path = "" then "/" else path in
            Ok
              ( scheme,
                Some authority,
                path,
                query,
                fragment )

let url_render (scheme, authority, path, query, fragment) =
  scheme ^ "://"
  ^ Option.value authority ~default:""
  ^ path
  ^ (match query with Some q -> "?" ^ q | None -> "")
  ^ match fragment with Some f -> "#" ^ f | None -> ""

let base64_url_no_pad_encode data =
  let alphabet =
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
  in
  let buf = Buffer.create ((String.length data * 4 / 3) + 4) in
  let n = String.length data in
  let rec go i =
    if i < n then (
      let a = Char.code data.[i] in
      let b = if i + 1 < n then Char.code data.[i + 1] else 0 in
      let c = if i + 2 < n then Char.code data.[i + 2] else 0 in
      Buffer.add_char buf alphabet.[a lsr 2];
      Buffer.add_char buf alphabet.[((a land 3) lsl 4) lor (b lsr 4)];
      if i + 1 < n then
        Buffer.add_char buf
          alphabet.[((b land 15) lsl 2) lor (c lsr 6)];
      if i + 2 < n then Buffer.add_char buf alphabet.[c land 63];
      go (i + 3))
  in
  go 0;
  Buffer.contents buf

let mcp_oauth_callback_id ~server_url =
  match url_parse_normalized server_url with
  | Error cause ->
      Error
        (Printf.sprintf
           "invalid MCP server URL `%s`\n\nCaused by:\n    %s"
           server_url cause)
  | Ok ((_, None, _, _, _) as _parsed) ->
      Error
        (Printf.sprintf
           "MCP server URL `%s` must include a host" server_url)
  | Ok (scheme, authority, path, query, _fragment) ->
      let normalized =
        url_render (scheme, authority, path, query, None)
      in
      let digest =
        Codex_config_tls_crypto.sha256 normalized
      in
      Ok
        (base64_url_no_pad_encode (String.sub digest 0 9))

let resolve_mcp_oauth_callback_url ~server_url
    ~global_callback_url =
  match mcp_oauth_callback_id ~server_url with
  | Error _ as err -> err
  | Ok callback_id -> (
      let redirect =
        Option.value global_callback_url
          ~default:"http://127.0.0.1/callback"
      in
      match url_parse_normalized redirect with
      | Error cause ->
          Error
            (Printf.sprintf
               "invalid redirect URI `%s`\n\nCaused by:\n    %s"
               redirect cause)
      | Ok (scheme, authority, path, query, fragment) ->
          let last_segment =
            match String.rindex_opt path '/' with
            | Some i ->
                String.sub path (i + 1)
                  (String.length path - i - 1)
            | None -> path
          in
          if last_segment = callback_id then
            Ok (url_render (scheme, authority, path, query, fragment))
          else
            let path =
              if
                String.length path > 0
                && path.[String.length path - 1] = '/'
              then path ^ callback_id
              else path ^ "/" ^ callback_id
            in
            Ok
              (url_render
                 (scheme, authority, path, query, fragment)))

(* run_add: a callback URL is resolved (and persisted) only
   when an oauth client id is present; root passes the result
   as ~callback_url into add_mcp_server_url_oauth instead of
   None, and prints outcome.oauth_callback_line. *)
let mcp_add_callback_url_of_config
    (config : Codex_config_toml_types.config_toml) ~server_url
    ~oauth_client_id =
  match oauth_client_id with
  | None -> Ok None
  | Some _ -> (
      match
        resolve_mcp_oauth_callback_url ~server_url
          ~global_callback_url:config.mcp_oauth_callback_url
      with
      | Ok url -> Ok (Some url)
      | Error _ as err -> err)

let mcp_add_login_action ~store_disabled ~support =
  if store_disabled then No_login_action
  else
    match support with
    | Login_supported -> Start_oauth_login
    | Login_unknown -> Print_login_hint
    | Login_unsupported -> No_login_action

(* run_add oauth client-secret gates, in source order, before
   discovery or any write. *)
let validate_mcp_oauth_client_secret ~oauth_client_id
    ~oauth_client_secret =
  match oauth_client_secret with
  | None -> Ok ()
  | Some secret ->
      if String.trim secret = "" then
        Error "Error: --oauth-client-secret must not be empty"
      else if
        match oauth_client_id with
        | None -> true
        | Some client_id -> String.trim client_id = ""
      then
        Error
          "Error: --oauth-client-secret requires a nonempty \
           --oauth-client-id"
      else Ok ()

(* --env together with --url: clap's flattened stdio group is
   present, so run_add takes the stdio arm and fails on the
   missing command (oracle-probed).  Root's argument shaping
   consults this before choosing a transport. *)
let mcp_add_env_with_url_error = "Error: command is required"

let mcp_add_command_required_error = "Error: command is required"

(* Write/load failure contexts (anyhow chains): run_add and
   run_remove wrap the builder apply in the write context;
   the oracle's remove loads first under the load context. *)
let mcp_write_error_context ~codex_home cause =
  Printf.sprintf
    "Error: failed to write MCP servers to %s\n\nCaused by:\n    %s"
    codex_home cause

let mcp_load_error_context ~codex_home cause =
  Printf.sprintf
    "Error: failed to load MCP servers from %s\n\nCaused by:\n    %s"
    codex_home cause

type mcp_add_oauth_outcome = {
  oauth_message : string;
  oauth_callback_line : string option;
  oauth_login_action : mcp_add_login_action;
  oauth_login_hint : string option;
}

(* Streamable-HTTP add with the full oauth surface
   (--oauth-client-id/--oauth-client-secret/--oauth-resource;
   callback_url resolved by the caller's rmcp arm when a
   client id is present).  Entry serialization follows
   document_helpers::serialize_mcp_server_config: url,
   bearer_token_env_var, oauth_resource (empty omitted), then
   the [oauth] sub-table (client_id empty omitted,
   client_secret, callback_url; empty table omitted).
   Oracle-probed byte shape fix round 12. *)
let add_mcp_server_url_oauth ~codex_home ~name ~url
    ~bearer_token_env_var ~oauth_client_id ~oauth_client_secret
    ~oauth_resource ~callback_url ~store_disabled ~support =
  match validate_mcp_server_name name with
  | Error e -> Error e
  | Ok () -> (
      match
        validate_mcp_oauth_client_secret ~oauth_client_id
          ~oauth_client_secret
      with
      | Error e -> Error e
      | Ok () ->
          let oauth_fields =
            (match oauth_client_id with
             | Some client_id when client_id <> "" ->
                 [ ("client_id", T.String client_id) ]
             | _ -> [])
            @ (match oauth_client_secret with
               | Some secret -> [ ("client_secret", T.String secret) ]
               | None -> [])
            @
            match callback_url with
            | Some callback -> [ ("callback_url", T.String callback) ]
            | None -> []
          in
          let entry =
            T.Table
              ((("url", T.String url)
               :: (match bearer_token_env_var with
                   | Some env_var ->
                       [ ("bearer_token_env_var", T.String env_var) ]
                   | None -> [])
               @ (match oauth_resource with
                  | Some resource when resource <> "" ->
                      [ ("oauth_resource", T.String resource) ]
                  | _ -> []))
              @
              if oauth_fields = [] then []
              else [ ("oauth", T.Table oauth_fields) ])
          in
          let action =
            mcp_add_login_action ~store_disabled ~support
          in
          (match
             add_mcp_server_entry ~codex_home ~name ~entry
               ~login_hint:None
           with
           | Error e -> Error e
           | Ok outcome ->
               Ok
                 {
                   oauth_message = outcome.message;
                   oauth_callback_line =
                     (match (oauth_client_id, callback_url) with
                      | Some _, Some callback ->
                          Some ("OAuth callback URL: " ^ callback)
                      | _ -> None);
                   oauth_login_action = action;
                   oauth_login_hint =
                     (match action with
                      | Print_login_hint -> Some (mcp_login_hint name)
                      | Start_oauth_login | No_login_action -> None);
                 }))
