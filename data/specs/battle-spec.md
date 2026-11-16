Battle is a lane-based card fight. The player’s goal is to raise the score to 10 or more. The opponent’s attacks lower the score; a score of 0 or less loses the battle.

The board has 12 slots arranged in three rows of four:

Row	Slots	Role
Top	0–3	Opponent’s reserve and new spawns
Middle	4–7	Opponent’s active row
Bottom	8–11	Player’s row
Only the bottom row is available for placing player cards. Attacks from a card in either active row target the opposing active row in the same lane, subject to sigils.

Starting a battle
When the battle screen opens, the game chooses one enemy type at random and initializes the battle from the current run’s deck and trinkets.

The player’s deck is shuffled. The first three cards become the starting hand, followed by a Squirrel if that card is available. The rest form the draw pile. The battle starts with 5 score, 0 bones, and empty player slots. Any trinkets carried by the run are copied into the battle’s three trinket slots.

The opponent may start with cards in slots 0–3. The battle round starts at 1, and the first scheduled spawn is handled during setup. After that initial spawn check, the round counter advances to 2.

Cards are copied into battle state, including their sigils. Battle cards also track how many turns they have been on the board and whether their Fledgling effect has already been used.

Constants and enemy groups
The minimum and maximum spawn-round caps are 5 and 10. A random cap is chosen for each battle. The cap counts scheduled spawn rounds, not individual spawned cards.

The selected enemy group determines which card names may spawn:

Group	Possible enemy cards
Hooved	Elk, Fawn, Porcupine
Just bees	Bee
Ants	Ant, Alate, Bee
Canine	Wolf, Coyote, Cub
Birds	Sparrow, Raven
Reptiles	Skink, Snapper, Adder
One bear	Bear
A spawned card is selected randomly from its group’s pool and placed in a randomly chosen open top-row slot. The number of cards placed cannot exceed the number of open top-row slots.

Spawn count by difficulty
Difficulty	Scheduled count for round r
1	1 on odd-numbered rounds; 0 on even rounds
2	1 except every third round, when it is 0
3	On odd rounds, randomly 1 or 2; on even rounds, 0
4	Repeats 2, 1, 0
5	2 every round
Rounds below 1 schedule no spawns. Other difficulty values use a fallback count of 1.

A spawn round is counted when its adjusted scheduled count is positive, even if there is no open slot to receive a card. At difficulty 3, a random count is chosen whenever the schedule calls for a spawn.

For One bear, the adjusted count is limited to at most one, and no more bears spawn after the first bear is actually placed. If no bear is placed, the one-bear flag remains unset.

Player actions and card costs
The player can select a card in hand and place it in an open slot from 8–11, subject to its cost.

Blood-cost cards: The cost is paid by sacrificing that many cards already in the player’s row. Each sacrifice removes the card from the board and grants 1 bone. Sacrificed cards are not returned to the hand.
Bone-cost cards: The player must have at least the listed number of bones. The cost is deducted when the card is placed.
Zero-cost cards: These need an empty player slot and no payment.
Cards cannot be placed into an occupied slot unless that slot is being selected as a sacrifice. The played card ultimately occupies an empty slot.
For a Blood-cost card, the player must have at least as many cards on the board as the cost before the card can be selected. Selecting occupied player slots removes those cards immediately and grants bones. Once enough sacrifices are selected, the new card can be placed in an empty player slot.

If a selected Blood-cost card has one or more sacrifices pending, the round cannot be started until the card is placed or selection is cleared. Starting a round is also blocked while the player must draw or has an unfinished Scissors target.

Drawing after a round
After a round finishes, the player must choose a card before starting another round:

Add a Squirrel to the hand. This option can be used repeatedly.
Draw the next card from the draw pile, if one remains.
The draw pile is not reshuffled. When it is empty, the draw option is not shown; Squirrel remains available. The player can still place cards and use trinkets while a draw is pending.

Turn order
Starting a round resolves these phases in order:

