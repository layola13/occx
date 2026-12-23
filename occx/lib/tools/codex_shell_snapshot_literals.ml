(* Shell-snapshot literal walk body (tools side, round
   14): shell-command/src/shell_snapshot_literals.rs
   transcribed 1:1 over the host CST (Codex_tree_sitter
   node model); the grammar itself stays host injection,
   every literal-decoding decision upstream makes over
   the tree is executable here. Helpers, shlex and the
   capture bodies live in Codex_shell_snapshot_body and
   are reused unchanged. No shell is spawned (hard rule
   to 2026-12-24 07:36 CST). *)

open Codex_shell_snapshot_body

(* ============================================================ *)
(* 3. shell_snapshot_literals.rs                                *)
(* ============================================================ *)

type quoting = Quoting_posix | Quoting_legacy_bash | Quoting_zsh_rc_quotes

let deferred_modes shell_type =
  if shell_type = Spawn_env.Shell_bash || shell_type = Spawn_env.Shell_sh
  then [ Quoting_posix; Quoting_legacy_bash ]
  else [ Quoting_posix; Quoting_zsh_rc_quotes ]

type parsing = Parsing_snapshot | Parsing_deferred of quoting

(* CST context the upstream walk reads through Node
   parent/sibling links; our node model is a plain tree,
   so the walk carries the context explicitly. *)
type node_ctx = {
  parent : (Ts.node * node_ctx) option;
  prev_named : Ts.node option;
  next_named : Ts.node option;
  prev_sibling : Ts.node option;
}

let root_ctx =
  { parent = None; prev_named = None; next_named = None; prev_sibling = None }

let children_ctx node ctx =
  let named = Ts.named_children node in
  List.mapi
    (fun i child ->
      let prev_sibling =
        let rec find = function
          | a :: b :: _ when b == child -> Some a
          | _ :: rest -> find rest
          | [] -> None
        in
        find node.Ts.children
      in
      ( child,
        { parent = Some (node, ctx);
          prev_named = (if i = 0 then None else Some (List.nth named (i - 1)));
          next_named = List.nth_opt named (i + 1);
          prev_sibling } ))
    named

let ctx_of_child node ctx child =
  match
    List.find_opt (fun (c, _) -> c == child) (children_ctx node ctx)
  with
  | Some (_, c) -> c
  | None -> { root_ctx with parent = Some (node, ctx) }

(* ---- ANSI-C $'...' decoding ---- *)

type meta_order = Meta_before_control | Meta_after_control

type zsh_byte_modifiers = {
  mutable control : bool;
  mutable meta : meta_order option;
}

(* Escape order matters for control-? and bytes whose
   high bit is already set. *)
let modifiers_apply m byte =
  let meta = m.meta in
  m.meta <- None;
  let byte = if meta = Some Meta_before_control then byte lor 0x80 else byte in
  let byte =
    if m.control then begin
      m.control <- false;
      if byte = Char.code '?' then 0x7f else byte land 0x9f
    end
    else byte
  in
  if meta = Some Meta_after_control then byte lor 0x80 else byte

(* decode_ansi_c_bytes: literal quoting emitted by Bash
   and Zsh, never shell expansions. Returns raw bytes. *)
