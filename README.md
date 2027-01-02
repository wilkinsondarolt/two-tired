# Two Tired

A couch co-op game about parents, one newborn and two cats. Get through the night shift or the day shift: clear the to-do list, stop the cat fights, and rest before the stress gets you.

Made with Godot 4.8. The models and sounds are generated in code, so there are no assets to import except the font (Fredoka, OFL licence in `fonts/`).

## Pick your shift

- **Night or day:** the night runs from ten until six. The day runs from nine to five and adds tummy time, a package at the door and work on the computer. Pick one on the title screen.
- **Family:** mom and dad, two moms, two dads, solo mom or solo dad.
- **Names and looks:** rename the parents and the cats under Our family on the title screen, and press Change look to dress each one. The game remembers them.
- **Players:** two on this screen, on your own switching between both parents, or two online. Each is a button on the title screen.
- **Feeding:** formula takes a few steps in the kitchen and anyone can do it. Breastfeeding needs no bottles, but a parent who can breastfeed has to carry the baby to a seat (rocking chair, sofa or bed) and stay there for 10 seconds. Both leaves the two open: make a bottle or sit down to breastfeed, whichever suits the moment. Who can breastfeed is up to you: switch it on or off for each parent under Our family.
- **Playing on your own** slows the night down: chores and cat trouble come 35% slower and the star goals are lower. For a solo parent they come 20% slower.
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
- **On your own:** Tab (Y or LB on a gamepad) switches parent. The one you leave keeps working or resting.
- **Language:** English or Brazilian Portuguese. It starts in the language of your computer or browser; the button on the title screen switches, and the game remembers it. Online, each player reads their own.
- **Online:** one player makes a room and the other joins with its five-digit code, from any mix of browser, phone and desktop. The one with the room picks the family and plays the first parent; the other can change their own look while they wait. Every key set and gamepad drives your own parent. If the other player drops out you get both parents, and they can come back with the same code.
- **Touch:** phones get a thumb stick and buttons for Use, Dash, Switch and pause. Turn them on or off with the Touch button on the title screen. Hold the phone sideways.
- Esc (Start on a gamepad) pauses, M mutes, F11 switches between full screen and a window. In a browser, use the Full screen button in the menu or on the pause screen.

Tap Use once to start a longer job. It carries on by itself until you move.

Each card on the to-do list shows its next step in bold, and everything on a timer has a bar: machines, cats about to break something, burnouts and the next hug.

## Rules

| Chore | Steps |
|---|---|
| Feed the baby (formula) | Bottle rack, formula, warmer (it spoils if forgotten), baby, then wash the bottle. There are only two. |
| Breastfeed | A parent who can carries the baby to a seat and stays until the bar fills |
| Burp the baby | After every feed: pick them up and press Use, or stay seated after breastfeeding. They won't sleep before it. |
| Change diaper | Baby to the changing table, then a clean diaper. Bin the dirty one: holding it is stressful. |
| Rock to sleep | Carry the baby to the rocking chair, sit, and stay 5 seconds |
| Laundry | Basket, washer, dryer, wardrobe. Washing and drying take 10 seconds each. |
| Feed the cats | Cat food, bowl. It comes up once both cats have emptied their dish. Hungry cats fight sooner. |
| Cook a meal (a snack at night) | Ingredients from the fridge, stove (9 seconds; it burns if forgotten), then eat it at the kitchen table, which also calms you down |
| Tummy time (day) | Lay the baby on the play mat in the nursery, then play for 5 seconds |
| Get the package (day) | The doorbell rings: take it from the front door, open it on a counter, and put the diapers on the shelf |
| Get some work done (day) | 10 seconds at the computer in the living room. It keeps what is done, so you can leave and come back. |
| Scoop the litter | Both litter boxes, then a bin. One bag holds both. It comes up once each cat has used its box. |

- **Late chores** cost points and stay on the list. The baby starts crying when a baby chore is running out.
- **Cat fights** stress everyone. Leave one too long and something breaks, which also wakes the baby.
- **Cats climb** onto the kitchen counters, the bottle rack and warmer, and the formula, cat food and diaper shelves, and push things off. A tag with the cat's name shows how long you have; press Use there to shoo it, even with full hands. Fallen bottles and laundry have to be washed again, and cat food and formula spill into a mess. Sweep it up and empty the dustpan in a bin. Counters with nothing on them are safe. While there is work to do they also walk on the keyboard, which undoes some of it. Both cats can be up to something at once.
- **Zoomies:** now and then a cat races around the house, startles whoever it runs past, and goes straight for something to push.
- **Cats nap** on the sofa or the bed now and then. The other one may not, but nobody fights while one sleeps. Use wakes it if you want the spot.
- **Stress** always climbs, faster with crying, fights and late chores. Nap (bed), sit (sofa, rocking chair, kitchen table), use the bathroom, or hug with empty hands. Crying and fights halve the rest you get, unless you are holding the baby.
- **The bathroom** is off the bedroom, and no noise gets in. A bath (6 seconds) calms you down and leaves you fresh for 40 seconds, the washbasin for 15: while fresh, stress climbs half as fast. The toilet is the quickest way to calm down, then takes 40 seconds to refill.
- **Burning out** knocks a parent out for 7 seconds and costs 40 points. The other parent can take the baby from them. Both out at once ends the night.

## Changing things

- Level layout: the text map in `scripts/house.gd`
- Skins, hair, shirts and cat coats: `scripts/looks.gd`
- Words: the game is written in English, and `scripts/lang.gd` holds the Portuguese for each line. The controls test fails when one is missing.
- The two shifts, with their hours, opening chores and stars: `scripts/level.gd`
- Chores, timers and points: `scripts/chores.gd`
- Shift length and stress rates: `scripts/game.gd`
- Cat fights and how often the cats climb: `scripts/cats.gd`; how long they take to push something off: `scripts/cat.gd`
- What each piece of furniture does: `offer()` in `scripts/station.gd`

## Online play

The host's game runs the night and the guest's shows it (`scripts/mirror.gd`); guests only walk their own parent themselves. Both talk through a small relay in `server/` that pairs rooms and passes messages along (`scripts/online.gd`). Raise `Online.VERSION` whenever those messages change.

The relay runs on Fly.io as `two-tired-relay`, on one machine that sleeps when nobody is playing. Rooms live in its memory, so keep it at one machine, and a deploy ends the games in progress:

    cd server && fly deploy --ha=false

To run your own, `cd server && npm install && npm start`, then start the game with `-- --server=ws://127.0.0.1:8080`.

## Build

Install the Godot export templates, then:

    mkdir -p build/web build/windows build/linux && touch build/.gdignore
    godot --headless --export-release Web
    godot --headless --export-release Windows
    godot --headless --export-release macOS
    godot --headless --export-release Linux

For itch.io, zip the contents of `build/web` (with `index.html` at the top of the zip) and tick "This file will be played in the browser". After uploading a new web build, open the game page in a browser once: itch.io only unpacks it then, and asking for its files earlier leaves a cached "not found" that breaks the game.

## Tests

    godot --headless --fixed-fps 60 --path . -- --controls_test
    godot --headless --fixed-fps 60 --path . -- --autoplay --seed=1
    tests/online.sh
    cd server && npm test

The first sends key and gamepad presses and checks the result; `--only=looks,tracking` runs just those parts. The second has bots play a full night and prints the score; add `--day`, `--family=N`, `--breastfeed`, `--both`, `--solo` (one player, switching), `--lazy` (never rest) or `--idle` to compare balance. The third plays a night between two copies of the game through a local relay, and the last tests the relay itself; both need `npm install` in `server/`.
