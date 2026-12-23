(* Clap-behaviour argument parsing engine (OCCX-010).

   Upstream reference: the derive definitions in codex-rs/cli/src/main.rs,
   codex-rs/exec/src/cli.rs, codex-rs/tui/src/cli.rs and
   codex-rs/utils/cli/src/*.rs are all parsed by clap 4 (derive).  This
   module re-implements the slice of clap 4 behaviour those definitions
   exercise: long/short flags, --flag=value, combined shorts, attached
   short values, `--` separator, global args, subcommands (with visible
   aliases), conflicts / requires / overrides_with, value enums,
   comma-delimited multi-values, num_args = 1.., trailing var args,
   did-you-mean suggestions, help rendering and clap's error wording
   with exit code 2.

   Reuse note (ococ): the did-you-mean approach follows the technique in
   ococ lib/cli.ml (candidate suggestion on unknown names); clap itself
   uses Jaro-Winkler (strsim) with a 0.7 confidence threshold, which is
   what is implemented here so suggestions match upstream, not ococ's
   Levenshtein variant.  Help/completion generation follows the static
   generation idea of ococ lib/completions.ml, but content is generated
   from the spec tables in codex_cli_spec.ml.

   Byte-diffed against the upstream binary (codex-cli
   0.164.0-alpha.9, captures in occx/fixtures/golden/oracle/):
   next-line help at indent 10, blank-line separators in long help,
   doc-comment period rules.  Remaining known differences are
   registered in occx/conformance/oracle_known_diffs.txt (mostly
   version skew: the binary predates source baseline 52baeae). *)

type arg_kind =
  | Flag (* bool, ArgAction::SetTrue *)
  | Value (* single value, ArgAction::Set *)
  | Append (* repeatable single value, ArgAction::Append *)
  | Multi (* num_args = 1.., value_delimiter = ',' *)
  | Fixed_values of int
      (* num_args = N (N >= 2), ArgAction::Append over Vec<OsString>:
         exactly N values per occurrence, repeatable.  Upstream use:
         app-server/src/plugin_mcp_launch.rs num_args = 3. *)

(* clap ValueHint (completion generation only).  PathBuf-typed fields
   get Any_path from clap derive; explicit value_hint = DirPath /
   FilePath / Other in upstream is transcribed where it differs. *)
type value_hint =
  | Hint_unknown
  | Hint_any_path
  | Hint_file_path
  | Hint_dir_path
  | Hint_other (* value_hint = ValueHint::Other, e.g. PROMPT *)

type arg = {
  id : string; (* clap arg id (Rust field name) *)
  long : string option;
  short : char option;
  aliases : string list; (* hidden aliases, e.g. --yolo *)
  visible_aliases : string list;
  kind : arg_kind;
  value_name : string option;
  value_names : string list; (* num_args = N value_names, in order *)
  help : string;
  long_help : string option;
  possible_values : string list;
  possible_value_help : (string * string) list; (* ValueEnum variant docs *)
  value_hint : value_hint;
  default_value : string option;
  default_missing_value : string option; (* num_args = 0..=1 *)
  hidden : bool;
  global_ : bool;
  conflicts_with : string list; (* arg ids *)
  requires : string list; (* arg ids *)
  overrides_with : string list; (* arg ids, last occurrence wins *)
  required : bool;
  required_unless : string list; (* required_unless_present *)
  delimiter : bool; (* value_delimiter = ',' *)
}

let arg ?long ?short ?(aliases = []) ?(visible_aliases = []) ?value_name
    ?(value_names = [])
    ?long_help ?(possible_values = []) ?(possible_value_help = [])
    ?(value_hint = Hint_unknown) ?default_value ?default_missing_value
    ?(hidden = false) ?(global_ = false) ?(conflicts_with = [])
    ?(requires = []) ?(overrides_with = []) ?(required = false)
    ?(required_unless = []) ?(delimiter = false) ~id ~kind
    ~help () =
  {
    id;
    long;
    short;
    aliases;
    visible_aliases;
    kind;
    value_name;
    value_names;
    help;
    long_help;
    possible_values;
    possible_value_help;
    value_hint;
    default_value;
    default_missing_value;
    hidden;
    global_;
    conflicts_with;
    requires;
    overrides_with;
    required;
    required_unless;
    delimiter;
  }

let flag ?long ?short ?aliases ?visible_aliases ?long_help ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ~id ~help () =
  arg ?long ?short ?aliases ?visible_aliases ?long_help ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ~id ~kind:Flag ~help ()

let value ?long ?short ?aliases ?visible_aliases ?value_name ?long_help
    ?possible_values ?possible_value_help ?value_hint ?default_value
    ?default_missing_value ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?required ?required_unless ~id
    ~help () =
  arg ?long ?short ?aliases ?visible_aliases ?value_name ?long_help
    ?possible_values ?possible_value_help ?value_hint ?default_value
    ?default_missing_value ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?required ?required_unless ~id
    ~kind:Value ~help
    ()

type positional = {
  pid : string;
  pvalue_name : string;
  phelp : string;
  plong_help : string option;
  prequired : bool;
  ppossible_values : string list;
  pvalue_hint : value_hint;
  pdefault_value : string option;
  ptrailing_var_arg : bool;
  pconflicts_with : string list; (* arg ids, e.g. SessionTuiCli prompt vs last *)
}

let positional ?long_help ?(required = false) ?(possible_values = [])
    ?(value_hint = Hint_unknown) ?default_value
    ?(trailing_var_arg = false) ?(conflicts_with = []) ~id ~value_name ~help
    () =
  {
    pid = id;
    pvalue_name = value_name;
    phelp = help;
    plong_help = long_help;
    prequired = required;
    ppossible_values = possible_values;
    pvalue_hint = value_hint;
    pdefault_value = default_value;
    ptrailing_var_arg = trailing_var_arg;
    pconflicts_with = conflicts_with;
  }

type command = {
  name : string;
  bin_path : string; (* e.g. "codex exec resume" *)
  about : string;
  long_about : string option;
  alias : string option; (* visible alias *)
  hidden : bool;
  version_flag : bool; (* #[command(version)] *)
  override_usage : string option;
  after_help : string option; (* clap after_help, e.g. plugin Examples *)
  args : arg list;
  positionals : positional list;
  subcommands : command list;
  subcommand_required : bool;
  (* Top level / exec: an unrecognised first positional is the PROMPT,
     not an unrecognized-subcommand error (upstream test
     import_remains_an_interactive_prompt, cli/src/main.rs). *)
  positional_fallback : bool;
  (* clap ArgGroup: (name, member arg/positional ids, required, multiple) *)
  arg_groups : (string * string list * bool * bool) list;
}

let command ?long_about ?alias ?(hidden = false) ?(version_flag = false)
    ?override_usage ?after_help ?(args = []) ?(positionals = []) ?(subcommands = [])
    ?(subcommand_required = false) ?(positional_fallback = false)
    ?(arg_groups = []) ~name
    ~bin_path ~about () =
  {
    name;
    bin_path;
    about;
    long_about;
    alias;
    hidden;
    version_flag;
    override_usage;
    after_help;
    args;
    positionals;
    subcommands;
    subcommand_required;
    positional_fallback;
    arg_groups;
  }

(* ---------- parse result ---------- *)

type occurrence = { arg_id : string; values : string list }

type matches = {
  command_path : string list; (* e.g. ["codex"; "exec"; "resume"] *)
  occurrences : occurrence list; (* in argv order, globals merged *)
  positional_values : (string * string list) list;
}

let present m id = List.exists (fun o -> o.arg_id = id) m.occurrences

let get_all m id =
  List.concat_map
    (fun o -> if o.arg_id = id then o.values else [])
    m.occurrences

let get_one m id =
  match List.rev (get_all m id) with v :: _ -> Some v | [] -> None

let get_flag m id = present m id

let get_positional m id =
  match List.assoc_opt id m.positional_values with
  | Some (v :: _) -> Some v
  | _ -> None

let get_positionals m id =
  match List.assoc_opt id m.positional_values with Some vs -> vs | None -> []

type outcome =
  | Parsed of matches
  | Help of string (* rendered help text, exit 0 *)
  | Version (* exit 0; caller supplies the version string *)
  | Error of string (* rendered clap error, exit 2 *)

let exit_code = function Parsed _ | Help _ | Version -> 0 | Error _ -> 2

(* ---------- did-you-mean (clap: Jaro-Winkler > 0.7, strsim) ---------- *)

let jaro s1 s2 =
  let n1 = String.length s1 and n2 = String.length s2 in
  if n1 = 0 && n2 = 0 then 1.0
  else if n1 = 0 || n2 = 0 then 0.0
  else
    let match_dist = max (max n1 n2 / 2 - 1) 0 in
    let m1 = Array.make n1 false and m2 = Array.make n2 false in
    let matches = ref 0 in
    for i = 0 to n1 - 1 do
      let lo = max 0 (i - match_dist) and hi = min (n2 - 1) (i + match_dist) in
      let rec scan j =
        if j <= hi then
          if (not m2.(j)) && s1.[i] = s2.[j] then (
            m1.(i) <- true;
            m2.(j) <- true;
            incr matches)
          else scan (j + 1)
      in
      scan lo
    done;
    if !matches = 0 then 0.0
    else
      let t = ref 0 and k = ref 0 in
      for i = 0 to n1 - 1 do
        if m1.(i) then (
          while not m2.(!k) do
            incr k
          done;
          if s1.[i] <> s2.[!k] then incr t;
          incr k)
      done;
      let m = float_of_int !matches in
      (m /. float_of_int n1
      +. (m /. float_of_int n2)
      +. ((m -. (float_of_int !t /. 2.0)) /. m))
      /. 3.0

let jaro_winkler s1 s2 =
  let j = jaro s1 s2 in
  if j > 0.7 then
    let prefix = ref 0 in
    while
      !prefix < min 4 (min (String.length s1) (String.length s2))
      && s1.[!prefix] = s2.[!prefix]
    do
      incr prefix
    done;
    j +. (float_of_int !prefix *. 0.1 *. (1.0 -. j))
  else j

(* clap suggestions::did_you_mean: candidates with confidence > 0.7,
   sorted by confidence descending. *)
let did_you_mean candidates value =
  candidates
  |> List.map (fun c -> (c, jaro_winkler value c))
  |> List.filter (fun (_, conf) -> conf > 0.7)
  |> List.sort (fun (_, a) (_, b) -> compare b a)
  |> List.map fst

(* ---------- usage / help rendering (OCCX-011) ---------- *)

let usage_line ?(has_options = false) cmd =
  match cmd.override_usage with
  | Some u -> "Usage: " ^ u
  | None ->
      let buf = Buffer.create 64 in
      Buffer.add_string buf "Usage: ";
      Buffer.add_string buf cmd.bin_path;
      if cmd.args <> [] || has_options then
        Buffer.add_string buf " [OPTIONS]";
      List.iter
        (fun p ->
          if p.ptrailing_var_arg then
            Buffer.add_string buf (" [" ^ p.pvalue_name ^ "]...")
          else if p.prequired then
            Buffer.add_string buf (" <" ^ p.pvalue_name ^ ">")
          else Buffer.add_string buf (" [" ^ p.pvalue_name ^ "]"))
        cmd.positionals;
      if cmd.subcommands <> [] then
        if cmd.subcommand_required then
          Buffer.add_string buf " <COMMAND>"
        else Buffer.add_string buf " [COMMAND]";
      Buffer.contents buf

let arg_term a =
  let value_part =
    match a.kind with
    | Flag -> ""
    | Value | Append | Multi | Fixed_values _ ->
        let vn = Option.value a.value_name ~default:"VALUE" in
        if a.default_missing_value <> None then " [<" ^ vn ^ ">]"
        else if a.kind = Multi then " <" ^ vn ^ ">..."
        else if a.value_names <> [] then
          String.concat "" (List.map (fun n -> " <" ^ n ^ ">") a.value_names)
        else " <" ^ vn ^ ">"
  in
  match (a.short, a.long) with
  | Some s, Some l -> Printf.sprintf "-%c, --%s%s" s l value_part
  | Some s, None -> Printf.sprintf "-%c%s" s value_part
  | None, Some l -> Printf.sprintf "--%s%s" l value_part
  | None, None -> a.id

(* How clap names an arg inside error messages: '--model <MODEL>' or
   '--json' or '-c <key=value>'. *)
let arg_display a =
  let value_part =
    match a.kind with
    | Flag -> ""
    | Value | Append | Multi | Fixed_values _ ->
        if a.value_names <> [] then
          String.concat "" (List.map (fun n -> " <" ^ n ^ ">") a.value_names)
        else " <" ^ Option.value a.value_name ~default:"VALUE" ^ ">"
  in
  match a.long with
  | Some l -> "--" ^ l ^ value_part
  | None -> (
      match a.short with
      | Some s -> Printf.sprintf "-%c%s" s value_part
      | None -> a.id)

let wrap_text ~width text =
  (* Greedy word wrap; explicit newlines are preserved as paragraph
     breaks (clap keeps doc-comment paragraphs). *)
  let wrap_para para =
    if para = "" then [ "" ]
    else
      let words = String.split_on_char ' ' para in
      let lines = ref [] and cur = ref "" in
      List.iter
        (fun w ->
          if w = "" then ()
          else if !cur = "" then cur := w
          else if String.length !cur + 1 + String.length w <= width then
            cur := !cur ^ " " ^ w
          else (
            lines := !cur :: !lines;
            cur := w))
        words;
      if !cur <> "" then lines := !cur :: !lines;
      List.rev !lines
  in
  String.split_on_char '\n' text |> List.concat_map wrap_para

(* clap derive strips a single trailing period from doc-comment help
   (verified against cli/src/exec_args_tests.rs help snapshot). *)
let strip_trailing_period s =
  let n = String.length s in
  if n > 1 && s.[n - 1] = '.' && s.[n - 2] <> '.' then String.sub s 0 (n - 1)
  else s

let help_body ~long a =
  (* clap: short help strips the doc-comment trailing period, long
     help keeps the full text verbatim (oracle-verified). *)
  let base =
    match (long, a.long_help) with
    | true, Some lh -> lh
    | _ -> strip_trailing_period a.help
  in
  let extras = ref [] in
  (match a.default_value with
  | Some d -> extras := ("[default: " ^ d ^ "]") :: !extras
  | None -> ());
  (match a.possible_values with
  | [] -> ()
  | vs -> extras := ("[possible values: " ^ String.concat ", " vs ^ "]") :: !extras);
  match List.rev !extras with
  | [] -> base
  | es ->
      if long && base <> "" then base ^ "\n\n" ^ String.concat "\n" es
      else if base = "" then String.concat " " es
      else base ^ " " ^ String.concat " " es

let render_help ?(width = 100) ?(long = false) ?(globals = []) cmd =
  let buf = Buffer.create 2048 in
  let add s = Buffer.add_string buf s in
  let about =
    match (long, cmd.long_about) with
    | true, Some la -> la
    | _ -> strip_trailing_period cmd.about
  in
  if about <> "" then (
    List.iter (fun l -> add l; add "\n") (wrap_text ~width about);
    add "\n");
  add (usage_line ~has_options:(globals <> []) cmd);
  add "\n";
  (* Commands section *)
  let visible_subs = List.filter (fun c -> not c.hidden) cmd.subcommands in
  if visible_subs <> [] then (
    add "\nCommands:\n";
    let entries =
      List.map (fun c -> (c.name, strip_trailing_period c.about, c.alias)) visible_subs
      @ [ ("help", "Print this message or the help of the given subcommand(s)", None) ]
    in
    let longest =
      List.fold_left (fun m (n, _, _) -> max m (String.length n)) 0 entries
    in
    let help_col = 2 + longest + 2 in
    List.iter
      (fun (name, about, alias) ->
        let text =
          match alias with
          | Some a -> about ^ " [aliases: " ^ a ^ "]"
          | None -> about
        in
        let wrapped = wrap_text ~width:(width - help_col) text in
        match wrapped with
        | [] -> add ("  " ^ name ^ "\n")
        | first :: rest ->
            add
              ("  " ^ name
              ^ String.make (help_col - 2 - String.length name) ' '
              ^ first ^ "\n");
            List.iter
              (fun l -> add (String.make help_col ' ' ^ l ^ "\n"))
              rest)
      entries);
  (* Arguments section (positionals) *)
  let visible_args = List.filter (fun (a : arg) -> not a.hidden) cmd.args in
  let help_arg =
    flag ~long:"help" ~short:'h' ~id:"help"
      ~help:(if long then "Print help (see a summary with '-h')" else "Print help (see more with '--help')")
      ()
  in
  let version_arg =
    flag ~long:"version" ~short:'V' ~id:"version" ~help:"Print version" ()
  in
  let inherited =
    List.filter
      (fun (g : arg) ->
        (not g.hidden)
        && not (List.exists (fun (a : arg) -> a.id = g.id) visible_args))
      globals
  in
  let option_args =
    inherited @ visible_args @ [ help_arg ]
    @ if cmd.version_flag then [ version_arg ] else []
  in
  if cmd.positionals <> [] then (
    add "\nArguments:\n";
    let longest =
      List.fold_left
        (fun m p -> max m (String.length p.pvalue_name + 2))
        0 cmd.positionals
    in
    let help_col = if long then 10 else 2 + longest + 2 in
    List.iteri
      (fun i p ->
        if long && i > 0 then add "\n";
        let term =
          if p.ptrailing_var_arg then "[" ^ p.pvalue_name ^ "]..."
          else if p.prequired then "<" ^ p.pvalue_name ^ ">"
          else "[" ^ p.pvalue_name ^ "]"
        in
        let text =
          let base =
            match (long, p.plong_help) with
            | true, Some lh -> lh
            | _ -> strip_trailing_period p.phelp
          in
          let extras =
            (match p.pdefault_value with
            | Some d -> [ "[default: " ^ d ^ "]" ]
            | None -> [])
            @
            match p.ppossible_values with
            | [] -> []
            | vs -> [ "[possible values: " ^ String.concat ", " vs ^ "]" ]
          in
          match extras with
          | [] -> base
          | es ->
              if long && base <> "" then
                base ^ "\n\n" ^ String.concat "\n" es
              else if base = "" then String.concat " " es
              else base ^ " " ^ String.concat " " es
        in
        let wrapped = wrap_text ~width:(width - help_col) text in
        if long then (
          add ("  " ^ term ^ "\n");
          List.iter
            (fun l -> add (String.make help_col ' ' ^ l ^ "\n"))
            wrapped)
        else
          match wrapped with
          | [] -> add ("  " ^ term ^ "\n")
          | first :: rest ->
              add
                ("  " ^ term
                ^ String.make (help_col - 2 - String.length term) ' '
                ^ first ^ "\n");
              List.iter
                (fun l -> add (String.make help_col ' ' ^ l ^ "\n"))
                rest)
      cmd.positionals);
  add "\nOptions:\n";
  let terms = List.map (fun a -> (a, arg_term a)) option_args in
  let help_col = 10 in
  List.iteri
    (fun i (a, term) ->
      if long && i > 0 then add "\n";
      let body = help_body ~long a in
      let wrapped = wrap_text ~width:(width - help_col) body in
      (* clap aligns long-only terms under the long flag column *)
      add ((if a.short = None then "      " else "  ") ^ term ^ "\n");
      List.iter
        (fun l -> add (String.make help_col ' ' ^ l ^ "\n"))
        wrapped)
    terms;
  (match cmd.after_help with
  | Some ah ->
      add "\n";
      List.iter (fun l -> add l; add "\n") (String.split_on_char '\n' ah)
  | None -> ());
  Buffer.contents buf

(* ---------- clap error rendering (exit code 2) ---------- *)

let error_footer cmd =
  "\n\n" ^ usage_line cmd ^ "\n\nFor more information, try '--help'.\n"

let err_unexpected_argument cmd ~arg_str ?tip () =
  let tip_part =
    match tip with Some t -> "\n\n  tip: " ^ t | None -> ""
  in
  Error
    (Printf.sprintf "error: unexpected argument '%s' found%s%s" arg_str
       tip_part (error_footer cmd))

let err_unrecognized_subcommand cmd name =
  let candidates =
    List.concat_map
      (fun c -> c.name :: Option.to_list c.alias)
      cmd.subcommands
  in
  let tip =
    match did_you_mean candidates name with
    | s :: _ ->
        Printf.sprintf "\n\n  tip: a similar subcommand exists: '%s'" s
    | [] -> ""
  in
  Error
    (Printf.sprintf "error: unrecognized subcommand '%s'%s%s" name tip
       (error_footer cmd))

let err_missing_value a =
  let possible =
    match a.possible_values with
    | [] -> ""
    | vs -> "\n  [possible values: " ^ String.concat ", " vs ^ "]"
  in
  Error
    (Printf.sprintf
       "error: a value is required for '%s' but none was supplied%s\n\n\
        For more information, try '--help'.\n"
       (arg_display a) possible)

let err_invalid_value a v =
  let possible =
    match a.possible_values with
    | [] -> ""
    | vs -> "\n  [possible values: " ^ String.concat ", " vs ^ "]"
  in
  Error
    (Printf.sprintf "error: invalid value '%s' for '%s'%s\n\n\
                     For more information, try '--help'.\n"
       v (arg_display a) possible)

let err_conflict cmd a b =
  Error
    (Printf.sprintf "error: the argument '%s' cannot be used with '%s'%s"
       (arg_display a) (arg_display b) (error_footer cmd))

let err_required cmd displays =
  Error
    (Printf.sprintf
       "error: the following required arguments were not provided:\n%s%s"
       (String.concat "\n" (List.map (fun d -> "  " ^ d) displays))
       (error_footer cmd))

let err_multiple cmd a =
  Error
    (Printf.sprintf
       "error: the argument '%s' was provided more than once, but cannot be \
        used multiple times%s"
       (arg_display a) (error_footer cmd))

(* clap num_args = N shortfall: values are consumed greedily, so a
   following flag (or end of argv) leaves the occurrence short. *)
let err_wrong_number_of_values cmd a ~expected ~provided =
  Error
    (Printf.sprintf
       "error: %d values required for '%s' but %d %s provided%s" expected
       (arg_display a) provided
       (if provided = 1 then "was" else "were")
       (error_footer cmd))

(* ---------- parser ---------- *)

exception Clap_error of outcome

let raise_err o = raise (Clap_error o)

let find_long args name =
  List.find_opt
    (fun a ->
      a.long = Some name
      || List.mem name a.aliases
      || List.mem name a.visible_aliases)
    args

let find_short args c = List.find_opt (fun a -> a.short = Some c) args

let split_delimiter v = String.split_on_char ',' v

(* Parse [argv] (without argv[0]) against [root].  [inherited] carries
   global args collected at ancestor levels. *)
let parse root argv =
  let rec parse_cmd cmd inherited_globals inherited_ids path argv =
    let available = cmd.args @ inherited_globals in
    let occurrences = ref [] in
    let positionals = ref [] in
    let seen_positional = ref 0 in
    let sub_result = ref None in
    let record a values =
      (* overrides_with: drop earlier occurrences of overridden ids *)
      if a.overrides_with <> [] then
        occurrences :=
          List.filter
            (fun o -> not (List.mem o.arg_id a.overrides_with))
            !occurrences;
      (match a.kind with
      | Value ->
          if List.exists (fun o -> o.arg_id = a.id) !occurrences then
            raise_err (err_multiple cmd a)
      | Flag | Append | Multi | Fixed_values _ -> ());
      occurrences := !occurrences @ [ { arg_id = a.id; values } ]
    in
    let check_value a v =
      match a.possible_values with
      | [] -> ()
      | vs -> if not (List.mem v vs) then raise_err (err_invalid_value a v)
    in
    let record_values a vs =
      List.iter (check_value a) vs;
      record a vs
    in
    let add_positional v =
      let specs = cmd.positionals in
      let idx = !seen_positional in
      match List.nth_opt specs idx with
      | Some p when not p.ptrailing_var_arg ->
          (match p.ppossible_values with
          | [] -> ()
          | vs ->
              if not (List.mem v vs) then
                raise_err
                  (Error
                     (Printf.sprintf
                        "error: invalid value '%s' for '<%s>'\n  [possible \
                         values: %s]\n\nFor more information, try '--help'.\n"
                        v p.pvalue_name (String.concat ", " vs))));
          positionals := (p.pid, [ v ]) :: !positionals;
          incr seen_positional
      | Some p ->
          (* trailing var arg swallows everything, handled by caller *)
          positionals := (p.pid, [ v ]) :: !positionals
      | None ->
          let tip =
            match did_you_mean
                    (List.map (fun c -> c.name) cmd.subcommands)
                    v
            with
            | s :: _ when cmd.subcommands <> [] ->
                Some (Printf.sprintf "a similar subcommand exists: '%s'" s)
            | _ -> None
          in
          raise_err (err_unexpected_argument cmd ~arg_str:v ?tip ())
    in
    let find_sub name =
      List.find_opt
        (fun c -> c.name = name || c.alias = Some name)
        cmd.subcommands
    in
    let rec loop argv after_dd =
      match argv with
      | [] -> ()
      | tok :: rest ->
          if after_dd then (
            (* everything after -- is positional (or trailing var arg) *)
            (match
               List.find_opt (fun p -> p.ptrailing_var_arg) cmd.positionals
             with
            | Some p ->
                positionals :=
                  (p.pid, tok :: rest) :: !positionals
            | None -> List.iter add_positional (tok :: rest));
            ())
          else if tok = "--" then loop rest true
          else if tok = "-" then (
            add_positional tok;
            loop rest false)
          else if String.length tok > 2 && String.sub tok 0 2 = "--" then
            loop_long tok rest
          else if String.length tok >= 2 && tok.[0] = '-' then
            loop_short tok rest
          else if
            (* clap trailing_var_arg: once the trailing positional starts,
               every remaining token is its value, hyphens included
               (mcp add COMMAND, sandbox COMMAND, execpolicy check). *)
            (match List.nth_opt cmd.positionals !seen_positional with
            | Some p -> p.ptrailing_var_arg
            | None -> false)
            (* a subcommand name still wins at position 0
               (codex sandbox uninstall vs codex sandbox <COMMAND>) *)
            && not (!seen_positional = 0 && find_sub tok <> None)
          then
            let p = List.nth cmd.positionals !seen_positional in
            positionals := (p.pid, tok :: rest) :: !positionals
          else (
            (* bare word: subcommand, help subcommand, or positional *)
            match find_sub tok with
            | Some sub when !seen_positional = 0 ->
                let globals =
                  List.filter (fun a -> a.global_) available
                in
                let sub_matches =
                  parse_cmd sub globals
                    (inherited_ids
                    @ List.map (fun o -> o.arg_id) !occurrences)
                    (path @ [ sub.name ]) rest
                in
                sub_result := Some sub_matches
            | _ ->
                if tok = "help" && cmd.subcommands <> [] && !seen_positional = 0
                then (
                  match rest with
                  | [] ->
                      raise_err
                        (Help
                           (render_help ~long:true
                              ~globals:
                                (List.filter (fun a -> a.global_) available)
                              cmd))
                  | name :: deeper -> (
                      match find_sub name with
                      | Some sub ->
                          let rec descend c = function
                            | [] ->
                                raise_err
                                  (Help
                                     (render_help ~long:true
                                        ~globals:
                                          (List.filter
                                             (fun a -> a.global_)
                                             available)
                                        c))
                            | n :: tl -> (
                                match
                                  List.find_opt
                                    (fun s -> s.name = n || s.alias = Some n)
                                    c.subcommands
                                with
                                | Some s -> descend s tl
                                | None ->
                                    raise_err
                                      (err_unrecognized_subcommand c n))
                          in
                          descend sub deeper
                      | None -> raise_err (err_unrecognized_subcommand cmd name)))
                else if
                  cmd.subcommands <> [] && (not cmd.positional_fallback)
                  && !seen_positional = 0
                  && cmd.positionals = []
                then raise_err (err_unrecognized_subcommand cmd tok)
                else (
                  add_positional tok;
                  loop rest false))
    and loop_long tok rest =
      let body = String.sub tok 2 (String.length tok - 2) in
      let name, inline_val =
        match String.index_opt body '=' with
        | Some i ->
            ( String.sub body 0 i,
              Some (String.sub body (i + 1) (String.length body - i - 1)) )
        | None -> (body, None)
      in
      if name = "help" then
        raise_err
          (Help
             (render_help ~long:true
                ~globals:(List.filter (fun a -> a.global_) available)
                cmd))
      else if name = "version" && cmd.version_flag then raise_err Version
      else
        match find_long available name with
        | None ->
            let candidates =
              List.concat_map
                (fun a ->
                  Option.to_list a.long @ a.aliases @ a.visible_aliases)
                available
              @ [ "help" ]
              @ if cmd.version_flag then [ "version" ] else []
            in
            let tip =
              match did_you_mean candidates name with
              | s :: _ ->
                  Some (Printf.sprintf "a similar argument exists: '--%s'" s)
              | [] ->
                  if cmd.positionals <> [] then
                    Some
                      (Printf.sprintf
                         "to pass '--%s' as a value, use '-- --%s'" name name)
                  else None
            in
            raise_err
              (err_unexpected_argument cmd ~arg_str:("--" ^ name) ?tip ())
        | Some a -> (
            match a.kind with
            | Flag -> (
                match inline_val with
                | Some v ->
                    raise_err
                      (Error
                         (Printf.sprintf
                            "error: unexpected value '%s' for '--%s' found; \
                             no more were expected%s"
                            v name (error_footer cmd)))
                | None ->
                    record a [];
                    loop rest false)
            | Value | Append -> (
                match inline_val with
                | Some v ->
                    record_values a
                      (if a.delimiter then split_delimiter v else [ v ]);
                    loop rest false
                | None -> (
                    match rest with
                    | v :: rest'
                      when v = "-" || v = "" || v.[0] <> '-'
                           || String.length v = 1 ->
                        record_values a
                          (if a.delimiter then split_delimiter v else [ v ]);
                        loop rest' false
                    | _ -> (
                        match a.default_missing_value with
                        | Some d ->
                            record_values a [ d ];
                            loop rest false
                        | None -> raise_err (err_missing_value a))))
            | Fixed_values n -> (
                (* num_args = N: inline =value is the first value, the
                   remaining N-1 come from following non-flag tokens
                   (clap allow_hyphen_values is off upstream). *)
                let first, rest =
                  match inline_val with
                  | Some v -> ([ v ], rest)
                  | None -> ([], rest)
                in
                let rec take acc k = function
                  | v :: tl
                    when k > 0
                         && (v = "-" || v = "" || v.[0] <> '-'
                             || String.length v = 1) ->
                      take (acc @ [ v ]) (k - 1) tl
                  | tl -> (acc, tl)
                in
                let values, rest = take first (n - List.length first) rest in
                if List.length values < n then
                  raise_err
                    (err_wrong_number_of_values cmd a ~expected:n
                       ~provided:(List.length values))
                else (
                  record_values a values;
                  loop rest false))
            | Multi -> (
                (* num_args = 1.. with comma delimiter *)
                let first, rest =
                  match inline_val with
                  | Some v -> (split_delimiter v, rest)
                  | None -> (
                      match rest with
                      | v :: rest' when v <> "" && v.[0] <> '-' ->
                          (split_delimiter v, rest')
                      | _ -> raise_err (err_missing_value a))
                in
                let rec take acc = function
                  | v :: tl when v <> "" && v.[0] <> '-' ->
                      take (acc @ split_delimiter v) tl
                  | tl -> (acc, tl)
                in
                let values, rest = take first rest in
                record_values a values;
                loop rest false))
    and loop_short tok rest =
      let chars = String.sub tok 1 (String.length tok - 1) in
      let rec go i rest =
        if i >= String.length chars then loop rest false
        else
          let c = chars.[i] in
          if c = 'h' && find_short available 'h' = None then
            raise_err
              (Help
                 (render_help
                    ~globals:(List.filter (fun a -> a.global_) available)
                    cmd))
          else if c = 'V' && cmd.version_flag
                  && find_short available 'V' = None
          then raise_err Version
          else
            match find_short available c with
            | None ->
                let tip =
                  if cmd.positionals <> [] then
                    Some
                      (Printf.sprintf "to pass '-%c' as a value, use '-- -%c'"
                         c c)
                  else None
                in
                raise_err
                  (err_unexpected_argument cmd
                     ~arg_str:(Printf.sprintf "-%c" c) ?tip ())
            | Some a -> (
                match a.kind with
                | Flag ->
                    record a [];
                    go (i + 1) rest
                | Value | Append | Multi | Fixed_values _ ->
                    let attached =
                      String.sub chars (i + 1) (String.length chars - i - 1)
                    in
                    let attached =
                      if attached <> "" && attached.[0] = '=' then
                        String.sub attached 1 (String.length attached - 1)
                      else attached
                    in
                    if attached <> "" then (
                      match a.kind with
                      | Fixed_values n ->
                          let rec take acc k = function
                            | v :: tl
                              when k > 0
                                   && (v = "-" || v = "" || v.[0] <> '-'
                                       || String.length v = 1) ->
                                take (acc @ [ v ]) (k - 1) tl
                            | tl -> (acc, tl)
                          in
                          let values, rest' = take [ attached ] (n - 1) rest in
                          if List.length values < n then
                            raise_err
                              (err_wrong_number_of_values cmd a ~expected:n
                                 ~provided:(List.length values))
                          else (
                            record_values a values;
                            loop rest' false)
                      | _ ->
                          let vs =
                            if a.kind = Multi || a.delimiter then
                              split_delimiter attached
                            else [ attached ]
                          in
                          record_values a vs;
                          loop rest false)
                    else
                      match rest with
                      | v :: rest'
                        when v = "-" || v = "" || v.[0] <> '-'
                             || String.length v = 1 ->
                          let first =
                            if a.kind = Multi || a.delimiter then
                              split_delimiter v
                            else [ v ]
                          in
                          if a.kind = Multi then (
                            let rec take acc = function
                              | w :: tl when w <> "" && w.[0] <> '-' ->
                                  take (acc @ split_delimiter w) tl
                              | tl -> (acc, tl)
                            in
                            let values, rest'' = take first rest' in
                            record_values a values;
                            loop rest'' false)
                          else if
                            match a.kind with Fixed_values _ -> true | _ -> false
                          then (
                            let n =
                              match a.kind with
                              | Fixed_values n -> n
                              | _ -> assert false
                            in
                            let rec take acc k = function
                              | w :: tl
                                when k > 0
                                     && (w = "-" || w = "" || w.[0] <> '-'
                                         || String.length w = 1) ->
                                  take (acc @ [ w ]) (k - 1) tl
                              | tl -> (acc, tl)
                            in
                            let values, rest'' = take first (n - 1) rest' in
                            if List.length values < n then
                              raise_err
                                (err_wrong_number_of_values cmd a ~expected:n
                                   ~provided:(List.length values))
                            else (
                              record_values a values;
                              loop rest'' false))
                          else (
                            record_values a first;
                            loop rest' false)
                      | _ -> (
                          match a.default_missing_value with
                          | Some d ->
                              record_values a [ d ];
                              loop rest false
                          | None -> raise_err (err_missing_value a)))
      in
      go 0 rest
    in
    loop argv false;
    (* merge subcommand result *)
    let occurrences, positional_values, final_path =
      match !sub_result with
      | Some sm ->
          ( !occurrences @ sm.occurrences,
            !positionals @ sm.positional_values,
            sm.command_path )
      | None -> (!occurrences, !positionals, path)
    in
    (* validation only at the leaf command that owns the args; ancestor
       levels validate their own occurrences when no subcommand ran.
       When a subcommand ran, clap still validates globals/conflicts of
       the whole tree; approximate by validating at every level against
       the merged occurrence set for args defined at this level. *)
    let present_ids = inherited_ids @ List.map (fun o -> o.arg_id) occurrences in
    let is_present id = List.mem id present_ids in
    List.iter
      (fun a ->
        if is_present a.id then (
          List.iter
            (fun other_id ->
              if is_present other_id then
                match List.find_opt (fun x -> x.id = other_id) available with
                | Some b -> raise_err (err_conflict cmd a b)
                | None -> ())
            a.conflicts_with;
          let requirement_met r =
            is_present r
            ||
            match
              List.find_opt (fun (name, _, _, _) -> name = r) cmd.arg_groups
            with
            | Some (_, members, _, _) -> List.exists is_present members
            | None -> false
          in
          let missing =
            List.filter (fun r -> not (requirement_met r)) a.requires
          in
          if missing <> [] then
            raise_err
              (err_required cmd
                 (List.map
                    (fun r ->
                      match List.find_opt (fun x -> x.id = r) available with
                      | Some b -> arg_display b
                      | None -> r)
                    missing))))
      cmd.args;
    (* positional conflicts (clap mut_arg conflicts_with, e.g. resume/fork
       prompt vs --last): positional display is <VALUE_NAME>. *)
    List.iter
      (fun p ->
        if List.mem_assoc p.pid positional_values then
          List.iter
            (fun other_id ->
              if is_present other_id then
                match List.find_opt (fun x -> x.id = other_id) available with
                | Some b ->
                    raise_err
                      (Error
                         (Printf.sprintf
                            "error: the argument '<%s>' cannot be used with                              '%s'%s"
                            p.pvalue_name (arg_display b) (error_footer cmd)))
                | None -> ())
            p.pconflicts_with)
      cmd.positionals;
    if !sub_result = None then (
      (* required args / positionals / subcommand *)
      let missing_args =
        List.filter (fun a -> a.required && not (is_present a.id)) cmd.args
      in
      let missing_pos =
        List.filter
          (fun p ->
            p.prequired
            && not (List.mem_assoc p.pid positional_values))
          cmd.positionals
      in
      let missing_unless =
        List.filter
          (fun a ->
            a.required_unless <> []
            && (not (is_present a.id))
            && not (List.exists is_present a.required_unless))
          cmd.args
      in
      if missing_args <> [] || missing_pos <> [] || missing_unless <> [] then
        raise_err
          (err_required cmd
             (List.map arg_display (missing_args @ missing_unless)
             @ List.map (fun p -> "<" ^ p.pvalue_name ^ ">") missing_pos));
      (* ArgGroup validation: required groups need a member present;
         non-multiple groups reject two distinct members.  Members may
         be args or positionals (mcp add transport: command | url). *)
      let display_of_id id =
        match List.find_opt (fun a -> a.id = id) available with
        | Some a -> arg_display a
        | None -> (
            match List.find_opt (fun p -> p.pid = id) cmd.positionals with
            | Some p ->
                "<" ^ p.pvalue_name ^ ">"
                ^ if p.ptrailing_var_arg then "..." else ""
            | None -> id)
      in
      let member_present id =
        is_present id || List.mem_assoc id positional_values
      in
      List.iter
        (fun (_name, members, required, multiple) ->
          let present = List.filter member_present members in
          if required && present = [] then
            raise_err
              (err_required cmd
                 [ "<" ^ String.concat "|" (List.map display_of_id members) ^ ">" ]);
          if (not multiple) && List.length present > 1 then
            raise_err
              (Error
                 (Printf.sprintf
                    "error: the argument '%s' cannot be used with '%s'%s"
                    (display_of_id (List.nth present 1))
                    (display_of_id (List.hd present))
                    (error_footer cmd))))
        cmd.arg_groups;
      if cmd.subcommand_required && cmd.subcommands <> [] then
        raise_err
          (Error
             (Printf.sprintf
                "error: '%s' requires a subcommand but one was not provided%s"
                cmd.bin_path (error_footer cmd))));
    {
      command_path = final_path;
      occurrences;
      positional_values;
    }
  in
  try Parsed (parse_cmd root [] [] [ root.name ] argv)
  with Clap_error o -> o