let decode_ansi_c_bytes raw shell_type quoting =
  if not (starts_with ~prefix:"$'" raw) then None
  else
    let body0 = String.sub raw 2 (String.length raw - 2) in
    let body =
      if ends_with ~suffix:"'" body0 then
        Some (String.sub body0 0 (String.length body0 - 1))
      else if shell_type = Spawn_env.Shell_bash then
        (* Array-shaped scalar templates may contain
           incomplete shell syntax. *)
        Some body0
      else None
    in
    match body with
    | None -> None
    | Some body ->
        let n = String.length body in
        let pos = ref 0 in
        let decoded = Buffer.create n in
        let modifiers = { control = false; meta = None } in
        let bail = ref false in
        let peek_char () =
          if !pos >= n then None
          else
            let v, w = utf8_decode_at body !pos in
            Some (v, w)
        in
        let next_char () =
          match peek_char () with
          | None -> None
          | Some (v, w) ->
              pos := !pos + w;
              Some v
        in
        let push_modified_first bytes =
          if String.length bytes > 0 then begin
            Buffer.add_char decoded
              (Char.chr (modifiers_apply modifiers (Char.code bytes.[0])));
            Buffer.add_substring decoded bytes 1 (String.length bytes - 1)
          end
        in
        while (not !bail) && !pos < n do
          let character = match next_char () with Some v -> v | None -> -1 in
          if character <> Char.code '\\' then
            push_modified_first (utf8_encode_scalar character)
          else
            match next_char () with
            | None ->
                if shell_type = Spawn_env.Shell_zsh then bail := true
                else Buffer.add_char decoded '\\'
            | Some escape -> (
                let simple byte =
                  Buffer.add_char decoded
                    (Char.chr (modifiers_apply modifiers byte))
                in
                match escape with
                | 0x61 -> simple 7 (* \a *)
                | 0x62 -> simple 8 (* \b *)
                | 0x65 | 0x45 -> simple 27 (* \e \E *)
                | 0x66 -> simple 12 (* \f *)
                | 0x6e -> simple (Char.code '\n')
                | 0x72 -> simple (Char.code '\r')
                | 0x74 -> simple (Char.code '\t')
                | 0x76 -> simple 11 (* \v *)
                | 0x5c | 0x27 | 0x22 | 0x3f -> simple escape
                | 0x63 when shell_type <> Spawn_env.Shell_zsh -> (
                    (* \cX control char *)
                    match next_char () with
                    | None ->
                        Buffer.add_char decoded '\\';
                        if quoting <> Quoting_legacy_bash then
                          Buffer.add_char decoded 'c'
                    | Some ch ->
                        (* Bash 3.2 leaves the second
                           backslash; newer Bash consumes
                           the pair. *)
                        if
                          ch = Char.code '\\'
                          && quoting <> Quoting_legacy_bash
                          && (match peek_char () with
                             | Some (0x5c, _) -> true
                             | _ -> false)
                        then ignore (next_char ());
                        let bytes = utf8_encode_scalar ch in
                        Buffer.add_char decoded
                          (Char.chr
                             (if bytes.[0] = '?' then 127
                              else Char.code bytes.[0] land 31));
                        Buffer.add_substring decoded bytes 1
                          (String.length bytes - 1))
                | (0x43 | 0x4d) when shell_type = Spawn_env.Shell_zsh ->
                    (* \C- / \M- byte modifiers *)
                    (match peek_char () with
                    | Some (0x2d, _) -> ignore (next_char ())
                    | _ -> ());
                    if escape = 0x43 then modifiers.control <- true
                    else
                      modifiers.meta <-
                        Some
                          (if modifiers.control then Meta_before_control
                           else Meta_after_control)
                | _ when
                    (escape >= 0x30 && escape <= 0x37)
                    || escape = 0x78 || escape = 0x75 || escape = 0x55 ->
                    if
                      (escape = 0x75 || escape = 0x55)
                      && quoting = Quoting_legacy_bash
                    then begin
                      Buffer.add_char decoded '\\';
                      Buffer.add_char decoded (Char.chr escape)
                    end
                    else begin
                      let radix, digits =
                        match escape with
                        | 0x78 -> (16, 2)
                        | 0x75 -> (16, 4)
                        | 0x55 -> (16, 8)
                        | _ -> (8, 2)
                      in
                      let value = ref (if escape >= 0x30 && escape <= 0x37 then escape - 0x30 else 0) in
                      let found = ref (escape >= 0x30 && escape <= 0x39) in
                      let overflow = ref false in
                      for _ = 1 to digits do
                        match peek_char () with
                        | Some (v, _) ->
                            let digit =
                              if v >= 0x30 && v <= 0x39 then Some (v - 0x30)
                              else if v >= 0x61 && v <= 0x66 then
                                Some (v - 0x61 + 10)
                              else if v >= 0x41 && v <= 0x46 then
                                Some (v - 0x41 + 10)
                              else None
                            in
                            (match digit with
                            | Some d when d < radix ->
                                ignore (next_char ());
                                (* checked_mul/checked_add u32 *)
                                if
                                  !value > (0xffffffff - d) / radix
                                then overflow := true
                                else value := (!value * radix) + d;
                                found := true
                            | _ -> ())
                        | None -> ()
                      done;
                      if !overflow then bail := true
                      else if not !found then
                        if shell_type = Spawn_env.Shell_zsh then
                          bail := true
                        else begin
                          Buffer.add_char decoded '\\';
                          Buffer.add_char decoded (Char.chr escape)
                        end
                      else if escape = 0x75 || escape = 0x55 then
                        if
                          !value <= 0x10ffff
                          && not (!value >= 0xd800 && !value <= 0xdfff)
                        then
                          (* Zsh leaves byte modifiers
                             pending across Unicode escapes. *)
                          Buffer.add_string decoded
                            (utf8_encode_scalar !value)
                        else if shell_type = Spawn_env.Shell_zsh then
                          bail := true
                        else begin
                          (* Bash emits extended UTF-8,
                             including surrogate and 5/6-byte
                             values; >0x7fffffff emits
                             nothing. *)
                          let v = !value in
                          let length =
                            if v <= 0xffff then 3
                            else if v <= 0x1fffff then 4
                            else if v <= 0x3ffffff then 5
                            else if v <= 0x7fffffff then 6
                            else 0
                          in
                          if length > 0 then begin
                            let bytes = Bytes.make length '\000' in
                            let vv = ref v in
                            for index = length - 1 downto 1 do
                              Bytes.set bytes index
                                (Char.chr (0x80 lor (!vv land 0x3f)));
                              vv := !vv lsr 6
                            done;
                            Bytes.set bytes 0
                              (Char.chr
                                 (((0xff lsl (8 - length)) land 0xff)
                                  lor !vv));
                            Buffer.add_bytes decoded bytes
                          end
                        end
                      else simple (!value land 0xff)
                    end
                | _ ->
                    if shell_type <> Spawn_env.Shell_zsh then
                      Buffer.add_char decoded '\\';
                    push_modified_first (utf8_encode_scalar escape))
        done;
        if !bail then None else Some (Buffer.contents decoded)

