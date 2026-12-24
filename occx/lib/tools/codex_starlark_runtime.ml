(* Starlark runtime values: environments, operators, indexing.
   See codex_starlark_value.ml for provenance. *)

include Codex_starlark_value

let is_digit c = c >= '0' && c <= '9'

(* ============================================================ *)
(* Evaluator                                                    *)
(* ============================================================ *)

let make_env ?parent ~func_name ~is_module () =
  { vars = ref []; parent; func_name; is_module }

let rec env_lookup env name =
  match List.assoc_opt name !(env.vars) with
  | Some cell -> Some cell
  | None -> (
      match env.parent with
      | Some parent -> env_lookup parent name
      | None -> None)

let rec env_visible_names env =
  List.map fst !(env.vars)
  @ (match env.parent with
     | Some parent -> env_visible_names parent
     | None -> [])

let env_assign env name value =
  match List.assoc_opt name !(env.vars) with
  | Some cell -> cell := value
  | None -> env.vars := (name, ref value) :: !(env.vars)

(* Edit distance for "did you mean" suggestions, as the
   starlark crate's variable-not-found diagnostic
   (nearest candidate within distance 2). *)
let edit_distance a b =
  let la = String.length a in
  let lb = String.length b in
  let prev = Array.init (lb + 1) (fun j -> j) in
  let curr = Array.make (lb + 1) 0 in
  for i = 1 to la do
    curr.(0) <- i;
    for j = 1 to lb do
      let cost = if a.[i - 1] = b.[j - 1] then 0 else 1 in
      curr.(j) <-
        min (prev.(j) + 1) (min (curr.(j - 1) + 1) (prev.(j - 1) + cost))
    done;
    Array.blit curr 0 prev 0 (lb + 1)
  done;
  prev.(lb)

(* Names the compiler knows statically in this module
   (assignments, defs, loop targets), set by the
   evaluator before execution: suggestions consider
   them even before the assignment runs. *)
let module_scope_names : string list ref = ref []

let variable_not_found env name span =
  let candidates = !module_scope_names @ env_visible_names env in
  let best =
    List.fold_left
      (fun best candidate ->
        let distance = edit_distance name candidate in
        match best with
        | Some (_, best_distance) when best_distance <= distance ->
            best
        | _ -> Some (candidate, distance))
      None candidates
  in
  let message =
    match best with
    | Some (candidate, distance) when distance <= 2 ->
        Printf.sprintf "Variable `%s` not found, did you mean `%s`?"
          name candidate
    | _ -> Printf.sprintf "Variable `%s` not found" name
  in
  raise_error message span

let range_items start stop step =
  let rec go current acc =
    if (step > 0L && current >= stop)
       || (step < 0L && current <= stop)
    then List.rev acc
    else go (Int64.add current step) (V_int current :: acc)
  in
  go start []

let iterable_items span = function
  | V_list items -> !items
  | V_tuple items -> items
  | V_dict entries -> List.map fst !entries
  | V_range (start, stop, step) -> range_items start stop step
  | V_iterator items -> items
  | other ->
      raise_error
        (Printf.sprintf "Operation `(iter)` not supported on type `%s`"
           (type_name other))
        span

let dict_get entries key =
  List.find_opt (fun (k, _) -> values_equal k key) entries
  |> Option.map snd

let dict_set entries key value =
  let rec go = function
    | [] -> [ (key, value) ]
    | (k, _) :: rest when values_equal k key -> (key, value) :: rest
    | entry :: rest -> entry :: go rest
  in
  go entries

let op_not_supported op a b span =
  raise_error
    (Printf.sprintf
       "Operation `%s` not supported for types `%s` and `%s`" op
       (type_name a) (type_name b))
    span

let numeric_pair a b =
  match (a, b) with
  | V_int x, V_int y -> Some (`Int (x, y))
  | V_int x, V_float y -> Some (`Float (Int64.to_float x, y))
  | V_float x, V_int y -> Some (`Float (x, Int64.to_float y))
  | V_float x, V_float y -> Some (`Float (x, y))
  | _ -> None

let floor_div_int x y =
  let q = Int64.div x y in
  let r = Int64.rem x y in
  if r <> 0L && (r < 0L) <> (y < 0L) then Int64.sub q 1L else q

let floor_mod_int x y =
  let r = Int64.rem x y in
  if r <> 0L && (r < 0L) <> (y < 0L) then Int64.add r y else r

let repeat_string s count =
  if count <= 0L then ""
  else
    let buf = Buffer.create (String.length s * Int64.to_int count) in
    for _ = 1 to Int64.to_int count do
      Buffer.add_string buf s
    done;
    Buffer.contents buf

