--[[
* mhexit - Skips the "set the Mog House exit as your home point" prompt.
*
* Phoenix starts event 30004 when you leave the Mog House on a different
* main job than you entered with. The event is carried in the zone-in
* packet (0x00A). This addon removes the event from that packet, so the
* client never opens the prompt, and then sends the same event end packet
* (0x05B) the client would send if you picked "No".
*
* It sends exactly one packet per skipped prompt and never sets a home point.
*
* /mhexit      - Turns skipping off or on. Off lets the prompt through.
* /mhexit on   - Skip the prompt (default on load).
* /mhexit off  - Show the prompt, so you can set the home point yourself.
* /mhexit help - List the commands and the current state.
--]]

addon.name    = 'mhexit';
addon.author  = 'iparanza';
addon.version = '1.3';
addon.desc    = 'Declines the Mog House exit home point prompt after a job change.';
addon.link    = 'https://github.com/iparanza/mhexit';

require 'common';

local chat = require 'chat';
local ffi  = require 'ffi';

-- Event id of the Mog House exit home point prompt.
local EXIT_EVENT_ID = 30004;

-- Value sent as the menu choice. The server only sets a home point on 0 (Yes).
local DECLINE_OPTION = 1;

-- Offsets into the zone-in packet (0x00A).
local OFF_UNIQUE_NO     = 0x04;
local OFF_ACT_INDEX     = 0x08;
local OFF_SERVER_STATUS = 0x1F;
local OFF_EVENT_NO      = 0x40;
local OFF_EVENT_NUM     = 0x62;
local OFF_EVENT_PARA    = 0x64;
local OFF_EVENT_MODE    = 0x66;
local OFF_SEND_COUNT    = 0xAC;

-- Seconds to wait for a position update before replying on any outgoing packet.
local REPLY_FALLBACK_SECONDS = 5;

-- The event end packet waiting to be sent, or nil.
local pending = nil;

-- os.clock() value when the pending reply was built.
local pendingSince = 0;

-- When false the prompt is left alone. Not saved, so it is true after every load.
local skipping = true;

--[[
* event: command
* desc : Handles /mhexit [on|off|help].
--]]
ashita.events.register('command', 'mhexit_command_cb', function (e)
    local args = e.command:args();
    if (#args == 0 or args[1]:lower() ~= '/mhexit') then
        return;
    end

    e.blocked = true;

    local arg = (args[2] or ''):lower();
    if (arg == 'help') then
        local lines = {
            '/mhexit      - Flip between skipping and showing the prompt.',
            '/mhexit on   - Skip the home point prompt.',
            '/mhexit off  - Show the prompt, so you can set the home point.',
            '/mhexit help - Show this list.',
            string.format('Right now: %s.', skipping and 'skipping' or 'showing'),
        };
        for _, line in ipairs(lines) do
            print(chat.header(addon.name):append(chat.message(line)));
        end
        return;
    end

    if (arg == 'on') then
        skipping = true;
    elseif (arg == 'off') then
        skipping = false;
    else
        skipping = not skipping;
    end

    local state = skipping and 'Skipping the home point prompt.' or 'Prompt is back on. You will be asked on your next job change exit.';
    print(chat.header(addon.name):append(chat.message(state)));
end);

--[[
* event: packet_in
* desc : Removes the prompt event from the zone-in packet.
--]]
ashita.events.register('packet_in', 'mhexit_packet_in_cb', function (e)
    if (e.id ~= 0x00A or e.blocked) then
        return;
    end

    -- A new zone-in drops any reply that was still waiting.
    pending = nil;

    if (not skipping) then
        return;
    end

    if (struct.unpack('H', e.data_modified, OFF_EVENT_PARA + 1) ~= EXIT_EVENT_ID) then
        return;
    end

    local uniqueNo = struct.unpack('I', e.data_modified, OFF_UNIQUE_NO + 1);
    local actIndex = struct.unpack('H', e.data_modified, OFF_ACT_INDEX + 1);
    local eventNum = struct.unpack('H', e.data_modified, OFF_EVENT_NUM + 1);

    -- Clear the event fields and the "in event" status, as in a normal zone-in.
    local raw = ffi.cast('uint8_t*', e.data_modified_raw);
    raw[OFF_SERVER_STATUS] = 0;
    -- SendCount is the number of event NPCs the client waits for before it
    -- shows your character. The server sets it to 1 for any zone-in event.
    for _, off in ipairs({ OFF_EVENT_NO, OFF_EVENT_NUM, OFF_EVENT_PARA, OFF_EVENT_MODE, OFF_SEND_COUNT }) do
        raw[off]     = 0;
        raw[off + 1] = 0;
    end

    -- Event end (0x05B): UniqueNo, EndPara, ActIndex, Mode (0 = end), EventNum, EventPara.
    pending      = struct.pack('BBBBIIHHHH', 0x5B, 0x0A, 0x00, 0x00, uniqueNo, DECLINE_OPTION, actIndex, 0, eventNum, EXIT_EVENT_ID):totable();
    pendingSince = os.clock();
end);

--[[
* event: packet_out
* desc : Sends the reply with the first position update in the new zone.
*        If none shows up in time, any outgoing packet will do, so the
*        server is never left thinking you are still in the event.
--]]
ashita.events.register('packet_out', 'mhexit_packet_out_cb', function (e)
    if (pending == nil) then
        return;
    end

    if (e.id ~= 0x015 and os.clock() - pendingSince < REPLY_FALLBACK_SECONDS) then
        return;
    end

    AshitaCore:GetPacketManager():AddOutgoingPacket(0x05B, pending);
    pending = nil;

    print(chat.header(addon.name):append(chat.message('Declined the Mog House exit home point prompt.')));
end);
