extends SceneTree

const Invite = preload("res://network/invite.gd")
const SESSION := "a2b4073e8f1090fca2b4073e8f1090fc"
const SDP := "v=0\r\nm=application 9 UDP/DTLS/SCTP webrtc-datachannel\r\na=fingerprint:dummy\r\n"
const ADDRS := [["0", "candidate:1 1 UDP 999 192.0.2.1 54000 typ host"]]
var failures := 0


func check(pass_test: bool, label: String) -> void:
	if not pass_test:
		push_error("FAIL: " + label)
		failures += 1


func _initialize() -> void:
	var code := Invite.pack("test", SESSION, "offer", SDP, ADDRS)
	var value := Invite.unpack("  " + code + "\r\n", "test", "offer")
	check(value.get("sdp") == SDP and value.get("ice") == ADDRS and value.get("session") == SESSION, "round trip")
	check(Invite.unpack(code, "test", "answer").has("error"), "wrong direction")
	check(Invite.unpack(code, "other", "offer").has("error"), "wrong build")
	check(Invite.unpack(code.left(-5), "test", "offer").has("error"), "truncated chat")
	check(Invite.unpack("x".repeat(40000), "test", "offer").has("error"), "oversized")
	check(Invite.unpack(Invite.pack("test", SESSION, "answer", SDP, ADDRS), "test", "answer", "b".repeat(32)).has("error"), "stale reply")
	check(Invite.unpack(Invite.pack("test", SESSION, "offer", SDP, [["a", 42]]), "test", "offer").has("error"), "bad candidate")
	check(Invite.pack("test", SESSION, "offer", SDP, []).is_empty(), "empty address list")
	print("Duckees invite checks: ", 8 - failures, "/8 passed")
	quit(1 if failures else 0)
