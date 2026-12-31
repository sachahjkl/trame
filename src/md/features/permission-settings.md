# Permission settings

A denial is a result, never an instruction to request access again. Only an explicit press opens settings.
The platform selects a fixed pane for the permission. The interface submits its URL to the existing launch worker.
A successful launch or a drop says nothing about authorization.

System notifications deliver a button ID to the application. Toasts use a local callback instead.
A notification action can run between frames with no window selected. A restricted process always refuses the launch.
Show the reason in a toast only when a window is selected.
Keep the controls available in the window if the system omits buttons or refuses the notification.

The drag must identify the running app even after it moves or changes name. Read the main bundle on a worker.
Use the same application checks as notifications. Never guess an installation path or offer a bare executable.
Use the window's decoded logo and its own drag state. Keep the keyboard action and the + instructions independent
of both the logo and the drop destination. Some versions of System Settings reject a drop.

Give the button the full width. At twice the default text size, long French words need that space in a 320 px window.
Put the icon beside the instructions. Dragging it preserves keyboard focus. Scope the controls to the permission:
a change of destination must end the previous button's focus and press, while a logo arriving must preserve them.
