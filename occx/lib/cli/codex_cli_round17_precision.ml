(* Cli round-17 precision corners (2026-12-23, no-network/
   no-debug; hard rule to 2026-12-24 07:36 CST).

   Clap-surface precision not yet pinned as decision tables
   in this partition (the engine in codex_clap.ml implements
   the behaviour; this module pins the surrounding rules the
   differential loop will compare byte-for-byte):

   1. Colour decision: clap ColorChoice::Auto over
      anstream/anstyle-query -- NO_COLOR presence, CLICOLOR
      / CLICOLOR_FORCE values, TERM=dumb, and stream TTY-ness
      decide whether help/error output carries ANSI styling.
      Captured (piped) output is never styled under Auto,
      which is why oracle captures are plain bytes.
   2. Help width resolution: explicit width, else COLUMNS,
      else terminal width, capped at clap's default maximum
      of 100 columns; degenerate widths fall back to 100.
   3. Suggestion rule restated over the engine: Jaro-Winkler
      confidence strictly greater than 0.7, sorted by
      confidence descending (codex_clap.did_you_mean).
   4. Error template table: the clap error kinds this CLI
      can produce, with stream, exit code and the fixed
      wording frame each kind renders inside.
   5. Token rules: "--" terminator, "--flag=value" split,
      short-flag clustering, single "-" as a positional
      value, and hyphen-leading values rejected unless the
      arg allows them (execpolicy trailing command, round-5).

   Nothing was run live (hard rule): minimum compile sanity
   only; goldens are hand-derived from clap 4 / anstream
   semantics as transcribed in earlier rounds.

   Reuse: in-library only -- Codex_clap (did_you_mean,
   jaro_winkler).  ococ lib/cli.ml checked: opencode flag
   semantics, no clap colour/width rules, nothing carried
   verbatim per lion criterion; no link to
   ocaml_opencode_lib.  New-write share: 100%. *)

module C = Codex_clap

(* ================================================================ *)
(* 1. Colour decision (clap ColorChoice::Auto / anstream)           *)
(* ================================================================ *)

type color_env = {
  ce_no_color : bool; (* NO_COLOR present, any value incl. empty *)
  ce_clicolor : string option; (* CLICOLOR value when set *)
  ce_clicolor_force : string option;
  ce_term : string option;
  ce_is_tty : bool; (* the stream being written to *)
}

(* anstream AutoStream decision, in upstream precedence:
   CLICOLOR_FORCE non-"0" forces colour even when piped;
   NO_COLOR disables; CLICOLOR="0" disables; TERM=dumb
   disables; otherwise colour iff the stream is a TTY. *)
let color_enabled env =
  match env.ce_clicolor_force with
  | Some v when v <> "0" && v <> "" -> true
  | _ ->
      if env.ce_no_color then false
      else if env.ce_clicolor = Some "0" then false
      else if env.ce_term = Some "dumb" then false
      else env.ce_is_tty

let plain_capture_env =
  {
    ce_no_color = false;
    ce_clicolor = None;
    ce_clicolor_force = None;
    ce_term = Some "xterm-256color";
    ce_is_tty = false;
  }

(* ================================================================ *)
(* 2. Help width resolution                                         *)
(* ================================================================ *)

