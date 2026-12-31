# Pages release checks

Shared runners can exhaust GitHub's anonymous API quota. Only the latest release lookup needs the job token.
Keep that request in a separate step so the checker and application tool never inherit the token.
Downloads must work for visitors without credentials.

Pass one response through a fresh runner file. A failed lookup or invalid file stops deployment.
Retrying anonymously can hit the same quota or observe a different release.
Local checks use the anonymous API. Both paths compare versions before resolving the tag because publication can still be pending.
