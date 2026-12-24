(* Shallow-pin deepening round 10 (2026-12-24), protocol line:
executable semantic 1:1 pins for the 13 non-MCP
turn_metadata_extractors upstream unit tests the completeness
round only registered as Registered_semantics: activity_tests.rs
3, agents_tests.rs 4, attachments_tests.rs 1,
extraction_tests.rs 4, images_tests.rs 1. (The 23 mcp_tests.rs
cases stay Registered_semantics for a later round.) Each check
is named by its upstream test fn and transcribes that test's
assertion semantics against the production extract dispatch in
Codex_turn_metadata_extractors_mcp and the record bodies /
wire rendering in Codex_turn_metadata_records.
Modelled deltas pinned at their observable surface, as in prior
rounds: items are fed as the camelCase ThreadItemPayload wire
JSON upstream deserializes from, records are compared through
their serde wire rendering, and JSON equality is canonical
(object field order is not observable in serde_json::Value).
Deviations found by these pins are fixed in the production
bodies, not in the pins (see COVERAGE.md round 10).
ococ overlap (registered only, per standing rule): ococ has no
codex turn-metadata extraction surface; nothing reused. *)

module J = Codex_json
module Records = Codex_turn_metadata_records
module Extractors = Codex_turn_metadata_extractors_mcp

let all cases = List.for_all (fun ok -> ok) cases

let parse text =
match J.of_string_result text with Ok value -> value | Error _ -> J.Null

let rec canonical = function
| J.Object fields ->
J.Object
(List.sort (fun (a, _) (b, _) -> String.compare a b)
(List.map (fun (key, value) -> (key, canonical value)) fields))
| J.Array values -> J.Array (List.map canonical values)
| other -> other

let json_eq a b = canonical a = canonical b

let field json key =
match J.find key json with Some value -> value | None -> J.Null

let index json i =
match json with
| J.Array values -> (try List.nth values i with _ -> J.Null)
| _ -> J.Null

let repeat text n =
let buf = Buffer.create (String.length text * n) in
for _ = 1 to n do
Buffer.add_string buf text
done;
Buffer.contents buf

(* extract(item, in_summary) rendered as upstream's
serde_json::to_value(records): None stays None. *)
let extract_json item in_summary =
Option.map
(fun records ->
J.Array (List.map Records.record_to_json records))
(Extractors.extract item in_summary)

let extract_eq item in_summary expected =
match extract_json item in_summary with
| Some actual -> json_eq actual (parse expected)
| None -> false

(* ---- activity_tests.rs ---- *)

let checks_activity =
[ ( "commands_only_need_a_marker_unless_they_show_a_skill",
let command path =
let item =
J.obj
[ ("type", J.some (J.String "commandExecution"));
("id", J.some (J.String "command"));
("command", J.some (J.String "private"));
("cwd", J.some (J.String "/repo"));
("status", J.some (J.String "completed"));
("aggregatedOutput", J.some (J.String "private"));
( "commandActions",
J.some
(J.Array
[ J.obj
[ ("type", J.some (J.String "read"));
("command", J.some (J.String "private"));
("name", J.some (J.String "file"));
("path", J.some (J.String path))]]))
]
in
extract_json item false
in
all
[ (match command "/repo/skills/README.md" with
| Some actual ->
json_eq actual (parse {|[{"type":"command"}]|})
| None -> false);
(match command "/repo/docs/SKILL.md" with
| Some actual ->
json_eq actual (parse {|[{"type":"command"}]|})
| None -> false);
command "/plugins/helper/SKILL.md" = None;
command "/home/.codex/skills/test/SKILL.md" = None]);
( "commentary_is_distinct_from_reasoning_and_visible_messages",
let message text =
extract_json
(J.obj
[ ("type", J.some (J.String "agentMessage"));
("id", J.some (J.String "message"));
("text", J.some (J.String text));
("phase", J.some (J.String "commentary"))])
false
in
all
[ (match message "Checking Foo::new()" with
| Some actual ->
json_eq actual (parse {|[{"type":"commentary"}]|})
| None -> false);
message "::notice{title=Update}" = None;
(* "I checked " *)
message
"I checked \227\128\144/repo/brief.pdf\226\128\160L1\227\128\145"
= None;
message ":codex-file-citation{path=brief.pdf}" = None]);
( "viewed_image_requires_the_full_turn_even_when_the_owner_is_known",
extract_json
(parse
{|{"type":"imageView","id":"view","path":"/a.png","pathUri":"env://build/a.png"}|})
true
= None)]

