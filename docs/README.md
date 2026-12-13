# Game Engine PAL — Documentation Map

**Team:** M13 — Andres Reyes Fragoso, Chase Grigsby, Jacob Napoles  
**Scope:** PAL gameplay, assets, rendering interfaces, architecture, and integration plans.  
**Reference snapshot:** Existing local source and `docs/API.md` consolidated contract (December 9–10, 2026).

## Find what you need

| Looking for… | Open this file |
|---|---|
| **An existing Ada procedure/function and a one-line purpose** | [API.md](API.md) |
| How the player moves or how level files load | [api/PLAYER_AND_LEVELS.md](api/PLAYER_AND_LEVELS.md) |
| Prefab definitions, entity state, and collision queries | [api/PREFABS_AND_WORLD.md](api/PREFABS_AND_WORLD.md) |
| Input commands, physics, actions, and simulation ticks | [api/GAMEPLAY_AND_INPUT.md](api/GAMEPLAY_AND_INPUT.md) |
| PNG sprite keys, placeholder creation, and artwork rules | [api/SPRITE_ASSETS.md](api/SPRITE_ASSETS.md) |
| **Running the graphical demo**, its controls, and how the frontend works | [api/RENDERING.md](api/RENDERING.md) |
| Game render snapshots and YARLib's existing draw calls | [api/RENDERING.md](api/RENDERING.md) |
| How to replace the placeholder artwork | [api/SPRITE_ASSETS.md](api/SPRITE_ASSETS.md) |
| Component ownership, update flow, and state ownership | [integration/ARCHITECTURE.md](integration/ARCHITECTURE.md) |
| **Not yet implemented:** proposed gameplay facade | [integration/PROPOSED_GAME_API.md](integration/PROPOSED_GAME_API.md) |
| **Not yet implemented:** requested renderer adapters | [integration/RENDERER_REQUESTS.md](integration/RENDERER_REQUESTS.md) |
| Future gameplay, priorities, and open decisions | [integration/ROADMAP_AND_DECISIONS.md](integration/ROADMAP_AND_DECISIONS.md) |
| Error policies, acceptance criteria, and test evidence | [TESTING.md](TESTING.md) |

## How to use this library

1. Start with **[API.md](API.md)** to find a symbol in seconds. All entries there are implemented public declarations at the documented snapshot; **proposals are not mixed into that list**.
2. Follow the symbol's topic link to see parameters, behavior, limitations, and examples.
3. For interfaces that **do not exist yet**, use `integration/` and keep their `PROPOSED` / `REQUESTED` labels visible during planning.
4. The `.ads` package specifications under `game/src/` and the corresponding YARLib packages are the source of truth if code changes. Update the short reference and the detailed guide together when an API changes.
5. Game-specific handoff and status documents remain in `game/docs/`; library-wide design remains in repository-root `ARCHITECTURE.md`. Neither is replaced by these documents.

## Source preservation and provenance

This library **reorganizes** the 1,795-line `docs/API.md` *Game Engine PAL — API Contract* (draft v0.1.0, December 9, 2026), rather than deleting its detailed contract. Original sections and their new locations:

| Original contract sections | Destination |
|---|---|
| §§1–4: purpose, roles, principles, status definitions | `integration/ARCHITECTURE.md` |
| §4A: current game integration | `api/GAMEPLAY_AND_INPUT.md` |
| §4A: sprite packages, permanent assets, per-entity sprites | `api/SPRITE_ASSETS.md` |
| §4A: render view, legacy demo limitation | `api/RENDERING.md` |
| §4A: original verification status | `TESTING.md` |
| §§5–6: player logic and levels | `api/PLAYER_AND_LEVELS.md` |
| §§7–7A: prefabs and runtime world | `api/PREFABS_AND_WORLD.md` |
| §8: proposed `Game_API` facade | `integration/PROPOSED_GAME_API.md` |
| §9: static map and runtime architecture | `integration/ARCHITECTURE.md` |
| §10: existing renderer interfaces | `api/RENDERING.md` |
| §11: requested renderer APIs | `integration/RENDERER_REQUESTS.md` |
| §§12–14: initialization, coordinates, prefab-to-sprite | `integration/ARCHITECTURE.md` |
| §§15–17: future gameplay and replay shadows | `integration/ROADMAP_AND_DECISIONS.md` |
| §§18–19: errors and acceptance tests | `TESTING.md` |
| §§20–23: implementation priorities, change control, decisions | `integration/ROADMAP_AND_DECISIONS.md` |

**Original metadata:** document owner Andres Reyes Fragoso; committed baseline `91babbf`; working-tree scope through December 9, 2026; initially labeled a draft requiring team agreement for proposed APIs. The sections retain that historical context. The *updated* full-suite verification is separately recorded in [TESTING.md](TESTING.md).

**Maintenance rules:** Keep `API.md` short and implemented-only; detailed behavior belongs under `api/`, architectural guidance and proposals under `integration/`, and test evidence under `TESTING.md`. Avoid copying complete descriptions into multiple files. Maintain relative links and preserve factual distinctions between implemented, verified, proposed, and requested behavior.

## Historical source metadata (original December 9 contract header)

**Project:** Game Engine PAL

**Document Version:** 0.1.0 — working documentation update, December 9, 2026

**Committed Baseline:** Git commit `91babbf`

**Working-Tree Scope:** Gameplay, runtime PNG validation, and permanent default sprite generation through December 9, 2026; local changes not yet committed.

**Document Owner:** Andres Reyes Fragoso

**Status:** Draft — proposed APIs require team agreement before implementation
