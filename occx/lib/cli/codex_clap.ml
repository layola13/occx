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
  | Path_buf
      (* clap PathBuf/OsString parser: an empty value is
         reported as no value supplied (oracle --cd= /
         --add-dir= / --image= / -o= / --output-schema=) *)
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
  | Linux_pid_namespace
      (* sandboxing LinuxSandboxPidNamespace::from_str: a FromStr
         parser, not a ValueEnum, so help/completion carry no
         possible values and the error is the FromStr wording *)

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
  display_order : int option;
      (* clap Arg::display_order (derive: field index in the
         defining struct, scaled x10 in the spec tables so
         flatten groups can interleave).  None = position in the
         owning command's arg list, also scaled x10.  Help
         rendering sorts by this; propagated globals carry the
         order of their root flatten slot (-c 0, --enable 10,
         --disable 20), which is what interleaves them with a
         subcommand's own args in upstream help. *)
}

let arg ?long ?short ?(aliases = []) ?(visible_aliases = []) ?value_name
    ?(value_names = [])
    ?long_help ?(possible_values = []) ?(possible_value_help = [])
    ?(value_hint = Hint_unknown) ?default_value ?default_missing_value
    ?(hidden = false) ?(global_ = false) ?(conflicts_with = [])
    ?(requires = []) ?(overrides_with = []) ?(required = false)
    ?(required_unless = []) ?(delimiter = false)
    ?(value_parser = Parser_none) ?(ignore_case = false)
    ?(requires_if = []) ?env_var ?help_heading ?display_order ~id ~kind ~help () =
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
    display_order;
  }

let flag ?long ?short ?aliases ?visible_aliases ?long_help ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?requires_if ?env_var
    ?help_heading ?display_order ~id ~help () =
  arg ?long ?short ?aliases ?visible_aliases ?long_help ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?requires_if ?env_var
    ?help_heading ?display_order ~id ~kind:Flag ~help ()

let value ?long ?short ?aliases ?visible_aliases ?value_name ?long_help
    ?possible_values ?possible_value_help ?value_hint ?default_value
    ?default_missing_value ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?required ?required_unless
    ?value_parser ?ignore_case ?requires_if ?env_var ?help_heading
    ?display_order ~id ~help () =
  arg ?long ?short ?aliases ?visible_aliases ?value_name ?long_help
    ?possible_values ?possible_value_help ?value_hint ?default_value
    ?default_missing_value ?hidden ?global_
    ?conflicts_with ?requires ?overrides_with ?required ?required_unless
    ?value_parser ?ignore_case ?requires_if ?env_var ?help_heading
    ?display_order ~id ~kind:Value ~help ()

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
  (* Implicit derive struct group whose members clap renders as an
     alternation in unexpected-value smart usage when a prior flag
     member was used (doctor/login/plugin list/...); empty when the
     command's struct does not produce that rendering. *)
  usage_group : string list;
}

let command ?long_about ?alias ?(hidden = false) ?(version_flag = false)
    ?override_usage ?after_help ?(args = []) ?(positionals = []) ?(subcommands = [])
    ?(subcommand_required = false) ?(positional_fallback = false)
    ?(arg_groups = []) ?(usage_group = []) ~name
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
    usage_group;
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

(* clap version display name for the command whose --version
   fired: root bin name is codex-cli, subcommands append
   -<name> (codex-cli-exec, codex-cli-resume); the standalone
   app-server binary keeps its own name.  Recorded here
   because [Version] carries no payload (bin API). *)
let last_version_name = ref "codex-cli"

let version_name_of_bin_path bin_path =
  if bin_path = "codex" then "codex-cli"
  else if
    String.length bin_path > 6 && String.sub bin_path 0 6 = "codex "
  then
    "codex-cli-"
    ^ String.map
        (fun c -> if c = ' ' then '-' else c)
        (String.sub bin_path 6 (String.length bin_path - 6))
  else bin_path

let note_version cmd =
  last_version_name := version_name_of_bin_path cmd.bin_path;
  Version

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

(* How clap names an arg inside error messages: '--model <MODEL>' or
   '--json' or '-c <key=value>'.  Defined before usage rendering
   because required args appear in the usage line. *)
let arg_display a =
  let value_part =
    match a.kind with
    | Flag -> ""
    | Value | Append | Fixed_values _ ->
        if a.value_names <> [] then
          String.concat "" (List.map (fun n -> " <" ^ n ^ ">") a.value_names)
        else " <" ^ Option.value a.value_name ~default:"VALUE" ^ ">"
    | Multi ->
        " <" ^ Option.value a.value_name ~default:"VALUE" ^ ">..."
  in
  match a.long with
  | Some l -> "--" ^ l ^ value_part
  | None -> (
      match a.short with
      | Some s -> Printf.sprintf "-%c%s" s value_part
      | None -> a.id)

let positional_usage p =
  let base =
    if p.prequired then "<" ^ p.pvalue_name ^ ">"
    else "[" ^ p.pvalue_name ^ "]"
  in
  if p.ptrailing_var_arg then
    if p.prequired then "<" ^ p.pvalue_name ^ ">..."
    else base ^ "..."
  else base

(* Arg ids reachable from [seeds] through [requires] (seeds
   included), resolving against [available].  Clap treats the
   requires of a required (or present) arg as required too,
   transitively: exec-server forward's --connect requires
   --remote, which requires --environment-id, and usage /
   missing-required name all three.  A requirement naming an
   ArgGroup is satisfied by any member and displays as the
   group; it does not expand to the members here. *)
let requires_closure_ids ~available cmd seeds =
  let rec go seen = function
    | [] -> seen
    | id :: rest ->
        if List.mem id seen then go seen rest
        else
          let next =
            match List.find_opt (fun a -> a.id = id) available with
            | Some a -> a.requires
            | None -> []
          in
          go (seen @ [ id ]) (rest @ next)
  in
  ignore cmd;
  go [] seeds

(* Declaration-order key for usage displays: inherited globals
   in propagation order, then own args, then positionals.
   Group displays sort before positionals. *)
let usage_display_key ~inherited cmd display =
  let rec find i = function
    | [] -> None
    | a :: rest ->
        if arg_display a = display then Some i else find (i + 1) rest
  in
  match find 0 inherited with
  | Some i -> i
  | None -> (
      match find 0 cmd.args with
      | Some i -> 1000 + i
      | None ->
          let rec find_pos i = function
            | [] -> 3000
            | p :: rest ->
                if
                  positional_usage p = display
                  || "<" ^ p.pvalue_name ^ ">" = display
                  || "<" ^ p.pvalue_name ^ ">..." = display
                then 2000 + i
                else find_pos (i + 1) rest
          in
          find_pos 0 cmd.positionals)

let sort_usage_displays ~inherited cmd displays =
  displays
  |> List.mapi (fun i d -> (usage_display_key ~inherited cmd d, i, d))
  |> List.sort (fun (k1, i1, _) (k2, i2, _) -> compare (k1, i1) (k2, i2))
  |> List.map (fun (_, _, d) -> d)

(* Full clap usage (help pages and most parse errors): [OPTIONS]
   whenever the command has options of its own or inherited
   globals -- in this tree that is every command except the
   synthetic help command -- then required options (with their
   requires closure), then positionals, then
   [COMMAND]/<COMMAND>.  A command with subcommands and a
   trailing positional (sandbox) shows both, as clap does. *)
