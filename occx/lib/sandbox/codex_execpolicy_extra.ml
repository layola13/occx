(* Execpolicy check command + sandbox migration.

   Upstream: codex-rs/execpolicy/src/{execpolicycheck,
   sandbox_migration,main,lib}.rs. Baseline: openai/codex 52baeae.
   ococ reuse: none -- no execpolicy surface in ococ; JSON string
   escaping is local (protocol line owns the JSON codec). *)

open Codex_execpolicy

(* ---- execpolicycheck.rs ---- *)

type exec_policy_check_command = {
  rules : string list;
  pretty : bool;
  resolve_host_executables : bool;
  command : string list;
}

let json_escape s =
  let buf = Buffer.create (String.length s + 2) in
  String.iter
    (fun c ->
      match c with
      | '"' -> Buffer.add_string buf "\\\""
      | '\\' -> Buffer.add_string buf "\\\\"
      | '\n' -> Buffer.add_string buf "\\n"
      | '\r' -> Buffer.add_string buf "\\r"
      | '\t' -> Buffer.add_string buf "\\t"
      | c when Char.code c < 0x20 ->
          Buffer.add_string buf (Printf.sprintf "\\u%04x" (Char.code c))
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let json_string s = "\"" ^ json_escape s ^ "\""

let json_string_list xs =
  "[" ^ String.concat "," (List.map json_string xs) ^ "]"

(* RuleMatch serde shape (execpolicy-rules/src/rule.rs):
   prefix match carries matchedPrefix/decision and optional
   resolvedProgram/justification; heuristics match is tagged. *)
let rule_match_to_json = function
  | Prefix_rule_match { matched_prefix; decision; resolved_program;
                        justification } ->
      let fields =
        [ "\"matchedPrefix\":" ^ json_string_list matched_prefix;
          "\"decision\":" ^ json_string (decision_to_string decision) ]
        @ (match resolved_program with
           | Some p -> [ "\"resolvedProgram\":" ^ json_string p ]
           | None -> [])
        @ (match justification with
           | Some j -> [ "\"justification\":" ^ json_string j ]
           | None -> [])
      in
      "{" ^ String.concat "," fields ^ "}"
  | Heuristics_rule_match { command; decision } ->
      Printf.sprintf "{\"heuristics\":{\"command\":%s,\"decision\":%s}}"
        (json_string_list command)
        (json_string (decision_to_string decision))

(* format_matches_json: {"matchedRules":[...],"decision":...}
   with decision omitted when nothing matched. Pretty printing is
   a 2-space indent of the top-level object (serde_json shape for
   this fixed structure). *)
let format_matches_json matched_rules ~pretty =
  let decision =
    List.fold_left
      (fun acc m ->
        let d = rule_match_decision m in
        match acc with
        | None -> Some d
        | Some cur -> if decision_rank d > decision_rank cur then Some d else acc)
      None matched_rules
  in
  let rules_json =
    "[" ^ String.concat "," (List.map rule_match_to_json matched_rules) ^ "]"
  in
  if not pretty then
    "{\"matchedRules\":" ^ rules_json
    ^ (match decision with
       | Some d -> ",\"decision\":" ^ json_string (decision_to_string d)
       | None -> "")
    ^ "}"
  else
    "{\n  \"matchedRules\": " ^ rules_json
    ^ (match decision with
       | Some d ->
           ",\n  \"decision\": " ^ json_string (decision_to_string d)
       | None -> "")
    ^ "\n}"

let read_file path =
  let ic = open_in_bin path in
  let content = really_input_string ic (in_channel_length ic) in
  close_in ic;
  content

(* load_policies: parse each file in order, merging overlays;
   error wording from anyhow contexts, verbatim. *)
let load_policies policy_paths =
  let rec go acc = function
    | [] -> Ok acc
    | path :: rest -> (
        let contents =
          try Ok (read_file path)
          with Sys_error e ->
            Error (Printf.sprintf "failed to read policy at %s: %s" path e)
        in
        match contents with
        | Error e -> Error e
        | Ok contents -> (
            match parse_policy ~policy_identifier:path contents with
            | Ok policy -> go (merge_overlay acc policy) rest
            | Error e ->
                Error
                  (Printf.sprintf "failed to parse policy at %s: %s" path
                     (error_to_string e))))
  in
  go empty_policy policy_paths

let run_check cmd =
  match load_policies cmd.rules with
  | Error e -> Error e
  | Ok policy ->
      let matched =
        matches_for_command_with_options policy cmd.command
          ~heuristics_fallback:None
          { resolve_host_executables = cmd.resolve_host_executables }
      in
      Ok (format_matches_json matched ~pretty:cmd.pretty)

(* ---- sandbox_migration.rs ---- *)

let migration_marker_filename = ".sandbox_migration"

(* should_remove_rule: exact banned allow rule line. *)
let should_remove_rule line banned =
  let strip_suffix suffix s =
    let ls = String.length s and lf = String.length suffix in
    if ls >= lf && String.sub s (ls - lf) lf = suffix then
      Some (String.sub s 0 (ls - lf))
    else None
  in
  let line =
    match strip_suffix "\n" line with Some s -> s | None -> line
  in
  let line =
    match strip_suffix "\r" line with Some s -> s | None -> line
  in
  let prefix = "prefix_rule(pattern=" in
  let lp = String.length prefix in
  if String.length line <= lp || String.sub line 0 lp <> prefix then false
  else
    match
      strip_suffix ", decision=\"allow\")"
        (String.sub line lp (String.length line - lp))
    with
    | None -> false
    | Some pattern_json ->
        (* pattern is a JSON string array; reuse the .rules lexer
           value parser through parse_policy on a synthetic rule is
           overkill -- scan quoted strings directly. *)
        let tokens = ref [] in
        let n = String.length pattern_json in
        let i = ref 0 in
        let ok = ref true in
        while !i < n && !ok do
          match pattern_json.[!i] with
          | '"' ->
              let buf = Buffer.create 16 in
              incr i;
              let closed = ref false in
              while !i < n && not !closed do
                match pattern_json.[!i] with
                | '\\' when !i + 1 < n ->
                    Buffer.add_char buf pattern_json.[!i + 1];
                    i := !i + 2
                | '"' ->
                    closed := true;
                    incr i
                | c ->
                    Buffer.add_char buf c;
                    incr i
              done;
              if not !closed then ok := false
              else tokens := Buffer.contents buf :: !tokens
          | '[' | ']' | ',' | ' ' -> incr i
          | _ -> ok := false
        done;
        if not !ok then false
        else
          let lowered =
            List.map String.lowercase_ascii (List.rev !tokens)
          in
          List.exists
            (fun banned_prefix ->
              List.map String.lowercase_ascii banned_prefix = lowered)
            banned

let strip_banned_allow_rules contents banned =
  (* split_inclusive '\n' *)
  let lines = ref [] in
  let start = ref 0 in
  for i = 0 to String.length contents - 1 do
    if contents.[i] = '\n' then begin
      lines := String.sub contents !start (i - !start + 1) :: !lines;
      start := i + 1
    end
  done;
  if !start < String.length contents then
    lines :=
      String.sub contents !start (String.length contents - !start)
      :: !lines;
  List.rev !lines
  |> List.filter (fun line -> not (should_remove_rule line banned))
  |> String.concat ""

(* prefix_rule_migration: one-shot, marker in codex_home. *)
let prefix_rule_migration ~codex_home ~policy_path ~banned_prefixes =
  let marker = Filename.concat codex_home migration_marker_filename in
  if Sys.file_exists marker then Ok ()
  else
    try
      (match (try Some (read_file policy_path) with _ -> None) with
       | None -> ()
       | Some contents ->
           let retained = strip_banned_allow_rules contents banned_prefixes in
           if retained <> contents then begin
             let oc = open_out_bin policy_path in
             output_string oc retained;
             close_out oc
           end);
      (try Unix.mkdir codex_home 0o755 with _ -> ());
      if not (Sys.file_exists marker) then begin
        let oc = open_out_bin marker in
        output_string oc "v1\n";
        close_out oc
      end;
      Ok ()
    with Sys_error e -> Error e
