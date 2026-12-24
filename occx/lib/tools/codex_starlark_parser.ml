(* Starlark parser (Extended dialect + f-strings).
   See codex_starlark_value.ml for provenance. *)

include Codex_starlark_lexer
module Lexer = Codex_starlark_lexer

(* ============================================================ *)
(* Parser                                                       *)
(* ============================================================ *)

type parser = { tokens : token array; mutable index : int }

let parser_peek p =
  p.tokens.(min p.index (Array.length p.tokens - 1))

let parser_next p =
  let token = parser_peek p in
  if p.index < Array.length p.tokens - 1 then
    p.index <- p.index + 1;
  token

let describe_token = function
  | T_ident name -> Printf.sprintf "identifier '%s'" name
  | T_int _ | T_float _ -> "number"
  | T_string value ->
      Printf.sprintf "string literal %s" (quote_string value)
  | T_bytes _ | T_fstring _ -> "string"
  | T_op op -> Printf.sprintf "symbol '%s'" op
  | T_newline -> "new line"
  | T_indent -> "indent"
  | T_dedent -> "dedent"
  | T_eof -> "end of file"

let parse_error_at span message =
  raise_error ("Parse error: " ^ message) span

let parse_error p expected =
  let token = parser_peek p in
  parse_error_at token.tspan
    (Printf.sprintf "unexpected %s, expected %s"
       (describe_token token.tdesc) expected)

let at_op p op =
  match (parser_peek p).tdesc with
  | T_op actual -> actual = op
  | _ -> false

let at_ident p name =
  match (parser_peek p).tdesc with
  | T_ident actual -> actual = name
  | _ -> false

let eat_op p op =
  if at_op p op then begin
    ignore (parser_next p);
    true
  end
  else false

let expect_op p op =
  if not (eat_op p op) then
    parse_error p (Printf.sprintf "symbol '%s'" op)

let expect_ident p name =
  if at_ident p name then ignore (parser_next p)
  else parse_error p (Printf.sprintf "`%s`" name)

let rec parse_expr p = parse_conditional p

and parse_conditional p =
  let then_expr = parse_or p in
  if at_ident p "if" then begin
    ignore (parser_next p);
    let cond = parse_or p in
    expect_ident p "else";
    let else_expr = parse_conditional p in
    {
      edesc = E_if (cond, then_expr, else_expr);
      espan = span_join then_expr.espan else_expr.espan;
    }
  end
  else then_expr

and parse_or p =
  let rec go left =
    if at_ident p "or" then begin
      ignore (parser_next p);
      let right = parse_and p in
      go
        {
          edesc = E_binary ("or", left, right);
          espan = span_join left.espan right.espan;
        }
    end
    else left
  in
  go (parse_and p)

and parse_and p =
  let rec go left =
    if at_ident p "and" then begin
      ignore (parser_next p);
      let right = parse_not p in
      go
        {
          edesc = E_binary ("and", left, right);
          espan = span_join left.espan right.espan;
        }
    end
    else left
  in
  go (parse_not p)

and parse_not p =
  if at_ident p "not" then begin
    let token = parser_next p in
    (* "not in" is handled at comparison level; a leading
       not here is the unary operator *)
    let operand = parse_not p in
    {
      edesc = E_unary ("not", operand);
      espan = span_join token.tspan operand.espan;
    }
  end
  else parse_comparison p

and parse_comparison p =
  let left = parse_bitwise_or p in
  let rec collect acc =
    let op =
      match (parser_peek p).tdesc with
      | T_op ("==" | "!=" | "<" | "<=" | ">" | ">=" as op) ->
          ignore (parser_next p);
          Some op
      | T_ident "in" ->
          ignore (parser_next p);
          Some "in"
      | T_ident "not" ->
          let save = p.index in
          ignore (parser_next p);
          if at_ident p "in" then begin
            ignore (parser_next p);
            Some "not in"
          end
          else begin
            p.index <- save;
            None
          end
      | _ -> None
    in
    match op with
    | None -> List.rev acc
    | Some op ->
        if acc <> [] then
          parse_error_at
            (span_of (parser_peek p).tspan.file
               (parser_peek p).tspan.begin_line
               ((parser_peek p).tspan.begin_col
                - String.length op)
               (parser_peek p).tspan.begin_line
               (parser_peek p).tspan.begin_col)
            (Printf.sprintf
               "unexpected symbol '%s', expected end of expression (comparisons are not associative in Starlark)"
               op);
        let right = parse_bitwise_or p in
        collect ((op, right) :: acc)
  in
  match collect [] with
  | [] -> left
  | comparisons ->
      let last = snd (List.hd (List.rev comparisons)) in
      {
        edesc = E_compare (left, comparisons);
        espan = span_join left.espan last.espan;
      }

