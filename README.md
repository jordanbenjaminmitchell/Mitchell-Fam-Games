# Mitchell Fam Games

<a href="https://github.com/jordanbenjaminmitchell/Mitchell-Fam-Games/raw/apk/SirenCityAndFriends.apk"><img src="suite/docs/get-android.png" alt="Get it for Android" width="360"></a> <a href="https://github.com/jordanbenjaminmitchell/Mitchell-Fam-Games/raw/apk/SirenCityAndFriends.exe"><img src="suite/docs/get-windows.png" alt="Get it for Windows" width="360"></a>

- **Android:** [download the APK](https://github.com/jordanbenjaminmitchell/Mitchell-Fam-Games/raw/apk/SirenCityAndFriends.apk) (282 MB, Android 7 or newer). This is *Siren City & Friends* 1.0. Version 1.2 with Rolly Boy and the new Munch Maze is next. It installs over the old *Mitchellaneous Games* app and keeps your saved games.
- **Windows:** [download the EXE](https://github.com/jordanbenjaminmitchell/Mitchell-Fam-Games/raw/apk/SirenCityAndFriends.exe) (373 MB, one file, nothing to install). This is *Siren City & Friends* 1.2. If Windows asks, choose More info, then Run anyway.

I made this for my boys. I wanted them to be able to do some math, practice reading and drive a fire truck around town. Somewhere along the way I ended up making a pool roguelike too.

Everything works offline. No ads, accounts, tracking or in-app purchases.

## Siren City and Friends

![Siren City](suite/docs/fam-siren.png)

You can spend the whole time driving the mail truck around if you want. If you’d rather take a call, you might end up chasing a fox who stole a box of donuts or brushing a hippo’s teeth.

- **Rescues and construction** — Pick a vehicle and answer a call. [Here’s every call I put in the game, sorted by vehicle.](suite/CALLS.md)
- **Free Drive** — Drive from inside the cab, get muddy, go through the car wash and immediately find another puddle.
- **Build Truck and Paint** — Build a Super-Truck and paint it one part at a time.
- **Dino Park** — Collect berries, wake the dinosaurs, find eggs, lead a parade, visit the geyser, uncover a fossil, help the jeep and follow footprints.
- **The Moon** — Collect stars, launch a rocket, help with a satellite, find the mice, deliver mail, meet aliens, collect crystals and tow a vehicle.
- **Siren Bay** — Fight a fire, clean up the water, toss a life ring, hunt for treasure, tow a boat, feed dolphins, deliver mail and run the slalom.
- **Drive Train** — Pick up passengers, haul cargo, collect stars and blow the whistle to get ducklings off the track.

[**Math and Reading Rescues**](suite/docs/siren-city.md) each have six jobs with six levels per job. My favorite part of Find the House is that I took away the arrow. You actually have to read the house numbers.

| Math | Reading |
| --- | --- |
| Find the House | Letter Balloons |
| Put Out the Fire | Word Mail |
| Load the Truck | Sort the Words |
| Give a Ride | Build a Word |
| Climb to the Cat | Word Bus |
| Mail on Time | Story Time |

## The arcade

![The arcade](suite/docs/arcade.png)

Eight games on two floors. Each cabinet shows the family record and who holds it.

- **Munch Maze** - Eat every cookie without getting caught. Pick one of three power-ups before every maze. There are 133 of them. The mazes get bigger, the monsters get faster and every fourth maze has a king. Easy lets you keep going and Hard gives you three hearts.
- **[Blocky Blaster](suite/docs/blocky-blaster.md)** — Clear rows and columns, fit two triangles into one square and pick stickers that change the rules. Play Kids Adventure, Score Attack, Cosmic Rush or Boss Rush.
- **Moon Bounce** — Get from the ground to the Moon in as few jumps as possible. You’ll pass planes, weather balloons and the space station at their actual heights.
- **Snowball Fight** — Build a pyramid of ten snowballs. You can throw them one at a time, but you can also just throw the whole pyramid.
- **Big Number** — Pick between adding and multiplying to reach 999,999,999 in the fewest blocks. The bigger number on the block isn’t always the better choice.
- **Pocket Science** - It’s pool, except your chalk has to last nine tables. Try a bank shot, set up a combo or drop a portal in the middle of a shot. You pick which table comes next, and every table you clear pays for Research that stays with you. Start on Relaxed if you want to win one first.
- **Alchemist Apprentice** - Brew potions and defend your tower for nine nights. You pick a charm after every night and spend stardust on a better tower. Find three true names and the Eclipse shows up. Full ends the run if the tower falls. Easy lets you retry the night. In No Rush, enemies only move when you do.
- **[Rolly Boy](suite/docs/rolly-boy.md)** - You're a marble and the floor is coming up. Find the hole, bonk the bad guys and drop all the way to the center of the Earth. Just Roll is only for fun. Roll & Learn puts math and reading on the holes.

## [ABC 123 Journey](suite/docs/abc-123-journey.md)

In the running levels you’re the number. If you’re a 7 and the gate says 10, you need to figure out which blocks to hit and which ones to jump over. There are 420 levels across 16 maps.

- **Reading** — Match letters on Alphabet Train, write them in the sand, launch Rhyme Rockets, drum syllables, bake words, catch sight words and put stories in order.
- **Numbers** — Count, add, subtract, trade tens and hundreds, work through story problems, build equal groups and practice multiplication. There’s also a crocodile who eats the bigger number.
- **Shapes and Measure** — Read clocks, fold fractions, measure and pour, make graphs, build shapes and solve Shape Detective clues.
- **Puzzles** — Balance a scale, stack blocks up to a flag or launch numbers out of a cannon.
- **Play** — Try Today’s Journey, Battle, Big Number or Add It Up. Build your own level, race someone on the same screen or work together as one number.

## Our Town

Everyone helps build the same town. Tap **Help** to see what the neighbors need.

- Work at the bakery, the post office or the fire station.
- Visit the seasonal fair, dress a snowman, plant a garden or fill a pitcher.
- Go inside the houses and play together on the same screen.
- From home, open **Books** for stories or **Make** to play music, color, paint and build levels.

![Our Town](suite/docs/our-town.png)

## Source code

Open [suite/project.godot](suite/project.godot) in Godot 4.8. The [build guide](suite/README.md#build) covers Android and Windows.

The standalone versions have their own folders. [Siren City](standalone/SirenCity/) includes Siren Grand Prix. [Blocky Blaster](standalone/BlockyBlaster/) opens straight into the puzzle game.

The [original revisions](SOURCES.txt) are where the folders started. New updates to the app happen here, in `suite`. The Windows download lives in the `apk` branch.
