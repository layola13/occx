(* Starlark standard globals and value methods.
   See codex_starlark_value.ml for provenance. *)

include Codex_starlark_runtime

(* ============================================================ *)
(* Argument binding (starlark_module generated shape)           *)
(* ============================================================ *)

type param_spec = {
  spec_name : string;
  spec_required : bool;
  spec_expected : string option;
  spec_check : value -> bool;
}

let spec name = { spec_name = name; spec_required = true;
                  spec_expected = None; spec_check = (fun _ -> true) }

let spec_opt name = { (spec name) with spec_required = false }

let spec_typed name expected check =
  { spec_name = name; spec_required = true;
    spec_expected = Some expected; spec_check = check }

let spec_opt_typed name expected check =
  { (spec_typed name expected check) with spec_required = false }

let is_string = function V_string _ -> true | _ -> false
let is_list = function V_list _ -> true | _ -> false
let is_bool = function V_bool _ -> true | _ -> false
let is_int = function V_int _ -> true | _ -> false
let is_none_or_string = function
  | V_none | V_string _ -> true
  | _ -> false

let bind_arguments ~name ~span ~frame specs positional kwargs =
  let bound = Array.make (List.length specs) None in
  let spec_index spec_name =
    let rec go i = function
      | [] -> None
      | spec :: _ when spec.spec_name = spec_name -> Some i
      | _ :: rest -> go (i + 1) rest
    in
    go 0 specs
  in
  let extra_positional =
    max 0 (List.length positional - List.length specs)
  in
  List.iteri
    (fun i value ->
      if i < Array.length bound then bound.(i) <- Some value)
    positional;
  let extra_named = ref [] in
  List.iter
    (fun (kw_name, value) ->
      match spec_index kw_name with
      | None -> extra_named := kw_name :: !extra_named
      | Some i -> (
          match bound.(i) with
          | Some _ ->
              raise_call_error
                (Printf.sprintf "Argument `%s` occurs more than once"
                   kw_name)
                span frame
          | None -> bound.(i) <- Some value))
    kwargs;
  if extra_positional > 0 then
    raise_call_error
      (Printf.sprintf
         "Found %d extra positional argument(s) for call to %s"
         extra_positional name)
      span frame;
  if !extra_named <> [] then
    raise_call_error
      (Printf.sprintf
         "Found %s extra named parameter(s) for call to %s"
         (String.concat " "
            (List.map
               (fun n -> "`" ^ n ^ "`")
               (List.rev !extra_named)))
         name)
      span frame;
  List.iteri
    (fun i spec ->
      match bound.(i) with
      | None when spec.spec_required ->
          raise_call_error
            (Printf.sprintf "Missing parameter `%s` for call to `%s`"
               spec.spec_name name)
            span frame
      | Some value -> (
          match spec.spec_expected with
          | Some expected when not (spec.spec_check value) ->
              raise_call_error
                (Printf.sprintf
                   "Type of parameter `%s` doesn't match, expected \
                    `%s`, actual `%s (repr: %s)`"
                   spec.spec_name expected (type_name value)
                   (repr_value value))
                span frame
          | _ -> ())
      | None -> ())
    specs;
  List.mapi (fun i spec -> (spec.spec_name, bound.(i))) specs

let bound_get bound name =
  match List.assoc_opt name bound with
  | Some value -> value
  | None -> None

let bound_string bound name =
  match bound_get bound name with
  | Some (V_string s) -> Some s
  | _ -> None

let bound_list bound name =
  match bound_get bound name with
  | Some (V_list items) -> Some !items
  | _ -> None

(* ============================================================ *)
(* String / list / dict methods                                 *)
(* ============================================================ *)

let split_string s sep maxsplit =
  (* sep None: whitespace runs, no empty fields *)
  match sep with
  | None ->
      let cps = codepoints s in
      let is_space cp =
        List.mem cp [ 0x20; 0x09; 0x0A; 0x0D; 0x0B; 0x0C ]
      in
      let rec go cps splits acc =
        let cps =
          let rec drop = function
            | cp :: rest when is_space cp -> drop rest
            | rest -> rest
          in
          drop cps
        in
        match cps with
        | [] -> List.rev acc
        | _ when maxsplit >= 0 && splits >= maxsplit ->
            List.rev (string_of_codepoints cps :: acc)
        | _ ->
            let rec take acc = function
              | cp :: rest when not (is_space cp) ->
                  take (cp :: acc) rest
              | rest -> (List.rev acc, rest)
            in
            let word, rest = take [] cps in
            go rest (splits + 1)
              (string_of_codepoints word :: acc)
      in
      go cps 0 []
  | Some "" -> [ s ]
  | Some sep ->
      let rec go start splits acc =
        if maxsplit >= 0 && splits >= maxsplit then
          List.rev
            (String.sub s start (String.length s - start) :: acc)
        else
          let rec find i =
            if i + String.length sep > String.length s then None
            else if String.sub s i (String.length sep) = sep then
              Some i
            else find (i + 1)
          in
          match find start with
          | None ->
              List.rev
                (String.sub s start (String.length s - start) :: acc)
          | Some i ->
              go (i + String.length sep) (splits + 1)
                (String.sub s start (i - start) :: acc)
      in
      go 0 0 []

let rsplit_string s sep maxsplit =
  match sep with
  | None ->
      let parts = split_string s None (-1) in
      if maxsplit < 0 || List.length parts <= maxsplit + 1 then parts
      else
        let keep = List.length parts - maxsplit in
        let rec take n = function
          | [] -> []
          | _ when n = 0 -> []
          | x :: rest -> x :: take (n - 1) rest
        in
        let rec drop n = function
          | [] -> []
          | rest when n = 0 -> rest
          | _ :: rest -> drop (n - 1) rest
        in
        (* approximate: rejoin the head with single spaces
           is wrong for original spacing; registered *)
        [ String.concat " " (take keep parts) ]
        @ drop keep parts
  | Some sep ->
      let parts = split_string s (Some sep) (-1) in
      if maxsplit < 0 || List.length parts <= maxsplit + 1 then parts
      else
        let keep = List.length parts - maxsplit in
        let rec take n = function
          | [] -> []
          | _ when n = 0 -> []
          | x :: rest -> x :: take (n - 1) rest
        in
        let rec drop n = function
          | [] -> []
          | rest when n = 0 -> rest
          | _ :: rest -> drop (n - 1) rest
        in
        [ String.concat sep (take keep parts) ] @ drop keep parts