and parse_binary_level p operators next_level =
  let rec go left =
    match (parser_peek p).tdesc with
    | T_op op when List.mem op operators ->
        ignore (parser_next p);
        let right = next_level p in
        go
          {
            edesc = E_binary (op, left, right);
            espan = span_join left.espan right.espan;
          }
    | _ -> left
  in
  go (next_level p)

and parse_bitwise_or p =
  parse_binary_level p [ "|" ] parse_bitwise_xor

and parse_bitwise_xor p =
  parse_binary_level p [ "^" ] parse_bitwise_and

and parse_bitwise_and p =
  parse_binary_level p [ "&" ] parse_shift

and parse_shift p =
  parse_binary_level p [ "<<"; ">>" ] parse_additive

and parse_additive p =
  parse_binary_level p [ "+"; "-" ] parse_multiplicative

and parse_multiplicative p =
  parse_binary_level p [ "*"; "/"; "//"; "%" ] parse_unary

and parse_unary p =
  match (parser_peek p).tdesc with
  | T_op ("-" | "+" | "~" as op) ->
      let token = parser_next p in
      let operand = parse_unary p in
      {
        edesc = E_unary (op, operand);
        espan = span_join token.tspan operand.espan;
      }
  | _ -> parse_postfix p

and parse_postfix p =
  let rec go expr =
    if at_op p "(" then begin
      ignore (parser_next p);
      let args = parse_call_args p in
      let close = parser_peek p in
      expect_op p ")";
      go
        {
          edesc = E_call (expr, args);
          espan = span_join expr.espan close.tspan;
        }
    end
    else if at_op p "[" then begin
      ignore (parser_next p);
      let result =
        if at_op p ":" then begin
          ignore (parser_next p);
          let stop =
            if at_op p "]" || at_op p ":" then None
            else Some (parse_expr p)
          in
          let step =
            if eat_op p ":" then
              if at_op p "]" then None else Some (parse_expr p)
            else None
          in
          E_slice (expr, None, stop, step)
        end
        else begin
          let first = parse_expr p in
          if eat_op p ":" then begin
            let stop =
              if at_op p "]" || at_op p ":" then None
              else Some (parse_expr p)
            in
            let step =
              if eat_op p ":" then
                if at_op p "]" then None else Some (parse_expr p)
              else None
            in
            E_slice (expr, Some first, stop, step)
          end
          else E_index (expr, first)
        end
      in
      let close = parser_peek p in
      expect_op p "]";
      go { edesc = result; espan = span_join expr.espan close.tspan }
    end
    else if at_op p "." then begin
      ignore (parser_next p);
      let name_token = parser_next p in
      match name_token.tdesc with
      | T_ident name ->
          go
            {
              edesc = E_attr (expr, name);
              espan = span_join expr.espan name_token.tspan;
            }
      | _ -> parse_error p "attribute name"
    end
    else expr
  in
  go (parse_atom p)

