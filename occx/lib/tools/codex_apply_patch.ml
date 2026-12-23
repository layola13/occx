(* apply_patch freeform tool: spec, parser, application.
   Upstream: codex-rs/core/src/tools/handlers/apply_patch_spec.rs,
   codex-rs/core/assets/tools/apply_patch.lark,
   codex-rs/apply-patch/src/{parser,streaming_parser,seek_sequence,
   text_file,file_update,lib}.rs.
   ococ reuse note: lib/tool_patch.ml implements the same patch
   language for opencode (same *** Begin Patch envelope, same
   "Success. Updated the following files:" summary); this module
   transcribes the codex variant (environment_id line, streaming
   parser error wording, line-ending preservation) rather than
   depending on the ococ main library in the first pass. *)

module Spec = Codex_tool_spec

(* ---- spec (apply_patch_spec.rs) ---- *)

(* core/assets/tools/apply_patch.lark, verbatim *)
let apply_patch_lark_grammar =
  "start: begin_patch hunk+ end_patch\n\
   begin_patch: \"*** Begin Patch\" LF\n\
   end_patch: \"*** End Patch\" LF?\n\n\
   hunk: add_hunk | delete_hunk | update_hunk\n\
   add_hunk: \"*** Add File: \" filename LF add_line+\n\
   delete_hunk: \"*** Delete File: \" filename LF\n\
   update_hunk: \"*** Update File: \" filename LF change_move? change?\n\n\
   filename: /(.+)/\n\
   add_line: \"+\" /(.*)/ LF -> line\n\n\
   change_move: \"*** Move to: \" filename LF\n\
   change: (change_context | change_line)+ eof_line?\n\
   change_context: (\"@@\" | \"@@ \" /(.+)/) LF\n\
   change_line: (\"+\" | \"-\" | \" \") /(.*)/ LF\n\
   eof_line: \"*** End of File\" LF\n\n\
   %import common.LF\n"

let replace_first ~pattern ~by s =
  let plen = String.length pattern in
  let slen = String.length s in
  let rec find i =
    if i + plen > slen then None
    else if String.sub s i plen = pattern then Some i
    else find (i + 1)
  in
  match find 0 with
  | None -> s
  | Some i ->
      String.sub s 0 i ^ by ^ String.sub s (i + plen) (slen - i - plen)

let create_apply_patch_freeform_tool include_environment_id =
  let definition =
    if include_environment_id then
      replace_first ~pattern:"start: begin_patch hunk+ end_patch"
        ~by:
          "start: begin_patch environment_id? hunk+ end_patch\n\
           environment_id: \"*** Environment ID: \" filename LF"
        apply_patch_lark_grammar
    else apply_patch_lark_grammar
  in
  Spec.Freeform
    {
      Spec.name = "apply_patch";
      description =
        "The `apply_patch` tool can be used to edit files. This is a \
         FREEFORM tool, so do not wrap the patch in JSON.";
      defer_loading = None;
      format =
        { Spec.format_type = "grammar"; syntax = "lark"; definition };
    }

(* ---- parser (apply-patch/src/parser.rs + streaming_parser.rs) ---- *)

let begin_patch_marker = "*** Begin Patch"
let end_patch_marker = "*** End Patch"
let add_file_marker = "*** Add File: "
let delete_file_marker = "*** Delete File: "
let update_file_marker = "*** Update File: "
let move_to_marker = "*** Move to: "
let eof_marker = "*** End of File"
let change_context_marker = "@@ "
let empty_change_context_marker = "@@"
let environment_id_marker = "*** Environment ID:"

type parse_error =
  | Invalid_patch of string
  | Invalid_hunk of { message : string; line_number : int }

let parse_error_to_string = function
  | Invalid_patch msg -> "invalid patch: " ^ msg
  | Invalid_hunk { message; line_number } ->
      Printf.sprintf "invalid hunk at line %d, %s" line_number message

type update_file_chunk = {
  change_context : string option;
  old_lines : string list;
  new_lines : string list;
  context_line_indices : (int * int) list;
  is_end_of_file : bool;
}

let empty_chunk =
  {
    change_context = None;
    old_lines = [];
    new_lines = [];
    context_line_indices = [];
    is_end_of_file = false;
  }

type hunk =
  | Add_file of { path : string; contents : string }
  | Delete_file of { path : string }
  | Update_file of {
      path : string;
      move_path : string option;
      chunks : update_file_chunk list;
    }

let hunk_path = function
  | Add_file { path; _ } -> path
  | Delete_file { path } -> path
  | Update_file { path; move_path; _ } ->
      (match move_path with Some dest -> dest | None -> path)

type apply_patch_args = {
  patch : string;
  hunks : hunk list;
  environment_id : string option;
}

(* Streaming parser state, mirroring StreamingPatchParser. Hunks
   are accumulated mutably via refs inside the state record. *)
