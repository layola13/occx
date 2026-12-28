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
              update_line = ""
              && (match last_chunk () with
                  | Some c -> c.b_is_end_of_file
                  | None -> false)
            then
              (* empty lines after *** End of File are ignored
                 (upstream streaming_parser/parser tests) *)
              ()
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
  (* anyhow [.with_context] errors from apply_hunks_to_files
     (write/delete/remove/mkdir-parent): anyhow's Display is the
     outermost context only, so stderr and the model-facing
     output carry just the context, never the OS source
     (verified against the oracle standalone mode:
     "Failed to delete file <path>" with no ": No such file..."
     suffix).  The source is kept for delta/debug use. *)
  | Context_error of { context : string; message : string }
  | Compute_replacements of string
  | Implicit_invocation

(* The message printed to stderr by apply_hunks_with_options:
   [error.to_string()] on the anyhow error, i.e. the outermost
   context for Context_error, "context: source" for the
   thiserror IoError built by derive_new_contents/verify, and
   the bare message for ComputeReplacements. *)
let apply_error_to_string = function
  | Parse_error e -> parse_error_to_string e
  | Io_error { context; message } -> context ^ ": " ^ message
  | Context_error { context; _ } -> context
  | Compute_replacements msg -> msg
  | Implicit_invocation ->
      "patch detected without explicit call to apply_patch. Rerun as \
       [\"apply_patch\", \"<patch>\"]"

(* Display of the ApplyPatchError returned by
   apply_hunks_with_options for a hunks-path failure: upstream
   rewraps the anyhow message as
   IoError { context: msg, source: io::Error::other(anyhow) },
   whose Display is "msg: msg".  Parse errors return before
   that rewrap and are not doubled.  The tool runtime surfaces
   stderr (above), not this string; it exists so callers that
   print the returned error match upstream byte for byte. *)
let apply_error_final_display_string = function
  | Parse_error _ | Implicit_invocation as e -> apply_error_to_string e
  | e ->
      let msg = apply_error_to_string e in
      msg ^ ": " ^ msg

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
   Local unix IO standing in for ExecutorFileSystem; sandbox
   context and follow_symlinks=false (exec-server no_follow) are
   the T6/exec-server line. Delta/exactness, error contexts and
   summary are transcribed from lib.rs apply_hunks_to_files. *)

type affected_paths = {
  added : string list;
  modified : string list;
  deleted : string list;
}

type apply_patch_options = { follow_symlinks : bool }

let default_apply_patch_options = { follow_symlinks = true }

(* AppliedPatchDelta / AppliedPatchChange / AppliedPatchFileChange *)
type applied_patch_file_change =
  | Applied_add of { content : string; overwritten_content : string option }
  | Applied_delete of { content : string }
  | Applied_update of {
      move_path : string option;
      old_content : string;
      overwritten_move_content : string option;
      new_content : string;
    }

type applied_patch_change = {
  path : string;
  change : applied_patch_file_change;
}

type applied_patch_delta = {
  changes : applied_patch_change list;
  exact : bool;
}

let empty_delta = { changes = []; exact = true }

let delta_append a b =
  { changes = a.changes @ b.changes; exact = a.exact && b.exact }

type apply_patch_failure = { error : apply_error; delta : applied_patch_delta }

let resolve_path cwd path =
  if Filename.is_relative path then Filename.concat cwd path else path

(* Rust io::Error Display for OS errors: "{strerror} (os error {errno})" *)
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
  | Unix.ENOTEMPTY -> 39
  | _ -> 0

let io_error_string = function
  | Unix.Unix_error (err, _, _) ->
      let errno = errno_of_unix_error err in
      if errno = 0 then Unix.error_message err
      else Printf.sprintf "%s (os error %d)" (Unix.error_message err) errno
  | Sys_error msg -> msg
  | e -> Printexc.to_string e

let is_not_found = function
  | Unix.Unix_error (Unix.ENOENT, _, _) -> true
  | _ -> false

