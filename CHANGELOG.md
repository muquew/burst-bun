# Changelog

[简体中文](CHANGELOG.zh.md)

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and versions follow [Semantic Versioning](https://semver.org/): new ways to play raise the middle number, fixes alone raise the last one.

## [Unreleased]

## [1.8.1] - 2026-12-31

### Added

- A privacy policy, opened from the bottom button on the About page.

## [1.8.0] - 2026-12-31

### Added

- Tab walks through every menu in reading order, Shift+Tab goes back, and it wraps around instead of jumping to the browser's address bar.
- Left and right change volume, graphics, frame rate and language in place.
- LB and RB on a gamepad, Page Up and Page Down on a keyboard, flip tabs and switch stalls.

### Changed

- The menu cursor has an ink outline and is easier to see. Wide buttons in portrait now show it too.
- Arrow keys no longer leap diagonally to a far button; up and down go to the nearest row first. Hold the D-pad to keep moving.

### Fixed

- On high-refresh screens, skipping the intro quickly right after a serving stage could freeze the weights, score and tips for that whole match.
- In portrait, the cursor could wander onto the next stall's stages, off the screen.
- Settings opened with the cursor on Back, so Enter left the page at once.

## [1.7.4] - 2026-12-30

### Changed

- Updates download only what changed. Every update used to fetch all 13 MB again; now a code-only one takes under 1 MB. Moving to this version is still a full download, and the saving starts with the next one.
- Every stored file is checked against its contents, so a site caught halfway through an update can't leave a wrong copy behind.

## [1.7.3] - 2026-12-30

### Changed

- The question mark icon is redrawn: symmetrical, and as heavy as the i beside it.

## [1.7.2] - 2026-12-30

### Changed

- A calmer screen that still shows what matters. When the special is ready, the bar and badge no longer flash; only the fire at your feet turns, and the call over your head comes once a round.
- Everyday tips are now on wooden signs. Yellow is kept for the urgent ones.
- The arrow above your snack no longer bobs, the catch ring is a little thinner, and the last ten seconds change color instead of flashing.

## [1.7.1] - 2026-12-30

### Changed

- The tutorial is much harder to miss. Each new step pops up in the middle of the screen before moving to the edge, turns green when you've done it, and comes back if nothing happens for a while. With a keyboard, mouse or gamepad, the button to press is drawn right next to you and shows how long to hold it. Arrows point at who to hit and what to pick up.
- Tips during a match are now yellow and pop in.
- Catching is easier to time: the ring turns into a thick bright yellow band at the moment to press. It used to turn white, which vanished on light tables.
- A small arrow stays above your own snack, so you can find yourself in a scramble.
- The arc showing how close you are to bursting has an ink outline and reads on every table.
- Scoring a point, a boss losing a life and an angry guest leaving all make their icon pop.
- The timed star now counts down the seconds left and flashes for the last ten.
- The rules before a match are on a sign in larger letters, and stay longer the first time you see a mode.
- Tips during a match queue up instead of pushing each other out, and each one is shown in the first two matches.
- Online, why you were cut off, a slow connection, a rematch request and a pause that doesn't stop your friend are now on bold signs.
- The arrows showing which way the table tips are clearer.
- The special bar is thicker and ends in a flame badge. It's dark until the bar is full, then it catches fire like the ring at your feet, and "Special ready!" appears over your head.

### Fixed

- "Hold it! Spit!" and "Held it in" no longer pile up on top of each other.

## [1.7.0] - 2026-12-30

### Added

- Eight snacks, eight kinds of shot. Five of them used to fire the very same little ball. Now each has its own look, flight, impact and sound:
  - Bun: fast and straight.
  - Tangyuan: curves when fired on the run, around posts too, trailing black sesame.
  - Big Bao: big and slow, splashing soup that shoves everyone nearby.
  - Takoyaki: still three at once, now with sauce.
  - Qingtuan: glows brighter with every bounce, and fills more.
  - Sesame Ball: bursts into sesame on people and walls.
  - Durian Puff: picks up dough on the way and grows as it rolls.
  - Grand Peach: lobs right over obstacles, with a ring on the ground to show where it lands.
- The aiming line follows each shot: it bends for curves and marks the landing spot for lobs.
- The Snack Book shows what each snack fires.

### Changed

- Only flying shots look fancy. Once they land they are plain dough: fancy hurts, round feeds.
- All eight snacks are rebalanced, and the CPU knows how to use and dodge the new shots.

## [1.6.2] - 2026-12-30

### Changed

- When you couldn't get into a room, "Try Again" goes straight back in. No need to retype the code.
- If your friend leaves before the link is made, your room stays open and keeps waiting.
- Opening a room link in a browser that can't play online now says so, and the link still works elsewhere.

### Fixed

- A friend's room link stopped at the Online page instead of entering the room. While the host was in another app sending the link, the matchmaker heard nothing and forgot the room within seconds. Rooms are now stored and stay open for half an hour.
- If the phone drops the host's page while they are away, coming back picks up the same room.
- Opening the link in a chat app first and then in a browser no longer says the room is full.
- Entering a room retries by itself when the network is busy during the first download.

## [1.6.1] - 2026-12-30

### Changed

- The title page has an Online button. One tap and you can create or join a room, without going through Versus.
- The ping moved to the bottom left corner, clear of the wave counter.
- When you switch to another app to pass the link on, your friend sees that you stepped out and waits longer. The phone also stays awake while a room is open.
- If your friend is new and still downloading the table, you see how far along they are.
- iPhones and the browsers built into chat apps don't let web pages go full screen, and the button used to be missing there. It now explains why and what to do instead.
- Online results say which side is yours and put your score first.

### Fixed

- Opening a friend's room link takes you straight into the room. It used to stop at the title page right after an update, or when the game was already open.
- In Co-op, players who burst and came back often burst again on landing: their skin was still worn thin and they landed among the crowd. They now come back with fresh skin, in a clear spot, push the crowd away, and can't be fattened for the first two seconds or so.
- Now and then a link that would have worked was reported as impossible right away. It now retries by itself.
- WASD did nothing on some computers with a Chinese input method on. Keys that can be worked out now count, and for the rest the game suggests switching to English.
- For the player who joins a room: the shout for how you won was missing, the yellow bowl in Meatball belonged to the rival, and a Co-op partner was called the rival.
- Tips no longer cover the wave counter or the weight bars, and long online messages wrap on upright screens instead of shrinking.

## [1.6.0] - 2026-12-29

### Added

- Online play. Pick Online under Rival on the Versus page, create a room, and send your friend the four-character code, the link or the QR code. All seven modes work, and phones can play against computers.
- The two devices link up directly, with no sign-up. The ping shows in the room and during the match. You get a warning when the connection is slow, and a grace period when your rival drops out or switches away.
- On a phone held upright, the picture turns sideways for an online match and turns back afterwards.

## [1.5.4] - 2026-12-29

### Changed

- Transitions are new. Every page change used to fill the screen with white steam, which flashed and came and went at random. Now there is one only on the way in and out of the Night Market, matches, stories and the tutorial: a dark circle closes, the scene changes, and it opens again.
- There is no transition between menus. The same street stays behind them and just dims or brightens, without jumping.
- Tabs in Collection, Versus and How to Play switch at once. Feats with coins to collect no longer pop in one by one.
- The steam from the basket in the opening story is fainter and rises slowly instead of turning the whole screen white.

## [1.5.3] - 2026-12-29

### Added

- A new group of feats, "Counter", for gulp catches, golden shots, stunned bosses and Rally. That makes 80 feats in ten groups.
- Four new hats: Bow, Paddle, Cat Ears and Bandage. That makes 23.
- Rally tables now turn up in the Endless Feast.

### Changed

- "Snack Book" on the title screen is now "Collection", with four tabs: Snack Book, Hats, Feats and Stats. Hats used to be hidden inside the Snack Book, and feats were only a small icon without a name.
- "Controls" is now called "How to Play" and opens from the question mark on the title screen, with the tutorial inside. Settings now holds only settings and your save.
- Hats you don't have yet show as shadows, and you can try them on. When a feat comes with a hat, the message says which one.
- On the Stats page, your best rally replaces the most shots caught in one round.
- With two players on one keyboard, Versus now also tells you which key gulps. Once you beat the Shadow, their stall shows their name instead of a question mark.
- The eight snacks are redrawn once more, back to cute: round eyes, small mouths and rosy cheeks, with only a stroke or two setting each apart. The thick brows, bared teeth and white moustache of the last version are gone, and the outlines are smoother.
- Boss fights are longer. Both sides can take more, so a fight lasts about half a minute and you get to see every rage move. Quick players used to win in ten seconds, before some moves ever came out. Grand Peach now has three lives.
- Several duels that ended after a shot or two now last about half a minute as well.
- In the Night Market, a Heavyweight stage joins the main road (6-2) and a Swarm becomes the bonus there. 3-5, 4-5 and 7-5 have new rivals, so you no longer meet the same one twice in a row at a stall.
- The stage after each boss is now called "Bonus" instead of 1-5, so it doesn't look as if the stall isn't finished.
- The four hats you earn with stars now take 30, 60, 90 and all 120 stars. Hats you already have are yours to keep.

### Fixed

- Takoyaki's tentacle no longer sticks out from behind a hat.
- When a boss got back up, the hint said they had "one more life", but Grand Peach has three. It now says something true.

## [1.5.2] - 2026-12-29

### Added

- The Back Kitchen has a "Hide This Door" button. It turns every switch off and takes the chef's hat off the title screen. Enter the code again to bring it back.

### Changed

- All eight snacks are redrawn, each with its own outline and face, so you can tell them apart even when they are small: black sesame seeps from Tangyuan's tip, Big Bao has a twist on top, Takoyaki wears bonito flakes, Qingtuan squints, Sesame Ball stares, Durian Puff is all spikes, and Grand Peach has white brows and a moustache.
- In the hat cupboard, the snack you are using now models every hat, and the badges on the Feats page show the real characters.

## [1.5.1] - 2026-12-29

### Changed

- The eight snacks are closer in strength: one on one, each now wins between 40 and 57 percent. Durian Puff and Bun have slightly thinner skin, Qingtuan's bounced shots fill more, Grand Peach stomps more often, and Takoyaki and Sesame Ball can take more.
- Each stall in the Night Market is now harder than the last, without sudden jumps. 5-5 is now a duel with Tangyuan on ice, the rival in 8-3 is Takoyaki, and 2-5 no longer ends at the first touch.
- Some stars were out of reach, such as a 16-catch rally, and some came with any win. All of them have been set again. Stars you already have still count.

### Fixed

- Takoyaki could never break through the lid of a lid-carrier from the front.
- With Extra Spicy on, the later Rally and Hot Pot stages were nearly impossible to win.
- On phones held upright, a hat covered the third goal on the stage card, and on short screens the card covered the stars of the stages.
- Coins and goal notes ran together on the result page, and on tablets the mode descriptions in Versus ran out of their cards.

## [1.5.0] - 2026-12-29

### Added

- Rally: one piece of hot dough and nothing else to fire. Catch it and send it back, faster each time; miss it and you lose a point. Four stages in the Night Market, and a mode in Versus.
- Golden shots from bosses. They curve after you and can't be dodged, only caught, with either kind of catch. Send one back and the boss is stunned and takes more from every hit.
- A bonus stage at every stall. It is harder, and skipping it never holds you up. The Night Market grows from 32 stages to 40, with 120 stars in all.
- A Controls page with pictures of the buttons for computers, phones and gamepads, and a Rules tab on how shots work. Open it from Settings or the pause screen.
- A freeze on the finishing blow: everything stops, the table goes dark, they swell up and only then burst, with a line on how you won. Catches, heavy hits, near bursts, boss rages and stuns get a beat and speed lines too.
- A ring in the top right corner shows how much of the remaining tables has downloaded.
- An old secret code on the title screen. If you grew up with old games, you know it.

### Changed

- The tutorial grows from eight steps to ten and has its own version for computers, phones and gamepads, with the buttons drawn in the hint. New steps cover auto-aim and manual aim, taking a shot back, and both ways to catch.
- Bosses are tougher, so plinking from afar takes a long time until you stun them, and from the middle stalls on, rivals play better and swarms are bigger and faster. Losing in a row still makes a stage easier.
- Pictures of the Versus tables are there from the start. The tables you need for a fight now download ahead of the music, which cuts that wait nearly in half.
- The market behind the title keeps moving forward, with the eight stalls in a loop.
- Takoyaki's three pellets spread wider, so careless shots no longer land as often.
- Hot Pot: a steam hole in the middle of the lid hisses, then blows, so standing still gets you thrown off. Dough that falls in the soup pops back onto the lid. The eight snacks are closer in strength here.

### Fixed

- Stalls behind the title and menus vanished at the edge of the screen and popped back in.
- After the Shadow boss, a copy of it could stay on the table in every later fight until the page was reloaded.
- In Hot Pot, a rival too thin to fire could stand still. When there is nothing left to eat, a piece now drops from the sky, for either side.

## [1.4.3] - 2026-12-28

### Changed

- The CrazyGames version now uses their SDK. Progress follows the player's CrazyGames account, the mute button on their page works, and the game opens in English, with Chinese in Settings. The other versions are unchanged.

## [1.4.2] - 2026-12-28

### Fixed

- The game failed to load on itch.io. The site has the browser unpack compressed files first, and the game then tried to unpack them again.

## [1.4.1] - 2026-12-28

### Added

- Versions for itch.io and CrazyGames: the same game without links that lead away, and with the full licences inside. On CrazyGames the first tap goes straight into the lesson, and the story comes after it.

## [1.4.0] - 2026-12-27

### Added

- Gulp: take a shot back while you're charging it. Nothing is fired, and you keep your dough and your special. Your mouth opens for a moment, so a shot that arrives right then is caught, and letting go sends it back. Miss, and you wait half a second before you can charge again.
  - Phone: slide your firing thumb to Gulp, right beside it.
  - Computer: right mouse button, E or Shift. With two players, the left one presses E and the right one presses Period.
  - Gamepad: B, LB or LT.
- Computer opponents gulp too, and they strike when you miss one.
- The tutorial has a new step for it.

## [1.3.0] - 2026-12-27

### Added

- The About page shows the version number and its date. Please include them when you report a bug.
- Three new ways to play, on the street, in Versus and at the Endless Feast:
  - Heavyweight: the scale sinks for whoever weighs more. Sink it to win; every burst tips it a long way toward the other side.
  - Firecracker: when you hold it, hit them to pass it on. Whoever it blows up on loses a point.
  - Hot Pot: stand on the lid and knock them into the soup, while the lid keeps shrinking.
- A fourth computer level in Versus, CPU Brutal, which shows no mercy.
- At the Endless Feast you can raise before a table: a tougher rival, and one extra topping if you win.
- A new group of eight feats, Games, for seventy-two in all.
- Full screen from the pause page and every menu. Before, only the title screen had it.
- Each of the eight bosses has its own rage move: tangyuan guards, a tipping table, tentacles from below, sticky rice, a bull rush, durian spikes, three shadows, and longevity noodles sweeping the table. The first time you meet one, a hint tells you how to beat it.
- A rotate key on the title, the pause page and most menus turns the picture sideways or upright, even when the phone's own rotation is locked.
- Quality: low, auto or high. Auto draws as sharp as the screen allows and only eases off when the graphics chip can't keep up. Smooth Mode is now part of low.
- Three joystick styles on phones: fixed (you choose the spot, separately for portrait and landscape), free, and follow.
- Two players on one screen can use two fingers each: left hand moves, right hand fires, so walking no longer fires by itself.
- Back Up Save: besides copying a code, you can save to a file. The game reminds you once in a while when a lot of new stars have no backup.
- After erasing or switching saves, you can bring the previous one back.
- An About page behind the "i" on the title screen: a QR code to play, one-tap sharing, and links to the GitHub repository and to feedback. The font and engine credits moved there from Settings.

### Changed

- A new address: [bun.muquew.com](https://bun.muquew.com/). The QR code, sharing and link previews point to it. The old GitHub address still works, but the two keep separate saves; use Back Up Save in Settings to carry yours over.
- The web version opens sooner. A little over half of the download is enough to start, and the pictures and music of the later stalls follow in the background. If something you need hasn't arrived, the game shows the progress, and a broken download starts again by itself.
- Every page is laid out again: title, map, Endless Feast, Snack Book, feats, Versus, Settings and pause. Crowded parts have room, crooked ones are straight, and wide screens no longer leave one side empty.
- Fights and pages open with less of a hitch: new letters now reach the graphics chip in one go, where a page used to send them a hundred times.
- On the map only the stall you picked is lit; its neighbours are dimmed.
- Touch controls are rebuilt. Distances now follow the real size of a thumb, the same on every screen. A resting thumb no longer nudges the bun, and pushing further walks faster. Letting go or turning around stops you quickly instead of sliding on, while getting knocked away works as before.
- The firing thumb has to drag a little before you aim by hand, so a rolling thumb keeps the automatic aim. Near misses snap onto the target, and the wobble of lifting your thumb no longer spoils the shot.
- The Versus page is split into four tabs, Mode, Rival, Buns and Table, and every table has a picture.
- The street is reshuffled: Meatball drops from four stages to two, and each new mode takes two.
- The Endless Feast runs in rounds of five tables: a duel, a game, a swarm or a serving, another game, then a boss.
- Serving is tighter: some guests are in a hurry, some only take charged shots, a cat steals dough off the plates, and serving in a row pays extra.
- The computer plays better: it leads its shots, steers around danger and uses the table. In Meatball it gets behind the ball and knocks it toward your bowl.
- On computers without a graphics chip, menus run more than twice as fast and fights about 40% faster. Only on such computers, Low and Auto quality draw a little coarser; High is unchanged.
- Bosses get furious earlier and repeat their move every few seconds. Before, all eight shared one ring of dough at half full. After a few losses in a row they do it less often.
- All the art is redrawn as hand-made doodles: the eight stalls and tables, the street, the snacks, mobs, hats, ingredients, buttons, title and icons. Dishes and small onlookers now sit around the table, and hits and bursts flash a comic-book star.
- A ready special is easier to see: an orange ring spins under the bun, the flames are bigger, and on touch screens the circle under your firing thumb turns orange.
- The tutorial is easier to follow: a hand shows how to move and fire, your sparring partner walks back after being pushed, and you swell up gradually before "about to burst" instead of all at once.
- FPS and sharpness are separate: the picture is equally sharp at every FPS choice. Only Auto quality draws a little less, when the graphics chip can't reach the FPS you asked for. If a fight drops below 45 FPS, the game suggests a lower quality once.
- Fights take less work: at high frame rates small motions are redrawn every other frame, things that stand still are drawn once, scripts reach their variables faster, and the web version sends the graphics chip about three quarters fewer commands and skips one full-screen copy.

### Fixed

- A download that stalled, or a visit in the seconds when a new version goes out, left the loading page stuck. It now refreshes itself once and carries on, and replaces a damaged file kept by the browser.
- The picture looked soft on phones: the default quality drew only about two thirds of the screen's pixels.
- A thin dark line showed along the right and bottom edges on phones. On phones with a notch the picture now reaches the edges in landscape too, and buttons keep clear of the notch.
- The edge of a palm, or a right thumb past the middle of the screen, took over from the thumb already in use.
- After a system gesture or a call took a finger away, the bun kept walking by itself.
- When the system took the graphics chip away, the page showed a raw error in English. It now explains and reloads with one tap.
- On phones saving power at 30 FPS, the street behind the menus stood still.
- The lower half of the picture sometimes flashed red.
- On pages with two buns, both of them jumped at every tap.
- On phones set to 120 FPS, fights dropped to about 60. Each frame simply had too much to do; that work has been cut.
- Music skipped now and then on slow phones.
- Closing the web page right after a win lost that win.
- With the game open in two tabs, the older one wrote over newer progress. Now the older tab steps aside.
- A damaged save file meant starting over. The previous copy is now kept and used instead.
- With two players on one screen, a finger straying over the line took the other player's stick, and fired their shot when it lifted. After swapping fingers, the new one did nothing until it moved.
- The backup a boss calls in used to attack the boss too.
- In the last step of the tutorial, your sparring partner jumped to a fixed spot and could burst without being hit. Now they walk, and only your shots make them burst.
- In the tutorial, Skip sat right where the right thumb fires, so firing quit the lesson. It moved to the top.
- Switching to another app and back did not pause the fight, and keys held when leaving stayed held. Leaving now pauses at once.
- Losing the connection while loading left the page stuck on the progress line. It now says that loading failed.
- With browser storage full, the game kept saying it was open in another tab. It now plays and saves as usual. If the browser allows no saving at all, the game tells you first.
- The Daily Feast count of days could be raised by refreshing on the same day.
- A save code pasted together with a chat time was rejected.
- On touch screens with a keyboard, Space stopped firing after one tap on the screen. Opening Load a Backup by keyboard left the next fight charging by itself.
- Touch-screen laptops showed finger instructions to people using a keyboard and mouse. The text now follows what you use.
- Meatball bowls were cut off by the weight bars or the screen edge, buttons on the Versus page overlapped on small screens, and a few English descriptions were too small to read.

## [1.2.1] - 2026-12-27

### Added

- Settings now link to the license of the engine. The website and the Windows package carry the full license texts of the engine and the fonts.
- A [LICENSE](LICENSE): all rights reserved.
- English versions of all documents, a contributing guide, and templates for issues and pull requests.

### Changed

- All code now follows the official style of its language, and the tests check it.
- `README.md` is now the English one; the Chinese one is `README.zh.md`.

### Fixed

- The loading page and the home-screen name fall back to English for words a new language has not translated yet.
- Mistakes in the documents: how long tests take, the size of the first download, and how snacks are counted when balancing.

## [1.2.0] - 2026-12-26

### Added

- English. The first start follows your system, and you can switch in Settings at any time.
- FPS choices: 30, 60, 90, 120, 144, or match the screen.
- A new icon and a share image. On Android the icon takes the shape your home screen uses and supports themed icons.

### Changed

- All Chinese text was rewritten: one name for one thing, and shorter hints.
- Show FPS now shows the live number.
- Every word moved into one table, scripts were sorted into folders, and tests moved to `tests/`.

## [1.1.0] - 2026-12-26

### Added

- Night Market: eight stalls, 32 stages of five kinds, three stars each, an opening, and two endings, the second one for finishing the street again Extra Spicy.
- A special move for each of the eight snacks.
- 24 flavors to buy, one more from the story, and 19 hats.
- 64 feats, seven kinds of burst, and a records page.
- Endless Feast, Daily Feast, catching, and a tutorial.
- Versus with three modes, against a friend or the CPU.
- Move Save, and offline play in the web version.

### Changed

- The first download of the web version shrank from about 14 MB to under 10 MB.

### Fixed

- Stutter on the web and on phones.
- The left stick on phones could not be dragged, and walking with the keyboard cut out.

## [1.0.0] - 2026-12-26

### Added

- First version: duels against the CPU or a friend, eight snacks, eight arenas, on the web, Windows and Android.

[Unreleased]: https://github.com/muquew/burst-bun/compare/d314a68...main
[1.8.1]: https://github.com/muquew/burst-bun/compare/a7fe7f3...d314a68
[1.8.0]: https://github.com/muquew/burst-bun/compare/7102d6c...a7fe7f3
[1.7.4]: https://github.com/muquew/burst-bun/compare/5bbfd93...7102d6c
[1.7.3]: https://github.com/muquew/burst-bun/compare/a03ecf7...5bbfd93
[1.7.2]: https://github.com/muquew/burst-bun/compare/fb2a734...a03ecf7
[1.7.1]: https://github.com/muquew/burst-bun/compare/60ec18f...fb2a734
[1.7.0]: https://github.com/muquew/burst-bun/compare/e334796...60ec18f
[1.6.2]: https://github.com/muquew/burst-bun/compare/46867b8...e334796
[1.6.1]: https://github.com/muquew/burst-bun/compare/219561a...46867b8
[1.6.0]: https://github.com/muquew/burst-bun/compare/fe1bf85...219561a
[1.5.4]: https://github.com/muquew/burst-bun/compare/6d32eb6...fe1bf85
[1.5.3]: https://github.com/muquew/burst-bun/compare/dc5a009...6d32eb6
[1.5.2]: https://github.com/muquew/burst-bun/compare/fef1bcd...dc5a009
[1.5.1]: https://github.com/muquew/burst-bun/compare/07ad698...fef1bcd
[1.5.0]: https://github.com/muquew/burst-bun/compare/6b76191...07ad698
[1.4.3]: https://github.com/muquew/burst-bun/compare/4fa7162...6b76191
[1.4.2]: https://github.com/muquew/burst-bun/compare/ba14fc6...4fa7162
[1.4.1]: https://github.com/muquew/burst-bun/compare/fdb5773...ba14fc6
[1.4.0]: https://github.com/muquew/burst-bun/compare/11d3232...fdb5773
[1.3.0]: https://github.com/muquew/burst-bun/compare/79237bb...11d3232
[1.2.1]: https://github.com/muquew/burst-bun/compare/becaedf...79237bb
[1.2.0]: https://github.com/muquew/burst-bun/compare/70f6337...becaedf
[1.1.0]: https://github.com/muquew/burst-bun/compare/af65b25...70f6337
[1.0.0]: https://github.com/muquew/burst-bun/commits/af65b25
