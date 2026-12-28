![Savannah Survival](pictures/cover.jpg)

# Savannah Survival

One lion's life at the edge of the city. Hunt, find a pride, raise cubs, win land, and one day hold it all. Or do none of that: the game suggests what a lion would do, but never makes you.

Made by GoMobi Studio with Godot 4.7. The place is inspired by Nairobi National Park in Kenya; the game is not connected with the park or its keepers.

**To play it from here:** open `project.godot` in Godot 4.7 and press F5.

## Versions

### 3.6.1, Hyenas hunt people (branch `park`)

- **A clan that comes by people goes for them**, at any hour, at the camp and at the viewpoints, not only once in an evening (`Raid.meet` in `people/raid.gd`). They count first: at night, in numbers, or when somebody is alone or runs, they dare at once; a group that stands together holds them off for a while.
- **Whoever is pulled down is killed and eaten**, unless a spear, a lion's roar, rush or paw drives them off in time. The clan stops at its kill. The same goes for the leopard. The dead do not come back; after four days somebody new has the tent, and a viewpoint stays empty for two days.
- **At the viewpoints** one of the tourists sometimes strays from the car for a better picture.

### 3.6, New giants and a living tail (branch `park`)

- **New elephant, giraffe and crocodile**, by Animal Animator (see the credits). Elephants and giraffes keep the game's own legs, falls and carcasses; neck, head, jaw, ears, trunk and tail follow the artist's movements. Bulls live alone and carry long tusks, cows have small ones, calves none.
- **Crocodiles move**: they bask with open jaws, shut them and watch you when you come near, walk into the water, float with eyes and back above it, lunge, and roll after a bite.
- **The lion's tail** is a chain with weight (`_update_tail` in `lion/lion_rig.gd`). It sways in step with the hips, streams behind him on the run, swings out in turns, lashes when he is angry, twitches at the tip when he stalks, swishes at flies, and lies curled on the ground when he rests. The tuft is fuller and grows out of the coat.
- **Carcasses**: the legs of an eaten animal no longer turn inside out.
- `build_tools/import_beasts.py` and `import_croc.py` make the game's files from the downloaded models (`build_tools/out/models`, not in git); `beast_studio.tscn` photographs one animal in every movement; `groom.py -- tuft` grows only the tuft.

### 3.5, Released on itch.io (branch `park`)

- Everything since 2.0 in one release: see the sections below, and `itch.io/release 3.5.0` for the files and the devlogs.
- **The lesson cards stand above the paw**, smaller, so that the middle of the screen stays free.

### 3.4.4, Ratings and updates (branch `park`)

- **Rate the game** in the main menu opens the rating page on itch.io.
- **A slip of paper on the title** says when a newer version is on itch.io (`ui/itch.gd`). Pressing the version in the corner looks again. Settings, Game, "Look for updates" turns it off. The game only reads the public page.
- **The version must stand in the names of the uploads**, like `savannah-survival-mac-3.5.0.zip`: that is where the game finds it. `build_tools/make_itch.sh` names them so.

### 3.4.3, The studio's own film (branch `park`)

- **The game starts with the GoMobi film** (`video/studio.ogv`). Then the sun comes up in the circle of the logo while the park is built, and the lion walks into it. A key skips the film, another one the walk.
- `build_tools/clip.sh` turns any video into the format the game plays.

### 3.4.1, First steps (branch `park`)

- **The opening film plays undisturbed**: the other prides stay where they are until it is over and the lessons are done.
- **A new life begins with lessons** (`ui/lessons.gd`), one paper card at a time, spoken by the narrator while you are already in control: look, walk, run, stalk, leap, the paw, drink, first hunt, eat, Heshima, fighting. Doing it brings the next card; Enter goes on, Backspace skips them all.
- **Food and water start at half**, so the first morning is a drink and a hunt. A flag leads to the water, to a herd with some slow animals, and to the kill.
- **The first old male waits** until you walk up to him.

### 3.4, How lions really fight (branch `park`)

