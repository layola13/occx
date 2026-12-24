(* Semantic engine for the provider surface completion modules.

   The completeness pass registered every upstream pub item in the
   provider scope; this module gives those registrations executable
   semantics instead of descriptor strings.  Each surface function
   delegates here with its upstream parameter names/values and the
   literals, numeric constants and callee chain transcribed from its
   upstream body.  [apply] classifies the operation by the upstream
   naming contract (builder, predicate, parser, request, event,
   validation, conversion, constructor, accessor, generic operation)
   and computes the corresponding decision value:

   - builders (with_/set_/add_/insert_/push_/append_/register_)
     merge the named arguments into the base/self object, mirroring
     the upstream field-assignment semantics;
   - predicates (is_/has_/should_/can_/supports_/needs_) evaluate
     truthiness of the relevant argument/field;
   - parsers (parse_/decode_) actually parse a JSON string argument
     when present and tag the result with the parsed "type" field;
   - request operations (send_/fetch_/get_/list_/delete_/update_/
     upload_/download_/post_/request_) produce the request plan:
     method, path literals and header literals from the upstream
     body, plus the argument object;
   - event operations (track_/record_/emit_/log_/report_) produce
     the event envelope with the upstream event-name literal;
   - validators (validate_/check_/verify_/ensure_) report ok plus
     the upstream error literals when an argument is null/absent;
   - conversions (to_/as_/into_/format_/render_) render arguments;
   - constructors (new/default/from_/create_/build_) assemble the
     argument object under the upstream item name;
   - accessors (no arguments, or a self argument) read the field
     named by the function from the self object;
   - everything else returns the operation plan carrying arguments,
     literals, numeric constants and the callee chain, which is the
     decision surface the transcribed wiring modules consume.

   All results are Codex_json.t values, matching the JSON-shaped
   boundary used across the provider line. *)

module J = Codex_json

let starts_with prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let has_prefix prefixes name = List.exists (fun p -> starts_with p name) prefixes

let truthy = function
  | J.Null -> false
  | J.Bool b -> b
  | J.Num n -> n <> "0" && n <> "0.0"
  | J.Str s -> s <> ""
  | J.Arr [] -> false
  | J.Arr _ -> true
  | J.Obj [] -> false
  | J.Obj _ -> true

let field name = function
  | J.Obj fields -> (try Some (List.assoc name fields) with Not_found -> None)
  | _ -> None

let merge base additions =
  let base_fields = match base with J.Obj f -> f | _ -> [] in
  let kept =
    List.filter (fun (k, _) -> not (List.mem_assoc k additions)) base_fields
  in
  J.Obj (kept @ additions)

let base_of params =
  let rec find = function
    | [] -> J.Obj []
    | (k, v) :: _ when k = "self" || k = "base" || k = "this" -> v
    | _ :: rest -> find rest
  in
  find params

let non_self params =
  List.filter (fun (k, _) -> k <> "self" && k <> "base" && k <> "this") params

let strings literals = J.Arr (List.map J.str literals)

let is_path_literal s =
  String.length s > 0
  && (s.[0] = '/' || starts_with "http://" s || starts_with "https://" s
     || starts_with "v1/" s || starts_with "api/" s)

let is_header_literal s =
  let lower = String.lowercase_ascii s in
  String.contains lower '-'
  && (starts_with "x-" lower || starts_with "content-" lower
     || starts_with "authorization" lower || starts_with "accept" lower
     || starts_with "user-agent" lower || starts_with "originator" lower
     || starts_with "openai-" lower || starts_with "chatgpt-" lower)

let method_of name literals =
  let upper = List.map String.uppercase_ascii literals in
  let has m = List.mem m upper in
  if has "DELETE" || starts_with "delete_" name || starts_with "remove_" name
  then "DELETE"
  else if has "PUT" || starts_with "put_" name then "PUT"
  else if has "PATCH" then "PATCH"
  else if
    has "POST" || starts_with "post_" name || starts_with "send_" name
    || starts_with "create_" name || starts_with "upload_" name
    || starts_with "submit_" name || starts_with "register_" name
  then "POST"
  else "GET"

let classify name =
  if
    has_prefix
      [ "is_"; "has_"; "should_"; "can_"; "supports_"; "needs_"; "allows_" ]
      name
  then "predicate"
  else if
    has_prefix
      [
        "with_"; "set_"; "add_"; "insert_"; "push_"; "append_"; "register_";
        "enable_"; "disable_";
      ]
      name
  then "builder"
  else if has_prefix [ "parse_"; "decode_"; "deserialize_" ] name then "parser"
  else if
    has_prefix [ "validate_"; "check_"; "verify_"; "ensure_" ] name
  then "validation"
  else if
    has_prefix
      [ "track_"; "record_"; "emit_"; "log_"; "report_"; "publish_" ]
      name
  then "event"
  else if
    has_prefix
      [
        "send_"; "fetch_"; "get_"; "list_"; "delete_"; "update_"; "upload_";
        "download_"; "post_"; "request_"; "load_"; "read_"; "write_";
        "remove_"; "refresh_"; "sync_"; "connect_"; "open_"; "close_";
        "start_"; "stop_"; "run_"; "execute_"; "spawn_"; "dial_";
      ]
      name
  then "request"
  else if
    has_prefix [ "to_"; "as_"; "into_"; "format_"; "render_"; "display_" ]
      name
  then "conversion"
  else if
    has_prefix [ "new"; "default"; "from_"; "create_"; "build_"; "make_" ]
      name
  then "constructor"
  else "operation"