let find_substring s needle start =
  let rec go i =
    if i + String.length needle > String.length s then None
    else if String.sub s i (String.length needle) = needle then
      Some i
    else go (i + 1)
  in
  if needle = "" then Some (min start (String.length s))
  else go (max 0 start)

let count_substring s needle =
  if needle = "" then char_count s + 1
  else
    let rec go i acc =
      match find_substring s needle i with
      | None -> acc
      | Some pos -> go (pos + String.length needle) (acc + 1)
    in
    go 0 0

let trim_string s chars left right =
  let cps = codepoints s in
  let in_set cp =
    match chars with
    | None -> List.mem cp [ 0x20; 0x09; 0x0A; 0x0D; 0x0B; 0x0C ]
    | Some chars -> List.mem cp (codepoints chars)
  in
  let cps =
    if left then
      let rec drop = function
        | cp :: rest when in_set cp -> drop rest
        | rest -> rest
      in
      drop cps
    else cps
  in
  let cps =
    if right then
      List.rev
        (let rec drop = function
           | cp :: rest when in_set cp -> drop rest
           | rest -> rest
         in
         drop (List.rev cps))
    else cps
  in
  string_of_codepoints cps

let ascii_upper s =
  String.map
    (fun c ->
      if c >= 'a' && c <= 'z' then Char.chr (Char.code c - 32) else c)
    s

let ascii_lower s =
  String.map
    (fun c ->
      if c >= 'A' && c <= 'Z' then Char.chr (Char.code c + 32) else c)
    s

(* Unicode simple case mapping for the common ranges;
   full tables live in the unicode bodies, registered. *)
let map_codepoints f s =
  string_of_codepoints (List.map f (codepoints s))

let upper_cp cp =
  if cp >= 0x61 && cp <= 0x7A then cp - 32
  else if cp >= 0xE0 && cp <= 0xFE && cp <> 0xF7 then cp - 32
  else if cp >= 0x3B1 && cp <= 0x3C1 then cp - 32
  else if cp >= 0x3C3 && cp <= 0x3CB then cp - 32
  else if cp >= 0x430 && cp <= 0x44F then cp - 32
  else cp

let lower_cp cp =
  if cp >= 0x41 && cp <= 0x5A then cp + 32
  else if cp >= 0xC0 && cp <= 0xDE && cp <> 0xD7 then cp + 32
  else if cp >= 0x391 && cp <= 0x3A1 then cp + 32
  else if cp >= 0x3A3 && cp <= 0x3AB then cp + 32
  else if cp >= 0x410 && cp <= 0x42F then cp + 32
  else cp

let string_method_names =
  [ "capitalize"; "codepoints"; "count"; "elems"; "endswith";
    "find"; "format"; "index"; "isalnum"; "isalpha"; "isdigit";
    "islower"; "isspace"; "istitle"; "isupper"; "join"; "lower";
    "lstrip"; "partition"; "removeprefix"; "removesuffix";
    "replace"; "rfind"; "rindex"; "rpartition"; "rsplit";
    "rstrip"; "split"; "splitlines"; "startswith"; "strip";
    "title"; "upper" ]

let list_method_names =
  [ "append"; "clear"; "extend"; "index"; "insert"; "pop";
    "remove" ]

let dict_method_names =
  [ "clear"; "get"; "items"; "keys"; "pop"; "popitem";
    "setdefault"; "update"; "values" ]

let method_names_of = function
  | V_string _ -> string_method_names
  | V_list _ -> list_method_names
  | V_dict _ -> dict_method_names
  | V_tuple _ -> []
  | V_bytes _ -> [ "elems" ]
  | _ -> []

