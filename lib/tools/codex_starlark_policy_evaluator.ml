(* Starlark evaluator + execpolicy PolicyParser surface.
   See codex_starlark_value.ml for provenance. *)

include Codex_starlark_value
module Parser = Codex_starlark_parser
module Runtime = Codex_starlark_runtime
module Builtins = Codex_starlark_builtins

let loop_depth = ref 0

(* crate call-stack bound: 49 nested user calls *)
let call_depth = ref 0

(* ============================================================ *)
(* Expression / statement evaluation                            *)
(* ============================================================ *)

let rec eval_expr env expr =
  match expr.edesc with
  | E_none -> V_none
  | E_ellipsis -> V_ellipsis
  | E_bool value -> V_bool value
  | E_int value -> V_int value
  | E_float value -> V_float value
  | E_string value -> V_string value
  | E_bytes value -> V_bytes value
  | E_fstring parts ->
      let buf = Buffer.create 32 in
      List.iter
        (function
          | F_lit text -> Buffer.add_string buf text
          | F_expr part -> Buffer.add_string buf (str_value (eval_expr env part)))
        parts;
      V_string (Buffer.contents buf)
  | E_name name -> (
      match Runtime.env_lookup env name with
      | Some cell -> !cell
      | None -> Runtime.variable_not_found env name expr.espan)
  | E_list items ->
      V_list (ref (List.map (eval_expr env) items))
  | E_tuple items -> V_tuple (List.map (eval_expr env) items)
  | E_dict entries ->
      let result = ref [] in
      List.iter
        (fun (key_expr, value_expr) ->
          let key = eval_expr env key_expr in
          ignore (hash_value key_expr.espan key);
          let value = eval_expr env value_expr in
          result := Runtime.dict_set !result key value)
        entries;
      V_dict result
  | E_comprehension comp -> eval_comprehension env expr comp
  | E_unary ("not", operand) ->
      V_bool (not (truthy (eval_expr env operand)))
  | E_unary ("-", operand) -> (
      match eval_expr env operand with
      | V_int i -> V_int (Bigint.neg i)
      | V_float f -> V_float (-.f)
      | other ->
          raise_error
            (Printf.sprintf
               "Operation `-` not supported on type `%s`"
               (type_name other))
            expr.espan)
  | E_unary ("+", operand) -> (
      match eval_expr env operand with
      | (V_int _ | V_float _) as value -> value
      | other ->
          raise_error
            (Printf.sprintf
               "Operation `+` not supported on type `%s`"
               (type_name other))
            expr.espan)
  | E_unary ("~", operand) -> (
      match eval_expr env operand with
      | V_int i -> V_int (Bigint.lognot i)
      | other ->
          raise_error
            (Printf.sprintf
               "Operation `~` not supported on type `%s`"
               (type_name other))
            expr.espan)
  | E_unary (op, _) ->
      raise_error ("unknown unary operator " ^ op) expr.espan
  | E_binary ("and", left, right) ->
      let left_value = eval_expr env left in
      if truthy left_value then eval_expr env right else left_value
  | E_binary ("or", left, right) ->
      let left_value = eval_expr env left in
      if truthy left_value then left_value else eval_expr env right
  | E_binary (op, left, right) ->
      let left_value = eval_expr env left in
      let right_value = eval_expr env right in
      Runtime.apply_binary op left_value right_value expr.espan
  | E_compare (first, comparisons) ->
      let rec go left = function
        | [] -> true
        | (op, right_expr) :: rest ->
            let right = eval_expr env right_expr in
            Runtime.apply_compare op left right expr.espan && go right rest
      in
      V_bool (go (eval_expr env first) comparisons)
  | E_if (cond, then_expr, else_expr) ->
      if truthy (eval_expr env cond) then eval_expr env then_expr
      else eval_expr env else_expr
  | E_index (container, index) ->
      let container_value = eval_expr env container in
      let index_value = eval_expr env index in
      Runtime.apply_index expr.espan container_value index_value
  | E_slice (container, start, stop, step) ->
      let container_value = eval_expr env container in
      let eval_opt = Option.map (eval_expr env) in
      Runtime.apply_slice expr.espan container_value (eval_opt start)
        (eval_opt stop) (eval_opt step)
  | E_attr (receiver, name) ->
      let receiver_value = eval_expr env receiver in
      Builtins.attribute_value expr.espan receiver_value name
  | E_lambda (params, body) ->
      V_function
        {
          fn_name = "lambda";
          fn_qualified = !current_file ^ ".lambda";
          fn_params = params;
          fn_body = [ { sdesc = S_return (Some body);
                        sspan = body.espan } ];
          fn_defaults = eval_defaults env params;
          fn_env = env;
          fn_is_lambda = true;
        }
  | E_call (callee, args) -> eval_call env expr callee args

