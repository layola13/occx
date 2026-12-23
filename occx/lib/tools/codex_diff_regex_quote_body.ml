(* Round 21 tools long-tail: similar / regex / gix quote
   engines that were injected oracles in earlier rounds.

   Upstream sources (codex 52baeae + Cargo.lock pins):
   - similar 2.7.0 TextDiff::from_lines +
     unified_diff().context_radius(n) as used by
     apply-patch/src/file_update.rs (context 1) and
     git-utils/src/baseline.rs render_unified_diff.
     Default algorithm upstream is Myers.
   - regex crate as used by git-utils/src/apply.rs
     regex_ci patterns (19 named-capture patterns
     copied verbatim below) and shell-command
     windows_dangerous_commands pattern shape.
   - gix quote::ansi_c::undo as used by
     git-utils/src/operations.rs decode_git_path
     (consumed must equal line length, UTF-8 strict).

   ococ reuse (copy-style, no ocaml_opencode_lib link):
   Codex_unicode_nucleo_ansi_body fold for (?i),
   Codex_file_search_watcher_body is_valid_utf8,
   Codex_git_apply_baseline_body parse precedence
   shapes referenced.  ococ has no similar/regex/gix
   equivalent to carry.  New-written: Myers diff,
   ops grouping, unified render, regex parser +
   backtracking matcher with captures, ansi-c
   quote/undo. *)

module Uni = Codex_unicode_nucleo_ansi_body
module Fs = Codex_file_search_watcher_body

(* ============================================================ *)
(* 1. similar: line splitting                                   *)
(* ============================================================ *)

(* LinesWithTerminator: split after each \n; a trailing
   \r stays part of the line; final unterminated line
   kept as-is; empty input yields no lines. *)
let split_lines_with_terminator s =
  let len = String.length s in
  let rec go start i acc =
    if i >= len then
      if start < len then
        List.rev (String.sub s start (len - start) :: acc)
      else List.rev acc
    else if s.[i] = '\n' then
      go (i + 1) (i + 1) (String.sub s start (i + 1 - start) :: acc)
    else go start (i + 1) acc
  in
  go 0 0 []

let split_words_with_terminator s =
  (* similar WordsWithTerminator: word chars run, then
     following whitespace run attached. *)
  let len = String.length s in
  let is_space c = c = ' ' || c = '\t' || c = '\n' || c = '\r' in
  let rec go i acc =
    if i >= len then List.rev acc
    else
      let j = ref i in
      while !j < len && not (is_space s.[!j]) do
        incr j
      done;
      while !j < len && is_space s.[!j] do
        incr j
      done;
      go !j (String.sub s i (!j - i) :: acc)
  in
  go 0 []

let split_chars s =
  Uni.decode_utf8 s |> List.map (fun cp -> Uni.encode_utf8 [ cp ])

(* ============================================================ *)
(* 2. similar: Myers diff + ops                                 *)
(* ============================================================ *)

type diff_op =
  | Equal of { old_start : int; old_len : int; new_start : int }
  | Delete of { old_start : int; old_len : int; new_start : int }
  | Insert of { old_start : int; new_start : int; new_len : int }
  | Replace of {
      old_start : int;
      old_len : int;
      new_start : int;
      new_len : int;
    }

type diff_tag = Tag_equal | Tag_delete | Tag_insert | Tag_replace

let diff_op_tag = function
  | Equal _ -> Tag_equal
  | Delete _ -> Tag_delete
  | Insert _ -> Tag_insert
  | Replace _ -> Tag_replace

let diff_op_old_range = function
  | Equal r -> (r.old_start, r.old_start + r.old_len)
  | Delete r -> (r.old_start, r.old_start + r.old_len)
  | Insert r -> (r.old_start, r.old_start)
  | Replace r -> (r.old_start, r.old_start + r.old_len)

let diff_op_new_range = function
  | Equal r -> (r.new_start, r.new_start + r.old_len)
  | Delete r -> (r.new_start, r.new_start)
  | Insert r -> (r.new_start, r.new_start + r.new_len)
  | Replace r -> (r.new_start, r.new_start + r.new_len)

(* Myers O(ND) with V-array trace, common prefix/suffix
   trimmed first (similar does the same via
   utils::common_prefix_len/suffix).  Edit script is a
   list of (tag, old_idx option, new_idx option). *)
type edit_step =
  | Step_equal of int * int
  | Step_delete of int
  | Step_insert of int