(* ---- agents_tests.rs ---- *)

let checks_agents =
[ ( "collaboration_preserves_receiver_order_and_additional_agent_states",
extract_eq
(parse
{|{"type":"collabAgentToolCall","id":"call","tool":"wait","status":"completed","senderThreadId":"parent","prompt":" ","receiverThreadIds":["b","a"],"agentsStates":{"b":{"status":"running"},"c":{"status":"completed","message":"private"}}}|})
false
{|[{"type":"agent","activity":{"type":"collaboration","tool":"wait","status":"completed","senderThreadId":"parent","model":null,"assignmentPreview":null}},{"type":"agent","activity":{"type":"participant","threadId":"b","receiverIndex":0,"status":"running"}},{"type":"agent","activity":{"type":"participant","threadId":"a","receiverIndex":1,"status":null}},{"type":"agent","activity":{"type":"participant","threadId":"c","receiverIndex":null,"status":"completed"}}]|});
( "assignment_preview_omits_context_and_truncates_at_a_character_boundary",
let prompt =
"<page-comment-context>\nPrivate context\n\
</page-comment-context>\n## My request:\n"
^ repeat "a" 255
^ "\240\159\152\128 more"
in
let item =
J.obj
[ ("type", J.some (J.String "collabAgentToolCall"));
("id", J.some (J.String "call"));
("tool", J.some (J.String "spawnAgent"));
("status", J.some (J.String "completed"));
("senderThreadId", J.some (J.String "parent"));
( "receiverThreadIds",
J.some (J.Array [ J.String "child"]));
("agentsStates", J.some (J.Object []));
("prompt", J.some (J.String prompt));
("model", J.some (J.String "model"));
("reasoningEffort", J.some (J.String "high"))]
in
match extract_json item false with
| Some rows ->
json_eq
(field (index rows 0) "activity")
(J.obj
[ ("type", J.some (J.String "collaboration"));
("tool", J.some (J.String "spawnAgent"));
("status", J.some (J.String "completed"));
("senderThreadId", J.some (J.String "parent"));
("model", J.some (J.String "model"));
( "assignmentPreview",
J.some (J.String (repeat "a" 255)))])
| None -> false);
( "preview_keeps_the_request_for_desktop_formatting",
let request =
"**Review** the `patch` in \
[parse_thread_id](https://example.com/file.rs)\n and check it"
in
let prompt =
"Context\n## My request:\nEarlier\n## My request for Codex:\n"
^ request
in
Records.assignment_preview prompt = Some request);
( "ambiguous_followup_defers_only_the_assignment_preview",
let item =
J.obj
[ ("type", J.some (J.String "collabAgentToolCall"));
("id", J.some (J.String "send"));
("tool", J.some (J.String "sendInput"));
("status", J.some (J.String "completed"));
("senderThreadId", J.some (J.String "parent"));
( "receiverThreadIds",
J.some (J.Array [ J.String "b"; J.String "a"]));
( "agentsStates",
J.some
(parse {|{"b":{"status":"running"}}|}));
( "prompt",
J.some
(J.String
("[Start](https://example.com/"
^ repeat "x" 400 ^ ") next")))]
in
match extract_json item false with
| Some actual ->
json_eq actual
(parse
{|[{"type":"agent","activity":{"type":"collaboration","tool":"sendInput","status":"completed","senderThreadId":"parent","model":null,"assignmentPreview":null,"assignmentPreviewDeferred":true}},{"type":"agent","activity":{"type":"participant","threadId":"b","receiverIndex":0,"status":"running"}},{"type":"agent","activity":{"type":"participant","threadId":"a","receiverIndex":1,"status":null}}]|})
| None -> false)]

(* ---- attachments_tests.rs ---- *)

