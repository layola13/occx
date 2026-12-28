(* par419: dialogs/palette/connect/model rescan vs opencode
   v2.6.6 (cli-rs dialogs/model.rs, dialogs/usage.rs,
   dialogs/automations/format.rs + mod.rs, read as text only;
   par415 items avoided).

   Gaps fixed:
   - Model tier/unversioned alphanumeric: Rust
     char::is_alphanumeric counts the number forms inside the
     punctuation blocks (superscripts, fractions, roman and
     circled numerals) and excludes format/space characters
     outside them (no-break space, byte-order mark, variation
     selectors, supplemental punctuation). The replica had
     both sides backwards, so a version group split or merged
     on those characters.
   - Usage left: (limit - spent).max(0.0) is Rust f64::max,
     which returns the non-NaN side; an infinite limit met by
     infinite spend (1e999 in the payload) leaves 0 and reads
     Reached, where OCaml max kept NaN and read Plenty.
   - Automations words: trim/split_whitespace are Rust
     Unicode whitespace (a no-break space separates cron and
     interval fields); the interval unit drops every trailing
     s (trim_end_matches), its count parses and prints as a
     Rust f64 (no hex/underscores, never an exponent); cron
     fields parse as u32 (a leading + reads, 0x/underscore
     spellings and a step past u32::MAX refuse); row order
     names compare by locale_compare, not lowercase bytes.
   - Automations output: lines() strips a \r\n terminator,
     the delivered session id rejects any Unicode whitespace
     (and a bare "ses_" still names it), and output trim_end
     is Rust whitespace. *)

open Ocaml_opencode_lib

let check name cond = if not cond then failwith ("par419: " ^ name)

let eq name expected actual =
  if expected <> actual then
    failwith
      (Printf.sprintf "par419: %s: expected %S, got %S" name expected actual)

(* --- model unversioned alphanumeric (dialogs/model.rs) --- *)

let () =
  eq "superscript two is a word character" "gpt\xc2\xb2 sol"
    (Tui_dialog.model_unversioned "GPT\xc2\xb2 Sol");
  eq "circled one is a word character" "model \xe2\x91\xa0"
    (Tui_dialog.model_unversioned "Model \xe2\x91\xa0");
  eq "roman numeral is a word character" "gpt \xe2\x85\xbb"
    (Tui_dialog.model_unversioned "GPT \xe2\x85\xab");
  eq "no-break space separates" "gpt sol"
    (Tui_dialog.model_unversioned "GPT\xc2\xa0Sol");
  eq "byte-order mark separates" "gpt sol"
    (Tui_dialog.model_unversioned "GPT\xef\xbb\xbfSol");
  eq "two-em dash separates" "gpt sol"
    (Tui_dialog.model_unversioned "GPT\xe2\xb8\xbaSol");
  eq "variation selector separates" "gpt sol"
    (Tui_dialog.model_unversioned "GPT\xef\xb8\x8fSol")

(* --- usage left NaN (dialogs/usage.rs) --- *)

let () =
  let budget limit spent : Usage_limits.budget =
    {
      id = "b1";
      limit;
      spent;
      scope = "combined";
      per = "set";
      coverage = "all";
      models = [];
      vendors = [];
      input_price_at_least = None;
      picked = false;
      shared = false;
      resets_at = 0;
    }
  in
  let info budgets : Usage_limits.info =
    {
      workspace_id = "w1";
      workspace_name = None;
      usage_url = "";
      go = None;
      budgets;
    }
  in
  let model : Tui_screens.limited_model =
    {
      limited_id = "m1";
      limited_provider_id = "opencode";
      limited_cost_input = [ 1. ];
      limited_context = 1000;
    }
  in
  let provider = Some ("opencode", Some "opencode") in
  (match
     Tui_screens.model_usage_of
       (info [ budget Float.infinity Float.infinity ])
       model provider
   with
   | Some usage ->
       check "infinite limit and spend leave 0" (usage.usage_left = 0.);
       check "and read Reached"
         (Tui_screens.usage_level_of usage model
          = Tui_screens.Usage_reached)
   | None -> failwith "par419: expected usage");
  match
    Tui_screens.model_usage_of (info [ budget 10. 3. ]) model provider
  with
  | Some usage -> check "ordinary left stands" (usage.usage_left = 7.)
  | None -> failwith "par419: expected usage"

