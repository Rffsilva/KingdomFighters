class_name Passwords
extends RefCounted
## Passwords (and recovery keys) as the server keeps them: never the text, a
## salted chain of HMAC-SHA256 rounds (`rounds` from ServerRules), so a copy
## of the saves does not give the passwords away. A record is
## {"salt", "hash", "rounds"}, all text or ints, saved as is.


static func make(secret: String, rounds: int) -> Dictionary:
	var salt := Crypto.new().generate_random_bytes(16).hex_encode()
	return {"salt": salt, "hash": _chain(secret, salt, rounds), "rounds": rounds}


static func check(secret: String, record: Dictionary) -> bool:
	if record.is_empty():
		return false
	return _same(_chain(secret, str(record.salt), int(record.rounds)), str(record.hash))


static func _chain(secret: String, salt: String, rounds: int) -> String:
	var crypto := Crypto.new()
	var key := salt.to_utf8_buffer()
	var digest := ("kf:" + secret).to_utf8_buffer()
	for i in maxi(rounds, 1):
		digest = crypto.hmac_digest(HashingContext.HASH_SHA256, key, digest)
	return digest.hex_encode()


## Compares two texts without stopping at the first difference.
static func _same(a: String, b: String) -> bool:
	if a.length() != b.length():
		return false
	var diff := 0
	for i in a.length():
		diff |= a.unicode_at(i) ^ b.unicode_at(i)
	return diff == 0