type chunk_builder = {
  mutable b_change_context : string option;
  mutable b_old_lines : string list; (* reversed *)
  mutable b_new_lines : string list; (* reversed *)
  mutable b_context_indices : (int * int) list; (* reversed *)
  mutable b_is_end_of_file : bool;
}

let new_chunk_builder () =
  {
    b_change_context = None;
    b_old_lines = [];
    b_new_lines = [];
    b_context_indices = [];
    b_is_end_of_file = false;
  }

let freeze_chunk b =
  {
    change_context = b.b_change_context;
    old_lines = List.rev b.b_old_lines;
    new_lines = List.rev b.b_new_lines;
    context_line_indices = List.rev b.b_context_indices;
    is_end_of_file = b.b_is_end_of_file;
  }

type hunk_builder =
  | B_add of { path : string; contents : Buffer.t }
  | B_delete of { path : string }
  | B_update of {
      path : string;
      mutable move_path : string option;
      mutable chunks : chunk_builder list; (* reversed *)
    }

let freeze_hunk = function
  | B_add { path; contents } ->
      Add_file { path; contents = Buffer.contents contents }
  | B_delete { path } -> Delete_file { path }
  | B_update { path; move_path; chunks } ->
      Update_file
        {
          path;
          move_path;
          chunks = List.rev_map freeze_chunk chunks;
        }

type parser_mode =
  | Not_started
  | Started_patch
  | In_add_file
  | In_delete_file
  | In_update_file of { hunk_line_number : int }
  | Ended_patch

type streaming_parser = {
  mutable line_buffer : string;
  mutable mode : parser_mode;
  mutable hunks : hunk_builder list; (* reversed *)
  mutable environment_id : string option;
  mutable line_number : int;
}

let create_streaming_parser () =
  {
    line_buffer = "";
    mode = Not_started;
    hunks = [];
    environment_id = None;
    line_number = 0;
  }

let trim s =
  let len = String.length s in
  let is_ws = function ' ' | '\t' | '\n' | '\r' | '\012' -> true | _ -> false in
  let i = ref 0 in
  while !i < len && is_ws s.[!i] do
    incr i
  done;
  let j = ref (len - 1) in
  while !j >= !i && is_ws s.[!j] do
    decr j
  done;
  if !j < !i then "" else String.sub s !i (!j - !i + 1)

let trim_end s =
  let len = String.length s in
  let is_ws = function ' ' | '\t' | '\n' | '\r' | '\012' -> true | _ -> false in
  let j = ref (len - 1) in
  while !j >= 0 && is_ws s.[!j] do
    decr j
  done;
  String.sub s 0 (!j + 1)

let starts_with ~prefix s =
  let plen = String.length prefix in
  String.length s >= plen && String.sub s 0 plen = prefix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    Some (String.sub s (String.length prefix) (String.length s - String.length prefix))
  else None

exception Parse_failure of parse_error

let fail e = raise (Parse_failure e)

let ensure_update_hunk_is_not_empty p line =
  match p.hunks with
  | B_update { path; chunks; _ } :: _ ->
      if chunks = [] then
        (match p.mode with
         | In_update_file { hunk_line_number } ->
             fail
               (Invalid_hunk
                  {
                    message =
                      Printf.sprintf "Update file hunk for path '%s' is empty"
                        path;
                    line_number = hunk_line_number;
                  })
         | _ -> ());
      (match chunks with
       | last :: _
         when last.b_old_lines = [] && last.b_new_lines = [] ->
           if line = end_patch_marker then
             fail
               (Invalid_hunk
                  {
                    message = "Update hunk does not contain any lines";
                    line_number = p.line_number;
                  })
           else
             fail
               (Invalid_hunk
                  {
                    message =
                      Printf.sprintf
                        "Unexpected line found in update hunk: '%s'. Every \
                         line should start with ' ' (context line), '+' \
                         (added line), or '-' (removed line)"
                        line;
                    line_number = p.line_number;
                  })
       | _ -> ())
  | _ -> ()

