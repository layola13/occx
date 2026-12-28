(* Shell-snapshot live body semantics (tools side, round 14):
   the shell_snapshot literal walk body registered as long
   tail since round 6, plus the capture/credentials/render/
   restore bodies beneath it and the exec-server/core
   snapshot cache, replay and cleanup bodies. Transcribed
   1:1 as executable pure code over injected results (the
   CST comes from the host grammar, credential virtualize
   and env-policy filtering are injected); no shell is
   spawned and nothing is sourced here (hard rule to
   2026-12-24 07:36 CST).

   Upstream, by section:
   1. shell-command/src/startup.rs + shell_snapshot.rs
      (posix ENV expansion helper, SnapshotStartup).
   2. shell-command/src/shell_snapshot_exports.rs +
      shell_snapshot_capture.rs (capture scripts verbatim,
      CapturedSnapshot::parse record decoding, tied-array
      extraction).
   3. shell-command/src/shell_snapshot_literals.rs
      (literal_words walk, literal_word_bytes, ANSI-C
      decoding with zsh byte modifiers).
   4. shell-command/src/shell_snapshot_render.rs +
      shell_snapshot_restore.rs (render, brokered exports).
   5. shell-command/src/shell_snapshot_credentials.rs
      (prepare_snapshot_credentials).
   6. exec-server/src/shell_snapshot{,_credentials,_file,
      _process}.rs (cache/retry/replay/capture/parse caps,
      materialize transport, capture process guard).
   7. core/src/shell_snapshot.rs constants + cleanup +
      restore decision shapes (session wiring stays with
      the session line).

   ococ reuse: Codex_shell_spawn_environment shell_type + env-var
   names + is_non_inheritable_env_var, Codex_tree_sitter
   CST node model, reused unchanged. shlex split/try_quote
   copy-style carried from the tui line's transcription of
   the Rust shlex 1.3 crate (digit safe-set corrected to
   the crate's alphanumeric rule); ococ lib/ has no shell
   snapshot code to carry. *)

module Spawn_env = Codex_shell_spawn_environment
module Ts = Codex_tree_sitter

type shell_type = Spawn_env.shell_type

(* ---- small string helpers (Rust str semantics) ---- *)

let starts_with ~prefix s =
  let lp = String.length prefix in
  String.length s >= lp && String.sub s 0 lp = prefix

let ends_with ~suffix s =
  let ls = String.length suffix and ln = String.length s in
  ln >= ls && String.sub s (ln - ls) ls = suffix

let contains_sub s sub =
  let ln = String.length s and lm = String.length sub in
  if lm = 0 then true
  else
    let rec go i =
      i + lm <= ln && (String.sub s i lm = sub || go (i + 1))
    in
    go 0

let find_sub_from s sub start =
  let ln = String.length s and lm = String.length sub in
  let rec go i =
    if i + lm > ln then None
    else if String.sub s i lm = sub then Some i
    else go (i + 1)
  in
  if lm = 0 then Some (min start ln) else go (max 0 start)

let find_sub s sub = find_sub_from s sub 0

(* str::replace: every non-overlapping occurrence, left to
   right; the replacement is not rescanned. *)
let replace_all s ~from ~to_ =
  if from = "" then s
  else
    let buf = Buffer.create (String.length s + 16) in
    let rec go i =
      match find_sub_from s from i with
      | None -> Buffer.add_substring buf s i (String.length s - i)
      | Some j ->
          Buffer.add_substring buf s i (j - i);
          Buffer.add_string buf to_;
          go (j + String.length from)
    in
    go 0;
    Buffer.contents buf

let split_once s sep =
  match find_sub s sep with
  | None -> None
  | Some i ->
      Some
        ( String.sub s 0 i,
          String.sub s (i + String.length sep)
            (String.length s - i - String.length sep) )

let trim s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012' in
  let rec lo i = if i < n && is_ws s.[i] then lo (i + 1) else i in
  let rec hi i = if i > 0 && is_ws s.[i - 1] then hi (i - 1) else i in
  let a = lo 0 and b = hi n in
  if b <= a then "" else String.sub s a (b - a)

let split_whitespace s =
  let n = String.length s in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' || c = '\r' || c = '\012' in
  let rec go i acc =
    if i >= n then List.rev acc
    else if is_ws s.[i] then go (i + 1) acc
    else
      let j = ref i in
      while !j < n && not (is_ws s.[!j]) do
        incr j
      done;
      go !j (String.sub s i (!j - i) :: acc)
  in
  go 0 []

let is_ascii_alphabetic c =
  (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z')

let is_ascii_digit c = c >= '0' && c <= '9'

(* is_valid_shell_variable_name (restore.rs) and the same
   byte rule inline in credentials/capture: first byte
   '_' or ASCII alphabetic, rest '_' or alphanumeric.
   Empty is invalid; non-ASCII bytes are invalid. *)
let is_valid_shell_variable_name name =
  let n = String.length name in
  n > 0
  && (name.[0] = '_' || is_ascii_alphabetic name.[0])
  &&
  let rec go i =
    i >= n
    || ((name.[i] = '_' || is_ascii_alphabetic name.[i]
         || is_ascii_digit name.[i])
        && go (i + 1))
  in
  go 1

(* String::from_utf8_lossy: valid UTF-8 passes through;
   each maximal invalid subsequence becomes one U+FFFD.
   This decoder follows the Unicode substitution policy
   Rust uses (WTF-8 style maximal subpart): a truncated
   but otherwise valid prefix collapses to one U+FFFD. *)
let utf8_lossy s =
  let n = String.length s in
  let buf = Buffer.create n in
  let replacement = "\xef\xbf\xbd" in
  let cont i = i < n && Char.code s.[i] land 0xc0 = 0x80 in
  let rec go i =
    if i < n then begin
      let b = Char.code s.[i] in
      if b < 0x80 then begin
        Buffer.add_char buf s.[i];
        go (i + 1)
      end
      else if b >= 0xc2 && b <= 0xdf then
        if cont (i + 1) then begin
          Buffer.add_substring buf s i 2;
          go (i + 2)
        end
        else begin
          Buffer.add_string buf replacement;
          go (i + 1)
        end
      else if b >= 0xe0 && b <= 0xef then begin
        let lo = if b = 0xe0 then 0xa0 else 0x80 in
        let hi = if b = 0xed then 0x9f else 0xbf in
        if i + 1 < n && Char.code s.[i + 1] >= lo && Char.code s.[i + 1] <= hi
        then
          if cont (i + 2) then begin
            Buffer.add_substring buf s i 3;
            go (i + 3)
          end
          else begin
            Buffer.add_string buf replacement;
            go (i + 2)
          end
        else begin
          Buffer.add_string buf replacement;
          go (i + 1)
        end
      end
      else if b >= 0xf0 && b <= 0xf4 then begin
        let lo = if b = 0xf0 then 0x90 else 0x80 in
        let hi = if b = 0xf4 then 0x8f else 0xbf in
        if i + 1 < n && Char.code s.[i + 1] >= lo && Char.code s.[i + 1] <= hi
        then
          if cont (i + 2) then
            if cont (i + 3) then begin
              Buffer.add_substring buf s i 4;
              go (i + 4)
            end
            else begin
              Buffer.add_string buf replacement;
              go (i + 3)
            end
          else begin
            Buffer.add_string buf replacement;
            go (i + 2)
          end
        else begin
          Buffer.add_string buf replacement;
          go (i + 1)
        end
      end
      else begin
        Buffer.add_string buf replacement;
        go (i + 1)
      end
    end
  in
  go 0;
  Buffer.contents buf

let utf8_valid s = utf8_lossy s = s

(* Encode one Unicode scalar as UTF-8 (char::encode_utf8).
   Caller guarantees 0 <= v <= 0x10ffff, not a surrogate. *)
let utf8_encode_scalar v =
  let buf = Buffer.create 4 in
  if v < 0x80 then Buffer.add_char buf (Char.chr v)
  else if v < 0x800 then begin
    Buffer.add_char buf (Char.chr (0xc0 lor (v lsr 6)));
    Buffer.add_char buf (Char.chr (0x80 lor (v land 0x3f)))
  end
  else if v < 0x10000 then begin
    Buffer.add_char buf (Char.chr (0xe0 lor (v lsr 12)));
    Buffer.add_char buf (Char.chr (0x80 lor ((v lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (v land 0x3f)))
  end
  else begin
    Buffer.add_char buf (Char.chr (0xf0 lor (v lsr 18)));
    Buffer.add_char buf (Char.chr (0x80 lor ((v lsr 12) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor ((v lsr 6) land 0x3f)));
    Buffer.add_char buf (Char.chr (0x80 lor (v land 0x3f)))
  end;
  Buffer.contents buf

(* Decode the char starting at byte i of a UTF-8 string
   (chars() iteration). Invalid bytes yield their byte
   value as a pseudo-char with width 1; snapshot scripts
   are UTF-8 by construction upstream (&str). *)
let utf8_decode_at s i =
  let n = String.length s in
  let b = Char.code s.[i] in
  let cont j = if j < n then Char.code s.[j] land 0x3f else 0 in
  if b < 0x80 then (b, 1)
  else if b >= 0xc2 && b <= 0xdf && i + 1 < n then
    (((b land 0x1f) lsl 6) lor cont (i + 1), 2)
  else if b >= 0xe0 && b <= 0xef && i + 2 < n then
    (((b land 0x0f) lsl 12) lor (cont (i + 1) lsl 6) lor cont (i + 2), 3)
  else if b >= 0xf0 && b <= 0xf4 && i + 3 < n then
    ( ((b land 0x07) lsl 18)
      lor (cont (i + 1) lsl 12)
      lor (cont (i + 2) lsl 6)
      lor cont (i + 3),
      4 )
  else (b, 1)

(* ---- shlex 1.3 split / try_quote (executable) ---- *)

(* split (shlex 1.3): space, tab and newline separate;
   single-quoted spans are literal; inside double quotes
   backslash escapes only dollar, backtick, double quote,
   backslash and newline (line continuation, removed) and
   is literal before any other char; backslash outside
   quotes escapes the next char (newline is a removed
   line continuation); a hash at a word boundary starts a
   comment to end of line.  Unterminated quote or trailing
   backslash yields None.  Adjacent fragments join; empty
   quotes are a real empty word. *)
let shlex_split input =
  let n = String.length input in
  let words = ref [] in
  let cur = Buffer.create 16 in
  let has_word = ref false in
  let i = ref 0 in
  let ok = ref true in
  let is_ws c = c = ' ' || c = '\t' || c = '\n' in
  let flush () =
    if !has_word then begin
      words := Buffer.contents cur :: !words;
      Buffer.clear cur;
      has_word := false
    end
  in
  while !ok && !i < n do
    let c = input.[!i] in
    if is_ws c then begin
      flush ();
      incr i
    end
    else if c = '#' && not !has_word then begin
      while !i < n && input.[!i] <> '\n' do
        incr i
      done
    end
    else if c = '\'' then begin
      has_word := true;
      incr i;
      let start = !i in
      while !i < n && input.[!i] <> '\'' do
        incr i
      done;
      if !i >= n then ok := false
      else begin
        Buffer.add_substring cur input start (!i - start);
        incr i
      end
    end
    else if c = '"' then begin
      has_word := true;
      incr i;
      let closed = ref false in
      while (not !closed) && !i < n do
        let ch = input.[!i] in
        if ch = '"' then begin
          closed := true;
          incr i
        end
        else if ch = '\\' && !i + 1 < n then begin
          let next = input.[!i + 1] in
          if next = '\n' then i := !i + 2
          else if List.mem next [ '$'; '`'; '"'; '\\' ] then begin
            Buffer.add_char cur next;
            i := !i + 2
          end
          else begin
            Buffer.add_char cur ch;
            incr i
          end
        end
        else begin
          Buffer.add_char cur ch;
          incr i
        end
      done;
      if not !closed then ok := false
    end
    else if c = '\\' then begin
      if !i + 1 >= n then ok := false
      else if input.[!i + 1] = '\n' then i := !i + 2
      else begin
        has_word := true;
        Buffer.add_char cur input.[!i + 1];
        i := !i + 2
      end
    end
    else begin
      has_word := true;
      Buffer.add_char cur c;
      incr i
    end
  done;
  if not !ok then None
  else begin
    flush ();
    Some (List.rev !words)
  end

(* try_quote (shlex 1.3): NUL is an error; empty word is
   two single quotes; only alphanumerics and _ . / : - +
   pass through bare (so equals, comma, at, percent
   and non-ASCII are quoted).  A word containing a single
   quote or backslash but no double-quote expansion
   trigger is double-quoted with backslash escapes;
   anything else is single-quoted. *)
let shlex_try_quote s =
  if String.contains s '\000' then None
  else if s = "" then Some "''"
  else
    let safe c =
      is_ascii_alphabetic c || is_ascii_digit c
      || String.contains "_./:-+" c
    in
    let rec all i = i >= String.length s || (safe s.[i] && all (i + 1)) in
    if all 0 then Some s
    else if
      (String.contains s '\'' || String.contains s '\\')
      && String.for_all
           (fun c ->
             let code = Char.code c in
             code >= 0x20 && code < 0x7f
             && not (List.mem c [ '$'; '`'; '"'; '!'; '^' ]))
           s
    then begin
      let buf = Buffer.create (String.length s + 2) in
      Buffer.add_char buf '"';
      String.iter
        (fun c ->
          if c = '\\' || c = '"' then Buffer.add_char buf '\\';
          Buffer.add_char buf c)
        s;
      Buffer.add_char buf '"';
      Some (Buffer.contents buf)
    end
    else
      let buf = Buffer.create (String.length s + 2) in
      Buffer.add_char buf '\'';
      String.iter
        (fun c ->
          if c = '\'' then Buffer.add_string buf "'\\''"
          else Buffer.add_char buf c)
        s;
      Buffer.add_char buf '\'';
      Some (Buffer.contents buf)

(* ============================================================ *)
(* 1. startup.rs + shell_snapshot.rs helpers                    *)
(* ============================================================ *)

type snapshot_startup = Startup_interactive | Startup_non_interactive

(* shell_startup_script: profile seeding; caller launches
   the shell with its usual login flags. Sh/PowerShell/Cmd
   get "" here (POSIX sh ENV handling lives in capture). *)
let shell_startup_script = function
  | Spawn_env.Shell_zsh ->
      {snap|if [[ -n "${ZDOTDIR-}" ]]; then
  rc="$ZDOTDIR/.zshrc"
elif [[ -n "${HOME-}" ]]; then
  rc="$HOME/.zshrc"
else
  rc=
fi
[[ -r "$rc" ]] && . "$rc"
|snap}
  | Spawn_env.Shell_bash ->
      {snap|if [ -z "${BASH_ENV-}" ] && [ -n "${HOME-}" ] && [ -r "$HOME/.bashrc" ]; then
  . "$HOME/.bashrc"
fi
|snap}
  | Spawn_env.Shell_sh | Spawn_env.Shell_powershell | Spawn_env.Shell_cmd -> ""

(* posix_env_path_expansion_function verbatim: only
   non-evaluating ENV path forms resolve (~/, ${PATH%%:*},
   ${NAME}, ${NAME:-default} with recursive default
   expansion, $NAME, each with optional /suffix);
   unsupported expressions return unchanged. The getenv
   helper separates value from lookup status and the
   formatting newline via a trailing '.' sentinel, so
   values ending in newlines survive. *)
let posix_env_path_expansion_function =
  {snap|__codex_snapshot_expand_env() (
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
)|snap}

(* ============================================================ *)
(* 2. exports + capture scripts, CapturedSnapshot::parse         *)
(* ============================================================ *)

(* exports::script: native export declarations and unset
   POSIX exports; set POSIX values are captured in bulk
   for quoting in Rust. RECORD_START/RECORD_END expand to
   NUL-terminated name / empty terminator printfs, so the
   record stream is (name NUL declaration NUL)*. PWD and
   OLDPWD never capture; invalid names skip; zsh readonly
   exports skip (typeset +x needs no zsh/parameter);
   PowerShell/Cmd yield "". *)
let exports_script shell_type =
  let raw =
    match shell_type with
    | Spawn_env.Shell_bash ->
        {snap|(
  while IFS= read -r __codex_snapshot_export_name; do
    case "$__codex_snapshot_export_name" in
      ""|[0-9]*|*[!A-Za-z0-9_]*|PWD|OLDPWD) continue ;;
    esac
    RECORD_START
    declare -xp "$__codex_snapshot_export_name" 2>/dev/null || true
    RECORD_END
  done < <(compgen -e)
)
|snap}
    | Spawn_env.Shell_zsh ->
        {snap|(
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
|snap}
    | Spawn_env.Shell_sh ->
        {snap|if export -p >/dev/null 2>&1; then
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
|snap}
    | Spawn_env.Shell_powershell | Spawn_env.Shell_cmd -> ""
  in
  raw
  |> replace_all ~from:"RECORD_START"
       ~to_:{snap|printf '%s\0' "$__codex_snapshot_export_name"|snap}
  |> replace_all ~from:"RECORD_END" ~to_:{snap|printf '\0'|snap}

let snapshot_command_helper =
  {snap|__codex_snapshot_command() {
  if command -v "$1" >/dev/null 2>&1; then
    "$@"
  else
    command -p "$@"
  fi
}|snap}

(* env -0 bulk capture; the fallback resolves env under a
   default PATH separately because command -p changes the
   utility's own PATH. *)
let snapshot_environment_script =
  {snap|if command -v env >/dev/null 2>&1; then
  "env" -0
else
  # Resolve the fallback separately: Bash's command -p changes the utility's PATH.
  "$(PATH="$(command -p getconf PATH)" command -v env)" -0
fi
|snap}

type snapshot_capture_options = {
  startup : snapshot_startup;
  declarations : bool;
  environment : bool;
}

type replay = Replay_eval | Replay_source

let zsh_snapshot_script startup =
  let prefix =
    match startup with
    | Startup_interactive -> shell_startup_script Spawn_env.Shell_zsh
    | Startup_non_interactive -> ""
  in
  prefix
  ^ {snap|print '# Snapshot file'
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
|snap}

let bash_snapshot_script startup =
  let prefix =
    match startup with
    | Startup_interactive -> shell_startup_script Spawn_env.Shell_bash
    | Startup_non_interactive -> ""
  in
  prefix
  ^ {snap|echo '# Snapshot file'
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
|snap}

let bash_sh_snapshot_header = "# Snapshot file\n# Bash-backed sh\n"

let sh_snapshot_script startup =
  let prefix =
    match startup with
    | Startup_interactive ->
        posix_env_path_expansion_function
        ^ "\n"
        ^ {snap|if [ -n "${ENV-}" ]; then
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
|snap}
    | Startup_non_interactive -> ""
  in
  prefix
  ^ {snap|echo '# Snapshot file'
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
|snap}

(* capture_script: placeholder substitution in upstream
   order. Order is load-bearing: SNAPSHOT_STARTUP_
   ENVIRONMENT expands to text containing SNAPSHOT_
   ENVIRONMENT, which the final replace then expands;
   SNAPSHOT_DECLARATION_ENVIRONMENT (sh only) is filled
   before that so its env block is not double-expanded
   (it contains no placeholder). Source replay wraps
   options+aliases in a brace group parsed before its
   options take effect, and serializes zsh aliases under
   NO_RC_QUOTES. PowerShell/Cmd -> None. *)
let capture_script shell_type options replay =
  let script =
    match shell_type with
    | Spawn_env.Shell_zsh -> Some (zsh_snapshot_script options.startup)
    | Spawn_env.Shell_bash -> Some (bash_snapshot_script options.startup)
    | Spawn_env.Shell_sh -> Some (sh_snapshot_script options.startup)
    | Spawn_env.Shell_powershell | Spawn_env.Shell_cmd -> None
  in
  match script with
  | None -> None
  | Some script ->
      let declarations =
        if options.declarations then exports_script shell_type else ""
      in
      let script =
        script
        |> replace_all ~from:"SNAPSHOT_OPTIONS_BEGIN"
             ~to_:
               (match replay with
               | Replay_eval -> ""
               | Replay_source -> {snap|printf '{\n'|snap})
        |> replace_all ~from:"SNAPSHOT_ALIASES_END"
             ~to_:
               (match replay with
               | Replay_eval -> ""
               | Replay_source ->
                   {snap|printf "case '' in '') ;; esac\n}\n"|snap})
        |> replace_all ~from:"SNAPSHOT_ZSH_ALIASES"
             ~to_:
               (match replay with
               | Replay_eval -> {snap|\alias -L|snap}
               | Replay_source -> {snap|(\setopt NO_RC_QUOTES; \alias -L)|snap})
        |> replace_all ~from:"SNAPSHOT_EXPORTS" ~to_:declarations
        |> replace_all ~from:"SNAPSHOT_DECLARATION_ENVIRONMENT"
             ~to_:
               (if options.declarations then snapshot_environment_script
                else "")
        |> replace_all ~from:"SNAPSHOT_COMMAND_HELPER"
             ~to_:snapshot_command_helper
        |> replace_all ~from:"SNAPSHOT_STARTUP_ENVIRONMENT"
             ~to_:
               (if options.declarations && options.environment then
                  {snap|printf '\0CODEX_SNAPSHOT_POSIX_STARTUP\0%s\0' "$__codex_env_file"
    SNAPSHOT_ENVIRONMENT
    printf '\0'|snap}
                else "")
        |> replace_all ~from:"SNAPSHOT_ENVIRONMENT"
             ~to_:
               (if options.environment then snapshot_environment_script
                else "")
      in
      Some script

let snapshot_capture_script shell_type options =
  capture_script shell_type options Replay_eval

(* Incremental sourcing: sh always Eval, others Source. *)
let snapshot_source_capture_script shell_type options =
  capture_script shell_type options
    (if shell_type = Spawn_env.Shell_sh then Replay_eval else Replay_source)

(* ---- CapturedSnapshot ---- *)

type captured_array = {
  span_start : int;
  span_end : int;
  values : string list; (* raw bytes per element *)
  separator : string; (* raw bytes *)
}

type export_value =
  | Export_plain
  | Export_tied_array of captured_array
  | Export_unparsed_array

type captured_export = {
  source : string;
  key : string;
  value : export_value;
}

type captured_startup_environment = {
  startup_path : string;
  startup_environment : string; (* raw NUL-delimited bytes *)
}

type captured_snapshot = {
  startup_environment : captured_startup_environment option;
  shell_type : shell_type;
  state : string;
  aliases : string;
  exports : captured_export list;
  environment : string; (* raw NUL-delimited bytes *)
}

(* take_record: bytes up to the next NUL; None when no
   boundary remains (incomplete records reject). *)
let take_record remaining =
  match String.index_opt remaining '\000' with
  | None -> None
  | Some i ->
      Some
        ( String.sub remaining 0 i,
          String.sub remaining (i + 1) (String.length remaining - i - 1) )

(* Tied-array detection (zsh only): a flag word after the
   command name containing 'T' among the leading dash
   words. Only tied arrays need syntax decoding; scalar
   values remain native declarations. The CST comes from
   the injected host parser (~parse_shell); a missing or
   error tree, a missing array value, undecodable element
   or separator all degrade to UnparsedArray, never to a
   guessed value. Separator: the array's next named
   sibling -- variable_name text verbatim, any other node
   literal-decoded, absent means ":". *)
let tied_array_value ~parse_shell ~literal_word_bytes shell_type source =
  let tied =
    shell_type = Spawn_env.Shell_zsh
    &&
    let words = split_whitespace source in
    let rec leading = function
      | w :: rest when starts_with ~prefix:"-" w ->
          contains_sub w "T" || leading rest
      | _ -> false
    in
    match words with _ :: rest -> leading rest | [] -> false
  in
  if not tied then Export_plain
  else
    let array =
      match parse_shell source with
      | None -> None
      | Some root ->
          if root.Ts.has_error then None
          else
            match Ts.named_child root 0 with
            | None -> None
            | Some first ->
                List.find_map
                  (fun child ->
                    match Ts.child_by_field_name child "value" with
                    | Some v when v.Ts.kind = "array" -> Some (first, v)
                    | _ -> None)
                  (Ts.named_children first)
    in
    match array with
    | None -> Export_unparsed_array
    | Some (_first, array) ->
        let values =
          let rec go acc = function
            | [] -> Some (List.rev acc)
            | node :: rest -> (
                match literal_word_bytes node source with
                | Some v -> go (v :: acc) rest
                | None -> None)
          in
          go [] (Ts.named_children array)
        in
        (* separator: array.parent().next_named_sibling() *)
        let separator =
          match parse_shell source with
          | None -> None
          | Some root ->
              let rec find_parent node =
                let kids = Ts.named_children node in
                if
                  List.exists
                    (fun k ->
                      k.Ts.kind = "array"
                      && k.Ts.start_byte = array.Ts.start_byte
                      && k.Ts.end_byte = array.Ts.end_byte)
                    kids
                then Some node
                else List.find_map find_parent kids
              in
              (match find_parent root with
              | None -> Some ":"
              | Some parent -> (
                  (* parent's next named sibling needs the
                     grandparent; search one level up *)
                  let rec find_grand node =
                    let kids = Ts.named_children node in
                    if
                      List.exists
                        (fun k ->
                          k.Ts.start_byte = parent.Ts.start_byte
                          && k.Ts.end_byte = parent.Ts.end_byte
                          && k.Ts.kind = parent.Ts.kind)
                        kids
                    then Some node
                    else List.find_map find_grand kids
                  in
                  match find_grand root with
                  | None -> Some ":"
                  | Some grand ->
                      let siblings = Ts.named_children grand in
                      let rec next = function
                        | a :: b :: _
                          when a.Ts.start_byte = parent.Ts.start_byte
                               && a.Ts.end_byte = parent.Ts.end_byte ->
                            Some b
                        | _ :: rest -> next rest
                        | [] -> None
                      in
                      (match next siblings with
                      | None -> Some ":"
                      | Some sep when sep.Ts.kind = "variable_name" ->
                          Ts.node_text source sep
                      | Some sep -> literal_word_bytes sep source)))
        in
        (match (values, separator) with
        | Some values, Some separator ->
            Export_tied_array
              { span_start = array.Ts.start_byte;
                span_end = array.Ts.end_byte; values; separator }
        | _ -> Export_unparsed_array)

(* CapturedSnapshot::parse. Wire: [sh startup marker
   block] state NUL aliases NUL (name NUL declaration
   NUL)* NUL [sh declaration environment NUL-terminated]
   environment. State is cut at the first "# Snapshot
   file" marker (startup noise before it is dropped) and
   must be UTF-8, as must aliases and keys; declarations
   are lossy. Sh set values arrive as bulk environment
   entries and are re-quoted here (try_quote failure
   rejects the whole capture); invalid/PWD/OLDPWD keys
   skip, an entry without '=' rejects. Execution-id
   exports (CODEX_THREAD_ID/CODEX_TOOL_CALL_ID) are
   retained out at the end. *)
let parse_captured_snapshot ~parse_shell ~literal_word_bytes shell_type
    captured =
  if
    not
      (shell_type = Spawn_env.Shell_bash
      || shell_type = Spawn_env.Shell_zsh
      || shell_type = Spawn_env.Shell_sh)
  then None
  else
    let startup_marker = "\000CODEX_SNAPSHOT_POSIX_STARTUP\000" in
    let startup_environment, remaining =
      if shell_type = Spawn_env.Shell_sh then
        match find_sub captured startup_marker with
        | None -> (None, captured)
        | Some start -> (
            let after =
              String.sub captured
                (start + String.length startup_marker)
                (String.length captured - start
                 - String.length startup_marker)
            in
            match take_record after with
            | None -> (None, captured) (* replaced below *)
            | Some (path, rest) ->
                let rec drain rem =
                  match take_record rem with
                  | None -> None
                  | Some ("", rem') -> Some rem'
                  | Some (_, rem') -> drain rem'
                in
                (match drain rest with
                | None -> (None, captured)
                | Some rem' ->
                    let env_len =
                      String.length rest - String.length rem' - 1
                    in
                    ( Some
                        { startup_path = utf8_lossy path;
                          startup_environment =
                            String.sub rest 0 env_len },
                      rem' )))
      else (None, captured)
    in
    (* A present-but-incomplete startup block rejects:
       upstream ?-propagates inside the marker branch. *)
    let startup_incomplete =
      shell_type = Spawn_env.Shell_sh
      && contains_sub captured startup_marker
      && startup_environment = None
    in
    if startup_incomplete then None
    else
      match take_record remaining with
      | None -> None
      | Some (state_raw, remaining) -> (
          match find_sub state_raw "# Snapshot file" with
          | None -> None
          | Some start -> (
              let state =
                String.sub state_raw start
                  (String.length state_raw - start)
              in
              if not (utf8_valid state) then None
              else
                match take_record remaining with
                | None -> None
                | Some (aliases, remaining) ->
                    if not (utf8_valid aliases) then None
                    else
                      let rec records acc remaining =
                        match take_record remaining with
                        | None -> None
                        | Some (key, remaining) ->
                            if not (utf8_valid key) then None
                            else if key = "" then
                              finish acc remaining
                            else
                              (match take_record remaining with
                              | None -> None
                              | Some (decl, remaining) ->
                                  let source = utf8_lossy decl in
                                  let value =
                                    tied_array_value ~parse_shell
                                      ~literal_word_bytes shell_type source
                                  in
                                  records
                                    ({ source; key; value } :: acc)
                                    remaining)
                      and finish acc remaining =
                        if shell_type = Spawn_env.Shell_sh then
                          sh_environment acc remaining
                        else
                          Some (List.rev acc, remaining)
                      and sh_environment acc remaining =
                        match take_record remaining with
                        | None -> None
                        | Some ("", remaining) ->
                            Some (List.rev acc, remaining)
                        | Some (entry, remaining) -> (
                            match String.index_opt entry '=' with
                            | None -> None
                            | Some eq ->
                                let key = String.sub entry 0 eq in
                                if
                                  (not (utf8_valid key))
                                  || key = "" || key = "PWD"
                                  || key = "OLDPWD"
                                  || not
                                       (is_valid_shell_variable_name key)
                                then sh_environment acc remaining
                                else
                                  let value =
                                    utf8_lossy
                                      (String.sub entry (eq + 1)
                                         (String.length entry - eq - 1))
                                  in
                                  (match shlex_try_quote value with
                                  | None -> None
                                  | Some quoted ->
                                      sh_environment
                                        ({ source =
                                             Printf.sprintf "export %s=%s\n"
                                               key quoted;
                                           key; value = Export_plain }
                                         :: acc)
                                        remaining))
                      in
                      (match records [] remaining with
                      | None -> None
                      | Some (exports, environment) ->
                          let exports =
                            List.filter
                              (fun e ->
                                e.key <> Spawn_env.codex_thread_id_env_var
                                && e.key
                                   <> Spawn_env.codex_tool_call_id_env_var)
                              exports
                          in
                          Some
                            { startup_environment; shell_type; state;
                              aliases; exports; environment })))


(* ============================================================ *)
(* 4. render.rs + restore.rs                                    *)
(* ============================================================ *)

(* render_state: native functions/options/aliases; the
   executor restores environment separately. *)
let render_state captured = captured.state ^ captured.aliases

(* render_script: persist only exports admitted by the
   policy. allowed_keys is create_env_from_vars over the
   export names (injected policy filter); explicit
   overrides (policy.set) are supplied by the command
   environment, never retained from captured values. *)
let render_script captured ~allowed_keys ~set_keys =
  let buf = Buffer.create 1024 in
  Buffer.add_string buf (render_state captured);
  Buffer.add_string buf "# exports (native declarations)\n";
  List.iter
    (fun export ->
      if List.mem export.key allowed_keys && not (List.mem export.key set_keys)
      then Buffer.add_string buf export.source)
    captured.exports;
  Buffer.contents buf

type value_part = Value_literal of string | Value_credential of string

type render_value = value_part list

type render_export =
  | Render_captured of string
  | Render_assignment of { declaration : string; value : render_value }
  | Render_array of {
      prefix : string;
      elements : render_value list;
      suffix : string;
    }
  | Render_array_binding of {
      key : string;
      declaration : string;
      suffix : string;
    }

(* Value::render: literal parts shlex-quoted (NUL fails
   the whole render), credential parts as "${key-}";
   empty renders ''. *)
let render_value parts =
  let buf = Buffer.create 64 in
  let ok = ref true in
  List.iter
    (fun part ->
      if !ok then
        match part with
        | Value_literal value -> (
            match shlex_try_quote value with
            | Some q -> Buffer.add_string buf q
            | None -> ok := false)
        | Value_credential key ->
            Buffer.add_string buf (Printf.sprintf "\"${%s-}\"" key))
    parts;
  if not !ok then None
  else
    let out = Buffer.contents buf in
    Some (if out = "" then "''" else out)

(* render(): state+aliases, exports header only when
   exports exist, each export in order. ArrayBinding is
   guarded on the key being set, suffix trimmed of
   trailing whitespace/newlines (trim_end). *)
let render_snapshot ~state ~aliases exports =
  let buf = Buffer.create 1024 in
  Buffer.add_string buf state;
  Buffer.add_string buf aliases;
  if exports <> [] then
    Buffer.add_string buf "# exports (native declarations)\n";
  let ok = ref true in
  List.iter
    (fun export ->
      if !ok then
        match export with
        | Render_captured source -> Buffer.add_string buf source
        | Render_assignment { declaration; value } -> (
            match render_value value with
            | None -> ok := false
            | Some v ->
                Buffer.add_string buf
                  (Printf.sprintf "%s=%s\n" declaration v))
        | Render_array { prefix; elements; suffix } -> (
            let rendered =
              List.fold_left
                (fun acc element ->
                  match (acc, render_value element) with
                  | Some acc, Some v -> Some (v :: acc)
                  | _ -> None)
                (Some []) elements
            in
            match rendered with
            | None -> ok := false
            | Some vs ->
                Buffer.add_string buf
                  (Printf.sprintf "%s(%s)%s" prefix
                     (String.concat " " (List.rev vs))
                     suffix))
        | Render_array_binding { key; declaration; suffix } ->
            let suffix =
              let n = String.length suffix in
              let rec hi i =
                if
                  i > 0
                  && (suffix.[i - 1] = ' ' || suffix.[i - 1] = '\t'
                     || suffix.[i - 1] = '\n' || suffix.[i - 1] = '\r')
                then hi (i - 1)
                else i
              in
              String.sub suffix 0 (hi n)
            in
            Buffer.add_string buf
              (Printf.sprintf "if [ \"${%s+x}\" = x ]; then\n%s%s\nfi\n" key
                 declaration suffix))
    exports;
  if !ok then Some (Buffer.contents buf) else None

let snapshot_brokered_value_env_prefix =
  "CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_VALUE_"

let snapshot_brokered_unset_env_prefix =
  "CODEX_NETWORK_PROXY_SNAPSHOT_BROKERED_UNSET_"

(* build_brokered_credential_exports: restore protected
   copies/unsets after startup+replay, sorted by key,
   invalid variable names skipped. Each restore verifies
   the copy/marker still exists and that the key ends
   equal (value) or empty/unset (unset), exiting 1
   otherwise -- a startup file that clobbers the broker
   copy fails closed. remove_copies unsets the copies
   before the user command; otherwise they survive for
   another replay stage. The whole block runs with
   xtrace suspended and restored. Empty env -> "". *)
let build_brokered_credential_exports env ~remove_copies =
  let collect prefix =
    env
    |> List.filter_map (fun (copy_key, _) ->
           if starts_with ~prefix copy_key then
             let key =
               String.sub copy_key (String.length prefix)
                 (String.length copy_key - String.length prefix)
             in
             if is_valid_shell_variable_name key then Some (key, copy_key)
             else None
           else None)
    |> List.sort compare
  in
  let value_exports =
    collect snapshot_brokered_value_env_prefix
    |> List.map (fun (key, copy_key) ->
           let restore =
             Printf.sprintf
               "if [ -z \"${%s+x}\" ]; then exit 1; fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ] && [ \"${%s}\" != \
                \"${%s}\" ]; then export %s=\"${%s}\" || exit 1; fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ] && [ \"${%s}\" != \
                \"${%s}\" ]; then exit 1; fi"
               copy_key key key key copy_key key copy_key key key key
               copy_key
           in
           if remove_copies then
             Printf.sprintf "%s\nunset %s || exit 1" restore copy_key
           else restore)
    |> String.concat "\n"
  in
  let unset_exports =
    collect snapshot_brokered_unset_env_prefix
    |> List.map (fun (key, marker_key) ->
           let restore =
             Printf.sprintf
               "if [ -z \"${%s+x}\" ]; then exit 1; fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ]; then unset %s || \
                exit 1; fi\n\
                if [ -n \"${%s+x}\" ] && [ -n \"${%s}\" ]; then exit 1; fi"
               marker_key key key key key key
           in
           if remove_copies then
             Printf.sprintf "%s\nunset %s || exit 1" restore marker_key
           else restore)
    |> String.concat "\n"
  in
  let exports =
    [ value_exports; unset_exports ]
    |> List.filter (fun b -> b <> "")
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
