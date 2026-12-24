# Forge
Scripts that make the rooms' models and window pictures. They need `pip install bpy numpy pillow`.

    python tools/forge/room_props.py godot/look2/assets/rooms
    python tools/forge/views.py godot/look2/assets/views      # neon.jpg, orbit.jpg

`valley.jpg` and `lagoon.jpg` are GRID's levels L04 and L01, shot without the interface with its `CB_CAM` hook
(`yaw=262,pitch=-3,dist=60,x=60,z=6,fov=66` and `yaw=100,pitch=1,dist=55,fov=66`).