let handle_hunk_headers_and_end_patch p trimmed =
  let environment_handled =
    match p.mode with
    | Started_patch -> (
        match strip_prefix ~prefix:environment_id_marker trimmed with
        | Some rest ->
            if p.environment_id <> None then
              fail
                (Invalid_patch
                   "apply_patch environment_id cannot be specified more than \
                    once");
            let environment_id = trim rest in
            if environment_id = "" then
              fail
                (Invalid_patch "apply_patch environment_id cannot be empty");
            p.environment_id <- Some environment_id;
            true
        | None -> false)
    | _ -> false
  in
  if environment_handled then true
  else if trimmed = end_patch_marker then begin
    ensure_update_hunk_is_not_empty p trimmed;
    p.mode <- Ended_patch;
    true
  end
  else
    match strip_prefix ~prefix:add_file_marker trimmed with
    | Some path ->
        ensure_update_hunk_is_not_empty p trimmed;
        p.hunks <- B_add { path; contents = Buffer.create 256 } :: p.hunks;
        p.mode <- In_add_file;
        true
    | None -> (
        match strip_prefix ~prefix:delete_file_marker trimmed with
        | Some path ->
            ensure_update_hunk_is_not_empty p trimmed;
            p.hunks <- B_delete { path } :: p.hunks;
            p.mode <- In_delete_file;
            true
        | None -> (
            match strip_prefix ~prefix:update_file_marker trimmed with
            | Some path ->
                ensure_update_hunk_is_not_empty p trimmed;
                p.hunks <-
                  B_update { path; move_path = None; chunks = [] } :: p.hunks;
                p.mode <- In_update_file { hunk_line_number = p.line_number };
                true
            | None -> false))

let invalid_hunk_header p trimmed =
  fail
    (Invalid_hunk
       {
         message =
           Printf.sprintf
             "'%s' is not a valid hunk header. Valid hunk headers: '*** Add \
              File: {path}', '*** Delete File: {path}', '*** Update File: \
              {path}'"
             trimmed;
         line_number = p.line_number;
       })

let unexpected_update_line p line =
  fail
    (Invalid_hunk
       {
         message =
           Printf.sprintf
             "Unexpected line found in update hunk: '%s'. Every line should \
              start with ' ' (context line), '+' (added line), or '-' \
              (removed line)"
             line;
         line_number = p.line_number;
       })

let process_line p line =
  let trimmed = trim line in
  match p.mode with
  | Not_started ->
      if trimmed = begin_patch_marker then p.mode <- Started_patch
      else
        fail
          (Invalid_patch
             "The first line of the patch must be '*** Begin Patch'")
  | Started_patch ->
      if not (handle_hunk_headers_and_end_patch p trimmed) then
        invalid_hunk_header p trimmed
  | In_add_file ->
      if handle_hunk_headers_and_end_patch p trimmed then ()
      else
        (match strip_prefix ~prefix:"+" line with
         | Some line_to_add -> (
             match p.hunks with
             | B_add { contents; _ } :: _ ->
                 Buffer.add_string contents line_to_add;
                 Buffer.add_char contents '\n'
             | _ -> invalid_hunk_header p trimmed)
         | None -> invalid_hunk_header p trimmed)
  | In_delete_file ->
      if not (handle_hunk_headers_and_end_patch p trimmed) then
        invalid_hunk_header p trimmed
  | In_update_file _ ->
      let update_line = trim_end line in
      if handle_hunk_headers_and_end_patch p update_line then ()
      else begin
        match p.hunks with
        | B_update b :: _ ->
            let last_chunk () =
              match b.chunks with c :: _ -> Some c | [] -> None
            in
            let ensure_chunk () =
              match b.chunks with
              | c :: _ -> c
              | [] ->
                  let c = new_chunk_builder () in
                  b.chunks <- [ c ];
                  c
            in
            let chunk_is_empty c =
              c.b_old_lines = [] && c.b_new_lines = []
            in
            (match last_chunk () with
             | Some c when c.b_is_end_of_file ->
                 if update_line = "" then ()
                 else if
                   update_line <> empty_change_context_marker
                   && not (starts_with ~prefix:change_context_marker update_line)
                 then
                   fail
                     (Invalid_hunk
                        {
                          message =
                            Printf.sprintf
                              "Expected update hunk to start with a @@ \
                               context marker, got: '%s'"
                              line;
                          line_number = p.line_number;
                        })
             | _ -> ());
            let move_consumed =
              if b.chunks = [] && b.move_path = None then
                match strip_prefix ~prefix:move_to_marker update_line with
                | Some move_to_path ->
                    b.move_path <- Some move_to_path;
                    true
                | None -> false
              else false
            in
            if move_consumed then ()
            else if
              (update_line = empty_change_context_marker
              || starts_with ~prefix:change_context_marker update_line)
              && (match last_chunk () with
                  | Some c -> chunk_is_empty c
                  | None -> false)
            then unexpected_update_line p line
            else if update_line = empty_change_context_marker then
              b.chunks <- new_chunk_builder () :: b.chunks
            else
              (match strip_prefix ~prefix:change_context_marker update_line with
               | Some change_context ->
                   let c = new_chunk_builder () in
                   c.b_change_context <- Some change_context;
                   b.chunks <- c :: b.chunks
               | None ->
                   if update_line = eof_marker then begin
                     (match last_chunk () with
                      | Some c when chunk_is_empty c ->
                          fail
                            (Invalid_hunk
                               {
                                 message =
                                   "Update hunk does not contain any lines";
                                 line_number = p.line_number;
                               })
                      | Some c -> c.b_is_end_of_file <- true
                      | None -> ())
                   end
                   else if line = "" then begin
                     let c = ensure_chunk () in
                     c.b_context_indices <-
                       ( List.length c.b_old_lines,
                         List.length c.b_new_lines )
                       :: c.b_context_indices;
                     c.b_old_lines <- "" :: c.b_old_lines;
                     c.b_new_lines <- "" :: c.b_new_lines
                   end
                   else
                     (match strip_prefix ~prefix:" " line with
                      | Some text ->
                          let c = ensure_chunk () in
                          c.b_context_indices <-
                            ( List.length c.b_old_lines,
                              List.length c.b_new_lines )
                            :: c.b_context_indices;
                          c.b_old_lines <- text :: c.b_old_lines;
                          c.b_new_lines <- text :: c.b_new_lines
                      | None -> (
                          match strip_prefix ~prefix:"+" line with
                          | Some text ->
                              let c = ensure_chunk () in
                              c.b_new_lines <- text :: c.b_new_lines
                          | None -> (
                              match strip_prefix ~prefix:"-" line with
                              | Some text ->
                                  let c = ensure_chunk () in
                                  c.b_old_lines <- text :: c.b_old_lines
                              | None ->
                                  (match last_chunk () with
                                   | Some c when not (chunk_is_empty c) ->
                                       fail
                                         (Invalid_hunk
                                            {
                                              message =
                                                Printf.sprintf
                                                  "Expected update hunk to \
                                                   start with a @@ context \
                                                   marker, got: '%s'"
                                                  line;
                                              line_number = p.line_number;
                                            })
                                   | _ -> unexpected_update_line p line)))))
        | _ -> unexpected_update_line p line
      end
  | Ended_patch ->
      if trimmed <> "" then
        fail
          (Invalid_patch
             "The last line of the patch must be '*** End Patch'")

