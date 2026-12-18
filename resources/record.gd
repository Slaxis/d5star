# Record — typed snapshot of player choices or system state that
# lives between systems (UI → UI handoff, UI → engine handoff, Memento
# save fields). It's the third tier alongside Def and Thing:
#
#   Def        (Resource) — catalogue / schema loaded from JSON.
#                            "What types exist in the game."
#   Record   (RefCounted) — typed choice or computed snapshot, lives
#                            in The.board and is passed between
#                            systems. "What was chosen / computed."
#   Thing      (Node)      — live game object in the SceneTree,
#                            receives Cmds via Air, has parts. "A
#                            piece of the game world."
#
# When to use Record:
#   • A setup screen builds it, the board reads it
#   • A generator accepts a typed Snapshot of its options
#   • Save game stores typed snapshots instead of raw Dictionaries
#
# Subclasses declare their fields (typed vars, enums). Override
# `to_snapshot()` / `from_snapshot()` to plug into The's snapshot/restore
# cycle. A Record names no Def (D67): nothing ever gave it one.
#
# See docs/D5STAR.md §3-tier data architecture for the full picture.
extends RefCounted
class_name Record

# i18n helper: a key, or a {pt, en, …} Dictionary, resolved through Lang
# with the locale-aware fallback (D14b). Returns `default_value` if nothing
# matches.
func text(key_or_dict: Variant, default_value: String = "") -> String:
	return Lang.text(key_or_dict, default_value)

# Memento serialise hook. Override in subclasses that need to survive
# save/load. Default is a no-op so simple Snapshots opt in only when
# needed. The returned Dictionary is what The.snapshot() will record.
func to_snapshot() -> Dictionary:
	return {}

# Memento restore hook. Override to rebuild the Record's typed
# fields from a Dictionary previously produced by to_snapshot().
func from_snapshot(_state: Dictionary) -> void:
	pass