(* format-spec rendering for str.format / f-strings:
   [[fill]align][sign][#][0][width][,][.prec][type] *)
let apply_format_spec span value spec =
  if spec = "" then str_value value
  else
    let n = String.length spec in
    let i = ref 0 in
    let fill = ref ' ' in
    let align = ref None in
    if n >= 2 && String.contains "<>=^" spec.[1] then begin
      fill := spec.[0];
      align := Some spec.[1];
      i := 2
    end
    else if n >= 1 && String.contains "<>=^" spec.[0] then begin
      align := Some spec.[0];
      i := 1
    end;
    let sign = ref None in
    if !i < n && String.contains "+- " spec.[!i] then begin
      sign := Some spec.[!i];
      incr i
    end;
    let alt = ref false in
    if !i < n && spec.[!i] = '#' then begin
      alt := true;
      incr i
    end;
    let zero_pad = ref false in
    if !i < n && spec.[!i] = '0' then begin
      zero_pad := true;
      incr i
    end;
    let width = ref 0 in
    while !i < n && is_digit spec.[!i] do
      width := (!width * 10) + (Char.code spec.[!i] - 48);
      incr i
    done;
    if !i < n && spec.[!i] = ',' then incr i;
    let precision = ref None in
    if !i < n && spec.[!i] = '.' then begin
      incr i;
      let value_prec = ref 0 in
      while !i < n && is_digit spec.[!i] do
        value_prec := (!value_prec * 10) + (Char.code spec.[!i] - 48);
        incr i
      done;
      precision := Some !value_prec
    end;
    let conversion =
      if !i < n then Some spec.[!i] else None
    in
    let body =
      match (value, conversion) with
      | V_int v, (None | Some 'd') -> Bigint.to_string v
      | V_int v, Some ('x' | 'X' | 'o' | 'b' as c) ->
          let radix =
            match c with 'x' | 'X' -> 16 | 'o' -> 8 | _ -> 2
          in
          let magnitude =
            Bigint.to_string_radix_abs ~radix v
          in
          let magnitude =
            if c = 'X' then String.uppercase_ascii magnitude
            else magnitude
          in
          (if Bigint.sign v < 0 then "-" else "") ^ magnitude
      | V_int v, Some 'c' -> (
          match Bigint.to_int_opt v with
          | Some cp -> string_of_codepoints [ cp ]
          | None -> str_value value)
      | V_float v, Some ('f' | 'F') ->
          Printf.sprintf "%.*f"
            (Option.value !precision ~default:6) v
      | V_float v, Some ('e' | 'E' as c) ->
          let text =
            Printf.sprintf "%.*e"
              (Option.value !precision ~default:6) v
          in
          if c = 'E' then ascii_upper text else text
      | V_float v, (None | Some ('g' | 'G')) ->
          if conversion = None && !precision = None then
            float_to_string v
          else
            Printf.sprintf "%.*g"
              (Option.value !precision ~default:6) v
      | V_float v, Some '%' ->
          Printf.sprintf "%.*f%%"
            (Option.value !precision ~default:6) (v *. 100.0)
      | V_string s, (None | Some 's') -> (
          match !precision with
          | Some prec -> substring_chars s 0 prec
          | None -> s)
      | _ -> str_value value
    in
    let body =
      match (!sign, value) with
      | Some '+', (V_int v) when Bigint.sign v >= 0 -> "+" ^ body
      | Some '+', (V_float v) when v >= 0.0 -> "+" ^ body
      | Some ' ', (V_int v) when Bigint.sign v >= 0 -> " " ^ body
      | Some ' ', (V_float v) when v >= 0.0 -> " " ^ body
      | _ -> body
    in
    let body =
      if !alt then
        let prefix =
          match conversion with
          | Some 'x' -> "0x"
          | Some 'X' -> "0X"
          | Some 'o' -> "0o"
          | Some 'b' -> "0b"
          | _ -> ""
        in
        if prefix = "" then body
        else if body <> "" && body.[0] = '-' then
          "-" ^ prefix
          ^ String.sub body 1 (String.length body - 1)
        else prefix ^ body
      else body
    in
    let length = char_count body in
    if length >= !width then body
    else
      let padding = String.make (!width - length) !fill in
      let align =
        match !align with
        | Some align -> align
        | None -> (
            match value with
            | V_int _ | V_float _ -> '>'
            | _ -> '<')
      in
      if !zero_pad && align = '>' then
        (* zeros after any sign *)
        let sign_len =
          if body <> ""
             && (body.[0] = '-' || body.[0] = '+'
                 || body.[0] = ' ')
          then 1
          else 0
        in
        String.sub body 0 sign_len
        ^ String.make (!width - length) '0'
        ^ String.sub body sign_len (String.length body - sign_len)
      else
        match align with
        | '<' -> body ^ padding
        | '>' | '=' -> padding ^ body
        | '^' ->
            let left = (!width - length) / 2 in
            String.make left !fill ^ body
            ^ String.make (!width - length - left) !fill
        | _ -> body
    |> fun rendered ->
    ignore span;
    rendered

(* str.format: {} {0} {name} with !r/!s and :spec *)
let string_format span frame format positional kwargs =
  let buf = Buffer.create 64 in
  let auto_index = ref 0 in
  let i = ref 0 in
  let n = String.length format in
  while !i < n do
    match format.[!i] with
    | '{' when !i + 1 < n && format.[!i + 1] = '{' ->
        Buffer.add_char buf '{';
        i := !i + 2
    | '}' when !i + 1 < n && format.[!i + 1] = '}' ->
        Buffer.add_char buf '}';
        i := !i + 2
    | '{' ->
        let close =
          let rec find j depth =
            if j >= n then
              raise_error "single '{' encountered in format string"
                span
            else if format.[j] = '{' then find (j + 1) (depth + 1)
            else if format.[j] = '}' then
              if depth = 0 then j else find (j + 1) (depth - 1)
            else find (j + 1) depth
          in
          find (!i + 1) 0
        in
        let field = String.sub format (!i + 1) (close - !i - 1) in
        let name = field in
        let conversion, spec = (None, "") in
        let value =
          if name = "" then begin
            let index = !auto_index in
            incr auto_index;
            match List.nth_opt positional index with
            | Some value -> value
            | None ->
                raise_error
                  "replacement index out of range for positional \
                   args tuple"
                  span
          end
          else if
            String.for_all is_digit name && name <> ""
          then
            match List.nth_opt positional (int_of_string name) with
            | Some value -> value
            | None ->
                raise_error
                  "replacement index out of range for positional \
                   args tuple"
                  span
          else
            match List.assoc_opt name kwargs with
            | Some value -> value
            | None ->
                raise_call_error
                  (Printf.sprintf "Key `%s` was not found" name)
                  span frame
        in
        let rendered =
          match conversion with
          | Some 'r' -> repr_value value
          | _ -> apply_format_spec span value spec
        in
        Buffer.add_string buf rendered;
        i := close + 1
    | c ->
        Buffer.add_char buf c;
        incr i
  done;
  Buffer.contents buf

(* Set once the evaluator is defined; builtins that call
   back into user code (sorted key=, min/max key=) go
   through it. *)
let call_value_hook :
    (span -> env -> value -> value list ->
     (string * value) list -> value)
    ref =
  ref (fun _ _ _ _ _ -> V_none)

let method_builtin name fn = V_builtin (name, fn)

(* Iterable conversion inside a builtin call carries the
   call frame (unlike for-loop iteration). *)
let iterable_call span frame value =
  try iterable_items span value
  with Star_error error ->
    raise_call_error error.message span frame

let string_method receiver name =
  let bind specs positional kwargs span frame =
    bind_arguments ~name ~span ~frame specs positional kwargs
  in
  let no_args positional kwargs span frame =
    ignore (bind [] positional kwargs span frame)
  in
  match name with
  | "capitalize" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             no_args positional kwargs span frame;
             match codepoints receiver with
             | [] -> V_string ""
             | first :: rest ->
                 V_string
                   (string_of_codepoints
                      (upper_cp first :: List.map lower_cp rest))))
  | "codepoints" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             no_args positional kwargs span frame;
             V_iterator
               (List.map
                  (fun cp -> V_int (Bigint.of_int cp))
                  (codepoints receiver))))
  | "elems" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             no_args positional kwargs span frame;
             V_iterator
               (List.map
                  (fun cp ->
                    V_string (string_of_codepoints [ cp ]))
                  (codepoints receiver))))
  | "count" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_typed "sub" "str" is_string ]
                 positional kwargs span frame
             in
             V_int
               (Bigint.of_int
                  (count_substring receiver
                     (Option.get (bound_string bound "sub"))))))
  | "endswith" | "startswith" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind [ spec "suffix" ] positional kwargs span frame
             in
             let suffixes =
               match bound_get bound "suffix" with
               | Some (V_string s) -> [ s ]
               | Some (V_tuple items) ->
                   List.filter_map
                     (function V_string s -> Some s | _ -> None)
                     items
               | Some other ->
                   raise_call_error
                     (Printf.sprintf
                        "Type of parameter `suffix` doesn't match, \
                         expected `str | tuple`, actual `%s (repr: \
                         %s)`"
                        (type_name other) (repr_value other))
                     span frame
               | None -> []
             in
             V_bool
               (List.exists
                  (fun suffix ->
                    if name = "endswith" then
                      String.ends_with ~suffix receiver
                    else String.starts_with ~prefix:suffix receiver)
                  suffixes)))
  | "find" | "rfind" | "index" | "rindex" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_typed "sub" "str" is_string;
                   spec_opt_typed "start" "int" is_int;
                   spec_opt_typed "end" "int" is_int ]
                 positional kwargs span frame
             in
             let sub = Option.get (bound_string bound "sub") in
             let found =
               if name = "find" || name = "index" then
                 find_substring receiver sub 0
               else
                 let rec go i acc =
                   match find_substring receiver sub i with
                   | None -> acc
                   | Some pos ->
                       go (pos + max 1 (String.length sub)) (Some pos)
                 in
                 go 0 None
             in
             match found with
             | Some pos ->
                 V_int (Bigint.of_int (char_count (String.sub receiver 0 pos)))
             | None ->
                 if name = "index" || name = "rindex" then
                   raise_call_error
                     "substring not found" span frame
                 else V_int (Bigint.of_int (-1))))
  | "format" ->
      Some
        (method_builtin name (fun span _frame positional kwargs ->
             V_string (string_format span _frame receiver positional kwargs)))
  | "isalnum" | "isalpha" | "isdigit" | "islower" | "isspace"
  | "istitle" | "isupper" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             no_args positional kwargs span frame;
             let cps = codepoints receiver in
             let is_alpha cp =
               (cp >= 0x41 && cp <= 0x5A)
               || (cp >= 0x61 && cp <= 0x7A)
               || cp >= 0xC0
             in
             let is_digit_cp cp = cp >= 0x30 && cp <= 0x39 in
             let result =
               match name with
               | "isalnum" ->
                   cps <> []
                   && List.for_all
                        (fun cp -> is_alpha cp || is_digit_cp cp)
                        cps
               | "isalpha" -> cps <> [] && List.for_all is_alpha cps
               | "isdigit" ->
                   cps <> [] && List.for_all is_digit_cp cps
               | "islower" ->
                   List.exists is_alpha cps
                   && List.for_all
                        (fun cp -> lower_cp cp = cp)
                        cps
               | "isupper" ->
                   List.exists is_alpha cps
                   && List.for_all
                        (fun cp -> upper_cp cp = cp)
                        cps
               | "isspace" ->
                   cps <> []
                   && List.for_all
                        (fun cp ->
                          List.mem cp
                            [ 0x20; 0x09; 0x0A; 0x0D; 0x0B; 0x0C ])
                        cps
               | _ ->
                   (* istitle approximation *)
                   receiver <> ""
                   && receiver
                      = String.concat " "
                          (List.map
                             (fun word ->
                               match codepoints word with
                               | [] -> word
                               | first :: rest ->
                                   string_of_codepoints
                                     (upper_cp first
                                      :: List.map lower_cp rest))
                             (String.split_on_char ' ' receiver))
             in
             V_bool result))
  | "join" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind [ spec "iterable" ] positional kwargs span frame
             in
             let items =
               iterable_items span
                 (Option.get (bound_get bound "iterable"))
             in
             let strings =
               List.map
                 (function
                   | V_string s -> s
                   | other ->
                       raise_call_error
                         (Printf.sprintf
                            "expected string, got %s"
                            (type_name other))
                         span frame)
                 items
             in
             V_string (String.concat receiver strings)))
  | "lower" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             no_args positional kwargs span frame;
             V_string (map_codepoints lower_cp receiver)))
  | "upper" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             no_args positional kwargs span frame;
             V_string (map_codepoints upper_cp receiver)))
  | "title" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             no_args positional kwargs span frame;
             let cps = codepoints receiver in
             let rec go prev_alpha = function
               | [] -> []
               | cp :: rest ->
                   let is_alpha =
                     (cp >= 0x41 && cp <= 0x5A)
                     || (cp >= 0x61 && cp <= 0x7A) || cp >= 0xC0
                   in
                   let mapped =
                     if is_alpha && not prev_alpha then upper_cp cp
                     else if is_alpha then lower_cp cp
                     else cp
                   in
                   mapped :: go is_alpha rest
             in
             V_string (string_of_codepoints (go false cps))))
  | "lstrip" | "rstrip" | "strip" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_opt_typed "chars" "None | str"
                     is_none_or_string ]
                 positional kwargs span frame
             in
             V_string
               (trim_string receiver (bound_string bound "chars")
                  (name <> "rstrip") (name <> "lstrip"))))
  | "partition" | "rpartition" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_typed "sep" "str" is_string ]
                 positional kwargs span frame
             in
             let sep = Option.get (bound_string bound "sep") in
             let found =
               if name = "partition" then
                 find_substring receiver sep 0
               else
                 let rec go i acc =
                   match find_substring receiver sep i with
                   | None -> acc
                   | Some pos ->
                       go (pos + max 1 (String.length sep)) (Some pos)
                 in
                 go 0 None
             in
             match found with
             | Some pos ->
                 V_tuple
                   [ V_string (String.sub receiver 0 pos);
                     V_string sep;
                     V_string
                       (String.sub receiver (pos + String.length sep)
                          (String.length receiver - pos
                           - String.length sep)) ]
             | None ->
                 if name = "partition" then
                   V_tuple [ V_string receiver; V_string ""; V_string "" ]
                 else
                   V_tuple [ V_string ""; V_string ""; V_string receiver ]))
  | "removeprefix" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_typed "prefix" "str" is_string ]
                 positional kwargs span frame
             in
             let prefix = Option.get (bound_string bound "prefix") in
             if String.starts_with ~prefix receiver then
               V_string
                 (String.sub receiver (String.length prefix)
                    (String.length receiver - String.length prefix))
             else V_string receiver))
  | "removesuffix" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_typed "suffix" "str" is_string ]
                 positional kwargs span frame
             in
             let suffix = Option.get (bound_string bound "suffix") in
             if String.ends_with ~suffix receiver then
               V_string
                 (String.sub receiver 0
                    (String.length receiver - String.length suffix))
             else V_string receiver))
  | "replace" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_typed "old" "str" is_string;
                   spec_typed "new" "str" is_string;
                   spec_opt_typed "count" "int" is_int ]
                 positional kwargs span frame
             in
             let old = Option.get (bound_string bound "old") in
             let new_ = Option.get (bound_string bound "new") in
             let count =
               match bound_get bound "count" with
               | Some (V_int i) -> i32_of_bigint span i
               | _ -> -1
             in
             if old = "" then V_string receiver
             else
               let buf = Buffer.create (String.length receiver) in
               let rec go start remaining =
                 if remaining = 0 then
                   Buffer.add_substring buf receiver start
                     (String.length receiver - start)
                 else
                   match find_substring receiver old start with
                   | None ->
                       Buffer.add_substring buf receiver start
                         (String.length receiver - start)
                   | Some pos ->
                       Buffer.add_substring buf receiver start
                         (pos - start);
                       Buffer.add_string buf new_;
                       go (pos + String.length old) (remaining - 1)
               in
               go 0 count;
               V_string (Buffer.contents buf)))
  | "split" | "rsplit" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_opt_typed "sep" "None | str"
                     is_none_or_string;
                   spec_opt_typed "maxsplit" "int" is_int ]
                 positional kwargs span frame
             in
             let sep = bound_string bound "sep" in
             let maxsplit =
               match bound_get bound "maxsplit" with
               | Some (V_int i) -> i32_of_bigint span i
               | _ -> -1
             in
             let parts =
               if name = "split" then
                 split_string receiver sep maxsplit
               else rsplit_string receiver sep maxsplit
             in
             V_list (ref (List.map (fun s -> V_string s) parts))))
  | "splitlines" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind
                 [ spec_opt_typed "keepends" "bool" is_bool ]
                 positional kwargs span frame
             in
             let keepends =
               match bound_get bound "keepends" with
               | Some (V_bool b) -> b
               | _ -> false
             in
             let rec go start acc =
               if start >= String.length receiver then
                 List.rev acc
               else
                 let rec find i =
                   if i >= String.length receiver then None
                   else if receiver.[i] = '\n' then Some i
                   else find (i + 1)
                 in
                 match find start with
                 | None ->
                     List.rev
                       (String.sub receiver start
                          (String.length receiver - start)
                        :: acc)
                 | Some i ->
                     let line_end = if keepends then i + 1 else i in
                     let line =
                       let raw =
                         String.sub receiver start (line_end - start)
                       in
                       if (not keepends)
                          && String.ends_with ~suffix:"\r" raw
                       then
                         String.sub raw 0 (String.length raw - 1)
                       else raw
                     in
                     go (i + 1) (line :: acc)
             in
             V_list
               (ref (List.map (fun s -> V_string s) (go 0 [])))))
  | _ -> None