and parse_call_args p =
  if at_op p ")" then []
  else
    let rec go acc =
      let arg =
        if eat_op p "*" then Arg_star (parse_expr p)
        else if at_op p "*" then begin
          (* **kwargs lexes as two stars *)
          ignore (parser_next p);
          ignore (parser_next p);
          Arg_starstar (parse_expr p)
        end
        else
          match (parser_peek p).tdesc with
          | T_ident name ->
              let save = p.index in
              ignore (parser_next p);
              if eat_op p "=" then Arg_kw (name, parse_expr p)
              else begin
                p.index <- save;
                Arg_pos (parse_expr p)
              end
          | _ -> Arg_pos (parse_expr p)
      in
      if eat_op p "," then
        if at_op p ")" then List.rev (arg :: acc)
        else go (arg :: acc)
      else List.rev (arg :: acc)
    in
    (* ** needs lookahead before single * *)
    let rec go2 acc =
      let arg =
        if at_op p "*" then begin
          let save = p.index in
          ignore (parser_next p);
          if eat_op p "*" then Arg_starstar (parse_expr p)
          else begin
            p.index <- save;
            ignore (parser_next p);
            Arg_star (parse_expr p)
          end
        end
        else
          match (parser_peek p).tdesc with
          | T_ident name ->
              let save = p.index in
              ignore (parser_next p);
              if eat_op p "=" then Arg_kw (name, parse_expr p)
              else begin
                p.index <- save;
                Arg_pos (parse_expr p)
              end
          | _ -> Arg_pos (parse_expr p)
      in
      if eat_op p "," then
        if at_op p ")" then List.rev (arg :: acc)
        else go2 (arg :: acc)
      else List.rev (arg :: acc)
    in
    ignore go;
    go2 []

and parse_comprehension_clauses p =
  let rec go acc =
    if at_ident p "for" then begin
      ignore (parser_next p);
      let target = parse_target_list p in
      expect_ident p "in";
      let iterable = parse_or p in
      go (Comp_for (target, iterable) :: acc)
    end
    else if at_ident p "if" then begin
      ignore (parser_next p);
      let cond = parse_or p in
      go (Comp_if cond :: acc)
    end
    else List.rev acc
  in
  go []

and parse_target_list p =
  let first = parse_postfix p in
  if eat_op p "," then begin
    let rec collect acc =
      if at_ident p "in" || at_op p "=" || at_op p "]"
         || at_op p ")"
      then List.rev acc
      else
        let item = parse_postfix p in
        if eat_op p "," then collect (item :: acc)
        else List.rev (item :: acc)
    in
    let items = collect [ first ] in
    {
      edesc = E_tuple items;
      espan =
        span_join first.espan (List.hd (List.rev items)).espan;
    }
  end
  else first

