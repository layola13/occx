(* Direct bash CST producer for shell-snapshot literal
   checking (tools line, unit-test round 8).

   Upstream shell_snapshot_literals walks a tree-sitter-bash
   CST obtained from try_parse_shell; occx bound no grammar,
   so prepare_snapshot_credentials could only reject (the
   literal sweep had no tree).  This module is the direct
   lowering of that seam, in the same style as the direct
   parse_command / PowerShell lowerings: it produces the
   tree-sitter-bash shaped node tree (Codex_tree_sitter.node)
   that Codex_shell_snapshot_literals and the tied-array
   capture decoder consume -- program / command (name and
   argument fields) / declaration_command /
   variable_assignment (name and value fields) / array /
   concatenation / word / string / string_content /
   raw_string / ansi_c_string / expansion /
   simple_expansion / command_substitution /
   process_substitution / arithmetic_expansion /
   heredoc_redirect (heredoc_start, heredoc_body,
   heredoc_content) / function_definition /
   compound_statement / subshell / list / pipeline /
   redirected_statement / file_redirect / comment, with
   anonymous operator children where the walk reads them
   (<<-).

   Fail-closed discipline: this parser never drops a literal
   fragment.  Every maximal literal run becomes a word /
   string_content / raw_string leaf somewhere in the tree,
   unknown constructs degrade to generic containers over
   their word leaves, and unterminated quotes or heredocs
   mark the root has_error (which the tied-array decoder
   rejects) while still yielding their fragments to the
   literal sweep.  A credential reconstructed by shell
   quoting therefore stays visible to
   prepare_snapshot_credentials instead of slipping past a
   missing grammar. *)

module Ts = Codex_tree_sitter

type builder = {
  kind : string;
  named : bool;
  field_name : string option;
  start_byte : int;
  mutable end_byte : int;
  mutable children_rev : builder list;
  mutable has_error : bool;
}

let make ?(named = true) ?field_name ~kind ~start_byte ~end_byte children =
  { kind; named; field_name; start_byte; end_byte;
    children_rev = List.rev children; has_error = false }

let leaf ?field_name kind start_byte end_byte =
  make ?field_name ~kind ~start_byte ~end_byte []

let anon kind start_byte end_byte =
  make ~named:false ~kind ~start_byte ~end_byte []

let add parent child = parent.children_rev <- child :: parent.children_rev

let rec freeze b =
  let children = List.map freeze (List.rev b.children_rev) in
  let has_error =
    b.has_error || List.exists (fun c -> c.Ts.has_error) children
  in
  Ts.make_node ~named:b.named ?field_name:b.field_name ~has_error
    ~kind:b.kind ~start_byte:b.start_byte ~end_byte:b.end_byte children

type parser = {
  src : string;
  len : int;
  mutable pos : int;
  mutable heredocs : (string * bool * builder) list;
  (* pending heredocs in order: delimiter, strip tabs,
     redirect builder awaiting its body child *)
}

let peek p = if p.pos < p.len then Some p.src.[p.pos] else None

let peek_at p off =
  if p.pos + off < p.len then Some p.src.[p.pos + off] else None

let starts_with_at p off prefix =
  let n = String.length prefix in
  p.pos + off + n <= p.len
  && String.sub p.src (p.pos + off) n = prefix

let starts_with p prefix = starts_with_at p 0 prefix

let is_blank = function ' ' | '\t' | '\r' -> true | _ -> false

let is_name_start c =
  (c >= 'A' && c <= 'Z') || (c >= 'a' && c <= 'z') || c = '_'

let is_name_char c = is_name_start c || (c >= '0' && c <= '9')

(* blanks and line continuations between tokens *)
let skip_blanks p =
  let rec go () =
    match peek p with
    | Some c when is_blank c ->
        p.pos <- p.pos + 1;
        go ()
    | Some '\\' when peek_at p 1 = Some '\n' ->
        p.pos <- p.pos + 2;
        go ()
    | _ -> ()
  in
  go ()

let at_comment p = peek p = Some '#'

let parse_comment p =
  let start = p.pos in
  while p.pos < p.len && p.src.[p.pos] <> '\n' do
    p.pos <- p.pos + 1
  done;
  leaf "comment" start p.pos

let keyword_at p word =
  starts_with p word
  &&
  match peek_at p (String.length word) with
  | None -> true
  | Some c ->
      is_blank c || c = '\n' || c = ';' || c = '&' || c = '|'
      || c = '(' || c = ')' || c = '<' || c = '>'

let declaration_names =
  [ "declare"; "typeset"; "local"; "export"; "readonly" ]

(* assignment lookahead: NAME, NAME[subscript], then = or
   += ; returns the offset just past the operator *)
let assignment_operator_at p =
  let i = ref p.pos in
  if !i < p.len && is_name_start p.src.[!i] then begin
    while !i < p.len && is_name_char p.src.[!i] do
      incr i
    done;
    if !i < p.len && p.src.[!i] = '[' then begin
      let depth = ref 0 in
      let rec scan () =
        if !i < p.len then begin
          (match p.src.[!i] with
          | '[' -> incr depth
          | ']' -> decr depth
          | _ -> ());
          incr i;
          if !depth > 0 then scan ()
        end
      in
      scan ()
    end;
    if !i < p.len && p.src.[!i] = '+' then incr i;
    if !i < p.len && p.src.[!i] = '=' then Some (!i + 1) else None
  end
  else None

(* ---- word parts ---- *)

let parse_raw_string p =
  (* at opening quote *)
  let start = p.pos in
  p.pos <- p.pos + 1;
  let rec go () =
    if p.pos >= p.len then false
    else if p.src.[p.pos] = '\'' then begin
      p.pos <- p.pos + 1;
      true
    end
    else begin
      p.pos <- p.pos + 1;
      go ()
    end
  in
  let closed = go () in
  let node = leaf "raw_string" start p.pos in
  if not closed then node.has_error <- true;
  node

