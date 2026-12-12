# StaticThing2D — the StaticBody2D of the shelf (StarThings, D37): it holds a Thing, which its body part mounts on it (Thing2D.mount), and
# a game extends it when its node does more, as the Mocó's body extends RigidThing2D.
extends StaticBody2D
class_name StaticThing2D

## The Thing this node is.
var thing: Thing = null