let repeat_list items count =
  if count <= 0L then []
  else
    let rec go n acc =
      if n = 0 then acc else go (n - 1) (items @ acc)
    in
    go (Int64.to_int count) []

(* %-formatting (starlark string % operator): %s %r %d
   %i %x %X %o %e %f %g %% with flags/width/precision. *)
let percent_format span format args =
  let args =
    match args with V_tuple items -> items | single -> [ single ]
  in
  let buf = Buffer.create 64 in
  let remaining = ref args in
  let next_arg () =
    match !remaining with
    | [] ->
        raise_error "not enough arguments for format string" span
    | arg :: rest ->
        remaining := rest;
        arg
  in
  let i = ref 0 in
  let n = String.length format in
  while !i < n do
    if format.[!i] <> '%' then begin
      Buffer.add_char buf format.[!i];
      incr i
    end
    else begin
      incr i;
      if !i < n && format.[!i] = '%' then begin
        Buffer.add_char buf '%';
        incr i
      end
      else begin
        let spec_start = !i - 1 in
        if
          !i < n
          && not (String.contains "srdxXoefgEc%" format.[!i])
        then
          raise_error
            (Printf.sprintf "Unsupported format character: '%c'"
               format.[!i])
            span;
        if !i >= n then
          raise_error "incomplete format specifier" span;
        let conversion = format.[!i] in
        incr i;
        let spec =
          String.sub format spec_start (!i - spec_start)
        in
        let arg = next_arg () in
        let rendered =
          match conversion with
          | 's' -> (
              (* width/flags via a %s-shaped spec *)
              try Printf.sprintf (Scanf.format_from_string spec "%s")
                    (str_value arg)
              with _ -> str_value arg)
          | 'r' -> repr_value arg
          | 'd' | 'i' -> (
              match arg with
              | V_int value ->
                  (try
                     Printf.sprintf
                       (Scanf.format_from_string
                          (String.sub spec 0 (String.length spec - 1)
                           ^ "Ld")
                          "%Ld")
                       value
                   with _ -> Int64.to_string value)
              | V_float value ->
                  Int64.to_string (Int64.of_float value)
              | _ ->
                  raise_error
                    (Printf.sprintf
                       "%%%c format: a number is required, not %s"
                       conversion (type_name arg))
                    span)
          | 'x' | 'X' | 'o' -> (
              match arg with
              | V_int value ->
                  let ocaml_spec =
                    String.sub spec 0 (String.length spec - 1)
                    ^ "L" ^ String.make 1 conversion
                  in
                  (try
                     Printf.sprintf
                       (Scanf.format_from_string ocaml_spec "%Ld")
                       value
                   with _ -> Int64.to_string value)
              | _ ->
                  raise_error
                    (Printf.sprintf
                       "%%%c format: an integer is required, not %s"
                       conversion (type_name arg))
                    span)
          | 'e' | 'E' | 'f' | 'F' | 'g' | 'G' -> (
              match arg with
              | V_int value ->
                  Printf.sprintf
                    (Scanf.format_from_string spec "%f")
                    (Int64.to_float value)
              | V_float value ->
                  Printf.sprintf
                    (Scanf.format_from_string spec "%f") value
              | _ ->
                  raise_error
                    (Printf.sprintf
                       "%%%c format: a float is required, not %s"
                       conversion (type_name arg))
                    span)
          | 'c' -> (
              match arg with
              | V_int value ->
                  string_of_codepoints [ Int64.to_int value ]
              | V_string s when char_count s = 1 -> s
              | _ ->
                  raise_error "%c requires int or char" span)
          | _ ->
              raise_error
                (Printf.sprintf
                   "Unsupported format character: '%c'" conversion)
                span
        in
        Buffer.add_string buf rendered
      end
    end
  done;
  if !remaining <> [] then
    raise_error "not all arguments converted during string formatting"
      span;
  Buffer.contents buf

