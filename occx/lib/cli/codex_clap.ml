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

(* clap value_parser / typed FromStr fields (round-5 long tail).
   Each variant names the upstream parser; [validate_value] below
   returns the canonical stored value (clap stores the parsed type:
   resolved absolute paths, normalised session source, canonical
   ignore_case possible value) or the parser's error wording, which
   clap renders as: error: invalid value '<v>' for '<arg>': <reason>
   Reuse note (ococ): ococ lib/cli.ml validates opencode flags with
   ad-hoc checks and has none of these parsers/wordings; fresh
   transcription per lion criterion. *)
type value_parser =
  | Parser_none
  | Non_empty_string (* clap NonEmptyStringValueParser *)
  | Ranged_u64 of int64 * int64 option
      (* clap::value_parser!(u64).range(lo..) / range(lo..=hi) *)
  | Typed_int of { bits : int; signed : bool; nonzero : bool }
      (* derive FromStr for u16/u64/usize/NonZeroU16/NonZeroUsize *)
  | Profile_v2_name (* protocol config_types ProfileV2Name::from_str *)
  | Thread_id_uuid (* protocol ThreadId::from_string (uuid::parse_str) *)
  | Env_pair (* cli mcp_cmd parse_env_pair *)
  | Absolute_path_resolve
      (* cli lib.rs parse_absolute_path: relative_to_current_dir *)
  | Socket_path_resolve (* cli main.rs parse_socket_path *)
  | Startup_path (* utils/cli server_startup startup_path *)
  | Session_source (* protocol SessionSource::from_startup_arg *)
  | App_server_transport (* app-server-transport from_listen_url *)
  | Code_mode_host_url (* app-server code_mode_host parse_host_url *)
  | Url_parse (* url::Url::from_str, e.g. tcp-tunnel proxy_url *)
  | Socket_addr (* std SocketAddr::from_str, tcp-tunnel target *)
  | Tcp_upstream_proxy (* network-proxy TcpUpstreamProxy::from_str *)
  | Request_dispatch_mode (* exec-server RequestDispatchMode::from_str *)
  | Client_info_json (* app-server startup_config serde_json ClientInfo *)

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
  value_parser : value_parser;
  ignore_case : bool; (* clap ignore_case = true on value_enum *)
  requires_if : (string * string) list;
      (* clap requires_if(value, arg_id): conditional requirement *)
  env_var : string option; (* clap env = "VAR" *)
  help_heading : string option;
      (* clap help_heading: custom Options section heading,
         e.g. queue_cmd.rs configure_help puts --cd under
         "Local server options (without --remote)" *)
}

let arg ?long ?short ?(aliases = []) ?(visible_aliases = []) ?value_name
    ?(value_names = [])
    ?long_help ?(possible_values = []) ?(possible_value_help = [])
    ?(value_hint = Hint_unknown) ?default_value ?default_missing_value
    ?(hidden = false) ?(global_ = false) ?(conflicts_with = [])
    ?(requires = []) ?(overrides_with = []) ?(required = false)
    ?(required_unless = []) ?(delimiter = false)
    ?(value_parser = Parser_none) ?(ignore_case = false)
    ?(requires_if = []) ?env_var ?help_heading ~id ~kind ~help () =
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
    value_parser;
    ignore_case;
    requires_if;
    env_var;
    help_heading;
  }

let flag ?long ?short ?aliases ?visible_aliases ?long_help ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?requires_if ?env_var
    ?help_heading ~id ~help () =
  arg ?long ?short ?aliases ?visible_aliases ?long_help ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?requires_if ?env_var
    ?help_heading ~id ~kind:Flag ~help ()

let value ?long ?short ?aliases ?visible_aliases ?value_name ?long_help
    ?possible_values ?possible_value_help ?value_hint ?default_value
    ?default_missing_value ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?required ?required_unless
    ?value_parser ?ignore_case ?requires_if ?env_var ?help_heading ~id ~help
    () =
  arg ?long ?short ?aliases ?visible_aliases ?value_name ?long_help
    ?possible_values ?possible_value_help ?value_hint ?default_value
    ?default_missing_value ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?required ?required_unless
    ?value_parser ?ignore_case ?requires_if ?env_var ?help_heading ~id
    ~kind:Value ~help ()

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
  pvalue_parser : value_parser;
  pallow_hyphen_values : bool; (* clap allow_hyphen_values = true *)
  pignore_case : bool;
}

