class_name Intent
extends RefCounted
## What the player (keys or a script) asks of one tick (port of the pilot's game.ts Intent).

var strafe := 0.0
var fwd := 0.0
## Along the hidden axis: +1 ana, -1 kata.
var slide := 0.0
## Radians this tick.
var yaw := 0.0
var pitch := 0.0
## The look through w, held: the slice swings to it and back to level on release.
var turn := false
## A mechanic's own two verbs, held.
var use := false
var alt := false
## The blink, held.
var blink := false
## His lamp: a press hoods or lights it.
var lamp := false
## The light spell, held: let go, it flies.
var cast := false