(* open_regular_file (utils/path-utils regular_file.rs) +
   local_file_system_read.rs: O_NONBLOCK open so a FIFO never
   blocks the reader, the opened handle must be a regular file
   ("path `<path>` is not a file", InvalidInput), and reads are
   capped at 512 MiB ("file is too large to read: limit is
   536870912 bytes").  The same validation backs Replace-mode
   writes, which truncate only after validating. *)
let max_read_file_bytes = 512 * 1024 * 1024

let not_a_file_error path =
  Sys_error (Printf.sprintf "path `%s` is not a file" path)

let read_file path =
  let fd = Unix.openfile path [ Unix.O_RDONLY; Unix.O_NONBLOCK ] 0 in
  let finish result =
    (try Unix.close fd with _ -> ());
    match result with Ok contents -> contents | Error e -> raise e
  in
  finish
    (try
       let st = Unix.fstat fd in
       if st.Unix.st_kind <> Unix.S_REG then raise (not_a_file_error path);
       if st.Unix.st_size > max_read_file_bytes then
         raise
           (Sys_error
              (Printf.sprintf
                 "file is too large to read: limit is %d bytes"
                 max_read_file_bytes));
       let buf = Buffer.create 4096 in
       let chunk = Bytes.create 8192 in
       let rec loop () =
         match Unix.read fd chunk 0 (Bytes.length chunk) with
         | 0 -> ()
         | n ->
             Buffer.add_subbytes buf chunk 0 n;
             if Buffer.length buf > max_read_file_bytes then
               raise
                 (Sys_error
                    (Printf.sprintf
                       "file is too large to read: limit is %d bytes"
                       max_read_file_bytes));
             loop ()
         | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop ()
       in
       loop ();
       Ok (Buffer.contents buf)
     with e -> Error e)

(* read_file_text: UTF-8 decode, InvalidData on failure
   (file-system/src/lib.rs). Rust Utf8Error: valid_up_to plus
   error_len (None for a truncated sequence at end of input);
   Display is "invalid utf-8 sequence of {n} bytes from index
   {valid_up_to}" or "incomplete utf-8 byte sequence from
   index {valid_up_to}". *)
let utf8_error s =
  let len = String.length s in
  let byte i = Char.code s.[i] in
  let cont i = i < len && byte i land 0xC0 = 0x80 in
  let rec go i =
    if i >= len then None
    else
      let c = byte i in
      if c < 0x80 then go (i + 1)
      else if c >= 0xC2 && c <= 0xDF then
        if i + 1 >= len then Some (i, None)
        else if cont (i + 1) then go (i + 2)
        else Some (i, Some 1)
      else if c >= 0xE0 && c <= 0xEF then
        (* second-byte range excludes overlongs and surrogates *)
        let lo, hi =
          if c = 0xE0 then (0xA0, 0xBF)
          else if c = 0xED then (0x80, 0x9F)
          else (0x80, 0xBF)
        in
        if i + 1 >= len then Some (i, None)
        else if byte (i + 1) < lo || byte (i + 1) > hi then Some (i, Some 1)
        else if i + 2 >= len then Some (i, None)
        else if cont (i + 2) then go (i + 3)
        else Some (i, Some 2)
      else if c >= 0xF0 && c <= 0xF4 then
        let lo, hi =
          if c = 0xF0 then (0x90, 0xBF)
          else if c = 0xF4 then (0x80, 0x8F)
          else (0x80, 0xBF)
        in
        if i + 1 >= len then Some (i, None)
        else if byte (i + 1) < lo || byte (i + 1) > hi then Some (i, Some 1)
        else if i + 2 >= len then Some (i, None)
        else if not (cont (i + 2)) then Some (i, Some 2)
        else if i + 3 >= len then Some (i, None)
        else if cont (i + 3) then go (i + 4)
        else Some (i, Some 3)
      else Some (i, Some 1)
  in
  go 0

let utf8_valid_up_to s =
  match utf8_error s with None -> None | Some (valid_up_to, _) -> Some valid_up_to

let read_file_text path =
  let contents = read_file path in
  match utf8_error contents with
  | None -> contents
  | Some (valid_up_to, Some error_len) ->
      raise
        (Sys_error
           (Printf.sprintf "invalid utf-8 sequence of %d bytes from index %d"
              error_len valid_up_to))
  | Some (valid_up_to, None) ->
      raise
        (Sys_error
           (Printf.sprintf "incomplete utf-8 byte sequence from index %d"
              valid_up_to))

let write_file path contents =
  let fd =
    Unix.openfile path
      [ Unix.O_WRONLY; Unix.O_CREAT; Unix.O_NONBLOCK ]
      0o666
  in
  let finish result =
    (try Unix.close fd with _ -> ());
    match result with Ok () -> () | Error e -> raise e
  in
  finish
    (try
       let st = Unix.fstat fd in
       if st.Unix.st_kind <> Unix.S_REG then raise (not_a_file_error path);
       Unix.ftruncate fd 0;
       let bytes = Bytes.of_string contents in
       let rec loop offset =
         if offset < Bytes.length bytes then
           match
             Unix.write fd bytes offset (Bytes.length bytes - offset)
           with
           | n -> loop (offset + n)
           | exception Unix.Unix_error (Unix.EINTR, _, _) -> loop offset
       in
       loop 0;
       Ok ()
     with e -> Error e)

let rec mkdir_p dir =
  if dir <> "" && dir <> "." && not (Sys.file_exists dir) then begin
    mkdir_p (Filename.dirname dir);
    try Unix.mkdir dir 0o755 with Unix.Unix_error (Unix.EEXIST, _, _) -> ()
  end

(* write_file_with_missing_parent_retry: only NotFound retries,
   after recursive parent creation. Returns error with upstream
   context already applied. *)
let write_file_with_missing_parent_retry path contents =
  try
    write_file path contents;
    Ok ()
  with e ->
    if is_not_found e then begin
      let parent = Filename.dirname path in
      let mkdir_result =
        try
          mkdir_p parent;
          Ok ()
        with e2 ->
          Error
            (Context_error
               {
                 context =
                   Printf.sprintf "Failed to create parent directories for %s"
                     path;
                 message = io_error_string e2;
               })
      in
      match mkdir_result with
      | Error _ as err -> err
      | Ok () -> (
          try
            write_file path contents;
            Ok ()
          with e2 ->
            Error
              (Context_error
                 {
                   context = Printf.sprintf "Failed to write file %s" path;
                   message = io_error_string e2;
                 }))
    end
    else
      Error
        (Context_error
           {
             context = Printf.sprintf "Failed to write file %s" path;
             message = io_error_string e;
           })

let lstat_opt path = try Some (Unix.lstat path) with _ -> None

let is_directory path =
  try (Unix.stat path).Unix.st_kind = Unix.S_DIR with _ -> false

(* note_existing_path_delta_support *)
let note_existing_path_delta_support path exact =
  match lstat_opt path with
  | None ->
      (* NotFound keeps exactness; other stat errors are
         indistinguishable here and also keep it (lstat_opt
         collapses them) *)
      ()
  | Some st ->
      if st.Unix.st_kind = Unix.S_REG then ()
      else exact := false

(* read_optional_file_text_for_delta *)
let read_optional_file_text_for_delta path exact =
  note_existing_path_delta_support path exact;
  try Some (read_file_text path)
  with e ->
    if is_not_found e then None
    else begin
      exact := false;
      None
    end

(* ensure_not_directory: metadata errors propagate, directory is
   InvalidInput "path is a directory" *)
let ensure_not_directory path =
  let st = Unix.stat path in
  if st.Unix.st_kind = Unix.S_DIR then
    raise (Sys_error "path is a directory")

let remove_failure_was_side_effect_free path expected_content =
  match expected_content with
  | Some expected -> (
      try read_file_text path = expected with _ -> false)
  | None -> false

(* no_follow (exec-server/src/no_follow/unix.rs): with
   follow_symlinks=false every component of the absolute,
   normalized target path is opened NOFOLLOW from the root, so
   a symlink leaf or ancestor is never traversed.  This is the
   lstat equivalent at apply time (rechecked per hunk, so a
   path swapped after verification is still rejected); the
   residual TOCTOU window between check and write, which
   upstream closes with openat, is registered in
   DIFFERENTIAL_SCAN_VERDICTS.md, not hidden.  A missing
   component ends the walk: deeper components cannot exist
   yet and are created as regular directories. *)
let no_follow_check full =
  if Filename.is_relative full then
    Error "no-follow filesystem operations require an absolute path"
  else
    let parts =
      String.split_on_char '/' full |> List.filter (fun p -> p <> "")
    in
    if List.exists (fun p -> p = "." || p = "..") parts then
      Error "no-follow filesystem operations require a normalized path"
    else
      let rec walk prefix = function
        | [] -> Ok ()
        | part :: rest -> (
            let path = prefix ^ "/" ^ part in
            match lstat_opt path with
            | None -> Ok ()
            | Some st ->
                if st.Unix.st_kind = Unix.S_LNK then
                  Error "Too many levels of symbolic links (os error 40)"
                else walk path rest)
      in
      walk "" parts

let apply_hunks_with_delta_options options hunks cwd =
  if hunks = [] then
    Error
      {
        error = Compute_replacements "No files were modified.";
        delta = empty_delta;
      }
  else begin
    let added = ref [] in
    let modified = ref [] in
    let deleted = ref [] in
    let changes = ref [] in
    let exact = ref true in
    let failure error =
      Error
        {
          error;
          delta = { changes = List.rev !changes; exact = !exact };
        }
    in
    (* try_write!: a failed write may have truncated the target *)
    let try_write result =
      match result with
      | Ok () -> Ok ()
      | Error e ->
          exact := false;
          Error e
    in
    let rec go = function
      | [] ->
          Ok
            ( {
                added = List.rev !added;
                modified = List.rev !modified;
                deleted = List.rev !deleted;
              },
              { changes = List.rev !changes; exact = !exact } )
      | hunk :: rest -> (
          let affected_path = hunk_path hunk in
          (* follow_symlinks=false: reject before any read or
             write of this hunk, for source and move
             destination alike, so the delta stays empty for
             a first-hunk rejection *)
          let no_follow_gate =
            if options.follow_symlinks then Ok ()
            else
              let targets =
                match hunk with
                | Add_file { path; _ } ->
                    [ (path, "Failed to write file %s") ]
                | Delete_file { path } ->
                    [ (path, "Failed to delete file %s") ]
                | Update_file { path; move_path; _ } ->
                    (path, "Failed to read file to update %s")
                    :: (match move_path with
                        | Some dest ->
                            [ (dest, "Failed to write file %s") ]
                        | None -> [])
              in
              let rec check_targets = function
                | [] -> Ok ()
                | (path, context_fmt) :: more -> (
                    let full = resolve_path cwd path in
                    match no_follow_check full with
                    | Ok () -> check_targets more
                    | Error message ->
                        Error
                          (Io_error
                             {
                               context =
                                 Printf.sprintf
                                   (Scanf.format_from_string context_fmt
                                      "%s")
                                   full;
                               message;
                             }))
              in
              check_targets targets
          in
          match no_follow_gate with
          | Error e -> failure e
          | Ok () -> (
          match hunk with
          | Add_file { path; contents } -> (
              let full = resolve_path cwd path in
              let overwritten =
                read_optional_file_text_for_delta full exact
              in
              match
                try_write (write_file_with_missing_parent_retry full contents)
              with
              | Error e -> failure e
              | Ok () ->
                  changes :=
                    {
                      path = full;
                      change =
                        Applied_add
                          { content = contents; overwritten_content = overwritten };
                    }
                    :: !changes;
                  added := affected_path :: !added;
                  go rest)
          | Delete_file { path } -> (
              let full = resolve_path cwd path in
              note_existing_path_delta_support full exact;
              let deleted_content =
                try Some (read_file_text full) with _ -> None
              in
              if deleted_content = None then exact := false;
              let context =
                Printf.sprintf "Failed to delete file %s" full
              in
              let ensured =
                try
                  ensure_not_directory full;
                  Ok ()
                with e ->
                  Error
                    (Context_error { context; message = io_error_string e })
              in
              match ensured with
              | Error e -> failure e
              | Ok () -> (
                  try
                    Unix.unlink full;
                    (match deleted_content with
                     | Some content ->
                         changes :=
                           {
                             path = full;
                             change = Applied_delete { content };
                           }
                           :: !changes
                     | None -> ());
                    deleted := affected_path :: !deleted;
                    go rest
                  with e ->
                    if
                      not
                        (remove_failure_was_side_effect_free full
                           deleted_content)
                    then exact := false;
                    failure
                      (Context_error { context; message = io_error_string e })))
          | Update_file { path; move_path; chunks } -> (
              let full = resolve_path cwd path in
              note_existing_path_delta_support full exact;
              let original =
                try Ok (read_file_text full)
                with e ->
                  Error
                    (Io_error
                       {
                         context =
                           Printf.sprintf "Failed to read file to update %s"
                             full;
                         message = io_error_string e;
                       })
              in
              match original with
              | Error e -> failure e
              | Ok original_contents -> (
                  match derive_new_contents original_contents full chunks with
                  | Error e -> failure e
                  | Ok new_contents -> (
                      match move_path with
                      | Some dest -> (
                          let dest_full = resolve_path cwd dest in
                          let overwritten_move =
                            read_optional_file_text_for_delta dest_full exact
                          in
                          match
                            try_write
                              (write_file_with_missing_parent_retry dest_full
                                 new_contents)
                          with
                          | Error e -> failure e
                          | Ok () ->
                              (* committed destination delta stands
                                 even if removing the original fails *)
                              changes :=
                                {
                                  path = dest_full;
                                  change =
                                    Applied_add
                                      {
                                        content = new_contents;
                                        overwritten_content = overwritten_move;
                                      };
                                }
                                :: !changes;
                              let context =
                                Printf.sprintf "Failed to remove original %s"
                                  full
                              in
                              let ensured =
                                try
                                  ensure_not_directory full;
                                  Ok ()
                                with e ->
                                  Error
                                    (Context_error
                                       {
                                         context;
                                         message = io_error_string e;
                                       })
                              in
                              (match ensured with
                               | Error e -> failure e
                               | Ok () -> (
                                   try
                                     Unix.unlink full;
                                     (* replace the destination Add
                                        with the Update change *)
                                     changes :=
                                       {
                                         path = full;
                                         change =
                                           Applied_update
                                             {
                                               move_path = Some dest_full;
                                               old_content = original_contents;
                                               overwritten_move_content =
                                                 overwritten_move;
                                               new_content = new_contents;
                                             };
                                       }
                                       :: List.tl !changes;
                                     modified := affected_path :: !modified;
                                     go rest
                                   with e ->
                                     if
                                       not
                                         (remove_failure_was_side_effect_free
                                            full (Some original_contents))
                                     then exact := false;
                                     failure
                                       (Context_error
                                          {
                                            context;
                                            message = io_error_string e;
                                          }))))
                      | None -> (
                          let written =
                            try
                              write_file full new_contents;
                              Ok ()
                            with e ->
                              Error
                                (Context_error
                                   {
                                     context =
                                       Printf.sprintf "Failed to write file %s"
                                         full;
                                     message = io_error_string e;
                                   })
                          in
                          match try_write written with
                          | Error e -> failure e
                          | Ok () ->
                              changes :=
                                {
                                  path = full;
                                  change =
                                    Applied_update
                                      {
                                        move_path = None;
                                        old_content = original_contents;
                                        overwritten_move_content = None;
                                        new_content = new_contents;
                                      };
                                }
                                :: !changes;
                              modified := affected_path :: !modified;
                              go rest))))))
    in
    go hunks
  end

let apply_hunks_with_delta hunks cwd =
  apply_hunks_with_delta_options default_apply_patch_options hunks cwd

let apply_hunks hunks cwd =
  match apply_hunks_with_delta hunks cwd with
  | Ok (affected, _delta) -> Ok affected
  | Error failure -> Error failure.error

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

(* apply_patch entry: (stdout, stderr, result) with delta *)
let apply_patch_text_with_options patch options cwd =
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
      ("", stderr, Error { error = Parse_error e; delta = empty_delta })
  | Ok args -> (
      match apply_hunks_with_delta_options options args.hunks cwd with
      | Ok (affected, delta) -> (summary affected, "", Ok (affected, delta))
      | Error failure ->
          ("", apply_error_to_string failure.error ^ "\n", Error failure))

let apply_patch_text_with_delta patch cwd =
  apply_patch_text_with_options patch default_apply_patch_options cwd

let apply_patch_text patch cwd =
  let stdout, stderr, result = apply_patch_text_with_delta patch cwd in
  ( stdout,
    stderr,
    match result with
    | Ok (affected, _delta) -> Ok affected
    | Error failure -> Error failure.error )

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

(* format_update_chunks_for_progress (handlers/apply_patch.rs) *)
let format_update_chunks_for_progress chunks =
  let buf = Buffer.create 256 in
  List.iter
    (fun chunk ->
      (match chunk.change_context with
       | Some context ->
           Buffer.add_string buf "@@ ";
           Buffer.add_string buf context;
           Buffer.add_char buf '\n'
       | None -> Buffer.add_string buf "@@\n");
      List.iter
        (fun line ->
          Buffer.add_char buf '-';
          Buffer.add_string buf line;
          Buffer.add_char buf '\n')
        chunk.old_lines;
      List.iter
        (fun line ->
          Buffer.add_char buf '+';
          Buffer.add_string buf line;
          Buffer.add_char buf '\n')
        chunk.new_lines;
      if chunk.is_end_of_file then Buffer.add_string buf "*** End of File\n")
    chunks;
  Buffer.contents buf

(* ---- unified diff (file_update.rs unified_diff_from_chunks,
   similar::TextDiff::from_lines + unified_diff context_radius) ---- *)

type apply_patch_file_update = {
  unified_diff : string;
  original_content : string;
  content : string;
}

(* Lines with terminators retained, as similar from_lines. *)
let diff_lines s =
  let len = String.length s in
  let rec go start acc =
    if start >= len then List.rev acc
    else
      match String.index_from_opt s start '\n' with
      | Some i -> go (i + 1) (String.sub s start (i + 1 - start) :: acc)
      | None -> List.rev (String.sub s start (len - start) :: acc)
  in
  go 0 []

type diff_op = Equal of string | Delete of string | Insert of string

(* Myers O(ND) with trace, the algorithm similar defaults to. *)
let myers_diff a b =
  let a = Array.of_list a and b = Array.of_list b in
  let n = Array.length a and m = Array.length b in
  if n = 0 then List.map (fun line -> Insert line) (Array.to_list b)
  else if m = 0 then List.map (fun line -> Delete line) (Array.to_list a)
  else begin
    let max_d = n + m in
    let offset = max_d in
    let v = Array.make (2 * max_d + 1) 0 in
    let trace = ref [] in
    let found_d = ref None in
    let d = ref 0 in
    while !found_d = None && !d <= max_d do
      trace := Array.copy v :: !trace;
      let k = ref (- !d) in
      while !k <= !d && !found_d = None do
        let x =
          if !k = - !d || (!k <> !d && v.(offset + !k - 1) < v.(offset + !k + 1))
          then v.(offset + !k + 1)
          else v.(offset + !k - 1) + 1
        in
        let x = ref x in
        let y = ref (!x - !k) in
        while !x < n && !y < m && a.(!x) = b.(!y) do
          incr x;
          incr y
        done;
        v.(offset + !k) <- !x;
        if !x >= n && !y >= m then found_d := Some !d;
        k := !k + 2
      done;
      incr d
    done;
    let total_d = match !found_d with Some d -> d | None -> max_d in
    let trace = Array.of_list (List.rev !trace) in
    (* backtrack *)
    let ops = ref [] in
    let x = ref n and y = ref m in
    for d = total_d downto 1 do
      let v_prev = trace.(d) in
      let k = !x - !y in
      let prev_k =
        if k = -d || (k <> d && v_prev.(offset + k - 1) < v_prev.(offset + k + 1))
        then k + 1
        else k - 1
      in
      let prev_x = v_prev.(offset + prev_k) in
      let prev_y = prev_x - prev_k in
      while !x > prev_x && !y > prev_y do
        ops := Equal a.(!x - 1) :: !ops;
        decr x;
        decr y
      done;
      if !x = prev_x then begin
        ops := Insert b.(!y - 1) :: !ops;
        decr y
      end
      else begin
        ops := Delete a.(!x - 1) :: !ops;
        decr x
      end
    done;
    while !x > 0 && !y > 0 do
      ops := Equal a.(!x - 1) :: !ops;
      decr x;
      decr y
    done;
    !ops
  end

(* Group ops into hunks with [context] radius, similar
   UnifiedDiff grouping: groups separated by > 2*context equal
   lines split; leading/trailing context trimmed to radius. *)
let unified_diff_text ~context original new_content =
  let ops = myers_diff (diff_lines original) (diff_lines new_content) in
  let ops = Array.of_list ops in
  let total = Array.length ops in
  (* indices of non-equal ops *)
  let changed =
    let acc = ref [] in
    Array.iteri
      (fun i op -> match op with Equal _ -> () | _ -> acc := i :: !acc)
      ops;
    List.rev !acc
  in
  match changed with
  | [] -> ""
  | first :: _ ->
      let groups = ref [] in
      let group_start = ref (max 0 (first - context)) in
      let last_changed = ref first in
      List.iter
        (fun i ->
          if i - !last_changed > (2 * context) + 1 then begin
            groups :=
              (!group_start, min total (!last_changed + context + 1))
              :: !groups;
            group_start := max 0 (i - context)
          end;
          last_changed := i)
        changed;
      groups :=
        (!group_start, min total (!last_changed + context + 1)) :: !groups;
      let groups = List.rev !groups in
      (* old/new line numbers before each op index *)
      let old_before = Array.make (total + 1) 0 in
      let new_before = Array.make (total + 1) 0 in
      for i = 0 to total - 1 do
        old_before.(i + 1) <-
          old_before.(i) + (match ops.(i) with Insert _ -> 0 | _ -> 1);
        new_before.(i + 1) <-
          new_before.(i) + (match ops.(i) with Delete _ -> 0 | _ -> 1)
      done;
      let buf = Buffer.create 1024 in
      let range start count =
        (* similar: count 1 omits ",1"; count 0 start is line before *)
        if count = 1 then Printf.sprintf "%d" (start + 1)
        else if count = 0 then Printf.sprintf "%d,0" start
        else Printf.sprintf "%d,%d" (start + 1) count
      in
      List.iter
        (fun (gs, ge) ->
          let old_count = old_before.(ge) - old_before.(gs) in
          let new_count = new_before.(ge) - new_before.(gs) in
          Buffer.add_string buf
            (Printf.sprintf "@@ -%s +%s @@\n"
               (range old_before.(gs) old_count)
               (range new_before.(gs) new_count));
          for i = gs to ge - 1 do
            let sign, line =
              match ops.(i) with
              | Equal line -> (' ', line)
              | Delete line -> ('-', line)
              | Insert line -> ('+', line)
            in
            Buffer.add_char buf sign;
            Buffer.add_string buf line;
            if line = "" || line.[String.length line - 1] <> '\n' then begin
              Buffer.add_char buf '\n';
              Buffer.add_string buf "\\ No newline at end of file\n"
            end
          done)
        groups;
      Buffer.contents buf

let unified_diff_from_chunks_with_context path chunks context cwd =
  let full = resolve_path cwd path in
  try
    let original_content = read_file_text full in
    match derive_new_contents original_content full chunks with
    | Error e -> Error e
    | Ok content ->
        Ok
          {
            unified_diff = unified_diff_text ~context original_content content;
            original_content;
            content;
          }
  with e ->
    Error
      (Io_error
         {
           context = Printf.sprintf "Failed to read file to update %s" full;
           message = io_error_string e;
         })

let unified_diff_from_chunks path chunks cwd =
  unified_diff_from_chunks_with_context path chunks 1 cwd

(* ---- verification (invocation.rs verify_apply_patch_args) ---- *)

type apply_patch_file_change =
  | Change_add of { content : string }
  | Change_delete of { content : string }
  | Change_update of {
      unified_diff : string;
      move_path : string option;
      new_content : string;
    }

type apply_patch_action = {
  changes : (string * apply_patch_file_change) list;
  patch : string;
  cwd : string;
}

let verify_apply_patch_args (args : apply_patch_args) cwd =
  let changes = ref [] in
  let rec go = function
    | [] -> Ok { changes = List.rev !changes; patch = args.patch; cwd }
    | hunk :: rest -> (
        let source_path =
          match hunk with
          | Add_file { path; _ } | Delete_file { path }
          | Update_file { path; _ } ->
              path
        in
        let full = resolve_path cwd source_path in
        if List.mem_assoc full !changes then
          Error
            (Parse_error
               (Invalid_patch
                  (Printf.sprintf "multiple operations target %s" full)))
        else
          match hunk with
          | Add_file { contents; _ } ->
              changes := (full, Change_add { content = contents }) :: !changes;
              go rest
          | Delete_file _ -> (
              try
                let content = read_file_text full in
                changes := (full, Change_delete { content }) :: !changes;
                go rest
              with e ->
                Error
                  (Io_error
                     {
                       context = Printf.sprintf "Failed to read %s" full;
                       message = io_error_string e;
                     }))
          | Update_file { move_path; chunks; _ } -> (
              match unified_diff_from_chunks full chunks cwd with
              | Error e -> Error e
              | Ok update ->
                  changes :=
                    ( full,
                      Change_update
                        {
                          unified_diff = update.unified_diff;
                          move_path =
                            Option.map (resolve_path cwd) move_path;
                          new_content = update.content;
                        } )
                    :: !changes;
                  go rest))
  in
  go args.hunks

(* ---- standalone invocation (apply-patch/src/invocation.rs) ----
   maybe_parse_apply_patch over argv: literal [apply_patch, body],
   implicit raw patch, or a shell script (bash/zsh/sh -lc|-c,
   pwsh/powershell [-NoProfile] -Command, cmd /c) whose whole
   body is [cd <literal> &&] apply_patch <<DELIM ... DELIM.
   Upstream anchors with a tree-sitter bash query; this is the
   line-oriented equivalent of that anchored shape: anything
   before/after, other operators (; || |), extra arguments or a
   second cd make it NotApplyPatch, while a matched shape with a
   non-literal cd path is UnsupportedInvocation so it cannot fall
   through and skip patch hooks. *)

let apply_patch_commands = [ "apply_patch"; "applypatch" ]

type apply_patch_shell = Unix_shell | Powershell | Cmd_shell

type extract_heredoc_error =
  | Command_did_not_start_with_apply_patch
  | Unsupported_invocation
  | Failed_to_load_bash_grammar
  | Failed_to_parse_patch_into_ast
  | Failed_to_find_heredoc_body

type maybe_apply_patch =
  | Body of { args : apply_patch_args; workdir : string option }
  | Implicit_patch_invocation
  | Shell_parse_error of extract_heredoc_error
  | Patch_parse_error of parse_error
  | Not_apply_patch

type maybe_apply_patch_verified =
  | Verified_body of apply_patch_action
  | Verified_shell_parse_error of extract_heredoc_error
  | Verified_correctness_error of apply_error
  | Verified_not_apply_patch

let classify_shell_name shell =
  let basename =
    let parts =
      String.split_on_char '/' shell
      |> List.concat_map (String.split_on_char '\\')
    in
    match List.rev parts with last :: _ -> last | [] -> shell
  in
  let stem =
    match String.rindex_opt basename '.' with
    | Some i when i > 0 -> String.sub basename 0 i
    | _ -> basename
  in
  String.lowercase_ascii stem

let classify_shell shell flag =
  match classify_shell_name shell with
  | ("bash" | "zsh" | "sh") when flag = "-lc" || flag = "-c" ->
      Some Unix_shell
  | ("pwsh" | "powershell")
    when String.lowercase_ascii flag = "-command" ->
      Some Powershell
  | "cmd" when String.lowercase_ascii flag = "/c" -> Some Cmd_shell
  | _ -> None

let parse_shell_script argv =
  match argv with
  | [ shell; flag; script ] ->
      Option.map (fun kind -> (kind, script)) (classify_shell shell flag)
  | [ shell; skip_flag; flag; script ]
    when (classify_shell_name shell = "pwsh"
         || classify_shell_name shell = "powershell")
         && String.lowercase_ascii skip_flag = "-noprofile" ->
      Option.map (fun kind -> (kind, script)) (classify_shell shell flag)
  | _ -> None

(* parse_literal_shell_word (codex-shell-command bash.rs): a word,
   single-quoted raw string, or double-quoted string with no
   expansions; concatenations of literal parts are literal. *)
let parse_literal_shell_word word =
  let len = String.length word in
  let buf = Buffer.create len in
  let rec go i =
    if i >= len then Some (Buffer.contents buf)
    else
      match word.[i] with
      | '\'' -> (
          match String.index_from_opt word (i + 1) '\'' with
          | Some j ->
              Buffer.add_substring buf word (i + 1) (j - i - 1);
              go (j + 1)
          | None -> None)
      | '"' -> (
          let rec scan j =
            if j >= len then None
            else
              match word.[j] with
              | '"' -> Some j
              (* a trailing $ inside double quotes is literal
                 (cd "src$"); $ starting an expansion is not *)
              | '$'
                when j + 1 < len
                     &&
                     let c = word.[j + 1] in
                     (c >= 'A' && c <= 'Z')
                     || (c >= 'a' && c <= 'z')
                     || (c >= '0' && c <= '9')
                     || c = '_' || c = '{' || c = '(' || c = '@'
                     || c = '*' || c = '#' || c = '?' || c = '-'
                     || c = '$' || c = '!' ->
                  None
              | '`' | '\\' -> None
              | _ -> scan (j + 1)
          in
          match scan (i + 1) with
          | Some j ->
              Buffer.add_substring buf word (i + 1) (j - i - 1);
              go (j + 1)
          | None -> None)
      (* unquoted $ anywhere is non-literal upstream
         (cd src$ is a parse error, never a guessed cwd) *)
      | '$' | '`' -> None
      | '~' when i = 0 -> None
      | '*' | '?' | '[' | ']' | '{' | '}' | '(' | ')' | '<'
      | '>' | '|' | '&' | ';' | ' ' | '\t' | '\n' | '\\' ->
          None
      | c ->
          Buffer.add_char buf c;
          go (i + 1)
  in
  if word = "" then None else go 0

(* Split a command line into whitespace-separated words, keeping
   quoted spans together. None on unterminated quote. *)
let split_shell_words line =
  let len = String.length line in
  let rec skip_ws i =
    if i < len && (line.[i] = ' ' || line.[i] = '\t') then skip_ws (i + 1)
    else i
  in
  let rec word_end i quote =
    if i >= len then if quote = None then Some i else None
    else
      match (quote, line.[i]) with
      | Some q, c when c = q -> word_end (i + 1) None
      | Some _, _ -> word_end (i + 1) quote
      | None, ('\'' | '"' as q) -> word_end (i + 1) (Some q)
      | None, (' ' | '\t') -> Some i
      | None, _ -> word_end (i + 1) None
  in
  let rec go i acc =
    let i = skip_ws i in
    if i >= len then Some (List.rev acc)
    else
      match word_end i None with
      | Some j -> go j (String.sub line i (j - i) :: acc)
      | None -> None
  in
  go 0 []

(* Heredoc redirect token: <<[-]['"]DELIM['"] *)
let heredoc_delim_of_token token =
  let len = String.length token in
  if len < 3 || token.[0] <> '<' || token.[1] <> '<' then None
  else
    let i = ref 2 in
    if !i < len && token.[!i] = '-' then incr i;
    let quote =
      if !i < len && (token.[!i] = '\'' || token.[!i] = '"') then begin
        let q = token.[!i] in
        incr i;
        Some q
      end
      else None
    in
    let start = !i in
    while
      !i < len
      &&
      let c = token.[!i] in
      (c >= 'A' && c <= 'Z')
      || (c >= 'a' && c <= 'z')
      || (c >= '0' && c <= '9')
      || c = '_'
    do
      incr i
    done;
    if !i = start then None
    else
      let delim = String.sub token start (!i - start) in
      match quote with
      | Some q ->
          if !i = len - 1 && token.[!i] = q then Some delim else None
      | None -> if !i = len then Some delim else None

let trim_end_newlines s =
  let rec go i = if i > 0 && s.[i - 1] = '\n' then go (i - 1) else i in
  String.sub s 0 (go (String.length s))

(* extract_apply_patch_from_shell: anchored shape only. *)
let extract_apply_patch_from_shell shell script =
  let lines = String.split_on_char '\n' script in
  match lines with
  | [] -> Error Command_did_not_start_with_apply_patch
  | first_line :: rest -> (
      (* environment assignments before the command (LANG=C apply_patch,
         CDPATH=nested cd ...) match the anchored shape upstream and
         are then rejected as unsupported, never NotApplyPatch *)
      let words = split_shell_words (trim first_line) in
      match words with
      | None -> Error Command_did_not_start_with_apply_patch
      | Some words -> (
          let is_assignment word =
            match String.index_opt word '=' with
            | Some i when i > 0 ->
                let name = String.sub word 0 i in
                String.for_all
                  (fun c ->
                    (c >= 'A' && c <= 'Z')
                    || (c >= 'a' && c <= 'z')
                    || (c >= '0' && c <= '9')
                    || c = '_')
                  name
            | _ -> false
          in
          let assignments, words =
            let rec take acc = function
              | w :: tl when is_assignment w -> take (w :: acc) tl
              | tl -> (List.rev acc, tl)
            in
            take [] words
          in
          (* shape: [cd <path> &&] apply_patch <<DELIM  (exactly) *)
          let shape =
            match words with
            | [ cmd; redirect ] when List.mem cmd apply_patch_commands ->
                Some (None, redirect)
            | [ "cd"; path; "&&"; cmd; redirect ]
              when List.mem cmd apply_patch_commands ->
                Some (Some path, redirect)
            | _ -> None
          in
          match shape with
          | None -> Error Command_did_not_start_with_apply_patch
          | Some (cd_word, redirect) -> (
              match heredoc_delim_of_token redirect with
              | None -> Error Command_did_not_start_with_apply_patch
              | Some delim -> (
                  let rec collect acc = function
                    | [] -> None
                    | line :: tl ->
                        if trim line = delim then
                          if List.for_all (fun l -> trim l = "") tl then
                            Some (String.concat "\n" (List.rev acc))
                          else None
                        else collect (line :: acc) tl
                  in
                  match collect [] rest with
                  | None -> Error Command_did_not_start_with_apply_patch
                  | Some body ->
                      if assignments <> [] then
                        Error Unsupported_invocation
                      else
                        let cd_path =
                          match cd_word with
                          | None -> Ok None
                          | Some word -> (
                              let parsed =
                                match shell with
                                | Unix_shell -> parse_literal_shell_word word
                                | Powershell | Cmd_shell ->
                                    (* Windows paths keep backslashes *)
                                    if
                                      String.length word >= 2
                                      && word.[0] = '"'
                                      && word.[String.length word - 1] = '"'
                                    then
                                      let inner =
                                        String.sub word 1
                                          (String.length word - 2)
                                      in
                                      if
                                        String.exists
                                          (fun c ->
                                            List.mem c
                                              [ '"'; '$'; '`'; '%'; '!'; '*'; '?'; '['; ']' ])
                                          inner
                                      then None
                                      else Some inner
                                    else if
                                      String.for_all
                                        (fun c ->
                                          (c >= 'A' && c <= 'Z')
                                          || (c >= 'a' && c <= 'z')
                                          || (c >= '0' && c <= '9')
                                          || String.contains "/\\._-:@+" c)
                                        word
                                    then Some word
                                    else parse_literal_shell_word word
                              in
                              match parsed with
                              | Some dir
                                when dir <> "" && dir.[0] <> '-'
                                     && not
                                          (String.exists
                                             (fun c ->
                                               c = '\t' || c = '\n' || c = '\r')
                                             dir) ->
                                  Ok (Some dir)
                              | _ -> Error Unsupported_invocation)
                        in
                        (match cd_path with
                         | Error e -> Error e
                         | Ok workdir ->
                             Ok (trim_end_newlines body, workdir))))))

(* Compatibility helper: heredoc body of an anchored invocation. *)
let extract_heredoc_body script =
  match extract_apply_patch_from_shell Unix_shell script with
  | Ok (body, _) -> Some body
  | Error _ -> None

let maybe_parse_apply_patch argv =
  let body_and_workdir =
    match argv with
    | [ body ] when Result.is_ok (parse_patch body) ->
        `Implicit
    | [ cmd; body ] when List.mem cmd apply_patch_commands ->
        `Body (body, None)
    | _ -> (
        match parse_shell_script argv with
        | None -> `Not
        | Some (shell, script) ->
            if Result.is_ok (parse_patch script) then `Implicit
            else
              match extract_apply_patch_from_shell shell script with
              | Ok (body, workdir) -> `Body (body, workdir)
              | Error Command_did_not_start_with_apply_patch -> `Not
              | Error Unsupported_invocation ->
                  `Patch_error
                    (Invalid_patch "Unsupported apply_patch invocation.")
              | Error e -> `Shell_error e)
  in
  match body_and_workdir with
  | `Implicit -> Implicit_patch_invocation
  | `Not -> Not_apply_patch
  | `Patch_error e -> Patch_parse_error e
  | `Shell_error e -> Shell_parse_error e
  | `Body (body, workdir) -> (
      match parse_patch body with
      | Ok args -> Body { args; workdir }
      | Error e -> Patch_parse_error e)

(* checked_patch_cwd / checked_directory / checked_parent:
   canonicalize, require a searchable directory, reject ambiguous
   .. through symlinks. *)
let canonicalize path =
  try Ok (Unix.realpath path)
  with e -> Error e

let checked_directory path =
  let path = if path = "" then "." else path in
  let context = Printf.sprintf "Cannot change directory to %s" path in
  match canonicalize path with
  | Error e -> Error (Io_error { context; message = io_error_string e })
  | Ok resolved ->
      (* looking up a child checks directory + search permission *)
      let child = Filename.concat resolved ".codex-cd-check" in
      let child_ok =
        try
          ignore (Unix.lstat child);
          true
        with
        | Unix.Unix_error (Unix.ENOENT, _, _) -> true
        | e ->
            ignore e;
            false
      in
      if child_ok && is_directory resolved then Ok (path, resolved)
      else
        Error
          (Io_error
             {
               context;
               message =
                 (if is_directory resolved then
                    "Permission denied (os error 13)"
                  else "Not a directory (os error 20)");
             })

let checked_parent dir physical =
  let parent = Filename.dirname dir in
  let physical_parent = Filename.dirname physical in
  if dir <> physical then
    match canonicalize parent with
    | Ok resolved when resolved <> physical_parent ->
        Error
          (Parse_error
             (Invalid_patch
                (Printf.sprintf
                   "Ambiguous parent of %s. Retry with an absolute path." dir)))
    | _ -> Ok (parent, physical_parent)
  else Ok (parent, physical_parent)

(* directories a lexical join would erase at each .. step *)
let parent_steps cwd path =
  let parts = String.split_on_char '/' path in
  let rec go prefix acc = function
    | [] -> List.rev acc
    | ".." :: rest ->
        (* the directory a lexical join would erase, without a
           trailing slash: check_patch_parents compares it
           against the effective cwd verbatim, and a slash
           there silently disabled the Ambiguous rejection *)
        let erased =
          if prefix = "" then cwd
          else
            resolve_path cwd
              (String.sub prefix 0 (String.length prefix - 1))
        in
        go (prefix ^ "../") (erased :: acc) rest
    | part :: rest -> go (prefix ^ part ^ "/") acc rest
  in
  go "" [] parts

let checked_patch_cwd cwd workdir =
  match checked_directory cwd with
  | Error e -> Error e
  | Ok (start, physical_start) -> (
      match workdir with
      | None -> Ok (start, physical_start)
      | Some cd ->
          let rec check_steps = function
            | [] -> checked_directory (resolve_path cwd cd)
            | dir :: rest -> (
                match checked_directory dir with
                | Error e -> Error e
                | Ok (dir, physical) -> (
                    match checked_parent dir physical with
                    | Error e -> Error e
                    | Ok _ -> check_steps rest))
          in
          check_steps (parent_steps cwd cd))

let check_patch_parents (args : apply_patch_args) cwd physical_cwd =
  if cwd = physical_cwd then Ok ()
  else begin
    let parents = ref [] in
    List.iter
      (fun hunk ->
        let source, destination =
          match hunk with
          | Add_file { path; _ } | Delete_file { path } -> (path, None)
          | Update_file { path; move_path; _ } -> (path, move_path)
        in
        List.iter
          (fun path ->
            let contains_dotdot =
              let rec find i =
                i + 1 < String.length path
                && (String.sub path i 2 = ".." || find (i + 1))
              in
              find 0
            in
            if
              contains_dotdot
              && resolve_path cwd path <> resolve_path physical_cwd path
            then parents := parent_steps cwd path @ !parents)
          (source :: Option.to_list destination))
      args.hunks;
    let rec walk dir physical =
      if dir <> physical && List.mem dir !parents then
        match checked_parent dir physical with
        | Error e -> Error e
        | Ok (parent, physical_parent) -> walk parent physical_parent
      else Ok ()
    in
    walk cwd physical_cwd
  end

let maybe_parse_apply_patch_verified argv cwd =
  match maybe_parse_apply_patch argv with
  | Body { args; workdir } -> (
      match checked_patch_cwd cwd workdir with
      | Error e -> Verified_correctness_error e
      | Ok (effective_cwd, physical_cwd) -> (
          (* effective cwd for resolution is the joined path;
             checked_patch_cwd returns it as [start] *)
          let effective_cwd =
            match workdir with
            | Some cd -> resolve_path cwd cd
            | None -> effective_cwd
          in
          match check_patch_parents args effective_cwd physical_cwd with
          | Error e -> Verified_correctness_error e
          | Ok () -> (
              match verify_apply_patch_args args effective_cwd with
              | Ok action -> Verified_body action
              | Error e -> Verified_correctness_error e)))
  | Implicit_patch_invocation ->
      Verified_correctness_error Implicit_invocation
  | Shell_parse_error e -> Verified_shell_parse_error e
  | Patch_parse_error e -> Verified_correctness_error (Parse_error e)
  | Not_apply_patch -> Verified_not_apply_patch
