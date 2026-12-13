# Linux AT-SPI Collection

A screen reader can search any accessible object through
[org.a11y.atspi.Collection](https://gitlab.gnome.org/GNOME/at-spi2-core/-/blob/main/xml/Collection.xml).
The application and window expose the same interface. Each match is a bus name and an object path.

## Search the public tree

- `GetMatches` searches the children of the requested object.
- `GetMatchesFrom` searches after a cursor. Use tree mode 0 for its children, 1 for its parent’s subtree,
  or 2 for the rest of the collection.
- `GetMatchesTo` searches before a cursor. Tree mode 1 or `limit_scope=true` confines the search to the parent’s subtree.
- `GetActiveDescendant` returns the focused descendant of an active window, or the AT-SPI null reference.

The cursor must belong to the collection. Searches exclude the cursor and the collection itself.
Set `traverse=false` to search only direct children of the search root.
Set `count=0` for all matches. A positive count stops the search after that many matches.
Order 1 returns the selected objects in tree order. Order 4 reverses that order.

For example, to find the previous button, call `GetMatchesTo` with tree mode 2, no scope limit,
a count of 1 and traversal enabled. Set bit 11 in the second role word for role 43.

## Match rules

The rule has D-Bus signature `(aiia{ss}iaiiasib)`. State and role words start with bits 0–31.
Each group has its own mode: 0 ignores the group, 1 requires all values, 2 requires any value,
and 3 excludes every listed value. Empty groups impose no condition in these modes.
Mode 4 requires all listed values or, for an empty group, an empty property set.
The last boolean inverts the combined result.

Attributes match the empty dictionary that Accessible returns. Interface names accept short and qualified forms.
Use `Action(click)` to find objects that currently accept a click. Text runs inside editors have no public path.