and eval_defaults env params =
  List.filter_map
    (fun param ->
      match param.param_default with
      | Some default -> Some (param.param_name, eval_expr env default)
      | None -> None)
    params

and eval_comprehension env expr comp =
  let child =
    Runtime.make_env ~parent:env ~func_name:env.func_name ~is_module:false ()
  in
  let results = ref [] in
  let dict_results = ref [] in
  let rec go clauses =
    match clauses with
    | [] -> (
        match comp.comp_kind with
        | `List ->
            results := eval_expr child comp.comp_expr :: !results
        | `Dict key_expr ->
            let key = eval_expr child key_expr in
            ignore (hash_value key_expr.espan key);
            let value = eval_expr child comp.comp_expr in
            dict_results := Runtime.dict_set !dict_results key value)
    | Comp_for (target, iterable) :: rest ->
        let items =
          Runtime.iterable_items iterable.espan (eval_expr child iterable)
        in
        List.iter
          (fun item ->
            assign_target child target item;
            go rest)
          items
    | Comp_if cond :: rest ->
        if truthy (eval_expr child cond) then go rest
  in
  ignore expr;
  go comp.comp_clauses;
  match comp.comp_kind with
  | `List -> V_list (ref (List.rev !results))
  | `Dict _ -> V_dict dict_results

and assign_target env target value =
  match target.edesc with
  | E_name name -> Runtime.env_assign env name value
  | E_tuple targets | E_list targets ->
      let items = Runtime.iterable_items target.espan value in
      if List.length items <> List.length targets then
        raise_error
          (Printf.sprintf "Unpacked %d values but expected %d"
             (List.length items) (List.length targets))
          target.espan;
      List.iter2 (assign_target env) targets items
  | E_index (container, index) ->
      let container_value = eval_expr env container in
      let index_value = eval_expr env index in
      (match container_value with
       | V_list items -> (
           match index_value with
           | V_int i ->
               let position =
                 Runtime.normalize_index target.espan (List.length !items) i
               in
               items :=
                 List.mapi
                   (fun j item -> if j = position then value else item)
                   !items
           | _ ->
               raise_error "list indices must be integers"
                 target.espan)
       | V_dict entries ->
           ignore (hash_value target.espan index_value);
           entries := Runtime.dict_set !entries index_value value
       | V_tuple _ | V_string _ | V_bytes _ ->
           raise_error "Immutable" target.espan
       | other ->
           raise_error
             (Printf.sprintf
                "Operation `[]=` not supported on type `%s`"
                (type_name other))
             target.espan)
  | E_attr (_, name) ->
      raise_error
        (Printf.sprintf "cannot assign to attribute `%s`" name)
        target.espan
  | _ ->
      raise_error "cannot assign to this expression" target.espan