let positional ?long_help ?(required = false) ?(possible_values = [])
    ?(value_hint = Hint_unknown) ?default_value
    ?(trailing_var_arg = false) ?(conflicts_with = [])
    ?(value_parser = Parser_none) ?(allow_hyphen_values = false)
    ?(ignore_case = false) ~id ~value_name ~help () =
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
    pvalue_parser = value_parser;
    pallow_hyphen_values = allow_hyphen_values;
    pignore_case = ignore_case;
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
  (match a.env_var with
  | Some var -> extras := ("[env: " ^ var ^ "=]") :: !extras
  | None -> ());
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

(* ---------- value_parser validation (clap ValueValidation) ---------- *)

let err_invalid_value_reason a v reason =
  Error
    (Printf.sprintf
       "error: invalid value '%s' for '%s': %s\n\n\
        For more information, try '--help'.\n"
       v (arg_display a) reason)

let is_digit c = c >= '0' && c <= '9'
let is_hex c = is_digit c || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')

(* Rust str::parse::<int> error wording (ParseIntError Display). *)
let parse_rust_int ~bits ~signed ~nonzero v : (string, string) result =
  if v = "" then Error "cannot parse integer from empty string"
  else
    let neg, digits =
      if v.[0] = '-' then (true, String.sub v 1 (String.length v - 1))
      else if v.[0] = '+' then (false, String.sub v 1 (String.length v - 1))
      else (false, v)
    in
    if digits = "" || not (String.for_all is_digit digits) then
      Error "invalid digit found in string"
    else if neg && not signed then Error "invalid digit found in string"
    else
      (* magnitude bound check on the digit string (no overflow) *)
      let strip s =
        let i = ref 0 in
        while !i < String.length s - 1 && s.[!i] = '0' do
          incr i
        done;
        String.sub s !i (String.length s - !i)
      in
      let mag = strip digits in
      let limit =
        match (bits, signed, neg) with
        | 16, false, _ -> "65535"
        | 16, true, true -> "32768"
        | 16, true, false -> "32767"
        | 32, false, _ -> "4294967295"
        | 32, true, true -> "2147483648"
        | 32, true, false -> "2147483647"
        | _, false, _ -> "18446744073709551615" (* u64 / usize on x64 *)
        | _, true, true -> "9223372036854775808"
        | _, true, false -> "9223372036854775807"
      in
      let too_big =
        String.length mag > String.length limit
        || (String.length mag = String.length limit && mag > limit)
      in
      if too_big then
        Error
          (if neg then "number too small to fit in target type"
           else "number too large to fit in target type")
      else if nonzero && mag = "0" then
        Error "number would be zero for non-zero type"
      else Stdlib.Ok v

(* uuid::parse_str (ThreadId::from_string): hyphenated, simple, braced
   and urn:uuid: forms; uuid crate error wording. *)
let validate_uuid v : (string, string) result =
  let lower = String.lowercase_ascii v in
  let body, braced =
    if
      String.length lower >= 9 && String.sub lower 0 9 = "urn:uuid:"
    then (String.sub v 9 (String.length v - 9), false)
    else if
      String.length v >= 2 && v.[0] = '{' && v.[String.length v - 1] = '}'
    then (String.sub v 1 (String.length v - 2), true)
    else (v, false)
  in
  let n = String.length body in
  let hex_at i = i < n && is_hex body.[i] in
  if n = 36 || braced then
    if n <> 36 then
      Error
        (Printf.sprintf
           "invalid length: expected length 36 for hyphenated format, found \
            %d"
           n)
    else
      let rec go i =
        if i = n then Stdlib.Ok v
        else if List.mem i [ 8; 13; 18; 23 ] then
          if body.[i] = '-' then go (i + 1)
          else
            Error
              (Printf.sprintf
                 "invalid character: expected an optional prefix of \
                  `urn:uuid:` followed by [0-9a-fA-F-], found `%c` at %d"
                 body.[i] (i + 1))
        else if hex_at i then go (i + 1)
        else
          Error
            (Printf.sprintf
               "invalid character: expected an optional prefix of \
                `urn:uuid:` followed by [0-9a-fA-F-], found `%c` at %d"
               body.[i] (i + 1))
      in
      go 0
  else if n = 32 then
    let rec go i =
      if i = n then Stdlib.Ok v
      else if hex_at i then go (i + 1)
      else
        Error
          (Printf.sprintf
             "invalid character: expected an optional prefix of `urn:uuid:` \
              followed by [0-9a-fA-F-], found `%c` at %d"
             body.[i] (i + 1))
    in
    go 0
  else if String.contains body '-' then
    Error
      (Printf.sprintf
         "invalid length: expected length 36 for hyphenated format, found %d"
         n)
  else
    Error
      (Printf.sprintf
         "invalid length: expected length 32 for simple format, found %d" n)