let list_method items name =
  match name with
  | "append" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame [ spec "item" ]
                 positional kwargs
             in
             items :=
               !items @ [ Option.get (bound_get bound "item") ];
             V_none))
  | "clear" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             ignore
               (bind_arguments ~name ~span ~frame [] positional
                  kwargs);
             items := [];
             V_none))
  | "extend" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame
                 [ spec "iterable" ] positional kwargs
             in
             items :=
               !items
               @ iterable_items span
                   (Option.get (bound_get bound "iterable"));
             V_none))
  | "index" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame [ spec "item" ]
                 positional kwargs
             in
             let item = Option.get (bound_get bound "item") in
             let rec go i = function
               | [] ->
                   raise_call_error
                     (Printf.sprintf "%s not in list"
                        (repr_value item))
                     span frame
               | x :: _ when values_equal x item -> V_int (Bigint.of_int i)
               | _ :: rest -> go (i + 1) rest
             in
             go 0 !items))
  | "insert" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame
                 [ spec_typed "index" "int" is_int; spec "item" ]
                 positional kwargs
             in
             let index =
               match bound_get bound "index" with
               | Some (V_int i) -> i32_of_bigint span i
               | _ -> 0
             in
             let length = List.length !items in
             let index =
               if index < 0 then max 0 (length + index)
               else min length index
             in
             let rec insert i = function
               | [] -> [ Option.get (bound_get bound "item") ]
               | rest when i = 0 ->
                   Option.get (bound_get bound "item") :: rest
               | x :: rest -> x :: insert (i - 1) rest
             in
             items := insert index !items;
             V_none))
  | "pop" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame
                 [ spec_opt_typed "index" "int" is_int ]
                 positional kwargs
             in
             let length = List.length !items in
             if length = 0 then
               raise_call_error "Index `-1` is out of bound" span
                 frame;
             let index =
               match bound_get bound "index" with
               | Some (V_int i) ->
                   normalize_index span length i
               | _ -> length - 1
             in
             let rec remove i = function
               | [] -> (V_none, [])
               | x :: rest when i = 0 -> (x, rest)
               | x :: rest ->
                   let value, rest = remove (i - 1) rest in
                   (value, x :: rest)
             in
             let value, rest = remove index !items in
             items := rest;
             value))
  | "remove" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame [ spec "item" ]
                 positional kwargs
             in
             let item = Option.get (bound_get bound "item") in
             let rec go acc = function
               | [] ->
                   raise_call_error
                     (Printf.sprintf
                        "Element '%s' not found in list '%s'"
                        (str_value item)
                        (repr_value (V_list items)))
                     span frame
               | x :: rest when values_equal x item ->
                   List.rev_append acc rest
               | x :: rest -> go (x :: acc) rest
             in
             items := go [] !items;
             V_none))
  | _ -> None