- **Face to face first** (`lion/fight.gd`). Two lions stand off, ears back and teeth bared, growl and walk round each other. You keep your face to the rival, and the stick moves you round him.
- **Then a burst of a few seconds**: paws at the face, both up on their hind legs, wrestling. The heavier, fitter and fresher one throws the other on his back. Or they break apart, breathing hard, and it starts again.
- **On his back** a lion fights with all four paws, and the one above goes for the neck.
- **Two against one**: one keeps his face busy, the other bites from behind. Rival brothers do it, and so does your family.
- **Giving up**: the loser drops low with bared teeth, then slips away. Nobody chases him far. A lion that dies falls on his side.
- `E` strikes, hold `E` face to face to wrestle and tap it to throw, hold `E` behind him or over him to bite, `Space` leaps at him.

### 3.3, One family (branch `park`)

- **Every lion has a voice** (`lion/lion.gd`, `audio/roars.json`). Lionesses have their own roar. A cub squeaks, at about a year the voice breaks, and at about two and a half it is ready. Mouths move with the sound.
- **They answer you** (`life/family.gd`): roar, and the grown ones answer one after another, then the cubs try. At dusk and at night they also start by themselves, but never while you hunt.
- **Cuddle** with anyone in the pride: lionesses, companions, allies and cubs. Standing, you rub heads. Lying down, they all lie against you. Moving off, a fight or danger ends it.
- **One key for the family** (`ui/wheel.gd`): `Q` opens a wheel with attack, follow me, stay here, cubs, roar and cuddle. The mouse wheel chooses who is meant.

### 3.2, People who remember, and a real kill (branch `park`)

- **The village and the camp remember what you do** (`people/news.gd`, `village/village.gd`, `camp/camp.gd`). Take a cow and they mourn it, visit the body, hold a council under the tree and walk with the herd armed. Take more and the cattle stay in the pen, the gate is watched at night and a party of warriors follows your tracks. Empty the herd and it comes back slowly, as they buy new cows. Drive hyenas off and they greet you as a friend.
- **They talk about it**, about 80 new lines. News travels: camp, village and the drivers on the road hear of each other's trouble. Swahili has English text below it (Settings, Game, Subtitles).
- **The kill works as it does in nature** (`lion/hunt.gd`). From behind he hooks the rump, drags the hindquarters down and works his way to the neck. From the side, or out of a leap, his weight can bowl it over at once. Then comes the bite, at the throat or over the muzzle, until it has no breath left. Let go of a big animal too soon and it gets up again.
- **Leap and kill.** `Space` on the run leaps onto the animal, `E` in the air puts the claws out, `Space` again drags it down, hold `E` for the bite. Small prey is tripped with a paw. Size, speed and angle decide: an impala goes down at once, a buffalo has to be worn out. A zebra kicks, a buffalo met head on throws you.

### 3.1, Flesh, hyenas and spears (branch `park`)

- **Dead animals look dead** (`prey/carcass.gd`, built by `prey/build_carcass.gd`): dull eyes, a sunken hide, blood on the ground. As you eat, the hide opens where you bite, then come flesh, ribs, a hollow belly and at last the skeleton. Hyenas, cats and the rest of the pride open it the same way, and a half eaten animal stays so in a saved game.
- **Blood on the muzzle** after a meal. It fades slowly and washes off when you drink.
- **Hyenas can mob a lion who is alone** (`prey/clan.gd`), above all a wounded one at night. Strike, roar, leave, or be saved by your family. A healthy lion is seldom bothered.
- **Spears that are thrown** (`people/spears.gd`), by the watchman at the camp and the warriors at the homestead, always after a warning. A lion who leaves is let go.
- **Hyenas and leopards raid the camp and the homestead** on some evenings (`people/raid.gd`). Nobody is killed. Drive them off and the people thank you, and leave you in peace for a while.
- **Your seal** at the top left: name, age, Heshima, and a ring that fills until the next title. **Controls** at the top right, folded away until you press `I`.
- **Badges with plain names** and a symbol of their own, 26 in all.

### 3.0, Weather, dark nights and Heshima (branch `park`)