let decode_ansi_c raw shell_type quoting =
  Option.map utf8_lossy (decode_ansi_c_bytes raw shell_type quoting)

(* literal_word_bytes over the CST. *)
let rec literal_word_bytes_ctx node ctx script shell_type quoting =
  let word =
    match node.Ts.kind with
    | "command_name" -> (
        match Ts.named_child node 0 with
        | None -> None
        | Some name ->
            literal_word_bytes_ctx name
              (ctx_of_child node ctx name)
              script shell_type quoting)
    | "concatenation" ->
        let buf = Buffer.create 32 in
        let raw_string_end = ref None in
        let ok = ref true in
        List.iter
          (fun (child, child_ctx) ->
            if !ok then
              match
                literal_word_bytes_ctx child child_ctx script shell_type
                  quoting
              with
              | None -> ok := false
              | Some w ->
                  (* RC_QUOTES: adjacent single-quoted
                     strings are one quoted apostrophe. *)
                  if
                    quoting = Quoting_zsh_rc_quotes
                    && child.Ts.kind = "raw_string"
                    && !raw_string_end = Some child.Ts.start_byte
                  then Buffer.add_char buf '\'';
                  Buffer.add_string buf w;
                  raw_string_end :=
                    if child.Ts.kind = "raw_string" then
                      Some child.Ts.end_byte
                    else None)
          (children_ctx node ctx);
        if !ok then Some (Buffer.contents buf) else None
    | "ansi_c_string" -> (
        match Ts.node_text script node with
        | None -> None
        | Some text -> decode_ansi_c_bytes text shell_type quoting)
    | "word" | "number" | "string" | "raw_string" -> (
        if
          List.exists
            (fun c -> c.Ts.kind <> "string_content")
            (Ts.named_children node)
        then None
        else
          match Ts.node_text script node with
          | None -> None
          | Some text ->
              let rec climb = function
                | Some (p, pctx)
                  when p.Ts.kind = "expansion"
                       || p.Ts.kind = "concatenation" ->
                    climb pctx.parent
                | other -> other
              in
              let context = climb ctx.parent in
              let words =
                if
                  shell_type = Spawn_env.Shell_zsh
                  && node.Ts.kind = "word"
                  && (match context with
                     | Some (p, _) -> p.Ts.kind = "string"
                     | None -> false)
                then shlex_split ("\"" ^ text ^ "\"")
                else shlex_split text
              in
              (match words with
              | Some [ w ] -> Some w
              | _ -> None))
    | _ -> None
  in
  match word with
  | None -> None
  | Some w ->
      if
        shell_type = Spawn_env.Shell_zsh
        && (node.Ts.kind = "string" || node.Ts.kind = "concatenation")
        && (match ctx.prev_sibling with
           | Some prev ->
               prev.Ts.kind = "$" && prev.Ts.end_byte = node.Ts.start_byte
           | None -> false)
      then Some ("$" ^ w)
      else Some w