let parser_hunks p = List.rev_map freeze_hunk p.hunks

let push_delta p delta =
  try
    String.iter
      (fun ch ->
        if ch = '\n' then begin
          let line = p.line_buffer in
          p.line_buffer <- "";
          let line =
            if String.length line > 0 && line.[String.length line - 1] = '\r'
            then String.sub line 0 (String.length line - 1)
            else line
          in
          p.line_number <- p.line_number + 1;
          process_line p line
        end
        else p.line_buffer <- p.line_buffer ^ String.make 1 ch)
      delta;
    Ok (parser_hunks p)
  with Parse_failure e -> Error e

let finish p =
  try
    if p.line_buffer <> "" then begin
      let line = p.line_buffer in
      p.line_buffer <- "";
      p.line_number <- p.line_number + 1;
      if trim line = end_patch_marker then begin
        ensure_update_hunk_is_not_empty p (trim line);
        p.mode <- Ended_patch
      end
      else process_line p line
    end;
    if p.mode <> Ended_patch then
      fail
        (Invalid_patch "The last line of the patch must be '*** End Patch'");
    Ok (parser_hunks p)
  with Parse_failure e -> Error e

(* parse_patch: lenient heredoc handling (parser.rs) *)
let split_lines s =
  (* Rust str::lines: splits on \n, strips trailing \r *)
  let parts = String.split_on_char '\n' s in
  let parts =
    match List.rev parts with
    | "" :: rest -> List.rev rest
    | _ -> parts
  in
  List.map
    (fun line ->
      if String.length line > 0 && line.[String.length line - 1] = '\r' then
        String.sub line 0 (String.length line - 1)
      else line)
    parts

let check_start_and_end_lines first_line last_line =
  let first_line = Option.map trim first_line in
  let last_line = Option.map trim last_line in
  match (first_line, last_line) with
  | Some first, Some last
    when first = begin_patch_marker && last = end_patch_marker ->
      Ok ()
  | Some first, _ when first <> begin_patch_marker ->
      Error
        (Invalid_patch "The first line of the patch must be '*** Begin Patch'")
  | _ ->
      Error
        (Invalid_patch "The last line of the patch must be '*** End Patch'")

let check_patch_boundaries_strict lines =
  let first = match lines with [] -> None | x :: _ -> Some x in
  let last =
    match List.rev lines with [] -> None | x :: _ -> Some x
  in
  match check_start_and_end_lines first last with
  | Ok () -> Ok lines
  | Error e -> Error e

let check_patch_boundaries_lenient lines =
  match check_patch_boundaries_strict lines with
  | Ok lines -> Ok lines
  | Error original_error -> (
      match lines with
      | first :: _ :: _ ->
          let last = List.nth lines (List.length lines - 1) in
          let ends_with_eof =
            String.length last >= 3
            && String.sub last (String.length last - 3) 3 = "EOF"
          in
          if
            (first = "<<EOF" || first = "<<'EOF'" || first = "<<\"EOF\"")
            && ends_with_eof && List.length lines >= 4
          then
            let inner =
              List.filteri
                (fun i _ -> i > 0 && i < List.length lines - 1)
                lines
            in
            check_patch_boundaries_strict inner
          else Error original_error
      | _ -> Error original_error)