- **Weather with real seasons** (`world/weather.gd`): long rains, short rains, dry seasons and now and then a drought. Rain, storms with lightning, wind, wet fur, pools that shrink and fill, grass that turns green and yellow. Herds gather at the last water, the weakest die in a long drought, people go inside when it rains.
- **Dark nights.** Only the moon and the stars give light. `V` opens the lion's night eyes. Prey sees a lion much later in the dark, a little sooner under a full moon.
- **Eyes that shine** (`lion/eyeshine.gd`): lions, lionesses, cubs, leopards and cheetahs give the light back at night.
- **Heshima** (`life/heshima.gd`), Swahili for respect: earned with kills, help, places, fights, land, cubs and badges (`U`). Skipping to another season (`N`) costs 50.
- **Males stand their ground.** The males of a pride no longer leave for a roar: they must be beaten, the first old male too. How strong a pride is shows only once you meet it.
- **The keys that matter now** stand at the top left. **The map** can be zoomed and dragged, and a click sets a goal that shows on the compass and the small map.
- **A new main menu**, and quiet sounds for every button.

### 2.2, Your lion (branch `park`)

- **A new page for making your lion** (`ui/lion_page.gd`): five small tabs (Basics, Face, Body, Coat, Mane), the lion large beside it, and a camera that comes in close for the face and the mane. Drag to turn, scroll to come closer.
- **New choices:** eyes, nose, muzzle, cheeks, ears, head, height, legs, belly, coat colour and shade, markings, leg spots, mane colour and spread.
- **Only what real lions have.** `Genes.SPAN` holds how far each choice may go. Cubs inherit all of it within the same limits.
- A pink nose now colours the bare skin of the nose, not the hair above it.

### 2.1, Acacia Camp (branch `park`)
- **Acacia Camp.** A safari camp in the east, near the Vulture Rocks: tents, a fire, two cars, six guests, a guide and a night watchman. Creep in through the grass behind the tents, steal the sausages, shake a tent, or roar in the middle of dinner and watch what happens. Most of them run for the cars, but one hides out in the grass, one films it, one runs in circles, and now and then somebody faints. The cars really drive away, out through the park gate to the town, and come home later by the same road. In the morning the guide takes a few guests on a game drive. They remember you.
- **Mouths that move** with the words, and many new lines.
- **Lead the lion from the drone.** Press O while flying.
- **Resolution** can be chosen in Settings > Picture: Automatic, 720p, 900p, 1080p, 1440p, 4K or Full. Very large screens start low and work their way up. On a Mac the picture is sharpened by the graphics chip itself (MetalFX).
- **A real blow with the paw.** The weight goes over to the other leg, the shoulder draws back, then the whole chest drives the paw round and down. Left and right in turn (`BLOW` and `_weigh_blow` in `lion/lion_rig.gd`).
- **Shorter settings:** only what people really change.
- **Much faster after a long walk.** Herds you had once come near never went back to resting, so the game became slower the more you explored. People, voices and sounds are now read while the game loads.

### 2.0, the edge of the city
- **A narrated opening.** A new life begins like a nature film: the sun comes up over the plains, the animals are introduced one by one, and at last you. It is filmed live among the herds, and is different for a lion and a lioness.
- **A new land.** A long fence in the north, with Nairobi's skyline behind it that only comes into view when you get close to it; the park with its river, dam, forest and kopjes in the middle, and in the south no fence at all: across the Mbagathi river lie wild plains. The land is four times as large, with 965 animals.
- **A goal, if you want one.** Start with no family, win a pride, take land after land until the whole park is yours, then the wild country beyond. Your family's story is told at the end, and life goes on.
- **Allies, sons and daughters.** A lone male may join you. Sons stay to fight beside you, daughters settle on land you hold. Land you neglect loses your scent and slips away, slowly and with a warning.
- **People.** A Maasai homestead with its cattle in the far south, safari cars on the tracks, visitors who stop to take pictures. They are not prey, but you can chase them: people scream and run, cars speed up or reverse away.
- **People who talk.** The homestead greets the morning, worries about rain and cattle, cheers the dancers, tells stories by the fire and falls silent when a lion roars in the dark. Visitors and their guides whisper about what you are doing right now, and shout when you come for them. Many recorded lines, in Swahili with a little Maa, and in English.
- **A drone.** Press P and it lifts off: fly over the whole park, high above the plains or low among the herds. Your lion rests in safety meanwhile.
- **Better land.** Matted straw, crumbly soil, clay that cracks in the dry season, mud with hoof prints by the water, bent grass that carries seed, and bushes with real leaves, silver, green or dried out.
- **Living water.** It mirrors the land and ripples around you. Fur and mane get wet, and he shakes himself dry on the bank.
- **Wild lions in natural colours.** The four types stay yours to choose, and your cubs inherit them. Manes are new: soft, in layers, right for every type and age. Lionesses are smaller than males, as in nature.
- Trains cross the park on their bridge, the sun rises in the east, and the skyline lights up at night.
- Lives saved in 1.0 stay where they are, but cannot go on in the new land.