let parse_ansi_c_string p =
  (* at $' *)
  let start = p.pos in
  p.pos <- p.pos + 2;
  let rec go () =
    if p.pos >= p.len then false
    else
      match p.src.[p.pos] with
      | '\\' -> p.pos <- min p.len (p.pos + 2); go ()
      | '\'' -> p.pos <- p.pos + 1; true
      | _ -> p.pos <- p.pos + 1; go ()
  in
  let closed = go () in
  let node = leaf "ansi_c_string" start p.pos in
  if not closed then node.has_error <- true;
  node

let rec parse_word p = parse_word_parts p None

(* A word: adjacent parts.  One part stays bare, several
   become a concatenation, exactly the shapes
   literal_word_bytes decodes.  [field_name] is attached to
   the resulting node. *)
and parse_word_parts p field_name =
  let start = p.pos in
  let parts = ref [] in
  let rec go () =
    if starts_with p "\\\n" then begin
      p.pos <- p.pos + 2;
      go ()
    end
    else
      match peek p with
      | None -> ()
      | Some c ->
          if
            is_blank c || c = '\n' || c = ';' || c = '&' || c = '|'
            || c = '<' || c = '>' || c = '(' || c = ')'
          then ()
          else begin
            let before = p.pos in
            (match parse_word_part p with
            | Some part -> parts := part :: !parts
            | None -> ());
            if p.pos = before then p.pos <- p.pos + 1;
            go ()
          end
  in
  go ();
  match List.rev !parts with
  | [] -> leaf ?field_name "word" start p.pos
  | [ single ] -> { single with field_name }
  | many ->
      make ?field_name ~kind:"concatenation" ~start_byte:start
        ~end_byte:p.pos many

and parse_word_part p =
  match peek p with
  | Some '\'' -> Some (parse_raw_string p)
  | Some '"' -> Some (parse_string p)
  | Some '$' -> (
      match peek_at p 1 with
      | Some '\'' -> Some (parse_ansi_c_string p)
      | Some '"' -> Some (parse_dollar_string p)
      | Some '{' -> Some (parse_expansion p)
      | Some '(' ->
          if peek_at p 2 = Some '(' then Some (parse_arithmetic p)
          else Some (parse_command_substitution p)
      | Some c when is_name_start c -> Some (parse_simple_expansion p)
      | Some
          ( '@' | '*' | '#' | '?' | '-' | '$' | '!' | '0' | '1' | '2'
          | '3' | '4' | '5' | '6' | '7' | '8' | '9' ) ->
          Some (parse_simple_expansion p)
      | _ -> Some (parse_plain_run p))
  | Some '`' -> Some (parse_backtick p)
  | Some '<' when peek_at p 1 = Some '(' ->
      Some (parse_process_substitution p)
  | Some '>' when peek_at p 1 = Some '(' ->
      Some (parse_process_substitution p)
  | Some _ -> Some (parse_plain_run p)
  | None -> None

(* plain literal run: escapes and continuations stay in the
   text for shlex decoding downstream *)
and parse_plain_run p =
  let start = p.pos in
  let rec go () =
    match peek p with
    | None -> ()
    | Some c ->
        if
          is_blank c || c = '\n' || c = ';' || c = '&' || c = '|'
          || c = '<' || c = '>' || c = '(' || c = ')' || c = '\''
          || c = '"' || c = '`'
        then ()
        else if c = '$' then begin
          match peek_at p 1 with
          | Some ('\'' | '"' | '{' | '(') -> ()
          | Some c2 when is_name_start c2 -> ()
          | Some
              ( '@' | '*' | '#' | '?' | '-' | '$' | '!' | '0' | '1'
              | '2' | '3' | '4' | '5' | '6' | '7' | '8' | '9' ) ->
              ()
          | _ ->
              p.pos <- p.pos + 1;
              go ()
        end
        else if c = '\\' then begin
          p.pos <- min p.len (p.pos + 2);
          go ()
        end
        else begin
          p.pos <- p.pos + 1;
          go ()
        end
  in
  go ();
  if p.pos = start then p.pos <- min p.len (p.pos + 1);
  let text = String.sub p.src start (p.pos - start) in
  let kind =
    if
      String.length text > 0
      && String.for_all (fun c -> c >= '0' && c <= '9') text
    then "number"
    else "word"
  in
  leaf kind start p.pos

and parse_simple_expansion p =
  let start = p.pos in
  p.pos <- p.pos + 1;
  let name_start = p.pos in
  (match peek p with
  | Some c when is_name_start c ->
      while p.pos < p.len && is_name_char p.src.[p.pos] do
        p.pos <- p.pos + 1
      done
  | Some _ -> p.pos <- p.pos + 1
  | None -> ());
  let name = leaf "variable_name" name_start p.pos in
  make ~kind:"simple_expansion" ~start_byte:start ~end_byte:p.pos [ name ]

(* ${...}: literal runs, quoted parts and nested expansions
   become children so fragments next to an expansion stay
   visible; operators ride inside the literal runs. *)
and parse_expansion p =
  let start = p.pos in
  p.pos <- p.pos + 2;
  let children = ref [] in
  let depth = ref 1 in
  let run_start = ref p.pos in
  let flush_run upto =
    if upto > !run_start then
      children := leaf "word" !run_start upto :: !children
  in
  let rec go () =
    if p.pos >= p.len then ()
    else
      match p.src.[p.pos] with
      | '}' ->
          decr depth;
          if !depth = 0 then begin
            flush_run p.pos;
            p.pos <- p.pos + 1
          end
          else begin
            p.pos <- p.pos + 1;
            go ()
          end
      | '\'' ->
          flush_run p.pos;
          children := parse_raw_string p :: !children;
          run_start := p.pos;
          go ()
      | '"' ->
          flush_run p.pos;
          children := parse_string p :: !children;
          run_start := p.pos;
          go ()
      | '`' ->
          flush_run p.pos;
          children := parse_backtick p :: !children;
          run_start := p.pos;
          go ()
      | '$' -> (
          match peek_at p 1 with
          | Some '{' ->
              flush_run p.pos;
              incr depth;
              (* nested expansion as its own node *)
              decr depth;
              children := parse_expansion p :: !children;
              run_start := p.pos;
              go ()
          | Some '(' ->
              flush_run p.pos;
              children :=
                (if peek_at p 2 = Some '(' then parse_arithmetic p
                 else parse_command_substitution p)
                :: !children;
              run_start := p.pos;
              go ()
          | Some '\'' ->
              flush_run p.pos;
              children := parse_ansi_c_string p :: !children;
              run_start := p.pos;
              go ()
          | _ ->
              p.pos <- p.pos + 1;
              go ())
      | '\\' ->
          p.pos <- min p.len (p.pos + 2);
          go ()
      | _ ->
          p.pos <- p.pos + 1;
          go ()
  in
  go ();
  if !depth <> 0 then flush_run p.pos;
  let node =
    make ~kind:"expansion" ~start_byte:start ~end_byte:p.pos
      (List.rev !children)
  in
  if !depth <> 0 then node.has_error <- true;
  node

(* $((...)): fragments as word leaves *)
and parse_arithmetic p =
  let start = p.pos in
  p.pos <- p.pos + 3;
  let children = ref [] in
  let depth = ref 2 in
  let run_start = ref p.pos in
  let flush upto =
    if upto > !run_start then
      children := leaf "word" !run_start upto :: !children
  in
  let rec go () =
    if p.pos >= p.len then ()
    else
      match p.src.[p.pos] with
      | '(' ->
          incr depth;
          p.pos <- p.pos + 1;
          go ()
      | ')' ->
          decr depth;
          if !depth = 0 then begin
            flush (p.pos - 1);
            p.pos <- p.pos + 1
          end
          else begin
            p.pos <- p.pos + 1;
            go ()
          end
      | '\'' | '"' ->
          flush p.pos;
          children :=
            (if p.src.[p.pos] = '\'' then parse_raw_string p
             else parse_string p)
            :: !children;
          run_start := p.pos;
          go ()
      | '$' when peek_at p 1 = Some '{' ->
          flush p.pos;
          children := parse_expansion p :: !children;
          run_start := p.pos;
          go ()
      | _ ->
          p.pos <- p.pos + 1;
          go ()
  in
  go ();
  let node =
    make ~kind:"arithmetic_expansion" ~start_byte:start ~end_byte:p.pos
      (List.rev !children)
  in
  if !depth <> 0 then node.has_error <- true;
  node

and parse_backtick p =
  let start = p.pos in
  p.pos <- p.pos + 1;
  let rec go () =
    if p.pos >= p.len then false
    else
      match p.src.[p.pos] with
      | '\\' -> p.pos <- min p.len (p.pos + 2); go ()
      | '`' -> p.pos <- p.pos + 1; true
      | _ -> p.pos <- p.pos + 1; go ()
  in
  let closed = go () in
  let node = leaf "command_substitution" start p.pos in
  if not closed then node.has_error <- true;
  node

and parse_string p =
  (* at opening quote, or at dollar-quote *)
  if starts_with p "$\"" then p.pos <- p.pos + 1;
  let start = p.pos in
  p.pos <- p.pos + 1;
  let children = ref [] in
  let content_start = ref p.pos in
  let flush upto =
    if upto > !content_start then
      children := leaf "string_content" !content_start upto :: !children
  in
  let rec go () =
    if p.pos >= p.len then false
    else
      match p.src.[p.pos] with
      | '"' ->
          flush p.pos;
          p.pos <- p.pos + 1;
          true
      | '\\' -> p.pos <- min p.len (p.pos + 2); go ()
      | '`' ->
          flush p.pos;
          children := parse_backtick p :: !children;
          content_start := p.pos;
          go ()
      | '$' -> (
          match peek_at p 1 with
          | Some '{' ->
              flush p.pos;
              children := parse_expansion p :: !children;
              content_start := p.pos;
              go ()
          | Some '(' ->
              flush p.pos;
              children :=
                (if peek_at p 2 = Some '(' then parse_arithmetic p
                 else parse_command_substitution p)
                :: !children;
              content_start := p.pos;
              go ()
          | Some c when is_name_start c ->
              flush p.pos;
              children := parse_simple_expansion p :: !children;
              content_start := p.pos;
              go ()
          | Some
              ( '@' | '*' | '#' | '?' | '-' | '$' | '!' | '0' | '1'
              | '2' | '3' | '4' | '5' | '6' | '7' | '8' | '9' ) ->
              flush p.pos;
              children := parse_simple_expansion p :: !children;
              content_start := p.pos;
              go ()
          | _ ->
              p.pos <- p.pos + 1;
              go ())
      | _ ->
          p.pos <- p.pos + 1;
          go ()
  in
  let closed = go () in
  if not closed then flush p.pos;
  let node =
    make ~kind:"string" ~start_byte:start ~end_byte:p.pos
      (List.rev !children)
  in
  if not closed then node.has_error <- true;
  node

(* dollar-quoted string: anonymous dollar sibling plus the
   string, so the zsh literal decoder can reattach the
   dollar that zsh keeps and bash drops *)
and parse_dollar_string p =
  let start = p.pos in
  p.pos <- p.pos + 1;
  let string = parse_string p in
  make ~kind:"concatenation" ~start_byte:start ~end_byte:p.pos
    [ anon "$" start (start + 1); string ]

and parse_program p =
  let start = p.pos in
  let children = parse_statements p [] in
  make ~kind:"program" ~start_byte:start ~end_byte:p.pos children

(* statement list until EOF, a closing paren/brace at this
   level, or one of [terminators] keywords at statement
   start (not consumed) *)
and parse_statements p terminators =
  let acc = ref [] in
  let rec go () =
    skip_separators p acc;
    if p.pos >= p.len then ()
    else if peek p = Some ')' || peek p = Some '}' then ()
    else if starts_with p ";;" || starts_with p ";&" then ()
    else if
      List.exists (fun kw -> keyword_at p kw) terminators
    then ()
    else begin
      let before = p.pos in
      (match parse_statement p with
      | Some node -> acc := node :: !acc
      | None -> ());
      if p.pos = before then begin
        (* never stall, never drop: one char as a word leaf *)
        acc := leaf "word" p.pos (p.pos + 1) :: !acc;
        p.pos <- p.pos + 1
      end;
      go ()
    end
  in
  go ();
  List.rev !acc

(* separators: blanks, newlines (heredoc bodies attach
   here), ; & and comments *)
and skip_separators p acc =
  let rec go () =
    skip_blanks p;
    match peek p with
    | Some '\n' ->
        p.pos <- p.pos + 1;
        drain_heredocs p;
        go ()
    | Some ';' | Some '&' ->
        (* ;; and ;& belong to case handling: stop there *)
        if starts_with p ";;" || starts_with p ";&" then ()
        else begin
          p.pos <- p.pos + 1;
          go ()
        end
    | Some '#' ->
        acc := parse_comment p :: !acc;
        go ()
    | _ -> ()
  in
  go ()

and drain_heredocs p =
  let pending = p.heredocs in
  p.heredocs <- [];
  List.iter (fun (delim, strip, redirect) -> parse_heredoc_body p delim strip redirect) pending

and parse_heredoc_body p delim strip redirect =
  let body_start = p.pos in
  let children = ref [] in
  let content_start = ref p.pos in
  let flush upto =
    if upto > !content_start then
      children :=
        leaf "heredoc_content" !content_start upto :: !children
  in
  let line_is_delim line =
    let line =
      if strip then
        let i = ref 0 in
        while !i < String.length line && line.[!i] = '\t' do
          incr i
        done;
        String.sub line !i (String.length line - !i)
      else line
    in
    line = delim
  in
  let rec go () =
    if p.pos >= p.len then p.pos
    else begin
      (* expansions inside the body are children; the walk
         emits the static segments between them *)
      match p.src.[p.pos] with
      | '$' when peek_at p 1 = Some '{' ->
          flush p.pos;
          children := parse_expansion p :: !children;
          content_start := p.pos;
          go ()
      | '$' when peek_at p 1 = Some '(' ->
          flush p.pos;
          children :=
            (if peek_at p 2 = Some '(' then parse_arithmetic p
             else parse_command_substitution p)
            :: !children;
          content_start := p.pos;
          go ()
      | '`' ->
          flush p.pos;
          children := parse_backtick p :: !children;
          content_start := p.pos;
          go ()
      | '\\' ->
          p.pos <- min p.len (p.pos + 2);
          go ()
      | '\n' ->
          (* check whether the next line is the delimiter *)
          let line_start = p.pos + 1 in
          let line_end = ref line_start in
          while !line_end < p.len && p.src.[!line_end] <> '\n' do
            incr line_end
          done;
          let line =
            String.sub p.src line_start (!line_end - line_start)
          in
          if line_is_delim line then begin
            p.pos <- p.pos + 1;
            flush p.pos;
            p.pos <- !line_end;
            if p.pos < p.len then p.pos <- p.pos + 1;
            body_start
          end
          else begin
            p.pos <- p.pos + 1;
            go ()
          end
      | _ ->
          p.pos <- p.pos + 1;
          go ()
    end
  in
  (* delimiter on the very first line: empty body *)
  let first_end = ref p.pos in
  while !first_end < p.len && p.src.[!first_end] <> '\n' do
    incr first_end
  done;
  let body_end =
    if line_is_delim (String.sub p.src p.pos (!first_end - p.pos)) then begin
      p.pos <- !first_end;
      if p.pos < p.len then p.pos <- p.pos + 1;
      body_start
    end
    else begin
      ignore (go ());
      if p.pos >= p.len then begin
        flush p.pos;
        redirect.has_error <- true
      end;
      (* body runs to the start of the delimiter line,
         which go() consumed; recompute from children *)
      p.pos
    end
  in
  ignore body_end;
  let body =
    make ~kind:"heredoc_body" ~start_byte:body_start
      ~end_byte:(max body_start (p.pos)) (List.rev !children)
  in
  (* the walk emits segments up to heredoc_body end_byte;
     the delimiter line itself is not body text, so trim
     the end back over it when present *)
  let body =
    let text_len = p.pos - body_start in
    let delim_line = delim ^ "\n" in
    if
      text_len >= String.length delim_line
      && String.sub p.src (p.pos - String.length delim_line)
           (String.length delim_line)
         = delim_line
    then { body with end_byte = p.pos - String.length delim_line }
    else if
      text_len >= String.length delim
      && String.sub p.src (p.pos - String.length delim)
           (String.length delim)
         = delim
    then { body with end_byte = p.pos - String.length delim }
    else body
  in
  add redirect body;
  redirect.end_byte <- p.pos

and parse_statement p =
  skip_blanks p;
  match peek p with
  | None -> None
  | Some '#' -> Some (parse_comment p)
  | Some _ ->
      let first = parse_pipeline p in
      (* list operators *)
      let rec chain left =
        skip_blanks p;
        if starts_with p "&&" || starts_with p "||" then begin
          let op_start = p.pos in
          p.pos <- p.pos + 2;
          skip_blanks p;
          if peek p = Some '\n' then begin
            p.pos <- p.pos + 1;
            drain_heredocs p
          end;
          match parse_pipeline p with
          | Some right ->
              chain
                (make ~kind:"list" ~start_byte:left.start_byte
                   ~end_byte:right.end_byte
                   [ left; anon "&&" op_start (op_start + 2); right ])
          | None -> Some left
        end
        else Some left
      in
      (match first with None -> None | Some node -> chain node)

and parse_pipeline p =
  skip_blanks p;
  let negated =
    if peek p = Some '!' && (match peek_at p 1 with Some c -> is_blank c | None -> false)
    then begin
      p.pos <- p.pos + 1;
      skip_blanks p;
      true
    end
    else false
  in
  match parse_command p with
  | None -> None
  | Some first ->
      let first =
        if negated then
          make ~kind:"negated_command" ~start_byte:first.start_byte
            ~end_byte:first.end_byte [ first ]
        else first
      in
      let rec chain left =
        skip_blanks p;
        if
          peek p = Some '|'
          && peek_at p 1 <> Some '|'
        then begin
          let op_start = p.pos in
          p.pos <- p.pos + 1;
          if peek p = Some '&' then p.pos <- p.pos + 1;
          skip_blanks p;
          if peek p = Some '\n' then begin
            p.pos <- p.pos + 1;
            drain_heredocs p
          end;
          match parse_command p with
          | Some right ->
              chain
                (make ~kind:"pipeline" ~start_byte:left.start_byte
                   ~end_byte:right.end_byte
                   [ left; anon "|" op_start (op_start + 1); right ])
          | None -> Some left
        end
        else Some left
      in
      chain first

and parse_command p =
  skip_blanks p;
  let start = p.pos in
  match peek p with
  | None -> None
  | Some '\n' | Some ';' | Some '&' | Some '|' | Some ')' | Some '}' ->
      None
  | Some '{' when (match peek_at p 1 with Some c -> is_blank c || c = '\n' || c = ';' | None -> true) ->
      p.pos <- p.pos + 1;
      let children = parse_statements p [] in
      if peek p = Some '}' then p.pos <- p.pos + 1;
      Some
        (make ~kind:"compound_statement" ~start_byte:start
           ~end_byte:p.pos children)
  | Some '(' ->
      p.pos <- p.pos + 1;
      let children = parse_statements p [] in
      if peek p = Some ')' then p.pos <- p.pos + 1;
      Some
        (make ~kind:"subshell" ~start_byte:start ~end_byte:p.pos
           children)
  | Some _ ->
      if keyword_at p "if" then Some (parse_if p)
      else if keyword_at p "for" || keyword_at p "select" then
        Some (parse_for p)
      else if keyword_at p "while" || keyword_at p "until" then
        Some (parse_while p)
      else if keyword_at p "case" then Some (parse_case p)
      else if keyword_at p "function" then Some (parse_function_keyword p)
      else if starts_with p "[[" then Some (parse_test_command p)
      else if starts_with p "((" then
        Some (parse_arithmetic_command p)
      else
        (match function_definition_ahead p with
        | Some _ -> Some (parse_function_definition p)
        | None -> parse_simple_command p)

and parse_if p =
  let start = p.pos in
  p.pos <- p.pos + 2;
  let children = ref [] in
  let rec branches () =
    children := !children @ parse_statements p [ "then" ];
    if keyword_at p "then" then begin
      p.pos <- p.pos + 4;
      children :=
        !children @ parse_statements p [ "elif"; "else"; "fi" ];
      if keyword_at p "elif" then begin
        p.pos <- p.pos + 4;
        branches ()
      end
      else if keyword_at p "else" then begin
        p.pos <- p.pos + 4;
        children := !children @ parse_statements p [ "fi" ]
      end
    end
  in
  branches ();
  if keyword_at p "fi" then p.pos <- p.pos + 2;
  make ~kind:"if_statement" ~start_byte:start ~end_byte:p.pos !children

and parse_for p =
  let start = p.pos in
  let kw = if keyword_at p "select" then 6 else 3 in
  p.pos <- p.pos + kw;
  skip_blanks p;
  let children = ref [] in
  if starts_with p "((" then
    children := parse_arithmetic_command p :: !children
  else begin
    (* loop variable and optional in-list words *)
    let rec words () =
      skip_blanks p;
      match peek p with
      | None | Some '\n' | Some ';' | Some '&' -> ()
      | Some '#' -> ()
      | Some _ ->
          if keyword_at p "do" then ()
          else begin
            children := parse_word p :: !children;
            words ()
          end
    in
    words ()
  end;
  let acc = ref [] in
  skip_separators p acc;
  children := !children @ List.rev !acc;
  if keyword_at p "do" then begin
    p.pos <- p.pos + 2;
    children := !children @ parse_statements p [ "done" ];
    if keyword_at p "done" then p.pos <- p.pos + 4
  end;
  make ~kind:"for_statement" ~start_byte:start ~end_byte:p.pos
    (List.rev !children)

and parse_while p =
  let start = p.pos in
  p.pos <- p.pos + (if keyword_at p "until" then 5 else 5);
  let children = ref (parse_statements p [ "do" ]) in
  if keyword_at p "do" then begin
    p.pos <- p.pos + 2;
    children := !children @ parse_statements p [ "done" ];
    if keyword_at p "done" then p.pos <- p.pos + 4
  end;
  make ~kind:"while_statement" ~start_byte:start ~end_byte:p.pos
    !children

and parse_case p =
  let start = p.pos in
  p.pos <- p.pos + 4;
  skip_blanks p;
  let children = ref [] in
  (match peek p with
  | Some _ when not (keyword_at p "in") ->
      children := parse_word p :: !children
  | _ -> ());
  skip_blanks p;
  if keyword_at p "in" then p.pos <- p.pos + 2;
  let rec items () =
    let acc = ref [] in
    skip_separators p acc;
    children := !children @ List.rev !acc;
    skip_blanks p;
    if p.pos >= p.len || keyword_at p "esac" then ()
    else begin
      if peek p = Some '(' then p.pos <- p.pos + 1;
      (* pattern words up to ) *)
      let rec patterns () =
        skip_blanks p;
        match peek p with
        | None | Some ')' -> ()
        | Some '|' ->
            p.pos <- p.pos + 1;
            patterns ()
        | Some _ ->
            children := parse_word p :: !children;
            patterns ()
      in
      patterns ();
      if peek p = Some ')' then p.pos <- p.pos + 1;
      children := !children @ parse_statements p [ "esac" ];
      (* case terminators *)
      skip_blanks p;
      if starts_with p ";;&" then p.pos <- p.pos + 3
      else if starts_with p ";;" || starts_with p ";&" then
        p.pos <- p.pos + 2;
      items ()
    end
  in
  items ();
  if keyword_at p "esac" then p.pos <- p.pos + 4;
  make ~kind:"case_statement" ~start_byte:start ~end_byte:p.pos
    !children

