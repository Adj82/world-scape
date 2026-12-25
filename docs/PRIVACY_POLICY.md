# Privacy policy: DRAFT

> **Status: draft, not legal advice.** Fill in every `[PLACEHOLDER]`, pick the options marked **[DECIDE]**, and host the final text at a public URL (Google Play wants a web page, not a PDF). Then put that URL in the Play Console and in `game/core/app_info.gd`, which switches on the Privacy policy button in Settings.
>
> The policy has to match what the game really does. If we add analytics, cloud save, accounts or purchases later, update this page **before** that version ships.

---

## Read this first: who is the game for? **[DECIDE, big one]**

How we answer Google Play's **Target audience** question changes which rules apply to us. This matters most for ads.

| Option | What it means | Ads |
|---|---|---|
| **A. 13+ only** ("not designed for children") | The simplest path. We still keep the content gentle and rated *Everyone*, but we don't *target* kids in the store listing. | Normal AdMob. Ads are capped at **G** content rating in `core/ads.gd`. Personalised ads need consent (UMP) in the EU/UK. |
| **B. Mixed audience** (includes under-13 age groups, not primarily for children) | Google Play **Families policy** applies. | Only **Families-certified** ad SDKs (AdMob qualifies when configured correctly). Under-13 users must get child-directed ads: no personalised ads, no advertising ID. In practice this needs an age screen. |
| **C. Primarily for children** | Families policy in full. Possibly the *Teacher Approved* programme. | Child-directed treatment for **everyone** (`CHILD_DIRECTED = true` in `core/ads.gd`), no personalised ads, stricter review. Ad revenue is much lower. |

**My recommendation: A (13+) at launch.**
- Our design already says "all ages, never scary", so families can still enjoy the game.
- The Families-policy setup (age screen, certified SDK settings, stricter review) can wait until we see who actually plays.

**Honest risk:** Google Play [may reject](https://support.google.com/googleplay/android-developer/answer/9867159) a 13+ app whose listing suggests it is for children, and it names youthful animation and young characters as examples. Google can decide an app "appeals to children" from its art and listing even if we tick 13+. Cute ghost cats are close to that line. In that case Google would ask us to follow Families rules anyway. To lower the risk:
- Keep the store art and text aimed at cozy-puzzle players in general, not at kids (no "for kids", no nursery-style visuals in the listing).
- Keep ads at G rating.

A careful alternative is **C with ads that never personalise**. It earns less money but is always safe. Talk it through before the first upload.

---

## Privacy Policy for [GAME NAME]

*Last updated: [DATE]*

[GAME NAME] ("the game") is made by [DEVELOPER NAME] ("we", "us"). This policy explains what information the game uses and why.

### The short version
- There's no account, no sign-in and no chat.
- We don't ask for your name, email, contacts, photos or location.
- Your progress is saved **only on your device**.
- **If the game shows ads**, our ad partner Google AdMob collects some device information to show and measure ads (see below).

### Information stored on your device
The game keeps a save file on your device with your progress: stars, coins, levels, restored rooms, decor choices, story progress, sound/music/vibration settings, the daily-gift calendar and how many reward videos you watched today (to enforce a daily limit).

This file never leaves your device and we can't see it. Uninstalling the game deletes it. You can also wipe it in **Settings → Reset progress**.

### Advertising **[DECIDE: keep this section only if ads are on]**
The game can show optional **rewarded video ads**. You choose to watch one in exchange for in-game coins or a hint. To do this we use **Google AdMob**, provided by Google LLC. AdMob may collect and use:
- your device's **advertising ID**, **app set ID** and similar device identifiers,
- **approximate location** (from your IP address),
- how you use the app (such as launches, taps and video views) and how you interact with ads, and
- crash, diagnostic and performance information.

Google uses this to show ads, limit how often you see them, measure them and prevent fraud. **[DECIDE: depends on the audience choice above]**
- **Option A:** if you are in the EEA, the UK or Switzerland, we ask for your choice before any ad is requested, and you can change it later in **Settings → Privacy choices**.
- **Options B/C:** for users under 13 (or for all users), ads are requested as child-directed: no personalised ads and no advertising ID.

You can reset your advertising ID or opt out of personalised ads in your Android settings (*Settings → Google → Ads* or *Settings → Privacy → Ads*).

See how Google uses information from apps that use its services: https://policies.google.com/technologies/partner-sites, and Google's privacy policy: https://policies.google.com/privacy.

### Children
[Option A] The game isn't directed at children under 13, and we don't knowingly collect personal information from them. Ads are limited to content suitable for general audiences.
[Options B/C] We follow the Google Play Families policy. For children we only use Families-certified ad services, set to child-directed treatment, with no personalised ads.

### Purchases
The game has no real-money purchases right now. **[DECIDE: update if coin packs arrive; purchases are handled by Google Play, and we never see your payment details.]**

### Security
We don't run servers that store your data. The save file lives in the game's private storage on your device.

### Changes to this policy
If the game starts using information differently, we'll update this page and change the date above before that version is released.

### Contact
Questions or requests: **[CONTACT EMAIL]**
[DEVELOPER NAME], [COUNTRY / ADDRESS IF REQUIRED]