### 1.0, the Serengeti (branch `main`)
- The first release: hunting with your lionesses, hyenas, elephants, rhinos, leopards and cheetahs, four rival prides, ageing, cubs who inherit your looks, heirs, night eyes, a drawn map and journal, six save slots, music, and apps for Mac and Windows.

## Pictures

From version 2.0.

| | |
|---|---|
| ![Sunrise](pictures/v2_sunrise.jpg) | ![Morning on the plain](pictures/v2_morning.jpg) |
| ![In the water](pictures/v2_water.jpg) | ![Chasing a safari car](pictures/v2_chase.jpg) |
| ![Elephants](pictures/v2_elephants.jpg) | ![The city from the fence](pictures/v2_skyline.jpg) |
| ![The river from the drone](pictures/v2_drone_river.jpg) | ![Over the homestead](pictures/v2_drone_village.jpg) |
| ![The homestead dances](pictures/v2_village_dance.jpg) | ![Round the fire](pictures/v2_village_fire.jpg) |
| ![Dinner at Acacia Camp](pictures/v2_camp_fire.jpg) | ![A lion at the tent](pictures/v2_camp_shake.jpg) |

From version 1.0.

| | |
|---|---|
| ![The hunt](pictures/screenshot_1_the_hunt.jpg) | ![On its heels](pictures/screenshot_2_on_its_heels.jpg) |
| ![The waterhole](pictures/screenshot_3_waterhole.jpg) | ![A rival pride](pictures/screenshot_4_rival_pride.jpg) |
| ![The den](pictures/screenshot_5_the_den.jpg) | ![Under the moon](pictures/screenshot_6_under_the_moon.jpg) |

| | | |
|---|---|---|
| ![The roar](pictures/poster_1_the_roar.jpg) | ![Eye to eye](pictures/poster_2_eye_to_eye.jpg) | ![The pride](pictures/poster_3_the_pride.jpg) |

## Keys

| Key | Action |
|---|---|
| WASD, mouse, wheel | move, look, zoom |
| Shift | run: an easy one for long ways (about 700 m on one breath), flat out when an animal is locked or close, or in a fight (about 16 s) |
| F | toggle trot |
| Ctrl / C | stalk |
| Space | leap, also onto prey; while hanging on: drag it down |
| K | short cut: cubs come along with you, or hide and wait |
| Z | short cut: follow me, for all who hear it (260 m) |
| E / click | swipe; pounce when close to prey; tap to hang on; hold to eat, or to drink at the water |
| R | roar: standing still gives the full 17-second bout (walk off to stop), moving gives a single roar |
| X | sit, lie down, stand; time passes quickly while he lies |
| Tab or right click | lock on to the animal you are looking at; the lioness hunts it too. Again to let go |
| Q | the family wheel: attack, follow me, stay here, cubs, roar, cuddle. Hold it, move the mouse and let go; or press it once and click. Mouse wheel: who is meant |
| T | short cut: they wait here, or follow again |
| N | on to another season, about half a year: a short film shows the park changing, told by the narrator (Space skips it), then a small card shows only what changed. Press N again to go on |
| G | pick up or drag a kill; press again to put it down |
| B | stay with the lioness (cubs), when both are fed and rested; beside a lone male who likes you: go together |
| V | night eyes on / off (they open by themselves after dark) |
| M, J, H | map, journal, help |
| F5 | save now |
| Esc | pause menu: resume, save, load, settings, quit to menu |

A gamepad works too.

