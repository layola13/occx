(* Shell completion generation (OCCX-011), full-tree.

   Upstream: `codex completion [SHELL]` in codex-rs/cli/src/main.rs
   calls clap_complete::generate(shell, &mut MultitoolCli::command(),
   "codex", &mut io::stdout()) with Shell defaulting to bash;
   possible values bash/elvish/fish/powershell/zsh.

   This module re-implements the clap_complete 4 generators for all
   five shells over the spec tables in codex_cli_spec.ml, following
   the generator shapes captured from the oracle binary
   (codex-cli 0.164.0-alpha.9, occx/fixtures/golden/oracle/):
   - the whole command tree is expanded, including hidden commands
     and hidden args (clap_complete does not filter either), visible
     aliases, the synthetic `help` subcommand tree clap builds for
     every command with subcommands, and global args propagated to
     every descendant;
   - bash/zsh walk the canonical tree (aliases are transitions /
     dispatch names only), elvish/fish/powershell duplicate the
     subtree under each alias, as upstream;
   - descriptions are clap's long help first paragraph (falling back
     to short help), flattened to one line, trailing period stripped;
   - value actions follow clap_complete: possible values, DirPath
     (add-dir), PathBuf-typed args (value_name FILE/DIR/PATH/*_FILE)
     as file completion, everything else default.

   Remaining byte differences vs the oracle are version skew (the
   oracle predates source baseline 52baeae: apply/cloud/stdio-to-uds
   vs git-credential/migrate-nfs-db, -c/--enable/--disable wording,
   newer flags); both are registered in
   occx/conformance/oracle_known_diffs.txt (completion cases).  The spec
   is never rolled back to the older binary (CONTRACT.md section 7).

   Argument ordering (clap_complete semantics, modelled in [expand]
   + [ordered_args]): a command's effective args are its own args in
   spec declaration order (which mirrors the upstream derive flatten
   order), followed by inherited global args propagated top-down --
   nearer ancestors before the root -- deduplicated by id keeping
   the first (own args shadow inherited ones), then the synthetic
   --help and, when the command carries a version flag, --version.
   Upstream [mut_arg] reinsertion moves the mutated args to the end
   of their flatten group (tui mark_tui_args: bypass then
   auto_review after add-dir on root/resume/fork; exec
   mark_exec_global_args: model, bypass, bypass_hook_trust,
   worktree after add-dir on exec), which [expand] applies by path.
   The zsh/fish/elvish/powershell generators then emit value-taking
   args before flags (stable partition, [ordered_args]); bash opts
   keep declaration order and its case arms are the value args in
   that order.  Bash emits shorts before longs, then positionals,
   then subcommands, with sorted transitions; zsh emits options,
   positional specs, then the subcommand state; fish/elvish/
   powershell emit options (long and each visible alias) then
   subcommand entries, duplicating alias subtrees (powershell
   subcommands are ParameterValue).  Byte identity against the
   older oracle remains version-skew registered, never rolled back.

   Reuse note (ococ): generation-from-tables follows the static-script
   mechanism of ococ lib/completions.ml; the generator shapes and
   content are clap_complete/codex's. *)

open Codex_clap

type shell = Bash | Elvish | Fish | Powershell | Zsh

let shell_of_string = function
  | "bash" -> Some Bash
  | "elvish" -> Some Elvish
  | "fish" -> Some Fish
  | "powershell" -> Some Powershell
  | "zsh" -> Some Zsh
  | _ -> None

let shell_name = function
  | Bash -> "bash"
  | Elvish -> "elvish"
  | Fish -> "fish"
  | Powershell -> "powershell"
  | Zsh -> "zsh"

(* ---------- shared tree expansion ---------- *)

let help_about = "Print this message or the help of the given subcommand(s)"
let help_flag_help = "Print help (see more with '--help')"
let version_flag_help = "Print version"

let synthetic_arg ~id ~long ~short ~help =
  arg ~id ~kind:Flag ~long ~short ~help ()

let help_arg =
  synthetic_arg ~id:"help" ~long:"help" ~short:'h' ~help:help_flag_help

let version_arg =
  synthetic_arg ~id:"version" ~long:"version" ~short:'V'
    ~help:version_flag_help

(* One expanded node.  [args] is the effective argument list: own args,
   inherited globals not shadowed by id, then --help / --version.
   [subs] includes the synthetic help node last when the command has
   declared subcommands.  Help nodes/copies carry no args. *)
type node = {
  cmd : command;
  path : string list; (* canonical, root first: ["codex"; "exec"] *)
  args : arg list;
  subs : node list;
  is_help : bool;
}

let dedup_args args =
  let seen = Hashtbl.create 32 in
  List.filter
    (fun (a : arg) ->
      if Hashtbl.mem seen a.id then false
      else (
        Hashtbl.add seen a.id ();
        true))
    args

let rec help_copy path (cmd : command) =
  {
    cmd;
    path;
    args = [];
    subs =
      List.map
        (fun sub -> help_copy (path @ [ sub.name ]) sub)
        cmd.subcommands;
    is_help = true;
  }

let help_node path (cmd : command) =
  let help_cmd =
    command ~name:"help" ~bin_path:(cmd.bin_path ^ " help")
      ~about:help_about ()
  in
  {
    cmd = help_cmd;
    path = path @ [ "help" ];
    args = [];
    subs =
      List.map
        (fun sub -> help_copy (path @ [ "help"; sub.name ]) sub)
        cmd.subcommands
      @ [
          {
            cmd = help_cmd;
            path = path @ [ "help"; "help" ];
            args = [];
            subs = [];
            is_help = true;
          };
        ];
    is_help = true;
  }

(* clap arg ordering: own declaration order, then inherited globals
   (nearer ancestor first), dedup by id keeping first, then --help,
   then --version. *)
let clap_effective_args ~own ~inherited ~version_flag =
  dedup_args (own @ inherited)
  @ [ help_arg ]
  @ if version_flag then [ version_arg ] else []

let clap_child_inherited ~own_globals ~inherited =
  dedup_args (own_globals @ inherited)

(* clap mut_arg removes and reinserts the arg, so mutated args land
   at the end of the flatten group they were mutated in (here: just
   after add-dir, the last SharedCliOptions field), in mut order. *)
let mut_moved_args path args =
  let move_ids =
    match path with
    | [ "codex" ] | [ "codex"; "resume" ] | [ "codex"; "fork" ] ->
        [ "dangerously_bypass_approvals_and_sandbox"; "auto_review" ]
    | [ "codex"; "exec" ] ->
        [
          "model";
          "dangerously_bypass_approvals_and_sandbox";
          "bypass_hook_trust";
          "worktree";
        ]
    | _ -> []
  in
  match path with
  | [ "codex"; "exec"; ("resume" | "fork" | "review") ] ->
      (* defer(hide_worktree) mut_arg reinserts the inherited
         worktree after bypass_hook_trust. *)
      let worktree, rest =
        List.partition (fun (a : arg) -> a.id = "worktree") args
      in
      let rec insert = function
        | [] -> worktree
        | (a : arg) :: tl when a.id = "bypass_hook_trust" ->
            a :: (worktree @ tl)
        | a :: tl -> a :: insert tl
      in
      insert rest
  | _ -> (
      match move_ids with
      | [] -> args
  | _ ->
      let moved =
        List.filter_map
          (fun id -> List.find_opt (fun (a : arg) -> a.id = id) args)
          move_ids
      in
      let rest =
        List.filter (fun (a : arg) -> not (List.mem a.id move_ids)) args
      in
      let rec insert = function
        | [] -> moved
        | (a : arg) :: tl when a.id = "add_dir" -> a :: (moved @ tl)
        | a :: tl -> a :: insert tl
      in
      insert rest)

let expand root =
  let rec go path inherited (cmd : command) =
    let own_globals = List.filter (fun (a : arg) -> a.global_) cmd.args in
    let effective =
      mut_moved_args path
        (clap_effective_args ~own:cmd.args ~inherited
           ~version_flag:cmd.version_flag)
    in
    let child_inherited =
      clap_child_inherited ~own_globals ~inherited
    in
    let subs =
      List.map
        (fun sub -> go (path @ [ sub.name ]) child_inherited sub)
        cmd.subcommands
    in
    let subs =
      if cmd.subcommands = [] then subs else subs @ [ help_node path cmd ]
    in
    { cmd; path; args = effective; subs; is_help = false }
  in
  go [ root.name ] [] root

(* Canonical DFS, declaration order (elvish/fish/powershell order and
   the base order bash/zsh sort from). *)
let rec flatten node = node :: List.concat_map flatten node.subs

(* Alias-expanded DFS: a command with a visible alias appears again
   under the alias path with its whole subtree (clap_complete
   elvish/fish/powershell behaviour).  Returns (path, node) pairs. *)
let flatten_alias_expanded root_node =
  let rec go path node =
    (path, node)
    :: List.concat_map
         (fun sub ->
           let names =
             sub.cmd.name :: Option.to_list sub.cmd.alias
           in
           List.concat_map (fun name -> go (path @ [ name ]) sub) names)
         node.subs
  in
  go root_node.path root_node

(* ---------- description text ---------- *)

let strip_trailing_period s =
  let n = String.length s in
  if n > 1 && s.[n - 1] = '.' && s.[n - 2] <> '.' then String.sub s 0 (n - 1)
  else s

let first_paragraph s =
  let n = String.length s in
  let rec find i =
    if i + 1 >= n then None
    else if s.[i] = '\n' && s.[i + 1] = '\n' then Some i
    else find (i + 1)
  in
  match find 0 with Some i -> String.sub s 0 i | None -> s

let flatten_ws s =
  let buf = Buffer.create (String.length s) in
  let last_space = ref true in
  String.iter
    (fun c ->
      if c = '\n' || c = '\r' || c = '\t' then (
        if not !last_space then Buffer.add_char buf ' ';
        last_space := true)
      else (
        Buffer.add_char buf c;
        last_space := c = ' '))
    s;
  let out = Buffer.contents buf in
  let n = String.length out in
  if n > 0 && out.[n - 1] = ' ' then String.sub out 0 (n - 1) else out

(* clap_complete description for an arg: long help (first paragraph)
   else short help, one line, trailing period stripped. *)
let arg_desc (a : arg) =
  let text = match a.long_help with Some lh -> lh | None -> a.help in
  strip_trailing_period (flatten_ws (first_paragraph text))

let positional_desc (p : positional) =
  let text = match p.plong_help with Some lh -> lh | None -> p.phelp in
  strip_trailing_period (flatten_ws (first_paragraph text))

let about_desc (cmd : command) =
  strip_trailing_period (flatten_ws (first_paragraph cmd.about))

let takes_value (a : arg) = a.kind <> Flag

(* clap_complete zsh/fish/elvish/powershell generators iterate
   value-taking args first, then flags (stable within each class);
   inherited globals keep their appended position inside the class. *)
let ordered_args node =
  List.filter takes_value node.args
  @ List.filter (fun a -> not (takes_value a)) node.args

let value_name_of (a : arg) =
  match a.value_name with
  | Some vn -> vn
  | None -> String.uppercase_ascii a.id

(* PathBuf-typed upstream fields surface as FILE/DIR/PATH value names
   and get clap's AnyPath hint; explicit hints in the spec win. *)
let hint_of_arg (a : arg) =
  match a.value_hint with
  | Hint_unknown -> (
      match a.value_name with
      | Some ("FILE" | "DIR" | "PATH") -> Hint_any_path
      | Some vn
        when String.length vn > 5
             && String.sub vn (String.length vn - 5) 5 = "_FILE" ->
          Hint_any_path
      | _ -> Hint_unknown)
  | hint -> hint

let hint_of_positional (p : positional) =
  match p.pvalue_hint with
  | Hint_unknown -> (
      match p.pvalue_name with
      | "FILE" | "DIR" | "PATH" -> Hint_any_path
      | _ -> Hint_unknown)
  | hint -> hint

let subcommand_entries node =
  List.concat_map
    (fun sub ->
      (sub.cmd.name, sub) :: List.map (fun alias -> (alias, sub)) (Option.to_list sub.cmd.alias))
    node.subs

(* ---------- bash (clap_complete::shells::Bash) ---------- *)

let bash_name path =
  (* clap_complete replaces '-' with "__" in each segment *)
  let buf = Buffer.create 64 in
  List.iteri
    (fun i part ->
      if i > 0 then Buffer.add_string buf "__";
      String.iter
        (fun c ->
          if c = '-' then Buffer.add_string buf "__"
          else Buffer.add_char buf c)
        part)
    path;
  Buffer.contents buf

let bash_opts node =
  let shorts =
    List.filter_map
      (fun (a : arg) -> Option.map (fun c -> "-" ^ String.make 1 c) a.short)
      node.args
  in
  let longs =
    List.concat_map
      (fun (a : arg) ->
        Option.to_list (Option.map (fun l -> "--" ^ l) a.long)
        @ List.map (fun l -> "--" ^ l) a.visible_aliases)
      node.args
  in
  let positionals =
    if node.is_help then []
    else
      List.concat_map
        (fun (p : positional) ->
          match p.ppossible_values with
          | _ :: _ -> p.ppossible_values
          | [] ->
              let rendered =
                if p.prequired then "<" ^ p.pvalue_name ^ ">"
                else "[" ^ p.pvalue_name ^ "]"
              in
              [ rendered ^ if p.ptrailing_var_arg then "..." else "" ])
        node.cmd.positionals
  in
  let subs = List.map fst (subcommand_entries node) in
  String.concat " " (shorts @ longs @ positionals @ subs)

let generate_bash root =
  let root_node = expand root in
  let nodes = flatten root_node in
  (* clap_complete bash sorts subcommands for transitions and cases *)
  let sorted_nodes =
    List.sort (fun a b -> compare a.path b.path) nodes
  in
  let buf = Buffer.create 262144 in
  let add s = Buffer.add_string buf s in
  add "_codex() {\n";
  add "    local i cur prev opts cmd\n";
  add "    COMPREPLY=()\n";
  add "    if [[ \"${BASH_VERSINFO[0]}\" -ge 4 ]]; then\n";
  add "        cur=\"$2\"\n";
  add "    else\n";
  add "        cur=\"${COMP_WORDS[COMP_CWORD]}\"\n";
  add "    fi\n";
  add "    prev=\"$3\"\n";
  add "    cmd=\"\"\n";
  add "    opts=\"\"\n\n";
  add "    for i in \"${COMP_WORDS[@]:0:COMP_CWORD}\"\n";
  add "    do\n";
  add "        case \"${cmd},${i}\" in\n";
  add "            \",$1\")\n";
  add "                cmd=\"codex\"\n";
  add "                ;;\n";
  (* transitions sorted by (parent bash name, word) *)
  let transitions =
    List.concat_map
      (fun node ->
        List.map
          (fun (word, sub) -> (bash_name node.path, word, bash_name sub.path))
          (subcommand_entries node))
      nodes
    |> List.sort compare
  in
  List.iter
    (fun (parent, word, target) ->
      add (Printf.sprintf "            %s,%s)\n" parent word);
      add (Printf.sprintf "                cmd=\"%s\"\n" target);
      add "                ;;\n")
    transitions;
  add "            *)\n";
  add "                ;;\n";
  add "        esac\n";
  add "    done\n\n";
  add "    case \"${cmd}\" in\n";
  List.iter
    (fun node ->
      add (Printf.sprintf "        %s)\n" (bash_name node.path));
      add (Printf.sprintf "            opts=\"%s\"\n" (bash_opts node));
      add
        (Printf.sprintf
           "            if [[ ${cur} == -* || ${COMP_CWORD} -eq %d ]] ; then\n"
           (List.length node.path));
      add "                COMPREPLY=( $(compgen -W \"${opts}\" -- \"${cur}\") )\n";
      add "                return 0\n";
      add "            fi\n";
      add "            case \"${prev}\" in\n";
      List.iter
        (fun (a : arg) ->
          if takes_value a then
            let words =
              Option.to_list (Option.map (fun l -> "--" ^ l) a.long)
              @ Option.to_list
                  (Option.map (fun c -> "-" ^ String.make 1 c) a.short)
            in
            List.iter
              (fun word ->
                add (Printf.sprintf "                %s)\n" word);
                (match a.possible_values with
                | _ :: _ ->
                    add
                      (Printf.sprintf
                         "                    COMPREPLY=($(compgen -W \"%s\" -- \"${cur}\"))\n"
                         (String.concat " " a.possible_values))
                | [] -> (
                    match hint_of_arg a with
                    | Hint_dir_path ->
                        add "                    COMPREPLY=()\n";
                        add
                          "                    if [[ \"${BASH_VERSINFO[0]}\" -ge 4 ]]; then\n";
                        add "                        compopt -o plusdirs\n";
                        add "                    fi\n"
                    | _ ->
                        add
                          "                    COMPREPLY=($(compgen -f \"${cur}\"))\n"));
                add "                    return 0\n";
                add "                    ;;\n")
              words)
        node.args;
      add "                *)\n";
      add "                    COMPREPLY=()\n";
      add "                    ;;\n";
      add "            esac\n";
      add "            COMPREPLY=( $(compgen -W \"${opts}\" -- \"${cur}\") )\n";
      add "            return 0\n";
      add "            ;;\n")
    sorted_nodes;
  add "    esac\n";
  add "}\n\n";
  add
    "if [[ \"${BASH_VERSINFO[0]}\" -eq 4 && \"${BASH_VERSINFO[1]}\" -ge 4 || \"${BASH_VERSINFO[0]}\" -gt 4 ]]; then\n";
  add "    complete -F _codex -o nosort -o bashdefault -o default codex\n";
  add "else\n";
  add "    complete -F _codex -o bashdefault -o default codex\n";
  add "fi\n";
  Buffer.contents buf

(* ---------- zsh (clap_complete::shells::Zsh) ---------- *)

let zsh_escape_desc s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '\'' -> Buffer.add_string buf "'\\''"
      | '`' | '$' | ':' | '[' | ']' ->
          Buffer.add_char buf '\\';
          Buffer.add_char buf c
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let zsh_action_of_values values value_help =
  match values with
  | [] -> "_default"
  | _ ->
      if List.exists (fun v -> List.mem_assoc v value_help) values then
        "(("
        ^ String.concat "\n"
            (List.map
               (fun v ->
                 v ^ "\\:\""
                 ^ (match List.assoc_opt v value_help with
                    | Some h -> h
                    | None -> "")
                 ^ "\"")
               values)
        ^ "))"
      else "(" ^ String.concat " " values ^ ")"

let zsh_arg_action (a : arg) =
  match a.possible_values with
  | _ :: _ -> zsh_action_of_values a.possible_values a.possible_value_help
  | [] -> (
      match hint_of_arg a with
      | Hint_dir_path -> "_files -/"
      | Hint_any_path | Hint_file_path -> "_files"
      | Hint_other -> ""
      | Hint_unknown -> "_default")

let zsh_exclusions node (a : arg) =
  let conflict_ids =
    List.filter_map
      (fun (other : arg) ->
        if other.id = a.id then None
        else if List.mem other.id a.conflicts_with then Some other
        else None)
      node.args
  in
  match conflict_ids with
  | [] -> ""
  | others ->
      "("
      ^ String.concat " "
          (List.concat_map
             (fun (o : arg) ->
               Option.to_list
                 (Option.map (fun c -> "-" ^ String.make 1 c) o.short)
               @ Option.to_list (Option.map (fun l -> "--" ^ l) o.long))
             others)
      ^ ")"

let zsh_arg_specs node =
  List.concat_map
    (fun (a : arg) ->
      let repeat =
        match a.kind with Append | Multi | Fixed_values _ -> "*" | Flag | Value -> ""
      in
      let excl = zsh_exclusions node a in
      let desc = zsh_escape_desc (arg_desc a) in
      let suffix =
        if takes_value a then
          Printf.sprintf "[%s]:%s:%s" desc (value_name_of a)
            (zsh_arg_action a)
        else Printf.sprintf "[%s]" desc
      in
      let short_spec =
        Option.to_list
          (Option.map
             (fun c ->
               Printf.sprintf "'%s%s-%c%s%s'" repeat excl c
                 (if takes_value a then "+" else "")
                 suffix)
             a.short)
      in
      let long_specs =
        List.map
          (fun l ->
            Printf.sprintf "'%s%s--%s%s%s'" repeat excl l
              (if takes_value a then "=" else "")
              suffix)
          (Option.to_list a.long @ a.visible_aliases)
      in
      short_spec @ long_specs)
    (ordered_args node)

let zsh_positional_specs node =
  if node.is_help then []
  else
    List.map
      (fun (p : positional) ->
        let action =
          match p.ppossible_values with
          | _ :: _ -> zsh_action_of_values p.ppossible_values []
          | [] -> (
              match hint_of_positional p with
              | Hint_dir_path -> "_files -/"
              | Hint_any_path | Hint_file_path -> "_files"
              | Hint_other -> ""
              | Hint_unknown -> "_default")
        in
        Printf.sprintf "'%s%s -- %s:%s'"
          (if p.prequired then ":" else "::")
          p.pid
          (zsh_escape_desc (positional_desc p))
          action)
      node.cmd.positionals

let zsh_commands_name path = "_" ^ String.concat "__" path ^ "_commands"

let generate_zsh root =
  let root_node = expand root in
  let buf = Buffer.create 262144 in
  let add s = Buffer.add_string buf s in
  add "#compdef codex\n\n";
  add "autoload -U is-at-least\n\n";
  add "_codex() {\n";
  add "    typeset -A opt_args\n";
  add "    typeset -a _arguments_options\n";
  add "    local ret=1\n\n";
  add "    if is-at-least 5.2; then\n";
  add "        _arguments_options=(-s -S -C)\n";
  add "    else\n";
  add "        _arguments_options=(-s -C)\n";
  add "    fi\n\n";
  add "    local context curcontext=\"$curcontext\" state line\n";
  let rec gen path node =
    add "    _arguments \"${_arguments_options[@]}\" : \\\n";
    let specs = zsh_arg_specs node @ zsh_positional_specs node in
    List.iter (fun spec -> add spec; add " \\\n") specs;
    (match node.subs with
    | [] -> ()
    | _ ->
        add (Printf.sprintf "\":: :%s\" \\\n" (zsh_commands_name path));
        let state =
          if path = [ "codex" ] then "codex-cli"
          else List.hd (List.rev path)
        in
        add (Printf.sprintf "\"*::: :->%s\" \\\n" state));
    add "&& ret=0\n";
    match node.subs with
    | [] -> ()
    | subs ->
        let state =
          if path = [ "codex" ] then "codex-cli"
          else List.hd (List.rev path)
        in
        let line_idx =
          1
          + if node.is_help then 0 else List.length node.cmd.positionals
        in
        if path <> [ "codex" ] then add "\n";
        add "    case $state in\n";
        add (Printf.sprintf "    (%s)\n" state);
        add
          (Printf.sprintf "        words=($line[%d] \"${words[@]}\")\n"
             line_idx);
        add "        (( CURRENT += 1 ))\n";
        add
          (Printf.sprintf
             "        curcontext=\"${curcontext%%:*:*}:%s-command-$line[%d]:\"\n"
             (String.concat "-" path) line_idx);
        add (Printf.sprintf "        case $line[%d] in\n" line_idx);
        List.iter
          (fun sub ->
            List.iter
              (fun name ->
                add (Printf.sprintf "            (%s)\n" name);
                gen (path @ [ name ]) sub;
                add ";;\n")
              (sub.cmd.name :: Option.to_list sub.cmd.alias))
          subs;
        add "        esac\n";
        add "    ;;\n";
        add "esac\n"
  in
  gen [ "codex" ] root_node;
  add "}\n";
  (* _commands helpers, sorted by function name as upstream *)
  let nodes = flatten root_node in
  let helpers =
    List.sort (fun a b -> compare a.path b.path) nodes
  in
  List.iter
    (fun node ->
      let fname = zsh_commands_name node.path in
      (* root helper is _codex_commands, not _codex__commands *)
      let fname =
        if node.path = [ "codex" ] then "_codex_commands" else fname
      in
      add (Printf.sprintf "(( $+functions[%s] )) ||\n" fname);
      add (Printf.sprintf "%s() {\n" fname);
      (match node.subs with
      | [] -> add "    local commands; commands=()\n"
      | subs ->
          add "    local commands; commands=(\n";
          List.iter
            (fun sub ->
              List.iter
                (fun name ->
                  add
                    (Printf.sprintf "'%s:%s' \\\n" name
                       (zsh_escape_desc (about_desc sub.cmd))))
                (sub.cmd.name :: Option.to_list sub.cmd.alias))
            subs;
          add "    )\n");
      add
        (Printf.sprintf "    _describe -t commands '%s commands' commands \"$@\"\n"
           (String.concat " " node.path));
      add "}\n")
    helpers;
  add "\nif [ \"$funcstack[1]\" = \"_codex\" ]; then\n";
  add "    _codex \"$@\"\n";
  add "else\n";
  add "    compdef _codex codex\n";
  add "fi\n";
  Buffer.contents buf

(* ---------- fish (clap_complete::shells::Fish) ---------- *)

let fish_escape s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '\'' -> Buffer.add_string buf "\\'"
      | '\\' -> Buffer.add_string buf "\\\\"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let fish_condition path node =
  match path with
  | [ "codex" ] -> "__fish_codex_needs_command"
  | _ :: rest ->
      let base =
        Printf.sprintf "__fish_codex_using_subcommand %s" (List.hd rest)
      in
      let seen =
        List.tl rest
        |> List.map (fun part ->
               Printf.sprintf "; and __fish_seen_subcommand_from %s" part)
        |> String.concat ""
      in
      let not_seen =
        match node.subs with
        | [] -> ""
        | subs ->
            Printf.sprintf "; and not __fish_seen_subcommand_from %s"
              (String.concat " " (List.map (fun s -> s.cmd.name) subs))
      in
      base ^ seen ^ not_seen
  | [] -> "__fish_codex_needs_command"

let generate_fish root =
  let root_node = expand root in
  let buf = Buffer.create 262144 in
  let add s = Buffer.add_string buf s in
  add
    "# Print an optspec for argparse to handle cmd's options that are independent of any subcommand.\n";
  add "function __fish_codex_global_optspecs\n";
  let optspecs =
    List.concat_map
      (fun (a : arg) ->
        let eq = if takes_value a then "=" else "" in
        match (a.short, a.long) with
        | Some c, Some l -> [ Printf.sprintf "%c/%s%s" c l eq ]
        | None, Some l -> [ l ^ eq ]
        | Some c, None -> [ String.make 1 c ^ eq ]
        | None, None -> [])
      root_node.args
  in
  add (Printf.sprintf "\tstring join \\n %s\n" (String.concat " " optspecs));
  add "end\n\n";
  add "function __fish_codex_needs_command\n";
  add "\t# Figure out if the current invocation already has a command.\n";
  add "\tset -l cmd (commandline -opc)\n";
  add "\tset -e cmd[1]\n";
  add "\targparse -s (__fish_codex_global_optspecs) -- $cmd 2>/dev/null\n";
  add "\tor return\n";
  add "\tif set -q argv[1]\n";
  add "\t\t# Also print the command, so this can be used to figure out what it is.\n";
  add "\t\techo $argv[1]\n";
  add "\t\treturn 1\n";
  add "\tend\n";
  add "\treturn 0\n";
  add "end\n\n";
  add "function __fish_codex_using_subcommand\n";
  add "\tset -l cmd (__fish_codex_needs_command)\n";
  add "\ttest -z \"$cmd\"\n";
  add "\tand return 1\n";
  add "\tcontains -- $cmd[1] $argv\n";
  add "end\n\n";
  List.iter
    (fun (path, node) ->
      let cond = fish_condition path node in
      List.iter
        (fun (a : arg) ->
          (* clap_complete fish: the long and each visible alias get
             their own complete line; the short rides the first. *)
          let longs = Option.to_list a.long @ a.visible_aliases in
          let longs = if longs = [] then [ None ] else List.map (fun l -> Some l) longs in
          List.iteri
            (fun idx long ->
              let desc = arg_desc a in
              let line = Buffer.create 256 in
              Buffer.add_string line
                (Printf.sprintf "complete -c codex -n \"%s\"" cond);
              (match a.short with
              | Some c when idx = 0 ->
                  Buffer.add_string line (Printf.sprintf " -s %c" c)
              | _ -> ());
              (match long with
              | Some l -> Buffer.add_string line (Printf.sprintf " -l %s" l)
              | None -> ());
              if desc <> "" then
                Buffer.add_string line
                  (Printf.sprintf " -d '%s'" (fish_escape desc));
              if takes_value a then (
                Buffer.add_string line " -r";
                match a.possible_values with
                | _ :: _ ->
                    Buffer.add_string line " -f -a \"";
                    Buffer.add_string line
                      (String.concat "\n"
                         (List.map
                            (fun v ->
                              v ^ "\\t'"
                              ^ fish_escape
                                  (Option.value
                                     (List.assoc_opt v a.possible_value_help)
                                     ~default:"")
                              ^ "'")
                            a.possible_values));
                    Buffer.add_char line '"'
                | [] -> (
                    match hint_of_arg a with
                    | Hint_dir_path ->
                        Buffer.add_string line
                          " -f -a \"(__fish_complete_directories)\""
                    | Hint_any_path | Hint_file_path ->
                        Buffer.add_string line " -F"
                    | Hint_other | Hint_unknown -> ()));
              Buffer.add_char line '\n';
              add (Buffer.contents line))
            longs)
        (ordered_args node);
      List.iter
        (fun (name, sub) ->
          let desc = about_desc sub.cmd in
          (* clap_complete fish: -f (no file completion) on
             subcommand lines only when the parent takes no
             positional value; a parent with a positional
             (root/exec PROMPT, sandbox COMMAND) omits it. *)
          let no_files =
            if node.cmd.positionals = [] then " -f" else ""
          in
          add
            (Printf.sprintf "complete -c codex -n \"%s\"%s -a \"%s\"%s\n"
               cond no_files name
               (if desc = "" then ""
                else Printf.sprintf " -d '%s'" (fish_escape desc))))
        (subcommand_entries node))
    (flatten_alias_expanded root_node);
  Buffer.contents buf

(* ---------- elvish (clap_complete::shells::Elvish) ---------- *)

let elvish_escape s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '\'' -> Buffer.add_string buf "''"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let generate_elvish root =
  let root_node = expand root in
  let buf = Buffer.create 262144 in
  let add s = Buffer.add_string buf s in
  add "\nuse builtin;\nuse str;\n\n";
  add "set edit:completion:arg-completer[codex] = {|@words|\n";
  add "    fn spaces {|n|\n";
  add "        builtin:repeat $n ' ' | str:join ''\n";
  add "    }\n";
  add "    fn cand {|text desc|\n";
  add
    "        edit:complex-candidate $text &display=$text' '(spaces (- 14 (wcswidth $text)))$desc\n";
  add "    }\n";
  add "    var command = 'codex'\n";
  add "    for word $words[1..-1] {\n";
  add "        if (str:has-prefix $word '-') {\n";
  add "            break\n";
  add "        }\n";
  add "        set command = $command';'$word\n";
  add "    }\n";
  add "    var completions = [\n";
  List.iter
    (fun (path, node) ->
      add (Printf.sprintf "        &'%s'= {\n" (String.concat ";" path));
      List.iter
        (fun (a : arg) ->
          let desc = elvish_escape (arg_desc a) in
          (match a.short with
          | Some c ->
              add (Printf.sprintf "            cand -%c '%s'\n" c desc)
          | None -> ());
          List.iter
            (fun l -> add (Printf.sprintf "            cand --%s '%s'\n" l desc))
            (Option.to_list a.long @ a.visible_aliases))
        (ordered_args node);
      List.iter
        (fun (name, sub) ->
          add
            (Printf.sprintf "            cand %s '%s'\n" name
               (elvish_escape (about_desc sub.cmd))))
        (subcommand_entries node);
      add "        }\n")
    (flatten_alias_expanded root_node);
  add "    ]\n";
  add "    $completions[$command]\n";
  add "}\n";
  Buffer.contents buf

(* ---------- powershell (clap_complete::shells::PowerShell) ---------- *)

let powershell_escape s =
  let buf = Buffer.create (String.length s + 8) in
  String.iter
    (fun c ->
      match c with
      | '\'' -> Buffer.add_string buf "''"
      | c -> Buffer.add_char buf c)
    s;
  Buffer.contents buf

let generate_powershell root =
  let root_node = expand root in
  let buf = Buffer.create 262144 in
  let add s = Buffer.add_string buf s in
  add "\nusing namespace System.Management.Automation\n";
  add "using namespace System.Management.Automation.Language\n\n";
  add "Register-ArgumentCompleter -Native -CommandName 'codex' -ScriptBlock {\n";
  add "    param($wordToComplete, $commandAst, $cursorPosition)\n\n";
  add "    $commandElements = $commandAst.CommandElements\n";
  add "    $command = @(\n";
  add "        'codex'\n";
  add "        for ($i = 1; $i -lt $commandElements.Count; $i++) {\n";
  add "            $element = $commandElements[$i]\n";
  add "            if ($element -isnot [StringConstantExpressionAst] -or\n";
  add
    "                $element.StringConstantType -ne [StringConstantType]::BareWord -or\n";
  add "                $element.Value.StartsWith('-') -or\n";
  add "                $element.Value -eq $wordToComplete) {\n";
  add "                break\n";
  add "        }\n";
  add "        $element.Value\n";
  add "    }) -join ';'\n\n";
  add "    $completions = @(switch ($command) {\n";
  List.iter
    (fun (path, node) ->
      add (Printf.sprintf "        '%s' {\n" (String.concat ";" path));
      let emit ?(kind = "ParameterName") text desc =
        add
          (Printf.sprintf
             "            [CompletionResult]::new('%s', '%s', [CompletionResultType]::%s, '%s')\n"
             text text kind (powershell_escape desc))
      in
      List.iter
        (fun (a : arg) ->
          let desc = arg_desc a in
          (match a.short with
          | Some c -> emit ("-" ^ String.make 1 c) desc
          | None -> ());
          List.iter
            (fun l -> emit ("--" ^ l) desc)
            (Option.to_list a.long @ a.visible_aliases))
        (ordered_args node);
      List.iter
        (fun (name, sub) ->
          emit ~kind:"ParameterValue" name (about_desc sub.cmd))
        (subcommand_entries node);
      add "            break\n";
      add "        }\n")
    (flatten_alias_expanded root_node);
  add "    })\n\n";
  add "    $completions.Where{ $_.CompletionText -like \"$wordToComplete*\" } |\n";
  add "        Sort-Object -Property ListItemText\n";
  add "}\n";
  Buffer.contents buf

let generate shell root =
  match shell with
  | Bash -> Some (generate_bash root)
  | Zsh -> Some (generate_zsh root)
  | Fish -> Some (generate_fish root)
  | Elvish -> Some (generate_elvish root)
  | Powershell -> Some (generate_powershell root)
