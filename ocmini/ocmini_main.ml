(* ocmini: standalone single binary, separate from occ (occ
   behavior untouched). Full opencode flow -- complete system
   prompt, tools, network assembly, session/provider/tool/mcp/
   plugin/config/catalog -- by linking the occ core library;
   only the frontend differs: waterfall + input box, rule-based
   voice-rehearsal commands, error explanations. Transport is
   occ's existing one (external sqrequest discovery, same as
   occ; no embedded sqrequest). *)

let () =
  (try Sys.set_signal Sys.sigpipe Sys.Signal_ignore with Invalid_argument _ -> ());
  Ocaml_opencode_lib.Gc_policy.configure ();
  Ocaml_opencode_lib.Memdiag.start ();
  exit (Ocaml_opencode_lib.Cli.ocmini_run Sys.argv)
