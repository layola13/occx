(* Shell snapshot + guardian description/sender tail
   (sandbox side). Transcription only: nothing here spawns a
   shell, sources a snapshot, or runs a differential check.
   12h hard rule to 2026-12-24 07:36 CST.

   Upstream files (codex 52baeae) whose names no earlier sandbox
   module mentions: shell-command/src/shell_snapshot.rs (118),
   shell_snapshot_capture.rs (462), shell_snapshot_credentials.rs
   (358), shell_snapshot_exports.rs (81), shell_snapshot_render.rs
   (119), plus guardian-context/src/guardian_tool_descriptions.rs
   (55) and sender_user_messages.rs (32). The restore surface was
   registered in round 18 (Codex_windows_unified_exec_shell section 12);
   the full build_brokered_credential_exports body is transcribed
   here and supersedes that surface. shell_snapshot_literals.rs
   (715) stays with its earlier registration: the literal-word
   decoder enters prepare_snapshot_credentials as the injected
   [literal_words] callback, exactly the seam upstream uses
   (literals::literal_words), so no grammar is invented here.

   Reuse (iron rule, copy-style; occx does not link
   ocaml_opencode_lib): shell_type vocabulary and the zsh/bash
   startup scripts are re-expressed from
   Codex_windows_unified_exec_shell (round 18, itself shell_detect.rs +
   startup.rs); shlex try_quote shape carried from
   Codex_execpolicy.shlex_join (safe-char set, '\'' escape, NUL
   refusal added per shlex::try_quote). ococ checked: no shell
   snapshot / credential-virtualization equivalent exists
   (lib/tool_bash.ml carries opencode bash semantics, CONTRACT
   section 6). New-written: everything else in this file.
   Verbatim-copy registration: every shell script body below is
   copied 1:1 from upstream raw strings (posix ENV expansion
   helper, export capture scripts, capture templates, brokered
   restore fragments); values live only in code. *)

(* ---- 0. shared helpers ---- *)

type shell_type = Zsh | Bash | Sh | Power_shell | Cmd

let shell_type_of_tail = function
  | Codex_windows_unified_exec_shell.Zsh -> Zsh
  | Codex_windows_unified_exec_shell.Bash -> Bash
  | Codex_windows_unified_exec_shell.Sh -> Sh
  | Codex_windows_unified_exec_shell.Power_shell -> Power_shell
  | Codex_windows_unified_exec_shell.Cmd -> Cmd

let tail_of_shell_type = function
  | Zsh -> Codex_windows_unified_exec_shell.Zsh
  | Bash -> Codex_windows_unified_exec_shell.Bash
  | Sh -> Codex_windows_unified_exec_shell.Sh
  | Power_shell -> Codex_windows_unified_exec_shell.Power_shell
  | Cmd -> Codex_windows_unified_exec_shell.Cmd

let starts_with ~prefix s =
  String.length s >= String.length prefix
  && String.sub s 0 (String.length prefix) = prefix

let ends_with ~suffix s =
  String.length s >= String.length suffix
  && String.sub s (String.length s - String.length suffix)
       (String.length suffix)
     = suffix

let find_sub_from s sub start =
  let n = String.length s and m = String.length sub in
  if m = 0 then Some start
  else
    let rec go i =
      if i + m > n then None
      else if String.sub s i m = sub then Some i
      else go (i + 1)
    in
    go (max 0 start)

let contains_sub s sub = find_sub_from s sub 0 <> None

(* Rust str::replace: all non-overlapping occurrences, left to right. *)
let replace_all s ~from ~into =
  if from = "" then s
  else
    let buf = Buffer.create (String.length s) in
    let rec go i =
      match find_sub_from s from i with
      | None -> Buffer.add_substring buf s i (String.length s - i)
      | Some j ->
          Buffer.add_substring buf s i (j - i);
          Buffer.add_string buf into;
          go (j + String.length from)
    in
    go 0;
    Buffer.contents buf

let split_once s c =
  match String.index_opt s c with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + 1) (String.length s - i - 1) )

let trim_end s =
  let rec go i =
    if i = 0 then 0
    else
      match s.[i - 1] with
      | ' ' | '\t' | '\n' | '\r' -> go (i - 1)
      | _ -> i
  in
  String.sub s 0 (go (String.length s))

let is_ascii_alpha c = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')
let is_ascii_digit c = c >= '0' && c <= '9'

(* is_valid_shell_variable_name (restore.rs) and the identical
   byte rule in capture.rs / credentials.rs: first byte '_' or
   ASCII alpha, rest '_' or ASCII alphanumeric; empty refused. *)
let is_valid_shell_variable_name name =
  String.length name > 0
  && (name.[0] = '_' || is_ascii_alpha name.[0])
  &&
  let rec go i =
    i = String.length name
    || ((name.[i] = '_' || is_ascii_alpha name.[i] || is_ascii_digit name.[i])
        && go (i + 1))
  in
  go 1

(* String::from_utf8_lossy: each maximal invalid subpart
   becomes one U+FFFD (Unicode substitution policy), so a
   truncated sequence is one replacement, not one per byte. *)
let from_utf8_lossy s =
  let n = String.length s in
  let buf = Buffer.create n in
  let byte i = Char.code s.[i] in
  let cont i = i < n && byte i land 0xC0 = 0x80 in
  let replacement () = Buffer.add_string buf "\xEF\xBF\xBD" in
  let rec go i =
    if i < n then begin
      let b = byte i in
      if b < 0x80 then begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
      else
        (* (sequence length, second-byte range) per lead byte;
           the restricted ranges exclude overlong forms,
           surrogates and values above U+10FFFF. *)
        let spec =
          if b >= 0xC2 && b <= 0xDF then Some (2, 0x80, 0xBF)
          else if b = 0xE0 then Some (3, 0xA0, 0xBF)
          else if b >= 0xE1 && b <= 0xEC then Some (3, 0x80, 0xBF)
          else if b = 0xED then Some (3, 0x80, 0x9F)
          else if b >= 0xEE && b <= 0xEF then Some (3, 0x80, 0xBF)
          else if b = 0xF0 then Some (4, 0x90, 0xBF)
          else if b >= 0xF1 && b <= 0xF3 then Some (4, 0x80, 0xBF)
          else if b = 0xF4 then Some (4, 0x80, 0x8F)
          else None
        in
        match spec with
        | None ->
            replacement ();
            go (i + 1)
        | Some (len, lo, hi) ->
            if i + 1 >= n || byte (i + 1) < lo || byte (i + 1) > hi
            then begin
              replacement ();
              go (i + 1)
            end
            else if len = 2 then begin
              Buffer.add_substring buf s i 2;
              go (i + 2)
            end
            else if not (cont (i + 2)) then begin
              replacement ();
              go (i + 2)
            end
            else if len = 3 then begin
              Buffer.add_substring buf s i 3;
              go (i + 3)
            end
            else if not (cont (i + 3)) then begin
              replacement ();
              go (i + 3)
            end
            else begin
              Buffer.add_substring buf s i 4;
              go (i + 4)
            end
    end
  in
  go 0;
  Buffer.contents buf

let is_valid_utf8 s = from_utf8_lossy s = s

(* shlex::try_quote: NUL is the only error; empty is ''; a word of
   safe bytes passes through; anything else is single-quoted. *)
let shlex_try_quote s =
  if contains_sub s "\x00" then None
  else if s = "" then Some "''"
  else
    let safe c =
      is_ascii_alpha c || is_ascii_digit c
      || String.contains "_@%+=:,./-" c
    in
    let rec all_safe i =
      i = String.length s || (safe s.[i] && all_safe (i + 1))
    in
    if all_safe 0 then Some s
    else
      Some
        ("'"
        ^ replace_all s ~from:"'" ~into:"'\\''"
        ^ "'")