let usage_line ?(has_options = true) ?(inherited = []) cmd =
  match cmd.override_usage with
  | Some u -> "Usage: " ^ u
  | None ->
      let buf = Buffer.create 64 in
      Buffer.add_string buf "Usage: ";
      Buffer.add_string buf cmd.bin_path;
      let available = inherited @ cmd.args in
      let required_ids =
        requires_closure_ids ~available cmd
          (List.filter_map
             (fun a -> if a.required then Some a.id else None)
             cmd.args)
      in
      let required_displays =
        List.filter_map
          (fun id ->
            match List.find_opt (fun a -> a.id = id) available with
            | Some a when not a.hidden -> Some (arg_display a)
            | _ -> None)
          required_ids
        |> sort_usage_displays ~inherited cmd
      in
      if has_options && (cmd.args <> [] || required_displays = []) then
        Buffer.add_string buf " [OPTIONS]";
      List.iter
        (fun d -> Buffer.add_string buf (" " ^ d))
        required_displays;
      List.iter
        (fun p -> Buffer.add_string buf (" " ^ positional_usage p))
        cmd.positionals;
      if cmd.subcommands <> [] then
        if cmd.subcommand_required then
          Buffer.add_string buf " <COMMAND>"
        else Buffer.add_string buf " [COMMAND]";
      Buffer.contents buf

(* Clap "smart usage" for missing-required, conflict and
   unknown-flag errors: [extra] displays in the caller's order
   (clap's required-set / argv order, not declaration order:
   doctor --summary --json --unknown keeps argv order, the OIDC
   missing-required usage keeps gather order), then required
   args not already named, then every positional not already
   named in either form (a present positional arrives as
   <COMMAND>... and must not repeat as [COMMAND]...), no
   [OPTIONS].  override_usage still wins (root, exec, mcp add). *)
let smart_usage_line ?inherited:_ ?(extra = []) cmd =
  match cmd.override_usage with
  | Some u -> "Usage: " ^ u
  | None ->
      let parts = ref [] in
      let push d =
        if not (List.mem d !parts) then parts := !parts @ [ d ]
      in
      List.iter push extra;
      List.iter
        (fun a -> if a.required then push (arg_display a))
        cmd.args;
      List.iter
        (fun p ->
          let required_form =
            "<" ^ p.pvalue_name ^ ">"
            ^ if p.ptrailing_var_arg then "..." else ""
          in
          if not (List.mem required_form !parts) then
            push (positional_usage p))
        cmd.positionals;
      "Usage: " ^ cmd.bin_path
      ^ String.concat "" (List.map (fun d -> " " ^ d) !parts)

