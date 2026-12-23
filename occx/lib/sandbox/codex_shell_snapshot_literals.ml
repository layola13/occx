(* Shell snapshot literal-word decoder (shell-command, sandbox
   side). Transcription only: no shell is spawned, no snapshot is
   captured or replayed, no differential check runs here. 12h
   hard rule to 2026-12-24 07:36 CST.

   Upstream (codex 52baeae):
   shell-command/src/shell_snapshot_literals.rs (715) transcribed
   as executable pure semantics over a CST projection -- Quoting
   modes and deferred-mode selection, literal_words entry
   (bash-backed-sh header promotion, snapshot pass plus the
   LegacyBash second pass), the pending-stack walk (rcquotes
   command tracking, backtick escape-layer removal with deferred
   reparse, heredoc static-segment decoding, declaration-name
   resolution through noglob/time/builtin/command prefixes,
   alias and bash array-initializer reparse with the dynamic
   placeholder splice, zsh continuation-gap piece joining,
   adjacent static-piece joining that never crosses an
   expansion), literal_word_bytes node-kind dispatch, and
   decode_ansi_c_bytes with zsh control/meta byte modifiers and
   bash extended UTF-8 emission. try_parse_shell (tree-sitter
   grammar binding) is the injected seam: callers supply the CST
   projection below, exactly the shape the upstream walk reads
   (kind, byte range, named/all children, name/argument/value
   fields, sibling and parent relations derived from the tree).

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): shlex_split_exact from
   Codex_seccomp_domain_policy for the shlex::split calls, the
   snapshot header constant shape from Codex_shell_snapshot.
   ococ checked: no shell-snapshot literal decoder (tool_bash
   carries opencode semantics, CONTRACT section 6). New-written:
   everything else. Verbatim-copy registration: quoting-mode
   rules, escape tables, placeholder spelling, declaration
   prefix sets, and fail-closed None arms are copied 1:1. *)

(* ---- shell type + quoting modes ---- *)

type shell_type = Bash | Zsh | Sh | Power_shell | Cmd

type quoting = Posix | Legacy_bash | Zsh_rc_quotes

(* Quoting::deferred_modes: bash/sh defer under Posix and
   LegacyBash; every other shell under Posix and ZshRcQuotes. *)
let deferred_modes shell_type =
  match shell_type with
  | Bash | Sh -> [ Posix; Legacy_bash ]
  | Zsh | Power_shell | Cmd -> [ Posix; Zsh_rc_quotes ]

type parsing = Snapshot | Deferred of quoting

let bash_sh_snapshot_header = "# Snapshot file\n# Bash-backed sh\n"

let dynamic_placeholder = "${__codex_snapshot_dynamic}"

(* ---- CST projection (try_parse_shell seam) ---- *)

type cst_node = {
  node_id : int;
  node_kind : string;
  node_start : int;
  node_end : int;
  named_children : cst_node list;
  all_children : cst_node list;
  name_field : cst_node option;
  argument_fields : cst_node list;
  value_field : cst_node option;
}

let make_node ~id ~kind ~start_byte ~end_byte ?(named = [])
    ?(children = []) ?name_field ?(arguments = []) ?value_field () =
  {
    node_id = id;
    node_kind = kind;
    node_start = start_byte;
    node_end = end_byte;
    named_children = named;
    all_children =
      (if children = [] then named else children);
    name_field;
    argument_fields = arguments;
    value_field;
  }

(* Parent / sibling relations derived once per tree, mirroring
   tree-sitter Node::parent, prev/next_named_sibling and
   prev_sibling. *)
type tree_index = {
  parent_of : (int, cst_node) Hashtbl.t;
  prev_named_of : (int, cst_node) Hashtbl.t;
  next_named_of : (int, cst_node) Hashtbl.t;
  prev_sibling_of : (int, cst_node) Hashtbl.t;
}

let index_tree root =
  let index =
    {
      parent_of = Hashtbl.create 64;
      prev_named_of = Hashtbl.create 64;
      next_named_of = Hashtbl.create 64;
      prev_sibling_of = Hashtbl.create 64;
    }
  in
  let rec walk node =
    let rec link_named = function
      | a :: (b :: _ as rest) ->
          Hashtbl.replace index.next_named_of a.node_id b;
          Hashtbl.replace index.prev_named_of b.node_id a;
          link_named rest
      | _ -> ()
    in
    link_named node.named_children;
    let rec link_all = function
      | a :: (b :: _ as rest) ->
          Hashtbl.replace index.prev_sibling_of b.node_id a;
          link_all rest
      | _ -> ()
    in
    link_all node.all_children;
    List.iter
      (fun child ->
        Hashtbl.replace index.parent_of child.node_id node;
        walk child)
      node.all_children
  in
  walk root;
  index