(* --- automations words (dialogs/automations/format.rs) --- *)

let row ?(name = "job") ?last_output trigger : Tui_automations.row =
  {
    id = "auto1";
    name;
    directory = "/tmp";
    trigger;
    action = Tui_automations.Shell "true";
    status = Tui_automations.Active;
    next_due_at = None;
    run_count = 1;
    last_run_at = None;
    last_outcome = None;
    last_output;
    expires = None;
    running = false;
  }

let schedule trigger =
  Tui_automations.schedule (row trigger) (Tui_automations.Fixed 0)

let () =
  let every text = schedule (Tui_automations.Every text) in
  eq "unit drops every trailing s" "Every 2 hours" (every "2 hourss");
  eq "small count prints without exponent" "Every 0.00001 hours"
    (every "0.00001 hours");
  eq "large fractional count prints whole" "Every 1234567.5 minutes"
    (every "1234567.5 minutes");
  eq "huge count prints every digit"
    "Every 1000000000000000000000 hours"
    (every "1000000000000000000000 hours");
  eq "underscore count is not a number" "Every 1_000 hours"
    (every "1_000 hours");
  eq "hex count is not a number" "Every 0x10 hours" (every "0x10 hours");
  eq "no-break space separates interval fields" "Every 15 minutes"
    (every "\xc2\xa015\xc2\xa0minutes\xc2\xa0");
  let cron text = schedule (Tui_automations.Cron text) in
  eq "vertical tab separates cron fields" "Every day at 9:00 AM"
    (cron "0\x0b9 * * *");
  eq "cron values take a leading plus" "Every day at 9:00 AM"
    (cron "+0 +9 * * *");
  eq "cron step past u32 refuses" "Cron */4294967296 * * * *"
    (cron "*/4294967296 * * * *");
  eq "cron day hex refuses" "Cron 0 9 0x5 * *" (cron "0 9 0x5 * *");
  eq "cron month hex refuses" "Cron 0 9 * */0x3 *"
    (cron "0 9 * */0x3 *");
  eq "cron month step takes a leading plus"
    "Every 3 months on day 5 at 9:00 AM" (cron "0 9 5 */+3 *");
  (* order: locale_compare ranks _ before - *)
  let a = row ~name:"a-b" (Tui_automations.Every "1 hours") in
  let b = row ~name:"a_b" (Tui_automations.Every "1 hours") in
  check "a_b orders before a-b" (Tui_automations.order_compare b a < 0);
  check "a-b orders after a_b" (Tui_automations.order_compare a b > 0)

(* --- automations output (format.rs run_session/output) --- *)

let () =
  let session output =
    Tui_automations.run_session
      (row ~last_output:output (Tui_automations.Every "1 hours"))
  in
  check "crlf delivery line names the session"
    (session "Prompted ses_abc\r\nrest" = Some "ses_abc");
  check "bare ses_ still names it" (session "Prompted ses_" = Some "ses_");
  check "no-break space in the id refuses"
    (session "Prompted ses_a\xc2\xa0b" = None);
  let output text =
    Tui_automations.output_text
      (row ~last_output:text (Tui_automations.Every "1 hours"))
  in
  check "delivery line dropped, trailing nbsp trimmed"
    (output "Prompted ses_abc\r\nhello\xc2\xa0" = Some "hello");
  check "trailing vertical tab trimmed"
    (output "hello\x0b" = Some "hello");
  check "nbsp in delivered id keeps the whole output"
    (output "Prompted ses_a\xc2\xa0b\nhello"
     = Some "Prompted ses_a\xc2\xa0b\nhello");
  eq "fix prompt trims rust whitespace"
    "Fix the failing automation \xe2\x80\x9cjob\xe2\x80\x9d (auto1).\n\n\
     Error:\nboom"
    (Tui_automations.fix_prompt
       (row ~last_output:"\xc2\xa0boom\xc2\xa0"
          (Tui_automations.Every "1 hours")))