let apply_binary op left right span =
  match op with
  | "+" -> (
      match (left, right) with
      | V_string a, V_string b -> V_string (a ^ b)
      | V_bytes a, V_bytes b -> V_bytes (a ^ b)
      | V_list a, V_list b -> V_list (ref (!a @ !b))
      | V_tuple a, V_tuple b -> V_tuple (a @ b)
      | _ -> (
          match numeric_pair left right with
          | Some (`Int (x, y)) -> V_int (Int64.add x y)
          | Some (`Float (x, y)) -> V_float (x +. y)
          | None -> op_not_supported op left right span))
  | "-" -> (
      match numeric_pair left right with
      | Some (`Int (x, y)) -> V_int (Int64.sub x y)
      | Some (`Float (x, y)) -> V_float (x -. y)
      | None -> op_not_supported op left right span)
  | "*" -> (
      match (left, right) with
      | V_string s, V_int count -> V_string (repeat_string s count)
      | V_int count, V_string s -> V_string (repeat_string s count)
      | V_bytes s, V_int count -> V_bytes (repeat_string s count)
      | V_int count, V_bytes s -> V_bytes (repeat_string s count)
      | V_list items, V_int count ->
          V_list (ref (repeat_list !items count))
      | V_int count, V_list items ->
          V_list (ref (repeat_list !items count))
      | V_tuple items, V_int count ->
          V_tuple (repeat_list items count)
      | V_int count, V_tuple items ->
          V_tuple (repeat_list items count)
      | _ -> (
          match numeric_pair left right with
          | Some (`Int (x, y)) -> V_int (Int64.mul x y)
          | Some (`Float (x, y)) -> V_float (x *. y)
          | None -> op_not_supported op left right span))
  | "/" -> (
      match numeric_pair left right with
      | Some (`Int (x, y)) ->
          if y = 0L then
            raise_error
              (Printf.sprintf "Division by zero: %Ld / %Ld" x y)
              span
          else V_float (Int64.to_float x /. Int64.to_float y)
      | Some (`Float (x, y)) ->
          if y = 0.0 then
            raise_error
              (Printf.sprintf "Division by zero: %s / %s"
                 (float_to_string x) (float_to_string y))
              span
          else V_float (x /. y)
      | None -> op_not_supported op left right span)
  | "//" -> (
      match numeric_pair left right with
      | Some (`Int (x, y)) ->
          if y = 0L then
            raise_error
              (Printf.sprintf "Floor division by zero: %Ld // %Ld" x y)
              span
          else V_int (floor_div_int x y)
      | Some (`Float (x, y)) ->
          if y = 0.0 then
            raise_error
              (Printf.sprintf "Floor division by zero: %s // %s"
                 (float_to_string x) (float_to_string y))
              span
          else V_float (Float.floor (x /. y))
      | None -> op_not_supported op left right span)
  | "%" -> (
      match left with
      | V_string format -> V_string (percent_format span format right)
      | _ -> (
          match numeric_pair left right with
          | Some (`Int (x, y)) ->
              if y = 0L then
                raise_error
                  (Printf.sprintf "Modulo by zero: %Ld %% %Ld" x y)
                  span
              else V_int (floor_mod_int x y)
          | Some (`Float (x, y)) ->
              if y = 0.0 then
                raise_error "Modulo by zero" span
              else
                V_float (x -. Float.floor (x /. y) *. y)
          | None -> op_not_supported op left right span))
  | "<<" | ">>" -> (
      match (left, right) with
      | V_int x, V_int y ->
          if y < 0L then
            raise_error "negative shift count" span
          else if op = "<<" then
            V_int (Int64.shift_left x (Int64.to_int y))
          else V_int (Int64.shift_right x (Int64.to_int y))
      | _ -> op_not_supported op left right span)
  | "&" | "|" | "^" -> (
      match (left, right) with
      | V_int x, V_int y ->
          V_int
            (match op with
             | "&" -> Int64.logand x y
             | "|" -> Int64.logor x y
             | _ -> Int64.logxor x y)
      | V_bool x, V_bool y ->
          V_bool
            (match op with
             | "&" -> x && y
             | "|" -> x || y
             | _ -> x <> y)
      | _ -> op_not_supported op left right span)
  | _ -> op_not_supported op left right span

let apply_compare op left right span =
  match op with
  | "==" -> values_equal left right
  | "!=" -> not (values_equal left right)
  | "in" | "not in" ->
      let found =
        match right with
        | V_string haystack -> (
            match left with
            | V_string needle ->
                let rec search i =
                  i + String.length needle <= String.length haystack
                  && (String.sub haystack i (String.length needle)
                      = needle
                      || search (i + 1))
                in
                needle = "" || search 0
            | _ ->
                raise_error
                  (Printf.sprintf
                     "Operation `in` not supported for types `%s` \
                      and `%s`"
                     (type_name left) (type_name right))
                  span)
        | V_dict entries -> dict_get !entries left <> None
        | V_range (start, stop, step) -> (
            match left with
            | V_int value ->
                if step > 0L then
                  value >= start && value < stop
                  && Int64.rem (Int64.sub value start) step = 0L
                else
                  value <= start && value > stop
                  && Int64.rem (Int64.sub start value)
                       (Int64.neg step)
                     = 0L
            | _ -> false)
        | _ ->
            List.exists
              (values_equal left)
              (iterable_items span right)
      in
      if op = "in" then found else not found
  | _ -> (
      match compare_values left right with
      | Some cmp ->
          (match op with
           | "<" -> cmp < 0
           | "<=" -> cmp <= 0
           | ">" -> cmp > 0
           | ">=" -> cmp >= 0
           | _ -> false)
      | None ->
          raise_error
            (Printf.sprintf
               "Operation `compare` not supported for types `%s` \
                and `%s`"
               (type_name left) (type_name right))
            span)

