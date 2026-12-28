(* par209: 2.6.6 ai+codemode+plugin batch -- OpenAI Chat
   capabilities.systemUpdates native mid-turn system messages with
   deferral across pending tool calls, reasoning-only assistant
   omission, hoisted tool-attachment name labels
   (packages/ai/src/protocols/openai-chat.ts + its tests), and
   retry-after whitespace trimming (route/executor.ts). *)

open Ocaml_opencode_lib

let check name condition =
  if not condition then failwith ("par209: " ^ name)

module P = Provider_openai

let body_messages ?(system_updates = false) messages =
  let request =
    {
      (P.default_request ~provider:"deepseek" ~model:"deepseek-v4.1-flash"
         messages)
      with
      P.system_updates;
    }
  in
  match P.field "messages" (P.body request) with
  | Some (Message.Array items) -> items
  | _ -> failwith "par209: no messages array"

let roles items =
  List.map
    (fun item -> Option.value (P.string_field "role" item) ~default:"?")
    items

let contents items =
  List.map
    (fun item ->
      match P.field "content" item with
      | Some (Message.String text) -> text
      | _ -> "?")
    items

let assistant ?(reasoning = None) ?(tool_calls = []) text =
  P.Assistant { text; reasoning; reasoning_parts = []; tool_calls }

let call id name =
  { P.id; name; input = Message.Object []; native = None }

let () =
  (* native systemUpdates: standalone system, prefix untouched *)
  let items =
    body_messages ~system_updates:true
      [
        P.User "Before.";
        P.System_update "New instructions.";
        assistant "After.";
      ]
  in
  check "native roles" (roles items = [ "user"; "system"; "assistant" ]);
  check "native contents"
    (contents items = [ "Before."; "New instructions."; "After." ]);
  (* non-native: wrapped update merges into previous user turn *)
  let items =
    body_messages
      [ P.User "Before."; P.System_update "New instructions." ]
  in
  check "wrapped roles" (roles items = [ "user" ]);
  check "wrapped contents"
    (contents items
    = [ "Before.\n<system-update>\nNew instructions.\n</system-update>" ]);
  (* native update defers across pending tool calls *)
  let items =
    body_messages ~system_updates:true
      [
        P.User "Check file";
        assistant ~tool_calls:[ call "call_1" "read" ] "";
        P.System_update "Background reminder.";
        P.Tool_result { id = "call_1"; content = "ok" };
      ]
  in
  check "deferred roles"
    (roles items = [ "user"; "assistant"; "tool"; "system" ]);
  check "deferred content"
    (List.nth (contents items) 3 = "Background reminder.");
  (* parallel calls: flush only after the last result *)
  let items =
    body_messages ~system_updates:true
      [
        assistant ~tool_calls:[ call "c1" "read"; call "c2" "read" ] "";
        P.System_update "Note.";
        P.Tool_result { id = "c1"; content = "a" };
        P.Tool_result { id = "c2"; content = "b" };
        P.User "next";
      ]
  in
  check "parallel deferred roles"
    (roles items = [ "assistant"; "tool"; "tool"; "system"; "user" ]);
  (* unresolved calls: next user turn flushes the update first *)
  let items =
    body_messages ~system_updates:true
      [
        assistant ~tool_calls:[ call "c1" "read" ] "";
        P.System_update "Note.";
        P.User "next";
      ]
  in
  check "flush on user roles"
    (roles items = [ "assistant"; "system"; "user" ]);
  (* reasoning-only / reasoning+whitespace assistant omitted *)
  let items =
    body_messages
      [
        P.User "Before.";
        assistant ~reasoning:(Some "hidden") "";
        assistant ~reasoning:(Some "still thinking") " \n\t ";
        P.User "Retry.";
      ]
  in
  check "blank assistant omitted" (roles items = [ "user"; "user" ]);
  (* reasoning alongside text or tool calls preserved *)
  let items =
    body_messages
      [
        assistant ~reasoning:(Some "plan") "Hello";
        assistant ~reasoning:(Some "check") ~tool_calls:[ call "c1" "lookup" ]
          "";
        P.Tool_result { id = "c1"; content = "ok" };
      ]
  in
  check "reasoning preserved roles"
    (roles items = [ "assistant"; "assistant"; "tool" ]);
  check "reasoning_content kept"
    (P.string_field "reasoning_content" (List.hd items) = Some "plan");
  (* hoisted tool attachment: name label before image, not PDF *)
  let png =
    Ai_core.Content_part.Media
      {
        asset = Ai_core.Media.base64 "aGk=" "image/png";
        filename = Some "shot.png";
        native = None;
      }
  in
  let pdf =
    Ai_core.Content_part.Media
      {
        asset = Ai_core.Media.base64 "aGk=" "application/pdf";
        filename = Some "doc.pdf";
        native = None;
      }
  in
  let items =
    body_messages
      [
        P.Tool_result_content
          {
            id = "c1";
            content = [ Ai_core.Content_part.Text "done"; png; pdf ];
          };
      ]
  in
  check "hoist roles" (roles items = [ "tool"; "user" ]);
  let hoisted =
    match P.field "content" (List.nth items 1) with
    | Some (Message.Array parts) -> parts
    | _ -> failwith "par209: hoisted content not array"
  in
  check "hoist part count" (List.length hoisted = 3);
  check "hoist label first"
    (P.string_field "type" (List.nth hoisted 0) = Some "text"
    && P.string_field "text" (List.nth hoisted 0) = Some "shot.png");
  check "hoist image second"
    (P.string_field "type" (List.nth hoisted 1) = Some "image_url");
  check "hoist pdf no label"
    (P.string_field "type" (List.nth hoisted 2) = Some "file");
  (* unnamed media gets no label *)
  let unnamed =
    Ai_core.Content_part.Media
      {
        asset = Ai_core.Media.base64 "aGk=" "image/png";
        filename = None;
        native = None;
      }
  in
  let items =
    body_messages
      [ P.Tool_result_content { id = "c1"; content = [ unnamed ] } ]
  in
  let hoisted =
    match P.field "content" (List.nth items 1) with
    | Some (Message.Array parts) -> parts
    | _ -> failwith "par209: unnamed hoisted content"
  in
  check "unnamed no label" (List.length hoisted = 1);
  (* retry-after whitespace trimming *)
  check "retry-after-ms trimmed"
    (Provider_transport.retry_after_ms [ ("retry-after-ms", " 1500 ") ]
    = Some 1500);
  check "retry-after trimmed"
    (Provider_transport.retry_after_ms [ ("Retry-After", " 2 ") ]
    = Some 2000);
  print_endline "par209 ok"
