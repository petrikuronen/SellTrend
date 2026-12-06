> SellTrend is made for and tested on the WoW Forever client. It will not work on retail or Classic.
>
> The default language is Swedish. Switch to English under **Options → AddOns → SellTrend** (or the **Settings** button in the SellTrend window), or type `/selltrend lang en`. Your choice is saved.

## What it does

SellTrend keeps a record of everything you sell on the auction house and helps you answer three questions: *what did I get for this last time, what will it sell for now, and what are my bags worth?*

### Sales history and price trend
- Every **"Auction successful"** mail is logged when you open your mailbox: item, count, price per item and what you received after the AH cut.
- **Expired auctions** are logged too, so you can see how often an item actually sells.
- Click an item to see a **price graph** of your sales (yellow) and expired listings (red). Hover a point for date, price and amount.
- The **estimated price** is the median of your last 5 sales, and the **trend** shows how your latest sale compares to the ones before.
- If something sells while you are online, SellTrend records the exact time from the chat notice. Sales that happened while you were offline get the time you collected the mail, marked with **~**.

### AH analysis
Search the auction house and click an item. A panel next to the AH window shows:
- **Lowest/ea**: the cheapest buyout.
- **Likely/ea**: the price where the cheapest 20 % of all listed items have been passed. A few cheap listings will not drag the price down. With fewer than 5 items listed, the lowest price is used.
- **Your last / your median**: your own sales, and how much the likely AH price differs from them.
- How often the item has expired for you, and a warning if your last expired listing was above today's likely price.
- Whether the item pays better on the AH or at a vendor (see *AH or vendor?* below).

Your own auctions are not counted as competition. Use **-** and **+** in the panel's corner, or the settings page, to change its size.

### Bag value
Hover your **backpack** or the **money** in your bags to see what everything is worth:
- **Gray items** at vendor price
- **Watched items** at estimated AH price, after the 5 % cut
- **Everything else** at vendor price
- **Ignored items** are left out (see below)

Below that you see what you have sold today and since your last reset, and the money on your character.

The same breakdown is shown in the SellTrend window. `/selltrend bags` lists every item with its category, count and value.

### Watch list and ignore list
- **Watch** the items you usually sell: drop them into the slot in the window, or **Alt-click** them in the AH, your bags or a chat link. They are valued at their estimated AH price.
- **Ignore** what you are not going to sell, like your mana drinks, skinning knife or swap gear: hold **Ctrl** while dropping or Alt-clicking. Ignored items are not counted in the bag value.

### AH or vendor?
Not everything is worth posting. SellTrend works out what an item is **expected** to give on the AH: the price after the 5 % cut, times how often it actually sells for you (your last 10 listings), minus the deposit you lose each time it expires. The item tooltip then says **Sell to vendor** or **AH pays better**.

Watched items that pay better at a vendor get an orange **V** in the watch list and are counted at vendor price in the bag value. An item needs at least 3 listings before SellTrend gives a verdict.

### Farm session
Press **Reset** before you start farming. The bottom row of the window then shows the session time, what you have sold, how much your bag value has grown, the total and **gold per hour**. A short version is shown in the bag tooltip. Time only counts while you are logged in.

The bag value drops if you buy things, bank items, use up consumables or post on the AH (until it sells), so the hourly rate can be on the low side.

### Sold today and since reset
The bottom of the window shows what you have earned **today** and **since your last reset**, split into AH and vendor. Press **Reset** before a farming session to see what it was worth.

AH earnings are the sale price minus the AH cut. The **deposit** you paid when posting comes back in the same mail, but it is not counted as earnings, since it was your own money. That is why WoW's "You gained" message can be higher than SellTrend's total. The chat line for each sale shows the deposit separately, for example `received 21s 71c (+1s 20c deposit back)`.

### Several characters
- Each sale remembers which character sold it. The history and the "sold today / since reset" counters show the character you are logged in on. Estimated prices and trends use the sales of all your characters.
- New characters are added automatically when you log in. Use the **Characters** button to check which ones to add up. Their combined totals are shown on their own row in the bag tooltip.
- The checkboxes are **per character** and none are checked by default. Your main can add up an alt without the alt adding up your main.
- Only characters on the **same realm and faction** are added up, since money cannot be moved between them.
- The Characters panel also shows how much **gold** each character has, with a total for the checked ones. Other characters show the amount from when you were last logged in on them.

### Tooltips
Items you have sold show your last price, estimated price, sold/expired count, whether they pay better on the AH or at a vendor, and the latest AH likely price in their tooltip.

## Commands

| Command | What it does |
|---|---|
| `/selltrend` | Open or close the window (also in the addon menu by the minimap) |
| `/selltrend options` | Open the settings: language, chat log, auto-watch, minimap button, size of the window and AH panel (also under Options → AddOns → SellTrend) |
| `/selltrend lang en` / `sv` | Switch language between English and Swedish |
| `/selltrend add [item]` / `del [item]` | Watch / stop watching an item |
| `/selltrend ignore [item]` / `unignore [item]` | Ignore / include an item in the bag value |
| `/selltrend bags` | List the items in your bags and which category they count in |
| `/selltrend reset` | Reset the "sold since" counter |
| `/selltrend claim` | Assign older sales without a character to the character you are logged in on |
| `/selltrend auto` | Toggle auto-watching of items you sell |
| `/selltrend chat` | Toggle SellTrend messages in chat |
| `/selltrend minimap` | Show or hide the round minimap button (off by default, drag it to move) |
| `/selltrend help` | Show all commands |

`/sl` works as a shortcut, unless another addon already uses it.

## Good to know
- Sales are read from your mail, so they are logged when you **open the mailbox**. Sales from before you installed SellTrend are only picked up if the mail is still there.
- Vendor sales are counted as money gained while a vendor window is open. Buybacks are not subtracted.
- Returned deposits are not counted as earnings, and deposits lost on expired auctions are not subtracted.
- Items without any sales or AH search are valued at vendor price until SellTrend has a price for them.
- The AH analysis is more accurate if all auctions for the item are loaded. Scroll down the list if the panel says not all are loaded.

## Feedback
Found a bug or have an idea? Leave a comment with a screenshot of any red error text, and tell me which language your WoW client uses.

## License
MIT
