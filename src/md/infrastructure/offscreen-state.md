# Offscreen window state

A remote client needs one platform API to set the state of a headless window. Native window commands still belong to the native event pump.
An offscreen window has no window server to confirm a request. Apply the state and geometry together on the window thread.

The virtual screen has no reserved work area. Maximized and fullscreen windows therefore use the same screen rectangle, but report distinct states.
Read both screen dimensions in one atomic load so window controls never wait for the screen lock.
Keep one restore rectangle across transitions between these two states. A minimized window has no icon rectangle, so it uses the restored rectangle.
Report the restore rectangle through placement so a saved maximized window can return to its original bounds.