(* Help display order: sort by display_order (explicit, else
   position in the owning list scaled x10), inherited globals
   first on ties (their explicit orders are the root flatten
   slots 0/10/20).  This reproduces clap's interleaving of
   -c/--enable/--disable with a subcommand's own args. *)
let ordered_option_args ~(own : arg list) ~(inherited : arg list) : arg list =
  let indexed =
    List.mapi
      (fun i a ->
        ( Option.value a.display_order ~default:(1000 + (i * 10)),
          0,
          i,
          a ))
      inherited
    @ List.mapi
        (fun i a ->
          (Option.value a.display_order ~default:(i * 10), 1, i, a))
        own
  in
  indexed
  |> List.sort (fun (o1, t1, i1, _) (o2, t2, i2, _) ->
         compare (o1, t1, i1) (o2, t2, i2))
  |> List.map (fun (_, _, _, a) -> a)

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

let wrap_text ~width text =
  (* Greedy word wrap; explicit newlines are preserved as paragraph
     breaks (clap keeps doc-comment paragraphs).  Leading indent
     and alignment gaps (Possible-values column) are preserved;
     continuation lines of a "- value: doc" line indent by 2. *)
  let wrap_para para =
    if para = "" then [ "" ]
    else
      let n = String.length para in
      let indent_len =
        let rec go i = if i < n && para.[i] = ' ' then go (i + 1) else i in
        go 0
      in
      let indent = String.sub para 0 indent_len in
      let body = String.sub para indent_len (n - indent_len) in
      (* tokens: (gap_before, word) *)
      let tokens =
        let rec go i acc =
          if i >= String.length body then List.rev acc
          else if body.[i] = ' ' then
            let rec sp j =
              if j < String.length body && body.[j] = ' ' then sp (j + 1)
              else j
            in
            let j = sp i in
            go j ((j - i, "") :: acc)
          else
            let rec wd j =
              if j < String.length body && body.[j] <> ' ' then wd (j + 1)
              else j
            in
            let j = wd i in
            go j ((0, String.sub body i (j - i)) :: acc)
        in
        go 0 []
      in
      let words =
        let rec pair gap = function
          | [] -> []
          | (g, "") :: tl -> pair g tl
          | (_, w) :: tl -> (gap, w) :: pair 1 tl
        in
        pair 0 tokens
      in
      let continuation_indent =
        if String.length body >= 2 && String.sub body 0 2 = "- " then
          indent ^ "  "
        else indent
      in
      let lines = ref [] and cur = ref indent in
      List.iter
        (fun (gap, w) ->
          if !cur = indent || !cur = continuation_indent then
            cur := !cur ^ w
          else if
            String.length !cur + gap + String.length w <= width
          then cur := !cur ^ String.make gap ' ' ^ w
          else (
            lines := !cur :: !lines;
            cur := continuation_indent ^ w))
        words;
      if !cur <> indent && !cur <> continuation_indent then
        lines := !cur :: !lines;
      (match List.rev !lines with [] -> [ indent ] | ls -> ls)
  in
  String.split_on_char '\n' text |> List.concat_map wrap_para

(* clap derive strips a single trailing period from doc-comment help
   (verified against cli/src/exec_args_tests.rs help snapshot). *)
let strip_trailing_period s =
  let n = String.length s in
  if n > 1 && s.[n - 1] = '.' && s.[n - 2] <> '.' then String.sub s 0 (n - 1)
  else s

(* clap derive: short help is the doc comment's first paragraph,
   long help the whole comment; the trailing period of the short
   form is stripped.  Spec [help] fields sometimes carry only the
   first sentence, so prefer the first paragraph of [long_help]
   when present. *)
let first_paragraph text =
  match String.index_opt text '\n' with
  | Some i
    when i + 1 < String.length text && text.[i + 1] = '\n' ->
      String.sub text 0 i
  | _ -> text

let short_help_text help long_help =
  match long_help with
  | Some lh -> strip_trailing_period (first_paragraph lh)
  | None -> strip_trailing_period help

(* Long help with per-value help expands to a Possible values
   list (clap ValueEnum variant docs), values aligned in a
   column; the renderer wraps it like any other paragraph, with
   continuation lines indented past the "- value:" prefix. *)
let possible_values_long a =
  let longest =
    List.fold_left
      (fun m v -> max m (String.length v))
      0 a.possible_values
  in
  let lines =
    List.map
      (fun v ->
        let doc =
          Option.value (List.assoc_opt v a.possible_value_help)
            ~default:""
        in
        if doc = "" then "- " ^ v
        else
          "- " ^ v ^ ":"
          ^ String.make (longest - String.length v + 1) ' '
          ^ doc)
      a.possible_values
  in
  "Possible values:\n" ^ String.concat "\n" lines

(* Clap derive doc comments: a single-paragraph comment is both
   help and long_help with the trailing period stripped; a
   multi-paragraph long_help keeps its final period (the -c /
   --remote pages).  Explicit help/long_help attributes in the
   spec tables are transcribed in the same shape, so the rule
   is applied by paragraph count. *)
let long_help_text lh =
  if String.contains lh '\n' then lh else strip_trailing_period lh

let help_body ~long ?(hide_env_values = []) a =
  let base =
    match (long, a.long_help) with
    | true, Some lh -> long_help_text lh
    | _ -> short_help_text a.help a.long_help
  in
  let extras = ref [] in
  (match a.env_var with
  | Some var ->
      extras :=
        (if List.mem a.id hide_env_values then "[env: " ^ var ^ "]"
         else "[env: " ^ var ^ "=]")
        :: !extras
  | None -> ());
  (match a.default_value with
  | Some d -> extras := ("[default: " ^ d ^ "]") :: !extras
  | None -> ());
  (match a.possible_values with
  | [] -> ()
  | vs ->
      if long && a.possible_value_help <> [] then
        extras := possible_values_long a :: !extras
      else
        extras :=
          ("[possible values: " ^ String.concat ", " vs ^ "]")
          :: !extras);
  match List.rev !extras with
  | [] -> base
  | es ->
      if long && base <> "" then base ^ "\n\n" ^ String.concat "\n" es
      else if base = "" then String.concat " " es
      else base ^ " " ^ String.concat " " es

(* Terminal width clap wraps at: explicit [width], else COLUMNS,
   else 100 (clap's non-tty default). *)
let help_width width =
  match width with
  | Some w -> w
  | None -> (
      match Sys.getenv_opt "COLUMNS" with
      | Some c -> (
          match int_of_string_opt (String.trim c) with
          | Some n when n > 0 -> n
          | _ -> 100)
      | None -> 100)

let render_help ?width ?(long = false) ?(globals = []) ?(hide_env_values = []) cmd =
  let width = help_width width in
  let buf = Buffer.create 2048 in
  let add s = Buffer.add_string buf s in
  let about =
    match (long, cmd.long_about) with
    | true, Some la -> long_help_text la
    | _ -> strip_trailing_period (first_paragraph cmd.about)
  in
  if about <> "" then (
    List.iter (fun l -> add l; add "\n") (wrap_text ~width about);
    add "\n");
  add (usage_line ~inherited:globals cmd);
  add "\n";
  (* One section of (term, body) entries.  Long help is always
     next-line at indent 10; short help is two-column when the
     help column (longest term + 2) fits in 40% of the width
     (clap's next_line_help rule: agents/queue at width 100 are
     next-line with a 39-char term, two-column from ~103),
     else next-line.  Term indent: 2 with a short flag,
     6 for long-only (aligned under the long flag column). *)
  let render_entries entries =
    let term_width (indent, term, _) = indent + String.length term in
    let longest =
      List.fold_left (fun m e -> max m (term_width e)) 0 entries
    in
    let two_column = (not long) && (longest + 2) * 5 <= width * 2 in
    let help_col = if two_column then longest + 2 else 10 in
    List.iteri
      (fun i (indent, term, body) ->
        if long && i > 0 then add "\n";
        let wrapped =
          wrap_text ~width:(max 10 (width - help_col)) body
        in
        if two_column then
          match wrapped with
          | [] -> add (String.make indent ' ' ^ term ^ "\n")
          | first :: rest ->
              add
                (String.make indent ' ' ^ term
                ^ String.make
                    (max 1 (help_col - indent - String.length term))
                    ' '
                ^ first ^ "\n");
              List.iter
                (fun l -> add (String.make help_col ' ' ^ l ^ "\n"))
                rest
        else (
          add (String.make indent ' ' ^ term ^ "\n");
          List.iter
            (fun l -> add (String.make help_col ' ' ^ l ^ "\n"))
            wrapped))
      entries
  in
  (* Commands section *)
  let visible_subs = List.filter (fun c -> not c.hidden) cmd.subcommands in
  if visible_subs <> [] then (
    add "\nCommands:\n";
    let entries =
      List.map
        (fun c ->
          ( 2,
            c.name,
            strip_trailing_period (first_paragraph c.about)
            ^ match c.alias with
              | Some a -> " [aliases: " ^ a ^ "]"
              | None -> "" ))
        visible_subs
      @ [
          ( 2,
            "help",
            "Print this message or the help of the given subcommand(s)"
          );
        ]
    in
    (* Commands are two-column even in long help. *)
    let longest =
      List.fold_left
        (fun m (_, n, _) -> max m (2 + String.length n))
        0 entries
    in
    let help_col = longest + 2 in
    List.iter
      (fun (_, name, text) ->
        let wrapped =
          wrap_text ~width:(max 10 (width - help_col)) text
        in
        match wrapped with
        | [] -> add ("  " ^ name ^ "\n")
        | first :: rest ->
            add
              ("  " ^ name
              ^ String.make
                  (max 1 (help_col - 2 - String.length name))
                  ' '
              ^ first ^ "\n");
            List.iter
              (fun l -> add (String.make help_col ' ' ^ l ^ "\n"))
              rest)
      entries);
  (* Arguments section (positionals) *)
  if cmd.positionals <> [] then (
    add "\nArguments:\n";
    render_entries
      (List.map
         (fun p ->
           let term = positional_usage p in
           let base =
             match (long, p.plong_help) with
             | true, Some lh -> long_help_text lh
             | _ -> short_help_text p.phelp p.plong_help
           in
           let extras =
             (match p.pdefault_value with
             | Some d -> [ "[default: " ^ d ^ "]" ]
             | None -> [])
             @
             match p.ppossible_values with
             | [] -> []
             | vs ->
                 [ "[possible values: " ^ String.concat ", " vs ^ "]" ]
           in
           let text =
             match extras with
             | [] -> base
             | es ->
                 if long && base <> "" then
                   base ^ "\n\n" ^ String.concat "\n" es
                 else if base = "" then String.concat " " es
                 else base ^ " " ^ String.concat " " es
           in
           (2, term, text))
         cmd.positionals));
  (* Options section, display-order sorted, help/version last;
     custom help_heading groups follow under their heading. *)
  let help_arg =
    flag ~long:"help" ~short:'h' ~id:"help"
      ~help:
        (if long then "Print help (see a summary with '-h')"
         else "Print help (see more with '--help')")
      ()
  in
  let version_arg =
    flag ~long:"version" ~short:'V' ~id:"version" ~help:"Print version" ()
  in
  let inherited =
    List.filter
      (fun (g : arg) ->
        (not g.hidden)
        && not (List.exists (fun (a : arg) -> a.id = g.id) cmd.args))
      globals
  in
  let option_args =
    List.filter
      (fun (a : arg) -> not a.hidden)
      (ordered_option_args ~own:cmd.args ~inherited)
    @ [ help_arg ]
    @ if cmd.version_flag then [ version_arg ] else []
  in
  let plain, headed =
    List.partition (fun a -> a.help_heading = None) option_args
  in
  let entry_of a =
    ( (if a.short = None then 6 else 2),
      arg_term a,
      help_body ~long ~hide_env_values a )
  in
  add "\nOptions:\n";
  render_entries (List.map entry_of plain);
  let headings =
    List.fold_left
      (fun acc a ->
        match a.help_heading with
        | Some h when not (List.mem h acc) -> acc @ [ h ]
        | _ -> acc)
      [] headed
  in
  List.iter
    (fun h ->
      add ("\n" ^ h ^ ":\n");
      render_entries
        (List.map entry_of
           (List.filter (fun a -> a.help_heading = Some h) headed)))
    headings;
  (match cmd.after_help with
  | Some ah ->
      add "\n";
      List.iter
        (fun l -> add l; add "\n")
        (wrap_text ~width ah)
  | None -> ());
  Buffer.contents buf

(* The synthetic `help` subcommand's own help page
   (`codex help help`, `codex mcp help help`, ...). *)
let render_help_help cmd =
  let about =
    "Print this message or the help of the given subcommand(s)"
  in
  Printf.sprintf
    "%s\n\nUsage: %s help [COMMAND]...\n\nArguments:\n  [COMMAND]...  \
     Print help for the subcommand(s)\n"
    about cmd.bin_path

(* ---------- clap error rendering (exit code 2) ---------- *)

let error_footer ?(inherited = []) cmd =
  "\n\n" ^ usage_line ~inherited cmd
  ^ "\n\nFor more information, try '--help'.\n"

(* Unknown-flag errors carry clap smart usage over the args used
   so far at this level plus the suggested similar arg; with
   nothing used (or an unexpected positional) clap falls back to
   the full usage line.  An unknown short flag always takes the
   full usage line (doctor --summary -Z: [OPTIONS], where
   --nope keeps the smart --summary usage). *)
let err_unexpected_argument ?inherited ?(used = []) ?(full_usage = false) cmd
    ~arg_str ?tip () =
  let tip_part =
    match tip with Some t -> "\n\n  tip: " ^ t | None -> ""
  in
  let footer =
    if used = [] || full_usage then error_footer ?inherited cmd
    else
      "\n\n"
      ^ smart_usage_line ?inherited ~extra:used cmd
      ^ "\n\nFor more information, try '--help'.\n"
  in
  Error
    (Printf.sprintf "error: unexpected argument '%s' found%s%s" arg_str
       tip_part footer)

(* Unexpected value for a flag.  Clap's usage here names the
   required args, the prior *flag* args used at this level
   (prior value args do not appear: doctor -c k=v --json=x is
   just --json, resume --model m --last=x is just --last), then
   the flag itself, then positionals.  When a prior flag belongs
   to the command's implicit derive group, the group renders as
   an alternation instead (doctor --summary --json=x, mcp list
   --json --json=x, exec resume --all --json=x); a flag outside
   the group (--help, --json on exec resume) precedes it. *)
let err_unexpected_value ?inherited:_ ?(used = []) ?(flag_id = "") cmd ~value
    ~flag_display =
  let usage =
    match cmd.override_usage with
    | Some u -> "Usage: " ^ u
    | None ->
        let required_displays =
          List.filter_map
            (fun a -> if a.required then Some (arg_display a) else None)
            cmd.args
        in
        let prior_flags =
          List.filter (fun (id, _) -> id <> "") used
        in
        let group_triggered =
          cmd.usage_group <> []
          && List.exists
               (fun (id, _) -> List.mem id cmd.usage_group)
               prior_flags
        in
        let member_display id =
          match List.find_opt (fun a -> a.id = id) cmd.args with
          | Some a -> (
              match (a.long, a.default_missing_value) with
              | Some l, Some _ ->
                  "--" ^ l ^ " [<"
                  ^ Option.value a.value_name ~default:"VALUE"
                  ^ ">]"
              | _ -> arg_display a)
          | None -> (
              match List.find_opt (fun q -> q.pid = id) cmd.positionals with
              | Some q -> q.pvalue_name
              | None -> id)
        in
        let positional_displays =
          List.filter_map
            (fun q ->
              if group_triggered && List.mem q.pid cmd.usage_group then None
              else Some (positional_usage q))
            cmd.positionals
        in
        let parts =
          if group_triggered then
            let group =
              "<"
              ^ String.concat "|"
                  (List.map member_display cmd.usage_group)
              ^ ">"
            in
            required_displays
            @ (if List.mem flag_id cmd.usage_group then [ group ]
               else [ flag_display; group ])
            @ positional_displays
          else
            let seen = ref [] in
            let dedup ds =
              List.filter
                (fun d ->
                  if List.mem d !seen then false
                  else (
                    seen := d :: !seen;
                    true))
                ds
            in
            dedup
              (required_displays
              @ List.map snd prior_flags
              @ [ flag_display ] @ positional_displays)
        in
        "Usage: " ^ cmd.bin_path
        ^ String.concat "" (List.map (fun d -> " " ^ d) parts)
  in
  Error
    (Printf.sprintf
       "error: unexpected value '%s' for '%s' found; no more were expected%s"
       value flag_display
       ("\n\n" ^ usage ^ "\n\nFor more information, try '--help'.\n"))

(* Clap's help-subcommand error carries no similar-subcommand
   tip (help bogus / help mcp bogus), unlike a direct unknown
   subcommand (mcp bogus tips 'logout'); [~suggest:false] on
   the help path. *)
let err_unrecognized_subcommand ?inherited ?(suggest = true) cmd name =
  let candidates =
    List.concat_map
      (fun c -> c.name :: Option.to_list c.alias)
      cmd.subcommands
    @ if cmd.subcommands <> [] then [ "help" ] else []
  in
  let tip =
    match if suggest then did_you_mean candidates name else [] with
    | s :: _ ->
        Printf.sprintf "\n\n  tip: a similar subcommand exists: '%s'" s
    | [] -> ""
  in
  Error
    (Printf.sprintf "error: unrecognized subcommand '%s'%s%s" name tip
       (error_footer ?inherited cmd))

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

(* clap invalid-value error, with the similar-value tip when a
   possible value is close (Jaro-Winkler > 0.7). *)
let similar_value_tip possible_values v =
  match did_you_mean possible_values v with
  | s :: _ -> "\n\n  tip: a similar value exists: '" ^ s ^ "'"
  | [] -> ""

let err_invalid_value a v =
  let possible =
    match a.possible_values with
    | [] -> ""
    | vs -> "\n  [possible values: " ^ String.concat ", " vs ^ "]"
  in
  Error
    (Printf.sprintf
       "error: invalid value '%s' for '%s'%s%s\n\nFor more \
        information, try '--help'.\n"
       v (arg_display a) possible
       (similar_value_tip a.possible_values v))

(* Positional form: display is [NAME] when optional, <NAME> when
   required (clap names the positional as it appears in usage). *)
let err_invalid_positional_value p v =
  Error
    (Printf.sprintf
       "error: invalid value '%s' for '%s'\n  [possible values: \
        %s]%s\n\nFor more information, try '--help'.\n"
       v (positional_usage p)
       (String.concat ", " p.ppossible_values)
       (similar_value_tip p.ppossible_values v))

let smart_error_footer ?inherited ?extra cmd =
  "\n\n" ^ smart_usage_line ?inherited ?extra cmd
  ^ "\n\nFor more information, try '--help'.\n"

(* Conflict: [subject]/[other] are error-text displays, subject
   first in argv; [usage_extra] is the used set minus [other]
   in argv order (present positionals in required form). *)
let err_conflict ?inherited cmd ~subject ~other ~usage_extra =
  Error
    (Printf.sprintf "error: the argument '%s' cannot be used with '%s'%s"
       subject other
       (smart_error_footer ?inherited ~extra:usage_extra cmd))

(* [usage_extra] carries clap's required-set order plus present
   displays; smart_usage_line appends any required/positional
   displays not already named. *)
let err_required ?inherited ?(usage_extra = []) cmd displays =
  Error
    (Printf.sprintf
       "error: the following required arguments were not provided:\n%s%s"
       (String.concat "\n" (List.map (fun d -> "  " ^ d) displays))
       (smart_error_footer ?inherited ~extra:usage_extra cmd))

let err_multiple ?inherited cmd a =
  Error
    (Printf.sprintf
       "error: the argument '%s' cannot be used multiple times%s"
       (arg_display a) (error_footer ?inherited cmd))

(* clap num_args = N shortfall: values are consumed greedily, so a
   following flag (or end of argv) leaves the occurrence short. *)
let err_wrong_number_of_values ?inherited cmd a ~expected ~provided =
  Error
    (Printf.sprintf
       "error: %d values required for '%s' but %d %s provided%s" expected
       (arg_display a) provided
       (if provided = 1 then "was" else "were")
       (error_footer ?inherited cmd))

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
  (* uuid::Uuid::parse_str: exact lowercase urn:uuid: prefix or
     braced hyphenated form; character scan (position counted in
     the original string) precedes length/group checks. *)
  let body, offset, braced =
    if String.length v >= 9 && String.sub v 0 9 = "urn:uuid:" then
      (String.sub v 9 (String.length v - 9), 9, false)
    else if
      String.length v >= 2 && v.[0] = '{'
      && v.[String.length v - 1] = '}'
    then (String.sub v 1 (String.length v - 2), 1, true)
    else (v, 0, false)
  in
  let n = String.length body in
  let rec scan i =
    if i = n then None
    else if is_hex body.[i] || body.[i] = '-' then scan (i + 1)
    else
      Some
        (Printf.sprintf
           "invalid character: expected an optional prefix of \
            `urn:uuid:` followed by [0-9a-fA-F-], found `%c` at %d"
           body.[i] (offset + i + 1))
  in
  match scan 0 with
  | Some e -> Error e
  | None ->
      if braced || String.contains body '-' then
        let groups = String.split_on_char '-' body in
        if List.length groups <> 5 then
          Error
            (Printf.sprintf
               "invalid group count: expected 5, found %d"
               (List.length groups))
        else
          let expected = [ 8; 4; 4; 4; 12 ] in
          let rec check i gs es =
            match (gs, es) with
            | [], [] -> Stdlib.Ok v
            | g :: gs', e :: es' ->
                if String.length g = e then check (i + 1) gs' es'
                else
                  Error
                    (Printf.sprintf
                       "invalid group length in group %d: expected \
                        %d, found %d"
                       i e (String.length g))
            | _ -> Stdlib.Ok v
          in
          check 0 groups expected
      else if n = 32 then Stdlib.Ok v
      else
        Error
          (Printf.sprintf
             "invalid length: expected length 32 for simple \
              format, found %d"
             n)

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
  (* serde_json column: 1-based column of the byte at [i]
     (errors after consuming a token report the token's last
     byte, e.g. missing-field at the closing brace). *)
  let line_col i =
    let line = ref 1 and col = ref 1 in
    for k = 0 to min i (n - 1) do
      if k = i then ()
      else if v.[k] = '\n' then (
        incr line;
        col := 1)
      else incr col
    done;
    (!line, !col)
  in
  let fail_at : type a. int -> string -> (a, string) result =
   fun i msg ->
    let line, col = line_col i in
    Stdlib.Error (Printf.sprintf "%s at line %d column %d" msg line col)
  in
  let fail : type a. string -> (a, string) result =
   fun msg -> fail_at !pos msg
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
    (* serde: a bare ident that is not true/false/null fails in
       the ident parser ("expected ident", column of the first
       mismatching byte); other values reach the struct visitor
       as an invalid type reported at the second byte. *)
    let start = !pos in
    let ident_expected =
      match v.[!pos] with
      | 't' -> Some "true"
      | 'f' -> Some "false"
      | 'n' -> Some "null"
      | _ -> None
    in
    match ident_expected with
    | Some expected
      when String.length v - start < String.length expected
           || String.sub v start (String.length expected) <> expected ->
        let rec mismatch k =
          if
            start + k >= n
            || v.[start + k] <> expected.[k]
          then start + k
          else mismatch (k + 1)
        in
        fail_at (mismatch 0) "expected ident"
    | _ ->
        let kind =
          match v.[!pos] with
          | '"' -> "string"
          | '[' -> "sequence"
          | 't' | 'f' -> "boolean"
          | 'n' -> "unit value"
          | c when is_digit c || c = '-' -> "number"
          | _ -> ""
        in
        if kind = "" then fail "expected value"
        else
          fail_at (start + 1)
            (Printf.sprintf "invalid type: %s, expected struct ClientInfo"
               kind)
  else (
    incr pos;
    let seen = ref [] in
    let rec fields () : (unit, string) result =
      skip_ws ();
      if !pos < n && v.[!pos] = '}' then (
        (* struct MapAccess also ends on a trailing comma *)
        incr pos;
        Stdlib.Ok ())
      else if !pos >= n || v.[!pos] <> '"' then
        fail_at (!pos + 1) "key must be a string"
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
                  (* serde type errors: integer carries its value
                     and reports after the digits; other kinds
                     report at the second byte of the value. *)
                  let start = !pos in
                  if
                    start < n
                    && (is_digit v.[start]
                       || (v.[start] = '-' && start + 1 < n
                          && is_digit v.[start + 1]))
                  then
                    let stop = ref start in
                    while
                      !stop < n
                      && (is_digit v.[!stop] || v.[!stop] = '-')
                    do
                      incr stop
                    done;
                    fail_at (!stop - 1)
                      (Printf.sprintf
                         "invalid type: integer `%s`, expected a string"
                         (String.sub v start (!stop - start)))
                  else
                    fail_at (start + 1)
                      (Printf.sprintf
                         "invalid type: %s, expected a string"
                         (if start < n && v.[start] = '[' then "sequence"
                          else if start < n && v.[start] = '{' then "map"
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
          | Some req ->
              fail_at (!pos - 1) (Printf.sprintf "missing field `%s`" req)
          | None -> Stdlib.Ok v))

(* Returns canonical stored value or parser error wording. *)
let validate_value parser v : (string, string) result =
  match parser with
  | Parser_none -> Stdlib.Ok v
  | Non_empty_string ->
      if v = "" then Error "value cannot be empty" else Stdlib.Ok v
  | Path_buf -> Stdlib.Ok v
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
                 | None -> "18446744073709551615"))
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
  | Linux_pid_namespace ->
      if v = "isolate" || v = "inherit" then Stdlib.Ok v
      else Error "expected 'isolate' or 'inherit'"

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
    (* Arg/positional ids in argv order at this level, for clap
       smart-usage ordering and conflict subject choice. *)
    let present_order = ref [] in
    let note_present id =
      if not (List.mem id !present_order) then
        present_order := !present_order @ [ id ]
    in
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
      | Value | Flag ->
          if
            List.exists (fun o -> o.arg_id = a.id) !occurrences
            && not (List.mem a.id a.overrides_with)
          then raise_err (err_multiple ~inherited:inherited_globals cmd a)
      | Append | Multi | Fixed_values _ -> ());
      occurrences := !occurrences @ [ { arg_id = a.id; values } ];
      note_present a.id
    in
    let check_value a v =
      (* clap NonEmptyStringValueParser: an empty value is
         reported as no value supplied (queue --message '').
         A ValueEnum (possible_values) arg likewise reports an
         empty value as none supplied, not as an invalid value
         (oracle: -s '' / --sandbox= / -a '' all exit 2 with
         "a value is required ... but none was supplied"). *)
      if
        v = ""
        && (a.value_parser = Non_empty_string
            || a.value_parser = Path_buf
            || a.possible_values <> [])
      then raise_err (err_missing_value a);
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
      | Stdlib.Error reason ->
          (* RedactedHostUrlParser (app-server code_mode_host.rs)
             returns clap::Error::raw(ValueValidation, msg): the
             bare "error: <msg>" line, never echoing the URL. *)
          if a.value_parser = Code_mode_host_url then
            raise_err (Error ("error: " ^ reason))
          else raise_err (err_invalid_value_reason a v reason)
    in
    let record_values a vs = record a (List.map (check_value a) vs) in
    (* Displays of args used so far at this level, in argv order,
       for clap smart usage.  A present positional displays in
       required form (resume abc --nope: <SESSION_ID> [PROMPT];
       review prompt --nope: <PROMPT>). *)
    let used_displays () =
      List.filter_map
        (fun id ->
          match List.find_opt (fun a -> a.id = id) available with
          | Some a -> Some (arg_display a)
          | None ->
              Option.map
                (fun q ->
                  "<" ^ q.pvalue_name ^ ">"
                  ^ if q.ptrailing_var_arg then "..." else "")
                (List.find_opt (fun q -> q.pid = id) cmd.positionals))
        !present_order
    in
    (* Prior flag args only, for unexpected-value usage. *)
    let used_flags () =
      List.filter_map
        (fun id ->
          match List.find_opt (fun a -> a.id = id) available with
          | Some a when a.kind = Flag -> Some (a.id, arg_display a)
          | _ -> None)
        !present_order
    in
    let add_positional v =
      let specs = cmd.positionals in
      let idx = !seen_positional in
      match List.nth_opt specs idx with
      | Some p when not p.ptrailing_var_arg ->
          (* Empty ValueEnum positional: none supplied, as for
             option values (oracle: completion '' ). *)
          if v = "" && p.ppossible_values <> [] then
            raise_err
              (Error
                 (Printf.sprintf
                    "error: a value is required for '%s' but none was \
                     supplied\n  [possible values: %s]\n\nFor more \
                     information, try '--help'.\n"
                    (positional_usage p)
                    (String.concat ", " p.ppossible_values)));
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
                      raise_err (err_invalid_positional_value p v)
                else raise_err (err_invalid_positional_value p v)
          in
          let v =
            match validate_value p.pvalue_parser v with
            | Stdlib.Ok canonical -> canonical
            | Stdlib.Error reason ->
                raise_err
                  (Error
                     (Printf.sprintf
                        "error: invalid value '%s' for '%s': %s\n\nFor \
                         more information, try '--help'.\n"
                        v (positional_usage p) reason))
          in
          positionals := (p.pid, [ v ]) :: !positionals;
          note_present p.pid;
          incr seen_positional
      | Some p ->
          (* trailing var arg swallows everything, handled by caller *)
          positionals := (p.pid, [ v ]) :: !positionals;
          note_present p.pid
      | None ->
          (* Clap: an excess positional that resembles a
             subcommand (name/alias/help, Jaro-Winkler > 0.7)
             is an unrecognized-subcommand error, not an
             unexpected argument (codex foo extra tips 'e';
             codex hello world stays unexpected). *)
          let candidates =
            List.concat_map
              (fun c -> c.name :: Option.to_list c.alias)
              cmd.subcommands
            @ if cmd.subcommands <> [] then [ "help" ] else []
          in
          if did_you_mean candidates v <> [] then
            raise_err
              (err_unrecognized_subcommand ~inherited:inherited_globals cmd v)
          else
            raise_err
              (err_unexpected_argument ~inherited:inherited_globals cmd
                 ~arg_str:v ())
    in
    let find_sub name =
      List.find_opt
        (fun c -> c.name = name || c.alias = Some name)
        cmd.subcommands
    in
    (* Clap missing-value vs unknown-flag precedence: a
       value-taking arg followed by a defined flag (or --)
       reports the missing value, but followed by an
       undefined flag token it reports that token as
       unexpected (-c -foo=bar tips '-f', -s --bogus tips
       '--bogus'; -c -s and --sandbox -a keep the missing
       value wording).  Oracle-probed round 65. *)
    let is_undefined_flag_token tok =
      if String.length tok > 2 && String.sub tok 0 2 = "--" then
        let body = String.sub tok 2 (String.length tok - 2) in
        let name =
          match String.index_opt body '=' with
          | Some i -> String.sub body 0 i
          | None -> body
        in
        name <> "help"
        && not (name = "version" && cmd.version_flag)
        && find_long available name = None
      else if String.length tok >= 2 && tok.[0] = '-' then
        tok <> "--" && tok.[1] <> 'h'
        && not (tok.[1] = 'V' && cmd.version_flag)
        && find_short available tok.[1] = None
      else false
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
                  (p.pid, tok :: rest) :: !positionals;
                note_present p.pid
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
               (codex sandbox uninstall vs codex sandbox <COMMAND>),
               and so does the help subcommand (codex sandbox
               help [uninstall]) *)
            && not
                 (!seen_positional = 0
                 && (find_sub tok <> None
                    || (tok = "help" && cmd.subcommands <> [])))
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
                      if name = "help" && deeper = [] then
                        raise_err (Help (render_help_help cmd))
                      else
                        match find_sub name with
                        | Some sub ->
                            (* inherited globals accumulate down
                               the help path (exec shared globals
                               reach exec resume help). *)
                            let rec descend inherited c = function
                              | [] ->
                                  raise_err
                                    (Help
                                       (render_help ~long:true
                                          ~globals:inherited c))
                              | [ "help" ] ->
                                  raise_err (Help (render_help_help c))
                              | n :: tl -> (
                                  match
                                    List.find_opt
                                      (fun s ->
                                        s.name = n || s.alias = Some n)
                                      c.subcommands
                                  with
                                  | Some s ->
                                      descend
                                        (inherited
                                        @ List.filter
                                            (fun a -> a.global_)
                                            c.args)
                                        s tl
                                  | None ->
                                      raise_err
                                        (err_unrecognized_subcommand
                                           ~suggest:false c n))
                            in
                            descend
                              (List.filter (fun a -> a.global_) available)
                              sub deeper
                        | None ->
                            raise_err (err_unrecognized_subcommand ~inherited:inherited_globals ~suggest:false cmd name)))
                else if
                  cmd.subcommands <> [] && (not cmd.positional_fallback)
                  && !seen_positional = 0
                  && cmd.positionals = []
                then raise_err (err_unrecognized_subcommand ~inherited:inherited_globals cmd tok)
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
              (err_unexpected_value ~used:(used_flags ()) cmd ~value:v
                 ~flag_display:"--help")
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
              (err_unexpected_value ~used:(used_flags ()) cmd ~value:v
                 ~flag_display:"--version")
        | None -> raise_err (note_version cmd))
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
            (* Clap tips: a similar-argument tip when one is
               close, plus the pass-as-value tip when a trailing
               var-arg positional can swallow the token after
               `--` (sandbox --state-json shows both); without a
               similar argument, any positional earns the
               pass-as-value tip alone. *)
            let pass_tip =
              Printf.sprintf "to pass '--%s' as a value, use '-- --%s'"
                name name
            in
            let has_trailing =
              List.exists (fun p -> p.ptrailing_var_arg) cmd.positionals
            in
            let suggested, tip =
              match did_you_mean candidates name with
              | s :: _ ->
                  let display =
                    match find_long available s with
                    | Some a -> [ arg_display a ]
                    | None -> [ "--" ^ s ]
                  in
                  ( display,
                    Some
                      (Printf.sprintf "a similar argument exists: '--%s'" s
                      ^
                      if has_trailing then "\n  tip: " ^ pass_tip else "")
                  )
              | [] ->
                  ( [],
                    if cmd.positionals <> [] then Some pass_tip else None )
            in
            raise_err
              (err_unexpected_argument ~inherited:inherited_globals
                 ~used:(used_displays () @ suggested) cmd
                 ~arg_str:("--" ^ name) ?tip ())
        | Some a -> (
            match a.kind with
            | Flag -> (
                match inline_val with
                | Some v ->
                    raise_err
                      (err_unexpected_value ~used:(used_flags ())
                         ~flag_id:a.id cmd ~value:v
                         ~flag_display:("--" ^ name))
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
                    | _ -> raise_missing_value a rest))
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
                    (err_wrong_number_of_values ~inherited:inherited_globals cmd a ~expected:n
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
                      | _ ->
                          raise_missing_value a rest;
                          ([], rest))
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
          then raise_err (note_version cmd)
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
                  (err_unexpected_argument ~inherited:inherited_globals
                     ~used:(used_displays ()) ~full_usage:true cmd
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
                    (* -m= is an attached empty value (clap), not
                       a missing one: the next argv stays a
                       positional. *)
                    let attached, had_equals =
                      if attached <> "" && attached.[0] = '=' then
                        ( String.sub attached 1 (String.length attached - 1),
                          true )
                      else (attached, false)
                    in
                    if attached <> "" || had_equals then (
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
                              (err_wrong_number_of_values ~inherited:inherited_globals cmd a ~expected:n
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
                                (err_wrong_number_of_values ~inherited:inherited_globals cmd a ~expected:n
                                   ~provided:(List.length values))
                            else (
                              record_values a values;
                              loop rest'' false))
                          else (
                            record_values a first;
                            loop rest' false)
                      | _ -> raise_missing_value a rest)
      in
      go 0 rest
    and raise_missing_value a rest =
      match rest with
      | v :: _ when is_undefined_flag_token v -> loop rest false
      | _ -> (
          match a.default_missing_value with
          | Some d ->
              record_values a [ d ];
              loop rest false
          | None -> raise_err (err_missing_value a))
    in
    loop argv false;
    (* Args supplied at this level only (ancestors do not count):
       clap arg_required_else_help shows short help for a bare
       required-subcommand group, but the requires-a-subcommand
       error once any local arg was given. *)
    let local_arg_count = List.length !occurrences + List.length !positionals in
    (* merge subcommand result *)
    let occurrences, positional_values, final_path =
      match !sub_result with
      | Some sm ->
          ( !occurrences @ sm.occurrences,
            !positionals @ sm.positional_values,
            sm.command_path )
      | None -> (!occurrences, !positionals, path)
    in
    (* clap positional default_value: an absent positional
       with a default binds it (completion shell defaults
       to bash); only the leaf command adds its own. *)
    let positional_values =
      if !sub_result <> None then positional_values
      else
        positional_values
        @ List.filter_map
            (fun p ->
              match p.pdefault_value with
              | Some d
                when not (List.mem_assoc p.pid positional_values)
                ->
                  Some (p.pid, [ d ])
              | _ -> None)
            cmd.positionals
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
    (* A global arg supplied before the subcommand does not
       satisfy requirements at this level (clap stores it on the
       parent matcher: exec-server --remote URL forward still
       reports --remote missing). *)
    let local_present id =
      List.exists (fun o -> o.arg_id = id) occurrences
    in
    (* Displays of present args (own, inherited, and parent-level)
       and present positionals, for smart usage.  A present
       positional displays in required form (<COMMAND>...). *)
    let present_displays =
      List.filter_map
        (fun id ->
          match List.find_opt (fun a -> a.id = id) available with
          | Some a -> Some (arg_display a)
          | None -> None)
        present_ids
      @ List.filter_map
          (fun p ->
            if List.mem_assoc p.pid positional_values then
              Some
                ("<" ^ p.pvalue_name ^ ">"
                ^ if p.ptrailing_var_arg then "..." else "")
            else None)
          cmd.positionals
    in
    let group_display members =
      let display_of_id id =
        match List.find_opt (fun a -> a.id = id) available with
        | Some a -> arg_display a
        | None -> (
            match List.find_opt (fun p -> p.pid = id) cmd.positionals with
            | Some p -> p.pvalue_name
            | None -> id)
      in
      "<" ^ String.concat "|" (List.map display_of_id members) ^ ">"
    in
    let requirement_met r =
      local_present r
      || List.mem_assoc r positional_values
      ||
      match
        List.find_opt (fun (name, _, _, _) -> name = r) cmd.arg_groups
      with
      | Some (_, members, _, _) ->
          List.exists
            (fun m -> local_present m || List.mem_assoc m positional_values)
            members
      | None -> false
    in
    (* How a missing requirement displays: a requirement on a
       member of an unsatisfied required group is reported as
       the group (mcp add --bearer-token-env-var requires url,
       reported as <COMMAND|--url <URL>>); a requirement on a
       group itself (startup_client_info requires startup_mode)
       displays as the group; otherwise the arg display. *)
    let display_of_requirement r =
      match
        List.find_opt (fun (name, _, _, _) -> name = r) cmd.arg_groups
      with
      | Some (_, members, _, _) -> group_display members
      | None -> (
          match
            List.find_opt
              (fun (_, members, required, _) ->
                required && List.mem r members
                && not
                     (List.exists
                        (fun m ->
                          local_present m
                          || List.mem_assoc m positional_values)
                        members))
              cmd.arg_groups
          with
          | Some (_, members, _, _) -> group_display members
          | None -> (
              match List.find_opt (fun x -> x.id = r) available with
              | Some b -> arg_display b
              | None -> r))
    in
    let dedup_displays ds =
      let seen = ref [] in
      List.filter
        (fun d ->
          if List.mem d !seen then false
          else (
            seen := d :: !seen;
            true))
        ds
    in
    (* Present ids in argv order (parent-level globals first),
       then env/default-injected args, then present positionals
       (sandbox -C /tmp echo hi missing --permission-profile:
       usage ends <COMMAND>... in required form). *)
    let present_all_ids =
      dedup_displays
        (inherited_ids @ !present_order
        @ List.filter
            (fun id ->
              is_present id || List.mem_assoc id positional_values)
            present_ids
        @ List.map fst positional_values)
      |> List.filter (fun id ->
             is_present id || List.mem_assoc id positional_values)
    in
    let display_of_present_id id =
      match List.find_opt (fun a -> a.id = id) available with
      | Some a -> arg_display a
      | None -> (
          match List.find_opt (fun q -> q.pid = id) cmd.positionals with
          | Some q ->
              "<" ^ q.pvalue_name ^ ">"
              ^ if q.ptrailing_var_arg then "..." else ""
          | None -> id)
    in
    let error_display_of_id id =
      match List.find_opt (fun a -> a.id = id) available with
      | Some a -> arg_display a
      | None -> (
          match List.find_opt (fun q -> q.pid = id) cmd.positionals with
          | Some q -> positional_usage q
          | None -> id)
    in
    (* Conflicts first.  Subject is the earlier conflicting arg
       in argv (exec review --uncommitted PROMPT vs PROMPT
       --uncommitted; resume --last SESSION_ID PROMPT subject
       --last, other [PROMPT]); usage names the used set minus
       the other arg, present positionals in required form. *)
    let conflicts_of id =
      match List.find_opt (fun a -> a.id = id) available with
      | Some a -> a.conflicts_with
      | None -> (
          match List.find_opt (fun q -> q.pid = id) cmd.positionals with
          | Some q -> q.pconflicts_with
          | None -> [])
    in
    (* Conflicts are level-local in clap: an arg supplied before
       the subcommand and a conflicting arg supplied after it do
       not conflict (root --approve-for-me + exec -s read-only
       parses; the sandbox trio is then resolved by
       inherit_exec_root_options / apply_subcommand_overrides).
       Only this level's own occurrences, plus inherited global
       args (which clap propagates into the child matcher),
       take part.  Ancestor validation therefore also sees only
       its own level, so a root-level conflict reports the root
       usage even when a subcommand follows. *)
    let conflict_ids =
      dedup_displays
        (List.filter
           (fun id ->
             List.exists (fun a -> a.id = id) inherited_globals)
           inherited_ids
        @ !present_order
        @
        if !sub_result = None then
          List.map (fun o -> o.arg_id) occurrences
        else [])
    in
    List.iter
      (fun subject_id ->
        let partners =
          List.filter
            (fun other_id ->
              other_id <> subject_id
              && (List.mem other_id (conflicts_of subject_id)
                 || List.mem subject_id (conflicts_of other_id)))
            conflict_ids
        in
        match partners with
        | other_id :: _ ->
            (* Only the earlier of the pair is the subject; the
               iteration reaches it first, so raise here. *)
            let usage_extra =
              conflict_ids
              |> List.filter (fun id -> id <> other_id)
              |> List.map display_of_present_id
            in
            raise_err
              (err_conflict ~inherited:inherited_globals cmd
                 ~subject:(error_display_of_id subject_id)
                 ~other:(error_display_of_id other_id)
                 ~usage_extra)
        | [] -> ())
      conflict_ids;
    (* Clap's required set, in gather order.  Plain required
       args seed the set in declaration order with their
       requires closure (breadth-first) inserted before them
       (exec-server forward: --remote, --environment-id,
       --connect).  Present args' requires are gathered
       post-order: a requirement's own requirements enter
       before it (responses-api-proxy --oidc-audience x:
       identity, service, request-url, then --github-oidc;
       exec-server --use-agent-identity-auth:
       --environment-id before --remote).  Missing displays and
       smart usage both follow this order, present displays
       not in the set appended in argv order. *)
    let member_present id =
      local_present id || List.mem_assoc id positional_values
    in
    let ordered_required =
      let ordered = ref [] in
      let add id =
        if not (List.mem id !ordered) then ordered := !ordered @ [ id ]
      in
      let insert_before anchor ids =
        let fresh =
          List.filter (fun id -> not (List.mem id !ordered)) ids
        in
        ordered :=
          List.concat_map
            (fun id -> if id = anchor then fresh @ [ id ] else [ id ])
            !ordered
      in
      if !sub_result = None then
        List.iter
          (fun a ->
            if a.required then (
              add a.id;
              insert_before a.id
                (requires_closure_ids
                   ~available:(inherited_globals @ cmd.args) cmd
                   a.requires)))
          cmd.args;
      let rec visit visiting id =
        if List.mem id !ordered || List.mem id visiting then ()
        else (
          (* A present requirement enters the set without
             expanding its own requires (they are gathered from
             the present arg itself): --github-oidc alone yields
             github, audience, identity, service, request. *)
          if not (member_present id) then
            (match List.find_opt (fun a -> a.id = id) available with
            | Some a -> List.iter (visit (id :: visiting)) a.requires
            | None -> ());
          add id)
      in
      (* Gather iterates present args in reverse argv order
         (--github-oidc --oidc-audience x usage starts
         --github-oidc --oidc-audience, not the reverse). *)
      List.iter
        (fun id ->
          match List.find_opt (fun a -> a.id = id) available with
          | Some a -> List.iter (visit []) a.requires
          | None -> ())
        (List.rev
           (List.filter local_present present_all_ids));
      (* requires_if conditional requirements, same gather. *)
      List.iter
        (fun a ->
          if a.requires_if <> [] then
            let vs =
              List.concat_map
                (fun o -> if o.arg_id = a.id then o.values else [])
                occurrences
            in
            let effective_values =
              match (vs, a.kind, a.default_value) with
              | [], Flag, _ ->
                  [ if is_present a.id then "true" else "false" ]
              | [], _, Some d -> [ d ]
              | vs, _, _ -> vs
            in
            List.iter
              (fun (trigger, r) ->
                if List.mem trigger effective_values then visit [] r)
              a.requires_if)
        available;
      !ordered
    in
    (* Clap waives a requirement when a present arg conflicts
       with the required arg (review --title T prompt: title
       requires commit, prompt conflicts commit, no error;
       --title alone still reports --commit missing). *)
    let requirement_waived r =
      List.exists
        (fun p ->
          p <> r
          && (List.mem r (conflicts_of p) || List.mem p (conflicts_of r)))
        present_all_ids
    in
    let missing_ordered =
      ordered_required
      |> List.filter (fun r ->
             not (requirement_met r) && not (requirement_waived r))
      |> List.map display_of_requirement
      |> dedup_displays
    in
    if !sub_result <> None then (
      if missing_ordered <> [] then
        raise_err
          (err_required ~inherited:inherited_globals
             ~usage_extra:
               (dedup_displays
                  (List.map display_of_requirement ordered_required
                  @ present_displays))
             cmd missing_ordered))
    else (
      let missing_pos =
        List.filter
          (fun q ->
            q.prequired && not (List.mem_assoc q.pid positional_values))
          cmd.positionals
      in
      let missing_unless =
        List.filter
          (fun a ->
            a.required_unless <> []
            && (not (local_present a.id))
            && not (List.exists local_present a.required_unless))
          cmd.args
      in
      let missing_groups =
        List.filter_map
          (fun (_, members, required, _) ->
            if required && not (List.exists member_present members)
            then Some (group_display members)
            else None)
          cmd.arg_groups
      in
      (* A lone missing requirement that is a member of a
         required group already satisfied by another member
         (mcp add --bearer-token-env-var TOK -- cmd requires
         url, group met by command) is clap's singular form
         naming the arg id with the root usage. *)
      let missing_ids =
        List.filter
          (fun r -> not (requirement_met r) && not (requirement_waived r))
          ordered_required
      in
      (match missing_ids with
      | [ r ]
        when missing_pos = [] && missing_unless = []
             && missing_groups = []
             && List.exists
                  (fun (_, members, required, _) ->
                    required && List.mem r members
                    && List.exists
                         (fun m -> m <> r && member_present m)
                         members)
                  cmd.arg_groups ->
          raise_err
            (Error
               (Printf.sprintf
                  "error: the following required argument was not \
                   provided: %s\n\nUsage: codex [OPTIONS] [PROMPT]\n       \
                   codex [OPTIONS] <COMMAND> [ARGS]\n\nFor more \
                   information, try '--help'.\n"
                  r))
      | _ -> ());
      (* Group-form displays sort after plain missing displays
         within the gathered set (mcp add --oauth-client-secret
         s: --oauth-client-id before <COMMAND|--url <URL>>). *)
      let is_group_display d =
        List.exists
          (fun (_, members, required, _) ->
            required && group_display members = d)
          cmd.arg_groups
      in
      let missing_ordered =
        List.filter (fun d -> not (is_group_display d)) missing_ordered
        @ List.filter is_group_display missing_ordered
      in
      let missing_displays =
        dedup_displays
          (missing_ordered @ missing_groups
          @ List.map arg_display missing_unless
          @ List.map positional_usage missing_pos)
      in
      if missing_displays <> [] then
        raise_err
          (err_required ~inherited:inherited_globals
             ~usage_extra:
               (dedup_displays
                  (List.map display_of_requirement ordered_required
                  @ List.map display_of_present_id present_all_ids))
             cmd missing_displays);
      (* ArgGroup non-multiple validation: two distinct members
         present is a conflict. *)
      let display_of_id id =
        match List.find_opt (fun a -> a.id = id) available with
        | Some a -> arg_display a
        | None -> (
            match List.find_opt (fun p -> p.pid = id) cmd.positionals with
            | Some p -> positional_usage p
            | None -> id)
      in
      List.iter
        (fun (_name, members, _required, multiple) ->
          let present = List.filter member_present members in
          if (not multiple) && List.length present > 1 then
            raise_err
              (Error
                 (Printf.sprintf
                    "error: the argument '%s' cannot be used with '%s'%s"
                    (display_of_id (List.nth present 1))
                    (display_of_id (List.hd present))
                    (error_footer ~inherited:inherited_globals cmd))))
        cmd.arg_groups;
      if cmd.subcommand_required && cmd.subcommands <> [] then
        (* clap derive required subcommand: bare group prints short
           help to stderr, exit 2 (arg_required_else_help); with
           local args it is the requires-a-subcommand error naming
           the subcommands (help included, hidden excluded). *)
        if local_arg_count = 0 then
          raise_err
            (Error
               (render_help
                  ~globals:(List.filter (fun a -> a.global_) available)
                  cmd))
        else
          raise_err
            (Error
               (Printf.sprintf
                  "error: '%s' requires a subcommand but one was not \
                   provided\n  [subcommands: %s]%s"
                  cmd.bin_path
                  (String.concat ", "
                     (List.map (fun c -> c.name)
                        (List.filter (fun c -> not c.hidden) cmd.subcommands)
                     @ [ "help" ]))
                  (error_footer ~inherited:inherited_globals cmd))));
    {
      command_path = final_path;
      occurrences;
      positional_values;
    }
  in
  try Parsed (parse_cmd root [] [] [ root.name ] argv)
  with Clap_error o -> o
