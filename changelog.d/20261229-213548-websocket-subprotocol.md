type: Fixed

**WebSocket subprotocols are verified.** When a connection offers a subprotocol, its server must select one offered token before Trame opens the socket. Without an offer, the server must leave the subprotocol unset.