let parse_patch patch =
  let lines = split_lines (trim patch) in
  match check_patch_boundaries_lenient lines with
  | Error e -> Error e
  | Ok patch_lines ->
      let patch = String.concat "\n" patch_lines in
      let parser = create_streaming_parser () in
      (match push_delta parser patch with
       | Error e -> Error e
       | Ok _ -> (
           match finish parser with
           | Error e -> Error e
           | Ok hunks ->
               Ok { patch; hunks; environment_id = parser.environment_id }))

(* ---- seek_sequence (apply-patch/src/seek_sequence.rs) ---- *)

let trim_both = trim

(* Unicode punctuation normalisation for the most permissive pass. *)
let normalise s =
  let s = trim s in
  let buf = Buffer.create (String.length s) in
  let i = ref 0 in
  let len = String.length s in
  while !i < len do
    let c = Char.code s.[!i] in
    let char_len, cp =
      if c < 0x80 then (1, c)
      else if c < 0xE0 && !i + 1 < len then
        (2, ((c land 0x1F) lsl 6) lor (Char.code s.[!i + 1] land 0x3F))
      else if c < 0xF0 && !i + 2 < len then
        ( 3,
          ((c land 0x0F) lsl 12)
          lor ((Char.code s.[!i + 1] land 0x3F) lsl 6)
          lor (Char.code s.[!i + 2] land 0x3F) )
      else if !i + 3 < len then
        ( 4,
          ((c land 0x07) lsl 18)
          lor ((Char.code s.[!i + 1] land 0x3F) lsl 12)
          lor ((Char.code s.[!i + 2] land 0x3F) lsl 6)
          lor (Char.code s.[!i + 3] land 0x3F) )
      else (1, c)
    in
    (match cp with
     | 0x2010 | 0x2011 | 0x2012 | 0x2013 | 0x2014 | 0x2015 | 0x2212 ->
         Buffer.add_char buf '-'
     | 0x2018 | 0x2019 | 0x201A | 0x201B -> Buffer.add_char buf '\''
     | 0x201C | 0x201D | 0x201E | 0x201F -> Buffer.add_char buf '"'
     | 0x00A0 | 0x2002 | 0x2003 | 0x2004 | 0x2005 | 0x2006 | 0x2007
     | 0x2008 | 0x2009 | 0x200A | 0x202F | 0x205F | 0x3000 ->
         Buffer.add_char buf ' '
     | _ -> Buffer.add_substring buf s !i char_len);
    i := !i + char_len
  done;
  Buffer.contents buf

let seek_sequence lines pattern start eof =
  let lines = Array.of_list lines in
  let pattern = Array.of_list pattern in
  if Array.length pattern = 0 then Some start
  else if Array.length pattern > Array.length lines then None
  else begin
    let search_start =
      if eof && Array.length lines >= Array.length pattern then
        max (Array.length lines - Array.length pattern) start
      else start
    in
    let last_start = Array.length lines - Array.length pattern in
    let search matches =
      let rec go i =
        if i > last_start then None
        else if matches i then Some i
        else go (i + 1)
      in
      go search_start
    in
    let all_match eq i =
      let rec go j =
        j >= Array.length pattern
        || (eq lines.(i + j) pattern.(j) && go (j + 1))
      in
      go 0
    in
    match search (all_match ( = )) with
    | Some _ as r -> r
    | None -> (
        match search (all_match (fun a b -> trim_end a = trim_end b)) with
        | Some _ as r -> r
        | None -> (
            match search (all_match (fun a b -> trim_both a = trim_both b)) with
            | Some _ as r -> r
            | None ->
                search
                  (all_match (fun a b -> normalise a = normalise b))))
  end

(* ---- text_file (apply-patch/src/text_file.rs) ---- *)

type line_ending = Lf | Cr_lf | Cr

let line_ending_to_string = function
  | Lf -> "\n"
  | Cr_lf -> "\r\n"
  | Cr -> "\r"

type source_line = { text : string; ending : line_ending option }

type source_file = {
  lines : source_line list;
  preferred_ending : line_ending;
}

