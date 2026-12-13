# Ideas & Recommendations

For example, to get the **Handmade Leather Bag** in Durotar, open `/todo`, choose **Quest** under **Where**, enter `791` (or `Carry Your Weight`) in **Errand**, and click **Add**. Enter the quest name, not the bag name. When you accept the quest, pickup reminders pause. Turning it in moves the errand to **Completed**.

## Early bags by starting zone

Find your starting zone and set a reminder for the quest that rewards the bag.

| Starting zone | Bag | Quest | Quest ID | Quest giver |
|---|---|---|---:|---|
| Dun Morogh | Canvas Latchbag | Grund and Gozwin | 97277 | Grund Drokda |
| Durotar | Handmade Leather Bag | Carry Your Weight | 791 | Furl Scornbrow |
| Elwynn Forest | Book Bag | Book Return | 91775 | Marshal Dughan |
| Mulgore | Scorched Leather Pouch | Grace of An'she and Mu'sha | 95805 | Seer Graytongue |
| Teldrassil | Soft Saber Sack | Soft Saber Pelts | 87288 | Aldia |
| Tirisfal Glades | Collecting Basket | Sticks and Bones | 86784 | Deathguard Bartholomew |
| Zephras Isle | Simple Leather Satchel | The Problem With Prideclaws | 92515 | Indari Sunseam |

A reminder can appear before you've finished a prerequisite. If the quest isn't offered yet, check **Shhh! We're Hunting Kobolds** in Elwynn Forest, **Rites of the Earthmother** in Mulgore, or **Welcome to Shen'dar Village** on Zephras Isle.

## Bag upgrades while leveling

Track the start of the chain so you get the reminder before you pass the quest giver. ForeverErrands marks that step complete when you turn it in; it doesn't automatically track the rest of the chain.

| Level | Bag | Slots | First reminder to set | Quest that awards the bag |
|---|---|---:|---|---|
| 29 | Spidersilk Pouch | 12 | **Stronger than Steel** (96260) — Yorn Grimtotem in Mulgore, Horde only | Stronger than Steel |
| 35 | Explorer's Knapsack | 14 | **Cortello's Riddle** (624) — look for a scroll aboard the pirate ships off southern Stranglethorn Vale | Cortello's Riddle (626) |
| 40 | Thawpelt Sack | 14 | **Location: Badlands** — “Read the Discs of Norgannon at the end of Uldaman” | The Platinum Discs (2439 Alliance / 2440 Horde) |
| 45 | Demon Hide Sack | 16 | **Fall From Grace** (2784) — Fallen Hero of the Horde in Swamp of Sorrows. Alliance: **Petty Squabbles** (2783) in Blasted Lands at 50 | You Are Rakh'likh, Demon (3628) |
| 55 | Red Bag | 16 | **Beach Bot** (84135) — Half-Buried Mech on the southern coast of Tanaris (59.3, 91.6) | Red Bag Blues (84146) |
| 56 | Hyjal Postal Satchel | 18 | **Mending Communications** (93197) — Sebelia in Mount Hyjal (70.9, 51.6) | Top of the Post (93269) |

Levels are planning milestones, not a guarantee that you can finish the chain solo. ForeverErrands uses QuestieDB's minimum pickup level, so **Stronger than Steel** can trigger at 23 even though it's a level 29 quest.

### Updating a quest chain

For the **Explorer's Knapsack**, all three quests are called **Cortello's Riddle**. Add the next step as a new errand rather than trying to edit the old one:

1. **Starting out:** Open `/todo`, choose **Quest** under **Where**, enter `624` in **Errand**, and click **Add**. This points you to the ships in Stranglethorn Vale.
2. **After turning in 624:** Leave the finished row in **Completed**. Choose **Quest** again, enter `625`, and click **Add** for the Soggy Scroll in Swamp of Sorrows.
3. **After turning in 625:** Repeat with `626` for the Musty Scroll in Dustwallow Marsh. Turn in this last quest to earn the bag.

If you've already accepted the next quest, its pickup reminder stays quiet. If you added the wrong step, check off that row and add the correct ID.

### Switching from a location to a quest

For the **Thawpelt Sack**, the first step of **The Platinum Discs** (2278) has no usable coordinates in QuestieDB. Choose **Badlands** under **Where**, enter `Read the Discs of Norgannon at the end of Uldaman` in **Errand**, and click **Add**.

After the dungeon, check off the **Badlands** row yourself. Choose **Quest** under **Where**, enter `2439` for High Explorer Magellas in Ironforge (Alliance) or `2440` for Sage Truthseeker in Thunder Bluff (Horde), and click **Add**.

### Bonus: another 18-slot bag

For the **Barkskin Satchel**, track **Balance Through Strength** (93952) at level 54. Find Brerufa in Mount Hyjal (20.6, 71.7). The bag isn't a direct quest reward: reach Honored with Barkskin Burrow and save 15 Deadwood Tribal Beads to trade with Dala Fairmaw.

See [MistTrek's four-bag guide](https://wow.misttrek.com/forever/stories/four-bags-for-sixty-eight-slots) for the longer routes and reputation tips.

## Artisan Cooking: Clamlette Surprise

[Clamlette Surprise](https://www.wowhead.com/forever/quest=6610/clamlette-surprise) unlocks Artisan Cooking at level 35 with 225 Cooking. Gather **12 Giant Eggs**, **10 Zesty Clam Meat**, and **20 Alterac Swiss** before you visit Dirge Quikcleave in Gadgetzan, Tanaris (52.6, 28.1).

1. Open `/todo`, choose **Quest** under **Where**, enter `6610` in **Errand**, and click **Add**. This tracks the quest pickup, not your Cooking skill or ingredient counts.
2. Add a separate **Nearby vendor** errand for `Alterac Swiss` to get a heads-up near a known seller. Check it off yourself once you have all 20.
3. Accept the quest from Dirge to pause pickup reminders. Turn it in to move the quest errand to **Completed**.
