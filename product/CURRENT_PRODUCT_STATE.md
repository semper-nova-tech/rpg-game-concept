# Current Product State

> This document describes the product as it exists today. Proposed behavior
> belongs in a product PRD, not here.

## Product summary

RPG Game Concept is a local pixel-art game called House and Yard. The player is a child, a girl, in her own house and the yard behind it. Her kitten has slipped outside. She walks around, looks at things, and finds the kitten.

## Current capabilities

- Move with the arrow keys or WASD.
- Look at the couch, the note, the bush, the flowers, the tree, and the kitten with E, Enter, or Space.
- The note states the problem. The couch, bush, and flowers give a short trail toward the right corner of the yard.
- Finding the kitten ends the problem. She then follows the girl.
- The game runs in Godot 4 on this machine. There is no exported standalone binary.

## Current users and roles

The player is the child in `product/PERSONAS.md`. She is the girl who lives in the house.

## Current constraints and known gaps

- One scene and one problem. There is no save, no sound, and no second room.
- Play is local. Nothing in this repo starts a server or deploys to Lightsail.
- Keyboard is the way to play. The sentences stay short so someone can read them aloud.

## Source documents

- `product/roadmap.md`
- `README.md`