let parse_source_file contents =
  let len = String.length contents in
  let lines = ref [] in
  let preferred = ref None in
  let line_start = ref 0 in
  let cursor = ref 0 in
  while !cursor < len do
    let ending =
      match contents.[!cursor] with
      | '\r' when !cursor + 1 < len && contents.[!cursor + 1] = '\n' ->
          Some (Cr_lf, 2)
      | '\r' -> Some (Cr, 1)
      | '\n' -> Some (Lf, 1)
      | _ -> None
    in
    match ending with
    | None -> incr cursor
    | Some (ending, ending_len) ->
        if !preferred = None then preferred := Some ending;
        lines :=
          {
            text = String.sub contents !line_start (!cursor - !line_start);
            ending = Some ending;
          }
          :: !lines;
        cursor := !cursor + ending_len;
        line_start := !cursor
  done;
  if !line_start < len then
    lines :=
      {
        text = String.sub contents !line_start (len - !line_start);
        ending = None;
      }
      :: !lines;
  {
    lines = List.rev !lines;
    preferred_ending = (match !preferred with Some e -> e | None -> Lf);
  }

let source_line_texts sf = List.map (fun l -> l.text) sf.lines

(* replacements: (start_index, old_len, new_lines), source-ordered *)
let apply_replacements sf replacements =
  let lines = Array.of_list sf.lines in
  let new_lines = ref [] in
  let source_index = ref 0 in
  List.iter
    (fun (start_idx, old_len, new_segment) ->
      for i = !source_index to start_idx - 1 do
        new_lines := lines.(i) :: !new_lines
      done;
      List.iter
        (fun text ->
          new_lines :=
            { text; ending = Some sf.preferred_ending } :: !new_lines)
        new_segment;
      source_index := start_idx + old_len)
    replacements;
  for i = !source_index to Array.length lines - 1 do
    new_lines := lines.(i) :: !new_lines
  done;
  let lines =
    List.rev_map
      (fun l ->
        match l.ending with
        | Some _ -> l
        | None -> { l with ending = Some sf.preferred_ending })
      !new_lines
  in
  { sf with lines }

let source_file_contents sf =
  let buf = Buffer.create 1024 in
  List.iter
    (fun l ->
      Buffer.add_string buf l.text;
      match l.ending with
      | Some e -> Buffer.add_string buf (line_ending_to_string e)
      | None -> ())
    sf.lines;
  Buffer.contents buf

(* ---- file_update: compute_replacements ---- *)

type apply_error =
  | Parse_error of parse_error
  | Io_error of { context : string; message : string }
  | Compute_replacements of string
  | Implicit_invocation

let apply_error_to_string = function
  | Parse_error e -> parse_error_to_string e
  | Io_error { context; message } -> context ^ ": " ^ message
  | Compute_replacements msg -> msg
  | Implicit_invocation ->
      "patch detected without explicit call to apply_patch. Rerun as \
       [\"apply_patch\", \"<patch>\"]"

let compute_replacements original_lines path chunks =
  let original = Array.of_list original_lines in
  let replacements = ref [] in
  let line_index = ref 0 in
  let rec process = function
    | [] -> Ok (List.sort (fun (a, _, _) (b, _, _) -> compare a b) !replacements)
    | chunk :: rest ->
        let context_result =
          match chunk.change_context with
          | None -> Ok ()
          | Some ctx_line -> (
              match
                seek_sequence original_lines [ ctx_line ] !line_index false
              with
              | Some idx ->
                  line_index := idx + 1;
                  Ok ()
              | None ->
                  Error
                    (Compute_replacements
                       (Printf.sprintf "Failed to find context '%s' in %s"
                          ctx_line path)))
        in
        (match context_result with
         | Error e -> Error e
         | Ok () ->
             if chunk.old_lines = [] then begin
               replacements :=
                 (Array.length original, 0, chunk.new_lines) :: !replacements;
               process rest
             end
             else begin
               let pattern = ref chunk.old_lines in
               let new_slice = ref chunk.new_lines in
               let found =
                 ref
                   (seek_sequence original_lines !pattern !line_index
                      chunk.is_end_of_file)
               in
               if !found = None then begin
                 match List.rev !pattern with
                 | "" :: rev_rest ->
                     pattern := List.rev rev_rest;
                     (match List.rev !new_slice with
                      | "" :: rev_new -> new_slice := List.rev rev_new
                      | _ -> ());
                     found :=
                       seek_sequence original_lines !pattern !line_index
                         chunk.is_end_of_file
                 | _ -> ()
               end;
               match !found with
               | None ->
                   Error
                     (Compute_replacements
                        (Printf.sprintf "Failed to find expected lines in %s:\n%s"
                           path
                           (String.concat "\n" chunk.old_lines)))
               | Some start_idx ->
                   let pattern_arr = Array.of_list !pattern in
                   let new_arr = Array.of_list !new_slice in
                   let slice arr from upto =
                     List.init (upto - from) (fun i -> arr.(from + i))
                   in
                   let old_start = ref 0 in
                   let new_start = ref 0 in
                   let stop = ref false in
                   List.iter
                     (fun (old_context, new_context) ->
                       if not !stop then begin
                         if
                           old_context >= Array.length pattern_arr
                           || new_context >= Array.length new_arr
                         then stop := true
                         else begin
                           if !old_start <> old_context
                              || !new_start <> new_context
                           then
                             replacements :=
                               ( start_idx + !old_start,
                                 old_context - !old_start,
                                 slice new_arr !new_start new_context )
                               :: !replacements;
                           old_start := old_context + 1;
                           new_start := new_context + 1
                         end
                       end)
                     chunk.context_line_indices;
                   if
                     !old_start <> Array.length pattern_arr
                     || !new_start <> Array.length new_arr
                   then
                     replacements :=
                       ( start_idx + !old_start,
                         Array.length pattern_arr - !old_start,
                         slice new_arr !new_start (Array.length new_arr) )
                       :: !replacements;
                   line_index := start_idx + Array.length pattern_arr;
                   process rest
             end)
  in
  process chunks

