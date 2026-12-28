(* format_env_display body/test divergence goldens
   (2026-12-23, no-network/no-debug; hard rule to
   2026-12-24 07:36 CST).

   Upstream: utils/cli/src/format_env_display.rs (72 lines,
   52baeae).  The body masks every env-var name as
   NAME=***** and joins with ", ", "-" when empty.  Two of
   its four unit tests expect a different, older shape --
   only the first var, rendered NAME=<redacted> -- so the
   upstream test suite disagrees with its own body.  Per
   lion policy the body wins; this module pins both sides
   as goldens so the differential loop can tell a real
   regression from the registered divergence.  Callers:
   cli/src/mcp_cmd.rs (two sites, env display column).

   Reuse: in-library Codex_cli_utils_options.
   format_env_display (the transcribed body) is the
   function under test; ococ has no env-display masking
   counterpart, nothing carried verbatim; no link to
   ocaml_opencode_lib.  Values in fixtures are synthetic
   ("one"/"two"/"/tmp"); masking means real values never
   reach output.  New-write share: 100%. *)

module U = Codex_cli_utils_options

type env_display_case = {
  ed_name : string;
  ed_env : (string * string) list option;
  ed_vars : string list;
  ed_body_expected : string; (* what the body produces *)
  ed_test_expected : string; (* what upstream test asserts *)
  ed_diverges : bool;
}

let env_display_cases =
  [
    {
      ed_name = "returns_dash_when_empty (None)";
      ed_env = None;
      ed_vars = [];
      ed_body_expected = "-";
      ed_test_expected = "-";
      ed_diverges = false;
    };
    {
      ed_name = "returns_dash_when_empty (empty map)";
      ed_env = Some [];
      ed_vars = [];
      ed_body_expected = "-";
      ed_test_expected = "-";
      ed_diverges = false;
    };
    {
      ed_name = "formats_sorted_env_pairs";
      ed_env = Some [ ("B", "two"); ("A", "one") ];
      ed_vars = [];
      ed_body_expected = "A=*****, B=*****";
      ed_test_expected = "A=*****, B=*****";
      ed_diverges = false;
    };
    {
      (* Test name says dollar prefix; expectation has no
         dollar and drops PATH entirely. *)
      ed_name = "formats_env_vars_with_dollar_prefix";
      ed_env = None;
      ed_vars = [ "TOKEN"; "PATH" ];
      ed_body_expected = "TOKEN=*****, PATH=*****";
      ed_test_expected = "TOKEN=<redacted>";
      ed_diverges = true;
    };
    {
      ed_name = "combines_env_pairs_and_vars";
      ed_env = Some [ ("HOME", "/tmp") ];
      ed_vars = [ "TOKEN" ];
      ed_body_expected = "HOME=*****, TOKEN=*****";
      ed_test_expected = "HOME=*****, TOKEN=<redacted>";
      ed_diverges = true;
    };
  ]

(* Extra precision arms the upstream tests do not cover,
   derived from the body alone: duplicate var names are
   kept in order, env pairs sort by key byte order, an
   empty-string var name renders as "=*****", vars are
   never sorted or deduplicated. *)
let env_display_precision_cases =
  [
    (None, [ "B"; "A"; "B" ], "B=*****, A=*****, B=*****");
    (Some [ ("a", "1"); ("A", "2") ], [], "A=*****, a=*****");
    (None, [ "" ], "=*****");
    (Some [], [ "X" ], "X=*****");
  ]

let env_display_goldens_check () =
  [
    ("5 upstream assertions pinned",
     List.length env_display_cases = 5);
    ("2 divergent assertions",
     List.length (List.filter (fun c -> c.ed_diverges) env_display_cases)
     = 2);
    ( "body matches body goldens",
      List.for_all
        (fun c ->
          U.format_env_display c.ed_env c.ed_vars = c.ed_body_expected)
        env_display_cases );
    ( "non-divergent tests agree with body",
      List.for_all
        (fun c ->
          c.ed_diverges || c.ed_body_expected = c.ed_test_expected)
        env_display_cases );
    ( "precision arms match body",
      List.for_all
        (fun (env, vars, expected) ->
          U.format_env_display env vars = expected)
        env_display_precision_cases );
    ( "values never leak",
      U.format_env_display (Some [ ("K", "secret-value") ]) []
      = "K=*****" );
  ]