let normalize_index span length index =
  let normalized =
    if index < 0L then Int64.add index (Int64.of_int length)
    else index
  in
  if normalized < 0L || normalized >= Int64.of_int length then
    raise_error
      (Printf.sprintf "Index `%Ld` is out of bound" index)
      span
  else Int64.to_int normalized

let apply_index span container index =
  match container with
  | V_list items -> (
      match index with
      | V_int i ->
          List.nth !items (normalize_index span (List.length !items) i)
      | _ ->
          raise_error
            (Printf.sprintf
               "list indices must be integers, not %s"
               (type_name index))
            span)
  | V_tuple items -> (
      match index with
      | V_int i ->
          List.nth items (normalize_index span (List.length items) i)
      | _ ->
          raise_error
            (Printf.sprintf
               "tuple indices must be integers, not %s"
               (type_name index))
            span)
  | V_string s -> (
      match index with
      | V_int i ->
          let cps = codepoints s in
          V_string
            (string_of_codepoints
               [ List.nth cps (normalize_index span (List.length cps) i) ])
      | _ ->
          raise_error
            (Printf.sprintf
               "string indices must be integers, not %s"
               (type_name index))
            span)
  | V_bytes s -> (
      match index with
      | V_int i ->
          V_int
            (Int64.of_int
               (Char.code
                  s.[normalize_index span (String.length s) i]))
      | _ ->
          raise_error "bytes indices must be integers" span)
  | V_dict entries -> (
      match dict_get !entries index with
      | Some value -> value
      | None ->
          raise_error
            (Printf.sprintf "Key `%s` was not found"
               (repr_value index))
            span)
  | V_range (start, stop, step) -> (
      match index with
      | V_int i ->
          let items = range_items start stop step in
          List.nth items (normalize_index span (List.length items) i)
      | _ -> raise_error "range indices must be integers" span)
  | other ->
      raise_error
        (Printf.sprintf
           "Operation `[]` not supported on type `%s`"
           (type_name other))
        span

let apply_slice span container start stop step =
  let step_value =
    match step with
    | None -> 1L
    | Some (V_int i) ->
        if i = 0L then
          raise_error "slice step cannot be zero" span
        else i
    | Some other ->
        raise_error
          (Printf.sprintf "slice indices must be integers, not %s"
             (type_name other))
          span
  in
  let bound value length default =
    match value with
    | None -> default
    | Some (V_int i) ->
        let normalized =
          if i < 0L then Int64.add i (Int64.of_int length) else i
        in
        if step_value > 0L then
          max 0L (min (Int64.of_int length) normalized)
        else max (-1L) (min (Int64.of_int (length - 1)) normalized)
    | Some other ->
        raise_error
          (Printf.sprintf "slice indices must be integers, not %s"
             (type_name other))
          span
  in
  let slice_items items =
    let length = List.length items in
    let start_at =
      bound start length
        (if step_value > 0L then 0L
         else Int64.of_int (length - 1))
    in
    let stop_at =
      bound stop length
        (if step_value > 0L then Int64.of_int length else -1L)
    in
    let rec go current acc =
      if (step_value > 0L && current >= stop_at)
         || (step_value < 0L && current <= stop_at)
      then List.rev acc
      else
        go (Int64.add current step_value)
          (List.nth items (Int64.to_int current) :: acc)
    in
    go start_at []
  in
  match container with
  | V_list items -> V_list (ref (slice_items !items))
  | V_tuple items -> V_tuple (slice_items items)
  | V_string s ->
      V_string
        (string_of_codepoints
           (List.map
              (function V_int cp -> Int64.to_int cp | _ -> 0)
              (slice_items
                 (List.map
                    (fun cp -> V_int (Int64.of_int cp))
                    (codepoints s)))))
  | V_bytes s ->
      let items =
        slice_items
          (List.init (String.length s) (fun i ->
               V_int (Int64.of_int (Char.code s.[i]))))
      in
      V_bytes
        (String.of_seq
           (List.to_seq
              (List.map
                 (function
                   | V_int code -> Char.chr (Int64.to_int code)
                   | _ -> '\000')
                 items)))
  | other ->
      raise_error
        (Printf.sprintf
           "Operation `[]` not supported on type `%s`"
           (type_name other))
        span

