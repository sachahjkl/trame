type: Fixed

**Windows leave the screen when closing starts.** `host.hosts_withdraw` stops new frames and posts before
workers finish. On Wayland, a pending close no longer leaves the window visible during this wait.
The renderer keeps its native surface until it releases its target.
Closing or hiding a Wayland window discards its unfinished text input, drop offer and activation request.
Late events from that window leave the new window's keyboard and pointer focus intact.