and parse_test_command p =
  let start = p.pos in
  p.pos <- p.pos + 2;
  let children = ref [] in
  let rec go () =
    skip_blanks p;
    if starts_with p "]]" then p.pos <- p.pos + 2
    else
      match peek p with
      | None -> ()
      | Some '\n' ->
          p.pos <- p.pos + 1;
          drain_heredocs p;
          go ()
      | Some '(' | Some ')' ->
          p.pos <- p.pos + 1;
          go ()
      | Some _ ->
          let before = p.pos in
          children := parse_word p :: !children;
          if p.pos = before then p.pos <- p.pos + 1;
          go ()
  in
  go ();
  make ~kind:"test_command" ~start_byte:start ~end_byte:p.pos
    (List.rev !children)

and parse_arithmetic_command p =
  let start = p.pos in
  (* reuse the expansion scanner over ((...)) by faking the
     leading dollar offset in ranges only *)
  let node = parse_arithmetic_at p in
  { node with kind = "arithmetic_command"; start_byte = start }

and parse_arithmetic_at p =
  (* at (( *)
  let start = p.pos in
  p.pos <- p.pos + 2;
  let children = ref [] in
  let depth = ref 2 in
  let run_start = ref p.pos in
  let flush upto =
    if upto > !run_start then
      children := leaf "word" !run_start upto :: !children
  in
  let rec go () =
    if p.pos >= p.len then ()
    else
      match p.src.[p.pos] with
      | '(' -> incr depth; p.pos <- p.pos + 1; go ()
      | ')' ->
          decr depth;
          if !depth = 0 then begin
            flush (p.pos - 1);
            p.pos <- p.pos + 1
          end
          else begin
            p.pos <- p.pos + 1;
            go ()
          end
      | '\'' | '"' ->
          flush p.pos;
          children :=
            (if p.src.[p.pos] = '\'' then parse_raw_string p
             else parse_string p)
            :: !children;
          run_start := p.pos;
          go ()
      | '$' when peek_at p 1 = Some '{' ->
          flush p.pos;
          children := parse_expansion p :: !children;
          run_start := p.pos;
          go ()
      | _ -> p.pos <- p.pos + 1; go ()
  in
  go ();
  make ~kind:"arithmetic_expansion" ~start_byte:start ~end_byte:p.pos
    (List.rev !children)

and function_definition_ahead p =
  (* NAME blanks? ( blanks? ) *)
  let i = ref p.pos in
  if !i < p.len && (is_name_start p.src.[!i] || p.src.[!i] = ':') then begin
    while
      !i < p.len
      && (is_name_char p.src.[!i] || p.src.[!i] = ':' || p.src.[!i] = '-'
         || p.src.[!i] = '.')
    do
      incr i
    done;
    let name_end = !i in
    while !i < p.len && is_blank p.src.[!i] do
      incr i
    done;
    if !i + 1 < p.len && p.src.[!i] = '(' && p.src.[!i + 1] = ')' then
      Some name_end
    else None
  end
  else None

and parse_function_definition p =
  let start = p.pos in
  let name_end =
    match function_definition_ahead p with
    | Some e -> e
    | None -> p.pos
  in
  let name = leaf "word" start name_end in
  p.pos <- name_end;
  skip_blanks p;
  p.pos <- p.pos + 2;
  skip_blanks p;
  if peek p = Some '\n' then begin
    p.pos <- p.pos + 1;
    drain_heredocs p;
    skip_blanks p
  end;
  let body =
    match parse_command p with
    | Some node -> [ node ]
    | None -> []
  in
  make ~kind:"function_definition" ~start_byte:start ~end_byte:p.pos
    (name :: body)

and parse_function_keyword p =
  let start = p.pos in
  p.pos <- p.pos + 8;
  skip_blanks p;
  let name_start = p.pos in
  while
    p.pos < p.len
    && (is_name_char p.src.[p.pos] || p.src.[p.pos] = ':'
       || p.src.[p.pos] = '-' || p.src.[p.pos] = '.')
  do
    p.pos <- p.pos + 1
  done;
  let name = leaf "word" name_start p.pos in
  skip_blanks p;
  if starts_with p "()" then p.pos <- p.pos + 2;
  skip_blanks p;
  if peek p = Some '\n' then begin
    p.pos <- p.pos + 1;
    drain_heredocs p;
    skip_blanks p
  end;
  let body =
    match parse_command p with
    | Some node -> [ node ]
    | None -> []
  in
  make ~kind:"function_definition" ~start_byte:start ~end_byte:p.pos
    (name :: body)

and parse_command_substitution p =
  (* at $( *)
  let start = p.pos in
  p.pos <- p.pos + 2;
  let children = parse_statements p [] in
  if peek p = Some ')' then p.pos <- p.pos + 1;
  make ~kind:"command_substitution" ~start_byte:start ~end_byte:p.pos
    children

and parse_process_substitution p =
  let start = p.pos in
  p.pos <- p.pos + 2;
  let children = parse_statements p [] in
  if peek p = Some ')' then p.pos <- p.pos + 1;
  make ~kind:"process_substitution" ~start_byte:start ~end_byte:p.pos
    children

(* array literal ( ... ) as an assignment value *)
and parse_array p =
  let start = p.pos in
  p.pos <- p.pos + 1;
  let children = ref [] in
  let rec go () =
    skip_blanks p;
    match peek p with
    | None -> ()
    | Some ')' -> p.pos <- p.pos + 1
    | Some '\n' ->
        p.pos <- p.pos + 1;
        drain_heredocs p;
        go ()
    | Some '#' ->
        children := parse_comment p :: !children;
        go ()
    | Some _ ->
        let before = p.pos in
        children := parse_array_element p :: !children;
        if p.pos = before then p.pos <- p.pos + 1;
        go ()
  in
  go ();
  make ~kind:"array" ~start_byte:start ~end_byte:p.pos
    (List.rev !children)

and parse_array_element p =
  (* [subscript]=value stays one concatenation so the
     literal decode joins subscript and value *)
  if peek p = Some '[' then begin
    let start = p.pos in
    let depth = ref 0 in
    let rec scan () =
      if p.pos < p.len then begin
        (match p.src.[p.pos] with
        | '[' -> incr depth
        | ']' -> decr depth
        | _ -> ());
        p.pos <- p.pos + 1;
        if !depth > 0 then scan ()
      end
    in
    scan ();
    if peek p = Some '=' then begin
      p.pos <- p.pos + 1;
      let prefix = leaf "word" start p.pos in
      if peek p = Some '(' then
        make ~kind:"concatenation" ~start_byte:start ~end_byte:p.pos
          [ prefix; parse_array p ]
      else
        match peek p with
        | Some c when not (is_blank c) && c <> '\n' && c <> ')' ->
            let value = parse_word p in
            make ~kind:"concatenation" ~start_byte:start
              ~end_byte:p.pos [ prefix; value ]
        | _ -> prefix
    end
    else begin
      p.pos <- start;
      parse_word p
    end
  end
  else parse_word p

(* NAME=value / NAME+=value / NAME=(...) *)
and parse_assignment p =
  let start = p.pos in
  let op_end =
    match assignment_operator_at p with
    | Some e -> e
    | None -> p.pos
  in
  (* name runs to = or +=, subscript included *)
  let name_end =
    if op_end > start && p.src.[op_end - 2] = '+' then op_end - 2
    else op_end - 1
  in
  let name =
    leaf ~field_name:"name" "variable_name" start name_end
  in
  p.pos <- op_end;
  let value =
    match peek p with
    | Some '(' -> Some { (parse_array p) with field_name = Some "value" }
    | Some c
      when not (is_blank c) && c <> '\n' && c <> ';' && c <> '&'
           && c <> '|' && c <> '<' && c <> '>' && c <> ')' ->
        Some (parse_word_parts p (Some "value"))
    | _ -> None
  in
  make ~kind:"variable_assignment" ~start_byte:start ~end_byte:p.pos
    (name :: (match value with Some v -> [ v ] | None -> []))

(* redirect operator at pos?  returns (is_heredoc,
   strip_tabs, operator length) *)
and redirect_at p =
  let i = ref p.pos in
  while !i < p.len && p.src.[!i] >= '0' && p.src.[!i] <= '9' do
    incr i
  done;
  if !i >= p.len then None
  else
    match p.src.[!i] with
    | '<' ->
        if starts_with_at p (!i - p.pos) "<<<" then
          Some (false, false, !i - p.pos + 3)
        else if starts_with_at p (!i - p.pos) "<<-" then
          Some (true, true, !i - p.pos + 3)
        else if starts_with_at p (!i - p.pos) "<<" then
          Some (true, false, !i - p.pos + 2)
        else if starts_with_at p (!i - p.pos) "<&" then
          Some (false, false, !i - p.pos + 2)
        else if starts_with_at p (!i - p.pos) "<>" then
          Some (false, false, !i - p.pos + 2)
        else if peek_at p (!i - p.pos + 1) = Some '(' then None
        else Some (false, false, !i - p.pos + 1)
    | '>' ->
        if starts_with_at p (!i - p.pos) ">>" then
          Some (false, false, !i - p.pos + 2)
        else if starts_with_at p (!i - p.pos) ">&" then
          Some (false, false, !i - p.pos + 2)
        else if starts_with_at p (!i - p.pos) ">|" then
          Some (false, false, !i - p.pos + 2)
        else if peek_at p (!i - p.pos + 1) = Some '(' then None
        else Some (false, false, !i - p.pos + 1)
    | '&' ->
        if starts_with_at p 0 "&>>" then Some (false, false, 3)
        else if starts_with_at p 0 "&>" then Some (false, false, 2)
        else None
    | _ -> None

and parse_redirect p =
  let start = p.pos in
  match redirect_at p with
  | None -> None
  | Some (is_heredoc, strip, op_len) ->
      let op = String.sub p.src start op_len in
      p.pos <- p.pos + op_len;
      skip_blanks p;
      if is_heredoc then begin
        (* delimiter word: quotes stripped for matching,
           kept in the heredoc_start text *)
        let delim_start = p.pos in
        let delim = Buffer.create 16 in
        let rec scan () =
          match peek p with
          | None -> ()
          | Some c
            when is_blank c || c = '\n' || c = ';' || c = '&'
                 || c = '|' || c = '<' || c = '>' || c = '('
                 || c = ')' ->
              ()
          | Some (('\'' | '"') as c) ->
              let quote = c in
              p.pos <- p.pos + 1;
              while p.pos < p.len && p.src.[p.pos] <> quote do
                Buffer.add_char delim p.src.[p.pos];
                p.pos <- p.pos + 1
              done;
              if p.pos < p.len then p.pos <- p.pos + 1;
              scan ()
          | Some '\\' ->
              if p.pos + 1 < p.len then
                Buffer.add_char delim p.src.[p.pos + 1];
              p.pos <- min p.len (p.pos + 2);
              scan ()
          | Some c ->
              Buffer.add_char delim c;
              p.pos <- p.pos + 1;
              scan ()
        in
        scan ();
        let start_node =
          leaf "heredoc_start" delim_start p.pos
        in
        let children =
          (if strip then [ anon "<<-" start (start + op_len) ]
           else [ anon "<<" start (start + op_len) ])
          @ [ start_node ]
        in
        let node =
          make ~kind:"heredoc_redirect" ~start_byte:start
            ~end_byte:p.pos children
        in
        p.heredocs <-
          p.heredocs @ [ (Buffer.contents delim, strip, node) ];
        Some node
      end
      else begin
        let destination =
          match peek p with
          | Some c
            when not (is_blank c) && c <> '\n' && c <> ';'
                 && c <> '&' && c <> '|' ->
              [ parse_word_parts p (Some "destination") ]
          | _ -> []
        in
        Some
          (make ~kind:"file_redirect" ~start_byte:start
             ~end_byte:p.pos
             (anon op start (start + op_len) :: destination))
      end

and parse_simple_command p =
  let start = p.pos in
  let assignments = ref [] in
  let redirects = ref [] in
  (* leading assignments and redirects *)
  let rec leading () =
    skip_blanks p;
    match redirect_at p with
    | Some _ ->
        (match parse_redirect p with
        | Some r -> redirects := r :: !redirects
        | None -> ());
        leading ()
    | None ->
        if assignment_operator_at p <> None then begin
          assignments := parse_assignment p :: !assignments;
          leading ()
        end
  in
  leading ();
  skip_blanks p;
  match peek p with
  | None | Some '\n' | Some ';' | Some '&' | Some '|' | Some ')'
  | Some '}' | Some '#' ->
      (* assignments / redirects only *)
      let nodes = List.rev !assignments @ List.rev !redirects in
      (match nodes with
      | [] -> None
      | [ single ] -> Some single
      | many ->
          Some
            (make ~kind:"redirected_statement" ~start_byte:start
               ~end_byte:p.pos many))
  | Some _ ->
      (* declaration command? *)
      let name_start = p.pos in
      let name_end = ref p.pos in
      while !name_end < p.len && is_name_char p.src.[!name_end] do
        incr name_end
      done;
      let name_text =
        String.sub p.src name_start (!name_end - name_start)
      in
      if
        !assignments = [] && List.mem name_text declaration_names
        && (match peek_at p (!name_end - p.pos) with
           | None -> true
           | Some c -> is_blank c || c = '\n' || c = ';')
      then begin
        p.pos <- !name_end;
        let children = ref [ leaf "word" name_start !name_end ] in
        let rec args () =
          skip_blanks p;
          match peek p with
          | None | Some '\n' | Some ';' | Some '&' | Some '|'
          | Some ')' | Some '#' ->
              ()
          | Some _ -> (
              match redirect_at p with
              | Some _ ->
                  (match parse_redirect p with
                  | Some r -> children := r :: !children
                  | None -> ());
                  args ()
              | None ->
                  let before = p.pos in
                  if assignment_operator_at p <> None then
                    children := parse_assignment p :: !children
                  else children := parse_word p :: !children;
                  if p.pos = before then p.pos <- p.pos + 1;
                  args ())
        in
        args ();
        Some
          (make ~kind:"declaration_command" ~start_byte:start
             ~end_byte:p.pos (List.rev !children))
      end
      else begin
        let name_word = parse_word p in
        let command_name =
          make ~field_name:"name" ~kind:"command_name"
            ~start_byte:name_word.start_byte
            ~end_byte:name_word.end_byte [ name_word ]
        in
        let arguments = ref [] in
        let rec args () =
          skip_blanks p;
          match peek p with
          | None | Some '\n' | Some ';' | Some '&' | Some '|'
          | Some ')' | Some '#' ->
              ()
          | Some '}'
            when (match peek_at p 1 with
                 | None -> true
                 | Some c ->
                     is_blank c || c = '\n' || c = ';' || c = '&'
                     || c = '|') ->
              ()
          | Some '{' | Some '}' ->
              (* brace words as arguments, e.g. find -exec {} *)
              arguments :=
                parse_word_parts p (Some "argument") :: !arguments;
              args ()
          | Some _ -> (
              match redirect_at p with
              | Some _ ->
                  (match parse_redirect p with
                  | Some r -> redirects := r :: !redirects
                  | None -> ());
                  args ()
              | None ->
                  let before = p.pos in
                  arguments :=
                    parse_word_parts p (Some "argument") :: !arguments;
                  if p.pos = before then p.pos <- p.pos + 1;
                  args ())
        in
        args ();
        let command =
          make ~kind:"command" ~start_byte:start ~end_byte:p.pos
            (List.rev !assignments @ [ command_name ]
            @ List.rev !arguments)
        in
        (match List.rev !redirects with
        | [] -> Some command
        | rs ->
            Some
              (make ~kind:"redirected_statement" ~start_byte:start
                 ~end_byte:p.pos (command :: rs)))
      end

(* try_parse_shell direct lowering: always a tree;
   fragments survive even when the syntax is broken. *)
let parse_shell_direct src =
  let p = { src; len = String.length src; pos = 0; heredocs = [] } in
  let root = parse_program p in
  (* trailing heredocs with no final newline *)
  if p.heredocs <> [] then drain_heredocs p;
  Some (freeze root)