Player attacks. Player cards in slots 8–11 attack from left to right.
Player Sprinter movement. Sprinter cards in slots 8–11 move.
Opponent advances. For each lane, a card in the top row moves to the matching middle slot if that middle slot is empty.
Opponent Fledgling check. Fledgling effects are checked for slots 4–7.
Opponent attacks. Opponent cards in slots 4–7 attack from left to right, unless Hourglass skips this phase.
Loss check. If the score is 0 or less, the player loses.
Opponent Sprinter movement. Sprinter cards in slots 4–7 move.
Opponent turn counters update. Turns-on-board counters increase for cards in slots 4–7.
Player Fledgling check. Fledgling effects are checked for slots 8–11.
Enemy spawn. New enemies may appear in open slots 0–3, subject to the spawn rules.
Round advances. The round counter increases.
Draw prompt. If the battle has not ended, the player must add a Squirrel or draw from the pile.
If the player’s score reaches 10 or more during the player’s attack phase, the battle ends immediately. The opponent does not advance, attack, or spawn during that round. The score is checked for victory after all player attacks have resolved, not after each individual hit.

Attack and damage rules
A card’s normal attack power is its printed damage. Ant and Alate instead have power equal to the number of Ant and Alate cards on their own active side of the board. That count includes the attacking ant.

A card also gets +1 power for each adjacent Leader in its own active row. Only directly neighboring slots count; leaders do not grant a bonus across a row edge.

An attack targets the matching lane in the opposing active row. If the target slot is empty, the attack deals direct damage equal to the attacker’s power. Direct damage changes the score by one point at a time.

If a defender is present, the attacker’s power damages it. Damage reduces health. A card is removed when its health reaches zero or less. When a card in the player’s row is destroyed in combat, the player gains 1 bone. Destroying an opponent card does not grant bones.

For normal damage, excess damage can overflow from an opponent card in slots 4–7 to the corresponding top-row slot 0–3. Overflow equals the amount by which the defender’s health went below zero. Overflow does not pass from a player-row defender to another card.

Touch of Death destroys a struck defender outright, without normal overflow. Damage is calculated for the attacker before it resolves its targets.

Sigils
A sigil can come from the card itself, its bonus sigil names, or a matching player totem. A totem sigil applies only to player cards whose class matches the totem head.

Flying: Bypasses an opposing card and deals direct damage unless that card has Mighty Leap. It also deals direct damage into an empty lane.
Mighty Leap: Blocks a Flying attack. The attack then damages the card normally.
Leader: Each adjacent card in the same active row gains 1 attack power.
Fledgling: After one turn on the board, the card grows once. Cub becomes Wolf; Fawn becomes Elk. Other cards with Fledgling gain 1 damage and 1 health instead. Evolution preserves the current sprint direction when the evolved card has the corresponding sprint sigil. Fledgling effects can be used only once.
Sprinter: Moves one slot right after its side attacks.
Sprint left: Moves one slot left after its side attacks.
Bifurcated Strike: Attacks the neighboring opposing lanes instead of the matching lane. At an edge, it attacks the one neighboring lane that exists. If there are no neighboring lanes, it falls back to the matching lane.
Touch of Death: Destroys a defender hit by the attack, regardless of that defender’s remaining health. It does not cause overflow.
Prickly: When struck by an attack, deals 1 damage back to the attacker if the attacker is still present.
Tailwind: When struck, tries to move the defender to the right, then to the left. If a destination is available in the same row, a Tail is created in the defender’s original slot. A Tail has 0 damage and 2 health.
Trinket Bearer: When played, adds one randomly selected trinket to the first empty trinket slot, if one exists.
Movement details
Sprinter movement is resolved using the board as it stood when movement began. A card will not move into a slot that was occupied at the start of that movement, even if that other card is also moving. Two cards cannot reserve the same destination. If a Sprinter reaches the edge in its direction, or its intended destination is blocked, its direction reverses; it then tries to move one slot the other way. A card that cannot move stays put.

Movement happens after that side’s attacks, so it does not change that side’s lanes for attacks already resolved in the current turn.

Trinkets
There are three trinket slots. Using a trinket consumes it.

