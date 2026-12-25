(* Exec-policy loading + approval gate probes (sandbox
   full-logic scan, config line).  Upstream correspondence:
   - policy_files/collect_policy_files/load_exec_policy/
     load_exec_policy_with_warning: core/src/exec_policy.rs
   - RequirementsExecPolicyToml::to_policy:
     config/src/requirements_exec_policy.rs
   - Evaluation most-restrictive decision, prompt_is_rejected_
     by_policy, dangerous unmatched heuristics:
     execpolicy/src/policy.rs, core/src/exec_policy.rs *)

module P = Occx_lib.Codex_permission
module Cfg = Codex_config.Codex_config_toml_types
module T = Codex_config.Codex_toml

let failures = ref 0
let checks = ref 0

let check name cond =
  incr checks;
  if not cond then begin
    incr failures;
    Printf.printf "FAIL: %s\n%!" name
  end

let tmp_counter = ref 0

let make_tmp () =
  incr tmp_counter;
  let dir =
    Printf.sprintf "%s/occx-permission-probe-%d-%d"
      (Filename.get_temp_dir_name ()) (Unix.getpid ()) !tmp_counter
  in
  Unix.mkdir dir 0o755;
  dir

let write_file path contents =
  let oc = open_out_bin path in
  output_string oc contents;
  close_out oc

let key cmd =
  {
    P.command = cmd;
    cwd = "/tmp";
    tty = false;
    sandbox_permissions = "use_default";
    additional_permissions = "";
  }

let eval session ~approval ~cmd ~escalated =
  P.evaluate_command session ~approval ~cmd ~key:(key cmd) ~escalated

let granular ~sandbox_approval ~rules =
  Cfg.Granular
    {
      Cfg.sandbox_approval;
      rules;
      skill_approval = false;
      request_permissions = false;
      mcp_elicitations = false;
    }

let session_with_rules contents =
  let home = make_tmp () in
  Unix.mkdir (home ^ "/rules") 0o755;
  write_file (home ^ "/rules/default.rules") contents;
  let session = P.create_session () in
  (match
     P.load_exec_policy session ~folders:[ home ] ~requirements:None
   with
  | Ok None -> ()
  | Ok (Some w) -> Printf.printf "unexpected warning: %s\n%!" w
  | Error e -> Printf.printf "unexpected load error: %s\n%!" e);
  session

