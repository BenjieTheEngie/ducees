extends RefCounted

## A bounded, text-only WebRTC offer or answer. No object deserialization.
## The checksum catches clipped messages. Only exchange codes with a trusted peer.
const LIMIT := 16384
const WIRE := "DUCK1"


static func pack(build: String, session: String, kind: String, sdp: String, ice: Array) -> String:
	var payload := JSON.stringify([build, session, kind, sdp, ice]).to_utf8_buffer()
	if payload.size() > LIMIT or ice.is_empty():
		return ""
	var data := Marshalls.raw_to_base64(payload.compress(FileAccess.COMPRESSION_GZIP))
	data = data.replace("+", "-").replace("/", "_").trim_suffix("=").trim_suffix("=")
	return WIRE + "." + data + "." + data.sha256_text().left(12)


static func unpack(code: String, build: String, kind: String, session := "") -> Dictionary:
	var bad := {"error": "Copy the entire Duckees code from your friend and try again."}
	if code.length() > LIMIT * 2:
		return bad
	var parts := code.strip_edges().replace("\n","").replace("\r","").split(".")
	if parts.size() != 3 or parts[0] != WIRE or parts[1].length() < 24 or parts[1].sha256_text().left(12) != parts[2]:
		return bad
	var data := parts[1].replace("-", "+").replace("_", "/")
	var bytes := Marshalls.base64_to_raw(data + "=".repeat((4-data.length()%4)%4))
	if bytes.size() < 18 or bytes[0] != 31 or bytes[1] != 139:
		return bad
	var decoded := bytes.decompress_dynamic(LIMIT, FileAccess.COMPRESSION_GZIP)
	if decoded.is_empty():
		return bad
	var v: Variant = JSON.parse_string(decoded.get_string_from_utf8())
	if not v is Array or v.size() != 5 or not v[4] is Array:
		return bad
	for i in range(4):
		if not v[i] is String:
			return bad
	if v[0] != build:
		return {"error":"Build mismatch. Install the same Duckees ZIP on both PCs."}
	if v[2] != kind:
		return {"error":"Paste the host’s invite here." if kind == "offer" else "Paste the guest’s reply here."}
	if not session.is_empty() and v[1] != session:
		return {"error":"That reply belongs to another invite. Ask for a fresh reply."}
	var nonce: String = v[1]
	var sdp: String = v[3]
	if nonce.length() != 32 or not nonce.is_valid_hex_number() or not sdp.begins_with("v=0") or sdp.count("m=application ") != 1 or not sdp.contains("a=fingerprint:"):
		return bad
	if v[4].is_empty() or v[4].size() > 48:
		return bad
	for row in v[4]:
		if not row is Array or row.size() != 2 or not row[0] is String or not row[1] is String:
			return bad
		var candidate: String = row[1]
		if row[0].length() > 64 or candidate.length() > 512 or not candidate.begins_with("candidate:") or not candidate.contains(" typ ") or candidate.contains("\n") or candidate.contains("\r"):
			return bad
	return {"session":nonce, "sdp":sdp, "ice":v[4]}
