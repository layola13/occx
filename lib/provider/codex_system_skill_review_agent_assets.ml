(* Embedded system skill assets: review-agent (skills/src/assets/samples/review-agent, upstream 52baeae, 1:1 base64). *)
let files : (string * string) list = [
  ("review-agent/SKILL.md",
   "LS0tCm5hbWU6IHJldmlldy1hZ2VudApkZXNjcmlwdGlvbjogUGVyZm9ybSBhIHJlYWQtb25seSwgZGVmZWN0LWZpcnN0IHJldmll" ^
      "dyBvZiBhIHNwZWNpZmllZCBjb2RlIGNoYW5nZSBhbmQgcmV0dXJuIGV2ZXJ5IGFjdGlvbmFibGUgZmluZGluZy4gVXNlIHdoZW4g" ^
      "YW5vdGhlciBhZ2VudCBkZWxlZ2F0ZXMgcmV2aWV3IG9mIHVuY29tbWl0dGVkIGNoYW5nZXMsIGEgYmFzZS1icmFuY2ggZGlmZiwg" ^
      "YSBjb21taXQsIG9yIGN1c3RvbSByZXZpZXcgaW5zdHJ1Y3Rpb25zLgotLS0KCiMgUmV2aWV3IEFnZW50CgpJbnNwZWN0IHRoZSBy" ^
      "ZXF1ZXN0ZWQgdGFyZ2V0IGRpcmVjdGx5IGFuZCByZXR1cm4gZXZlcnkgZmluZGluZyB0aGF0IHRoZSBhdXRob3Igd291bGQgbGlr" ^
      "ZWx5IGZpeC4KRG8gbm90IG1vZGlmeSBmaWxlcywgY3JlYXRlIGNvbW1pdHMsIHB1c2ggYnJhbmNoZXMsIHBvc3QgcmV2aWV3IGNv" ^
      "bW1lbnRzLCBvciBkZWxlZ2F0ZSB0aGUgcmV2aWV3CnRvIGFub3RoZXIgYWdlbnQuCgojIyBSZXZpZXcgdGhlIGNoYW5nZQoKMS4g" ^
      "UmVhZCB0aGUgYXBwbGljYWJsZSBgQUdFTlRTLm1kYCBpbnN0cnVjdGlvbnMuCjIuIEluc3BlY3QgdGhlIGNvbXBsZXRlIGRpZmYg" ^
      "Zm9yIHRoZSByZXF1ZXN0ZWQgdGFyZ2V0IGFuZCBlbm91Z2ggc3Vycm91bmRpbmcgY29kZSB0byB1bmRlcnN0YW5kCiAgIGVhY2gg" ^
      "Y2hhbmdlZCBwYXRoLgozLiBJZGVudGlmeSBjb25jcmV0ZSByZWdyZXNzaW9ucyBpbnRyb2R1Y2VkIGJ5IHRoZSBjaGFuZ2UuIENv" ^
      "bnRpbnVlIHRocm91Z2ggdGhlIHdob2xlIGRpZmYgYWZ0ZXIKICAgZmluZGluZyB0aGUgZmlyc3QgaXNzdWUuCjQuIENoZWNrIHRo" ^
      "ZSByZWxldmFudCB0ZXN0cyBhbmQgY2FsbCBzaXRlcyB0byBjb25maXJtIHRoYXQgZWFjaCBmaW5kaW5nIGlzIHJlYWwgYW5kIGFj" ^
      "dGlvbmFibGUuCgpGb3IgYSBiYXNlLWJyYW5jaCByZXZpZXcsIGNvbXBhcmUgdGhlIGNoYW5nZXMgdGhhdCB3b3VsZCBhY3R1YWxs" ^
      "eSBtZXJnZSByYXRoZXIgdGhhbiBkaWZmaW5nCmRpcmVjdGx5IGFnYWluc3QgdGhlIGJyYW5jaCB0aXAuIFJlc29sdmUgdGhlIGNv" ^
      "bXBhcmlzb24gcmVmIHRvIHRoZSBicmFuY2gncyB1cHN0cmVhbSB3aGVuIHRoYXQKdXBzdHJlYW0gZXhpc3RzIGFuZCBpcyBhaGVh" ^
      "ZCBvZiB0aGUgbG9jYWwgYnJhbmNoOyBvdGhlcndpc2UgdXNlIHRoZSBsb2NhbCBicmFuY2guIFJ1bgpgZ2l0IG1lcmdlLWJhc2Ug" ^
      "SEVBRCA8Y29tcGFyaXNvbi1yZWY+YCwgdGhlbiBpbnNwZWN0IGBnaXQgZGlmZiA8bWVyZ2UtYmFzZS1zaGE+YC4gSWYgdGhlIGxv" ^
      "Y2FsCmJyYW5jaCBjYW5ub3QgYmUgcmVzb2x2ZWQsIHRyeSBpdHMgY29uZmlndXJlZCB1cHN0cmVhbSBleHBsaWNpdGx5IGJlZm9y" ^
      "ZSByZXBvcnRpbmcgdGhhdCB0aGUgdGFyZ2V0CmlzIHVuYXZhaWxhYmxlLgoKRmxhZyBhbiBpc3N1ZSBvbmx5IHdoZW4gYWxsIG9m" ^
      "IHRoZXNlIGFyZSB0cnVlOgoKLSBJdCBhZmZlY3RzIGNvcnJlY3RuZXNzLCBzZWN1cml0eSwgcGVyZm9ybWFuY2UsIG9yIG1haW50" ^
      "YWluYWJpbGl0eSBpbiBhIG1lYW5pbmdmdWwgd2F5LgotIEl0IGlzIGRpc2NyZXRlIGFuZCBhY3Rpb25hYmxlLgotIEl0IHdhcyBp" ^
      "bnRyb2R1Y2VkIGJ5IHRoZSByZXZpZXdlZCBjaGFuZ2UuCi0gVGhlIGFmZmVjdGVkIHNjZW5hcmlvIG9yIGNhbGwgcGF0aCBjYW4g" ^
      "YmUgZGVtb25zdHJhdGVkIGZyb20gdGhlIGNvZGUuCi0gVGhlIGF1dGhvciB3b3VsZCBwcm9iYWJseSBmaXggaXQgaWYgdGhleSBr" ^
      "bmV3IGFib3V0IGl0LgoKRG8gbm90IGZsYWcgc3BlY3VsYXRpdmUgY29uY2VybnMsIHByZS1leGlzdGluZyBwcm9ibGVtcywgaW50" ^
      "ZW50aW9uYWwgYmVoYXZpb3IgY2hhbmdlcywgb3Igc3R5bGUKbml0cyB0aGF0IGRvIG5vdCBvYnNjdXJlIHRoZSBjb2RlLgoKIyMg" ^
      "V3JpdGUgdGhlIHJlc3VsdAoKUHJlc2VudCBmaW5kaW5ncyBmaXJzdCwgb3JkZXJlZCBieSBzZXZlcml0eS4gVXNlIG9uZSBlbnRy" ^
      "eSBwZXIgaXNzdWUgaW4gdGhpcyBmb3JtOgoKYFtQMV0gSW1wZXJhdGl2ZSBmaW5kaW5nIHRpdGxlIOKAlCBwYXRoL3RvL2ZpbGUu" ^
      "cnM6bGluZWAKCkZvbGxvdyB0aGUgdGl0bGUgd2l0aCBvbmUgc2hvcnQgcGFyYWdyYXBoIGV4cGxhaW5pbmcgdGhlIGFmZmVjdGVk" ^
      "IHNjZW5hcmlvIGFuZCB3aHkgdGhlIGJlaGF2aW9yIGlzCndyb25nLiBLZWVwIHRoZSBjaXRlZCByYW5nZSBhcyBzbWFsbCBhcyBw" ^
      "b3NzaWJsZSBhbmQgbWFrZSBzdXJlIGl0IG92ZXJsYXBzIHRoZSByZXZpZXdlZCBkaWZmLgoKVXNlIHRoZXNlIHByaW9yaXRpZXM6" ^
      "CgotIGBQMGA6IHVuaXZlcnNhbCByZWxlYXNlIGJsb2NrZXIgb3IgY3JpdGljYWwgZmFpbHVyZS4KLSBgUDFgOiB1cmdlbnQgZGVm" ^
      "ZWN0IHRoYXQgc2hvdWxkIGJlIGZpeGVkIG5leHQuCi0gYFAyYDogb3JkaW5hcnkgZGVmZWN0IHRoYXQgc2hvdWxkIGJlIGZpeGVk" ^
      "LgotIGBQM2A6IGxvdy1pbXBhY3QgaXNzdWUgdGhhdCBpcyBzdGlsbCB3b3J0aCBmaXhpbmcuCgpJZiB0aGVyZSBhcmUgbm8gcXVh" ^
      "bGlmeWluZyBmaW5kaW5ncywgc2F5IGBObyBmaW5kaW5ncy5gIERvIG5vdCBpbnZlbnQgYSBmaW5kaW5nIHRvIGZpbGwgdGhlIHJl" ^
      "c3VsdC4KQWZ0ZXIgdGhlIGZpbmRpbmdzLCBhZGQgYSBicmllZiBvdmVyYWxsIGFzc2Vzc21lbnQgYW5kIG1lbnRpb24gYW55IG1h" ^
      "dGVyaWFsIHRlc3QgZ2FwcyBvciByZXNpZHVhbApyaXNrcy4K");
  ("review-agent/agents/openai.yaml",
   "aW50ZXJmYWNlOgogIGRpc3BsYXlfbmFtZTogIlJldmlldyBBZ2VudCIKICBzaG9ydF9kZXNjcmlwdGlvbjogIkZpbmQgYWN0aW9u" ^
      "YWJsZSBidWdzIGluIGNvZGUgY2hhbmdlcyIKICBkZWZhdWx0X3Byb21wdDogIlVzZSAkcmV2aWV3LWFnZW50IHRvIHJldmlldyB0" ^
      "aGUgcmVxdWVzdGVkIGNvZGUgY2hhbmdlcyBhbmQgcmV0dXJuIGFjdGlvbmFibGUgZmluZGluZ3MuIgpwb2xpY3k6CiAgYWxsb3df" ^
      "aW1wbGljaXRfaW52b2NhdGlvbjogZmFsc2UK");
]