and eval_call env expr callee args =
  (* f-string conversion/spec marker *)
  match callee.edesc with
  | E_name marker
    when String.starts_with ~prefix:"\000fstring:" marker ->
      let rest =
        String.sub marker 9 (String.length marker - 9)
      in
      let conversion, spec =
        match String.split_on_char ':' rest with
        | [ conversion; spec ] -> (conversion, spec)
        | _ -> ("", "")
      in
      let value =
        match args with
        | [ Arg_pos arg ] -> eval_expr env arg
        | _ -> V_none
      in
      let rendered =
        if conversion = "r" then repr_value value
        else Builtins.apply_format_spec expr.espan value spec
      in
      V_string rendered
  | _ ->
      let callee_value =
        try eval_expr env callee
        with Star_error error ->
          (* only the attribute producer's error widens to
             the call span; receiver errors (variable not
             found, index, division) keep the inner span *)
          if error.widen_span_to_call then
            raise
              (Star_error
                 {
                   error with
                   error_span = expr.espan;
                   widen_span_to_call = false;
                 })
          else raise (Star_error error)
      in
      let positional = ref [] in
      let kwargs = ref [] in
      List.iter
        (function
          | Arg_pos arg ->
              positional := eval_expr env arg :: !positional
          | Arg_kw (name, arg) ->
              kwargs := (name, eval_expr env arg) :: !kwargs
          | Arg_star arg ->
              let items =
                Runtime.iterable_items arg.espan (eval_expr env arg)
              in
              positional := List.rev_append items !positional
          | Arg_starstar arg -> (
              match eval_expr env arg with
              | V_dict entries ->
                  List.iter
                    (fun (key, value) ->
                      match key with
                      | V_string name ->
                          kwargs := (name, value) :: !kwargs
                      | other ->
                          raise_error
                            (Printf.sprintf
                               "keywords must be strings, not %s"
                               (type_name other))
                            arg.espan)
                    !entries
              | other ->
                  raise_error
                    (Printf.sprintf
                       "argument of type `%s` is not a mapping"
                       (type_name other))
                    arg.espan))
        args;
      call_value expr.espan env callee_value
        (List.rev !positional) (List.rev !kwargs)

and call_value span env callee positional kwargs =
  let frame = frame_of_span span env.func_name in
  match callee with
  | V_builtin (_, fn) -> fn span frame positional kwargs
  | V_function fn ->
      if !call_depth >= 49 then
        raise_error "Starlark call stack overflow" span;
      let call_env =
        Runtime.make_env ~parent:fn.fn_env ~func_name:fn.fn_name
          ~is_module:false ()
      in
      bind_user_params span frame fn call_env positional kwargs;
      let saved_loop_depth = !loop_depth in
      loop_depth := 0;
      incr call_depth;
      (try
         exec_statements call_env fn.fn_body;
         decr call_depth;
         loop_depth := saved_loop_depth;
         V_none
       with
       | Return_value value ->
           decr call_depth;
           loop_depth := saved_loop_depth;
           value
       | Star_error error ->
           decr call_depth;
           loop_depth := saved_loop_depth;
           raise
             (Star_error
                { error with frames = frame :: error.frames }))
  | other ->
      raise_call_error
        (Printf.sprintf "Operation `call()` not supported on type `%s`"
           (type_name other))
        span frame