let parent index node = Hashtbl.find_opt index.parent_of node.node_id

let prev_named_sibling index node =
  Hashtbl.find_opt index.prev_named_of node.node_id

let next_named_sibling index node =
  Hashtbl.find_opt index.next_named_of node.node_id

let prev_sibling index node =
  Hashtbl.find_opt index.prev_sibling_of node.node_id

let node_text script node =
  if
    node.node_start < 0 || node.node_end < node.node_start
    || node.node_end > String.length script
  then None
  else
    Some
      (String.sub script node.node_start
         (node.node_end - node.node_start))

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let strip_prefix ~prefix s =
  if starts_with ~prefix s then
    Some
      (String.sub s (String.length prefix)
         (String.length s - String.length prefix))
  else None

let strip_suffix ~suffix s =
  if ends_with ~suffix s then
    Some (String.sub s 0 (String.length s - String.length suffix))
  else None

let lossy bytes = bytes (* from_utf8_lossy projection: bytes kept *)

(* ---- ANSI-C decoding ---- *)

type meta_order = Before_control | After_control

type zsh_byte_modifiers = {
  mutable mod_control : bool;
  mutable mod_meta : meta_order option;
}

(* ZshByteModifiers::apply: escape order matters for control-?
   and bytes whose high bit is already set. *)
let apply_modifiers modifiers byte =
  let meta = modifiers.mod_meta in
  modifiers.mod_meta <- None;
  let byte =
    match meta with
    | Some Before_control -> byte lor 0x80
    | _ -> byte
  in
  let byte =
    if modifiers.mod_control then begin
      modifiers.mod_control <- false;
      if byte = Char.code '?' then 0x7f else byte land 0x9f
    end
    else byte
  in
  match meta with
  | Some After_control -> byte lor 0x80
  | _ -> byte

