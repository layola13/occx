(* par361: sidebar/tabs/diff/form/mini rescan vs opencode
   v2.6.6 (util/form.ts formValidateValue, cli-rs ui/form.rs
   validate/email/date_time + api-types js.rs parse_url,
   feature-plugins/system/diff-viewer.tsx body Match and
   cli-rs diffs/view.rs body; read as text only). Sidebar
   sections/footer, session-tabs-model and the diff file tree
   rescanned: already match (par349/par357).

   Gaps fixed, all in the shared Auth_login format helpers
   behind the session form, mini form, connect and auth forms:
   - email: the domain dot needs text on both sides of some
     dot ("a@.com", "a@com.", "a@." passed) and \s is the JS
     whitespace set, not just the space (tab/NBSP/FEFF passed).
   - date-time: any suffix after T/space passed ("...T",
     "...Tgarbage", "2026-01-01 25:99"); the time, fractional
     seconds and zone are now fully checked.
   - uri: WHATWG new URL trims C0/space, drops tab/LF/CR,
     accepts an empty opaque rest ("a:") and requires a host
     plus a port <= 65535 for the special schemes ("http://",
     "https://example.com:99999" passed, " https://x.co "
     failed).
   - diff: a whitespace-only patch is truthy / non-empty
     upstream and renders as a diff; the port trimmed it into
     the "No patch available" fallback. *)

open Ocaml_opencode_lib

module S = Mini_service

let check name cond = if not cond then failwith ("par361: " ^ name)

(* --- form email (util/form.ts + ui/form.rs) --- *)

let () =
  let email = S.form_field ~key:"e" ~format:"email" S.F_string in
  let v value = S.form_validate_value email (Some (S.Str value)) in
  let bad = Some "Expected an email address" in
  check "email ok" (v "a@b.co" = None);
  check "email dot needs left text" (v "a@.com" = bad);
  check "email dot needs right text" (v "a@com." = bad);
  check "email bare dot domain" (v "a@." = bad);
  check "email double dot domain" (v "a@.." = bad);
  check "email later dot counts" (v "a@.a.b" = None);
  check "email trailing double dot counts" (v "a@a.." = None);
  check "email tab rejected" (v "a\t@b.co" = bad);
  check "email newline rejected" (v "a@b\n.co" = bad);
  check "email nbsp rejected" (v "a\u{a0}@b.co" = bad);
  check "email feff passes (par425)" (v "\u{feff}a@b.co" = None);
  check "email ideographic space rejected" (v "a@b\u{3000}.co" = bad);
  check "email two at signs" (v "a@b@c.co" = bad);
  check "email empty local" (v "@b.co" = bad)

(* --- form date-time --- *)

let () =
  let dt = S.form_field ~key:"t" ~format:"date-time" S.F_string in
  let v value = S.form_validate_value dt (Some (S.Str value)) in
  let bad = Some "Expected a date and time" in
  check "date only" (v "2026-01-01" = None);
  check "date-time hh:mm" (v "2026-01-01T12:00" = None);
  check "date-time seconds" (v "2026-01-01T12:00:30" = None);
  check "date-time fraction zone" (v "2026-01-01T12:00:30.25Z" = None);
  check "date-time offset" (v "2026-01-01T12:00:30+02:00" = None);
  check "date-time offset no colon" (v "2026-01-01T12:00:30-0530" = bad);
  check "date-time space seconds" (v "2026-01-01 12:00:30" = None);
  check "date-time bare separator" (v "2026-01-01T" = bad);
  check "date-time garbage suffix" (v "2026-01-01Tgarbage" = bad);
  check "date-time hour range" (v "2026-01-01 25:00:00" = bad);
  check "date-time minute range" (v "2026-01-01T12:60" = bad);
  check "date-time leap second" (v "2026-01-01T12:00:60" = None);
  check "date-time trailing garbage" (v "2026-01-01T12:00:00xyz" = bad);
  check "date-time fraction needs digits" (v "2026-01-01T12:00:00.Z" = bad);
  check "date-time bad date" (v "2026-02-30T12:00" = bad);
  check "date-time zone range" (v "2026-01-01T12:00:00+24:00" = bad)

(* --- form uri (WHATWG new URL) --- *)

let () =
  let uri = S.form_field ~key:"u" ~format:"uri" S.F_string in
  let v value = S.form_validate_value uri (Some (S.Str value)) in
  let bad = Some "Expected a URL" in
  check "uri https" (v "https://example.com/path?q=1" = None);
  check "uri trimmed" (v "  https://example.com  " = None);
  check "uri tab dropped" (v "https://exa\tmple.com" = None);
  check "uri opaque empty" (v "a:" = None);
  check "uri opaque" (v "mailto:a@b.co" = None);
  check "uri file" (v "file:///tmp/x" = None);
  check "uri special no slashes" (v "http:example.com" = None);
  check "uri special backslashes" (v "https:\\\\example.com" = None);
  check "uri userinfo port" (v "https://user@example.com:8080/" = None);
  check "uri ipv6 port" (v "https://[::1]:8080/" = None);
  check "uri no scheme" (v "example.com" = bad);
  check "uri scheme relative" (v "//example.com" = bad);
  check "uri special empty host" (v "http://" = bad);
  check "uri special empty host port" (v "https://:8080" = bad);
  check "uri port too large" (v "https://example.com:99999" = bad);
  check "uri port not numeric" (v "https://example.com:abc" = bad);
  check "uri host space" (v "https://exa mple.com" = bad);
  check "uri digit scheme" (v "1http://example.com" = bad)

(* the session form shares the same helpers *)
let () =
  let field =
    Form_present.make_field ~key:"e" ~format:"email" "string"
  in
  let view = Form_present.create_view ~title:"T" ~fields:[ field ] in
  let view =
    { view with Form_present.answers = [ (field.key, Json.String "a@.") ] }
  in
  check "session form email dot"
    (Form_present.validate_field view field
     = Some "Expected an email address")

(* --- diff whitespace-only patch --- *)

let diff_file file patch status : Tui_feature.diff_file =
  { file; patch; additions = 0; deletions = 0; status }

let () =
  check "diff whitespace patch renders"
    (Tui_feature.diff_file_fallback ~mode:"working"
       (diff_file "a.ml" "  \n\n" "modified")
     = None);
  check "diff empty patch fallback"
    (Tui_feature.diff_file_fallback ~mode:"working"
       (diff_file "a.ml" "" "modified")
     = Some "No patch available for this file.");
  check "diff deleted image still fallback"
    (Tui_feature.diff_file_fallback ~mode:"working"
       (diff_file "img.png" "  \n" "deleted")
     = Some
         "Deleted image. The previous revision is not available for \
          preview.");
  print_endline "test_par361 ok"