and bind_user_params span frame fn call_env positional kwargs =
  let positional_params =
    List.filter
      (fun param -> param.param_kind = `Positional)
      fn.fn_params
  in
  let args_param =
    List.find_opt (fun param -> param.param_kind = `Args) fn.fn_params
  in
  let kwargs_param =
    List.find_opt
      (fun param -> param.param_kind = `Kwargs)
      fn.fn_params
  in
  let bound = ref [] in
  let extra_positional = ref [] in
  List.iteri
    (fun i value ->
      match List.nth_opt positional_params i with
      | Some param -> bound := (param.param_name, value) :: !bound
      | None -> extra_positional := value :: !extra_positional)
    positional;
  if !extra_positional <> [] && args_param = None then
    raise_call_error
      (Printf.sprintf
         "Found %d extra positional argument(s) for call to %s"
         (List.length !extra_positional) fn.fn_qualified)
      span frame;
  let extra_kwargs = ref [] in
  List.iter
    (fun (name, value) ->
      if List.exists (fun param -> param.param_name = name)
           positional_params
      then
        if List.mem_assoc name !bound then
          raise_call_error
            (Printf.sprintf "Argument `%s` occurs more than once"
               name)
            span frame
        else bound := (name, value) :: !bound
      else extra_kwargs := (name, value) :: !extra_kwargs)
    kwargs;
  if !extra_kwargs <> [] && kwargs_param = None then
    raise_call_error
      (Printf.sprintf
         "Found %s extra named parameter(s) for call to %s"
         (String.concat " "
            (List.map
               (fun (name, _) -> "`" ^ name ^ "`")
               (List.rev !extra_kwargs)))
         fn.fn_qualified)
      span frame;
  List.iter
    (fun param ->
      match List.assoc_opt param.param_name !bound with
      | Some value -> Runtime.env_assign call_env param.param_name value
      | None -> (
          match List.assoc_opt param.param_name fn.fn_defaults with
          | Some value -> Runtime.env_assign call_env param.param_name value
          | None ->
              raise_call_error
                (Printf.sprintf
                   "Missing parameter `%s` for call to `%s`"
                   param.param_name fn.fn_qualified)
                span frame))
    positional_params;
  (match args_param with
   | Some param when param.param_name <> "" ->
       Runtime.env_assign call_env param.param_name
         (V_tuple (List.rev !extra_positional))
   | _ -> ());
  match kwargs_param with
  | Some param ->
      Runtime.env_assign call_env param.param_name
        (V_dict
           (ref
              (List.map
                 (fun (name, value) -> (V_string name, value))
                 (List.rev !extra_kwargs))))
  | None -> ()

and exec_statements env stmts =
  List.iter (exec_statement env) stmts

and exec_statement env stmt =
  match stmt.sdesc with
  | S_expr expr -> ignore (eval_expr env expr)
  | S_pass -> ()
  | S_break ->
      if !loop_depth = 0 then
        raise_error
          "`break` cannot be used outside of a `for` loop"
          stmt.sspan
      else raise Break_loop
  | S_continue ->
      if !loop_depth = 0 then
        raise_error
          "`continue` cannot be used outside of a `for` loop"
          stmt.sspan
      else raise Continue_loop
  | S_return value ->
      if env.is_module then
        raise_error
          "`return` cannot be used outside of a `def` function"
          stmt.sspan;
      raise
        (Return_value
           (match value with
            | Some expr -> eval_expr env expr
            | None -> V_none))
  | S_assign (target, value_expr) ->
      let value = eval_expr env value_expr in
      assign_target env target value
  | S_aug_assign (op, target, value_expr) ->
      let current = eval_expr env target in
      let operand = eval_expr env value_expr in
      (* list += extends in place *)
      (match (op, current) with
       | "+", V_list items ->
           items := !items @ Runtime.iterable_items value_expr.espan operand
       | _ ->
           let result =
             Runtime.apply_binary op current operand stmt.sspan
           in
           assign_target env target result)
  | S_if (branches, else_body) ->
      let rec go = function
        | [] -> exec_statements env else_body
        | (cond, body) :: rest ->
            if truthy (eval_expr env cond) then
              exec_statements env body
            else go rest
      in
      go branches
  | S_for (target, iterable, body) ->
      let items =
        Runtime.iterable_items stmt.sspan (eval_expr env iterable)
      in
      let rec loop = function
        | [] -> ()
        | item :: rest ->
            assign_target env target item;
            (try exec_statements env body
             with
             | Break_loop -> raise Break_loop
             | Continue_loop -> ());
            loop rest
      in
      incr loop_depth;
      (try loop items with Break_loop -> ());
      decr loop_depth
  | S_def (name, params, body) ->
      let fn =
        {
          fn_name = name;
          fn_qualified = !current_file ^ "." ^ name;
          fn_params = params;
          fn_body = body;
          fn_defaults = eval_defaults env params;
          fn_env = env;
          fn_is_lambda = false;
        }
      in
      Runtime.env_assign env name (V_function fn)
  | S_load (path, span) ->
      raise_error
        (Printf.sprintf
           "No imports are available, you tried `%s` (no call to \
            `Evaluator.set_loader`)"
           path)
        span

let () = Builtins.call_value_hook := call_value

let collect_scope_names stmts =
  let names = ref [] in
  let rec target_names expr =
    match expr.edesc with
    | E_name name -> names := name :: !names
    | E_tuple items | E_list items -> List.iter target_names items
    | _ -> ()
  in
  let rec walk stmt =
    match stmt.sdesc with
    | S_assign (target, _) | S_aug_assign (_, target, _) ->
        target_names target
    | S_def (name, _, body) ->
        names := name :: !names;
        List.iter walk body
    | S_for (target, _, body) ->
        target_names target;
        List.iter walk body
    | S_if (branches, else_body) ->
        List.iter (fun (_, body) -> List.iter walk body) branches;
        List.iter walk else_body
    | _ -> ()
  in
  List.iter walk stmts;
  !names

(* ============================================================ *)
(* Policy builtins + PolicyParser surface                       *)
(* ============================================================ *)

let rec starlark_value_of = function
  | V_string s -> Policy.Star_string s
  | V_list items ->
      Policy.Star_list (List.map starlark_value_of !items)
  | other -> Policy.Star_other (type_name other)

type parser_state = {
  builder : Policy.policy_builder ref;
  windows : bool;
}

let create_parser ~windows =
  { builder = ref Policy.policy_builder_new; windows }

let policy_builtins state =
  let rule_error span frame error =
    raise_call_error (Policy.rule_error_display error) span frame
  in
  [
    Builtins.global_builtin "prefix_rule" (fun span frame positional kwargs ->
        let bound =
          Builtins.bind_arguments ~name:"prefix_rule" ~span ~frame
            [ Builtins.spec_typed "pattern" "list" Builtins.is_list;
              Builtins.spec_opt_typed "decision" "str" Builtins.is_string;
              Builtins.spec_opt_typed "match" "list" Builtins.is_list;
              Builtins.spec_opt_typed "not_match" "list" Builtins.is_list;
              Builtins.spec_opt_typed "justification" "str" Builtins.is_string;
              Builtins.spec_opt_typed "canonical_matching" "bool" Builtins.is_bool ]
            positional kwargs
        in
        let pattern =
          List.map starlark_value_of
            (Option.value (Builtins.bound_list bound "pattern") ~default:[])
        in
        let matches =
          Option.map
            (List.map starlark_value_of)
            (Builtins.bound_list bound "match")
        in
        let not_matches =
          Option.map
            (List.map starlark_value_of)
            (Builtins.bound_list bound "not_match")
        in
        let canonical_matching =
          match Builtins.bound_get bound "canonical_matching" with
          | Some (V_bool value) -> Some value
          | _ -> None
        in
        (match
           Policy.builtin_prefix_rule !(state.builder) ~pattern
             ~decision:(Builtins.bound_string bound "decision") ~matches
             ~not_matches
             ~justification:(Builtins.bound_string bound "justification")
             ~canonical_matching
             ~location:(Some (error_location_of_span span))
         with
         | Ok builder -> state.builder := builder
         | Error error -> rule_error span frame error);
        V_none);
    Builtins.global_builtin "network_rule" (fun span frame positional kwargs ->
        let bound =
          Builtins.bind_arguments ~name:"network_rule" ~span ~frame
            [ Builtins.spec_typed "host" "str" Builtins.is_string;
              Builtins.spec_typed "protocol" "str" Builtins.is_string;
              Builtins.spec_typed "decision" "str" Builtins.is_string;
              Builtins.spec_opt_typed "justification" "str" Builtins.is_string ]
            positional kwargs
        in
        (match
           Policy.builtin_network_rule !(state.builder)
             ~host:(Option.get (Builtins.bound_string bound "host"))
             ~protocol:(Option.get (Builtins.bound_string bound "protocol"))
             ~decision:(Option.get (Builtins.bound_string bound "decision"))
             ~justification:(Builtins.bound_string bound "justification")
         with
         | Ok builder -> state.builder := builder
         | Error error -> rule_error span frame error);
        V_none);
    Builtins.global_builtin "host_executable"
      (fun span frame positional kwargs ->
        let bound =
          Builtins.bind_arguments ~name:"host_executable" ~span ~frame
            [ Builtins.spec_typed "name" "str" Builtins.is_string;
              Builtins.spec_typed "paths" "list" Builtins.is_list ]
            positional kwargs
        in
        let paths =
          List.map starlark_value_of
            (Option.value (Builtins.bound_list bound "paths") ~default:[])
        in
        (match
           Policy.builtin_host_executable ~windows:state.windows
             !(state.builder)
             ~name:(Option.get (Builtins.bound_string bound "name"))
             ~paths
         with
         | Ok builder -> state.builder := builder
         | Error error -> rule_error span frame error);
        V_none);
  ]

(* PolicyParser::parse: fresh module heap per file,
   standard globals + policy builtins, pending example
   validations from the count at parse start run after
   evaluation (not_match before match, inside the body). *)
let parse_into state ~identifier ~contents =
  let pending_start =
    List.length !(state.builder).Policy.builder_pending
  in
  try
    let stmts = Parser.parse_module ~file:identifier contents in
    Runtime.module_scope_names := collect_scope_names stmts;
    let globals =
      Runtime.make_env ~func_name:"<module>" ~is_module:true ()
    in
    List.iter
      (fun (name, value) -> Runtime.env_assign globals name value)
      (Builtins.standard_globals ());
    List.iter
      (fun (name, value) -> Runtime.env_assign globals name value)
      (policy_builtins state);
    let module_env =
      Runtime.make_env ~parent:globals ~func_name:"<module>"
        ~is_module:true ()
    in
    exec_statements module_env stmts;
    match
      Policy.builder_validate_pending_from ~windows:state.windows
        !(state.builder) pending_start
    with
    | Ok () -> Ok ()
    | Error error -> Error (Policy.Rule_error error)
  with
  | Star_error error ->
      Error
        (Policy.Starlark_error
           (render_error error,
             Some (error_location_of_span error.error_span)))
  | Return_value _ ->
      Error
        (Policy.Starlark_error
           (render_error
              (make_error "return statement outside of a function"
                 (span_of identifier 1 0 1 0) []),
             None))
  | Break_loop ->
      Error
        (Policy.Starlark_error
           (render_error
              (make_error "break statement outside of a loop"
                 (span_of identifier 1 0 1 0) []),
             None))
  | Continue_loop ->
      Error
        (Policy.Starlark_error
           (render_error
              (make_error "continue statement outside of a loop"
                 (span_of identifier 1 0 1 0) []),
             None))

let build_parser state = Policy.builder_build !(state.builder)

let parse_policy ~windows ~identifier ~contents =
  let state = create_parser ~windows in
  match parse_into state ~identifier ~contents with
  | Ok () -> Ok (build_parser state)
  | Error error -> Error error

(* execpolicycheck::load_policies: one parser accumulates
   all files in order; anyhow context wordings. *)
type load_error = {
  load_context : string;
  load_cause : string;
}

let render_load_error error =
  let indented =
    String.split_on_char '\n' error.load_cause
    |> List.map (fun line -> "    " ^ line)
    |> String.concat "\n"
  in
  Printf.sprintf "Error: %s\n\nCaused by:\n%s" error.load_context
    indented

let read_file_error path =
  try
    let channel = open_in_bin path in
    let contents =
      really_input_string channel (in_channel_length channel)
    in
    close_in channel;
    Ok contents
  with Sys_error message ->
    (* OCaml: "path: No such file or directory"; Rust io
       error Display: "No such file or directory (os
       error 2)" *)
    let detail =
      match String.index_opt message ':' with
      | Some i ->
          String.trim
            (String.sub message (i + 1)
               (String.length message - i - 1))
      | None -> message
    in
    let errno =
      match detail with
      | "No such file or directory" -> " (os error 2)"
      | "Permission denied" -> " (os error 13)"
      | "Is a directory" -> " (os error 21)"
      | _ -> ""
    in
    Error (detail ^ errno)

let load_policies ~windows paths =
  let state = create_parser ~windows in
  let rec go = function
    | [] -> Ok (build_parser state)
    | path :: rest -> (
        match read_file_error path with
        | Error cause ->
            Error
              {
                load_context =
                  Printf.sprintf "failed to read policy at %s" path;
                load_cause = cause;
              }
        | Ok contents -> (
            match
              parse_into state ~identifier:path ~contents
            with
            | Ok () -> go rest
            | Error error ->
                Error
                  {
                    load_context =
                      Printf.sprintf "failed to parse policy at %s"
                        path;
                    load_cause =
                      Policy.execpolicy_error_display error;
                  }))
  in
  go paths

(* ExecPolicyCheckCommand::run as a supply for the root
   CLI dispatch: load, match, render JSON. *)
let exec_policy_check_files ~windows
    (command : Policy.exec_policy_check_command) =
  match load_policies ~windows command.Policy.check_rules with
  | Ok policy -> Ok (Policy.exec_policy_check_run ~windows policy command)
  | Error error -> Error (render_load_error error)

(* The cli subcommand driver's evaluate_execpolicy effect
   shape (occx/lib/cli/codex_cli_subcommand_driver.ml):
   the driver reads each --rules file itself and hands
   (path, contents) pairs in argument order; Ok is the
   JSON decision without a trailing newline (the driver
   appends one), Error is the anyhow chain without the
   "Error: " head (anyhow_error adds it), with every
   cause line indented four spaces.  Root signature
   (174): point occx/bin/main.ml evaluate_execpolicy at
   this function and thread the parsed
   --resolve-host-executables flag through the cli
   effect record; the sandbox partition's effect of the
   same name truncates parse diagnostics to the bare
   message and drops host-executable resolution. *)
let evaluate_execpolicy_effect ~windows ~rules ~command ~pretty
    ~resolve_host_executables =
  let state = create_parser ~windows in
  let rec go = function
    | [] -> Ok (build_parser state)
    | (path, contents) :: rest -> (
        match parse_into state ~identifier:path ~contents with
        | Ok () -> go rest
        | Error error ->
            Error
              {
                load_context =
                  Printf.sprintf "failed to parse policy at %s" path;
                load_cause = Policy.execpolicy_error_display error;
              })
  in
  match go rules with
  | Error error ->
      let rendered = render_load_error error in
      let prefix = "Error: " in
      if String.starts_with ~prefix rendered then
        Error
          (String.sub rendered (String.length prefix)
             (String.length rendered - String.length prefix))
      else Error rendered
  | Ok policy ->
      let output =
        Policy.exec_policy_check_run ~windows policy
          {
            Policy.check_rules = List.map fst rules;
            check_pretty = pretty;
            check_resolve_host_executables =
              resolve_host_executables;
            check_command = command;
          }
      in
      (* exec_policy_check_run ends with the println
         newline; the cli driver appends its own *)
      let output =
        if String.ends_with ~suffix:"\n" output then
          String.sub output 0 (String.length output - 1)
        else output
      in
      Ok output