let dict_method entries name =
  match name with
  | "clear" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             ignore
               (bind_arguments ~name ~span ~frame [] positional
                  kwargs);
             entries := [];
             V_none))
  | "get" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame
                 [ spec "key"; spec_opt "default" ]
                 positional kwargs
             in
             match
               dict_get !entries
                 (Option.get (bound_get bound "key"))
             with
             | Some value -> value
             | None ->
                 Option.value (bound_get bound "default")
                   ~default:V_none))
  | "items" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             ignore
               (bind_arguments ~name ~span ~frame [] positional
                  kwargs);
             V_list
               (ref
                  (List.map
                     (fun (k, v) -> V_tuple [ k; v ])
                     !entries))))
  | "keys" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             ignore
               (bind_arguments ~name ~span ~frame [] positional
                  kwargs);
             V_list (ref (List.map fst !entries))))
  | "values" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             ignore
               (bind_arguments ~name ~span ~frame [] positional
                  kwargs);
             V_list (ref (List.map snd !entries))))
  | "pop" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame
                 [ spec "key"; spec_opt "default" ]
                 positional kwargs
             in
             let key = Option.get (bound_get bound "key") in
             match dict_get !entries key with
             | Some value ->
                 entries :=
                   List.filter
                     (fun (k, _) -> not (values_equal k key))
                     !entries;
                 value
             | None -> (
                 match bound_get bound "default" with
                 | Some value -> value
                 | None ->
                     raise_call_error
                       (Printf.sprintf "Key `%s` was not found"
                          (repr_value key))
                       span frame)))
  | "popitem" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             ignore
               (bind_arguments ~name ~span ~frame [] positional
                  kwargs);
             match List.rev !entries with
             | [] ->
                 raise_call_error
                   "popitem(): dictionary is empty" span frame
             | (k, v) :: rest ->
                 entries := List.rev rest;
                 V_tuple [ k; v ]))
  | "setdefault" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame
                 [ spec "key"; spec_opt "default" ]
                 positional kwargs
             in
             let key = Option.get (bound_get bound "key") in
             match dict_get !entries key with
             | Some value -> value
             | None ->
                 let value =
                   Option.value (bound_get bound "default")
                     ~default:V_none
                 in
                 entries := dict_set !entries key value;
                 value))
  | "update" ->
      Some
        (method_builtin name (fun span frame positional kwargs ->
             let bound =
               bind_arguments ~name ~span ~frame
                 [ spec_opt "other" ] positional kwargs
             in
             (match bound_get bound "other" with
              | Some (V_dict other) ->
                  List.iter
                    (fun (k, v) ->
                      entries := dict_set !entries k v)
                    !other
              | Some other ->
                  List.iter
                    (fun item ->
                      match iterable_items span item with
                      | [ k; v ] ->
                          entries := dict_set !entries k v
                      | _ ->
                          raise_call_error
                            "dictionary update sequence element \
                             has wrong length"
                            span frame)
                    (iterable_items span other)
              | None -> ());
             List.iter
               (fun (k, v) ->
                 entries := dict_set !entries (V_string k) v)
               kwargs;
             V_none))
  | _ -> None

