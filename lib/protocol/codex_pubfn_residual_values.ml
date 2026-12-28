(* Completeness round (2026-12-24), protocol line: shared value
   layer for the 292 previously Unmapped_name pub fns in
   codex_production_pubfn_registry.  Upstream typed records are
   carried as Codex_json objects (serde_json::Value shape, copied
   from ococ lib/json.ml via Codex_json); rows are objects, tables
   are row lists, SQL WHERE/ORDER/LIMIT/upsert semantics are
   transcribed as pure list operations returning the new table
   plus the upstream result.  Completeness before correctness:
   decision logic, constants and error strings are 1:1; live
   backends (SQLite pool, tokio, ripgrep) enter as callbacks or
   row/path inputs supplied by the caller. *)

module J = Codex_json

type value = J.t
type row = value
type table = row list
type 'a outcome = ('a, string) result

let ok x = Ok x
let err msg = Error msg
let vs s = J.String s
let vi i = J.int i
let vi64 i = J.int64 i
let vb b = J.Bool b
let vl xs = J.Array xs
let vobj fields = J.Object fields
let vnull = J.Null
let vopt f = function None -> J.Null | Some x -> f x
let vstr_opt = vopt vs
let vint_opt = vopt vi
let vbool_opt = vopt vb

let field v key =
  match v with J.Object fields -> List.assoc_opt key fields | _ -> None

let has_field v key = field v key <> None

let str_field v key =
  match field v key with Some (J.String s) -> Some s | _ -> None

let str_field_or v key default =
  match str_field v key with Some s -> s | None -> default

let int_field v key =
  match field v key with Some j -> J.as_int j | None -> None

let int_field_or v key default =
  match int_field v key with Some i -> i | None -> default

let bool_field v key =
  match field v key with Some (J.Bool b) -> Some b | _ -> None

let bool_field_or v key default =
  match bool_field v key with Some b -> b | None -> default

let list_field v key =
  match field v key with Some (J.Array xs) -> xs | _ -> []

let str_list_field v key =
  List.filter_map (function J.String s -> Some s | _ -> None)
    (list_field v key)

let set_field v key value =
  match v with
  | J.Object fields ->
      J.Object
        ((key, value) :: List.filter (fun (k, _) -> k <> key) fields)
  | _ -> J.Object [ (key, value) ]

let set_fields v pairs =
  List.fold_left (fun acc (k, value) -> set_field acc k value) v pairs

let remove_field v key =
  match v with
  | J.Object fields ->
      J.Object (List.filter (fun (k, _) -> k <> key) fields)
  | _ -> v

let remove_fields v keys =
  List.fold_left remove_field v keys

(* Field present and not JSON null (Rust Option::is_some). *)
let opt_field v key =
  match field v key with Some J.Null | None -> None | Some j -> Some j

let is_some_field v key = opt_field v key <> None

let eq_str_field v key s = str_field v key = Some s

let trim = J.rust_trim
let lower = String.lowercase_ascii

let starts_with s prefix =
  let n = String.length prefix in
  String.length s >= n && String.sub s 0 n = prefix

let ends_with s suffix =
  let n = String.length suffix and m = String.length s in
  m >= n && String.sub s (m - n) n = suffix

let strip_suffix s suffix =
  if ends_with s suffix then
    Some (String.sub s 0 (String.length s - String.length suffix))
  else None

let contains_sub s needle =
  let n = String.length needle and m = String.length s in
  if n = 0 then true
  else
    let rec go i =
      i + n <= m && (String.sub s i n = needle || go (i + 1))
    in
    go 0

let join_path dir name =
  if dir = "" then name
  else if ends_with dir "/" then dir ^ name
  else dir ^ "/" ^ name

let basename path =
  match String.rindex_opt path '/' with
  | Some i -> String.sub path (i + 1) (String.length path - i - 1)
  | None -> path

let dirname path =
  match String.rindex_opt path '/' with
  | Some 0 -> "/"
  | Some i -> String.sub path 0 i
  | None -> ""

