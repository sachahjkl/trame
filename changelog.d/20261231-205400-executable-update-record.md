type: Fixed

**Preserve the install record during executable updates.** Keep the file list, channel and Windows setup choices. Keep the recovery journal if the executable or manifest is missing at registration, or if the installation record is inconsistent. Reuse the local NixOS runtime when preparing a replacement. Refuse the replacement if that runtime is missing.
