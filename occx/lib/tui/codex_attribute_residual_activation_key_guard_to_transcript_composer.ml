(* Attribute-occurrence residual registry: src/activation_key_guard.rs .. src/app/tests/transcript_composer.rs.
   Upstream codex-rs/tui at 52baeae.  Attribute census
   (completeness deepening round thirty-nine): every
   attribute occurrence not yet embodied as attribute
   semantics is registered here with source, line, head,
   full attribute text (whitespace-collapsed) and target
   line.  Raw occurrences: test-harness attributes on
   already-embodied test scenarios are included, no
   equivalent deduction.  Registry transcription only;
   attribute effects are not claimed implemented.
   Round forty-six embodied this module's last 406
   entries in
   codex_attribute_key_chords_to_thread_events_surface,
   so the registry is now empty; the module is kept so
   the census residual table keeps its shape.
   ococ overlap: registry only, no replacement. *)

type entry = string * int * string * string * string

let entries : entry list = []

let entry_count = List.length entries
