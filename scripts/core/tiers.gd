class_name Tiers
extends RefCounted
## How the grounds grow stronger: 45 steps for the qi and 45 for the body, shared by every ground in the game (the valley's,
## the sects' own, the sights of the outer lands and the Floating Isles). A ground belongs to one step, which says how strong
## it is and which realm opens it. Where a step has several open grounds they come one after another (SHARED): no two of those
## are alike. A path's own grounds all have the strength their step starts with.
## The steps follow the climb of the genre: about ×2.5 a step for the qi, ×1.5 for the body. A new one opens every realm or
## two at first, every nine or ten realms near the top. The body's steps open a little after the qi's, so that there is
## more often something new to walk to.

const N := 45
## The realm (counted from 1) that opens each step.
const QI_AT := [1, 2, 3, 4, 6, 8, 10, 12, 14, 17, 20, 23, 26, 30, 34, 39, 44, 50, 56, 63, 70, 77, 85, 93, 101, 110, 119, 128, 137,
	146, 155, 164, 173, 182, 192, 202, 212, 222, 232, 242, 252, 262, 272, 282, 292]
const BODY_AT := [1, 2, 3, 5, 7, 9, 11, 13, 15, 18, 21, 24, 28, 32, 36, 41, 47, 53, 59, 66, 73, 81, 89, 97, 105, 114, 123, 132, 141,
	150, 159, 168, 177, 187, 197, 207, 217, 227, 237, 247, 257, 267, 277, 287, 296]
## Round numbers that repeat a hundredfold every five steps (qi) and tenfold every six (body).
const QI_ROUND := [1.0, 2.5, 6.0, 15.0, 40.0]
const BODY_ROUND := [1.0, 1.5, 2.0, 3.0, 4.5, 7.0]

## The strongest step open to a realm (both counted from 0).
static func qi_of(r: int) -> int: return QI_AT.bsearch(r + 1, false) - 1
static func body_of(r: int) -> int: return BODY_AT.bsearch(r + 1, false) - 1
static func of(r: int, body: bool) -> int: return body_of(r) if body else qi_of(r)

static func qi_mult(t: int) -> float:
	if t < 2: return [2.0, 4.0][t]
	return 10.0 * QI_ROUND[(t - 2) % 5] * pow(100.0, (t - 2) / 5)
static func body_mult(t: int) -> float:
	return BODY_ROUND[(t + 1) % 6] * pow(10.0, (t + 1) / 6)
static func mult(t: int, body: bool) -> float: return body_mult(t) if body else qi_mult(t)

## How fast training at a step tires you.
static func tire(t: int) -> float: return minf(0.8 + 0.15 * t, 2.0)

## The realm index a step asks for, and the last one it is the best for.
static func req(t: int, body: bool) -> int: return (BODY_AT if body else QI_AT)[t] - 1
static func last(t: int, body: bool) -> int: return req(t + 1, body) - 1 if t + 1 < N else G.NREALMS - 1

## The open grounds of the first steps, in the order they open: [name, strength]. The first opens with its step, the others
## spread over the stages until the next one does. "" is the step's isle, or its place at one of the sights.
const SHARED := {
	false: [[["Sect Spirit Array", 2.0], ["Steeping Garden", 3.0]], [["Whispering Pine Glade", 4.0], ["Listening Well", 5.5], ["Willow Moon Pool", 7.5]], [["Sunken Ley Font", 10.0], ["Elder Root Hollow", 16.0]],
		[["Misty Hollow Springs", 25.0], ["Summit Golden Array", 40.0]], [["", 60.0], ["Blood River Basin", 80.0], ["Rain-Listening Pavilion", 110.0]], [["", 150.0], ["Moonlit Islet", 250.0]], [["", 400.0], ["Cloud Sea Terrace", 650.0]], [["", 1000.0], ["Palm of the Carved Sage", 1600.0]]],
	true: [[["Sect Training Yard", 1.5]], [["Cold Torrent Ford", 2.0], ["Woodcutters' Yard", 2.5]], [["Ember Spring", 3.0], ["Black Ridge Fighting Pit", 3.5]], [["Red Lantern Stage", 4.5], ["Cinder Kilns", 5.5]],
		[["", 7.0], ["Garrison Drill Yard", 8.0], ["Scorched Ridge", 9.0]], [["", 10.0], ["Iron Bell Court", 11.0], ["Iron Fang Beast Pit", 13.0]], [["", 15.0], ["Frost Pass", 17.0]], [["", 20.0], ["Plum Blossom Poles", 25.0]]],
}
## What a ground gives and asks: {step, mult, at (the stage that opens it, counted from 0 through all realms), req (its realm)}.
static func ground(title: String, t: int, body: bool) -> Dictionary:
	var m := mult(t, body); var at := req(t, body) * 9
	if t < SHARED[body].size():
		var row: Array = SHARED[body][t]
		for i in row.size():
			if row[i][0] == title and title != "": m = row[i][1]; at += (req(t + 1, body) - req(t, body)) * 9 * i / row.size()
	return {step = t, mult = m, at = at, req = at / 9}