(* ---- 1. shell_snapshot.rs ---- *)

(* posix_env_path_expansion_function: verbatim. Only
   non-evaluating ENV path forms resolve (~/, ${PATH%%:*},
   ${VAR}, ${VAR:-default} with recursive default expansion,
   $VAR); anything else returns unchanged. printenv lookup
   preserves value vs status via the trailing '.' sentinel. *)
let posix_env_path_expansion_function = {rxx|__codex_snapshot_expand_env() (
  set +u
  __codex_snapshot_getenv() {
    # Preserve the value separately from lookup status and its formatting newline.
    __codex_env_expanded=$(
      if command -v printenv >/dev/null 2>&1; then
        printenv "$1"
      elif [ "$1" = PATH ]; then
        [ "${PATH+x}" = x ] && printf '%s\n' "$PATH"
      else
        command -p printenv "$1"
      fi && printf '.'
    ) || return 1
    __codex_env_expanded=${__codex_env_expanded%?}
    __codex_env_expanded=${__codex_env_expanded%?}
  }
  __codex_env_file=$1
  case "$__codex_env_file" in
    '~/'*) __codex_env_file="${HOME-}/${__codex_env_file#*/}" ;;
    '${PATH%%:*}') __codex_env_file="${PATH%%:*}" ;;
    '${PATH%%:*}/'*) __codex_env_file="${PATH%%:*}/${__codex_env_file#*/}" ;;
    '${'*)
      __codex_env_body=${__codex_env_file#\$\{}
      case "$__codex_env_body" in
        *\}*)
          __codex_env_name=${__codex_env_body%%\}*}
          __codex_env_suffix=${__codex_env_body#*\}}
          case "$__codex_env_name" in
            *:-*)
              __codex_env_default=${__codex_env_name#*:-}
              __codex_env_name=${__codex_env_name%%:-*}
              __codex_env_has_default=1
              ;;
            *) __codex_env_has_default= ;;
          esac
          case "$__codex_env_name" in
            ''|[0-9]*|*[!A-Za-z0-9_]*) ;;
            *)
              case "$__codex_env_suffix" in
                ''|/*)
                  if __codex_snapshot_getenv "$__codex_env_name" 2>/dev/null &&
                    { [ -n "$__codex_env_expanded" ] || [ -z "$__codex_env_has_default" ]; }; then
                    __codex_env_file="$__codex_env_expanded$__codex_env_suffix"
                  elif [ -n "$__codex_env_has_default" ]; then
                    __codex_env_default=$(__codex_snapshot_expand_env "$__codex_env_default")
                    __codex_env_file="$__codex_env_default$__codex_env_suffix"
                  fi
                  ;;
              esac
              ;;
          esac
          ;;
      esac
      ;;
    '$'*)
      __codex_env_name=${__codex_env_file%%/*}
      __codex_env_name=${__codex_env_name#\$}
      case "$__codex_env_name" in
        ''|[0-9]*|*[!A-Za-z0-9_]*) ;;
        *)
          if __codex_snapshot_getenv "$__codex_env_name" 2>/dev/null; then
            if [ "$__codex_env_file" = "\$$__codex_env_name" ]; then
              __codex_env_file=$__codex_env_expanded
            else
              __codex_env_file="$__codex_env_expanded/${__codex_env_file#*/}"
            fi
          fi
          ;;
      esac
      ;;
  esac
  printf '%s' "$__codex_env_file"
)|rxx}

type snapshot_startup = Interactive | Non_interactive

(* ---- 2. shell_snapshot_exports.rs ---- *)

(* script(shell_type): native export declarations + unset POSIX
   exports. Bash: compgen -e + declare -xp per valid name
   (PWD/OLDPWD skipped). Zsh: typeset +x, readonly skipped,
   export flag required, typeset -xp. Sh: export -p names with
   no value, confirmed unset-but-exported by re-export identity
   check, emitted as bare [export NAME]. PowerShell/Cmd: empty.
   RECORD_START/END become NUL-framed name/declaration records. *)
let exports_script = function
  | Bash ->
      replace_all
        (replace_all {rxx|(
  while IFS= read -r __codex_snapshot_export_name; do
    case "$__codex_snapshot_export_name" in
      ""|[0-9]*|*[!A-Za-z0-9_]*|PWD|OLDPWD) continue ;;
    esac
    RECORD_START
    declare -xp "$__codex_snapshot_export_name" 2>/dev/null || true
    RECORD_END
  done < <(compgen -e)
)
|rxx}
           ~from:"RECORD_START"
           ~into:"printf '%s\\0' \"$__codex_snapshot_export_name\"")
        ~from:"RECORD_END" ~into:"printf '\\0'"
  | Zsh ->
      replace_all
        (replace_all {rxx|(
  unsetopt rcquotes
  # Some Zsh builds do not include the zsh/parameter module.
  for __codex_snapshot_export_name in ${(f)"$(typeset +x)"}; do
    case "$__codex_snapshot_export_name" in
      ""|[0-9]*|*[!A-Za-z0-9_]*|PWD|OLDPWD) continue ;;
    esac
    case "${(tP)__codex_snapshot_export_name}" in
      *readonly*) continue ;;
      *export*) ;;
      *) continue ;;
    esac
    RECORD_START
    typeset -xp "$__codex_snapshot_export_name"
    RECORD_END
  done
)
|rxx}
           ~from:"RECORD_START"
           ~into:"printf '%s\\0' \"$__codex_snapshot_export_name\"")
        ~from:"RECORD_END" ~into:"printf '\\0'"
  | Sh ->
      replace_all
        (replace_all {rxx|if export -p >/dev/null 2>&1; then
export -p | __codex_snapshot_command awk '
/^(export|declare -x|typeset -x) [A-Za-z_][A-Za-z0-9_]*$/ {
  name=$0
  sub(/^(export|declare -x|typeset -x) /, "", name)
  if (name ~ /^(PWD|OLDPWD)$/) {
    next
  }
  if (!seen[name]++) {
    print name
  }
}' | while IFS= read -r __codex_snapshot_export_name; do
  # Only the validated identifier enters eval. Set values come from the bulk environment.
  if eval '[ "${'"$__codex_snapshot_export_name"'+x}" = x ]'; then
    continue
  fi
  # Only preserve an unset export if the native shell confirms it already exists.
  if (
    set +a
    set -- "$__codex_snapshot_export_name" "$(export -p)"
    export "$1"
    [ "$2" = "$(export -p)" ]
  ); then
    RECORD_START
    printf 'export %s\n' "$__codex_snapshot_export_name"
    RECORD_END
  fi
done
fi
|rxx}
           ~from:"RECORD_START"
           ~into:"printf '%s\\0' \"$__codex_snapshot_export_name\"")
        ~from:"RECORD_END" ~into:"printf '\\0'"
  | Power_shell | Cmd -> ""

(* ---- 3. shell_snapshot_capture.rs ---- *)

let snapshot_command_helper = {rxx|__codex_snapshot_command() {
  if command -v "$1" >/dev/null 2>&1; then
    "$@"
  else
    command -p "$@"
  fi
}|rxx}

let snapshot_environment_script = {rxx|if command -v env >/dev/null 2>&1; then
  "env" -0
else
  # Resolve the fallback separately: Bash's command -p changes the utility's PATH.
  "$(PATH="$(command -p getconf PATH)" command -v env)" -0
fi
|rxx}

type snapshot_capture_options = {
  startup : snapshot_startup;
  declarations : bool;
  environment : bool;
}

type replay = Replay_eval | Replay_source

(* capture_script replacement order is upstream order and is
   load-bearing: options/aliases markers, zsh alias quoting,
   exports, declaration environment, command helper, startup
   environment (only declarations && environment), environment
   last (so the startup block's inner SNAPSHOT_ENVIRONMENT
   placeholder is itself substituted). *)
