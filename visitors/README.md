# Your own car and your own tourists

The game looks into the folder `visitors/models/`. Put your files there and start the game once in Godot (it has to import them).
Nothing else has to be changed. Take a file away again and the car and people of the game come back.

## The car: `car.glb`

- One file with the name `car.glb` (or `car.scn`).
- Any size: the game makes it 4.9 metres long and puts it on the ground.
- The front looks to **-Z** in Godot. In Blender that is **+Y** (the front points away from you when you press numpad 1).
- The four wheels should be separate objects with `wheel` in their name, for example `wheel_front_left`. Then they turn, steer and
  spring. Do not give the spare wheel or the steering wheel such a name (`spare`, `steering` are fine).
- Paint, glass and lights are used as they are in your file. The game adds the light beam at dusk and the dust.
- To see people in your car, add empty objects (Blender: Add > Empty) with these names. Without them the car drives empty.
  - `seat_1`: the floor under the driver (on the right side in Kenya), below the place where he sits
  - `seat_2`, `seat_3`, ...: the same for the guests, one number after the other, up to `seat_9`
  - `stand_3`, `stand_4`, ...: where the guest of seat 3, 4, ... stands up to look out of the roof. Only if the roof is open.
- Good: 20 000 to 60 000 triangles, one to four materials. No brand names or logos, please.

## The tourists: `tourist_1.glb` to `tourist_9.glb`

- One person in each file, standing upright, looking to **-Z** (Blender: +Y). The game makes everyone 1.72 m tall.
- Animations are found by their names: `idle` or `stand`, `walk`, `run`, `sit`, `photo`, `binoculars`, `phone`, `point`, `talk`.
  What is missing is replaced by `idle`. Without any animation the person stands still.
- The guide (the driver) always comes from the game.

## Sounds

The game makes no sounds up. Put real recordings here and they are used, otherwise it stays quiet:

- `audio/car_engine.ogg` (or `.mp3`, `.wav`): an engine that runs evenly, can be repeated. It gets higher when the car is faster.
- `audio/camera_shutter.ogg` (or `.mp3`, `.wav`): one click of a camera.