and parse_atom p =
  let token = parser_next p in
  match token.tdesc with
  | T_int value -> { edesc = E_int value; espan = token.tspan }
  | T_float value -> { edesc = E_float value; espan = token.tspan }
  | T_string value -> { edesc = E_string value; espan = token.tspan }
  | T_bytes value -> { edesc = E_bytes value; espan = token.tspan }
  | T_fstring parts ->
      let parts =
        List.map
          (function
            | Either.Left text -> F_lit text
            | Either.Right (source, span) ->
                F_expr (parse_fstring_expr source span))
          parts
      in
      { edesc = E_fstring parts; espan = token.tspan }
  | T_ident "None" -> { edesc = E_none; espan = token.tspan }
  | T_ident "True" -> { edesc = E_bool true; espan = token.tspan }
  | T_ident "False" ->
      { edesc = E_bool false; espan = token.tspan }
  | T_ident "lambda" ->
      let params = parse_params p ~lambda:true in
      expect_op p ":";
      let body = parse_expr p in
      {
        edesc = E_lambda (params, body);
        espan = span_join token.tspan body.espan;
      }
  | T_ident name when List.mem name Lexer.reserved_keywords ->
      parse_error_at token.tspan
        (Printf.sprintf "cannot use reserved keyword `%s`" name)
  | T_ident name -> { edesc = E_name name; espan = token.tspan }
  | T_op "(" ->
      if eat_op p ")" then
        { edesc = E_tuple []; espan = token.tspan }
      else begin
        let first = parse_expr p in
        if eat_op p "," then begin
          let rec collect acc =
            if at_op p ")" then List.rev acc
            else
              let item = parse_expr p in
              if eat_op p "," then collect (item :: acc)
              else List.rev (item :: acc)
          in
          let items = collect [ first ] in
          let close = parser_peek p in
          expect_op p ")";
          {
            edesc = E_tuple items;
            espan = span_join token.tspan close.tspan;
          }
        end
        else begin
          expect_op p ")";
          first
        end
      end
  | T_op "[" ->
      if eat_op p "]" then
        { edesc = E_list []; espan = token.tspan }
      else begin
        let first = parse_expr p in
        if at_ident p "for" then begin
          let clauses = parse_comprehension_clauses p in
          let close = parser_peek p in
          expect_op p "]";
          {
            edesc =
              E_comprehension
                {
                  comp_kind = `List;
                  comp_expr = first;
                  comp_clauses = clauses;
                };
            espan = span_join token.tspan close.tspan;
          }
        end
        else begin
          let rec collect acc =
            if eat_op p "," then
              if at_op p "]" then List.rev acc
              else collect (parse_expr p :: acc)
            else List.rev acc
          in
          let items = collect [ first ] in
          let close = parser_peek p in
          expect_op p "]";
          {
            edesc = E_list items;
            espan = span_join token.tspan close.tspan;
          }
        end
      end
  | T_op "{" ->
      if eat_op p "}" then
        { edesc = E_dict []; espan = token.tspan }
      else begin
        let first_key = parse_expr p in
        expect_op p ":";
        let first_value = parse_expr p in
        if at_ident p "for" then begin
          let clauses = parse_comprehension_clauses p in
          let close = parser_peek p in
          expect_op p "}";
          {
            edesc =
              E_comprehension
                {
                  comp_kind = `Dict first_key;
                  comp_expr = first_value;
                  comp_clauses = clauses;
                };
            espan = span_join token.tspan close.tspan;
          }
        end
        else begin
          let rec collect acc =
            if eat_op p "," then
              if at_op p "}" then List.rev acc
              else begin
                let key = parse_expr p in
                expect_op p ":";
                let value = parse_expr p in
                collect ((key, value) :: acc)
              end
            else List.rev acc
          in
          let entries = collect [ (first_key, first_value) ] in
          let close = parser_peek p in
          expect_op p "}";
          {
            edesc = E_dict entries;
            espan = span_join token.tspan close.tspan;
          }
        end
      end
  | _ ->
      p.index <- p.index - 1;
      parse_error p "expression"

and parse_fstring_expr source span =
  (* split off !r / !s conversion and :spec at top level *)
  let conversion = ref None in
  let spec = ref None in
  let depth = ref 0 in
  let cut = ref (String.length source) in
  let i = ref 0 in
  while !i < String.length source do
    (match source.[!i] with
     | '(' | '[' | '{' -> incr depth
     | ')' | ']' | '}' -> decr depth
     | '!' when !depth = 0 && !i + 1 < String.length source
                && (source.[!i + 1] = 'r' || source.[!i + 1] = 's') ->
         if !cut = String.length source then begin
           cut := !i;
           conversion := Some source.[!i + 1]
         end
     | ':' when !depth = 0 ->
         parse_error_at
           (span_of span.file span.begin_line
              (span.begin_col + !i) span.begin_line
              (span.begin_col + !i + 1))
           "unexpected symbol ':', expected f-string expression end '}'"
     | _ -> ());
    incr i
  done;
  let expr_source = String.sub source 0 !cut in
  let tokens = Lexer.lex_all ~file:span.file (expr_source ^ "\n") in
  let sub = { tokens; index = 0 } in
  let expr = parse_expr sub in
  (* wrap with conversion/spec as a synthetic call the
     evaluator recognizes by name *)
  match (!conversion, !spec) with
  | None, None -> expr
  | _ ->
      let marker =
        Printf.sprintf "\000fstring:%s:%s"
          (match !conversion with
           | Some c -> String.make 1 c
           | None -> "")
          (Option.value !spec ~default:"")
      in
      {
        edesc =
          E_call
            ( { edesc = E_name marker; espan = span },
              [ Arg_pos expr ] );
        espan = span;
      }