let checks_attachments =
[ ( "supplied_images_keep_paths_and_original_preview_indexes",
all
[ extract_eq
(parse
{|{"type":"userMessage","id":"prompt","content":[{"type":"localImage","path":"photo.png"}]}|})
true {|[{"type":"attachment","path":"photo.png"}]|};
extract_eq
(parse
{|{"type":"userMessage","id":"steer","clientId":"voice-1","content":[{"type":"text","text":"Compare"},{"type":"image","url":"DATA:image/png;base64,private"}]}|})
false
{|[{"type":"steer","contentIndex":0,"clientId":"voice-1","input":{"type":"text","text":"Compare","text_elements":[]}},{"type":"steerInlineImage","contentIndex":1}]|}])
]

(* ---- extraction_tests.rs ---- *)

let checks_extraction =
[ ( "search_keeps_the_visited_url_with_its_result_links",
extract_eq
(parse
{|{"type":"webSearch","id":"s","query":"unused","action":{"type":"findInPage","url":"https://example.org"},"results":[{"type":"text_result","url":"https://example.org/result","title":"Page","snippet":"body"}]}|})
false
{|[{"type":"webSearch","query":null,"queries":[],"viewedUrl":"https://example.org","links":[{"url":"https://example.org/result","title":"Page"}]}]|});
( "search_groups_queries_and_links_without_repeating_the_record",
let item =
parse
{|{"type":"webSearch","id":"s","query":"display","action":{"type":"search","query":"original","queries":["a","b","a",""]},"results":[{"type":"text_result","url":"first"},{"type":"image_result","url":"image"},{"type":"text_result","title":"missing URL"},{"type":"other","url":"unknown"},{"url":"untyped"},{"type":"text_result","url":"second","title":"Page"}]}|}
in
match extract_json item false with
| Some records ->
String.length (J.to_string records)
<= String.length (J.to_string item)
&& json_eq records
(parse
{|[{"type":"webSearch","query":"original","queries":["a","b","a",""],"viewedUrl":null,"links":[{"url":"first","title":null},{"url":"second","title":"Page"}]}]|})
| None -> false);
( "search_keeps_the_single_query_when_there_is_no_list",
extract_eq
(parse
{|{"type":"webSearch","id":"s","query":"display","action":{"type":"search","query":"original"}}|})
false
{|[{"type":"webSearch","query":"original","queries":[],"viewedUrl":null,"links":[]}]|});
( "reasoning_checks_every_summary_section_and_ignores_raw_content",
let reasoning summary =
extract_json
(J.obj
[ ("type", J.some (J.String "reasoning"));
("id", J.some (J.String "r"));
( "summary",
J.some
(J.Array (List.map (fun s -> J.String s) summary)));
( "content",
J.some (J.Array [ J.String "private"]))])
false
in
all
[ reasoning [ ""] = Some (J.Array []);
(match reasoning [ ""; "later"] with
| Some actual ->
json_eq actual (parse {|[{"type":"reasoning"}]|})
| None -> false)])]

(* ---- images_tests.rs ---- *)

let checks_images =
[ ( "generated_image_preserves_prompt_presence_without_prompt_or_pixels",
all
(List.map
(fun (prompt, panorama) ->
let item =
J.obj
[ ("type", J.some (J.String "imageGeneration"));
("id", J.some (J.String "image"));
("status", J.some (J.String "completed"));
("result", J.some (J.String "private pixels"));
("generationId", J.some (J.String "gen"));
( "revisedPrompt",
J.some
(match prompt with
| None -> J.Null
| Some p -> J.String p));
( "savedPathUri",
J.some (J.String "env://build/work/image.png"))]
in
match extract_json item false with
| Some actual ->
json_eq actual
(J.Array
[ J.obj
[ ("type", J.some (J.String "generatedImage"));
("status", J.some (J.String "completed"));
("fileId", J.some J.Null);
("generationId", J.some (J.String "gen"));
("savedPath", J.some J.Null);
( "savedPathUri",
J.some
(J.String "env://build/work/image.png"));
( "hasPanoramaPrompt",
J.some
(match panorama with
| None -> J.Null
| Some b -> J.Bool b));
("failure", J.some J.Null);
("transparentBackground", J.some J.Null)]])
| None -> false)
[ (None, None);
(Some "Blue square", Some false);
(Some "EQUIRECTANGULAR landscape", Some true)]))]

let checks =
checks_activity @ checks_agents @ checks_attachments
@ checks_extraction @ checks_images

let check_count = List.length checks
