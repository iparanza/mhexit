# mhexit: skip the Mog House exit home point prompt

An Ashita v4 addon for Phoenix, submitted for addon review. It is not on the
approved list. Do not load it on Phoenix unless staff approve it.

Status: not tested in game. See "Not verified" below.

## What it removes

On Phoenix, leaving the Mog House on a different main job than you entered
with starts event 30004 in the city you exit to:

> For your own safety, it is recommended you set the Mog House exit as your
> home point after changing jobs.
> Set this as current home point? Yes / No

The server decides this (`modules/custom/lua/moghouse_exit_homepoint.lua` in
the Phoenix source). You cannot move until you answer. mhexit answers "No"
for you and keeps the prompt from opening.

## How it works

The whole addon is `mhexit/mhexit.lua`, about 90 lines. It does two things.

1. Incoming zone-in packet (`0x00A`). If its event id (`EventPara`, offset
   `0x64`) is 30004, the addon zeroes the event fields (`EventNo`,
   `EventNum`, `EventPara`, `EventMode`) and the status byte
   (`server_status`, offset `0x1F`) in the client's copy of the packet. The
   client then loads the zone as if no event was attached. Any other zone-in
   packet is left untouched.
2. Outgoing event end packet (`0x05B`). On the first position update
   (`0x015`) the client sends in the new zone, the addon adds one event end
   packet for event 30004 with option 1. This is the packet the client sends
   when a player closes the prompt. The server ends the event and clears the
   player's "in event" state.

The server module sets a home point only when the option is 0 ("Yes"), so
this addon can never set one.

## What it does not do

- It sends one packet per skipped prompt and nothing else. With no prompt,
  it sends nothing.
- It reads no packets other than `0x00A`, and reacts to nothing about
  monsters, players or the world.
- It has no commands, no settings and no memory patches.
- It gives nothing a player could not get by pressing "No". The only gain is
  not waiting on the prompt.

## Not verified

- The addon has not been run in game, because unapproved addons may not be
  used on Phoenix.
- Option 1 for "No" is an assumption. The real client's value was not
  captured. Any value other than 0 declines on the server side.
- If the event end packet were lost, the server would keep the player in the
  event state until the next zone change.

## Install

Copy the `mhexit` folder into Ashita's `addons` folder, then
`/addon load mhexit`.