(* Lexical absolutize (absolutize crate / std::path::absolute):
   join cwd when relative, fold "." and ".." without touching disk. *)
let absolutize_lexical v =
  let joined =
    if v <> "" && v.[0] = '/' then v
    else
      let cwd = try Sys.getcwd () with _ -> "/" in
      if v = "" then cwd else cwd ^ "/" ^ v
  in
  let parts = String.split_on_char '/' joined in
  let rec fold acc = function
    | [] -> List.rev acc
    | ("" | ".") :: tl -> fold acc tl
    | ".." :: tl -> fold (match acc with _ :: r -> r | [] -> []) tl
    | p :: tl -> fold (p :: acc) tl
  in
  "/" ^ String.concat "/" (fold [] parts)

let validate_socket_addr v : (string, string) result =
  (* std SocketAddr::from_str: IPv4:port or [IPv6]:port; the std
     error Display is uniformly "invalid socket address syntax". *)
  let err : (string, string) result =
    Error "invalid socket address syntax"
  in
  let port_ok p =
    p <> "" && String.for_all is_digit p
    &&
    match int_of_string_opt p with Some n -> n <= 65535 | None -> false
  in
  if v <> "" && v.[0] = '[' then
    match String.index_opt v ']' with
    | Some i
      when i + 1 < String.length v && v.[i + 1] = ':'
           && port_ok (String.sub v (i + 2) (String.length v - i - 2)) ->
        let inside = String.sub v 1 (i - 1) in
        if
          inside <> ""
          && String.for_all
               (fun c -> is_hex c || c = ':' || c = '.' || c = '%')
               inside
          && String.contains inside ':'
        then Stdlib.Ok v
        else err
    | _ -> err
  else
    match String.rindex_opt v ':' with
    | None -> err
    | Some i ->
        let host = String.sub v 0 i in
        let port = String.sub v (i + 1) (String.length v - i - 1) in
        let octets = String.split_on_char '.' host in
        if
          port_ok port && List.length octets = 4
          && List.for_all
               (fun o ->
                 o <> "" && String.for_all is_digit o
                 &&
                 match int_of_string_opt o with
                 | Some n -> n <= 255
                 | None -> false)
               octets
        then Stdlib.Ok v
        else err

(* url::Url::parse, reduced to the failure classes these flags can
   hit; wording is url crate ParseError Display. *)
let validate_url v : (string, string) result =
  let scheme_end =
    let rec go i =
      if i >= String.length v then None
      else
        let c = v.[i] in
        if c = ':' then Some i
        else if
          (c >= 'a' && c <= 'z')
          || (c >= 'A' && c <= 'Z')
          || (i > 0 && (is_digit c || c = '+' || c = '-' || c = '.'))
        then go (i + 1)
        else None
    in
    go 0
  in
  match scheme_end with
  | None | Some 0 -> Error "relative URL without a base"
  | Some i ->
      let scheme = String.lowercase_ascii (String.sub v 0 i) in
      let rest = String.sub v (i + 1) (String.length v - i - 1) in
      if List.mem scheme [ "http"; "https"; "ws"; "wss"; "ftp"; "file" ] then
        if String.length rest < 2 || String.sub rest 0 2 <> "//" then
          Error "relative URL without a base"
        else
          let authority =
            let r = String.sub rest 2 (String.length rest - 2) in
            let cut =
              List.fold_left
                (fun acc c ->
                  match String.index_opt r c with
                  | Some j -> min acc j
                  | None -> acc)
                (String.length r) [ '/'; '?'; '#' ]
            in
            String.sub r 0 cut
          in
          let hostport =
            match String.rindex_opt authority '@' with
            | Some j ->
                String.sub authority (j + 1) (String.length authority - j - 1)
            | None -> authority
          in
          if hostport = "" && scheme <> "file" then Error "empty host"
          else
            let port_part =
              if hostport <> "" && hostport.[0] = '[' then
                match String.index_opt hostport ']' with
                | Some j
                  when j + 1 < String.length hostport
                       && hostport.[j + 1] = ':' ->
                    Some
                      (String.sub hostport (j + 2)
                         (String.length hostport - j - 2))
                | _ -> None
              else
                match String.rindex_opt hostport ':' with
                | Some j ->
                    Some
                      (String.sub hostport (j + 1)
                         (String.length hostport - j - 1))
                | None -> None
            in
            (match port_part with
            | Some p
              when not
                     (p <> "" && String.for_all is_digit p
                     &&
                     match int_of_string_opt p with
                     | Some n -> n <= 65535
                     | None -> false) ->
                Error "invalid port number"
            | _ -> Stdlib.Ok v)
      else Stdlib.Ok v