let myers_steps old_items new_items =
  let old_arr = Array.of_list old_items in
  let new_arr = Array.of_list new_items in
  let n = Array.length old_arr and m = Array.length new_arr in
  let prefix = ref 0 in
  while
    !prefix < n && !prefix < m && old_arr.(!prefix) = new_arr.(!prefix)
  do
    incr prefix
  done;
  let suffix = ref 0 in
  while
    !suffix < n - !prefix && !suffix < m - !prefix
    && old_arr.(n - 1 - !suffix) = new_arr.(m - 1 - !suffix)
  do
    incr suffix
  done;
  let a = Array.sub old_arr !prefix (n - !prefix - !suffix) in
  let b = Array.sub new_arr !prefix (m - !prefix - !suffix) in
  let an = Array.length a and bm = Array.length b in
  let middle_steps =
    if an = 0 then List.init bm (fun j -> Step_insert (!prefix + j))
    else if bm = 0 then List.init an (fun i -> Step_delete (!prefix + i))
    else
      let max_d = an + bm in
      let offset = max_d in
      let v = Array.make ((2 * max_d) + 1) 0 in
      let trace = ref [] in
      let found_d = ref (-1) in
      let d = ref 0 in
      while !found_d < 0 && !d <= max_d do
        trace := Array.copy v :: !trace;
        let k = ref (- !d) in
        while !k <= !d && !found_d < 0 do
          let x =
            if
              !k = - !d
              || (!k <> !d && v.(offset + !k - 1) < v.(offset + !k + 1))
            then v.(offset + !k + 1)
            else v.(offset + !k - 1) + 1
          in
          let x = ref x in
          let y = ref (!x - !k) in
          while !x < an && !y < bm && a.(!x) = b.(!y) do
            incr x;
            incr y
          done;
          v.(offset + !k) <- !x;
          if !x >= an && !y >= bm then found_d := !d;
          k := !k + 2
        done;
        incr d
      done;
      (* backtrack through trace (trace head = V before
         last d) *)
      let trace_arr = Array.of_list (List.rev !trace) in
      let steps = ref [] in
      let x = ref an and y = ref bm in
      for dd = !found_d downto 1 do
        let v_prev = trace_arr.(dd) in
        let k = !x - !y in
        let prev_k =
          if
            k = -dd
            || (k <> dd && v_prev.(offset + k - 1) < v_prev.(offset + k + 1))
          then k + 1
          else k - 1
        in
        let prev_x = v_prev.(offset + prev_k) in
        let prev_y = prev_x - prev_k in
        while !x > prev_x && !y > prev_y do
          steps :=
            Step_equal (!prefix + !x - 1, !prefix + !y - 1) :: !steps;
          decr x;
          decr y
        done;
        if !x = prev_x then begin
          steps := Step_insert (!prefix + !y - 1) :: !steps;
          decr y
        end
        else begin
          steps := Step_delete (!prefix + !x - 1) :: !steps;
          decr x
        end
      done;
      while !x > 0 && !y > 0 do
        steps :=
          Step_equal (!prefix + !x - 1, !prefix + !y - 1) :: !steps;
        decr x;
        decr y
      done;
      !steps
  in
  let prefix_steps =
    List.init !prefix (fun i -> Step_equal (i, i))
  in
  let suffix_steps =
    List.init !suffix (fun i ->
        Step_equal (n - !suffix + i, m - !suffix + i))
  in
  prefix_steps @ middle_steps @ suffix_steps

(* Coalesce steps into ops; adjacent delete+insert (in
   either order) merge into Replace (similar ops()). *)
let ops_of_steps steps =
  let ops = ref [] in
  let old_pos = ref 0 and new_pos = ref 0 in
  let pending_delete = ref 0 and pending_insert = ref 0 in
  let flush_pending () =
    if !pending_delete > 0 && !pending_insert > 0 then
      ops :=
        Replace
          {
            old_start = !old_pos - !pending_delete;
            old_len = !pending_delete;
            new_start = !new_pos - !pending_insert;
            new_len = !pending_insert;
          }
        :: !ops
    else if !pending_delete > 0 then
      ops :=
        Delete
          {
            old_start = !old_pos - !pending_delete;
            old_len = !pending_delete;
            new_start = !new_pos;
          }
        :: !ops
    else if !pending_insert > 0 then
      ops :=
        Insert
          {
            old_start = !old_pos;
            new_start = !new_pos - !pending_insert;
            new_len = !pending_insert;
          }
        :: !ops;
    pending_delete := 0;
    pending_insert := 0
  in
  List.iter
    (function
      | Step_equal _ ->
          flush_pending ();
          let start_old = !old_pos and start_new = !new_pos in
          incr old_pos;
          incr new_pos;
          (match !ops with
          | Equal r :: rest
            when r.old_start + r.old_len = start_old
                 && r.new_start + r.old_len = start_new ->
              ops :=
                Equal { r with old_len = r.old_len + 1 } :: rest
          | _ ->
              ops :=
                Equal
                  { old_start = start_old; old_len = 1; new_start = start_new }
                :: !ops)
      | Step_delete _ ->
          incr old_pos;
          incr pending_delete
      | Step_insert _ ->
          incr new_pos;
          incr pending_insert)
    steps;
  flush_pending ();
  List.rev !ops

let diff_ops old_items new_items =
  ops_of_steps (myers_steps old_items new_items)

(* grouped_ops(context): trim leading/trailing equal
   ops to context, split groups where an equal op is
   longer than 2*context. *)
