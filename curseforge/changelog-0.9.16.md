## 0.9.16

Same content as 0.9.15. A text file was uploaded here as 0.9.15 by mistake. If you got a .md file instead of the addon, this update fixes it.

## 0.9.15

**AH or vendor?**
- SellTrend works out what an item is **expected** to give on the AH: the price after the 5 % cut, times how often it actually sells for you (your last 10 listings), minus the deposit you lose each time it expires.
- The item tooltip and the AH analysis panel show **Expected on AH** and either **Sell to vendor** or **AH pays better than vendor**.
- Watched items that pay better at a vendor get an orange **V** in the watch list and count at vendor price in the bag value.
- An item needs at least 3 listings before it gets a verdict.
- The deposit is now saved when you post and when a sale comes in. For older sales, 30 % of the vendor price is assumed until real values come in.

**Farm session**
- **Reset** now starts a farm session.
- A new row at the bottom of the window shows the session time, what you have sold, how much your bag value has grown, the total and **gold per hour**. Hover the row for an explanation.
- A short version is shown in the bag tooltip.
- Time only counts while you are logged in, and it carries over through logout and `/reload`.
- Gold per hour is shown after 5 minutes.

**Other**
- The window is 44 pixels taller to make room.
