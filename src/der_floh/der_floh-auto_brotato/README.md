# Auto Brotato

Takes over the routine clicks at the end of a wave, so a strong late-game run plays itself between waves: it recycles crate items you don't want, takes the ones you do, picks level-ups and starts the next wave. Each of the four is switched on and off on its own, and all are off until you switch them on.

Auto Brotato only presses the game's own buttons (Take, Recycle, the level-up choices and Go), so everything after the click works as if you had clicked yourself, including the effects of other mods. It works with or without the Abyssal Terrors and Primal Dread DLCs, with items other mods add, and in local co-op, where every player is handled with the same settings.

## Settings

Open them in the pause menu or on the title screen with the **Auto Brotato** button. The switches and sliders also appear under Options → Mods when dami's Mod Options or Oudstand's Mod Options is installed.

| Setting | Default | Description |
| --- | --- | --- |
| Recycle unwanted crate items | Off | Recycles crate items you crossed out, and cursed-only items that aren't cursed enough |
| Take wanted crate items | Off | Takes every other crate item |
| Pick level-ups | Off | Picks one of the offered level-ups by their weights |
| Start the next wave | Off | Presses Go in the shop, and Continue on Mutation Tracker's window |
| Choice delay | `0 ms` | How long each crate item and level-up stays on screen before it is answered, up to 1000 ms; `0` answers each one the moment it shows |
| Next wave delay | `0 s` | Waits up to 10 seconds first, with a countdown above the button; Esc cancels it for that screen |
| Last wave to start | `0` | Stops starting waves after this wave, up to wave 1000; `0` never stops |

### Crate items

The **Crate items** page lists every item a crate can hold in your game. It reads them from the game each time it opens, so items from updates, DLCs and other mods show up by themselves. Click an item to cross it out: crossed-out items are recycled, all others are taken. With Abyssal Terrors, right-click an item to take it only when it is cursed, or only when its curse bonus is at least a percentage you choose.

When you own a character whose crates hold weapons, such as Primal Dread's Survivor, the page also has a **Weapons** tab that works the same way.

Several crates at the end of a wave are answered one after another, and so are the extra items a Treasure Map or a Pearl adds to a crate. A crate item the game won't let you take as it is waits for you: a Primal Dread meca weapon that still needs its effect chosen, or a weapon without a free slot and nothing to combine it with.

### Level-ups

The **Level-ups** page gives every level-up a weight from `0` to `100` (default `100`), including level-ups that other mods add. When a level-up shows, one of the offered choices is picked with a chance in proportion to its weight, so with weights 80 and 20 the first is picked four times out of five. A weight of `0` is never picked, and when every offered choice has `0`, you pick yourself.

**Set all to 0** sets every listed level-up to `0`, so Auto Brotato leaves them all to you until you raise the ones you want it to pick. **Reset** puts them all back to `100`.

### Choice delay

At the default of `0 ms`, crate items and level-ups are answered one per frame, so a whole stack is cleared in a fraction of a second once the game shows it. Raise the delay to watch each answer. The game's own pause of two seconds at the end of a wave, while your materials fly into the bag, stays as it is.

### Next wave

The shop after wave 19 offers endless mode, so Auto Brotato leaves the choice to you there. It also doesn't start a wave when a saved run continues in the shop.

With [Mutation Tracker](https://steamcommunity.com/sharedfiles/filedetails/?id=3838181407) installed, its Mutations window shows between the level-ups and the shop after a wave in which something mutated. Auto Brotato presses its Continue after the same countdown as the Go button, so Esc keeps it open for as long as you like. The window after the final wave is left to you.

## Compatibility

- Brotato 1.2.0.4 and 1.2.0.7 with its built-in mod loader 6.3.0.
- Its texts are in English, whatever language the game is set to.
- No game script is replaced or extended, which keeps it compatible with mods that change the same screens.