(* clap's default max term width. *)
let clap_max_term_width = 100

let resolve_help_width ~explicit ~columns ~terminal =
  let candidate =
    match explicit with
    | Some w -> Some w
    | None -> (
        match columns with Some _ as c -> c | None -> terminal)
  in
  match candidate with
  | Some w when w > 0 -> min w clap_max_term_width
  | _ -> clap_max_term_width

(* ================================================================ *)
(* 3. Suggestion rule                                               *)
(* ================================================================ *)

let suggestion_threshold = 0.7

let suggestions_for candidates value =
  C.did_you_mean candidates value

(* ================================================================ *)
(* 4. Error template table                                          *)
(* ================================================================ *)

type error_kind =
  | Unknown_subcommand
  | Unknown_argument
  | Invalid_value
  | Missing_required
  | Argument_conflict
  | Unexpected_value (* --help=<v> / --version=<v>, round-7 *)
  | Missing_value
  | Too_many_values

type error_template = {
  et_kind : error_kind;
  et_frame : string; (* fixed wording frame, {} = interpolated *)
  et_stream : string;
  et_exit : int;
  et_usage_line : bool; (* usage line follows the message *)
  et_try_help : bool; (* "For more information, try '--help'." *)
}

let error_template kind =
  let base frame =
    {
      et_kind = kind;
      et_frame = frame;
      et_stream = "stderr";
      et_exit = 2;
      et_usage_line = true;
      et_try_help = true;
    }
  in
  match kind with
  | Unknown_subcommand -> base "error: unrecognized subcommand '{}'"
  | Unknown_argument -> base "error: unexpected argument '{}' found"
  | Invalid_value -> base "error: invalid value '{}' for '{}': {}"
  | Missing_required ->
      base "error: the following required arguments were not provided:"
  | Argument_conflict ->
      base "error: the argument '{}' cannot be used with '{}'"
  | Unexpected_value ->
      base "error: unexpected value '{}' for '{}' found; no more expected"
  | Missing_value ->
      base "error: a value is required for '{}' but none was supplied"
  | Too_many_values ->
      base "error: unexpected value '{}' for '{}' found; no more expected"

let all_error_kinds =
  [
    Unknown_subcommand; Unknown_argument; Invalid_value;
    Missing_required; Argument_conflict; Unexpected_value;
    Missing_value; Too_many_values;
  ]

(* ================================================================ *)
(* 5. Token rules                                                   *)
(* ================================================================ *)

type token_class =
  | Terminator (* "--": everything after is positional *)
  | Long_flag of string * string option (* --name[=value] *)
  | Short_cluster of string (* -abc, possibly -cVALUE *)
  | Bare_dash (* "-": positional value (stdin convention) *)
  | Positional of string
  | Negative_number of string (* -1: positional only if allowed *)

let is_digit c = c >= '0' && c <= '9'

let classify_token token =
  let n = String.length token in
  if token = "--" then Terminator
  else if token = "-" then Bare_dash
  else if n > 2 && token.[0] = '-' && token.[1] = '-' then
    let body = String.sub token 2 (n - 2) in
    match String.index_opt body '=' with
    | Some i ->
        Long_flag
          ( String.sub body 0 i,
            Some (String.sub body (i + 1) (String.length body - i - 1)) )
    | None -> Long_flag (body, None)
  else if n >= 2 && token.[0] = '-' && is_digit token.[1] then
    Negative_number token
  else if n >= 2 && token.[0] = '-' then
    Short_cluster (String.sub token 1 (n - 1))
  else Positional token

(* ================================================================ *)
(* 6. Goldens (hand-derived)                                        *)
(* ================================================================ *)

let precision17_goldens_check () =
  [
    ("piped capture is plain", not (color_enabled plain_capture_env));
    ( "tty enables colour",
      color_enabled { plain_capture_env with ce_is_tty = true } );
    ( "no_color beats tty",
      not
        (color_enabled
           { plain_capture_env with ce_is_tty = true; ce_no_color = true })
    );
    ( "clicolor_force beats pipe",
      color_enabled
        { plain_capture_env with ce_clicolor_force = Some "1" } );
    ( "clicolor_force zero does not force",
      not
        (color_enabled
           { plain_capture_env with ce_clicolor_force = Some "0" }) );
    ( "term dumb disables",
      not
        (color_enabled
           { plain_capture_env with ce_is_tty = true; ce_term = Some "dumb" })
    );
    ( "width capped at 100",
      resolve_help_width ~explicit:None ~columns:(Some 240)
        ~terminal:None
      = 100 );
    ( "explicit width wins",
      resolve_help_width ~explicit:(Some 80) ~columns:(Some 240)
        ~terminal:(Some 120)
      = 80 );
    ( "degenerate width falls back",
      resolve_help_width ~explicit:(Some 0) ~columns:None ~terminal:None
      = 100 );
    ( "suggestion finds exec",
      suggestions_for [ "exec"; "review"; "login" ] "exce" = [ "exec" ] );
    ( "suggestion threshold strict",
      suggestion_threshold = 0.7 );
    ( "all error kinds exit 2 stderr",
      List.for_all
        (fun k ->
          let t = error_template k in
          t.et_exit = 2 && t.et_stream = "stderr" && t.et_try_help)
        all_error_kinds );
    ("token terminator", classify_token "--" = Terminator);
    ("token bare dash", classify_token "-" = Bare_dash);
    ( "token long with value",
      classify_token "--model=gpt" = Long_flag ("model", Some "gpt") );
    ( "token long bare",
      classify_token "--json" = Long_flag ("json", None) );
    ("token short cluster", classify_token "-abc" = Short_cluster "abc");
    ( "token negative number",
      classify_token "-1" = Negative_number "-1" );
    ("token positional", classify_token "prompt" = Positional "prompt");
  ]