(* serde_json::from_str::<ClientInfo>: {name: String, title?:
   Option<String>, version: String}, camelCase, unknown fields
   ignored.  Error wording follows serde_json for the common
   shapes; full JSON grammar errors keep serde_json's phrasing
   classes (expected value / key must be a string / trailing
   characters) with line/column of the failure point. *)
let validate_client_info_json v : (string, string) result =
  let n = String.length v in
  let pos = ref 0 in
  let line_col i =
    let line = ref 1 and col = ref 1 in
    for k = 0 to min i (n - 1) do
      if v.[k] = '\n' then (
        incr line;
        col := 1)
      else incr col
    done;
    (!line, !col)
  in
  let fail : type a. string -> (a, string) result =
   fun msg ->
    let line, col = line_col !pos in
    Stdlib.Error (Printf.sprintf "%s at line %d column %d" msg line col)
  in
  let skip_ws () =
    while
      !pos < n
      && (v.[!pos] = ' ' || v.[!pos] = '\t' || v.[!pos] = '\n'
         || v.[!pos] = '\r')
    do
      incr pos
    done
  in
  let parse_string () : (string, string) result =
    (* assumes v.[!pos] = '"' *)
    incr pos;
    let buf = Buffer.create 16 in
    let rec go () =
      if !pos >= n then fail "EOF while parsing a string"
      else
        match v.[!pos] with
        | '"' ->
            incr pos;
            Stdlib.Ok (Buffer.contents buf)
        | '\\' ->
            if !pos + 1 >= n then fail "EOF while parsing a string"
            else (
              (match v.[!pos + 1] with
              | 'n' -> Buffer.add_char buf '\n'
              | 't' -> Buffer.add_char buf '\t'
              | 'r' -> Buffer.add_char buf '\r'
              | c -> Buffer.add_char buf c);
              pos := !pos + 2;
              go ())
        | c ->
            Buffer.add_char buf c;
            incr pos;
            go ()
    in
    go ()
  in
  let rec skip_value () : (unit, string) result =
    skip_ws ();
    if !pos >= n then fail "EOF while parsing a value"
    else
      match v.[!pos] with
      | '"' -> (
          match parse_string () with Stdlib.Ok _ -> Stdlib.Ok () | Stdlib.Error e -> Stdlib.Error e)
      | '{' | '[' ->
          let open_c = v.[!pos] in
          let close_c = if open_c = '{' then '}' else ']' in
          incr pos;
          skip_ws ();
          if !pos < n && v.[!pos] = close_c then (
            incr pos;
            Stdlib.Ok ())
          else
            let rec items () : (unit, string) result =
              (if open_c = '{' then (
                 skip_ws ();
                 if !pos >= n || v.[!pos] <> '"' then
                   fail "key must be a string"
                 else
                   match parse_string () with
                   | Stdlib.Error e -> Stdlib.Error e
                   | Stdlib.Ok _ ->
                       skip_ws ();
                       if !pos >= n || v.[!pos] <> ':' then
                         fail "expected `:`"
                       else (
                         incr pos;
                         skip_value ()))
               else skip_value ())
              |> function
              | Stdlib.Error e -> Stdlib.Error e
              | Stdlib.Ok () ->
                  skip_ws ();
                  if !pos < n && v.[!pos] = ',' then (
                    incr pos;
                    items ())
                  else if !pos < n && v.[!pos] = close_c then (
                    incr pos;
                    Stdlib.Ok ())
                  else
                    fail
                      (if open_c = '{' then "expected `,` or `}`"
                       else "expected `,` or `]`")
            in
            items ()
      | _ ->
          let start = !pos in
          while
            !pos < n
            && (match v.[!pos] with
               | ',' | '}' | ']' | ' ' | '\t' | '\n' | '\r' -> false
               | _ -> true)
          do
            incr pos
          done;
          let tok = String.sub v start (!pos - start) in
          if
            tok = "true" || tok = "false" || tok = "null"
            || (tok <> ""
               && (is_digit tok.[0] || tok.[0] = '-')
               && String.for_all
                    (fun c ->
                      is_digit c || c = '.' || c = 'e' || c = 'E' || c = '+'
                      || c = '-')
                    tok)
          then Stdlib.Ok ()
          else fail "expected value"
  in
  skip_ws ();
  if !pos >= n then fail "EOF while parsing a value"
  else if v.[!pos] <> '{' then
    (* serde: invalid type for struct ClientInfo *)
    let kind =
      match v.[!pos] with
      | '"' -> "string"
      | '[' -> "sequence"
      | 't' | 'f' -> "boolean"
      | 'n' -> "null"
      | _ -> "number"
    in
    fail
      (Printf.sprintf "invalid type: %s, expected struct ClientInfo" kind)
  else (
    incr pos;
    let seen = ref [] in
    let rec fields () : (unit, string) result =
      skip_ws ();
      if !pos < n && v.[!pos] = '}' then (
        incr pos;
        Stdlib.Ok ())
      else if !pos >= n || v.[!pos] <> '"' then fail "key must be a string"
      else
        match parse_string () with
        | Stdlib.Error e -> Stdlib.Error e
        | Stdlib.Ok key ->
            skip_ws ();
            if !pos >= n || v.[!pos] <> ':' then fail "expected `:`"
            else (
              incr pos;
              skip_ws ();
              let check_string_field () : (unit, string) result =
                if !pos < n && v.[!pos] = '"' then
                  match parse_string () with
                  | Stdlib.Ok _ -> Stdlib.Ok ()
                  | Stdlib.Error e -> Stdlib.Error e
                else if
                  key = "title" && !pos + 4 <= n
                  && String.sub v !pos 4 = "null"
                then (
                  pos := !pos + 4;
                  Stdlib.Ok ())
                else
                  fail
                    (Printf.sprintf
                       "invalid type: %s, expected a string"
                       (if !pos < n && is_digit v.[!pos] then "integer"
                        else if !pos < n && v.[!pos] = '[' then "sequence"
                        else if !pos < n && v.[!pos] = '{' then "map"
                        else "boolean"))
              in
              let r =
                if List.mem key [ "name"; "title"; "version" ] then (
                  seen := key :: !seen;
                  check_string_field ())
                else skip_value ()
              in
              match r with
              | Stdlib.Error e -> Stdlib.Error e
              | Stdlib.Ok () ->
                  skip_ws ();
                  if !pos < n && v.[!pos] = ',' then (
                    incr pos;
                    fields ())
                  else if !pos < n && v.[!pos] = '}' then (
                    incr pos;
                    Stdlib.Ok ())
                  else fail "expected `,` or `}`")
    in
    match fields () with
    | Stdlib.Error e -> Stdlib.Error e
    | Stdlib.Ok () -> (
        skip_ws ();
        if !pos < n then fail "trailing characters"
        else
          match
            List.find_opt
              (fun req -> not (List.mem req !seen))
              [ "name"; "version" ]
          with
          | Some req -> fail (Printf.sprintf "missing field `%s`" req)
          | None -> Stdlib.Ok v))

