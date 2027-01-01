# Two Tired

A couch co-op game about parents, one newborn and two cats. Get through one night: clear the to-do list, stop the cat fights, and rest before the stress gets you.

Made with Godot 4.8. The models and sounds are generated in code, so there are no assets to import except the font (Fredoka, OFL licence in `fonts/`).

## Pick your night

- **Family:** mom and dad, two moms, two dads, solo mom or solo dad.
- **Names and looks:** rename the parents and the cats on the title screen, and change how they look under Customize. The game remembers them.
- **Players:** two, or one player switching between both parents.
- **Feeding:** formula takes a few steps in the kitchen and anyone can do it. Breastfeeding needs no bottles, but a parent who can breastfeed has to carry the baby to a seat (rocking chair, sofa or bed) and stay there for 10 seconds. Both leaves the two open: make a bottle or sit down to breastfeed, whichever suits the moment. Who can breastfeed is up to you: set it for each parent under Customize.
- **Solo parent is the hard mode:** nobody to hug or take over, stress climbs 25% faster, the star goals stay those of two parents, and the second burnout ends the night.

## Play

    godot --path .

Or open the folder in Godot and press F5.

| | Move | Use | Dash |
|---|---|---|---|
| Sam | W A S D | E or Space | Q |
| Alex | Arrows | Enter | Shift |
| Gamepad | Stick or D-pad | A | B, X or RB |

- **Gamepads** work in the menus too. They can be plugged in at any time, and losing one you are playing with pauses the game. Each gamepad keeps its parent all night, and a new one takes the parent without a gamepad.
- **Two players:** one gamepad plays Alex; with two, each parent gets one. Press Y on the title screen to swap who they play.
- **Solo parent:** every key set and gamepad drives the one parent.
- **One player:** Tab (Y or LB on a gamepad) switches parent. The one you leave keeps working or resting.
- Esc (Start on a gamepad) pauses, M mutes, F11 switches between full screen and a window.

Tap Use once to start a longer job. It carries on by itself until you move.

Each card on the to-do list shows its next step in bold, and everything on a timer has a bar: machines, cats about to break something, burnouts and the next hug.

## Rules

| Chore | Steps |
|---|---|
| Feed the baby (formula) | Bottle rack, formula, warmer (it spoils if forgotten), baby, then wash the bottle. There are only two. |
| Breastfeed | A parent who can carries the baby to a seat and stays until the bar fills |
| Change diaper | Baby to the changing table, then a clean diaper. Bin the dirty one: holding it is stressful. |
| Rock to sleep | Carry the baby to the rocking chair, sit, and stay 5 seconds |
| Laundry | Basket, washer, wardrobe |
| Feed the cats | Cat food, bowl. Hungry cats fight sooner. |
| Scoop the litter | Both litter boxes, then a bin. One bag holds both. |

- **Late chores** cost points and stay on the list. The baby starts crying when a baby chore is running out.
- **Cat fights** stress everyone. Leave one too long and something breaks, which also wakes the baby.
- **Cats climb** onto the kitchen counters, the bottle rack and warmer, and the formula, cat food and diaper shelves, and push things off. A tag with the cat's name shows how long you have; press Use there to shoo it, even with full hands. Fallen bottles and laundry have to be washed again, and cat food and formula spill into a mess to sweep. Counters with nothing on them are safe.
- **Stress** always climbs, faster with crying, fights and late chores. Nap (bed), sit (sofa, rocking chair), or hug with empty hands. Crying and fights halve the rest you get, unless you are holding the baby.
- **Burning out** knocks a parent out for 7 seconds and costs 40 points. The other parent can take the baby from them. Both out at once ends the night.

## Changing things

- Level layout: the text map in `scripts/house.gd`
- Skins, hair, shirts and cat coats: `scripts/looks.gd`
- Chores, timers and points: `scripts/chores.gd`
- Night length, stars and stress rates: `scripts/game.gd`
- Cat fights and how often the cats climb: `scripts/cats.gd`; how long they take to push something off: `scripts/cat.gd`
- What each piece of furniture does: `offer()` in `scripts/station.gd`

## Build

Install the Godot export templates, then:

    mkdir -p build/web build/windows build/linux && touch build/.gdignore
    godot --headless --export-release Web
    godot --headless --export-release Windows
    godot --headless --export-release macOS
    godot --headless --export-release Linux

For itch.io, zip the contents of `build/web` (with `index.html` at the top of the zip) and tick "This file will be played in the browser".

## Tests

    godot --headless --fixed-fps 60 --path . -- --controls_test
    godot --headless --fixed-fps 60 --path . -- --autoplay --seed=1

The first sends key and gamepad presses and checks the result; `--only=looks,tracking` runs just those parts. The second has bots play a full night and prints the score; add `--family=N`, `--breastfeed`, `--both`, `--solo` (one player, switching), `--lazy` (never rest) or `--idle` to compare balance.