let utf8_encode_codepoint value =
  let buf = Buffer.create 4 in
  if value < 0x80 then Buffer.add_char buf (Char.chr value)
  else if value < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (value lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (value land 0x3f)))
  end
  else if value < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (value lsr 12)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((value lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (value land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (value lsr 18)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((value lsr 12) land 0x3f)));
    Buffer.add_char buf
      (Char.chr (0x80 lor ((value lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (value land 0x3f)))
  end;
  Buffer.contents buf

let is_valid_scalar value =
  value >= 0 && value <= 0x10ffff
  && not (value >= 0xd800 && value <= 0xdfff)

(* Bash extended UTF-8 for \u / \U values char::from_u32
   rejects, including surrogate and 5/6-byte values; values past
   0x7fffffff emit nothing. *)
let bash_extended_utf8 value =
  let length =
    if value <= 0xffff then 3
    else if value <= 0x1fffff then 4
    else if value <= 0x3ffffff then 5
    else if value <= 0x7fffffff then 6
    else 0
  in
  if length = 0 then ""
  else
    let bytes = Bytes.make length '\000' in
    let remaining = ref value in
    for index = length - 1 downto 1 do
      Bytes.set bytes index
        (Char.chr (0x80 lor (!remaining land 0x3f)));
      remaining := !remaining lsr 6
    done;
    Bytes.set bytes 0
      (Char.chr ((0xff lsl (8 - length)) land 0xff lor !remaining));
    Bytes.to_string bytes

(* decode_ansi_c_bytes: body after $' and before the closing
   quote; bash tolerates a missing closing quote (array-shaped
   scalar templates), zsh does not tolerate a trailing
   backslash. Modifiers apply to the first byte of each
   multi-byte character only, and stay pending across Unicode
   escapes in zsh. *)
let decode_ansi_c_bytes raw shell_type quoting =
  match strip_prefix ~prefix:"$'" raw with
  | None -> None
  | Some body -> (
      let body =
        match strip_suffix ~suffix:"'" body with
        | Some stripped -> Some stripped
        | None -> if shell_type = Bash then Some body else None
      in
      match body with
      | None -> None
      | Some body ->
          let n = String.length body in
          let pos = ref 0 in
          let decoded = Buffer.create n in
          let modifiers = { mod_control = false; mod_meta = None } in
          let failed = ref false in
          let push_byte byte =
            Buffer.add_char decoded
              (Char.chr (apply_modifiers modifiers byte land 0xff))
          in
          let push_text text =
            if String.length text > 0 then begin
              push_byte (Char.code text.[0]);
              Buffer.add_substring decoded text 1
                (String.length text - 1)
            end
          in
          let digit_value radix c =
            let value =
              if c >= '0' && c <= '9' then Char.code c - Char.code '0'
              else if c >= 'a' && c <= 'f' then
                Char.code c - Char.code 'a' + 10
              else if c >= 'A' && c <= 'F' then
                Char.code c - Char.code 'A' + 10
              else -1
            in
            if value >= 0 && value < radix then Some value else None
          in
          while !pos < n && not !failed do
            let character = body.[!pos] in
            incr pos;
            if character <> '\\' then begin
              (* One UTF-8 scalar: modifiers touch its first
                 byte, the rest pass through. *)
              let width =
                let lead = Char.code character in
                if lead < 0x80 then 1
                else if lead < 0xe0 then 2
                else if lead < 0xf0 then 3
                else 4
              in
              let width = min width (n - !pos + 1) in
              push_text (String.sub body (!pos - 1) width);
              pos := !pos + width - 1
            end
            else if !pos >= n then begin
              if shell_type = Zsh then failed := true
              else Buffer.add_char decoded '\\'
            end
            else begin
              let escape = body.[!pos] in
              incr pos;
              match escape with
              | 'a' -> push_byte 7
              | 'b' -> push_byte 8
              | 'e' | 'E' -> push_byte 27
              | 'f' -> push_byte 12
              | 'n' -> push_byte (Char.code '\n')
              | 'r' -> push_byte (Char.code '\r')
              | 't' -> push_byte (Char.code '\t')
              | 'v' -> push_byte 11
              | '\\' | '\'' | '"' | '?' ->
                  push_byte (Char.code escape)
              | 'c' when shell_type <> Zsh ->
                  if !pos >= n then begin
                    Buffer.add_char decoded '\\';
                    if quoting <> Legacy_bash then
                      Buffer.add_char decoded 'c'
                  end
                  else begin
                    let character = body.[!pos] in
                    incr pos;
                    (* Bash 3.2 leaves the second backslash;
                       newer Bash consumes the pair. *)
                    if
                      character = '\\' && quoting <> Legacy_bash
                      && !pos < n && body.[!pos] = '\\'
                    then incr pos;
                    push_byte
                      (if character = '?' then 127
                       else Char.code character land 31)
                  end
              | ('C' | 'M') when shell_type = Zsh ->
                  if !pos < n && body.[!pos] = '-' then incr pos;
                  if escape = 'C' then modifiers.mod_control <- true
                  else
                    modifiers.mod_meta <-
                      Some
                        (if modifiers.mod_control then Before_control
                         else After_control)
              | '0' .. '7' | 'x' | 'u' | 'U' ->
                  if
                    (escape = 'u' || escape = 'U')
                    && quoting = Legacy_bash
                  then begin
                    Buffer.add_char decoded '\\';
                    Buffer.add_char decoded escape
                  end
                  else begin
                    let radix, digits =
                      match escape with
                      | 'x' -> (16, 2)
                      | 'u' -> (16, 4)
                      | 'U' -> (16, 8)
                      | _ -> (8, 2)
                    in
                    let value = ref 0 in
                    let found = ref false in
                    (match digit_value 8 escape with
                     | Some initial ->
                         value := initial;
                         found := true
                     | None -> ());
                    let consumed = ref 0 in
                    let continue = ref true in
                    while !continue && !consumed < digits do
                      if !pos < n then
                        match digit_value radix body.[!pos] with
                        | Some digit ->
                            incr pos;
                            incr consumed;
                            value := (!value * radix) + digit;
                            found := true
                        | None -> continue := false
                      else continue := false
                    done;
                    if not !found then begin
                      if shell_type = Zsh then failed := true
                      else begin
                        Buffer.add_char decoded '\\';
                        Buffer.add_char decoded escape
                      end
                    end
                    else if escape = 'u' || escape = 'U' then begin
                      if is_valid_scalar !value then
                        (* Zsh leaves byte modifiers pending
                           across Unicode escapes: no apply. *)
                        Buffer.add_string decoded
                          (utf8_encode_codepoint !value)
                      else if shell_type = Zsh then failed := true
                      else
                        Buffer.add_string decoded
                          (bash_extended_utf8 !value)
                    end
                    else push_byte (!value land 0xff)
                  end
              | _ ->
                  if shell_type <> Zsh then
                    Buffer.add_char decoded '\\';
                  push_text (String.make 1 escape)
            end
          done;
          if !failed then None else Some (Buffer.contents decoded))

let decode_ansi_c raw shell_type quoting =
  match decode_ansi_c_bytes raw shell_type quoting with
  | Some bytes -> Some (lossy bytes)
  | None -> None

(* ---- literal_word_bytes ---- *)

let shlex_split = Codex_seccomp_domain_policy.shlex_split_exact

let rec literal_word_bytes index script shell_type quoting node =
  let word =
    match node.node_kind with
    | "command_name" -> (
        match node.named_children with
        | name :: _ ->
            literal_word_bytes index script shell_type quoting name
        | [] -> None)
    | "concatenation" ->
        let raw_string_end = ref None in
        let buf = Buffer.create 16 in
        let ok = ref true in
        List.iter
          (fun child ->
            if !ok then
              match
                literal_word_bytes index script shell_type quoting child
              with
              | None -> ok := false
              | Some piece ->
                  (* RC_QUOTES treats adjacent single-quoted
                     strings as one quoted apostrophe. *)
                  if
                    quoting = Zsh_rc_quotes
                    && child.node_kind = "raw_string"
                    && !raw_string_end = Some child.node_start
                  then Buffer.add_char buf '\'';
                  Buffer.add_string buf piece;
                  raw_string_end :=
                    if child.node_kind = "raw_string" then
                      Some child.node_end
                    else None)
          node.named_children;
        if !ok then Some (Buffer.contents buf) else None
    | "ansi_c_string" -> (
        match node_text script node with
        | Some text -> decode_ansi_c_bytes text shell_type quoting
        | None -> None)
    | "word" | "number" | "string" | "raw_string" -> (
        if
          List.exists
            (fun child -> child.node_kind <> "string_content")
            node.named_children
        then None
        else
          match node_text script node with
          | None -> None
          | Some text ->
              let rec context node =
                match parent index node with
                | Some p
                  when p.node_kind = "expansion"
                       || p.node_kind = "concatenation" ->
                    context p
                | other -> other
              in
              let words =
                if
                  shell_type = Zsh && node.node_kind = "word"
                  && (match context node with
                      | Some p -> p.node_kind = "string"
                      | None -> false)
                then shlex_split ("\"" ^ text ^ "\"")
                else shlex_split text
              in
              (match words with
               | Some [ word ] -> Some word
               | _ -> None))
    | _ -> None
  in
  match word with
  | None -> None
  | Some word ->
      (* Zsh $"..." keeps the dollar as a literal prefix. *)
      if
        shell_type = Zsh
        && (node.node_kind = "string"
            || node.node_kind = "concatenation")
        && (match prev_sibling index node with
            | Some previous ->
                previous.node_kind = "$"
                && previous.node_end = node.node_start
            | None -> false)
      then Some ("$" ^ word)
      else Some word

let literal_word index script shell_type quoting node =
  match literal_word_bytes index script shell_type quoting node with
  | Some bytes -> Some (lossy bytes)
  | None -> None

(* has_continuation_gap: the gap is one or more backslash-newline
   pairs and nothing else. *)
let has_continuation_gap script left_end right_start =
  if right_start <= left_end then false
  else
    let gap = String.sub script left_end (right_start - left_end) in
    let n = String.length gap in
    n mod 2 = 0
    &&
    let rec go i =
      i >= n || (gap.[i] = '\\' && gap.[i + 1] = '\n' && go (i + 2))
    in
    go 0

(* ---- declaration-name resolution ---- *)

(* Walk command words through noglob/- (zsh), time [-p] (bash),
   builtin/command [-p...] [--] prefixes to a declaration name. *)
let declaration_name shell_type command_words =
  let arguments =
    List.map
      (fun (_, word) ->
        match word with Some bytes -> Some (lossy bytes) | None -> None)
      command_words
  in
  let rec resolve = function
    | [] -> None
    | Some name :: _rest
      when List.mem name
             [ "alias"; "declare"; "typeset"; "local"; "readonly";
               "export" ] ->
        Some name
    | Some ("noglob" | "-") :: rest when shell_type = Zsh ->
        resolve rest
    | Some "time" :: rest ->
        let rest =
          match rest with
          | Some "-p" :: tail when shell_type = Bash -> tail
          | _ -> rest
        in
        resolve rest
    | Some prefix :: rest when prefix = "builtin" || prefix = "command" ->
        let rec drop_p = function
          | Some argument :: tail
            when prefix = "command"
                 && starts_with ~prefix:"-" argument
                 && String.length argument > 1
                 && (let rec all_p i =
                       i >= String.length argument
                       || (argument.[i] = 'p' && all_p (i + 1))
                     in
                     all_p 1) ->
              drop_p tail
          | other -> other
        in
        let rest = drop_p rest in
        let rest =
          match rest with
          | Some "--" :: tail
            when prefix = "command"
                 || (prefix = "builtin" && shell_type <> Zsh) ->
              tail
          | _ -> rest
        in
        resolve rest
    | _ -> None
  in
  resolve arguments

(* ---- the pending-stack walk ---- *)

(* Backtick body: remove one escape layer before the command
   body is parsed; escaped quote unescapes only inside double quotes. *)
let backtick_unescape body ~in_double_quotes =
  let n = String.length body in
  let buf = Buffer.create n in
  let rec go i =
    if i < n then
      if body.[i] = '\\' && i + 1 < n then
        match body.[i + 1] with
        | '\n' -> go (i + 2)
        | '$' | '`' | '\\' ->
            Buffer.add_char buf body.[i + 1];
            go (i + 2)
        | '"' when in_double_quotes ->
            Buffer.add_char buf '"';
            go (i + 2)
        | _ ->
            Buffer.add_char buf body.[i];
            go (i + 1)
      else begin
        Buffer.add_char buf body.[i];
        go (i + 1)
      end
  in
  go 0;
  Buffer.contents buf

(* Heredoc static segment: strip leading tabs per line for <<-,
   then remove the \$ \` \\ and backslash-newline layer when the
   delimiter is unquoted. *)
let heredoc_segment_decode text ~quoted ~strip_tabs =
  let text =
    if strip_tabs then
      let lines = String.split_on_char '\n' text in
      let stripped =
        List.mapi
          (fun i line ->
            if i = List.length lines - 1 && line = "" then line
            else
              let rec drop j =
                if j < String.length line && line.[j] = '\t' then
                  drop (j + 1)
                else j
              in
              let start = drop 0 in
              String.sub line start (String.length line - start))
          lines
      in
      String.concat "\n" stripped
    else text
  in
  if quoted then text
  else
    let n = String.length text in
    let buf = Buffer.create n in
    let rec go i =
      if i < n then
        if text.[i] = '\\' && i + 1 < n then
          match text.[i + 1] with
          | '\n' -> go (i + 2)
          | '$' | '`' | '\\' ->
              Buffer.add_char buf text.[i + 1];
              go (i + 2)
          | _ ->
              Buffer.add_char buf text.[i];
              go (i + 1)
        else begin
          Buffer.add_char buf text.[i];
          go (i + 1)
        end
    in
    go 0;
    Buffer.contents buf

(* literal_words_with_quoting over an injected parse: parse
   maps a script to its CST root, None on grammar failure
   (try_parse_shell). checked_aliases is shared across the
   whole literal_words call so alias bodies parse once per
   quoting mode. Any None from a nested reparse fails the
   whole extraction (the ? chain upstream). *)
let rec literal_words_with_quoting ~parse script shell_type parsing
    checked_aliases =
  match parse script with
  | None -> None
  | Some root ->
      let index = index_tree root in
      let quoting =
        ref
          (match parsing with
           | Snapshot -> Posix
           | Deferred quoting -> quoting)
      in
      let pending = ref [] in
      (* Zsh snapshots emit function definitions before
         restoring options and aliases: rcquotes commands flip
         the quoting for following top-level nodes. *)
      List.iter
        (fun node ->
          (match parsing with
           | Snapshot when node.node_kind = "command" -> (
               match node_text script node with
               | Some "setopt rcquotes" -> quoting := Zsh_rc_quotes
               | Some "unsetopt rcquotes" -> quoting := Posix
               | _ -> ())
           | _ -> ());
          pending := (node, !quoting) :: !pending)
        root.named_children;
      let words = ref [] in
      let checked_nodes = Hashtbl.create 64 in
      let failed = ref false in
      let push_word word = words := !words @ [ word ] in
      let reparse_deferred body =
        List.iter
          (fun quoting ->
            if not !failed then
              if not (Hashtbl.mem checked_aliases (body, quoting)) then begin
                Hashtbl.replace checked_aliases (body, quoting) ();
                match
                  literal_words_with_quoting ~parse body shell_type
                    (Deferred quoting) checked_aliases
                with
                | Some nested -> words := !words @ nested
                | None -> failed := true
              end)
          (deferred_modes shell_type)
      in
      while !pending <> [] && not !failed do
        let node, quoting = List.hd !pending in
        pending := List.tl !pending;
        if Hashtbl.mem checked_nodes (node.node_id, quoting) then ()
        else begin
          Hashtbl.replace checked_nodes (node.node_id, quoting) ();
          if
            node.node_kind = "command_substitution"
            || node.node_kind = "process_substitution"
          then begin
            match node_text script node with
            | Some text
              when starts_with ~prefix:"`" text
                   && ends_with ~suffix:"`" text
                   && String.length text >= 2 ->
                let body =
                  String.sub text 1 (String.length text - 2)
                in
                let rec context node =
                  match parent index node with
                  | Some p
                    when shell_type = Zsh
                         && (p.node_kind = "expansion"
                             || p.node_kind = "concatenation") ->
                      context p
                  | other -> other
                in
                let in_double_quotes =
                  match context node with
                  | Some p -> p.node_kind = "string"
                  | None -> false
                in
                reparse_deferred
                  (backtick_unescape body ~in_double_quotes)
            | _ ->
                (* Deferred bodies may be parsed after the
                   snapshot restores RC_QUOTES. *)
                List.iter
                  (fun child ->
                    List.iter
                      (fun quoting ->
                        pending := (child, quoting) :: !pending)
                      (deferred_modes shell_type))
                  node.named_children
          end
          else if node.node_kind = "heredoc_body" then begin
            match parent index node with
            | None -> failed := true
            | Some parent_node -> (
                let delimiter_node =
                  List.find_opt
                    (fun child -> child.node_kind = "heredoc_start")
                    parent_node.named_children
                in
                match delimiter_node with
                | None -> failed := true
                | Some delimiter_node -> (
                    match node_text script delimiter_node with
                    | None -> failed := true
                    | Some delimiter ->
                        let quoted =
                          String.contains delimiter '\''
                          || String.contains delimiter '"'
                          || String.contains delimiter '\\'
                        in
                        let strip_tabs =
                          List.exists
                            (fun child -> child.node_kind = "<<-")
                            parent_node.all_children
                        in
                        let boundaries =
                          List.filter
                            (fun child ->
                              (not quoted)
                              && child.node_kind <> "heredoc_content")
                            node.named_children
                        in
                        let start = ref node.node_start in
                        List.iter
                          (fun boundary ->
                            let text =
                              String.sub script !start
                                (boundary.node_start - !start)
                            in
                            push_word
                              (heredoc_segment_decode text ~quoted
                                 ~strip_tabs);
                            start := boundary.node_end;
                            pending := (boundary, quoting) :: !pending)
                          boundaries;
                        let text =
                          String.sub script !start
                            (node.node_end - !start)
                        in
                        push_word
                          (heredoc_segment_decode text ~quoted
                             ~strip_tabs)))
          end
          else begin
            (* Command words with zsh continuation joining. *)
            let command_words = ref [] in
            let declaration =
              if node.node_kind = "command" then begin
                let arguments =
                  (match node.name_field with
                   | Some name -> [ name ]
                   | None -> [])
                  @ node.argument_fields
                in
                List.iter
                  (fun argument ->
                    let word =
                      literal_word_bytes index script shell_type
                        quoting argument
                    in
                    match !command_words with
                    | (prev_start, prev_end, prev_word) :: rest
                      when shell_type = Zsh
                           && has_continuation_gap script prev_end
                                argument.node_start ->
                        let joined =
                          match prev_word, word with
                          | Some a, Some b -> Some (a ^ b)
                          | _ -> None
                        in
                        command_words :=
                          (prev_start, argument.node_end, joined)
                          :: rest
                    | _ ->
                        command_words :=
                          ( argument.node_start, argument.node_end,
                            word )
                          :: !command_words)
                  arguments;
                command_words := List.rev !command_words;
                declaration_name shell_type
                  (List.map
                     (fun (_, _, word) -> ((), word))
                     !command_words)
              end
              else None
            in
            let is_alias = declaration = Some "alias" in
            let may_initialize_array =
              shell_type = Bash
              && (node.node_kind = "declaration_command"
                  || (declaration <> None && not is_alias))
            in
            if is_alias || may_initialize_array then
              List.iter
                (fun argument ->
                  if not !failed then
                    let inside_continued =
                      List.exists
                        (fun (range_start, range_end, _) ->
                          range_start < argument.node_start
                          && argument.node_end <= range_end)
                        !command_words
                    in
                    if not inside_continued then begin
                      let continued =
                        List.find_opt
                          (fun (range_start, range_end, _) ->
                            range_start = argument.node_start
                            && range_end > argument.node_end)
                          !command_words
                      in
                      let assignment =
                        match continued with
                        | Some (_, _, word) -> word
                        | None ->
                            literal_word_bytes index script shell_type
                              quoting argument
                      in
                      let assignment =
                        match assignment with
                        | Some _ as found -> found
                        | None ->
                            (* Dynamic edge: inspect static
                               fragments of the continued
                               argument with the placeholder
                               splice. *)
                            let end_byte =
                              match continued with
                              | Some (_, range_end, _) -> range_end
                              | None -> argument.node_end
                            in
                            let rec siblings piece acc =
                              if piece.node_end > end_byte then acc
                              else
                                match
                                  next_named_sibling index piece
                                with
                                | Some next ->
                                    siblings next (piece :: acc)
                                | None -> piece :: acc
                            in
                            let pieces =
                              ref (siblings argument [])
                            in
                            let buf = Buffer.create 16 in
                            let ok = ref true in
                            while !pieces <> [] && !ok do
                              let piece = List.hd !pieces in
                              pieces := List.tl !pieces;
                              match
                                literal_word_bytes index script
                                  shell_type quoting piece
                              with
                              | Some literal ->
                                  Buffer.add_string buf literal
                              | None -> (
                                  match piece.node_kind with
                                  | "variable_assignment" -> (
                                      Buffer.add_string buf "_=";
                                      match piece.value_field with
                                      | Some value ->
                                          pieces := value :: !pieces
                                      | None -> ok := false)
                                  | "concatenation" | "string" ->
                                      pieces :=
                                        piece.named_children @ !pieces
                                  | "string_content" -> (
                                      match node_text script piece with
                                      | Some text -> (
                                          match
                                            shlex_split
                                              ("\"" ^ text ^ "\"")
                                          with
                                          | Some [ literal ] ->
                                              Buffer.add_string buf
                                                literal
                                          | _ -> ok := false)
                                      | None -> ok := false)
                                  | "simple_expansion" | "expansion"
                                  | "command_substitution"
                                  | "process_substitution"
                                  | "arithmetic_expansion" ->
                                      Buffer.add_string buf
                                        dynamic_placeholder
                                  | _ -> ok := false)
                            done;
                            if !ok then Some (Buffer.contents buf)
                            else None
                      in
                      match assignment with
                      | None -> ()
                      | Some assignment -> (
                          match String.index_opt assignment '=' with
                          | None -> ()
                          | Some eq ->
                              let body =
                                String.sub assignment (eq + 1)
                                  (String.length assignment - eq - 1)
                              in
                              if may_initialize_array then begin
                                let body =
                                  match
                                    strip_prefix
                                      ~prefix:dynamic_placeholder body
                                  with
                                  | Some stripped -> stripped
                                  | None -> body
                                in
                                let body =
                                  match
                                    strip_suffix
                                      ~suffix:dynamic_placeholder body
                                  with
                                  | Some stripped -> stripped
                                  | None -> body
                                in
                                if
                                  starts_with ~prefix:"(" body
                                  && ends_with ~suffix:")" body
                                then reparse_deferred ("_=" ^ body)
                              end
                              else reparse_deferred body)
                    end)
                node.named_children;
            (* Zsh continuation pieces and adjacent static
               joining. *)
            let pieces = ref [ node ] in
            if
              shell_type = Zsh
              && (match prev_named_sibling index node with
                  | None -> true
                  | Some previous ->
                      not
                        (has_continuation_gap script previous.node_end
                           node.node_start))
            then begin
              let previous = ref node in
              let continue = ref true in
              while !continue do
                match next_named_sibling index !previous with
                | Some next
                  when has_continuation_gap script
                         !previous.node_end next.node_start ->
                    pieces := !pieces @ [ next ];
                    previous := next
                | _ -> continue := false
              done
            end;
            let continued = List.length !pieces > 1 in
            let handled =
              if node.node_kind = "ansi_c_string" then begin
                (match node_text script node with
                 | Some text -> (
                     match decode_ansi_c text shell_type quoting with
                     | Some word -> push_word word
                     | None -> failed := true)
                 | None -> failed := true);
                not continued
              end
              else
                match
                  literal_word index script shell_type quoting node
                with
                | Some word ->
                    push_word word;
                    not continued
                | None -> false
            in
            if not handled then begin
              if
                continued
                || node.node_kind = "string"
                || node.node_kind = "concatenation"
              then begin
                (* Join adjacent static pieces, but never join
                   across an expansion. *)
                let stack = ref !pieces in
                let literal = Buffer.create 16 in
                let raw_string_end = ref None in
                let flush () =
                  if Buffer.length literal > 0 then begin
                    push_word (lossy (Buffer.contents literal));
                    Buffer.clear literal
                  end
                in
                while !stack <> [] && not !failed do
                  let piece = List.hd !stack in
                  stack := List.tl !stack;
                  match
                    literal_word_bytes index script shell_type quoting
                      piece
                  with
                  | Some word ->
                      if
                        quoting = Zsh_rc_quotes
                        && piece.node_kind = "raw_string"
                        && !raw_string_end = Some piece.node_start
                      then Buffer.add_char literal '\'';
                      Buffer.add_string literal word;
                      raw_string_end :=
                        if piece.node_kind = "raw_string" then
                          Some piece.node_end
                        else None
                  | None -> (
                      match piece.node_kind with
                      | "variable_assignment" ->
                          flush ();
                          (* Only the value can continue into
                             the next word. *)
                          (match piece.value_field with
                           | Some value -> stack := value :: !stack
                           | None -> ())
                      | "string_content" -> (
                          match node_text script piece with
                          | Some content -> (
                              match
                                shlex_split ("\"" ^ content ^ "\"")
                              with
                              | Some [ word ] ->
                                  Buffer.add_string literal word
                              | _ -> failed := true)
                          | None -> failed := true)
                      | "string" | "concatenation" | "command_name" ->
                          if
                            shell_type = Zsh
                            && (match prev_sibling index piece with
                                | Some previous ->
                                    previous.node_kind = "$"
                                    && previous.node_end
                                       = piece.node_start
                                | None -> false)
                          then Buffer.add_char literal '$';
                          stack := piece.named_children @ !stack
                      | _ -> flush ())
                done;
                flush ()
              end;
              List.iter
                (fun child -> pending := (child, quoting) :: !pending)
                node.named_children
            end
          end
        end
      done;
      if !failed then None else Some !words

(* literal_words entry: bash invoked as sh still parses its
   array and alias syntax when the snapshot header says so;
   bash/sh get the extra LegacyBash deferred pass over the
   whole script. *)
let literal_words ~parse script shell_type =
  let shell_type =
    if
      shell_type = Sh
      && starts_with ~prefix:bash_sh_snapshot_header script
    then Bash
    else shell_type
  in
  let checked_aliases = Hashtbl.create 32 in
  match
    literal_words_with_quoting ~parse script shell_type Snapshot
      checked_aliases
  with
  | None -> None
  | Some words -> (
      match shell_type with
      | Bash | Sh -> (
          match
            literal_words_with_quoting ~parse script shell_type
              (Deferred Legacy_bash) checked_aliases
          with
          | Some extra -> Some (words @ extra)
          | None -> None)
      | Zsh | Power_shell | Cmd -> Some words)

(* ---- differential scan registry extension 340-359 ---- *)

type differential_surface = {
  surface_id : int;
  surface_name : string;
  surface_upstream : string;
  surface_module : string;
  surface_verdict : string;
}

let differential_surfaces_snapshot_literals =
  let entry surface_id surface_name =
    {
      surface_id;
      surface_name;
      surface_upstream =
        "shell-command/src/shell_snapshot_literals.rs";
      surface_module = "codex_shell_snapshot_literals";
      surface_verdict = "not-run";
    }
  in
  [ entry 340 "quoting deferred modes bash sh zsh selection";
    entry 341 "bash backed sh header promotion literal words";
    entry 342 "rcquotes setopt unsetopt quoting flip order";
    entry 343 "backtick escape layer removal double quote context";
    entry 344 "heredoc quoted delimiter static segment decode";
    entry 345 "heredoc strip tabs expansion boundary segments";
    entry 346 "declaration name noglob time builtin command prefixes";
    entry 347 "alias body deferred reparse checked once per mode";
    entry 348 "bash array initializer placeholder splice reparse";
    entry 349 "zsh continuation gap command word joining";
    entry 350 "adjacent static pieces never join across expansion";
    entry 351 "literal word bytes node kind dispatch shlex single";
    entry 352 "rcquotes adjacent raw strings apostrophe splice";
    entry 353 "zsh dollar string literal prefix retention";
    entry 354 "ansi c escape table control meta modifiers";
    entry 355 "ansi c octal hex unicode digit bounds";
    entry 356 "bash extended utf8 surrogate five six byte emission";
    entry 357 "legacy bash unicode escape literal retention";
    entry 358 "zsh trailing backslash ansi c refusal";
    {
      surface_id = 359;
      surface_name = "filename naming scan resident semantic names";
      surface_upstream = "occx/lib/sandbox/COVERAGE.md";
      surface_module = "codex_shell_snapshot_literals";
      surface_verdict = "not-run";
    } ]

let differential_snapshot_literals_count =
  List.length differential_surfaces_snapshot_literals

let shell_snapshot_literals_hold =
  differential_snapshot_literals_count = 20
  && deferred_modes Bash = [ Posix; Legacy_bash ]
  && deferred_modes Zsh = [ Posix; Zsh_rc_quotes ]
  && has_continuation_gap "a\\\n\\\nb" 1 5
  && decode_ansi_c "$'a\\nb'" Bash Posix = Some "a\nb"
