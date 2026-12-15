# Character sources

The six heads in `art/portrait_0.glb` through `art/portrait_5.glb` use two original images for diffuse colour and eye detail. Five faces share the original atlas. The visitor uses a separate texture. The project supplies the topology, landmark registration, deformation weights, hair, shaders and animation. There are no imported character meshes or motion clips. The creatures use the separate sculpting code in `tools/undead.py`.

## Rebuilding

Run from the root with Blender 5.3 and the checked-in images. The full command rebuilds all 29 body meshes and all six human heads. To update just the heads, append `-- --portraits` to the Blender command. To rebuild the visitor body and its reserved portrait together, append `-- visitor --visitor-head`. The first six entries in `LANDMARKS` match the six squares of the existing atlas in reading order. Another generation will have different landmarks.

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P tools/rig.py
godot --headless --path . --import
sh tests/check-batch.sh Source
```

`tools/rig.py` exports vertex colours and two UV sets. The first set carries texture coordinates. In the second set X selects a material and Y carries vertex movement after the glTF vertical flip. The portrait uses signed eyelid travel in metres and the range from 1 to 2 for jaw weights. On Hollow and Feral, Y is the jaw weight from 0 to 1. The cloth variants have separate sealed islands for moving joints. Reusing the same portrait on its head bone prevents the identity changing when the body mesh changes.

## The visitor in 0.9.18

[OpenAI image generation](https://openai.com/) in Codex edited the project's original fictional portrait from tag `v0.9.17`. The new `art/visitor_face.png` is the 1254 × 1254 output with relaxed cheeks, a level mouth and shorter stubble. Its SHA-256 is `9a37a76d9d5c6939d15c9d10426159c477a8f42e72582040188a77c24c95b589`. There is no eyewear in the colour texture.

The pupils are near (474, 548) and (798, 548). The base of the nose is around row 808, the mouth around 923 and the chin around 1178. The third landmark entry uses the 512-unit atlas convention below. `tools/visitor.py` supplies the skull sections, ledges around the mouth, ears, swept hair and eyewear for this head. The hair samples only the upper part of this source. Mask 14 selects the hair material and mask 15 selects the curved lenses. The frame, hinges, nose pads and earpieces use existing material channels. All of these pieces share the head attachment. Keep the two UV sets intact when exporting.

Run `godot --headless --path . --script tests/portraits.gd --fixed-fps 90 --quit-after 2650 -- --smoke --menu` after import. The test samples the lip seam and intersects both imported lens surfaces at eye height. Check the bridge, ears and jaw from both sides in photo mode.

## Previous visitor source at v0.9.17

[OpenAI image generation](https://openai.com/) in Codex generated the original `art/visitor_face.png` for this project. The square 1254 × 1254 output is unchanged. Its SHA-256 is `ad93e48962f611401b9700a9765ea892e826644a1f7db397cee1de1ff4f39c48`. The brief called for a fictional adult with hazel eyes, dark swept hair, short stubble and a small asymmetric smile, lit evenly from the front.

The eye centres in the source are near (476, 550) and (802, 548). The nose ends near row 806, the lips meet near row 909 and the chin ends around row 1180. Convert into the 512-unit cell by multiplying coordinates by 512 / 1254 and adding 1024 to X. The face and eye materials in both renderers expand the visitor's top-right cell to the full image. The other five cells retain their original coordinates and colours.

## Original atlas

[OpenAI image generation](https://openai.com/) in Codex generated `art/portraits.png` for Uninsurable. The file is the original output at 1536 × 1024. Its SHA-256 is `9774705263b64ec0ba07daf365c8760c30647e587523267867ff7bc3b363b52e`. No source photographs were supplied. The following is the complete generation prompt.

> Create a single 3 by 2 texture reference atlas, landscape aspect ratio 3:2, six equal square cells exactly filling the canvas. Purpose: diffuse color and landmarks for rigged game-character heads. Six distinct original fictional adult men, captured like true photographic facial scans for a VFX studio. Directly front-facing, perfectly symmetrical camera, straight head and gaze, no angle, looking at lens. Ortho 200mm telephoto. Neutral determined faces, closed lips, eyes open. Each cell has the SAME framing: full crown including hair at very top to bottom of chin nearly touching the bottom edge; ears fully visible, front view, don't crop foreheads. Heads should fill height of each cell. Subtle real skin pores, fine lines, natural under-eye creases, tiny variations and follicles, distinct cheekbones and jaws, eyebrows, ears, realistic skin pigmentation. Diffuse cross-polarized soft light from all directions so no cast shadows, flat even color, no reflections or oily highlights. Matte neutral gray seamless background. No grid lines, no borders, no text, no glasses, no hats, no accessories, no neckwear. TOP ROW, from left: 1. rugged light olive security officer age 39 with stern furrowed brow, brushed back very short dark hair, hazel eyes and one-day shadow; 2. warm fair pale security officer age 47, close cropped sandy hair receding hairline, tiny old scar crossing eyebrow, slightly grizzled stubble and grey eyes; 3. adult male protagonist age 32, handsome and sharp features, medium tan complexion, swept back short black hair, subtle dark stubble and black brows. BOTTOM ROW, from left: 4. strong African male agent age 38, deep warm brown skin, square jaw with neatly cropped beard and tight short black fade; 5. bald light brown Latino agent age 44 with fierce dark brows, short salt and pepper beard; 6. East Asian man age 32 with cropped black hair, high cheekbones, serious expression, clean shaven. All entirely new identities, no actors, no recognizable characters. Make this one high resolution photo atlas with precisely three heads horizontally, two vertically, no margins.