let is_absolute_path path =
  starts_with path "/"
  || (String.length path >= 3
      && path.[1] = ':'
      && (path.[2] = '/' || path.[2] = '\\'))

let split_on_char = String.split_on_char

let take n xs =
  let rec go n acc = function
    | [] -> List.rev acc
    | _ when n <= 0 -> List.rev acc
    | x :: rest -> go (n - 1) (x :: acc) rest
  in
  go n [] xs

let drop n xs =
  let rec go n = function
    | [] -> []
    | _ :: rest when n > 0 -> go (n - 1) rest
    | ys -> ys
  in
  go n xs

let chunks size xs =
  if size <= 0 then [ xs ]
  else
    let rec go acc = function
      | [] -> List.rev acc
      | ys -> go (take size ys :: acc) (drop size ys)
    in
    go [] xs

let last_opt xs =
  match List.rev xs with [] -> None | x :: _ -> Some x

let find_index pred xs =
  let rec go i = function
    | [] -> None
    | x :: rest -> if pred x then Some i else go (i + 1) rest
  in
  go 0 xs

let remove_at i xs =
  List.filteri (fun j _ -> j <> i) xs

let sort_by_str key rows =
  List.sort
    (fun a b ->
      String.compare (str_field_or a key "") (str_field_or b key ""))
    rows

let sort_by_str_desc key rows =
  List.sort
    (fun a b ->
      String.compare (str_field_or b key "") (str_field_or a key ""))
    rows

let sort_by_int key rows =
  List.sort
    (fun a b -> compare (int_field_or a key 0) (int_field_or b key 0))
    rows

let sort_by_int_desc key rows =
  List.sort
    (fun a b -> compare (int_field_or b key 0) (int_field_or a key 0))
    rows

(* SQL helpers over row tables. *)
let find_row rows key value =
  List.find_opt (fun r -> eq_str_field r key value) rows

let row_exists rows key value = find_row rows key value <> None

let delete_rows rows pred =
  let kept = List.filter (fun r -> not (pred r)) rows in
  (kept, List.length rows - List.length kept)

let update_rows rows pred update =
  let count = ref 0 in
  let rows' =
    List.map
      (fun r ->
        if pred r then begin
          incr count;
          update r
        end
        else r)
      rows
  in
  (rows', !count)

(* INSERT ... ON CONFLICT(key) DO UPDATE: replace matching row's
   [fields] from [row], else append [row]. *)
let upsert_row rows key row fields =
  match str_field row key with
  | Some kv when row_exists rows key kv ->
      List.map
        (fun r ->
          if eq_str_field r key kv then
            List.fold_left
              (fun acc f ->
                match field row f with
                | Some v -> set_field acc f v
                | None -> acc)
              r fields
          else r)
        rows
  | _ -> rows @ [ row ]

let dedup_sorted xs =
  match List.sort String.compare xs with
  | [] -> []
  | x :: rest ->
      let rec go acc prev = function
        | [] -> List.rev acc
        | y :: ys ->
            if y = prev then go acc prev ys else go (y :: acc) y ys
      in
      go [ x ] x rest

let char_count s =
  (* Rust str::chars().count(): Unicode scalar values. *)
  let n = String.length s in
  let rec go i acc =
    if i >= n then acc
    else
      let b = Char.code s.[i] in
      let len =
        if b < 0x80 then 1
        else if b land 0xE0 = 0xC0 then 2
        else if b land 0xF0 = 0xE0 then 3
        else if b land 0xF8 = 0xF0 then 4
        else 1
      in
      go (i + len) (acc + 1)
  in
  go 0 0

let uuid_like seed =
  (* Deterministic stand-in for Uuid::now_v7/new_v4 where the exact
     value is caller-observed only as an opaque id. *)
  Printf.sprintf "00000000-0000-7000-8000-%012d" (abs seed mod 1_000_000_000_000)
