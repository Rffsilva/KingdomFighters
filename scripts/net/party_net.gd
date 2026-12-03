class_name PartyNet
extends RefCounted
## Which netcode a party plays on (Combat for online play, step 7b): OwnerSession, where every player's machine decides
## its own fighter and the host the monsters (the default), or PartySession, the rollback netcode (`?kf_net=rollback` on
## the page, `--net=rollback` on the command line). Everybody in a party must use the same one: a packet of the other
## kind is not read. Today it picks the netcode of dungeons and the Deep (OnlineDescent); Survivors, Open World and
## sieges stay on PartySession.

const OWNER := 0
const ROLLBACK := 1

## Set by tests to pick one whatever the page says (-1: the page decides).
static var forced := -1


static func use_owner() -> bool:
	if forced >= 0:
		return forced == OWNER
	if OS.has_feature("web"):
		return str(JavaScriptBridge.eval("(new URLSearchParams(location.search).get('kf_net') || '')", true)) != "rollback"
	return not OS.get_cmdline_args().has("--net=rollback")