## A lion's life
The game opens on the title page. A new life starts with the narrated opening, about a minute and a half (Space skips it). You are Jabari, three years old, at Simba Kopje, far from any fence.
- **The paw print** at the lower left is his body. The pad is health; the toes are food, water, breath and how well hidden he is. Eating, drinking and lying down heal wounds.
- **How long they last** follows real lions: a full belly lasts about 5 days and death from hunger comes after about 14; without water about 4. Cubs last a little over half as long. A day takes about 15 minutes, far less when he lies down. The lioness and cubs can die too; a new lioness joins two days later.
- **Hyenas hunt lone cubs**: a cub with no grown lion within about 22 m can be chased and killed. Small cubs can only run; big ones may fight a hyena off. The den is safe, and cubs told to hide are hard to find. Rush or roar at hyenas to save a cub; the lioness defends them too.
- **Family paws**: each lioness and cub has a paw overhead. Toes are food, water, breath and health; the pad is green, amber or red for the worst of them. They drink by themselves when you bring them near water.
- **Age**: one year of life is three days in the game (`DAYS_PER_YEAR` in `life/life.gd`). He is at his best from five to nine, then slows and greys, and dies of old age at 13 to 15.
- **Cubs**: stand by the lioness and press B. Two or three cubs are born in the den about a day later. They live on milk at first, then follow you and need meat. Unfed cubs die.
- **Sons**: when he dies you can live on as his oldest son.
- **The den**: carry a kill home with G. Meat in the den keeps, and hyenas leave it alone. Heavy animals are dragged slowly and cost more breath; a buffalo makes him stop to rest.
- **Saving**: F5 or the pause page, at almost any moment, into six slots. The game also saves by itself every four minutes and when you leave.
- **The map** (M) fills in as you walk. There are 22 places to find on 2.9 km of land.

- **Other prides**: step onto their land and a violet face marks each of its lions, in the open, on the compass, on the small map and on the chart. A face with a mane is a male. Close by, a violet paw shows how strong each one is.

## Hunting
A wildebeest herd grazes ahead of the start, buffalo to the right past the waterhole. Stalk (Ctrl / C) to within about 15 m, using tall grass and coming from behind, then sprint. Press E beside the animal, or Space a few metres behind it to leap onto it. Hang on with E, throw your weight back with Space until it goes down, then hold E for the bite. Hold E at the carcass to eat.
Wildebeest outrun the lion over distance. Buffalo are slower but charge, and herd-mates may come to the rescue. Losses are replaced after a while.

## The animals
| Animal | Where at the start | What to know |
|---|---|---|
| Wildebeest, zebra | ahead; to the left | outrun the lion over distance |
| Impala | behind | fastest, leaps as it flees, little meat |
| Warthog | two families, behind and far right | small, quick to turn, tail up when it runs |
| Buffalo | right, past the waterhole | charges, tap E to hold on |
| Spotted hyenas | far left | come to kills, grow bolder with time, and eat them. Roar or rush them |
| Elephants | family ahead and right; bulls alone elsewhere | gather round their calves, warn once (trumpet, ears, a rush that stops short), then charge for real. Back away |
| Rhinos | far left | nearly blind: creep past at a few metres, but one that hears you run will charge |
| Giraffes | behind, to the right | browse the acacias. Alone you will mostly be kicked off; with the pride you can bring one down |
| Leopard | behind, to the left | by day on a bough, at night after impala and warthog. Runs up its tree from lions |
| Cheetahs | right | sprint impala down at up to 95 km/h, and leave the kill to a lion or to hyenas |
| Crocodiles | the waterhole | bask on the bank, slide in when you come near, bite whoever wades in, and roll |
| Guineafowl | long grass | burst out at your feet and warn nearby herds |
| Vultures | the sky by day | circle over a kill |

965 animals in 111 herds live on the map (`ROSTER` in `main.gd`; new herds only ever go at the end, because saves count on the order). Herds wander, so these places change. Prey sees less far at night. A full day lasts about 18 minutes (`DAY_MINUTES` in `world/daytime.gd`).
With Settings > Picture > Resolution on Automatic, the game lowers its 3D resolution by itself when the computer is busy (`fit` and `_process` in `main.gd`). The writing always stays as sharp as the screen.

## Hunting with the lioness
Lock an animal (Tab or right click) and she goes after the same one. With a lock, holding W steers you at it and the camera follows. Press E when the brackets turn orange to pounce, hold E to hang on (tap for a buffalo), then hold E to eat.

