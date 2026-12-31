# Mac update publication

The tag job takes the disk image from the latest successful Darwin push for the verified release commit.
Branch and artifact names select the source. Neither name changes the repository, workflow, attempt or archive checks.
Do not fall back to an earlier run if the latest run fails.
Tower publishes before it advances master. Its versioned release branch must name the exact version being published.

The Ubuntu job uses the product tool for signing and verification. The tool owns the manifest format and the product's public key.
Run the tool from its checkout because some product tools require that working directory. Pass absolute paths to the disk image and manifest.
The release job supplies the existing private key only to the signing step. Only the signing command receives it.
The signing action needs no GitHub token. The Darwin job needs no update key.

The prepared checksum comes from the disk image extracted from the verified archive.
Record that digest before signing. Compare both the disk image and its checksum against it after verification.
The disk image and its checksum are inputs. The action writes only the manifest and signature beside them.
If either command fails, or if the disk image or checksum changes, discard the new manifest and signature.