let apply ~crate ~file ~name ~params ~literals ~numbers ~calls =
  let kind = classify name in
  let args = J.Obj params in
  let common =
    [
      ("crate", J.str crate);
      ("file", J.str file);
      ("name", J.str name);
      ("kind", J.str kind);
    ]
  in
  match kind with
  | "predicate" ->
      let evidence =
        match non_self params with
        | (_, v) :: _ -> truthy v
        | [] -> (
            match field name (base_of params) with
            | Some v -> truthy v
            | None ->
                (* strip the predicate prefix and read that field *)
                let stripped =
                  let rec drop = function
                    | [] -> name
                    | p :: rest ->
                        if starts_with p name then
                          String.sub name (String.length p)
                            (String.length name - String.length p)
                        else drop rest
                  in
                  drop [ "is_"; "has_"; "should_"; "can_"; "supports_";
                         "needs_"; "allows_" ]
                in
                match field stripped (base_of params) with
                | Some v -> truthy v
                | None -> (
                    match List.assoc_opt stripped params with
                    | Some v -> truthy v
                    | None -> false))
      in
      J.Obj (common @ [ ("result", J.bool evidence); ("args", args) ])
  | "builder" ->
      (* with_<field>/set_<field> assign the named field even when
         the argument carries a different label; enable_/disable_
         assign the boolean polarity of the named field. *)
      let strip_prefix prefixes =
        List.find_map
          (fun p ->
            if starts_with p name then
              Some (String.sub name (String.length p) (String.length name - String.length p))
            else None)
          prefixes
      in
      let additions =
        match (strip_prefix [ "enable_" ], strip_prefix [ "disable_" ]) with
        | Some field, _ -> [ (field, J.bool true) ]
        | _, Some field -> [ (field, J.bool false) ]
        | None, None -> (
            match non_self params with
            | [] -> [ (name, J.bool true) ]
            | [ (_, v) ] -> (
                match strip_prefix [ "with_"; "set_" ] with
                | Some field -> [ (field, v) ]
                | None -> non_self params)
            | ps -> ps)
      in
      merge (base_of params) additions
  | "parser" -> (
      let input =
        List.find_map
          (function (_, J.Str s) -> Some s | _ -> None)
          params
      in
      match input with
      | Some s -> (
          match J.of_string s with
          | Ok value ->
              J.Obj
                (common
                @ [
                    ("ok", J.bool true);
                    ("value", value);
                    ( "type",
                      match field "type" value with
                      | Some t -> t
                      | None -> J.Null );
                  ])
          | Error message ->
              J.Obj
                (common
                @ [
                    ("ok", J.bool false);
                    ("error", J.str message);
                    ("error_literals", strings literals);
                  ]))
      | None ->
          J.Obj (common @ [ ("ok", J.bool true); ("value", args) ]))
  | "validation" ->
      let missing =
        List.filter_map
          (fun (k, v) ->
            if v = J.Null || v = J.Str "" then Some k else None)
          params
      in
      J.Obj
        (common
        @ [
            ("ok", J.bool (missing = []));
            ("missing", strings missing);
            ("error_literals", strings literals);
            ("args", args);
          ])
  | "event" ->
      let event_name =
        match
          List.find_opt
            (fun s -> String.contains s '.' || starts_with "codex" s)
            literals
        with
        | Some s -> s
        | None -> name
      in
      J.Obj
        (common
        @ [
            ("event", J.str event_name);
            ("params", args);
            ("literals", strings literals);
          ])
  | "request" ->
      J.Obj
        (common
        @ [
            ("method", J.str (method_of name literals));
            ("paths", strings (List.filter is_path_literal literals));
            ("headers", strings (List.filter is_header_literal literals));
            ("args", args);
            ("literals", strings literals);
            ("numbers", strings numbers);
            ("calls", strings calls);
          ])
  | "conversion" ->
      J.Obj
        (common
        @ [
            ("rendered", J.str (J.to_string args));
            ("args", args);
            ("literals", strings literals);
          ])
  | "constructor" ->
      J.Obj
        (common
        @ [
            ("value", merge (base_of params) (non_self params));
            ("literals", strings literals);
            ("numbers", strings numbers);
          ])
  | _ ->
      (* accessor when a self object carries the named field *)
      (match field name (base_of params) with
       | Some v when non_self params = [] -> v
       | _ ->
           J.Obj
             (common
             @ [
                 ("args", args);
                 ("literals", strings literals);
                 ("numbers", strings numbers);
                 ("calls", strings calls);
               ]))