let grouped_ops ~context ops =
  let ops =
    match ops with
    | Equal r :: rest when r.old_len > context ->
        Equal
          {
            old_start = r.old_start + r.old_len - context;
            old_len = context;
            new_start = r.new_start + r.old_len - context;
          }
        :: rest
    | _ -> ops
  in
  let ops =
    match List.rev ops with
    | Equal r :: rest when r.old_len > context ->
        List.rev
          (Equal { r with old_len = context } :: rest)
    | _ -> ops
  in
  if ops = [] then []
  else if List.for_all (fun op -> diff_op_tag op = Tag_equal) ops
  then []
  else
    let groups = ref [] in
    let current = ref [] in
    List.iter
      (fun op ->
        match op with
        | Equal r when r.old_len > 2 * context ->
            let head =
              Equal { r with old_len = context }
            in
            let tail =
              Equal
                {
                  old_start = r.old_start + r.old_len - context;
                  old_len = context;
                  new_start = r.new_start + r.old_len - context;
                }
            in
            current := head :: !current;
            groups := List.rev !current :: !groups;
            current := [ tail ]
        | _ -> current := op :: !current)
      ops;
    if !current <> [] then groups := List.rev !current :: !groups;
    List.rev !groups

type text_diff = {
  old_lines : string list;
  new_lines : string list;
  ops : diff_op list;
}

let text_diff_from_lines old_text new_text =
  let old_lines = split_lines_with_terminator old_text in
  let new_lines = split_lines_with_terminator new_text in
  { old_lines; new_lines; ops = diff_ops old_lines new_lines }

let text_diff_ratio diff =
  let matches =
    List.fold_left
      (fun acc op ->
        match op with Equal r -> acc + r.old_len | _ -> acc)
      0 diff.ops
  in
  let total =
    List.length diff.old_lines + List.length diff.new_lines
  in
  if total = 0 then 1.0
  else 2.0 *. float_of_int matches /. float_of_int total

(* Unified diff render (similar UnifiedDiff): no file
   headers unless set upstream (apply-patch/baseline
   call sites set none here); hunk header
   @@ -old_start,old_len +new_start,new_len @@ with
   ,len omitted when len=1 and start adjusted when
   len=0; "\ No newline at end of file" after a line
   without terminator. *)
let unified_diff_render ~context diff =
  let buf = Buffer.create 256 in
  let old_arr = Array.of_list diff.old_lines in
  let new_arr = Array.of_list diff.new_lines in
  let emit sign line =
    Buffer.add_char buf sign;
    Buffer.add_string buf line;
    if not (String.ends_with ~suffix:"\n" line) then
      Buffer.add_string buf "\n\\ No newline at end of file\n"
  in
  let range_text start len =
    if len = 1 then string_of_int (start + 1)
    else if len = 0 then Printf.sprintf "%d,0" start
    else Printf.sprintf "%d,%d" (start + 1) len
  in
  List.iter
    (fun group ->
      let first = List.hd group and last = List.nth group (List.length group - 1) in
      let old_start, _ = diff_op_old_range first in
      let _, old_end = diff_op_old_range last in
      let new_start, _ = diff_op_new_range first in
      let _, new_end = diff_op_new_range last in
      Buffer.add_string buf
        (Printf.sprintf "@@ -%s +%s @@\n"
           (range_text old_start (old_end - old_start))
           (range_text new_start (new_end - new_start)));
      List.iter
        (fun op ->
          match op with
          | Equal r ->
              for i = 0 to r.old_len - 1 do
                emit ' ' old_arr.(r.old_start + i)
              done
          | Delete r ->
              for i = 0 to r.old_len - 1 do
                emit '-' old_arr.(r.old_start + i)
              done
          | Insert r ->
              for i = 0 to r.new_len - 1 do
                emit '+' new_arr.(r.new_start + i)
              done
          | Replace r ->
              for i = 0 to r.old_len - 1 do
                emit '-' old_arr.(r.old_start + i)
              done;
              for i = 0 to r.new_len - 1 do
                emit '+' new_arr.(r.new_start + i)
              done)
        group)
    (grouped_ops ~context diff.ops);
  Buffer.contents buf

(* apply-patch call site: context_radius(1). *)
let unified_diff_context1 old_text new_text =
  unified_diff_render ~context:1
    (text_diff_from_lines old_text new_text)

(* ============================================================ *)
(* 3. regex engine (regex crate subset used upstream)           *)
(* ============================================================ *)

type regex_flags = {
  flag_i : bool;
  flag_m : bool;
  flag_s : bool;
  flag_x : bool;
}

let regex_flags_default =
  { flag_i = false; flag_m = false; flag_s = false; flag_x = false }

type char_class_item =
  | Class_range of int * int
  | Class_digit
  | Class_not_digit
  | Class_space
  | Class_not_space
  | Class_word
  | Class_not_word

