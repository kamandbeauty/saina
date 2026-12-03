# Glass power sprites (v18)

Four decorative game props are modeled in Blender and lit in a virtual studio. The rocket and bomb use nearly black glass with restrained gold details. The other powers use transparent tinted materials and beveled crystal facets so all silhouettes read differently at board size.

The gameplay scene uses transparent 192×192 WebP renders, not realtime 3D meshes, so the Android renderer and draw path remain lightweight. Horizontal and vertical rockets reuse the same render via a quarter turn. The animated fuse is still drawn independently above the baked bomb render at its ember. The existing explosion, five pair rules, candy art and progression are unchanged.

The editable procedural Blender sources live under `tools/power_v18_*.py`. Run each in background mode with Blender and package the resulting square render using its documented export command.