Look towards a herd and press Q. She circles round it, crouches, and waits. Stalk in from your side; she charges when you sprint or the herd bolts, or press Q again to send her first. If she catches something, run in and press E to join: she cannot hold a buffalo alone. She eats with you and follows you afterwards.

## Where things are
- `life/`: ageing, cubs, death and heirs. `ui/`: title, opening, map, journal, saves (`save.gd`). `hud.gd`: what you see while playing. `world/ambience.gd`: day and night sound.
- `lion/lion.gd`: speeds, turning, stamina, actions. Tune `WALK`, `TROT`, `GALLOP` at the top.
- `lion/lion_rig.gd`: the procedural animation. `STRIDE`, `DUTY` and the `WALK` / `TROT` / `GALLOP` footfall tables define the gaits.
- `lion/*.gdshader`: coat, fur, mane, eyes. `world/`: terrain, river, grass, trees, rocks, water; `daytime.gd` and `sky.gdshader` (day and night), `flora.gd` (wild figs, bushes, termite mounds, dead wood, reeds), `birds.gd`, `crocodile.gd`.
- `city/`: the skyline, houses, fence, road and railway in the north. `visitors/`: cars and tourists. `village/`: the homestead, its people and cattle. `camp/`: the safari camp and its guests.
- `lion/hunt.gd`: pounce, grip, throat hold, eating, hunger. `prey/prey.gd`: `KIND` at the top holds each animal's speed, strength and courage. `prey/herd.gd`: herd behaviour. `prey/hyena.gd` and `prey/clan.gd`: hyenas. The herds and their sizes are listed in `main.gd`. `prey/prey_rig.gd`: hoofed-animal animation.
- `lion/mate.gd`: the lioness's behaviour. Her strength (`power`) and stealth (`sneak`) are set in `main.gd`.
- `world/voices.gd`: who says what, when and to whom; the lines are in `audio/people/lines/`. `world/drone.gd`: the drone; while it flies the story stands still, and while it follows the lion he is played as always. `people/mouths.gd`: how far a mouth is open at each moment of a line, from `build_tools/mouths.py`.
- `ui/film.gd`: the narrated opening; each scene is cut to the lines in `audio/story/`. `world/tex/`: ground and leaf textures, painted by `build_tools/ground_tex.py`.
- `build_tools/`: Blender scripts that made the rig and mane, and the scripted tests (add `--audio-driver Dummy` to keep them silent).

