# Content plan: making world-scape last

> Living document. How the game grows after the first 8 rooms, and the levers we have for keeping it fun for weeks rather than days.
> Everything here is a proposal. Items marked **[DECIDE]** need the owners' call before they're built.

## 1. How long is the game today?

| | Rooms | ★ needed | Wins needed (1★ per win) | Rough play time* |
|---|---|---|---|---|
| Before this update | 3 (Foyer, Kitchen, Library) | 72 | 72 | 3–5 h |
| **With all 8 rooms (MVP + Phase 2)** | 8 | 282 | 282 | 12–20 h |
| Phase 3 wing (proposal below) | +6 | ≈ +360 | ≈ +360 | +15–25 h |

\* 2.5–4 min per level including mansion time. At 3–4 sessions a day of ~10 minutes, 8 rooms take about **3–4 weeks** for a casual player. That's on target for "about 1 room per 1–2 days" early on, with later rooms taking 3–4 days.

**Pacing risk:** rooms 6–8 cost 42–50★ each. If the same three mini-games feel repetitive by then, players drop. The levers below are ordered by how much they help with that.

## 2. Levers, in recommended order

### 2.1 Room-completion chests (cheap, high value)
Each completed room pays a one-off coin chest (e.g. 200 → 500 🪙, rising per room) plus a **memento**, a small item for the ghost album (see 2.3). It gives a burst of reward at the moment of peak satisfaction. **[DECIDE]** amounts.

### 2.2 A fourth mini-game: "Moonlight Picross" (nonogram) **[DECIDE]**
A nonogram whose solved picture **is the next mansion item**, so it reuses the Cursed Vines silhouette masks. Nonograms can be generated and checked for a unique solution offline, the same pipeline as Séance. It adds variety exactly where rooms 6–8 need it.
Alternatives: "Haunted Pipes" (pipe-connect, generated at runtime like Potion Sort) or "Spirit Tiles" (triple-match tile clearing; very popular, but needs more art).

### 2.3 Ghost album / mementos
One memento per freed ghost (the Doorkeeper's key, the Cook's recipe card, …) shown on a page with a short story line. It costs almost nothing in art (one icon each) and gives completionists a goal. It also makes the story re-readable.

### 2.4 Star milestones inside a room
Every 25% of a room restored unlocks a short Wisp or ghost line and a small coin gift. It breaks the 50★ rooms into four steps that each feel finished.

### 2.5 Seasonal decor events (Phase 3, live-ops)
Limited-time decor styles for restored rooms (Halloween pumpkins in the Foyer, winter garlands in the Ballroom), earned through an event track that stays open for a fixed number of days. These need the backend for timing. **[DECIDE]** whether to do events at all, since they need someone keeping them running.

### 2.6 Phase 3 wing: "The East Wing" (about 6 rooms)
After the finale, the Lady's will reveals a sealed East Wing, which gives a natural sequel hook (see `docs/STORY.md`). Candidate rooms: Conservatory, Master Bedroom, Portrait Gallery, Wine Cellar, Observatory, Boathouse. Each is 55–65★. Ship it as a content update after launch.

### 2.7 Daily gift + rewarded ads
Done in this update (7-day coin calendar, ×2 coins). Coins only, never stars.

## 3. Things we should NOT add (my recommendation)
- **An energy or lives timer.** The GDD already says no. It fights the cozy feel and our audience hates it; ads and coins do the monetisation work.
- **Buying stars.** That would break fairness and make the progress meaningless.
- **Loot boxes.** A Google Play disclosure burden and a bad look for an all-ages game.

## 4. Proposed order of work after this update
1. Real art for the Foyer (proves the AI art pipeline: guide image → prompts → drop-in PNGs).
2. Android build on a real phone (performance, touch feel, Potion Sort generation time).
3. Room-completion chests + star milestones (2.1, 2.4).
4. Playtest with 3–5 people, then tune economy numbers.
5. Ghost album (2.3).
6. Fourth mini-game (2.2).
7. Play Console closed test (12 testers × 14 days) → launch.
8. East Wing (2.6), events (2.5).