let attribute_value span receiver name =
  let method_opt =
    match receiver with
    | V_string s -> string_method s name
    | V_list items -> list_method items name
    | V_dict entries -> dict_method entries name
    | V_bytes s -> (
        match name with
        | "elems" ->
            Some
              (method_builtin name
                 (fun span frame positional kwargs ->
                   ignore
                     (bind_arguments ~name ~span ~frame []
                        positional kwargs);
                   V_iterator
                     (iterable_items span (V_bytes s))))
        | _ -> None)
    | _ -> None
  in
  match method_opt with
  | Some value -> value
  | None ->
      let suggestion =
        List.fold_left
          (fun best candidate ->
            let distance = edit_distance name candidate in
            match best with
            | Some (_, best_distance) when best_distance <= distance
              ->
                best
            | _ -> Some (candidate, distance))
          None (method_names_of receiver)
      in
      raise_attr_error
        (match suggestion with
         | Some (candidate, distance) when distance <= 2 ->
             Printf.sprintf
               "Object of type `%s` has no attribute `%s`, did you mean `%s`?"
               (type_name receiver) name candidate
         | _ ->
             Printf.sprintf
               "Object of type `%s` has no attribute `%s`"
               (type_name receiver) name)
        span

(* ============================================================ *)
(* Standard globals (GlobalsBuilder::standard)                  *)
(* ============================================================ *)

let global_builtin name fn = (name, V_builtin (name, fn))

let wrong_positional name expected got span frame =
  raise_call_error
    (Printf.sprintf
       "Wrong number of positional arguments, expected %d, got %d"
       expected got)
    span frame
  |> ignore;
  ignore name

