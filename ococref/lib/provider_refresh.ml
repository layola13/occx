(* ProviderRefresh (core/src/plugin/provider/refresh.ts): a
   provider config reload another part of the app can ask a plugin
   for, such as usage limits seeing a Go subscription the cached
   Console config predates. A plugin registers it at activation; a
   caller never waits for one to load: [request] forks the
   registered reload in the background, or does nothing while no
   plugin has registered one. Registration lasts until the
   returned unregister runs, and unregistering only removes the
   registration it created (a newer registration for the same
   integration wins). *)

let mutex = Mutex.create ()
let refreshes : (string, unit -> unit) Hashtbl.t = Hashtbl.create 4

let register integration_id refresh =
  Mutex.lock mutex;
  Hashtbl.replace refreshes integration_id refresh;
  Mutex.unlock mutex;
  fun () ->
    Mutex.lock mutex;
    (match Hashtbl.find_opt refreshes integration_id with
     | Some current when current == refresh ->
         Hashtbl.remove refreshes integration_id
     | _ -> ());
    Mutex.unlock mutex

let request integration_id =
  Mutex.lock mutex;
  let refresh = Hashtbl.find_opt refreshes integration_id in
  Mutex.unlock mutex;
  match refresh with
  | None -> ()
  | Some refresh ->
      (* Forked: the caller answers its own request instead of
         waiting on a Console fetch it did not ask to complete.
         A failing reload stays in its fiber, as in the
         original. *)
      ignore
        (Thread.create
           (fun () -> try refresh () with _ -> ())
           ())