(* Returns canonical stored value or parser error wording. *)
let validate_value parser v : (string, string) result =
  match parser with
  | Parser_none -> Stdlib.Ok v
  | Non_empty_string ->
      if v = "" then Error "value cannot be empty" else Stdlib.Ok v
  | Ranged_u64 (lo, hi) -> (
      (* clap RangedU64ValueParser parses i64, then range-checks *)
      match parse_rust_int ~bits:64 ~signed:true ~nonzero:false v with
      | Stdlib.Error e -> Stdlib.Error e
      | Stdlib.Ok _ ->
          let n = Int64.of_string v in
          if n < lo || (match hi with Some h -> n > h | None -> false) then
            Error
              (Printf.sprintf "%s is not in %Ld..%s" v lo
                 (match hi with
                 | Some h -> Printf.sprintf "=%Ld" h
                 | None -> ""))
          else Stdlib.Ok v)
  | Typed_int { bits; signed; nonzero } ->
      parse_rust_int ~bits ~signed ~nonzero v
  | Profile_v2_name ->
      if
        v = ""
        || not
             (String.for_all
                (fun c ->
                  (c >= 'a' && c <= 'z')
                  || (c >= 'A' && c <= 'Z')
                  || is_digit c || c = '_' || c = '-')
                v)
      then
        Error
          (Printf.sprintf
             "invalid --profile value `%s`; pass a plain name such as `work`"
             v)
      else Stdlib.Ok v
  | Thread_id_uuid -> validate_uuid v
  | Env_pair -> (
      match String.index_opt v '=' with
      | Some i when String.trim (String.sub v 0 i) <> "" -> Stdlib.Ok v
      | _ -> Error "environment entries must be in KEY=VALUE form")
  | Absolute_path_resolve ->
      (* relative_to_current_dir only fails when cwd is unreadable *)
      Stdlib.Ok (absolutize_lexical v)
  | Socket_path_resolve -> Stdlib.Ok (absolutize_lexical v)
  | Startup_path ->
      (* server_startup startup_path: "~..." passes through for the
         config loader; everything else absolutized at parse time *)
      if String.length v >= 1 && v.[0] = '~' then Stdlib.Ok v
      else Stdlib.Ok (absolutize_lexical v)
  | Session_source ->
      let trimmed = String.trim v in
      if trimmed = "" then Error "session source must not be empty"
      else Stdlib.Ok (String.lowercase_ascii trimmed)
  | App_server_transport ->
      if v = "stdio://" || v = "off" then Stdlib.Ok v
      else if String.length v >= 7 && String.sub v 0 7 = "unix://" then
        Stdlib.Ok v (* empty path resolves via CODEX_HOME at run time *)
      else if String.length v >= 5 && String.sub v 0 5 = "ws://" then
        let addr = String.sub v 5 (String.length v - 5) in
        (match validate_socket_addr addr with
        | Stdlib.Ok _ -> Stdlib.Ok v
        | Stdlib.Error _ ->
            Error
              (Printf.sprintf
                 "invalid websocket --listen URL `%s`; expected \
                  `ws://IP:PORT`"
                 v))
      else
        Error
          (Printf.sprintf
             "unsupported --listen URL `%s`; expected `stdio://`, `unix://`, \
              `unix://PATH`, `ws://IP:PORT`, or `off`"
             v)
  | Code_mode_host_url -> (
      match validate_url v with
      | Stdlib.Error e -> Stdlib.Error ("invalid code-mode host URL: " ^ e)
      | Stdlib.Ok _ ->
          let scheme =
            match String.index_opt v ':' with
            | Some i -> String.lowercase_ascii (String.sub v 0 i)
            | None -> ""
          in
          let after_scheme =
            match String.index_opt v ':' with
            | Some i -> String.sub v (i + 1) (String.length v - i - 1)
            | None -> v
          in
          let authority, path_query =
            if
              String.length after_scheme >= 2
              && String.sub after_scheme 0 2 = "//"
            then
              let r =
                String.sub after_scheme 2 (String.length after_scheme - 2)
              in
              let cut =
                List.fold_left
                  (fun acc c ->
                    match String.index_opt r c with
                    | Some j -> min acc j
                    | None -> acc)
                  (String.length r) [ '/'; '?'; '#' ]
              in
              ( String.sub r 0 cut,
                String.sub r cut (String.length r - cut) )
            else ("", after_scheme)
          in
          let has_fragment = String.contains v '#' in
          let has_credentials =
            match String.rindex_opt authority '@' with
            | Some j -> j > 0 || String.contains authority ':'
            | None -> false
          in
          let host =
            match String.rindex_opt authority '@' with
            | Some j ->
                String.sub authority (j + 1) (String.length authority - j - 1)
            | None -> authority
          in
          if (scheme <> "http" && scheme <> "https") || host = "" then
            Error "code-mode host URL must use http:// or https:// with a host"
          else if has_fragment then
            Error "code-mode host URL must not contain a fragment"
          else if has_credentials then
            Error "gRPC code-mode host URL must not contain credentials"
          else if path_query <> "" && path_query <> "/" then
            Error "gRPC code-mode host URL must not contain a path or query"
          else Stdlib.Ok v)
  | Url_parse -> validate_url v
  | Socket_addr -> validate_socket_addr v
  | Tcp_upstream_proxy ->
      (* rama HostWithPort: host:port or [ipv6]:port, port nonzero *)
      let hostport =
        if v <> "" && v.[0] = '[' then
          match String.index_opt v ']' with
          | Some i when i + 1 < String.length v && v.[i + 1] = ':' ->
              Some
                ( String.sub v 1 (i - 1),
                  String.sub v (i + 2) (String.length v - i - 2) )
          | _ -> None
        else
          match String.rindex_opt v ':' with
          | Some i ->
              Some
                ( String.sub v 0 i,
                  String.sub v (i + 1) (String.length v - i - 1) )
          | None -> None
      in
      (match hostport with
      | Some (host, port)
        when host <> "" && port <> "" && String.for_all is_digit port -> (
          match int_of_string_opt port with
          | Some 0 -> Error "TCP upstream proxy port must be nonzero"
          | Some n when n <= 65535 -> Stdlib.Ok v
          | _ -> Error "invalid port number")
      | _ -> Error "invalid host:port")
  | Request_dispatch_mode ->
      (* NonZeroUsize; 1 = Inline, else Concurrent capped at
         Semaphore::MAX_PERMITS (cap applied by integrator) *)
      parse_rust_int ~bits:64 ~signed:false ~nonzero:true v
  | Client_info_json -> validate_client_info_json v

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
      let v =
        match a.possible_values with
        | [] -> v
        | vs ->
            if List.mem v vs then v
            else if a.ignore_case then
              match
                List.find_opt
                  (fun cand ->
                    String.lowercase_ascii cand = String.lowercase_ascii v)
                  vs
              with
              | Some canonical -> canonical
              | None -> raise_err (err_invalid_value a v)
            else raise_err (err_invalid_value a v)
      in
      match validate_value a.value_parser v with
      | Stdlib.Ok canonical -> canonical
      | Stdlib.Error reason -> raise_err (err_invalid_value_reason a v reason)
    in
    let record_values a vs = record a (List.map (check_value a) vs) in
    let add_positional v =
      let specs = cmd.positionals in
      let idx = !seen_positional in
      match List.nth_opt specs idx with
      | Some p when not p.ptrailing_var_arg ->
          let v =
            match p.ppossible_values with
            | [] -> v
            | vs ->
                if List.mem v vs then v
                else if p.pignore_case then
                  match
                    List.find_opt
                      (fun cand ->
                        String.lowercase_ascii cand
                        = String.lowercase_ascii v)
                      vs
                  with
                  | Some canonical -> canonical
                  | None ->
                      raise_err
                        (Error
                           (Printf.sprintf
                              "error: invalid value '%s' for '<%s>'\n  \
                               [possible values: %s]\n\nFor more \
                               information, try '--help'.\n"
                              v p.pvalue_name (String.concat ", " vs)))
                else
                  raise_err
                    (Error
                       (Printf.sprintf
                          "error: invalid value '%s' for '<%s>'\n  [possible \
                           values: %s]\n\nFor more information, try \
                           '--help'.\n"
                          v p.pvalue_name (String.concat ", " vs)))
          in
          let v =
            match validate_value p.pvalue_parser v with
            | Stdlib.Ok canonical -> canonical
            | Stdlib.Error reason ->
                raise_err
                  (Error
                     (Printf.sprintf
                        "error: invalid value '%s' for '<%s>': %s\n\nFor \
                         more information, try '--help'.\n"
                        v p.pvalue_name reason))
          in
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
          else if
            (* clap allow_hyphen_values on the trailing positional
               (execpolicy check COMMAND): a hyphen token that is not
               a defined flag starts the positional; defined flags
               before it still parse as flags. *)
            String.length tok >= 2 && tok.[0] = '-'
            &&
            (match List.nth_opt cmd.positionals !seen_positional with
             | Some p -> p.ptrailing_var_arg && p.pallow_hyphen_values
             | None -> false)
            &&
            (if String.length tok > 2 && String.sub tok 0 2 = "--" then
               let body = String.sub tok 2 (String.length tok - 2) in
               let name =
                 match String.index_opt body '=' with
                 | Some i -> String.sub body 0 i
                 | None -> body
               in
               name <> "help"
               && not (name = "version" && cmd.version_flag)
               && find_long available name = None
             else find_short available tok.[1] = None && tok.[1] <> 'h')
          then
            let p = List.nth cmd.positionals !seen_positional in
            positionals := (p.pid, tok :: rest) :: !positionals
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
      if name = "help" then (
        match inline_val with
        | Some v ->
            raise_err
              (Error
                 (Printf.sprintf
                    "error: unexpected value '%s' for '--help' found; no \
                     more were expected%s"
                    v (error_footer cmd)))
        | None ->
            raise_err
              (Help
                 (render_help ~long:true
                    ~globals:(List.filter (fun a -> a.global_) available)
                    cmd)))
      else if name = "version" && cmd.version_flag then (
        match inline_val with
        | Some v ->
            raise_err
              (Error
                 (Printf.sprintf
                    "error: unexpected value '%s' for '--version' found; \
                     no more were expected%s"
                    v (error_footer cmd)))
        | None -> raise_err Version)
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
                      | v :: rest'
                        when v = "-" || v = "" || v.[0] <> '-' ->
                          (split_delimiter v, rest')
                      | _ -> raise_err (err_missing_value a))
                in
                let rec take acc = function
                  | v :: tl when v = "-" || v = "" || v.[0] <> '-' ->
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
                              | w :: tl
                                when w = "-" || w = "" || w.[0] <> '-' ->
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
    (* clap env = "VAR": an unset-on-argv arg takes its value from
       the environment (bool flags parse true/false; an invalid env
       value is the same invalid-value error, exit 2).  Only the
       leaf command's own args are considered here; ancestors merge
       through occurrences. *)
    let occurrences =
      if !sub_result <> None then occurrences
      else
        List.fold_left
          (fun occ a ->
            match a.env_var with
            | None -> occ
            | Some var ->
                if List.exists (fun o -> o.arg_id = a.id) occ then occ
                else
                  match Sys.getenv_opt var with
                  | None -> occ
                  | Some raw -> (
                      match a.kind with
                      | Flag -> (
                          match String.lowercase_ascii raw with
                          | "true" -> occ @ [ { arg_id = a.id; values = [] } ]
                          | "false" -> occ
                          | _ ->
                              raise_err
                                (err_invalid_value_reason a raw
                                   "provided string was not `true` or                                     `false`"))
                      | _ ->
                          let vs =
                            if a.delimiter then split_delimiter raw
                            else [ raw ]
                          in
                          let vs =
                            List.map
                              (fun v ->
                                match validate_value a.value_parser v with
                                | Stdlib.Ok canonical -> canonical
                                | Stdlib.Error reason ->
                                    raise_err
                                      (err_invalid_value_reason a v reason))
                              vs
                          in
                          occ @ [ { arg_id = a.id; values = vs } ]))
          occurrences cmd.args
    in
    let present_ids = inherited_ids @ List.map (fun o -> o.arg_id) occurrences in
    let is_present id = List.mem id present_ids in
    List.iter
      (fun a ->
        if is_present a.id || a.requires_if <> [] then (
          if is_present a.id then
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
          let effective_values =
            let vs =
              List.concat_map
                (fun o -> if o.arg_id = a.id then o.values else [])
                occurrences
            in
            match (vs, a.kind, a.default_value) with
            | [], Flag, _ -> [ if is_present a.id then "true" else "false" ]
            | [], _, Some d -> [ d ]
            | vs, _, _ -> vs
          in
          let conditional_missing =
            List.filter_map
              (fun (trigger, r) ->
                if List.mem trigger effective_values && not (requirement_met r)
                then Some r
                else None)
              a.requires_if
          in
          let missing =
            (if is_present a.id then
               List.filter (fun r -> not (requirement_met r)) a.requires
             else [])
            @ conditional_missing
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