let capture_script shell_type options replay =
  let template =
    match shell_type with
    | Zsh ->
        let startup =
          match options.startup with
          | Interactive ->
              Codex_windows_unified_exec_shell.shell_startup_script
                Codex_windows_unified_exec_shell.Zsh
          | Non_interactive -> ""
        in
        Some (startup ^ {rxx|print '# Snapshot file'
print '# Unset all aliases to avoid conflicts with functions'
print 'unalias -a 2>/dev/null || true'
print '# Functions'
functions
print ''
SNAPSHOT_OPTIONS_BEGIN
SNAPSHOT_COMMAND_HELPER
setopt_count=$(setopt | __codex_snapshot_command wc -l | __codex_snapshot_command tr -d ' ')
print "# setopts $setopt_count"
setopt | __codex_snapshot_command sed 's/^/setopt /'
print ''
printf '\0'
alias_count=$(\alias -L | __codex_snapshot_command wc -l | __codex_snapshot_command tr -d ' ')
print "# aliases $alias_count"
SNAPSHOT_ZSH_ALIASES
print ''
SNAPSHOT_ALIASES_END
printf '\0'
SNAPSHOT_EXPORTS
printf '\0'
SNAPSHOT_ENVIRONMENT
|rxx})
    | Bash ->
        let startup =
          match options.startup with
          | Interactive ->
              Codex_windows_unified_exec_shell.shell_startup_script
                Codex_windows_unified_exec_shell.Bash
          | Non_interactive -> ""
        in
        Some (startup ^ {rxx|echo '# Snapshot file'
echo '# Unset all aliases to avoid conflicts with functions'
echo 'unalias -a 2>/dev/null || true'
shopt -p || true
echo '# Functions'
declare -f
echo ''
SNAPSHOT_OPTIONS_BEGIN
SNAPSHOT_COMMAND_HELPER
bash_opts=$(set -o | __codex_snapshot_command awk '$2=="on"{print $1}')
bash_opt_count=$(printf '%s\n' "$bash_opts" | __codex_snapshot_command sed '/^$/d' | __codex_snapshot_command wc -l | __codex_snapshot_command tr -d ' ')
echo "# setopts $bash_opt_count"
if [ -n "$bash_opts" ]; then
  printf 'set -o %s\n' $bash_opts
fi
echo ''
printf '\0'
alias_count=$(\alias -p | __codex_snapshot_command wc -l | __codex_snapshot_command tr -d ' ')
echo "# aliases $alias_count"
\alias -p
echo ''
SNAPSHOT_ALIASES_END
printf '\0'
SNAPSHOT_EXPORTS
printf '\0'
SNAPSHOT_ENVIRONMENT
|rxx})
    | Sh ->
        let startup =
          match options.startup with
          | Interactive ->
              posix_env_path_expansion_function ^ "\n" ^ {rxx|if [ -n "${ENV-}" ]; then
  __codex_env_file=$(__codex_snapshot_expand_env "$ENV")
  if [ -r "$__codex_env_file" ] && [ ! -d "$__codex_env_file" ]; then
    SNAPSHOT_STARTUP_ENVIRONMENT
    case "$__codex_env_file" in
      /*) . "$__codex_env_file" ;;
      *) . "./$__codex_env_file" ;;
    esac
  fi
  command unset __codex_env_file
fi
command unset -f __codex_snapshot_expand_env
|rxx}
          | Non_interactive -> ""
        in
        Some (startup ^ {rxx|echo '# Snapshot file'
if [ -n "${BASH_VERSINFO-}" ]; then
  echo '# Bash-backed sh'
  shopt -p || true
fi
echo '# Unset all aliases to avoid conflicts with functions'
unalias -a 2>/dev/null || true
echo '# Functions'
if command -v typeset >/dev/null 2>&1; then
  typeset -f
elif command -v declare >/dev/null 2>&1; then
  declare -f
fi
echo ''
SNAPSHOT_OPTIONS_BEGIN
SNAPSHOT_COMMAND_HELPER
if set -o >/dev/null 2>&1; then
  sh_opts=$(set -o | __codex_snapshot_command awk '$2=="on"{print $1}')
  sh_opt_count=$(printf '%s\n' "$sh_opts" | __codex_snapshot_command sed '/^$/d' | __codex_snapshot_command wc -l | __codex_snapshot_command tr -d ' ')
  echo "# setopts $sh_opt_count"
  if [ -n "$sh_opts" ]; then
    printf 'set -o %s\n' $sh_opts
  fi
else
  echo '# setopts 0'
fi
echo ''
printf '\0'
if alias >/dev/null 2>&1; then
  alias_count=$(alias | __codex_snapshot_command wc -l | __codex_snapshot_command tr -d ' ')
  echo "# aliases $alias_count"
  alias
  echo ''
else
  echo '# aliases 0'
fi
SNAPSHOT_ALIASES_END
printf '\0'
SNAPSHOT_EXPORTS
printf '\0'
SNAPSHOT_DECLARATION_ENVIRONMENT
printf '\0'
SNAPSHOT_ENVIRONMENT
|rxx})
    | Power_shell | Cmd -> None
  in
  match template with
  | None -> None
  | Some script ->
      let declarations =
        if options.declarations then exports_script shell_type else ""
      in
      let script =
        replace_all script ~from:"SNAPSHOT_OPTIONS_BEGIN"
          ~into:
            (match replay with
             | Replay_eval -> ""
             | Replay_source -> "printf '{\\n'")
      in
      let script =
        replace_all script ~from:"SNAPSHOT_ALIASES_END"
          ~into:
            (match replay with
             | Replay_eval -> ""
             | Replay_source ->
                 "printf \"case '' in '') ;; esac\\n}\\n\"")
      in
      let script =
        replace_all script ~from:"SNAPSHOT_ZSH_ALIASES"
          ~into:
            (match replay with
             | Replay_eval -> "\\alias -L"
             | Replay_source -> "(\\setopt NO_RC_QUOTES; \\alias -L)")
      in
      let script =
        replace_all script ~from:"SNAPSHOT_EXPORTS" ~into:declarations
      in
      let script =
        replace_all script ~from:"SNAPSHOT_DECLARATION_ENVIRONMENT"
          ~into:
            (if options.declarations then snapshot_environment_script
             else "")
      in
      let script =
        replace_all script ~from:"SNAPSHOT_COMMAND_HELPER"
          ~into:snapshot_command_helper
      in
      let script =
        replace_all script ~from:"SNAPSHOT_STARTUP_ENVIRONMENT"
          ~into:
            (if options.declarations && options.environment then
               "printf '\\0CODEX_SNAPSHOT_POSIX_STARTUP\\0%s\\0' \
                \"$__codex_env_file\"\n    SNAPSHOT_ENVIRONMENT\n    \
                printf '\\0'"
             else "")
      in
      let script =
        replace_all script ~from:"SNAPSHOT_ENVIRONMENT"
          ~into:
            (if options.environment then snapshot_environment_script
             else "")
      in
      Some script

let snapshot_capture_script shell_type options =
  capture_script shell_type options Replay_eval

(* Incremental sourcing parses options+aliases together; sh
   always replays by eval. *)
let snapshot_source_capture_script shell_type options =
  capture_script shell_type options
    (if shell_type = Sh then Replay_eval else Replay_source)

let bash_sh_snapshot_header = "# Snapshot file\n# Bash-backed sh\n"

(* CapturedSnapshot::parse. Wire: [sh startup marker block]
   state NUL aliases NUL (name NUL declaration NUL)* NUL
   [sh declaration environment NUL-terminated] environment.
   Incomplete records reject the whole capture (None). *)
type captured_array = {
  span_start : int;
  span_end : int;
  values : string list;
  separator : string;
}

type export_value =
  | Plain
  | Tied_array of captured_array
  | Unparsed_array

type captured_export = {
  source : string;
  key : string;
  value : export_value;
}

type captured_startup_environment = {
  startup_path : string;
  startup_environment : string;
}

type captured_snapshot = {
  startup_environment : captured_startup_environment option;
  shell_type : shell_type;
  state : string;
  aliases : string;
  exports : captured_export list;
  environment : string;
}

let codex_thread_id_env_var = "CODEX_THREAD_ID"
let codex_tool_call_id_env_var = "CODEX_TOOL_CALL_ID"

(* Tied-array (zsh -T) literal decoding. Upstream walks the bash
   grammar tree (try_parse_shell, has_error rejects) and decodes
   each element with literals::literal_word_bytes Posix quoting;
   the separator is the next named sibling (variable_name text,
   else its literal bytes, else ':'). The pure decoder below
   covers the same literal shapes: single/double/bare words with
   backslash escapes; anything dynamic fails to Unparsed_array,
   which is upstream's fail-closed arm. *)
let decode_literal_word word =
  let n = String.length word in
  (* A subscript assignment element ([1]=x, a[1]=x) is not a
     word node upstream; it lowers to UnparsedArray. *)
  let subscript_assignment =
    let rec name_end i =
      if
        i < n
        && (word.[i] = '_' || is_ascii_alpha word.[i]
           || is_ascii_digit word.[i])
      then name_end (i + 1)
      else i
    in
    let i = name_end 0 in
    i < n && word.[i] = '['
    &&
    match String.index_from_opt word i ']' with
    | Some j -> j + 1 < n && word.[j + 1] = '='
    | None -> false
  in
  if subscript_assignment then None
  else
    let buf = Buffer.create n in
    let rec go i =
      if i >= n then Some (Buffer.contents buf)
      else
        match word.[i] with
        | '\'' -> (
            match String.index_from_opt word (i + 1) '\'' with
            | None -> None
            | Some j ->
                Buffer.add_substring buf word (i + 1) (j - i - 1);
                go (j + 1))
        | '"' -> double_quoted (i + 1)
        | '\\' ->
            if i + 1 >= n then None
            else begin
              if word.[i + 1] <> '\n' then
                Buffer.add_char buf word.[i + 1];
              go (i + 2)
            end
        | '$' when i + 1 < n && word.[i + 1] = '\'' -> (
            (* ANSI-C string: decode through the zsh literal
               decoder so a credential reconstructed by quoting
               reaches the element checks as its real bytes. *)
            let rec find_close j =
              if j >= n then None
              else if word.[j] = '\\' then find_close (j + 2)
              else if word.[j] = '\'' then Some j
              else find_close (j + 1)
            in
            match find_close (i + 2) with
            | None -> None
            | Some j -> (
                match
                  Codex_shell_snapshot_literals.decode_ansi_c_bytes
                    (String.sub word i (j - i + 1))
                    Codex_shell_snapshot_literals.Zsh
                    Codex_shell_snapshot_literals.Posix
                with
                | None -> None
                | Some decoded ->
                    Buffer.add_string buf decoded;
                    go (j + 1)))
        | '$' when i + 1 < n && word.[i + 1] = '"' ->
            (* zsh dollar-double-quote: literal_word_bytes
               inserts the dollar before the string bytes. *)
            Buffer.add_char buf '$';
            double_quoted (i + 2)
        | '$' | '`' | '(' | ')' | ';' | '&' | '|' | '<' | '>' ->
            (* Expansion, substitution and operator shapes are
               not literal words at any position; glob, tilde
               and brace spellings stay literal bytes. *)
            None
        | c ->
            Buffer.add_char buf c;
            go (i + 1)
    and double_quoted j =
      if j >= n then None
      else
        match word.[j] with
        | '"' -> go (j + 1)
        | '\\' when j + 1 < n ->
            (match word.[j + 1] with
             | '\n' -> ()
             | '$' | '`' | '"' | '\\' ->
                 Buffer.add_char buf word.[j + 1]
             | c ->
                 Buffer.add_char buf '\\';
                 Buffer.add_char buf c);
            double_quoted (j + 2)
        | '$' | '`' -> None
        | c ->
            Buffer.add_char buf c;
            double_quoted (j + 1)
    in
    go 0

(* Split an array body on unquoted whitespace, keeping quoted
   segments attached to their word. *)
let split_array_words body =
  let n = String.length body in
  let is_ws c =
    c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\x0b'
    || c = '\x0c'
  in
  let rec skip_ws i =
    if i < n && is_ws body.[i] then skip_ws (i + 1) else i
  in
  let rec word_end i quote =
    if i >= n then i
    else
      match quote, body.[i] with
      | Some '\'', '\'' -> word_end (i + 1) None
      | Some '\'', _ -> word_end (i + 1) quote
      | Some '"', '\\' -> word_end (min n (i + 2)) quote
      | Some '"', '"' -> word_end (i + 1) None
      | Some '"', _ -> word_end (i + 1) quote
      | None, ('\'' | '"' as q) -> word_end (i + 1) (Some q)
      | None, '\\' -> word_end (min n (i + 2)) None
      | None, c when is_ws c -> i
      | None, _ -> word_end (i + 1) None
      | Some _, _ -> word_end (i + 1) quote
  in
  let rec go i acc =
    let i = skip_ws i in
    if i >= n then List.rev acc
    else
      let j = word_end i None in
      go j (String.sub body i (j - i) :: acc)
  in
  go 0 []

let decode_tied_array source =
  let n = String.length source in
  (* The array is the assignment value upstream: the first
     unquoted parenthesis must follow an equals sign, so a
     bare parenthesis or a spaced equals is UnparsedArray. *)
  let rec find_open i quote =
    if i >= n then None
    else
      match quote, source.[i] with
      | Some '\'', '\'' -> find_open (i + 1) None
      | Some '\'', _ -> find_open (i + 1) quote
      | Some '"', '\\' -> find_open (min n (i + 2)) quote
      | Some '"', '"' -> find_open (i + 1) None
      | Some '"', _ -> find_open (i + 1) quote
      | None, ('\'' | '"' as q) -> find_open (i + 1) (Some q)
      | None, '\\' -> find_open (min n (i + 2)) None
      | None, '(' ->
          if i > 0 && source.[i - 1] = '=' then Some i else None
      | None, _ -> find_open (i + 1) None
      | Some _, _ -> find_open (i + 1) quote
  in
  match find_open 0 None with
  | None -> None
  | Some open_i ->
      (* matching close paren, quote-aware *)
      let rec find_close i depth quote =
        if i >= n then None
        else
          match quote, source.[i] with
          | Some '\'', '\'' -> find_close (i + 1) depth None
          | Some '\'', _ -> find_close (i + 1) depth quote
          | Some '"', '\\' -> find_close (min n (i + 2)) depth quote
          | Some '"', '"' -> find_close (i + 1) depth None
          | Some '"', _ -> find_close (i + 1) depth quote
          | None, ('\'' | '"' as q) ->
              find_close (i + 1) depth (Some q)
          | None, '\\' -> find_close (min n (i + 2)) depth None
          | None, '(' -> find_close (i + 1) (depth + 1) None
          | None, ')' ->
              if depth = 1 then Some i
              else find_close (i + 1) (depth - 1) None
          | None, _ -> find_close (i + 1) depth None
          | Some _, _ -> find_close (i + 1) depth quote
      in
      (match find_close open_i 0 None with
       | None -> None
       | Some close_i ->
           let body =
             String.sub source (open_i + 1) (close_i - open_i - 1)
           in
           let words = split_array_words body in
           let rec decode_all acc = function
             | [] -> Some (List.rev acc)
             | w :: rest -> (
                 match decode_literal_word w with
                 | None -> None
                 | Some v -> decode_all (v :: acc) rest)
           in
           (match decode_all [] words with
            | None -> None
            | Some values ->
                let rest =
                  trim_end
                    (String.sub source (close_i + 1)
                       (n - close_i - 1))
                in
                let rest =
                  let rec drop_ws i =
                    if
                      i < String.length rest
                      && (rest.[i] = ' ' || rest.[i] = '\t')
                    then drop_ws (i + 1)
                    else i
                  in
                  let i = drop_ws 0 in
                  String.sub rest i (String.length rest - i)
                in
                let separator =
                  if rest = "" then Some ":"
                  else
                    let first =
                      match split_array_words rest with
                      | w :: _ -> w
                      | [] -> ""
                    in
                    if is_valid_shell_variable_name first then Some first
                    else decode_literal_word first
                in
                (match separator with
                 | None -> None
                 | Some separator ->
                     Some
                       {
                         span_start = open_i;
                         span_end = close_i + 1;
                         values;
                         separator;
                       })))

(* Rust str::split_whitespace: Unicode Pattern_White_Space. *)
let split_whitespace_rust s =
  let n = String.length s in
  let ws_len i =
    let b = Char.code s.[i] in
    if
      b = 0x20 || (b >= 0x09 && b <= 0x0d)
    then 1
    else if
      i + 1 < n && b = 0xc2
      && (Char.code s.[i + 1] = 0x85 || Char.code s.[i + 1] = 0xa0)
    then 2
    else if
      i + 2 < n
      && ((b = 0xe1 && Char.code s.[i + 1] = 0x9a
           && Char.code s.[i + 2] = 0x80)
          || (b = 0xe2 && Char.code s.[i + 1] = 0x80
              && (let c = Char.code s.[i + 2] in
                  (c >= 0x80 && c <= 0x8a) || c = 0xa8 || c = 0xa9
                  || c = 0xaf))
          || (b = 0xe2 && Char.code s.[i + 1] = 0x81
              && Char.code s.[i + 2] = 0x9f)
          || (b = 0xe3 && Char.code s.[i + 1] = 0x80
              && Char.code s.[i + 2] = 0x80))
    then 3
    else 0
  in
  let rec go i acc =
    if i >= n then List.rev acc
    else
      let w = ws_len i in
      if w > 0 then go (i + w) acc
      else
        let rec word_end j =
          if j < n && ws_len j = 0 then word_end (j + 1) else j
        in
        let j = word_end i in
        go j (String.sub s i (j - i) :: acc)
  in
  go 0 []

let is_tied_declaration shell_type source =
  shell_type = Zsh
  &&
  let words = split_whitespace_rust source in
  let rec flags = function
    | [] -> false
    | w :: rest ->
        starts_with ~prefix:"-" w
        && (contains_sub w "T" || flags rest)
  in
  match words with _ :: rest -> flags rest | [] -> false

let parse_captured_snapshot shell_type captured =
  if shell_type = Power_shell || shell_type = Cmd then None
  else
    let remaining = ref captured in
    let take_record () =
      match String.index_opt !remaining '\x00' with
      | None -> None
      | Some i ->
          let record = String.sub !remaining 0 i in
          remaining :=
            String.sub !remaining (i + 1)
              (String.length !remaining - i - 1);
          Some record
    in
    let startup_marker = "\x00CODEX_SNAPSHOT_POSIX_STARTUP\x00" in
    let startup_environment =
      if shell_type <> Sh then Ok None
      else
        match find_sub_from !remaining startup_marker 0 with
        | None -> Ok None
        | Some start -> (
            remaining :=
              String.sub !remaining
                (start + String.length startup_marker)
                (String.length !remaining - start
               - String.length startup_marker);
            match take_record () with
            | None -> Error ()
            | Some path ->
                let environment = !remaining in
                let rec drain () =
                  match take_record () with
                  | None -> Error ()
                  | Some "" -> Ok ()
                  | Some _ -> drain ()
                in
                (match drain () with
                 | Error () -> Error ()
                 | Ok () ->
                     let kept =
                       String.length environment
                       - String.length !remaining - 1
                     in
                     Ok
                       (Some
                          {
                            startup_path = from_utf8_lossy path;
                            startup_environment =
                              String.sub environment 0 kept;
                          })))
    in
    match startup_environment with
    | Error () -> None
    | Ok startup_environment -> (
        match take_record () with
        | None -> None
        | Some raw_state -> (
            match find_sub_from raw_state "# Snapshot file" 0 with
            | None -> None
            | Some start ->
                let state =
                  String.sub raw_state start
                    (String.length raw_state - start)
                in
                if not (is_valid_utf8 state) then None
                else
                  match take_record () with
                  | None -> None
                  | Some aliases ->
                      if not (is_valid_utf8 aliases) then None
                      else
                        let rec loop records =
                          match take_record () with
                          | None -> None
                          | Some key ->
                              if not (is_valid_utf8 key) then None
                              else if key = "" then
                                finish records
                              else
                                match take_record () with
                                | None -> None
                                | Some raw_source ->
                                    let source =
                                      from_utf8_lossy raw_source
                                    in
                                    let tied =
                                      is_tied_declaration shell_type
                                        source
                                    in
                                    let value =
                                      if tied then
                                        match
                                          decode_tied_array source
                                        with
                                        | Some array ->
                                            Tied_array array
                                        | None -> Unparsed_array
                                      else Plain
                                    in
                                    loop
                                      ({ source; key; value }
                                       :: records)
                        and finish records =
                          let records = List.rev records in
                          if shell_type <> Sh then
                            Some (records, !remaining)
                          else
                            let rec env_loop acc =
                              match take_record () with
                              | None -> None
                              | Some "" ->
                                  Some
                                    (records @ List.rev acc, !remaining)
                              | Some entry -> (
                                  match String.index_opt entry '='
                                  with
                                  | None -> None
                                  | Some eq ->
                                      let k =
                                        String.sub entry 0 eq
                                      in
                                      if
                                        (not (is_valid_utf8 k))
                                        || k = "" || k = "PWD"
                                        || k = "OLDPWD"
                                        || not
                                             (is_valid_shell_variable_name
                                                k)
                                      then env_loop acc
                                      else
                                        let v =
                                          from_utf8_lossy
                                            (String.sub entry (eq + 1)
                                               (String.length entry
                                              - eq - 1))
                                        in
                                        (match shlex_try_quote v with
                                         | None -> None
                                         | Some quoted ->
                                             env_loop
                                               ({
                                                  source =
                                                    Printf.sprintf
                                                      "export %s=%s\n"
                                                      k quoted;
                                                  key = k;
                                                  value = Plain;
                                                }
                                                :: acc)))
                            in
                            env_loop []
                        in
                        (match loop [] with
                         | None -> None
                         | Some (records, environment) ->
                             let exports =
                               List.filter
                                 (fun e ->
                                   e.key <> codex_thread_id_env_var
                                   && e.key
                                      <> codex_tool_call_id_env_var)
                                 records
                             in
                             Some
                               {
                                 startup_environment;
                                 shell_type;
                                 state;
                                 aliases;
                                 exports;
                                 environment;
                               })))

(* ---- 4. shell_snapshot_render.rs ---- *)

let render_state captured = captured.state ^ captured.aliases

(* render_script: persist only policy-admitted exports; explicit
   [set] overrides are supplied by the command environment and
   their captured values are never retained. [allowed] is
   create_env_from_vars over export names (protocol policy). *)
let render_script captured ~allowed ~set_overrides =
  let buf = Buffer.create 256 in
  Buffer.add_string buf (render_state captured);
  Buffer.add_string buf "# exports (native declarations)\n";
  List.iter
    (fun export ->
      if
        List.mem export.key allowed
        && not (List.mem export.key set_overrides)
      then Buffer.add_string buf export.source)
    captured.exports;
  Buffer.contents buf

type value_part = Literal of string | Credential of string
type render_value = { parts : value_part list }

type render_export =
  | Captured of string
  | Assignment of { declaration : string; value : render_value }
  | Array of {
      prefix : string;
      elements : render_value list;
      suffix : string;
    }
  | Array_binding of {
      key : string;
      declaration : string;
      suffix : string;
    }

let render_value value =
  let buf = Buffer.create 64 in
  let rec go = function
    | [] -> Some (Buffer.contents buf)
    | Literal text :: rest -> (
        match shlex_try_quote text with
        | None -> None
        | Some quoted ->
            Buffer.add_string buf quoted;
            go rest)
    | Credential key :: rest ->
        Buffer.add_string buf (Printf.sprintf "\"${%s-}\"" key);
        go rest
  in
  match go value.parts with
  | None -> None
  | Some "" -> Some "''"
  | Some rendered -> Some rendered

let render_exports ~state ~aliases exports =
  let buf = Buffer.create 256 in
  Buffer.add_string buf state;
  Buffer.add_string buf aliases;
  if exports <> [] then
    Buffer.add_string buf "# exports (native declarations)\n";
  let rec go = function
    | [] -> Some (Buffer.contents buf)
    | Captured source :: rest ->
        Buffer.add_string buf source;
        go rest
    | Assignment { declaration; value } :: rest -> (
        match render_value value with
        | None -> None
        | Some rendered ->
            Buffer.add_string buf
              (Printf.sprintf "%s=%s\n" declaration rendered);
            go rest)
    | Array { prefix; elements; suffix } :: rest ->
        let rec render_all acc = function
          | [] -> Some (List.rev acc)
          | element :: tl -> (
              match render_value element with
              | None -> None
              | Some rendered -> render_all (rendered :: acc) tl)
        in
        (match render_all [] elements with
         | None -> None
         | Some rendered ->
             Buffer.add_string buf
               (Printf.sprintf "%s(%s)%s" prefix
                  (String.concat " " rendered)
                  suffix);
             go rest)
    | Array_binding { key; declaration; suffix } :: rest ->
        Buffer.add_string buf
          (Printf.sprintf "if [ \"${%s+x}\" = x ]; then\n%s%s\nfi\n"
             key declaration (trim_end suffix));
        go rest
  in
  go exports

(* ---- 5. shell_snapshot_credentials.rs ---- *)

type snapshot_credential_environment = {
  original : (string * string) list;
  restored : (string * string) list;
  configured : (string * string) list;
  discovered : (string * string) list;
  allowed : (string * string) list;
  is_allowed_unset : string -> bool;
  brokered_keys : string list;
  brokered_alias_keys : string list;
  allowed_brokered_keys : string list;
}

type prepared_snapshot = {
  script : string;
  aliases : (string * string) list;
  rejected_alias_keys : string list;
}

let env_get env key = List.assoc_opt key env
let env_mem env key = List.mem_assoc key env

(* prepare_snapshot_credentials. [virtualize_text] is the
   broker's in-place virtualizer (returns false when the text
   cannot be made safe); [literal_words] is
   literals::literal_words. A rejected capture produces no
   script, including when executable source reconstructs a
   credential through shell quoting. Inside the export filter,
   upstream [?] skips only that export; invalid_export poisons
   the whole preparation after rendering. *)
let prepare_snapshot_credentials captured environment ~virtualize_text
    ~literal_words =
  let env = environment in
  let real_credential_value key =
    match env_get env.restored key with
    | Some _ as v -> v
    | None -> env_get env.configured key
  in
  (* credential_aliases: original entries (not brokered/alias
     keys) whose value equals or contains a real credential or
     a discovered dummy; short (<16) containment needs the
     broker confirmation dance. Valid shell names only. *)
  let credential_aliases = ref [] in
  List.iter
    (fun (key, value) ->
      if
        (not (List.mem key env.brokered_keys))
        && not (List.mem key env.brokered_alias_keys)
      then
        let credential_keys =
          List.filter
            (fun credential_key ->
              let real_hit =
                match real_credential_value credential_key with
                | None -> false
                | Some real ->
                    value = real
                    || contains_sub value real
                       && (String.length real >= 16
                          ||
                          (match env_get env.discovered credential_key with
                          | None -> false
                          | Some dummy -> (
                              match env_get env.discovered key with
                              | None -> false
                              | Some virtualized ->
                                  virtualized <> value
                                  && contains_sub virtualized dummy)))
              in
              let dummy_hit =
                List.exists
                  (fun dummy ->
                    dummy <> ""
                    && (value = dummy
                       || contains_sub value dummy
                          && (String.length dummy >= 16
                             ||
                             (match real_credential_value credential_key
                              with
                             | None -> false
                             | Some real ->
                                 let restored_text =
                                   replace_all value ~from:dummy
                                     ~into:real
                                 in
                                 restored_text <> value
                                 &&
                                 (match virtualize_text restored_text with
                                  | None -> false
                                  | Some virtualized ->
                                      env_get env.discovered key
                                      = Some virtualized)))))
                  (List.filter_map
                     (fun x -> x)
                     [
                       env_get env.original credential_key;
                       env_get env.discovered credential_key;
                     ])
              in
              real_hit || dummy_hit)
            env.brokered_keys
        in
        (* Upstream name filter is bytes().enumerate().all(...),
           which passes vacuously for the empty key. *)
        let valid_alias_key =
          let rec go i =
            i = String.length key
            || ((key.[i] = '_' || is_ascii_alpha key.[i]
                 || (i > 0 && is_ascii_digit key.[i]))
                && go (i + 1))
          in
          go 0
        in
        if credential_keys <> [] && valid_alias_key then
          credential_aliases :=
            (key, credential_keys) :: !credential_aliases)
    env.original;
  credential_aliases := List.rev !credential_aliases;
  let take_credential_alias key =
    match List.assoc_opt key !credential_aliases with
    | None -> None
    | Some keys ->
        credential_aliases :=
          List.filter (fun (k, _) -> k <> key) !credential_aliases;
        Some keys
  in
  (* credential_alias_assignment: splice dummy occurrences into
     Credential parts referencing an allowed key with the same
     real value; normalized is the allowed-value rendering. *)
  let credential_alias_assignment value credential_keys =
    let rec go remaining parts normalized =
      if remaining = "" then
        Some ({ parts = List.rev parts }, normalized)
      else
        let candidates =
          List.filter_map
            (fun credential_key ->
              match env_get env.discovered credential_key with
              | None | Some "" -> None
              | Some dummy -> (
                  match real_credential_value credential_key with
                  | None -> None
                  | Some real ->
                      let allowed_key =
                        match
                          List.find_opt
                            (fun k -> k = credential_key)
                            env.allowed_brokered_keys
                        with
                        | Some _ as found -> found
                        | None ->
                            List.find_opt
                              (fun k ->
                                real_credential_value k = Some real)
                              env.allowed_brokered_keys
                      in
                      (match allowed_key with
                       | None -> None
                       | Some allowed_key -> (
                           match find_sub_from remaining dummy 0 with
                           | None -> None
                           | Some index ->
                               Some (index, allowed_key, dummy)))))
            credential_keys
        in
        match
          List.sort
            (fun (a, _, _) (b, _, _) -> compare a b)
            candidates
        with
        | [] ->
            Some
              ( { parts = List.rev (Literal remaining :: parts) },
                normalized ^ remaining )
        | (index, credential_key, dummy) :: _ -> (
            match env_get env.allowed credential_key with
            | None -> None
            | Some allowed_value ->
                let parts, normalized =
                  if index = 0 then (parts, normalized)
                  else
                    let literal = String.sub remaining 0 index in
                    (Literal literal :: parts, normalized ^ literal)
                in
                go
                  (String.sub remaining
                     (index + String.length dummy)
                     (String.length remaining - index
                    - String.length dummy))
                  (Credential credential_key :: parts)
                  (normalized ^ allowed_value))
    in
    go value [] ""
  in
  let credential_alias_is_allowed credential_keys =
    List.for_all
      (fun credential_key ->
        match real_credential_value credential_key with
        | None -> false
        | Some real ->
            List.exists
              (fun allowed_key ->
                real_credential_value allowed_key = Some real)
              env.allowed_brokered_keys)
      credential_keys
  in
  let is_disallowed_credential_alias key =
    match env_get env.original key with
    | None -> false
    | Some value -> virtualize_text value = None
  in
  let alias_values = ref [] in
  let rejected_alias_keys = ref [] in
  let invalid_export = ref false in
  let strip_suffix_eq s =
    if ends_with ~suffix:"=" s then
      Some (String.sub s 0 (String.length s - 1))
    else None
  in
  let rec process_export export =
    let line = export.source and key = export.key in
    if
      ((not (env_mem env.allowed key))
       && (env_mem env.original key || not (env.is_allowed_unset key)))
      || List.mem key env.brokered_keys
    then None
    else if env_mem env.configured key then
      match export.value with
      | Tied_array array -> (
          match env_get env.allowed key with
          | None -> None
          | Some value ->
              if virtualize_text value <> Some value then begin
                invalid_export := true;
                Some (Captured line)
              end
              else begin
                (match take_credential_alias key with
                 | Some _ -> alias_values := (key, value) :: !alias_values
                 | None -> ());
                match
                  strip_suffix_eq
                    (String.sub line 0 array.span_start)
                with
                | None -> None
                | Some declaration ->
                    Some
                      (Array_binding
                         {
                           key;
                           declaration;
                           suffix =
                             String.sub line array.span_end
                               (String.length line - array.span_end);
                         })
              end)
      | Plain | Unparsed_array -> process_rest export
    else process_rest export
  and process_rest export =
    let line = export.source and key = export.key in
    if is_disallowed_credential_alias key then None
    else if List.mem key env.brokered_alias_keys then
      (* source-less aliases keep their live scalar value *)
      match export.value with
      | Tied_array array -> (
          match strip_suffix_eq (String.sub line 0 array.span_start) with
          | None -> None
          | Some declaration ->
              Some
                (Array_binding
                   {
                     key;
                     declaration;
                     suffix =
                       String.sub line array.span_end
                         (String.length line - array.span_end);
                   }))
      | Plain | Unparsed_array -> None
    else
      match take_credential_alias key with
      | Some credential_keys -> (
          if not (credential_alias_is_allowed credential_keys) then begin
            rejected_alias_keys := key :: !rejected_alias_keys;
            None
          end
          else
            let declaration =
              match split_once line '=' with
              | Some (prefix, _) -> prefix
              | None -> trim_end line
            in
            match env_get env.allowed key with
            | None -> None
            | Some allowed_value -> (
                match
                  credential_alias_assignment allowed_value
                    credential_keys
                with
                | None -> None
                | Some (assignment, value) -> (
                    alias_values := (key, value) :: !alias_values;
                    match export.value with
                    | Tied_array array ->
                        let scalar =
                          String.concat array.separator array.values
                        in
                        let crosses_element =
                          List.exists
                            (fun credential_key ->
                              List.exists
                                (fun credential ->
                                  credential <> ""
                                  &&
                                  let rec scan start =
                                    match
                                      find_sub_from scalar credential
                                        start
                                    with
                                    | None -> false
                                    | Some found ->
                                        let contained =
                                          let rec walk offset = function
                                            | [] -> false
                                            | element :: rest ->
                                                (offset <= found
                                                 && found
                                                    + String.length
                                                        credential
                                                    <= offset
                                                       + String.length
                                                           element)
                                                || walk
                                                     (offset
                                                      + String.length
                                                          element
                                                      + String.length
                                                          array.separator)
                                                     rest
                                          in
                                          walk 0 array.values
                                        in
                                        (not contained)
                                        || scan (found + 1)
                                  in
                                  scan 0)
                                (List.filter_map
                                   (fun x -> x)
                                   [
                                     real_credential_value
                                       credential_key;
                                     env_get env.original
                                       credential_key;
                                     env_get env.discovered
                                       credential_key;
                                   ]))
                            credential_keys
                        in
                        if crosses_element then begin
                          invalid_export := true;
                          Some (Captured line)
                        end
                        else
                          let rec elements acc normalized_acc = function
                            | [] ->
                                Some
                                  ( List.rev acc,
                                    List.rev normalized_acc )
                            | bytes :: rest -> (
                                if not (is_valid_utf8 bytes) then None
                                else
                                  match virtualize_text bytes with
                                  | None -> None
                                  | Some text -> (
                                      match
                                        credential_alias_assignment
                                          text credential_keys
                                      with
                                      | None -> None
                                      | Some (element, normalized) ->
                                          elements (element :: acc)
                                            (normalized
                                             :: normalized_acc)
                                            rest))
                          in
                          (match elements [] [] array.values with
                           | None ->
                               invalid_export := true;
                               Some (Captured line)
                           | Some (elements, normalized) ->
                               if
                                 String.concat array.separator
                                   normalized
                                 <> allowed_value
                               then begin
                                 invalid_export := true;
                                 Some (Captured line)
                               end
                               else
                                 Some
                                   (Array
                                      {
                                        prefix =
                                          String.sub line 0
                                            array.span_start;
                                        elements;
                                        suffix =
                                          String.sub line
                                            array.span_end
                                            (String.length line
                                           - array.span_end);
                                      }))
                    | Unparsed_array ->
                        invalid_export := true;
                        Some (Captured line)
                    | Plain ->
                        Some
                          (Assignment
                             {
                               declaration =
                                 (if
                                    captured.shell_type = Zsh
                                    && env_mem env.configured key
                                  then Printf.sprintf "export %s" key
                                  else declaration);
                               value = assignment;
                             }))))
      | None ->
          (* explicit scalar overrides must not inherit captured
             coercion attributes (zsh plain + configured) *)
          if
            captured.shell_type = Zsh
            && env_mem env.configured key
            && export.value = Plain
          then None
          else Some (Captured line)
  in
  let exports = List.filter_map process_export captured.exports in
  match
    render_exports ~state:captured.state ~aliases:captured.aliases
      exports
  with
  | None -> None
  | Some snapshot ->
      if !invalid_export then None
      else begin
        (* remaining credential aliases: native capture can omit
           readonly exports; retain only their metadata *)
        List.iter
          (fun (key, credential_keys) ->
            let retained =
              if
                (not (is_disallowed_credential_alias key))
                && credential_alias_is_allowed credential_keys
              then
                match env_get env.allowed key with
                | None -> None
                | Some value -> (
                    match
                      credential_alias_assignment value credential_keys
                    with
                    | None -> None
                    | Some (_, normalized) -> Some normalized)
              else None
            in
            match retained with
            | Some value -> alias_values := (key, value) :: !alias_values
            | None -> rejected_alias_keys := key :: !rejected_alias_keys)
          !credential_aliases;
        if virtualize_text snapshot <> Some snapshot then None
        else
          match literal_words snapshot with
          | None -> None
          | Some words ->
              if
                List.for_all
                  (fun word -> virtualize_text word = Some word)
                  words
              then
                Some
                  {
                    script = snapshot;
                    aliases = List.rev !alias_values;
                    rejected_alias_keys =
                      List.rev !rejected_alias_keys;
                  }
              else None
      end

(* ---- 6. shell_snapshot_restore.rs ---- *)

let snapshot_brokered_value_env_prefix =
  "CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_VALUE_"

let snapshot_brokered_unset_env_prefix =
  "CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_UNSET_"

(* build_brokered_credential_exports: restore protected copies
   and unsets after startup, fail-closed (exit 1) when a copy
   vanished or the live value still disagrees after restore;
   xtrace is suspended around the whole block and restored.
   Sorted by (key, copy_key); invalid names are ignored. *)
let build_brokered_credential_exports env ~remove_copies =
  let collect prefix =
    List.filter_map
      (fun (copy_key, _) ->
        if starts_with ~prefix copy_key then
          let key =
            String.sub copy_key (String.length prefix)
              (String.length copy_key - String.length prefix)
          in
          if is_valid_shell_variable_name key then Some (key, copy_key)
          else None
        else None)
      env
    |> List.sort compare
  in
  let value_exports =
    collect snapshot_brokered_value_env_prefix
    |> List.map (fun (key, copy_key) ->
           let restore =
             Printf.sprintf
               "if [ -z \"${%s+x}\" ]; then exit 1; fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ] && [ \"${%s}\" \
                != \"${%s}\" ]; then export %s=\"${%s}\" || exit 1; \
                fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ] && [ \"${%s}\" \
                != \"${%s}\" ]; then exit 1; fi"
               copy_key key key key copy_key key copy_key key key key
               copy_key
           in
           if remove_copies then
             restore ^ Printf.sprintf "\nunset %s || exit 1" copy_key
           else restore)
    |> String.concat "\n"
  in
  let unset_exports =
    collect snapshot_brokered_unset_env_prefix
    |> List.map (fun (key, marker_key) ->
           let restore =
             Printf.sprintf
               "if [ -z \"${%s+x}\" ]; then exit 1; fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ]; then unset %s \
                || exit 1; fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ]; then exit 1; \
                fi"
               marker_key key key key key key
           in
           if remove_copies then
             restore ^ Printf.sprintf "\nunset %s || exit 1" marker_key
           else restore)
    |> String.concat "\n"
  in
  let exports =
    List.filter (fun block -> block <> "") [ value_exports; unset_exports ]
    |> String.concat "\n"
  in
  if exports = "" then ""
  else
    Printf.sprintf
      "case $- in\n\
      \  *x*) __CODEX_SNAPSHOT_BROKER_XTRACE=1; set +x ;;\n\
      \  *) __CODEX_SNAPSHOT_BROKER_XTRACE= ;;\n\
       esac\n\
       %s\n\
       if [ -n \"$__CODEX_SNAPSHOT_BROKER_XTRACE\" ]; then\n\
      \  unset __CODEX_SNAPSHOT_BROKER_XTRACE\n\
      \  set -x\n\
       else\n\
      \  unset __CODEX_SNAPSHOT_BROKER_XTRACE\n\
       fi"
      exports

(* ---- 7. guardian_tool_descriptions.rs ---- *)

(* Bounded, untrusted descriptions for the exact MCP action
   under review. Capture does not shorten; sync preparation
   applies per-source caps before rendering into [text]. *)
type guardian_tool_descriptions = {
  text : string;
  tool : string;
  connector : string;
}

let guardian_tool_descriptions_new ~tool ~connector =
  match tool, connector with
  | None, None -> None
  | _ ->
      Some
        {
          text = "";
          tool = Option.value tool ~default:"";
          connector = Option.value connector ~default:"";
        }

let guardian_tool_descriptions_content_kind = "guardian.tool_descriptions"
let guardian_tool_descriptions_role = "user"

let guardian_tool_descriptions_markers =
  ("<guardian_tool_descriptions>", "</guardian_tool_descriptions>")

let guardian_tool_descriptions_body descriptions = descriptions.text

(* ---- 8. sender_user_messages.rs ---- *)

(* Both reviewers consume the same host-rendered,
   delivery-bound sender evidence. Section scope is Shared;
   absent retained context contributes nothing; an empty
   snapshot renders the fixed no-evidence notice. *)
let sender_user_messages_scope = "shared"

let sender_no_evidence_notice =
  "Host: No sender evidence fits the configured budget. Do not \
   infer permission from missing sender evidence.\n"

let sender_user_messages_contribute = function
  | None -> None
  | Some text ->
      Some [ (if text = "" then sender_no_evidence_notice else text) ]

(* ---- 9. snapshot goldens registry (registration only) ---- *)

let snapshot_goldens : (string * string) list =
  [
    ("shell-command/src/shell_snapshot_tests.rs", "snapshot_capture_requires_marker_and_complete_records");
    ("shell-command/src/shell_snapshot_tests.rs", "snapshot_capture_selects_declarations_and_environment");
    ("shell-command/src/shell_snapshot_tests.rs", "bash_snapshot_filters_invalid_exports");
    ("shell-command/src/shell_snapshot_tests.rs", "bash_snapshot_preserves_multiline_exports");
    ("shell-command/src/shell_snapshot_tests.rs", "snapshot_environment_preserves_native_path_exports_and_shell_level");
    ("shell-command/src/shell_snapshot_tests.rs", "sh_declarations_preserve_path_export_state");
    ("shell-command/src/shell_snapshot_tests.rs", "posix_startup_path_expansion_preserves_supported_forms");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshots_filter_complete_multiline_exports");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_zsh_snapshot_preserves_tied_credential_aliases");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshot_rejects_credentials_crossing_array_elements");
    ("shell-command/src/shell_snapshot_tests.rs", "zsh_literal_bytes_match_native_modifiers");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshots_check_complete_alias_literals");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshots_check_prefixed_alias_declarations");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshots_check_array_initializers_and_binary_literals");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_sh_snapshots_inspect_the_captured_shell_dialect");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshots_check_native_quoting");
    ("shell-command/src/shell_snapshot_tests.rs", "zsh_snapshot_checks_functions_before_restoring_quote_options");
    ("shell-command/src/shell_snapshot_tests.rs", "zsh_snapshot_checks_deferred_quote_modes");
    ("shell-command/src/shell_snapshot_tests.rs", "zsh_snapshot_checks_rcquotes_without_changing_alias_behavior");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshots_check_static_fragments_next_to_expansions");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_bash_snapshot_does_not_rewrite_function_syntax");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_zsh_tied_alias_respects_policy_override");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshot_alias_values_follow_allowed_credential_overrides");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_short_alias_respects_policy_override");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshot_aliases_follow_captured_dummies");
    ("shell-command/src/shell_snapshot_tests.rs", "brokered_snapshot_rejects_shell_escaped_credentials");
    ("shell-command/src/shell_snapshot_tests.rs", "zsh_snapshot_restores_tied_path");
    ("shell-command/src/shell_snapshot_tests.rs", "streamed_snapshot_preserves_alias_and_option_parse_order");
  ]

let snapshot_golden_count = List.length snapshot_goldens

(* ---- 10. shell snapshot pure hold checks (compile-checked) ---- *)

let shell_snapshot_hold =
  snapshot_golden_count = 28
  && exports_script Power_shell = ""
  && snapshot_capture_script Cmd
       { startup = Interactive; declarations = true; environment = true }
     = None
  && (match
        snapshot_capture_script Bash
          {
            startup = Non_interactive;
            declarations = true;
            environment = true;
          }
      with
      | None -> false
      | Some script ->
          contains_sub script "# Snapshot file"
          && contains_sub script "compgen -e"
          && not (contains_sub script "SNAPSHOT_"))
  && (match
        parse_captured_snapshot Bash
          "# Snapshot file\nstate\n\x00alias x=y\n\x00FOO\x00\
           export FOO=bar\n\x00\x00FOO=bar\x00"
      with
      | None -> false
      | Some captured ->
          List.map (fun e -> e.key) captured.exports = [ "FOO" ]
          && captured.environment = "FOO=bar\x00")
  && build_brokered_credential_exports [] ~remove_copies:true = ""
  && guardian_tool_descriptions_new ~tool:None ~connector:None = None
  && sender_user_messages_contribute (Some "")
     = Some [ sender_no_evidence_notice ]
