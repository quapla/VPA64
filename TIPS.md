# Tips and tricks

## Friendly codes: general rules

THost is the original `HOST.EXE`, PHost the Portable Host (as of 4.1h).

### A minefield takes the code of a planet

A minefield has no code of its own. What counts is the code of the planet that belongs to the owner of the field and lies closest to its middle. Whoever changes that planet changes the field as well. Ships with exactly this code fly through safely.

*Holds for: THost, PHost, planets.nu*

### Same code: beaming up is allowed

If your ship is at a foreign planet and both have the same code, the beam up missions (Gather …) can fetch cargo from there. Upper and lower case must be the same.

*Holds for: THost, PHost, planets.nu*

- **PHost:** codes with a special effect (e.g. `mkt`) never count as equal.

### Careful: same code at a foreign starbase

If the base has the order “Force a Surrender”, a ship with the same code gives itself up – it then belongs to the enemy. So before beaming up, think about whether a base could be there.

*Holds for: THost, PHost, planets.nu*

### Super Spy: a leading X leaves the planet alone

Bird ships on Super Spy can force their own code on the planet (Super Spy Deluxe). If the code of the **ship** starts with `X` or `x`, they do not; the planet is still spied on.

*Holds for: THost, PHost, planets.nu*

### Alliance with ffX

`ffX` on a ship offers race X an alliance (1–9, `a` = Rebels, `b` = Colonies). It is valid once the other side has set its code too. One turn is enough: after that the alliance stays until somebody ends it with `eeX`.

*Holds for: THost*

- **PHost:** does not know `ffX`; alliances are made there with commands like `allies add 5`.
- **planets.nu:** does not have `ffX` in its list of friendly codes.

## Web mines at planets.nu: which alliance protects you?

What counts is the level the **owner of the web grants you**, not the level you grant him. How much is needed is set for each game under “Other Rule Options”, separately for two things:

- **Diplomatic web immunity** – your ship hits no web while it moves: depending on the game from Safe Passage, from Share Intel, only with a Full Alliance, or never.
- **Diplomatic web drain immunity** – the web drains no fuel: the same level as above, or already from Safe Passage.

Two cases are common:

- **Normal:** only a Full Alliance protects against hits, Safe Passage already protects against the drain. So with Safe Passage alone you can still get stuck in the web.
- **Classic rules:** Safe Passage protects against both.

For normal mines Safe Passage is always enough.

*Holds for: planets.nu*