let derive_new_contents original_contents path chunks =
  let source_file = parse_source_file original_contents in
  let original_lines = source_line_texts source_file in
  match compute_replacements original_lines path chunks with
  | Error e -> Error e
  | Ok replacements ->
      Ok (source_file_contents (apply_replacements source_file replacements))

(* ---- application to the filesystem (apply-patch/src/lib.rs) ----
   STUB: upstream goes through ExecutorFileSystem with sandbox
   context and follow_symlinks policy; here plain local unix IO.
   Todo: wire to sandbox/exec-server line (OCCX-017/040). *)

type affected_paths = {
  added : string list;
  modified : string list;
  deleted : string list;
}

let resolve_path cwd path =
  if Filename.is_relative path then Filename.concat cwd path else path

let read_file path =
  let ic = open_in_bin path in
  let len = in_channel_length ic in
  let contents = really_input_string ic len in
  close_in ic;
  contents

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let rec mkdir_p dir =
  if dir <> "" && dir <> "." && not (Sys.file_exists dir) then begin
    mkdir_p (Filename.dirname dir);
    try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

(* write_file_with_missing_parent_retry *)
let write_file_with_missing_parent_retry path contents =
  try write_file path contents
  with Sys_error _ ->
    mkdir_p (Filename.dirname path);
    write_file path contents

let is_directory path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false

let apply_hunks hunks cwd =
  if hunks = [] then Error (Compute_replacements "No files were modified.")
  else begin
    let added = ref [] in
    let modified = ref [] in
    let deleted = ref [] in
    let rec go = function
      | [] ->
          Ok
            {
              added = List.rev !added;
              modified = List.rev !modified;
              deleted = List.rev !deleted;
            }
      | hunk :: rest -> (
          let affected_path = hunk_path hunk in
          match hunk with
          | Add_file { path; contents } -> (
              let full = resolve_path cwd path in
              try
                write_file_with_missing_parent_retry full contents;
                added := affected_path :: !added;
                go rest
              with Sys_error msg ->
                Error
                  (Io_error
                     {
                       context = Printf.sprintf "Failed to write file %s" full;
                       message = msg;
                     }))
          | Delete_file { path } -> (
              let full = resolve_path cwd path in
              try
                if is_directory full then
                  raise (Sys_error "path is a directory");
                Unix.unlink full;
                deleted := affected_path :: !deleted;
                go rest
              with
              | Sys_error msg | Unix.Unix_error (_, _, msg) ->
                  Error
                    (Io_error
                       {
                         context =
                           Printf.sprintf "Failed to delete file %s" full;
                         message = msg;
                       }))
          | Update_file { path; move_path; chunks } -> (
              let full = resolve_path cwd path in
              let original =
                try Ok (read_file full)
                with Sys_error msg ->
                  Error
                    (Io_error
                       {
                         context =
                           Printf.sprintf "Failed to read file to update %s"
                             full;
                         message = msg;
                       })
              in
              match original with
              | Error e -> Error e
              | Ok original_contents -> (
                  match derive_new_contents original_contents full chunks with
                  | Error e -> Error e
                  | Ok new_contents -> (
                      try
                        (match move_path with
                         | Some dest ->
                             let dest_full = resolve_path cwd dest in
                             write_file_with_missing_parent_retry dest_full
                               new_contents;
                             if is_directory full then
                               raise (Sys_error "path is a directory");
                             Unix.unlink full
                         | None -> write_file full new_contents);
                        modified := affected_path :: !modified;
                        go rest
                      with
                      | Sys_error msg | Unix.Unix_error (_, _, msg) ->
                          Error
                            (Io_error
                               {
                                 context =
                                   Printf.sprintf "Failed to write file %s"
                                     full;
                                 message = msg;
                               })))))
    in
    go hunks
  end