and parse_params p ~lambda =
  let rec go acc =
    let at_end =
      if lambda then at_op p ":" else at_op p ")"
    in
    if at_end then List.rev acc
    else begin
      let param =
        if at_op p "*" then begin
          ignore (parser_next p);
          if eat_op p "*" then begin
            match (parser_next p).tdesc with
            | T_ident name ->
                {
                  param_name = name;
                  param_default = None;
                  param_kind = `Kwargs;
                }
            | _ -> parse_error p "identifier"
          end
          else
            match (parser_peek p).tdesc with
            | T_ident name ->
                ignore (parser_next p);
                {
                  param_name = name;
                  param_default = None;
                  param_kind = `Args;
                }
            | _ ->
                (* bare * marker: keyword-only follows *)
                {
                  param_name = "";
                  param_default = None;
                  param_kind = `Args;
                }
        end
        else
          let token = parser_next p in
          match token.tdesc with
          | T_ident name ->
              let default =
                if eat_op p "=" then Some (parse_expr p) else None
              in
              {
                param_name = name;
                param_default = default;
                param_kind = `Positional;
              }
          | _ ->
              parse_error_at token.tspan
                (Printf.sprintf "unexpected %s, expected identifier"
                   (describe_token token.tdesc))
      in
      if eat_op p "," then go (param :: acc)
      else List.rev (param :: acc)
    end
  in
  go []

let rec parse_suite p =
  if (parser_peek p).tdesc = T_newline then begin
    ignore (parser_next p);
    if (parser_peek p).tdesc <> T_indent then
      parse_error p "new indentation block";
    ignore (parser_next p);
    let stmts = parse_statements p in
    if (parser_peek p).tdesc = T_dedent then
      ignore (parser_next p);
    stmts
  end
  else parse_simple_statements p

and parse_simple_statements p =
  let rec go acc =
    let stmt = parse_simple_stmt p in
    if eat_op p ";" then
      if (parser_peek p).tdesc = T_newline then begin
        ignore (parser_next p);
        List.rev (stmt :: acc)
      end
      else go (stmt :: acc)
    else begin
      if (parser_peek p).tdesc = T_newline then
        ignore (parser_next p)
      else if (parser_peek p).tdesc <> T_eof
              && (parser_peek p).tdesc <> T_dedent
      then parse_error p "new line";
      List.rev (stmt :: acc)
    end
  in
  go []

and parse_simple_stmt p =
  let token = parser_peek p in
  match token.tdesc with
  | T_ident "pass" ->
      ignore (parser_next p);
      { sdesc = S_pass; sspan = token.tspan }
  | T_ident "break" ->
      ignore (parser_next p);
      { sdesc = S_break; sspan = token.tspan }
  | T_ident "continue" ->
      ignore (parser_next p);
      { sdesc = S_continue; sspan = token.tspan }
  | T_ident "return" ->
      ignore (parser_next p);
      let value =
        match (parser_peek p).tdesc with
        | T_newline | T_eof | T_dedent -> None
        | T_op ";" -> None
        | _ -> Some (parse_expr_list p)
      in
      {
        sdesc = S_return value;
        sspan =
          (match value with
           | Some expr -> span_join token.tspan expr.espan
           | None -> token.tspan);
      }
  | T_ident "load" ->
      (* load("path", "name", alias = "orig") *)
      ignore (parser_next p);
      expect_op p "(";
      let path =
        match (parser_next p).tdesc with
        | T_string path -> path
        | _ -> parse_error p "string"
      in
      let rec skip_args () =
        if eat_op p "," then begin
          (match (parser_peek p).tdesc with
           | T_ident _ ->
               ignore (parser_next p);
               if eat_op p "=" then ignore (parser_next p)
           | _ -> ignore (parser_next p));
          skip_args ()
        end
      in
      skip_args ();
      let close = parser_peek p in
      expect_op p ")";
      {
        sdesc = S_load (path, span_join token.tspan close.tspan);
        sspan = span_join token.tspan close.tspan;
      }
  | T_ident name when List.mem name Lexer.reserved_keywords ->
      parse_error_at token.tspan
        (Printf.sprintf "cannot use reserved keyword `%s`" name)
  | _ ->
      let first = parse_expr p in
      let aug_ops =
        [ "+="; "-="; "*="; "/="; "//="; "%="; "&="; "|=";
          "^="; "<<="; ">>=" ]
      in
      (match (parser_peek p).tdesc with
       | T_op op when List.mem op aug_ops ->
           ignore (parser_next p);
           let value = parse_expr p in
           let base_op =
             String.sub op 0 (String.length op - 1)
           in
           {
             sdesc = S_aug_assign (base_op, first, value);
             sspan = span_join first.espan value.espan;
           }
       | T_op "=" ->
           ignore (parser_next p);
           let value = parse_expr_list p in
           {
             sdesc = S_assign (first, value);
             sspan = span_join first.espan value.espan;
           }
       | T_op "," ->
           (* tuple target or tuple expression statement *)
           let rec collect acc =
             if eat_op p "," then
               match (parser_peek p).tdesc with
               | T_op "=" | T_newline | T_eof -> List.rev acc
               | _ -> collect (parse_expr p :: acc)
             else List.rev acc
           in
           let items = collect [ first ] in
           let tuple =
             {
               edesc = E_tuple items;
               espan =
                 span_join first.espan
                   (List.hd (List.rev items)).espan;
             }
           in
           if eat_op p "=" then begin
             let value = parse_expr_list p in
             {
               sdesc = S_assign (tuple, value);
               sspan = span_join tuple.espan value.espan;
             }
           end
           else { sdesc = S_expr tuple; sspan = tuple.espan }
       | _ -> { sdesc = S_expr first; sspan = first.espan })