Bottle Squirrel: Adds a Squirrel to the hand.
Pliers: Adds 1 to the score.
Scissors: Lets the player remove one occupied opponent-side card in slots 0–7. It must be used on an occupied slot, and choosing a target removes it immediately.
Hoggy Bank: Adds 4 bones.
Hourglass: Skips the opponent’s attack phase for the next round.
Fan: Gives player attacks Flying for the next round.
Hourglass and Fan effects are cleared after the round resolves. A Scissors target must be chosen before the player can start a round. Using Scissors does not grant bones.

Trinkets remaining at battle end are copied back to the run. A victory returns to the map; a loss ends the run and returns to the start screen.

Score and battle endings
Starting score: 5.
Victory: score is 10 or higher, checked after all player attacks.
Defeat: score is 0 or lower, checked after the opponent attack phase (including a skipped attack phase).
The score is not clamped to 0–10. Trinkets and attacks can move it beyond those values.
Pliers does not end the battle immediately if it raises the score to 10; the victory check occurs during the player attack phase.
If the opponent phase is skipped, the loss check still runs afterward.
Card reference
The card definitions live in cards.ts. Their current stats are:

Card	Damage	Health	Cost	Cost type	Sigils
Stoat	1	3	1	Blood	—
Bullfrog	1	2	1	Blood	Mighty Leap
Wolf	3	2	2	Blood	—
Sparrow	1	2	1	Blood	Flying
Raven	2	3	2	Blood	Flying
Coyote	2	1	4	Bone	—
Alpha	1	2	4	Bone	Leader
Cub	1	1	1	Blood	Fledgling
Elk	2	4	2	Blood	Sprinter
Fawn	1	1	1	Blood	Sprinter, Fledgling
Mantis	1	1	1	Blood	Bifurcated Strike
Adder	1	1	2	Blood	Touch of Death
Porcupine	1	2	1	Blood	Prickly
Ant	0	2	1	Blood	—
Alate	0	1	1	Blood	Flying
Bee	1	1	0	Blood	Flying
Snapper	1	6	2	Blood	—
Skink	1	2	1	Blood	Tailwind
Bear	4	6	3	Blood	—
Squirrel	0	1	0	Blood	—
Packrat	2	2	2	Blood	Trinket Bearer
State tracked by battle
The battle screen tracks these gameplay values:

Hand and draw pile: Cards available to play and cards remaining to draw.
Score and bones: Battle score and sacrifice/bone currency.
Board slots: The 12 card positions.
Selected card, sacrifice count, and selected sacrifices: Current card-placement process.
Must draw, animation, game-over, and result: Whether actions are temporarily blocked, a draw is required, or the battle has ended.
Held trinkets and selected trinket slot: Inventory and modal selection.
Pending Scissors target: Whether the player must pick an opponent card.
Fan and Hourglass flags: Temporary next-round effects.
Enemy group and round: Current encounter and round number.
Spawn rounds completed, spawn cap, and one-bear flag: Enemy scheduling progress.
Per-card turns-on-board and Fledgling-used values: Evolution tracking.
Totem head and body sigil: Run-level bonus, applied to matching player cards.
The screen also tracks presentation and navigation state: modal visibility, rulebook target and scroll offsets, slot size, slot bounce animations, draw-button animation, focus/open count, and refs holding current run deck/trinkets and score. These support the UI or keep asynchronous round resolution in sync; they do not themselves define additional combat rules.

Code-reviewed edge cases
Tailwind creates a Tail in the struck slot and moves the original defender if a same-row space is available. The damage routine then checks the original slot, so the Tail there is the card that receives the hit.
Tailwind tries the right slot before the left slot and does not move the defender to another row.
Bifurcated Strike does not also hit the matching lane when neighboring lanes exist.
Sprinters cannot move into spaces vacated during the same movement phase.
Opponent top-row cards only move down when the corresponding middle slot is empty; otherwise they remain in the top row.
The spawn cap is a count of scheduled spawn rounds, not a total number of enemy cards.
The opponent Fledgling check occurs when its card is in the middle row; its turn counter is incremented after the opponent’s attack.
Player Fledgling checks occur after the opponent phase, so a newly played Fledgling usually evolves at the end of its first completed round on the board.
The victory check happens before opponent movement and attacks. A loss check happens after the opponent attack phase.