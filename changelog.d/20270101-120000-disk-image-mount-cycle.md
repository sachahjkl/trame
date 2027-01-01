type: Fixed

**macOS disk image cleanup**: Packaging and updates keep the image when the mount cannot be confirmed. Packaging reports the paths it keeps and stops if normal detachment fails.
The CLI shows hdiutil output and errors when it creates, converts or verifies the image.