type regex_ast =
  | Re_empty
  | Re_char of int
  | Re_any (* . *)
  | Re_class of bool * char_class_item list (* negated *)
  | Re_concat of regex_ast list
  | Re_alt of regex_ast list
  | Re_repeat of regex_ast * int * int option * bool (* greedy *)
  | Re_group of int option * string option * regex_ast
  | Re_anchor_start
  | Re_anchor_end
  | Re_word_boundary of bool (* true = \b *)

type regex_compiled = {
  ast : regex_ast;
  flags : regex_flags;
  group_names : (int * string) list;
  group_count : int;
}

exception Regex_parse_error of string

let regex_parse pattern =
  let len = String.length pattern in
  let pos = ref 0 in
  let flags = ref regex_flags_default in
  let group_count = ref 0 in
  let group_names = ref [] in
  let peek () = if !pos < len then Some pattern.[!pos] else None in
  let advance () =
    let c = pattern.[!pos] in
    incr pos;
    c
  in
  let expect c =
    if !pos >= len || pattern.[!pos] <> c then
      raise
        (Regex_parse_error
           (Printf.sprintf "expected %c at %d" c !pos));
    incr pos
  in
  (* leading (?flags) applies to whole pattern *)
  let parse_flag_group () =
    (* pos at '('; check (?...) forms *)
    if !pos + 1 < len && pattern.[!pos + 1] = '?' then
      let rec scan j =
        if j >= len then None
        else if pattern.[j] = ')' then Some j
        else if pattern.[j] = ':' then Some (-j)
        else scan (j + 1)
      in
      match scan (!pos + 2) with
      | Some j when j > 0 ->
          let body = String.sub pattern (!pos + 2) (j - !pos - 2) in
          let negated = ref false in
          String.iter
            (fun c ->
              match c with
              | '-' -> negated := true
              | 'i' ->
                  flags := { !flags with flag_i = not !negated }
              | 'm' ->
                  flags := { !flags with flag_m = not !negated }
              | 's' ->
                  flags := { !flags with flag_s = not !negated }
              | 'x' ->
                  flags := { !flags with flag_x = not !negated }
              | 'U' | 'R' | 'u' -> ()
              | _ ->
                  raise
                    (Regex_parse_error
                       (Printf.sprintf "unknown flag %c" c)))
            body;
          pos := j + 1;
          true
      | _ -> false
    else false
  in
  let parse_escape_char () =
    (* pos after backslash *)
    if !pos >= len then raise (Regex_parse_error "trailing backslash");
    let c = advance () in
    match c with
    | 'n' -> 0x0A
    | 'r' -> 0x0D
    | 't' -> 0x09
    | 'f' -> 0x0C
    | 'v' -> 0x0B
    | 'a' -> 0x07
    | '0' .. '9' -> Char.code c - Char.code '0'
    | 'x' ->
        if !pos + 1 < len then begin
          let hex =
            String.sub pattern !pos 2
          in
          pos := !pos + 2;
          int_of_string ("0x" ^ hex)
        end
        else raise (Regex_parse_error "bad \\x escape")
    | _ -> Char.code c
  in
  let rec parse_alt () =
    let first = parse_concat () in
    let rec collect acc =
      match peek () with
      | Some '|' ->
          incr pos;
          collect (parse_concat () :: acc)
      | _ -> List.rev acc
    in
    match collect [ first ] with
    | [ single ] -> single
    | many -> Re_alt many
  and parse_concat () =
    let rec go acc =
      match peek () with
      | None | Some '|' | Some ')' -> List.rev acc
      | Some _ ->
          if !flags.flag_x && (pattern.[!pos] = ' ' || pattern.[!pos] = '\t')
          then begin
            incr pos;
            go acc
          end
          else
            let atom = parse_atom () in
            let atom = parse_quantifier atom in
            go (atom :: acc)
    in
    match go [] with
    | [] -> Re_empty
    | [ single ] -> single
    | many -> Re_concat many
  and parse_quantifier atom =
    match peek () with
    | Some '*' ->
        incr pos;
        let greedy = parse_lazy () in
        Re_repeat (atom, 0, None, greedy)
    | Some '+' ->
        incr pos;
        let greedy = parse_lazy () in
        Re_repeat (atom, 1, None, greedy)
    | Some '?' ->
        incr pos;
        let greedy = parse_lazy () in
        Re_repeat (atom, 0, Some 1, greedy)
    | Some '{' -> (
        let save = !pos in
        incr pos;
        let read_int () =
          let start = !pos in
          while
            !pos < len && pattern.[!pos] >= '0' && pattern.[!pos] <= '9'
          do
            incr pos
          done;
          if !pos = start then None
          else Some (int_of_string (String.sub pattern start (!pos - start)))
        in
        match read_int () with
        | None ->
            pos := save;
            atom
        | Some lo -> (
            let hi =
              match peek () with
              | Some ',' ->
                  incr pos;
                  read_int ()
              | _ -> Some lo
            in
            match peek () with
            | Some '}' ->
                incr pos;
                let greedy = parse_lazy () in
                Re_repeat (atom, lo, hi, greedy)
            | _ ->
                pos := save;
                atom))
    | _ -> atom
  and parse_lazy () =
    match peek () with
    | Some '?' ->
        incr pos;
        false
    | Some '+' ->
        (* possessive: regex crate rejects; treat greedy *)
        incr pos;
        true
    | _ -> true
  and parse_atom () =
    match peek () with
    | None -> Re_empty
    | Some '(' ->
        if parse_flag_group () then parse_atom ()
        else begin
          incr pos;
          let group_index, group_name =
            if !pos + 1 < len && pattern.[!pos] = '?' then begin
              match pattern.[!pos + 1] with
              | ':' ->
                  pos := !pos + 2;
                  (None, None)
              | 'P' when !pos + 2 < len && pattern.[!pos + 2] = '<' ->
                  let start = !pos + 3 in
                  let rec find j =
                    if j >= len then
                      raise (Regex_parse_error "unterminated group name")
                    else if pattern.[j] = '>' then j
                    else find (j + 1)
                  in
                  let stop = find start in
                  let name = String.sub pattern start (stop - start) in
                  pos := stop + 1;
                  incr group_count;
                  group_names := (!group_count, name) :: !group_names;
                  (Some !group_count, Some name)
              | '<' ->
                  let start = !pos + 2 in
                  let rec find j =
                    if j >= len then
                      raise (Regex_parse_error "unterminated group name")
                    else if pattern.[j] = '>' then j
                    else find (j + 1)
                  in
                  let stop = find start in
                  let name = String.sub pattern start (stop - start) in
                  pos := stop + 1;
                  incr group_count;
                  group_names := (!group_count, name) :: !group_names;
                  (Some !group_count, Some name)
              | _ ->
                  (* (?flags:...) scoped: flags apply inside;
                     model as non-capturing, flags global *)
                  let rec find j =
                    if j >= len then
                      raise (Regex_parse_error "unterminated (?")
                    else if pattern.[j] = ':' then j
                    else find (j + 1)
                  in
                  let colon = find (!pos + 1) in
                  let body =
                    String.sub pattern (!pos + 1) (colon - !pos - 1)
                  in
                  String.iter
                    (fun c ->
                      match c with
                      | 'i' -> flags := { !flags with flag_i = true }
                      | 'm' -> flags := { !flags with flag_m = true }
                      | 's' -> flags := { !flags with flag_s = true }
                      | 'x' -> flags := { !flags with flag_x = true }
                      | '-' | 'U' | 'R' | 'u' -> ()
                      | _ -> ())
                    body;
                  pos := colon + 1;
                  (None, None)
            end
            else begin
              incr group_count;
              (Some !group_count, None)
            end
          in
          let inner = parse_alt () in
          expect ')';
          Re_group (group_index, group_name, inner)
        end
    | Some '[' -> parse_class ()
    | Some '.' ->
        incr pos;
        Re_any
    | Some '^' ->
        incr pos;
        Re_anchor_start
    | Some '$' ->
        incr pos;
        Re_anchor_end
    | Some '\\' -> (
        incr pos;
        match peek () with
        | Some 'd' ->
            incr pos;
            Re_class (false, [ Class_digit ])
        | Some 'D' ->
            incr pos;
            Re_class (false, [ Class_not_digit ])
        | Some 's' ->
            incr pos;
            Re_class (false, [ Class_space ])
        | Some 'S' ->
            incr pos;
            Re_class (false, [ Class_not_space ])
        | Some 'w' ->
            incr pos;
            Re_class (false, [ Class_word ])
        | Some 'W' ->
            incr pos;
            Re_class (false, [ Class_not_word ])
        | Some 'b' ->
            incr pos;
            Re_word_boundary true
        | Some 'B' ->
            incr pos;
            Re_word_boundary false
        | Some 'A' ->
            incr pos;
            Re_anchor_start
        | Some 'z' ->
            incr pos;
            Re_anchor_end
        | _ -> Re_char (parse_escape_char ()))
    | Some c ->
        incr pos;
        Re_char (Char.code c)
  and parse_class () =
    incr pos;
    let negated =
      match peek () with
      | Some '^' ->
          incr pos;
          true
      | _ -> false
    in
    let items = ref [] in
    let first = ref true in
    let read_class_char () =
      match peek () with
      | Some '\\' -> (
          incr pos;
          match peek () with
          | Some 'd' ->
              incr pos;
              `Item Class_digit
          | Some 'D' ->
              incr pos;
              `Item Class_not_digit
          | Some 's' ->
              incr pos;
              `Item Class_space
          | Some 'S' ->
              incr pos;
              `Item Class_not_space
          | Some 'w' ->
              incr pos;
              `Item Class_word
          | Some 'W' ->
              incr pos;
              `Item Class_not_word
          | _ -> `Char (parse_escape_char ()))
      | Some c ->
          incr pos;
          `Char (Char.code c)
      | None -> raise (Regex_parse_error "unterminated class")
    in
    let rec go () =
      match peek () with
      | Some ']' when not !first ->
          incr pos;
          Re_class (negated, List.rev !items)
      | None -> raise (Regex_parse_error "unterminated class")
      | _ -> (
          first := false;
          match read_class_char () with
          | `Item item ->
              items := item :: !items;
              go ()
          | `Char lo -> (
              match peek () with
              | Some '-'
                when !pos + 1 < len && pattern.[!pos + 1] <> ']' ->
                  incr pos;
                  (match read_class_char () with
                  | `Char hi -> items := Class_range (lo, hi) :: !items
                  | `Item _ ->
                      raise (Regex_parse_error "bad class range"));
                  go ()
              | _ ->
                  items := Class_range (lo, lo) :: !items;
                  go ()))
    in
    go ()
  in
  let ast = parse_alt () in
  if !pos < len then
    raise
      (Regex_parse_error
         (Printf.sprintf "unexpected %c at %d" pattern.[!pos] !pos));
  {
    ast;
    flags = !flags;
    group_names = List.rev !group_names;
    group_count = !group_count;
  }

let regex_compile pattern =
  try Ok (regex_parse pattern)
  with Regex_parse_error msg -> Error msg

(* Matcher: backtracking over codepoints with capture
   spans (scalar indices).  Leftmost-first semantics
   (regex crate is leftmost-first for captures). *)
type regex_match = {
  match_start : int;
  match_end : int;
  captures : (int * int) option array; (* index 0 = whole *)
}

let is_word_cp cp =
  cp >= 0x41 && cp <= 0x5A || cp >= 0x61 && cp <= 0x7A
  || cp >= 0x30 && cp <= 0x39 || cp = 0x5F || cp >= 0xC0

let class_item_matches item cp =
  match item with
  | Class_range (lo, hi) -> cp >= lo && cp <= hi
  | Class_digit -> cp >= 0x30 && cp <= 0x39
  | Class_not_digit -> not (cp >= 0x30 && cp <= 0x39)
  | Class_space ->
      List.mem cp [ 0x20; 0x09; 0x0A; 0x0D; 0x0B; 0x0C ]
  | Class_not_space ->
      not (List.mem cp [ 0x20; 0x09; 0x0A; 0x0D; 0x0B; 0x0C ])
  | Class_word -> is_word_cp cp
  | Class_not_word -> not (is_word_cp cp)

let regex_search compiled input =
  let cps = Array.of_list (Uni.decode_utf8 input) in
  let n = Array.length cps in
  let flags = compiled.flags in
  let char_eq want got =
    if flags.flag_i then
      Uni.fold_codepoint_wide want = Uni.fold_codepoint_wide got
    else want = got
  in
  let class_matches negated items cp =
    let hit =
      List.exists
        (fun item ->
          class_item_matches item cp
          || flags.flag_i
             && List.exists
                  (fun folded -> class_item_matches item folded)
                  (Uni.fold_codepoint_wide cp))
        items
    in
    if negated then not hit else hit
  in
  let captures =
    Array.make (compiled.group_count + 1) None
  in
  let rec matches ast pos k =
    match ast with
    | Re_empty -> k pos
    | Re_char want ->
        pos < n && char_eq want cps.(pos) && k (pos + 1)
    | Re_any ->
        pos < n
        && (flags.flag_s || cps.(pos) <> 0x0A)
        && k (pos + 1)
    | Re_class (negated, items) ->
        pos < n && class_matches negated items cps.(pos)
        && k (pos + 1)
    | Re_concat [] -> k pos
    | Re_concat (head :: rest) ->
        matches head pos (fun pos' ->
            matches (Re_concat rest) pos' k)
    | Re_alt options ->
        List.exists (fun option -> matches option pos k) options
    | Re_group (index, _, inner) -> (
        match index with
        | None -> matches inner pos k
        | Some i ->
            let saved = captures.(i) in
            let ok =
              matches inner pos (fun pos' ->
                  captures.(i) <- Some (pos, pos');
                  if k pos' then true
                  else begin
                    captures.(i) <- saved;
                    false
                  end)
            in
            if not ok then captures.(i) <- saved;
            ok)
    | Re_anchor_start ->
        (pos = 0 || flags.flag_m && pos > 0 && cps.(pos - 1) = 0x0A)
        && k pos
    | Re_anchor_end ->
        (pos = n
        || pos = n - 1 && cps.(pos) = 0x0A
        || flags.flag_m && pos < n && cps.(pos) = 0x0A)
        && k pos
    | Re_word_boundary want ->
        let before = pos > 0 && is_word_cp cps.(pos - 1) in
        let after = pos < n && is_word_cp cps.(pos) in
        (before <> after) = want && k pos
    | Re_repeat (inner, lo, hi, greedy) ->
        let rec repeat count pos =
          let can_more =
            match hi with None -> true | Some max -> count < max
          in
          let try_more () =
            can_more
            && matches inner pos (fun pos' ->
                   (* empty iteration cannot progress *)
                   if pos' = pos then count + 1 >= lo && k pos'
                   else repeat (count + 1) pos')
          in
          let try_done () = count >= lo && k pos in
          if greedy then try_more () || try_done ()
          else try_done () || try_more ()
        in
        repeat 0 pos
  in
  let rec search_from start =
    if start > n then None
    else begin
      Array.fill captures 0 (Array.length captures) None;
      let result = ref None in
      let ok =
        matches compiled.ast start (fun pos' ->
            result := Some pos';
            true)
      in
      if ok then
        match !result with
        | Some stop ->
            captures.(0) <- Some (start, stop);
            Some
              {
                match_start = start;
                match_end = stop;
                captures = Array.copy captures;
              }
        | None -> search_from (start + 1)
      else search_from (start + 1)
    end
  in
  search_from 0

let regex_is_match compiled input =
  Option.is_some (regex_search compiled input)

let regex_capture_text compiled input m name =
  let cps = Array.of_list (Uni.decode_utf8 input) in
  let index =
    List.find_map
      (fun (i, n) -> if n = name then Some i else None)
      compiled.group_names
  in
  match index with
  | None -> None
  | Some i -> (
      match m.captures.(i) with
      | None -> None
      | Some (start, stop) ->
          Some
            (Uni.encode_utf8
               (Array.to_list (Array.sub cps start (stop - start)))))

(* git-utils apply.rs patterns, verbatim (regex_ci
   prepends (?i)).  Order = upstream declaration order;
   precedence logic lives in Codex_git_apply_baseline_
   body, this table supplies the executable matcher. *)
let git_apply_patterns =
  [
    ("APPLIED_CLEAN", "^Applied patch(?: to)?\\s+(?P<path>.+?)\\s+cleanly\\.?$");
    ("APPLIED_CONFLICTS", "^Applied patch(?: to)?\\s+(?P<path>.+?)\\s+with conflicts\\.?$");
    ("APPLYING_WITH_REJECTS", "^Applying patch\\s+(?P<path>.+?)\\s+with\\s+\\d+\\s+rejects?\\.{0,3}$");
    ("CHECKING_PATCH", "^Checking patch\\s+(?P<path>.+?)\\.\\.\\.$");
    ("UNMERGED_LINE", "^U\\s+(?P<path>.+)$");
    ("PATCH_FAILED", "^error:\\s+patch failed:\\s+(?P<path>.+?)(?::\\d+)?(?:\\s|$)");
    ("DOES_NOT_APPLY", "^error:\\s+(?P<path>.+?):\\s+patch does not apply$");
    ("THREE_WAY_START", "^(?:Performing three-way merge|Falling back to three-way merge)\\.\\.\\.$");
    ("THREE_WAY_FAILED", "^Failed to perform three-way merge\\.\\.\\.$");
    ("FALLBACK_DIRECT", "^Falling back to direct application\\.\\.\\.$");
    ("LACKS_BLOB", "^(?:error: )?repository lacks the necessary blob to (?:perform|fall back on) 3-?way merge\\.?$");
    ("INDEX_MISMATCH", "^error:\\s+(?P<path>.+?):\\s+does not match index\\b");
    ("NOT_IN_INDEX", "^error:\\s+(?P<path>.+?):\\s+does not exist in index\\b");
    ("ALREADY_EXISTS_WT", "^error:\\s+(?P<path>.+?)\\s+already exists in (?:the )?working directory\\b");
    ("FILE_EXISTS", "^error:\\s+patch failed:\\s+(?P<path>.+?)\\s+File exists");
    ("RENAMED_DELETED", "^error:\\s+path\\s+(?P<path>.+?)\\s+has been renamed\\/deleted");
    ("CANNOT_APPLY_BINARY", "^error:\\s+cannot apply binary patch to\\s+['\\\"]?(?P<path>.+?)['\\\"]?\\s+without full index line$");
    ("BINARY_DOES_NOT_APPLY", "^error:\\s+binary patch does not apply to\\s+['\\\"]?(?P<path>.+?)['\\\"]?$");
    ("BINARY_INCORRECT_RESULT", "^error:\\s+binary patch to\\s+['\\\"]?(?P<path>.+?)['\\\"]?\\s+creates incorrect result\\b");
    ("CANNOT_READ_CURRENT", "^error:\\s+cannot read the current contents of\\s+['\\\"]?(?P<path>.+?)['\\\"]?$");
    ("SKIPPED_PATCH", "^Skipped patch\\s+['\\\"]?(?P<path>.+?)['\\\"]\\.$");
    ("CANNOT_MERGE_BINARY_WARN", "^warning:\\s*Cannot merge binary files:\\s+(?P<path>.+?)\\s+\\(ours\\s+vs\\.\\s+theirs\\)");
  ]

let git_apply_pattern_path name line =
  match List.assoc_opt name git_apply_patterns with
  | None -> None
  | Some pattern -> (
      match regex_compile ("(?i)" ^ pattern) with
      | Error _ -> None
      | Ok compiled -> (
          match regex_search compiled line with
          | None -> None
          | Some m -> regex_capture_text compiled line m "path"))

(* ============================================================ *)
(* 4. gix quote::ansi_c undo/do                                 *)
(* ============================================================ *)

type ansi_c_error =
  | Ansi_c_unclosed_quote
  | Ansi_c_unknown_escape of char
  | Ansi_c_octal_out_of_range
  | Ansi_c_not_quoted

(* undo: input must start with a double quote; returns
   decoded bytes and consumed input length (including
   closing quote).  Escapes: a b f n r t v backslash
   quote and 3-digit octal (value <= 0o377). *)
let ansi_c_undo input =
  let len = String.length input in
  if len = 0 || input.[0] <> '"' then Error Ansi_c_not_quoted
  else
    let buf = Buffer.create len in
    let rec go i =
      if i >= len then Error Ansi_c_unclosed_quote
      else if input.[i] = '"' then Ok (Buffer.contents buf, i + 1)
      else if input.[i] = '\\' then
        if i + 1 >= len then Error Ansi_c_unclosed_quote
        else
          match input.[i + 1] with
          | 'a' ->
              Buffer.add_char buf '\x07';
              go (i + 2)
          | 'b' ->
              Buffer.add_char buf '\x08';
              go (i + 2)
          | 'f' ->
              Buffer.add_char buf '\x0C';
              go (i + 2)
          | 'n' ->
              Buffer.add_char buf '\n';
              go (i + 2)
          | 'r' ->
              Buffer.add_char buf '\r';
              go (i + 2)
          | 't' ->
              Buffer.add_char buf '\t';
              go (i + 2)
          | 'v' ->
              Buffer.add_char buf '\x0B';
              go (i + 2)
          | '\\' ->
              Buffer.add_char buf '\\';
              go (i + 2)
          | '"' ->
              Buffer.add_char buf '"';
              go (i + 2)
          | '0' .. '7' ->
              if
                i + 3 < len
                && input.[i + 2] >= '0' && input.[i + 2] <= '7'
                && input.[i + 3] >= '0' && input.[i + 3] <= '7'
              then
                let value =
                  ((Char.code input.[i + 1] - Char.code '0') * 64)
                  + ((Char.code input.[i + 2] - Char.code '0') * 8)
                  + (Char.code input.[i + 3] - Char.code '0')
                in
                if value > 0o377 then Error Ansi_c_octal_out_of_range
                else begin
                  Buffer.add_char buf (Char.chr value);
                  go (i + 4)
                end
              else Error (Ansi_c_unknown_escape input.[i + 1])
          | other -> Error (Ansi_c_unknown_escape other)
      else begin
        Buffer.add_char buf input.[i];
        go (i + 1)
      end
    in
    go 1

(* do (quote): git C-style quoting applied when the path
   contains control chars, quote, backslash, or (with
   quote_non_ascii) bytes >= 0x80.  Returns None when
   no quoting needed (gix returns Cow::Borrowed). *)
let ansi_c_quote ~quote_non_ascii input =
  let needs =
    String.exists
      (fun c ->
        let code = Char.code c in
        code < 0x20 || code = 0x7F || c = '"' || c = '\\'
        || quote_non_ascii && code >= 0x80)
      input
  in
  if not needs then None
  else
    let buf = Buffer.create (String.length input + 2) in
    Buffer.add_char buf '"';
    String.iter
      (fun c ->
        match c with
        | '\x07' -> Buffer.add_string buf "\\a"
        | '\x08' -> Buffer.add_string buf "\\b"
        | '\x0C' -> Buffer.add_string buf "\\f"
        | '\n' -> Buffer.add_string buf "\\n"
        | '\r' -> Buffer.add_string buf "\\r"
        | '\t' -> Buffer.add_string buf "\\t"
        | '\x0B' -> Buffer.add_string buf "\\v"
        | '\\' -> Buffer.add_string buf "\\\\"
        | '"' -> Buffer.add_string buf "\\\""
        | c ->
            let code = Char.code c in
            if code < 0x20 || code = 0x7F || quote_non_ascii && code >= 0x80
            then
              Buffer.add_string buf (Printf.sprintf "\\%03o" code)
            else Buffer.add_char buf c)
      input;
    Buffer.add_char buf '"';
    Some (Buffer.contents buf)

(* operations.rs decode_git_path wiring: undo must
   consume the whole line and decode as strict UTF-8;
   unquoted lines pass through only when they are not
   quote-led (gix undo errors otherwise upstream ->
   None). *)
let decode_git_path_wired line =
  if String.length line > 0 && line.[0] = '"' then
    match ansi_c_undo line with
    | Ok (bytes, consumed) ->
        if consumed <> String.length line then None
        else if Fs.is_valid_utf8 bytes then Some bytes
        else None
    | Error _ -> None
  else Some line
