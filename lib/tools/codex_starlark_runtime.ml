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
    else
      go (Int64.add current step)
        (V_int (Bigint.of_int64 current) :: acc)
  in
  go start []

(* the crate unpacks indices/counts as i32 *)
let i32_of_bigint span value =
  if Bigint.fits_i32 value then
    match Bigint.to_int_opt value with
    | Some n -> n
    | None -> 0
  else
    raise_error
      (Printf.sprintf
         "Integer value is too big to fit in i32: %s"
         (Bigint.to_string value))
      span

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
  | V_int x, V_float y -> Some (`Float (Bigint.to_float x, y))
  | V_float x, V_int y -> Some (`Float (x, Bigint.to_float y))
  | V_float x, V_float y -> Some (`Float (x, y))
  | _ -> None

let repeat_string span s count =
  if Bigint.sign count <= 0 then ""
  else
    let count = i32_of_bigint span count in
    let buf = Buffer.create (String.length s * count) in
    for _ = 1 to count do
      Buffer.add_string buf s
    done;
    Buffer.contents buf

let repeat_list span items count =
  if Bigint.sign count <= 0 then []
  else
    let rec go n acc =
      if n = 0 then acc else go (n - 1) (items @ acc)
    in
    go (i32_of_bigint span count) []

(* %-formatting (starlark string % operator): only
   %s %r %d %x %X %o %e %E %f %F %g %G %% -- flags,
   width and precision are unsupported format
   characters in the crate, as are %i and %c. *)
let percent_format span format args =
  let args =
    match args with V_tuple items -> items | single -> [ single ]
  in
  let buf = Buffer.create 64 in
  let remaining = ref args in
  let next_arg () =
    match !remaining with
    | [] ->
        raise_error "Not enough arguments for format string" span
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
      if !i >= n then raise_error "Incomplete format" span;
      let conversion = format.[!i] in
      incr i;
      if conversion = '%' then Buffer.add_char buf '%'
      else if not (String.contains "srdxXoeEfFgG" conversion) then
        raise_error
          (Printf.sprintf "Unsupported format character: '%c'"
             conversion)
          span
      else begin
        let arg = next_arg () in
        let rendered =
          match conversion with
          | 's' -> str_value arg
          | 'r' -> repr_value arg
          | 'd' | 'x' | 'X' | 'o' -> (
              let int_value =
                match arg with
                | V_int value -> Some value
                | V_float value when conversion = 'd' -> (
                    match Bigint.of_float_trunc value with
                    | Some value -> Some value
                    | None -> None)
                | _ -> None
              in
              match int_value with
              | Some value ->
                  let sign =
                    if Bigint.sign value < 0 then "-" else ""
                  in
                  let magnitude =
                    match conversion with
                    | 'd' -> Bigint.to_string (Bigint.abs value)
                    | 'x' ->
                        Bigint.to_string_radix_abs ~radix:16 value
                    | 'X' ->
                        String.uppercase_ascii
                          (Bigint.to_string_radix_abs ~radix:16
                             value)
                    | _ ->
                        Bigint.to_string_radix_abs ~radix:8 value
                  in
                  sign ^ magnitude
              | None ->
                  raise_error
                    (Printf.sprintf
                       "Operation `format(%%%c)` not supported on type `%s`"
                       conversion (type_name arg))
                    span)
          | _ -> (
              (* e E f F g G *)
              let float_value =
                match arg with
                | V_int value -> Some (Bigint.to_float value)
                | V_float value -> Some value
                | _ -> None
              in
              match float_value with
              | Some value ->
                  (* crate: %g/%G render the float Display
                     (same shape as str(), %G uppercases
                     only the exponent marker); %e/%E/%f/%F
                     use fixed/scientific for finite values
                     and the Display wordings (+inf/-inf/
                     nan) for non-finite ones.  Oracle
                     probes fix round 15: "%g" % 100000.0
                     is "100000.0", "%G" % 1000000 is
                     "1E+06", "%e" % inf is "+inf". *)
                  if conversion = 'g' then float_to_string value
                  else if conversion = 'G' then
                    String.map
                      (fun c -> if c = 'e' then 'E' else c)
                      (float_to_string value)
                  else if
                    Float.is_nan value || Float.is_infinite value
                  then float_to_string value
                  else
                    Printf.sprintf
                      (Scanf.format_from_string
                         ("%" ^ String.make 1 conversion) "%f")
                      value
              | None ->
                  raise_error
                    (Printf.sprintf
                       "Type of parameters mismatch, expected `float | int`, actual `%s (repr: %s)`"
                       (type_name arg) (repr_value arg))
                    span)
        in
        Buffer.add_string buf rendered
      end
    end
  done;
  if !remaining <> [] then
    raise_error "Too many arguments for format string" span;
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
          | Some (`Int (x, y)) -> V_int (Bigint.add x y)
          | Some (`Float (x, y)) -> V_float (x +. y)
          | None -> op_not_supported op left right span))
  | "-" -> (
      match numeric_pair left right with
      | Some (`Int (x, y)) -> V_int (Bigint.sub x y)
      | Some (`Float (x, y)) -> V_float (x -. y)
      | None -> op_not_supported op left right span)
  | "*" -> (
      match (left, right) with
      | V_string s, V_int count -> V_string (repeat_string span s count)
      | V_int count, V_string s -> V_string (repeat_string span s count)
      | V_bytes s, V_int count -> V_bytes (repeat_string span s count)
      | V_int count, V_bytes s -> V_bytes (repeat_string span s count)
      | V_list items, V_int count ->
          V_list (ref (repeat_list span !items count))
      | V_int count, V_list items ->
          V_list (ref (repeat_list span !items count))
      | V_tuple items, V_int count ->
          V_tuple (repeat_list span items count)
      | V_int count, V_tuple items ->
          V_tuple (repeat_list span items count)
      | _ -> (
          match numeric_pair left right with
          | Some (`Int (x, y)) -> V_int (Bigint.mul x y)
          | Some (`Float (x, y)) -> V_float (x *. y)
          | None -> op_not_supported op left right span))
  | "/" -> (
      match numeric_pair left right with
      | Some (`Int (x, y)) ->
          if Bigint.is_zero y then
            raise_error
              (Printf.sprintf "Division by zero: %s / %s"
                 (Bigint.to_string x) (Bigint.to_string y))
              span
          else V_float (Bigint.to_float x /. Bigint.to_float y)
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
          if Bigint.is_zero y then
            raise_error
              (Printf.sprintf "Floor division by zero: %s // %s"
                 (Bigint.to_string x) (Bigint.to_string y))
              span
          else V_int (fst (Bigint.floor_divmod x y))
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
              if Bigint.is_zero y then
                raise_error
                  (Printf.sprintf "Modulo by zero: %s %% %s"
                     (Bigint.to_string x) (Bigint.to_string y))
                  span
              else V_int (snd (Bigint.floor_divmod x y))
          | Some (`Float (x, y)) ->
              if y = 0.0 then
                raise_error "Modulo by zero" span
              else
                V_float (x -. Float.floor (x /. y) *. y)
          | None -> op_not_supported op left right span))
  | "<<" | ">>" -> (
      match (left, right) with
      | V_int x, V_int y ->
          if Bigint.sign y < 0 then
            raise_error
              (if op = "<<" then "Negative left shift"
               else "Negative right shift")
              span
          else
            (* crate bound: left shift count over 100000
               overflows (zero exempt); right shift is
               unbounded *)
            if
              op = "<<" && not (Bigint.is_zero x)
              && Bigint.compare y (Bigint.of_int 100_000) > 0
            then
              raise_error
                "Integer overflow computing left shift" span
            else
              let count =
                match Bigint.to_int_opt y with
                | Some count -> count
                | None -> max_int
              in
              if op = "<<" then
                V_int
                  (if Bigint.is_zero x then Bigint.zero
                   else Bigint.shift_left x count)
              else V_int (Bigint.shift_right x count)
      | _ -> op_not_supported op left right span)
  | "&" | "|" | "^" -> (
      match (left, right) with
      | V_int x, V_int y ->
          V_int
            (match op with
             | "&" -> Bigint.logand x y
             | "|" -> Bigint.logor x y
             | _ -> Bigint.logxor x y)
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
                let start = Bigint.of_int64 start in
                let stop = Bigint.of_int64 stop in
                let step = Bigint.of_int64 step in
                if Bigint.sign step > 0 then
                  Bigint.compare value start >= 0
                  && Bigint.compare value stop < 0
                  && Bigint.is_zero
                       (Bigint.rem (Bigint.sub value start) step)
                else
                  Bigint.compare value start <= 0
                  && Bigint.compare value stop > 0
                  && Bigint.is_zero
                       (Bigint.rem (Bigint.sub start value)
                          (Bigint.neg step))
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
  let index_int = i32_of_bigint span index in
  let normalized =
    if index_int < 0 then index_int + length else index_int
  in
  if normalized < 0 || normalized >= length then
    raise_error
      (Printf.sprintf "Index `%s` is out of bound"
         (Bigint.to_string index))
      span
  else normalized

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
            (Bigint.of_int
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
    | None -> 1
    | Some (V_int i) ->
        let step = i32_of_bigint span i in
        if step = 0 then
          raise_error "slice step cannot be zero" span
        else step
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
        let i = i32_of_bigint span i in
        let normalized = if i < 0 then i + length else i in
        if step_value > 0 then max 0 (min length normalized)
        else max (-1) (min (length - 1) normalized)
    | Some other ->
        raise_error
          (Printf.sprintf "slice indices must be integers, not %s"
             (type_name other))
          span
  in
  let slice_items items =
    let length = List.length items in
    let start_at =
      bound start length (if step_value > 0 then 0 else length - 1)
    in
    let stop_at =
      bound stop length (if step_value > 0 then length else -1)
    in
    let rec go current acc =
      if (step_value > 0 && current >= stop_at)
         || (step_value < 0 && current <= stop_at)
      then List.rev acc
      else
        go (current + step_value)
          (List.nth items current :: acc)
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
              (function
                | V_int cp -> (
                    match Bigint.to_int_opt cp with
                    | Some cp -> cp
                    | None -> 0)
                | _ -> 0)
              (slice_items
                 (List.map
                    (fun cp -> V_int (Bigint.of_int cp))
                    (codepoints s)))))
  | V_bytes s ->
      let items =
        slice_items
          (List.init (String.length s) (fun i ->
               V_int (Bigint.of_int (Char.code s.[i]))))
      in
      V_bytes
        (String.of_seq
           (List.to_seq
              (List.map
                 (function
                   | V_int code -> (
                       match Bigint.to_int_opt code with
                       | Some code -> Char.chr code
                       | None -> '\000')
                   | _ -> '\000')
                 items)))
  | other ->
      raise_error
        (Printf.sprintf
           "Operation `[]` not supported on type `%s`"
           (type_name other))
        span