let literal_word_bytes node script shell_type quoting =
  literal_word_bytes_ctx node root_ctx script shell_type quoting

let literal_word node script shell_type quoting =
  Option.map utf8_lossy (literal_word_bytes node script shell_type quoting)

let has_continuation_gap script left_end right_start =
  if right_start <= left_end then false
  else
    let gap = String.sub script left_end (right_start - left_end) in
    let n = String.length gap in
    n > 0 && n mod 2 = 0
    &&
    let rec go i = i >= n || (gap.[i] = '\\' && gap.[i + 1] = '\n' && go (i + 2)) in
    go 0

exception Literal_bail

(* literal_words_with_quoting: the stack walk. Words are
   collected in pop order; checked_aliases memoizes
   re-parsed alias/array/backtick bodies per quoting so
   self-referential aliases terminate. Any decode failure
   that upstream ?-propagates rejects the whole snapshot
   (None) -- the credential stage treats that as unsafe. *)
let rec literal_words_with_quoting ~parse_shell script shell_type parsing
    checked_aliases =
  match parse_shell script with
  | None -> None
  | Some root -> (
      try
        let words = ref [] in
        let push_word w = words := w :: !words in
        let extend_words ws =
          List.iter push_word ws
        in
        let quoting0 =
          match parsing with
          | Parsing_snapshot -> Quoting_posix
          | Parsing_deferred q -> q
        in
        (* Zsh snapshots emit functions before restoring
           options/aliases: rcquotes toggles apply to the
           top-level statements that follow them. *)
        let pending = ref [] in
        let quoting = ref quoting0 in
        List.iter
          (fun (node, ctx) ->
            if parsing = Parsing_snapshot && node.Ts.kind = "command" then
              (match Ts.node_text script node with
              | None -> raise Literal_bail
              | Some "setopt rcquotes" -> quoting := Quoting_zsh_rc_quotes
              | Some "unsetopt rcquotes" -> quoting := Quoting_posix
              | Some _ -> ());
            pending := (node, ctx, !quoting) :: !pending)
          (children_ctx root root_ctx);
        (* pending is a stack: upstream pushes in source
           order and pops, so reverse once here; later
           pushes append-then-pop in the same discipline
           by prepending each batch reversed. *)
        pending := List.rev !pending;
        let checked_nodes = ref [] in
        let push_batch batch =
          pending := List.rev batch @ !pending
        in
        while !pending <> [] do
          let node, ctx, quoting =
            match !pending with
            | x :: rest ->
                pending := rest;
                x
            | [] -> assert false
          in
          let node_key =
            (node.Ts.start_byte, node.Ts.end_byte, node.Ts.kind, quoting)
          in
          if not (List.mem node_key !checked_nodes) then begin
            checked_nodes := node_key :: !checked_nodes;
            if
              node.Ts.kind = "command_substitution"
              || node.Ts.kind = "process_substitution"
            then begin
              let text =
                match Ts.node_text script node with
                | Some t -> t
                | None -> raise Literal_bail
              in
              if
                starts_with ~prefix:"`" text
                && ends_with ~suffix:"`" text
                && String.length text >= 2
              then begin
                (* Backticks remove one escape layer
                   before their command body is parsed. *)
                let body =
                  String.sub text 1 (String.length text - 2)
                in
                let context =
                  if shell_type = Spawn_env.Shell_zsh then
                    let rec climb = function
                      | Some (p, pctx)
                        when p.Ts.kind = "expansion"
                             || p.Ts.kind = "concatenation" ->
                          climb pctx.parent
                      | other -> other
                    in
                    climb ctx.parent
                  else ctx.parent
                in
                let in_double_quotes =
                  match context with
                  | Some (p, _) -> p.Ts.kind = "string"
                  | None -> false
                in
                let buf = Buffer.create (String.length body) in
                let i = ref 0 in
                let n = String.length body in
                while !i < n do
                  let c = body.[!i] in
                  if c = '\\' && !i + 1 < n then begin
                    let next = body.[!i + 1] in
                    if next = '\n' then i := !i + 2
                    else if next = '$' || next = '`' || next = '\\' then begin
                      Buffer.add_char buf next;
                      i := !i + 2
                    end
                    else if next = '"' && in_double_quotes then begin
                      Buffer.add_char buf next;
                      i := !i + 2
                    end
                    else begin
                      Buffer.add_char buf c;
                      incr i
                    end
                  end
                  else begin
                    Buffer.add_char buf c;
                    incr i
                  end
                done;
                let body = Buffer.contents buf in
                List.iter
                  (fun q ->
                    if not (List.mem (body, q) !checked_aliases) then begin
                      checked_aliases := (body, q) :: !checked_aliases;
                      match
                        literal_words_with_quoting ~parse_shell body
                          shell_type (Parsing_deferred q) checked_aliases
                      with
                      | None -> raise Literal_bail
                      | Some ws -> extend_words ws
                    end)
                  (deferred_modes shell_type)
              end
              else begin
                (* Deferred bodies may be parsed after
                   the snapshot restores RC_QUOTES. *)
                let batch =
                  List.concat_map
                    (fun (child, child_ctx) ->
                      List.map
                        (fun q -> (child, child_ctx, q))
                        (deferred_modes shell_type))
                    (children_ctx node ctx)
                in
                push_batch batch
              end
            end
            else if node.Ts.kind = "heredoc_body" then begin
              let parent, parent_ctx =
                match ctx.parent with
                | Some p -> p
                | None -> raise Literal_bail
              in
              let delimiter =
                match
                  List.find_opt
                    (fun c -> c.Ts.kind = "heredoc_start")
                    (Ts.named_children parent)
                with
                | None -> raise Literal_bail
                | Some d -> (
                    match Ts.node_text script d with
                    | Some t -> t
                    | None -> raise Literal_bail)
              in
              let quoted =
                contains_sub delimiter "'"
                || contains_sub delimiter "\""
                || contains_sub delimiter "\\"
              in
              let strip_tabs =
                List.exists
                  (fun c -> c.Ts.kind = "<<-")
                  parent.Ts.children
              in
              let start = ref node.Ts.start_byte in
              let segments =
                List.filter
                  (fun (child, _) ->
                    (not quoted) && child.Ts.kind <> "heredoc_content")
                  (children_ctx node ctx)
              in
              let emit_segment end_byte =
                let text =
                  String.sub script !start (end_byte - !start)
                in
                let text =
                  if strip_tabs then
                    (* split_inclusive('\n'), trim leading
                       tabs per line *)
                    let buf = Buffer.create (String.length text) in
                    let at_line_start = ref true in
                    String.iter
                      (fun c ->
                        if !at_line_start && c = '\t' then ()
                        else begin
                          Buffer.add_char buf c;
                          at_line_start := c = '\n'
                        end)
                      text;
                    Buffer.contents buf
                  else text
                in
                let buf = Buffer.create (String.length text) in
                let i = ref 0 in
                let n = String.length text in
                while !i < n do
                  let c = text.[!i] in
                  if (not quoted) && c = '\\' && !i + 1 < n then begin
                    let next = text.[!i + 1] in
                    if next = '\n' then i := !i + 2
                    else if next = '$' || next = '`' || next = '\\' then begin
                      Buffer.add_char buf next;
                      i := !i + 2
                    end
                    else begin
                      Buffer.add_char buf c;
                      incr i
                    end
                  end
                  else begin
                    Buffer.add_char buf c;
                    incr i
                  end
                done;
                push_word (Buffer.contents buf)
              in
              List.iter
                (fun (child, child_ctx) ->
                  emit_segment child.Ts.start_byte;
                  start := child.Ts.end_byte;
                  pending := (child, child_ctx, quoting) :: !pending)
                segments;
              emit_segment node.Ts.end_byte;
              ignore parent_ctx
            end
            else begin
              (* command declaration detection *)
              let command_words = ref [] in
              let declaration =
                if node.Ts.kind <> "command" then None
                else begin
                  let name_node = Ts.child_by_field_name node "name" in
                  let arguments =
                    List.filter
                      (fun c -> c.Ts.field_name = Some "argument")
                      node.Ts.children
                  in
                  let ordered =
                    (match name_node with
                    | Some n -> [ n ]
                    | None -> [])
                    @ arguments
                  in
                  List.iter
                    (fun argument ->
                      let word =
                        literal_word_bytes_ctx argument
                          (ctx_of_child node ctx argument)
                          script shell_type quoting
                      in
                      match !command_words with
                      | (prev_range, prev_word) :: rest
                        when shell_type = Spawn_env.Shell_zsh
                             && has_continuation_gap script
                                  (snd prev_range) argument.Ts.start_byte ->
                          let merged =
                            match (prev_word, word) with
                            | Some a, Some b -> Some (a ^ b)
                            | _ -> None
                          in
                          command_words :=
                            ((fst prev_range, argument.Ts.end_byte), merged)
                            :: rest
                      | _ ->
                          command_words :=
                            ( (argument.Ts.start_byte, argument.Ts.end_byte),
                              word )
                            :: !command_words)
                    ordered;
                  command_words := List.rev !command_words;
                  let args =
                    List.map
                      (fun (_, w) -> Option.map utf8_lossy w)
                      !command_words
                  in
                  let rec resolve = function
                    | Some
                        ( ( "alias" | "declare" | "typeset" | "local"
                          | "readonly" | "export" ) as name )
                      :: _ ->
                        Some name
                    | Some ("noglob" | "-") :: rest
                      when shell_type = Spawn_env.Shell_zsh ->
                        resolve rest
                    | Some "time" :: rest ->
                        let rest =
                          if
                            shell_type = Spawn_env.Shell_bash
                            && (match rest with
                               | Some "-p" :: _ -> true
                               | _ -> false)
                          then List.tl rest
                          else rest
                        in
                        resolve rest
                    | Some (("builtin" | "command") as prefix) :: rest ->
                        let rest =
                          if prefix = "command" then
                            let rec skip_p = function
                              | Some a :: tl
                                when starts_with ~prefix:"-" a
                                     && String.length a > 1
                                     && String.for_all (fun c -> c = 'p')
                                          (String.sub a 1
                                             (String.length a - 1)) ->
                                  skip_p tl
                              | l -> l
                            in
                            skip_p rest
                          else rest
                        in
                        let rest =
                          if
                            (prefix = "command"
                            || prefix = "builtin"
                               && shell_type <> Spawn_env.Shell_zsh)
                            && (match rest with
                               | Some "--" :: _ -> true
                               | _ -> false)
                          then List.tl rest
                          else rest
                        in
                        resolve rest
                    | _ -> None
                  in
                  resolve args
                end
              in
              let is_alias = declaration = Some "alias" in
              let may_initialize_array =
                shell_type = Spawn_env.Shell_bash
                && (node.Ts.kind = "declaration_command"
                   || (declaration <> None && not is_alias))
              in
              if is_alias || may_initialize_array then
                List.iter
                  (fun (argument, argument_ctx) ->
                    let contained =
                      List.exists
                        (fun ((rs, re), _) ->
                          rs < argument.Ts.start_byte
                          && argument.Ts.end_byte <= re)
                        !command_words
                    in
                    if not contained then begin
                      let continued =
                        List.find_opt
                          (fun ((rs, re), _) ->
                            rs = argument.Ts.start_byte
                            && re > argument.Ts.end_byte)
                          !command_words
                      in
                      let assignment =
                        let direct =
                          match continued with
                          | Some (_, w) -> w
                          | None ->
                              literal_word_bytes_ctx argument argument_ctx
                                script shell_type quoting
                        in
                        match direct with
                        | Some _ -> direct
                        | None ->
                            (* static fragments of a dynamic
                               continued argument *)
                            let end_byte =
                              match continued with
                              | Some ((_, re), _) -> re
                              | None -> argument.Ts.end_byte
                            in
                            let siblings =
                              match ctx.parent with
                              | Some (parent, _) ->
                                  Ts.named_children parent
                              | None -> [ argument ]
                            in
                            let rec from_arg = function
                              | x :: rest when x == argument ->
                                  x :: rest
                              | _ :: rest -> from_arg rest
                              | [] -> []
                            in
                            let pieces =
                              List.filter
                                (fun p -> p.Ts.end_byte <= end_byte)
                                (from_arg siblings)
                            in
                            let stack = ref (List.rev pieces) in
                            let word = Buffer.create 32 in
                            let ok = ref true in
                            while !ok && !stack <> [] do
                              let piece =
                                match !stack with
                                | x :: rest ->
                                    stack := rest;
                                    x
                                | [] -> assert false
                              in
                              match
                                literal_word_bytes_ctx piece
                                  (match ctx.parent with
                                  | Some (parent, pctx) ->
                                      ctx_of_child parent pctx piece
                                  | None -> root_ctx)
                                  script shell_type quoting
                              with
                              | Some lit -> Buffer.add_string word lit
                              | None -> (
                                  match piece.Ts.kind with
                                  | "variable_assignment" -> (
                                      Buffer.add_string word "_=";
                                      match
                                        Ts.child_by_field_name piece "value"
                                      with
                                      | Some v -> stack := v :: !stack
                                      | None -> ok := false)
                                  | "concatenation" | "string" ->
                                      stack :=
                                        List.rev (Ts.named_children piece)
                                        @ !stack
                                  | "string_content" -> (
                                      match Ts.node_text script piece with
                                      | None -> ok := false
                                      | Some text -> (
                                          match
                                            shlex_split ("\"" ^ text ^ "\"")
                                          with
                                          | Some [ lit ] ->
                                              Buffer.add_string word lit
                                          | _ -> ok := false))
                                  | "simple_expansion" | "expansion"
                                  | "command_substitution"
                                  | "process_substitution"
                                  | "arithmetic_expansion" ->
                                      Buffer.add_string word
                                        "${__codex_snapshot_dynamic}"
                                  | _ -> ok := false)
                            done;
                            if !ok then Some (Buffer.contents word)
                            else None
                      in
                      match assignment with
                      | None -> ()
                      | Some bytes -> (
                          let assignment = utf8_lossy bytes in
                          match split_once assignment "=" with
                          | None -> ()
                          | Some (_, body) ->
                              let body =
                                if may_initialize_array then
                                  let marker =
                                    "${__codex_snapshot_dynamic}"
                                  in
                                  let body =
                                    if starts_with ~prefix:marker body then
                                      String.sub body
                                        (String.length marker)
                                        (String.length body
                                         - String.length marker)
                                    else body
                                  in
                                  let body =
                                    if ends_with ~suffix:marker body then
                                      String.sub body 0
                                        (String.length body
                                         - String.length marker)
                                    else body
                                  in
                                  if
                                    starts_with ~prefix:"(" body
                                    && ends_with ~suffix:")" body
                                  then Some ("_=" ^ body)
                                  else None
                                else Some body
                              in
                              (match body with
                              | None -> ()
                              | Some body ->
                                  List.iter
                                    (fun q ->
                                      if
                                        not
                                          (List.mem (body, q)
                                             !checked_aliases)
                                      then begin
                                        checked_aliases :=
                                          (body, q) :: !checked_aliases;
                                        match
                                          literal_words_with_quoting
                                            ~parse_shell body shell_type
                                            (Parsing_deferred q)
                                            checked_aliases
                                        with
                                        | None -> raise Literal_bail
                                        | Some ws -> extend_words ws
                                      end)
                                    (deferred_modes shell_type)))
                    end)
                  (children_ctx node ctx);
              (* continued zsh sibling pieces *)
              let pieces = ref [ (node, ctx) ] in
              if
                shell_type = Spawn_env.Shell_zsh
                && (match ctx.prev_named with
                   | None -> true
                   | Some prev ->
                       not
                         (has_continuation_gap script prev.Ts.end_byte
                            node.Ts.start_byte))
              then begin
                let rec collect prev prev_ctx =
                  match prev_ctx.next_named with
                  | Some next
                    when has_continuation_gap script prev.Ts.end_byte
                           next.Ts.start_byte ->
                      let next_ctx =
                        match ctx.parent with
                        | Some (parent, pctx) ->
                            ctx_of_child parent pctx next
                        | None -> root_ctx
                      in
                      pieces := !pieces @ [ (next, next_ctx) ];
                      collect next next_ctx
                  | _ -> ()
                in
                collect node ctx
              end;
              let continued = List.length !pieces > 1 in
              let skip_children = ref false in
              if node.Ts.kind = "ansi_c_string" then begin
                (match Ts.node_text script node with
                | None -> raise Literal_bail
                | Some text -> (
                    match decode_ansi_c text shell_type quoting with
                    | None -> raise Literal_bail
                    | Some w -> push_word w));
                if not continued then skip_children := true
              end
              else
                (match
                   literal_word_bytes_ctx node ctx script shell_type quoting
                 with
                | Some w ->
                    push_word (utf8_lossy w);
                    if not continued then skip_children := true
                | None -> ());
              if not !skip_children then begin
                if
                  continued || node.Ts.kind = "string"
                  || node.Ts.kind = "concatenation"
                then begin
                  (* Join adjacent static pieces, never
                     across an expansion. *)
                  let stack = ref (List.rev !pieces) in
                  let literal = Buffer.create 32 in
                  let raw_string_end = ref None in
                  let flush () =
                    if Buffer.length literal > 0 then begin
                      push_word (utf8_lossy (Buffer.contents literal));
                      Buffer.clear literal
                    end
                  in
                  while !stack <> [] do
                    let piece, piece_ctx =
                      match !stack with
                      | x :: rest ->
                          stack := rest;
                          x
                      | [] -> assert false
                    in
                    match
                      literal_word_bytes_ctx piece piece_ctx script
                        shell_type quoting
                    with
                    | Some w ->
                        if
                          quoting = Quoting_zsh_rc_quotes
                          && piece.Ts.kind = "raw_string"
                          && !raw_string_end = Some piece.Ts.start_byte
                        then Buffer.add_char literal '\'';
                        Buffer.add_string literal w;
                        raw_string_end :=
                          if piece.Ts.kind = "raw_string" then
                            Some piece.Ts.end_byte
                          else None
                    | None -> (
                        match piece.Ts.kind with
                        | "variable_assignment" ->
                            flush ();
                            (* Only the value can continue
                               into the next word. *)
                            (match Ts.child_by_field_name piece "value" with
                            | Some v ->
                                stack :=
                                  (v, ctx_of_child piece piece_ctx v)
                                  :: !stack
                            | None -> ())
                        | "string_content" -> (
                            match Ts.node_text script piece with
                            | None -> raise Literal_bail
                            | Some content -> (
                                match shlex_split ("\"" ^ content ^ "\"") with
                                | Some [ w ] ->
                                    Buffer.add_string literal w
                                | _ -> raise Literal_bail))
                        | "string" | "concatenation" | "command_name" ->
                            if
                              shell_type = Spawn_env.Shell_zsh
                              && (match piece_ctx.prev_sibling with
                                 | Some prev ->
                                     prev.Ts.kind = "$"
                                     && prev.Ts.end_byte
                                        = piece.Ts.start_byte
                                 | None -> false)
                            then Buffer.add_char literal '$';
                            stack :=
                              List.rev (children_ctx piece piece_ctx)
                              @ !stack
                        | _ -> flush ())
                  done;
                  flush ()
                end;
                push_batch
                  (List.map
                     (fun (child, child_ctx) -> (child, child_ctx, quoting))
                     (children_ctx node ctx))
              end
            end
          end
        done;
        Some (List.rev !words)
      with Literal_bail -> None)

(* literal_words: bash-backed sh parses as bash; snapshot
   pass, then bash/sh also a LegacyBash deferred pass over
   the whole script (deferred bodies may run under the
   legacy quoting). *)
let literal_words ~parse_shell script shell_type =
  let shell_type =
    if
      shell_type = Spawn_env.Shell_sh
      && starts_with ~prefix:bash_sh_snapshot_header script
    then Spawn_env.Shell_bash
    else shell_type
  in
  let checked_aliases = ref [] in
  match
    literal_words_with_quoting ~parse_shell script shell_type
      Parsing_snapshot checked_aliases
  with
  | None -> None
  | Some words ->
      if
        shell_type = Spawn_env.Shell_bash
        || shell_type = Spawn_env.Shell_sh
      then
        match
          literal_words_with_quoting ~parse_shell script shell_type
            (Parsing_deferred Quoting_legacy_bash)
            checked_aliases
        with
        | None -> None
        | Some extra -> Some (words @ extra)
      else Some words
