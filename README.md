Demo: https://callykid.itch.io/voxelis-2
<img width="1283" height="717" alt="image" src="https://github.com/user-attachments/assets/03f73437-1867-4db6-931f-c4c9fb6344b5" />

I spent this week building a 3D voxel sandbox in Godot. It started as a basic block-breaking test and ended up as a small survival world you can explore and build in.
Getting everything working took a lot of trial and error. Worlds froze on launch, mobs fell straight through the floor into the void, mobile touch inputs clashed with mouse clicks, and the day/night rotation was backwards at first. Fixing those bugs taught me a lot about how Godot handles scenes, physics, and lighting.

Features

• Chunk-based world generation: Hills, trees, coal and diamond veins, and rare brick structures that load as you move.
• Block breaking: Custom 5-stage hand-drawn crack textures, different break speeds per block, plus particle effects and sound.
• PC and mobile support: Full keyboard/mouse controls on desktop and an on-screen joystick, swipe camera, and action buttons on mobile.
• Day/night cycle & mobs: Moving sun, lighting transitions, and wanderers that stay neutral during the day but attack at night.
• Player systems: Health, respawning, and world save/load support. Added background music right before submitting.

Controls

• PC: WASD to move, Space to jump, hold Left Click to mine, V to place, 1–4 to switch hotbar slots, K or Ctrl+S to save.
• Mobile: Left joystick to move, swipe the right side of the screen to look around, tap the hotbar to select blocks, and use the JUMP, BREAK, and PLACE buttons.

Credits

• Music: Pixabay
• Sound Effects: Scratch
• Tutoring: Big thanks to my paternal uncle for teaching me and helping me understand Godot while visiting over Christmas.
