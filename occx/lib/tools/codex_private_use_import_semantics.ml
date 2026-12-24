(* Completeness deepening round 29 (2026-12-25, tools
   line): the attribute surface closed in round 28, so
   this round bodies the largest remaining declaration
   layer -- private [use] imports.  Masked census over
   the 18 owning crates (upstream 52baeae; string/
   comment/char-literal masked; 636 files) finds 11,648
   [use] statements: pub 590, pub(crate) 94,
   pub(super) 4 (the re-export layer, closed in earlier
   rounds) and private 10,960, reproducing the rough
   grep denominator registered since round 25.  Every
   private import is one unbraced path (upstream
   rustfmt item granularity; 0 braced groups): plain
   10,638, glob [::*] 167, alias [as] 155 (24 of them
   [as _], trait-in-scope only); origins crate 2,322,
   std 1,514, super 808, self 29, type-path 13
   (capitalised root, e.g. [use McpProtocolMode::Legacy;]
   inside a fn), external 6,274 over 169 distinct
   roots; 612 of the 636 files carry imports, 176
   (source, statement) pairs repeat in distinct scopes
   and are bodied as separate occurrences keyed by
   line.  This module is the shared semantic core; the
   eight sibling registry modules body all 10,960
   occurrences semantic 1:1 (source, line, statement
   verbatim with whitespace collapsed): [segments]/
   [root]/[leaf] split the path, [alias]/[is_glob]/
   [kind] classify the binding form, [bound_name] is
   the name the import binds in its scope (None for a
   glob or [as _], which bind no single name), [origin]
   is where the path resolves from; host effects stay
   with the caller via [run]'s check callback.  ococ
   overlap: ococ is OCaml and has no Rust [use]
   surface (one [open] in lib/); registered only, no
   replacement. *)

type private_import = {
  source : string;
  line : int;
  stmt : string;
}

let run ~check import = check import

(* The path text between [use ] and the trailing [;],
   with any [ as ALIAS] suffix removed. *)
let path_text import =
  let s = import.stmt in
  let n = String.length s in
  let body = String.sub s 4 (n - 5) in
  let rec find_as i =
    if i + 4 <= String.length body
       && String.sub body i 4 = " as "
    then Some i
    else if i < String.length body then find_as (i + 1)
    else None
  in
  match find_as 0 with
  | Some i -> String.sub body 0 i
  | None -> body

let alias import =
  let s = import.stmt in
  let n = String.length s in
  let body = String.sub s 4 (n - 5) in
  let rec find_as i =
    if i + 4 <= String.length body
       && String.sub body i 4 = " as "
    then
      Some
        (String.sub body (i + 4)
           (String.length body - i - 4))
    else if i < String.length body then find_as (i + 1)
    else None
  in
  find_as 0

(* Path segments split on [::]; a raw-identifier segment
   such as [r#gen] is kept verbatim. *)
let segments import =
  String.split_on_char ':' (path_text import)
  |> List.filter (fun seg -> seg <> "")

let root import =
  match segments import with
  | first :: _ -> first
  | [] -> ""

let leaf import =
  match List.rev (segments import) with
  | last :: _ -> last
  | [] -> ""

let is_glob import = leaf import = "*"

let kind import =
  if is_glob import then "glob"
  else if alias import <> None then "alias"
  else "plain"

(* The single name bound in the importing scope: the
   alias when renamed, the leaf otherwise; a glob binds
   the target module's whole public surface and [as _]
   binds nothing, so both are None. *)
let bound_name import =
  match alias import with
  | Some "_" -> None
  | Some name -> Some name
  | None -> if is_glob import then None else Some (leaf import)

(* Where the path resolves from: the importing crate,
   the parent or current module, std, a type path
   (capitalised root, importing variants/associated
   items), or an external crate. *)
let origin import =
  match root import with
  | "crate" -> "crate"
  | "super" -> "super"
  | "self" -> "self"
  | "std" -> "std"
  | r when r <> "" && r.[0] >= 'A' && r.[0] <= 'Z' ->
      "type-path"
  | _ -> "external"

let count_where pred imports =
  List.length (List.filter pred imports)

let count_origin name imports =
  count_where (fun i -> origin i = name) imports

let count_kind name imports =
  count_where (fun i -> kind i = name) imports

let count_root name imports =
  count_where (fun i -> root i = name) imports

let count_bound name imports =
  count_where (fun i -> bound_name i = Some name) imports

let find ~source ~line imports =
  List.find_opt
    (fun i -> i.source = source && i.line = line)
    imports