(* print_summary *)
let summary affected =
  let buf = Buffer.create 256 in
  Buffer.add_string buf "Success. Updated the following files:\n";
  List.iter
    (fun path -> Buffer.add_string buf (Printf.sprintf "A %s\n" path))
    affected.added;
  List.iter
    (fun path -> Buffer.add_string buf (Printf.sprintf "M %s\n" path))
    affected.modified;
  List.iter
    (fun path -> Buffer.add_string buf (Printf.sprintf "D %s\n" path))
    affected.deleted;
  Buffer.contents buf

(* apply_patch entry: returns (stdout_text, stderr_text, result)
   mirroring upstream writing summary to stdout and errors to
   stderr. *)
let apply_patch_text patch cwd =
  match parse_patch patch with
  | Error e ->
      let stderr =
        match e with
        | Invalid_patch message ->
            Printf.sprintf "Invalid patch: %s\n" message
        | Invalid_hunk { message; line_number } ->
            Printf.sprintf "Invalid patch hunk on line %d: %s\n" line_number
              message
      in
      ("", stderr, Error (Parse_error e))
  | Ok args -> (
      match apply_hunks args.hunks cwd with
      | Ok affected -> (summary affected, "", Ok affected)
      | Error e ->
          ("", apply_error_to_string e ^ "\n", Error e))

let codex_core_apply_patch_arg1 = "--codex-run-as-apply-patch"

let codex_apply_patch_preserve_line_endings_env_var =
  "CODEX_APPLY_PATCH_PRESERVE_LINE_ENDINGS"

(* ---- handler error wording (handlers/apply_patch.rs) ---- *)

let apply_patch_tool_name = "apply_patch"

let apply_patch_unsupported_payload_message =
  "apply_patch handler received unsupported payload"

let apply_patch_expected_input_message = "expected apply_patch input"

let apply_patch_parse_error_message err =
  Printf.sprintf "failed to parse apply_patch: %s" err

let apply_patch_verification_failed_message err =
  Printf.sprintf "apply_patch verification failed: %s" err

let apply_patch_environment_mismatch_message =
  "apply_patch environment does not match the tool environment"

(* ---- standalone invocation (apply-patch/src/invocation.rs) ----
   APPLY_PATCH_COMMANDS recognized as a shell command whose
   heredoc body is the patch. Upstream parses with tree-sitter
   bash/powershell grammars; this is the line-oriented subset:
   a command line invoking apply_patch/applypatch with a
   <<[-]['"]DELIM['"] heredoc, body until DELIM alone on a line.
   STUB: powershell heredoc shapes and quoted-command variants
   beyond this subset (invocation.rs). *)

let apply_patch_commands = [ "apply_patch"; "applypatch" ]

let trim_end_newlines s =
  let rec go i =
    if i > 0 && s.[i - 1] = '\n' then go (i - 1) else i
  in
  String.sub s 0 (go (String.length s))

let extract_heredoc_body script =
  let lines = String.split_on_char '\n' script in
  let contains_apply_patch line =
    List.exists
      (fun cmd ->
        let rec find i =
          i + String.length cmd <= String.length line
          && (String.sub line i (String.length cmd) = cmd || find (i + 1))
        in
        find 0)
      apply_patch_commands
  in
  let heredoc_delim line =
    let rec find i =
      if i + 1 >= String.length line then None
      else if line.[i] = '<' && line.[i + 1] = '<' then
        let j = ref (i + 2) in
        if !j < String.length line && line.[!j] = '-' then incr j;
        while
          !j < String.length line && (line.[!j] = ' ' || line.[!j] = '\t')
        do
          incr j
        done;
        let quote =
          if
            !j < String.length line
            && (line.[!j] = '\'' || line.[!j] = '"')
          then begin
            let q = line.[!j] in
            incr j;
            Some q
          end
          else None
        in
        let start = !j in
        while
          !j < String.length line
          &&
          let c = line.[!j] in
          (c >= 'A' && c <= 'Z')
          || (c >= 'a' && c <= 'z')
          || (c >= '0' && c <= '9')
          || c = '_'
        do
          incr j
        done;
        if !j = start then None
        else
          let delim = String.sub line start (!j - start) in
          (match quote with
           | Some q when !j < String.length line && line.[!j] = q ->
               Some delim
           | Some _ -> None
           | None -> Some delim)
      else find (i + 1)
    in
    find 0
  in
  let rec scan = function
    | [] -> None
    | line :: rest ->
        if contains_apply_patch line then
          match heredoc_delim line with
          | Some delim ->
              let rec collect acc = function
                | [] -> None
                | l :: ls ->
                    if trim l = delim then
                      Some (String.concat "\n" (List.rev acc))
                    else collect (l :: acc) ls
              in
              collect [] rest
          | None -> scan rest
        else scan rest
  in
  match scan lines with
  | Some body -> Some (trim_end_newlines body)
  | None -> None
