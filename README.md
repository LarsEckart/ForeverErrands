# ForeverErrands

A per-character checklist for WoW Forever.

> [!IMPORTANT]
> **Nearby vendor** and **Quest** reminders require [QuestieDB for WoW Forever](https://github.com/Questie/QuestieDB/releases/latest). It supplies vendor inventories and quest starter locations and is **not included** in the ForeverErrands ZIP. Location and profession reminders work without it.

## Install

1. Download the [latest ForeverErrands ZIP](https://github.com/LarsEckart/ForeverErrands/releases/latest).
2. For all four reminder types, also download the ZIP ending in `-Forever.zip` from [QuestieDB releases](https://github.com/Questie/QuestieDB/releases/latest). Skip this step if you already have the current Forever version of QuestieDB.
3. Extract the `ForeverErrands` and `QuestieDB` folders side by side in `Interface/AddOns`. Restart WoW and check that both are enabled in the **AddOns** menu.

## Examples

Looking for bag upgrades? [Ideas & Recommendations](https://github.com/LarsEckart/ForeverErrands/blob/main/docs/ideas-and-recommendations.md) lists early bags by starting zone and the reminders to set for later upgrades.

Type `/todo` to open the checklist. Fill in **Errand**, choose **Where**, then click **Add**. To add a note first, click **Description**, type one or more lines, and click **Save**.

Hover over an errand to read its note. Click the row (not the checkbox) to edit it, even under **Completed**. Save an empty description to remove it.

- **Location** — Enter “Train Polearms” and choose **Undercity**. Get a reminder when you enter the city.
- **Nearby vendor** — Enter “Simple Wood” and choose **Nearby vendor**. Get a heads-up when you’re within 60 yards of a known seller, before you open the shop.
- **Quest** — Choose **Quest** and enter “Beach Bot”. Get a reminder when you reach level 55, when you enter Tanaris, and when you approach the Half-Buried Mech. For a quest you can gather materials for ahead of time, see [Clamlette Surprise](https://github.com/LarsEckart/ForeverErrands/blob/main/docs/ideas-and-recommendations.md#artisan-cooking-clamlette-surprise).
- **Profession** — Choose **Profession**, Shift-click a pattern in your bags, check the skill requirement, and click **Add**. Bank it now and get reminded when your skill catches up and when you next open the bank.

## Updating an errand

Say you added **Buy Simple Wood** for **Undercity**, but now you'd rather be reminded near any seller. To change the reminder type, replace the row:

1. Open `/todo`. Choose **Nearby vendor** under **Where**, enter `Simple Wood` in **Errand**, and click **Add**.
2. Once the new row appears, check the box beside the old **Undercity** row to move it to **Completed**.
3. When you buy the wood, check off the **Nearby vendor** row too. **Dismiss** only hides the popup; it keeps the errand active.

Checked off the wrong row? Click **Completed**, uncheck it, then click **Active** to return to your list. For quest chains, see [how to move a reminder to the next quest](https://github.com/LarsEckart/ForeverErrands/blob/main/docs/ideas-and-recommendations.md#updating-a-quest-chain).
