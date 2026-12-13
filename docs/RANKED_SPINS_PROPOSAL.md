# Items 23 (Ranked) and 24 (Ability spins): proposal for the owner and son

Nothing is built yet. Answer the questions marked **Q** (a "yes" accepts my suggestion).
Every number goes in Config with a comment so it can be tuned later.

## Saved-data change (needs the owner's OK: ground rule)
Only new fields, each with a default. Old saves load unchanged: DataService already fills missing fields from the
template. Nothing existing is renamed or removed.

```lua
Rating = 1000,          -- ranked rating
RankedGames = 0,        -- ranked matches played
PeakRating = 1000,      -- best rating reached
Abilities = {},         -- owned abilities, e.g. {Dash = true}
Ability = "",           -- equipped ability ("" = none)
LastFreeSpin = 0,       -- os.time() of the last free spin
```
**Q1. OK to add exactly these six fields?**

## Item 23: Ranked
- **Formula:** Elo. In free-for-all modes the final scoreboard counts as a set of one-on-one results (you "beat"
  everyone below you and "lose" to everyone above you), scaled so a match moves you about as much as one duel:
  K = 32 split over the other players. In team modes each player is rated on their team's average rating versus the
  other team's. A beginner gains roughly +10 to +25 for a win and loses a similar amount for a loss.
- **Which matches count:** **Q2.** My suggestion: every match of Free for All, Team Deathmatch, Last Stand,
  Capture Point and Capture the Flag counts, with no separate "Ranked" mode. Golden Shot, Keep Away (luck-heavy)
  and Zombie Horde (players vs bots) don't count. Alternative: a separate "Ranked" mode in the mode vote.
- **Minimum:** at least 2 real players (AFK players excluded), and you must have been in the match for half its
  length. Leaving early counts as last place. **Q3. OK?**
- **Tiers shown:** Bronze (below 900), Silver (900+), Gold (1100+), Platinum (1300+), Diamond (1500+).
  Shown in the lobby profile, as a small badge in the nametag, and as "+18 rating" on the results screen.
  **Q4. OK with these names and cut-offs?**

## Item 24: Abilities and spins
One ability equipped at a time (loadout menu), used with **F**, with a cooldown. **Q5. Which of these, and any
changes?**

| Ability | Rarity | What it does | Cooldown |
|---|---|---|---|
| Quick Hands | Common | Passive: reload 20% faster | - |
| Second Wind | Common | Passive: health regen starts 2 s sooner | - |
| Dash | Rare | Short burst forward (about 20 studs) | 8 s |
| Adrenaline | Rare | +25% move speed for 4 s | 20 s |
| Overshield | Epic | +40 temporary shield for 6 s | 30 s |
| Radar Ping | Legendary | Shows enemies through walls to you for 2 s | 35 s |

All abilities stay mild so a paid spin is not pay-to-win. **Q6. Abilities off in matches that count for rank?**
(My suggestion: yes, ranked stays fair.)

**Free spin:** once every 24 hours, free, cannot be bought with coins (coins can be bought with Robux, so a coin
spin would also count as a paid random item under Roblox rules). **Q7. Every 24 hours OK?**

**Lucky spin:** costs Robux, better odds. **Q8. Price?** (suggestion: 25 Robux).

| Rarity | Free spin | Lucky spin |
|---|---|---|
| Common | 60% | 25% |
| Rare | 30% | 45% |
| Epic | 8% | 22% |
| Legendary | 2% | 8% |

Inside a rarity each ability is equally likely. A duplicate turns into coins (suggestion: 100 / 200 / 400 / 800 by
rarity). The spin screen lists every outcome with its % before you spin. **Q9. Odds and duplicate coins OK?**

**Roblox rules (checked in the current docs):** every outcome's % must be shown before paying and add up to 100%.
Players in places where paid random items are restricted (PolicyService says so) will not see the Lucky spin
button; they see "Lucky spin is not available in your region", and the free spin still works. The server also
refuses the purchase for them.

## Developer product (only the owner can do this)
Roblox products exist only for a published experience. Until then the game uses Id 0, and in Studio a lucky spin
is granted for free for testing (Config.StudioTestPurchases, already used by the coin packs). When you publish:
1. Go to create.roblox.com > Creations > Arena Strike > Monetization > Developer Products.
2. Click **Create a Developer Product**. Name: Lucky Spin. Price: the answer to Q8. Click **Create**.
3. Copy the product ID and paste it into Config.LuckySpinProductId (or send it to me).
4. In the experience's Questionnaire (maturity & compliance), answer yes to "paid random items".
5. Test in Studio: Test > Player Emulator, pick a region with restricted paid random items, check the Lucky spin is
   hidden.
**Q10. Fine to leave the product for when you publish?**
