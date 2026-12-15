class_name PocketRecordId
extends RefCounted

## Globally unique record ids for anything that can sync between devices (UUID v4).
## Old ids such as "rings_session_1764000000" stay valid: ids are only compared as strings.

static func new_id() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (bytes[6] & 0x0f) | 0x40 # version 4
	bytes[8] = (bytes[8] & 0x3f) | 0x80 # RFC 4122 variant
	var hex := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4), hex.substr(16, 4), hex.substr(20, 12)]


static func is_uuid(value: String) -> bool:
	var pattern := RegEx.create_from_string("^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$")
	return pattern.search(value) != null