## Credits and licence
Animal models and textures: "ULTIMATE ANIMAL PACK | 100 ANIMALS | 50% OFF" by WildMesh 3D
(https://sketchfab.com/3d-models/ultimate-animal-pack-100-animals-50-off-aaa579e037ee47c5b89df5d5f7a7e35a),
licensed CC BY-NC 4.0 (http://creativecommons.org/licenses/by-nc/4.0/). Changed here: rigged, re-posed, mane and fur added. The zebra is the pack's horse repainted, the impala its deer repainted with horns added.
Elephant, giraffe and crocodile: "African Elephant Bull - Rigged & Animated" (https://sketchfab.com/3d-models/african-elephant-bull-rigged-animated-436483857ce84c77bd0f6c76fb3d4d2d), "Reticulated Giraffe - Rigged & Animated" (https://sketchfab.com/3d-models/reticulated-giraffe-rigged-animated-b8a7cf34d2614b8c93e76d5300f9aaaa) and "Nile Crocodile (Crocodylus niloticus) Animated" (https://sketchfab.com/3d-models/nile-crocodile-crocodylus-niloticus-animated-e1c06a4e9d7044a1a72f4e5933b1a5a2) by Animal Animator (https://sketchfab.com/animalanimator), CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Changed here: fewer triangles, new texture layout, elephant and giraffe fitted to the game's own skeleton, smaller tusks for the cows.
Night ambience: "African Savannah at night with village party in background" by NS21acs, https://freesound.org/s/554292/ (CC BY-NC 3.0).
Lion voice: "RoarOfLion(son2)" by iut_Paris8, https://freesound.org/s/567803/ (CC0); "Lion Snarl Growl" by soundzee and "Lion Roaring Sound Effect" by engyclick, both from Pixabay (Pixabay Content License).
Ambience: "African Savanna 2" by freesound_community, from Pixabay (Pixabay Content License). Trimmed by `build_tools/cut_recordings.py`.
Zebra: "Zebras - Grant's zebra braying" by TheKingOfGeeks360, https://freesound.org/s/850661/ (CC0).
Music, from Pixabay (Pixabay Content License): "The Soul of Africa (African Cinematic Ethnic)" by Music_Unlimited and "Kalimba" by AtlasAudio while you roam; "African Drums Tribal" by Alec_Koff and "Tribal Drum" by Stereo_Color for hunts and fights. Cut and levelled by `build_tools/cut_music.py`. All four are registered with YouTube Content ID.
Elephant: "G12-17-Elephant Trumpeting" by craigsmith, https://freesound.org/s/437949/, and "Night in the Serengeti with elephant rumble" by zachrau, https://freesound.org/s/818986/ (both CC0). Rhino: "white Rhino fighting" by geoffvt, https://freesound.org/s/792852/ (CC0). Giraffe: "horse snort" by bruno.auzet, https://freesound.org/s/538697/ (CC0), lowered.
Leopard: "Leopard's Cough Isolated" by drobiumdesign, https://freesound.org/s/346402/ (CC BY 3.0, https://creativecommons.org/licenses/by/3.0/), repeated and filtered. Cheetah: "Cheetah Sound Effect" by Engyclick, from Pixabay (Pixabay Content License).
Lion's breath: "Lion.wav" by GJ55GB, https://freesound.org/s/488348/, with "dog panting" by PanFlutist, https://freesound.org/s/724909/ (both CC0).
From Pixabay (Pixabay Content License): "Hyena Laugh 1" and "3", "Deer Snort" (impala) and "Crocodile Hissing" by DRAGON-STUDIO; "Buffalo Call" by u_ckpn52p1rm (buffalo, and higher for the wildebeest); "Walk on dirt 1-3" and "Walk on grass 1, 3" by joentnt; "Footstep Grass Leaf" by freesound_community (paws in grass); "Djembe 3" by Adinkra_Audio; "Pig grunts, snorts, breathing, Hackney City Farm" (warthog), "Birds flapping wings", "Dragging", "Page turn 1" and "Kalimba African" by freesound_community. Cut by `build_tools/cut_web.py`.
Visitors and guides: people and movements from the Microsoft Rocketbox Avatar Library, copyright Microsoft, MIT licence (`people/tourists/LICENSE.txt`), https://github.com/microsoft/Microsoft-Rocketbox. Made smaller here by `people/build_tourists.gd`, with camera poses added.
Made with ElevenLabs: the narrator (voice "Mr Wellington"), the hum of the drone, the voices and screams of people, the camera, the car, the sounds of the homestead with its cow bell, the camp's tents, fire and snoring, and the splashing, lapping and shaking dry. The low humming at the homestead is a stand-in, not a recording of Maasai song. All animal calls are recordings.

## The Mac app
`build_tools/make_app.sh <folder>` builds "Savannah Survival.app" (Apple chips) from the installed Godot. The app and the project share the same saves and settings. Command F or F11 switches full screen.

## Start of the game
`ui/intro.gd` plays the GoMobi film, then the logo: the sun comes up in the circle while the land is built (there is no bar), the lion walks in when it is ready, then comes the menu. Any key skips. The logo is drawn by `build_tools/logo.py`; the icons are in `ui/icons.gd`.

## Licence
Because of the animal models and the night recording: **non-commercial use only**, and this credit must stay with the game.

## Your lion

A new life starts on the "Your lion" page: name, sex, build, type, fur and scars. A lean lion runs faster and longer. A heavy one bites and holds better and fights harder, but is slower and eats more. A thick mane softens blows and makes him thirstier. Cubs land somewhere between their parents. There are four types, as in nature, and no others: greyish, black mane (its lionesses are tawny), white and dark brown. A cub is of one parent's type, now and then of one a parent only carried. Older saves had more colours; each becomes the nearest of the four. As a lioness you carry and nurse the cubs yourself, and a daughter carries on after you.

## Starting as a male

You start alone, near the Kusini pride: three lionesses and one worn old male. Roar at him or fight him; a single male who knows he is the weaker leaves for good. The compass always shows the best pride to try next while you have no lioness. Beat the males of a pride on their own land (its lionesses keep clear of the fight), walk up to a lioness and press B. Two can live with you. No strange males come while you have no family. A son who takes over also starts alone.

## Faces and scars

Every lion has its own muzzle, cheeks, ears, head, legs, belly, height, leg spots, face lines, nose and eye colour. Cubs mix these from both parents and are spotted while small. Fights with lions, hyenas, horns and crocodiles can leave claw marks, gashes, bites and torn ears: red at first, pale after about five days. Older lions, males most, already carry some. Scars are saved but never inherited.

## Manes

A mane is lighter around the face and darker at the outer edge, with a comb between the ears and a reach over shoulders and belly. It is short and light at two, and full at about five. The hair is grown by `build_tools/groom.py` in Blender, then `lion/build_scene.gd` rebuilds the model.

## Small map

The round map in the corner turns with your view and covers 120 metres around you: land, water, den, meat, family, borders you know, and other lions within 75 metres. Settings > Game > Small map hides it.

## Other lions

Eight prides hold the park, and three more the wild land south of the river. They warn, roar and count the odds before they attack, and let you go at their border. Roaring (R) shakes them, more so with others beside you. Break a pride's males twice on their own land and it is yours. Strange males come for your kopje every few days: they kill small cubs, and if you leave the den to them they take it.

Land is held by scent. Walk through it, mark or roar there; land you do not visit fades, the compass warns you, and at last strangers settle on it. A grown daughter who settles there keeps it for you. Lone males pass through now and then: be calm near one, press B, and he may stay, fight beside you and share your kills. The strongest prides are hard to beat alone. The logic is in `life/realm.gd` and `life/ally.gd`; `Prides.LANDS` lists the lands.

Silent tests: `-- --hunt rivals [border|pack|duel|roar|raid|cubs|chart]`, `create`, `breed`; `-- --hunt goal rules|company|fight|pics rivals`; `-- --hunt park borders|<places>`; `-- --hunt park film [she] rivals` for the opening.

## Roles

Lions and lionesses live as they do in nature, but nothing is locked: any lion can hunt, mark, fight and guard. As a lion you can live with two lionesses once you win them, who hunt for themselves when hungry and let you eat first. As a lioness you live with your sister and a male, who rests by day, walks and marks the border at night, and comes to a fight. Your border has eight stretches (green and grey dots on the map). Mark one with L; old scent brings strangers sooner. "Suggestions" in the pause menu turns the hints off.

Silent tests: `-- --hunt roles [female] night|alone|meat|hunt2|mark|grow mate sister rivals`.

## Logo

`logo/` holds the logo (stacked, wide, for dark backgrounds), the emblem and the app icon, each as SVG and PNG. The lion is traced from the game's own lion; the letters are Rockwell Bold as outlines. To redraw: `python3 build_tools/logo.py`, then `godot --headless --path . --script res://build_tools/logo_png.gd`.

## Settings

`ui/options.gd` holds the settings, their limits and what each one does; `ui/settings_page.gd` draws the pages. Settings in `Options.GONE` are no longer in the menu and always keep their first value. They are kept in `user://settings.cfg`, apart from saved lives. Tests use `user://test_settings.cfg`. Silent tests: `-- --hunt settings [look] mate sister rivals`.

## Cubs

Each lioness carries and raises her own cubs (`Cub.dam` says whose: 0 you, 1 companion, 2 second lioness). As a male, press B beside either one. As a lioness, your sister goes to the male herself, most often while you carry cubs. Mothers with cubs in the den nurse all of them, and take in orphans. Silent tests: `-- --hunt rivals moms [female] mate sister`.

## Hunger

Hungry lionesses hunt by themselves, also while you walk, and keep some meat for hungry cubs. Nursing mothers slip out to hunt in turns and go back. Cubs of a year or more (`Cub.HUNT_AGE`) help with a held animal and hunt impala and warthog when hungry. Hungry cubs walk up to 300 m to meat. Silent tests: `-- --hunt rivals hungry [real|cubs|nurse|walk] mate sister`.

## Page motion

Pages open and close through `Screens._open` and `_clear`, which animate them; `_through` goes through the dark. `Options.v.motion` turns it off. Silent test with pictures: `-- --hunt rivals motion mate sister`.