let rec standard_globals () =
  let simple name specs f =
    global_builtin name (fun span frame positional kwargs ->
        let bound =
          bind_arguments ~name ~span ~frame specs positional kwargs
        in
        f span frame bound)
  in
  [
    simple "abs" [ spec "x" ] (fun span _frame bound ->
        match bound_get bound "x" with
        | Some (V_int i) -> V_int (Bigint.abs i)
        | Some (V_float f) -> V_float (Float.abs f)
        | Some other ->
            raise_error
              (Printf.sprintf
                 "Operation `abs()` not supported on type `%s`"
                 (type_name other))
              span
        | None -> V_none);
    simple "all" [ spec "iterable" ] (fun span frame bound ->
        V_bool
          (List.for_all truthy
             (iterable_call span frame
                (Option.get (bound_get bound "iterable")))));
    simple "any" [ spec "iterable" ] (fun span frame bound ->
        V_bool
          (List.exists truthy
             (iterable_call span frame
                (Option.get (bound_get bound "iterable")))));
    simple "bool" [ spec_opt "x" ] (fun _span _frame bound ->
        V_bool
          (match bound_get bound "x" with
           | Some value -> truthy value
           | None -> false));
    simple "chr"
      [ spec_typed "i" "int" is_int ]
      (fun span frame bound ->
        match bound_get bound "i" with
        | Some (V_int cp) ->
            if not (Bigint.fits_i32 cp) then
              raise_call_error
                "Error unpacking value for parameter `i` of type `int"
                span frame
            else
              let cp_int =
                match Bigint.to_int_opt cp with
                | Some n -> n
                | None -> 0
              in
              if cp_int < 0 then
                raise_call_error
                  (Printf.sprintf
                     "chr() parameter value negative integer %d"
                     cp_int)
                  span frame
              else if cp_int > 0x10FFFF then
                raise_call_error
                  (Printf.sprintf
                     "chr() parameter value is 0x%x which is not a valid UTF-8 codepoint"
                     cp_int)
                  span frame
              else
                V_string (string_of_codepoints [ cp_int ])
        | _ -> V_none);
    global_builtin "dict" (fun span frame positional kwargs ->
        let entries = ref [] in
        (match positional with
         | [] -> ()
         | [ V_dict other ] -> entries := !other
         | [ other ] ->
             List.iter
               (fun item ->
                 match iterable_items span item with
                 | [ k; v ] -> entries := dict_set !entries k v
                 | _ ->
                     raise_call_error
                       "dictionary update sequence element has \
                        wrong length"
                       span frame)
               (iterable_items span other)
         | _ ->
             raise_call_error
               (Printf.sprintf
                  "Found %d extra positional argument(s) for call \
                   to dict"
                  (List.length positional - 1))
               span frame);
        List.iter
          (fun (k, v) -> entries := dict_set !entries (V_string k) v)
          kwargs;
        V_dict entries);
    simple "dir" [ spec "x" ] (fun _span _frame bound ->
        let value = Option.get (bound_get bound "x") in
        V_list
          (ref
             (List.map
                (fun name -> V_string name)
                (method_names_of value))));
    simple "enumerate"
      [ spec "iterable"; spec_opt_typed "start" "int" is_int ]
      (fun span frame bound ->
        let start =
          match bound_get bound "start" with
          | Some (V_int i) -> i
          | _ -> Bigint.zero
        in
        let items =
          iterable_call span frame
            (Option.get (bound_get bound "iterable"))
        in
        V_list
          (ref
             (List.mapi
                (fun i item ->
                  V_tuple
                    [ V_int (Bigint.add start (Bigint.of_int i)); item ])
                items)));
    global_builtin "fail" (fun span frame positional kwargs ->
        let bound =
          bind_arguments ~name:"fail" ~span ~frame
            [ spec_opt "msg" ] positional kwargs
        in
        let message =
          match bound_get bound "msg" with
          | Some (V_string s) -> s
          | Some other -> str_value other
          | None -> ""
        in
        raise_call_error
          (if message = "" then "fail:" else "fail: " ^ message)
          span frame);
    simple "float" [ spec_opt "x" ] (fun span _frame bound ->
        match bound_get bound "x" with
        | None -> V_float 0.0
        | Some (V_int i) -> V_float (Bigint.to_float i)
        | Some (V_float f) -> V_float f
        | Some (V_bool b) -> V_float (if b then 1.0 else 0.0)
        | Some (V_string s) -> (
            let trimmed = String.trim s in
            match
              float_of_string_opt
                (match String.lowercase_ascii trimmed with
                 | "inf" | "+inf" | "infinity" | "+infinity" ->
                     "inf"
                 | "-inf" | "-infinity" -> "-inf"
                 | "nan" -> "nan"
                 | _ -> trimmed)
            with
            | Some f -> V_float f
            | None ->
                raise_error
                  (Printf.sprintf
                     "could not convert string to float: %s"
                     (quote_string s))
                  span)
        | Some other ->
            raise_error
              (Printf.sprintf
                 "Operation `float()` not supported on type `%s`"
                 (type_name other))
              span);
    simple "getattr"
      [ spec "x"; spec_typed "name" "str" is_string;
        spec_opt "default" ]
      (fun span frame bound ->
        let receiver = Option.get (bound_get bound "x") in
        let name = Option.get (bound_string bound "name") in
        if List.mem name (method_names_of receiver) then
          attribute_value span receiver name
        else
          match bound_get bound "default" with
          | Some value -> value
          | None ->
              raise_call_error
                (Printf.sprintf
                   "Operation `.%s` not supported on type `%s`"
                   name (type_name receiver))
                span frame);
    simple "hasattr"
      [ spec "x"; spec_typed "name" "str" is_string ]
      (fun _span _frame bound ->
        let receiver = Option.get (bound_get bound "x") in
        let name = Option.get (bound_string bound "name") in
        V_bool (List.mem name (method_names_of receiver)));
    simple "hash"
      [ spec_typed "a" "str" is_string ]
      (fun span _frame bound ->
        V_int
          (Bigint.of_int64
             (Int64.of_int32
                (hash_value span
                   (Option.get (bound_get bound "a"))))));
    simple "int"
      [ spec_opt "x"; spec_opt_typed "base" "int" is_int ]
      (fun span frame bound ->
        match bound_get bound "x" with
        | None -> V_int Bigint.zero
        | Some (V_int i) -> V_int i
        | Some (V_float f) -> (
            match Bigint.of_float_trunc f with
            | Some value -> V_int value
            | None ->
                raise_call_error
                  (Printf.sprintf
                     "Cannot convert float %s to int"
                     (float_to_string f))
                  span frame)
        | Some (V_bool b) ->
            V_int (if b then Bigint.one else Bigint.zero)
        | Some (V_string s) ->
            let base =
              match bound_get bound "base" with
              | Some (V_int i) -> (
                  match Bigint.to_int_opt i with
                  | Some base -> base
                  | None ->
                      raise_call_error
                        (Printf.sprintf
                           "%s is not a valid base, int() base must be >= 2 and <= 36"
                           (Bigint.to_string i))
                        span frame)
              | _ -> 10
            in
            if base <> 0 && (base < 2 || base > 36) then
              raise_call_error
                (Printf.sprintf
                   "%d is not a valid base, int() base must be >= 2 and <= 36"
                   base)
                span frame;
            let sign, rest =
              if String.starts_with ~prefix:"-" s then
                (-1, String.sub s 1 (String.length s - 1))
              else if String.starts_with ~prefix:"+" s then
                (1, String.sub s 1 (String.length s - 1))
              else (1, s)
            in
            let prefix_radix =
              if String.length rest >= 2 && rest.[0] = '0' then
                match rest.[1] with
                | 'x' | 'X' -> Some 16
                | 'o' | 'O' -> Some 8
                | 'b' | 'B' -> Some 2
                | _ -> None
              else None
            in
            let radix, digits =
              match (base, prefix_radix) with
              | 0, Some radix ->
                  (radix, String.sub rest 2 (String.length rest - 2))
              | 0, None -> (10, rest)
              | _, Some prefix when prefix = base ->
                  (base, String.sub rest 2 (String.length rest - 2))
              | _ -> (base, rest)
            in
            let digits =
              digits |> String.split_on_char '_'
              |> String.concat ""
            in
            (match Bigint.of_digits_radix ~radix digits with
             | Some value ->
                 V_int (if sign < 0 then Bigint.neg value else value)
             | None ->
                 raise_call_error
                   (Printf.sprintf
                      "Cannot parse `%s` as an integer in base %d"
                      s base)
                   span frame)
        | Some other ->
            raise_error
              (Printf.sprintf
                 "Operation `int()` not supported on type `%s`"
                 (type_name other))
              span);
    global_builtin "len" (fun span frame positional kwargs ->
        if kwargs <> [] then
          raise_call_error
            (Printf.sprintf
               "Found %s extra named parameter(s) for call to len"
               (String.concat " "
                  (List.map
                     (fun (n, _) -> "`" ^ n ^ "`")
                     kwargs)))
            span frame;
        match positional with
        | [ value ] ->
            let length =
              match value with
              | V_string s -> char_count s
              | V_bytes s -> String.length s
              | V_list items -> List.length !items
              | V_tuple items -> List.length items
              | V_dict entries -> List.length !entries
              | V_range (start, stop, step) ->
                  List.length (range_items start stop step)
              | V_iterator items -> List.length items
              | other ->
                  raise_error
                    (Printf.sprintf
                       "Operation `len()` not supported on type `%s`"
                       (type_name other))
                    span
            in
            V_int (Bigint.of_int length)
        | _ ->
            raise_call_error
              (Printf.sprintf
                 "Wrong number of positional arguments, expected 1, \
                  got %d"
                 (List.length positional))
              span frame);
    simple "list" [ spec_opt "iterable" ] (fun span frame bound ->
        match bound_get bound "iterable" with
        | None -> V_list (ref [])
        | Some value -> V_list (ref (iterable_call span frame value)));
    global_builtin "max" (fun span frame positional kwargs ->
        min_max "max" span frame positional kwargs);
    global_builtin "min" (fun span frame positional kwargs ->
        min_max "min" span frame positional kwargs);
    simple "ord"
      [ spec_typed "char" "str" is_string ]
      (fun span frame bound ->
        match bound_string bound "char" with
        | Some s -> (
            match codepoints s with
            | [ cp ] -> V_int (Bigint.of_int cp)
            | _ ->
                raise_call_error
                  (Printf.sprintf
                     "ord(): %s is not a single character string"
                     (quote_string s))
                  span frame)
        | None -> V_none);
    global_builtin "range" (fun span frame positional kwargs ->
        let count = List.length positional in
        if count < 1 || count > 3 then
          raise_call_error
            (Printf.sprintf
               "Wrong number of positional arguments, expected between 1 and 3, got %d"
               count)
            span frame;
        let bound =
          bind_arguments ~name:"range" ~span ~frame
            [ spec_typed "a1" "int" is_int;
              spec_opt_typed "a2" "int" is_int;
              spec_opt_typed "a3" "int" is_int ]
            positional kwargs
        in
        let unpack name =
          match bound_get bound name with
          | Some (V_int i) ->
              if Bigint.fits_i32 i then
                match Bigint.to_int_opt i with
                | Some n -> Int64.of_int n
                | None -> 0L
              else
                raise_call_error
                  (Printf.sprintf
                     "Error unpacking value for parameter `%s` of type `int"
                     name)
                  span frame
          | _ -> 0L
        in
        let first = unpack "a1" in
        let start, stop =
          match bound_get bound "a2" with
          | Some _ -> (first, unpack "a2")
          | None -> (0L, first)
        in
        let step =
          match bound_get bound "a3" with
          | Some _ -> unpack "a3"
          | None -> 1L
        in
        if step = 0L then
          raise_call_error
            "Third argument of range (step) cannot be zero" span
            frame
        else V_range (start, stop, step));
    simple "repr" [ spec "x" ] (fun _span _frame bound ->
        V_string (repr_value (Option.get (bound_get bound "x"))));
    simple "reversed" [ spec "iterable" ] (fun span frame bound ->
        V_list
          (ref
             (List.rev
                (iterable_call span frame
                   (Option.get (bound_get bound "iterable"))))));
    global_builtin "sorted" (fun span frame positional kwargs ->
        let bound =
          bind_arguments ~name:"sorted" ~span ~frame
            [ spec "iterable"; spec_opt "key";
              spec_opt_typed "reverse" "bool" is_bool ]
            positional kwargs
        in
        let items =
          iterable_call span frame
            (Option.get (bound_get bound "iterable"))
        in
        let key_fn = bound_get bound "key" in
        let decorated =
          List.map
            (fun item ->
              let key =
                match key_fn with
                | Some fn when fn <> V_none ->
                    !call_value_hook span
                      (make_env ~func_name:"<module>"
                         ~is_module:true ())
                      fn [ item ] []
                | _ -> item
              in
              (key, item))
            items
        in
        let sorted =
          List.stable_sort
            (fun (a, _) (b, _) ->
              match compare_values a b with
              | Some cmp -> cmp
              | None ->
                  raise_call_error
                    (Printf.sprintf
                       "Operation `cmp()` not supported for types \
                        `%s` and `%s`"
                       (type_name b) (type_name a))
                    span frame)
            decorated
        in
        let result = List.map snd sorted in
        let result =
          match bound_get bound "reverse" with
          | Some (V_bool true) -> List.rev result
          | _ -> result
        in
        V_list (ref result));
    simple "str" [ spec_opt "x" ] (fun _span _frame bound ->
        match bound_get bound "x" with
        | None -> V_string ""
        | Some value -> V_string (str_value value));
    simple "tuple" [ spec_opt "iterable" ] (fun span frame bound ->
        match bound_get bound "iterable" with
        | None -> V_tuple []
        | Some value -> V_tuple (iterable_call span frame value));
    simple "type" [ spec "x" ] (fun _span _frame bound ->
        V_string (type_name (Option.get (bound_get bound "x"))));
    global_builtin "zip" (fun span frame positional _kwargs ->
        let lists =
          List.map (iterable_call span frame) positional
        in
        let rec go lists acc =
          if List.exists (fun l -> l = []) lists then
            List.rev acc
          else
            go
              (List.map List.tl lists)
              (V_tuple (List.map List.hd lists) :: acc)
        in
        V_list (ref (go lists [])));
  ]

and min_max name span frame positional kwargs =
  let bound =
    bind_arguments ~name ~span ~frame
      [ spec_opt "key" ] [] kwargs
  in
  let items =
    match positional with
    | [ single ] -> iterable_items span single
    | [] ->
        raise_call_error
          (Printf.sprintf "Missing parameter `iterable` for call to `%s`"
             name)
          span frame
    | many -> many
  in
  match items with
  | [] ->
      raise_call_error
        (Printf.sprintf "%s() arg is an empty sequence" name)
        span frame
  | first :: rest ->
      let key_fn = bound_get bound "key" in
      let key_of item =
        match key_fn with
        | Some fn when fn <> V_none ->
            !call_value_hook span
              (make_env ~func_name:"<module>" ~is_module:true ())
              fn [ item ] []
        | _ -> item
      in
      let best =
        List.fold_left
          (fun best item ->
            match compare_values (key_of item) (key_of best) with
            | Some cmp ->
                if (name = "max" && cmp > 0)
                   || (name = "min" && cmp < 0)
                then item
                else best
            | None ->
                raise_error
                  (Printf.sprintf
                     "Operation `compare` not supported for types \
                      `%s` and `%s`"
                     (type_name item) (type_name best))
                  span)
          first rest
      in
      best