and parse_expr_list p =
  let first = parse_expr p in
  if at_op p "," then begin
    let rec collect acc =
      if eat_op p "," then
        match (parser_peek p).tdesc with
        | T_newline | T_eof | T_dedent -> List.rev acc
        | T_op (";" | ")" | "]") -> List.rev acc
        | _ -> collect (parse_expr p :: acc)
      else List.rev acc
    in
    let items = collect [ first ] in
    {
      edesc = E_tuple items;
      espan =
        span_join first.espan (List.hd (List.rev items)).espan;
    }
  end
  else first

and parse_statements p =
  let rec go acc =
    match (parser_peek p).tdesc with
    | T_eof | T_dedent -> List.rev acc
    | T_newline ->
        ignore (parser_next p);
        go acc
    | T_ident "if" ->
        let stmt = parse_if p in
        go (stmt :: acc)
    | T_ident "for" ->
        let stmt = parse_for p in
        go (stmt :: acc)
    | T_ident "def" ->
        let stmt = parse_def p in
        go (stmt :: acc)
    | _ ->
        let stmts = parse_simple_statements p in
        go (List.rev_append stmts acc)
  in
  go []

and parse_if p =
  let token = parser_next p in
  let rec branches acc =
    let cond = parse_expr p in
    expect_op p ":";
    let body = parse_suite p in
    if at_ident p "elif" then begin
      ignore (parser_next p);
      branches ((cond, body) :: acc)
    end
    else begin
      let else_body =
        if at_ident p "else" then begin
          ignore (parser_next p);
          expect_op p ":";
          parse_suite p
        end
        else []
      in
      (List.rev ((cond, body) :: acc), else_body)
    end
  in
  let branches, else_body = branches [] in
  { sdesc = S_if (branches, else_body); sspan = token.tspan }

and parse_for p =
  let token = parser_next p in
  let target = parse_target_list p in
  expect_ident p "in";
  let iterable = parse_expr p in
  expect_op p ":";
  let body = parse_suite p in
  {
    sdesc = S_for (target, iterable, body);
    sspan =
      span_join token.tspan
        (match List.rev body with
         | last :: _ -> last.sspan
         | [] -> iterable.espan);
  }

and parse_def p =
  let token = parser_next p in
  let name =
    match (parser_next p).tdesc with
    | T_ident name -> name
    | _ -> parse_error p "identifier"
  in
  expect_op p "(";
  let params = parse_params p ~lambda:false in
  expect_op p ")";
  expect_op p ":";
  let body = parse_suite p in
  { sdesc = S_def (name, params, body); sspan = token.tspan }

let parse_module ~file contents =
  current_file := file;
  current_lines :=
    Array.of_list (String.split_on_char '\n' contents);
  let tokens = Lexer.lex_all ~file contents in
  let parser = { tokens; index = 0 } in
  parse_statements parser