let () =
  (* rules files actually load: forbidden beats base allow *)
  let s =
    session_with_rules
      "prefix_rule(pattern=[\"git\", \"push\"], decision=\"forbidden\")\n"
  in
  check "forbidden rule denies under on-request"
    (eval s ~approval:Cfg.On_request ~cmd:"git push origin"
       ~escalated:false
     = P.Deny);
  check "forbidden rule denies under never"
    (eval s ~approval:Cfg.Never ~cmd:"git push" ~escalated:false
     = P.Deny);
  check "unmatched command still allowed on-request"
    (eval s ~approval:Cfg.On_request ~cmd:"git status" ~escalated:false
     = P.Allow);
  (* most restrictive wins regardless of order *)
  let s =
    session_with_rules
      "prefix_rule(pattern=[\"git\"], decision=\"forbidden\")\n\
       prefix_rule(pattern=[\"git\", \"push\"], decision=\"allow\")\n"
  in
  check "later allow does not override forbidden"
    (eval s ~approval:Cfg.On_request ~cmd:"git push" ~escalated:false
     = P.Deny);
  let s =
    session_with_rules
      "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n\
       prefix_rule(pattern=[\"git\", \"push\"], decision=\"prompt\")\n"
  in
  check "prompt beats allow"
    (eval s ~approval:Cfg.On_request ~cmd:"git push" ~escalated:false
     = P.Ask);
  check "prompt rule auto-rejected under never"
    (eval s ~approval:Cfg.Never ~cmd:"git push" ~escalated:false
     = P.Deny);
  check "prompt rule auto-rejected when granular.rules=false"
    (eval s
       ~approval:(granular ~sandbox_approval:true ~rules:false)
       ~cmd:"git push" ~escalated:false
     = P.Deny);
  check "prompt rule asks when granular.rules=true"
    (eval s
       ~approval:(granular ~sandbox_approval:false ~rules:true)
       ~cmd:"git push" ~escalated:false
     = P.Ask);
  (* allow rule satisfies untrusted and escalation *)
  let s =
    session_with_rules
      "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n"
  in
  check "allow rule satisfies unless-trusted"
    (eval s ~approval:Cfg.Unless_trusted ~cmd:"ls -la" ~escalated:false
     = P.Allow);
  check "unmatched asks under unless-trusted"
    (eval s ~approval:Cfg.Unless_trusted ~cmd:"pwd" ~escalated:false
     = P.Ask);
  check "allow rule permits escalation under never"
    (eval s ~approval:Cfg.Never ~cmd:"ls" ~escalated:true = P.Allow);
  (* unmatched escalation *)
  let empty = P.create_session () in
  check "unmatched escalation denied under never"
    (eval empty ~approval:Cfg.Never ~cmd:"ls" ~escalated:true = P.Deny);
  check "unmatched escalation asks on-request"
    (eval empty ~approval:Cfg.On_request ~cmd:"ls" ~escalated:true
     = P.Ask);
  check "unmatched escalation denied granular sandbox_approval=false"
    (eval empty
       ~approval:(granular ~sandbox_approval:false ~rules:true)
       ~cmd:"ls" ~escalated:true
     = P.Deny);
  check "unmatched non-escalated allowed granular"
    (eval empty
       ~approval:(granular ~sandbox_approval:false ~rules:false)
       ~cmd:"ls" ~escalated:false
     = P.Allow);
  (* dangerous unmatched: never forbids, others prompt *)
  check "dangerous denied under never"
    (eval empty ~approval:Cfg.Never ~cmd:"rm -rf /" ~escalated:false
     = P.Deny);
  check "dangerous asks on-request"
    (eval empty ~approval:Cfg.On_request ~cmd:"rm -rf /"
       ~escalated:false
     = P.Ask);
  check "dangerous asks granular sandbox_approval=false"
    (eval empty
       ~approval:(granular ~sandbox_approval:false ~rules:false)
       ~cmd:"rm -rf /" ~escalated:false
     = P.Ask);
  (* sorted multi-file load, non-.rules ignored, subdirs ignored *)
  check "collect sorted rules files only"
    (let home = make_tmp () in
     Unix.mkdir (home ^ "/rules") 0o755;
     write_file (home ^ "/rules/b.rules")
       "prefix_rule(pattern=[\"b\"], decision=\"forbidden\")\n";
     write_file (home ^ "/rules/a.rules")
       "prefix_rule(pattern=[\"a\"], decision=\"forbidden\")\n";
     write_file (home ^ "/rules/ignore.txt")
       "prefix_rule(pattern=[\"c\"], decision=\"forbidden\")\n";
     Unix.mkdir (home ^ "/rules/sub.rules") 0o755;
     P.collect_policy_files home
     = Ok [ home ^ "/rules/a.rules"; home ^ "/rules/b.rules" ]);
  check "missing rules dir is empty"
    (P.collect_policy_files (make_tmp ()) = Ok []);
  (* layer order: both folders contribute *)
  check "user and project folders both load"
    (let user = make_tmp () in
     let project = make_tmp () in
     Unix.mkdir (user ^ "/rules") 0o755;
     Unix.mkdir (project ^ "/rules") 0o755;
     write_file (user ^ "/rules/default.rules")
       "prefix_rule(pattern=[\"a\"], decision=\"allow\")\n";
     write_file (project ^ "/rules/default.rules")
       "prefix_rule(pattern=[\"a\"], decision=\"forbidden\")\n";
     let session = P.create_session () in
     match
       P.load_exec_policy session ~folders:[ user; project ]
         ~requirements:None
     with
     | Ok None ->
         eval session ~approval:Cfg.On_request ~cmd:"a x"
           ~escalated:false
         = P.Deny
     | _ -> false);
  (* parse error degrades to requirements-only with warning *)
  check "parse error keeps requirements overlay"
    (let home = make_tmp () in
     Unix.mkdir (home ^ "/rules") 0o755;
     write_file (home ^ "/rules/bad.rules") "prefix_rule(pattern=[\n";
     write_file (home ^ "/rules/good.rules")
       "prefix_rule(pattern=[\"ls\"], decision=\"allow\")\n";
     let requirements =
       match
         T.parse
           "[[rules.prefix_rules]]\npattern = [{token = \"git\"}, \
            {token = \"push\"}]\ndecision = \"forbidden\"\n"
       with
       | Ok v -> Some v
       | Error _ -> None
     in
     let session = P.create_session () in
     match
       P.load_exec_policy session ~folders:[ home ] ~requirements
     with
     | Ok (Some _warning) ->
         eval session ~approval:Cfg.On_request ~cmd:"git push"
           ~escalated:false
         = P.Deny
         && eval session ~approval:Cfg.Unless_trusted ~cmd:"ls"
              ~escalated:false
            = P.Ask
     | _ -> false);
  (* requirements overlay: forbidden cannot be diluted by allow *)
  check "requirements forbidden beats user allow"
    (let home = make_tmp () in
     Unix.mkdir (home ^ "/rules") 0o755;
     write_file (home ^ "/rules/default.rules")
       "prefix_rule(pattern=[\"git\"], decision=\"allow\")\n";
     let requirements =
       match
         T.parse
           "[[rules.prefix_rules]]\npattern = [{token = \"git\"}]\n\
            decision = \"forbidden\"\n"
       with
       | Ok v -> Some v
       | Error _ -> None
     in
     let session = P.create_session () in
     match
       P.load_exec_policy session ~folders:[ home ] ~requirements
     with
     | Ok None ->
         eval session ~approval:Cfg.Never ~cmd:"git status"
           ~escalated:false
         = P.Deny
     | _ -> false);
  (* requirements negative probes *)
  let requirements_error src =
    match T.parse src with
    | Ok v -> (
        match P.requirements_policy v with
        | Error _ -> true
        | Ok _ -> false)
    | Error _ -> false
  in
  check "requirements allow decision rejected"
    (requirements_error
       "[[rules.prefix_rules]]\npattern = [{token = \"git\"}]\n\
        decision = \"allow\"\n");
  check "requirements missing decision rejected"
    (requirements_error
       "[[rules.prefix_rules]]\npattern = [{token = \"git\"}]\n");
  check "requirements empty pattern rejected"
    (requirements_error
       "[[rules.prefix_rules]]\npattern = []\ndecision = \"forbidden\"\n");
  check "requirements empty prefix_rules rejected"
    (requirements_error "[rules]\nprefix_rules = []\n");
  check "requirements token+any_of rejected"
    (requirements_error
       "[[rules.prefix_rules]]\npattern = [{token = \"git\", any_of = \
        [\"git\"]}]\ndecision = \"forbidden\"\n");
  check "requirements any_of alternatives match"
    (match
       T.parse
         "[[rules.prefix_rules]]\npattern = [{any_of = [\"git\", \
          \"hg\"]}, {token = \"push\"}]\ndecision = \"prompt-user\"\n"
     with
    | Ok v -> (
        match P.requirements_policy v with
        | Ok policy ->
            let session = P.create_session () in
            session.P.execpolicy <- policy;
            eval session ~approval:Cfg.On_request ~cmd:"hg push"
              ~escalated:false
            = P.Ask
        | Error _ -> false)
    | Error _ -> false);

  Printf.printf "%d checks, %d failures\n%!" !checks !failures;
  if !failures > 0 then exit 1
