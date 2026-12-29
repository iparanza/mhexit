# mhexit

Tired of clicking "No" to change my home point every time I leave the Mog
House on a new job. So this clicks it for me.

An Ashita v4 addon for Phoenix, here for addon review. It is not on the
approved list yet, so don't load it on Phoenix until staff say yes.

## A note from Phoenix Staff

Phoenix does not normally allow automation in any form. This addon is
innocuous quality of life: it does not affect other players, mobs or the
world, and it bypasses a common annoyance and player error. Staff are OK to
approve this particular automation, on this occasion, as an exception.

## The problem

Change main job, walk out of the Mog House, and the moogle's safety
department stops you at the door:

> For your own safety, it is recommended you set the Mog House exit as your
> home point after changing jobs.
> Set this as current home point? Yes / No

Thanks, but no. Every time, no.

## What it does

1. When the zone-in packet (`0x00A`) carries event 30004, the addon blanks
   the event fields and `SendCount` (the "wait for this many event NPCs"
   counter) in the client's copy. The prompt never opens and you can walk
   off right away. Every other zone-in is left alone.
2. On your first position update (`0x015`) in the new zone, it sends one
   event end packet (`0x05B`) for event 30004 with option 1, which is "No".
   The server closes the event on its side. If no position update shows up
   within 5 seconds, the reply goes out with the next outgoing packet.

## Actually, I do want that home point

`/mhexit off` and the moogle gets to ask again. `/mhexit on` sends it back to
its desk. Plain `/mhexit` flips between the two, and `/mhexit help` lists all of this
in game. It is not saved: every load starts with skipping on.

## What it doesn't do

- Set a home point. The server only does that on option 0 ("Yes"), and this
  never sends 0.
- Send anything else. One packet per skipped prompt. No prompt, no packet.
- Look at monsters, players or anything other than that one zone-in packet.
- Have settings files or memory patches.

You get nothing you couldn't get by pressing "No" yourself. You just get it
faster.

## Install

1. Download
   [mhexit.zip](https://github.com/iparanza/mhexit/releases/latest/download/mhexit.zip).
2. Extract it into Ashita's `addons` folder. You should end up with
   `addons/mhexit/mhexit.lua`.
3. In game, type `/addon load mhexit`.

No GitHub knowledge needed. The zip holds just the `mhexit` folder, so you
can also open it and drag that folder into `addons`.
