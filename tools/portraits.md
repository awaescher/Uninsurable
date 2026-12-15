# Character sources

The six heads in `art/portrait_0.glb` through `art/portrait_5.glb` use one original image for diffuse colour and eye detail. The project supplies the topology, landmark registration, deformation weights, hair, shaders and animation. There are no imported character meshes or motion clips. The creatures use the separate sculpting code in `tools/undead.py`.

## Rebuilding

Run from the root with Blender 5.3 and the checked-in image. The full command rebuilds all 29 body meshes and all six human heads. To update just the heads, append `-- --portraits` to the Blender command. To rebuild the visitor body and its reserved portrait together, append `-- visitor --visitor-head`. The first six entries in `LANDMARKS` match the six squares of the existing atlas in reading order. Another generation will have different landmarks.

```sh
blender -b --factory-startup --disable-autoexec --python-exit-code 1 -P tools/rig.py
godot --headless --path . --import
sh tests/check-batch.sh Source
```

`tools/rig.py` exports vertex colours and two UV sets. The first set carries texture coordinates. In the second set X selects a material and Y carries vertex movement after the glTF vertical flip. The portrait uses signed eyelid travel in metres and the range from 1 to 2 for jaw weights. On Hollow and Feral, Y is the jaw weight from 0 to 1. The cloth variants have separate sealed islands for moving joints. Reusing the same portrait on its head bone prevents the identity changing when the body mesh changes.

## Original atlas

[OpenAI image generation](https://openai.com/) in Codex generated `art/portraits.png` for Uninsurable. The file is the original output at 1536 × 1024. Its SHA-256 is `9774705263b64ec0ba07daf365c8760c30647e587523267867ff7bc3b363b52e`. No source photographs were supplied. The following is the complete generation prompt.

> Create a single 3 by 2 texture reference atlas, landscape aspect ratio 3:2, six equal square cells exactly filling the canvas. Purpose: diffuse color and landmarks for rigged game-character heads. Six distinct original fictional adult men, captured like true photographic facial scans for a VFX studio. Directly front-facing, perfectly symmetrical camera, straight head and gaze, no angle, looking at lens. Ortho 200mm telephoto. Neutral determined faces, closed lips, eyes open. Each cell has the SAME framing: full crown including hair at very top to bottom of chin nearly touching the bottom edge; ears fully visible, front view, don't crop foreheads. Heads should fill height of each cell. Subtle real skin pores, fine lines, natural under-eye creases, tiny variations and follicles, distinct cheekbones and jaws, eyebrows, ears, realistic skin pigmentation. Diffuse cross-polarized soft light from all directions so no cast shadows, flat even color, no reflections or oily highlights. Matte neutral gray seamless background. No grid lines, no borders, no text, no glasses, no hats, no accessories, no neckwear. TOP ROW, from left: 1. rugged light olive security officer age 39 with stern furrowed brow, brushed back very short dark hair, hazel eyes and one-day shadow; 2. warm fair pale security officer age 47, close cropped sandy hair receding hairline, tiny old scar crossing eyebrow, slightly grizzled stubble and grey eyes; 3. adult male protagonist age 32, handsome and sharp features, medium tan complexion, swept back short black hair, subtle dark stubble and black brows. BOTTOM ROW, from left: 4. strong African male agent age 38, deep warm brown skin, square jaw with neatly cropped beard and tight short black fade; 5. bald light brown Latino agent age 44 with fierce dark brows, short salt and pepper beard; 6. East Asian man age 32 with cropped black hair, high cheekbones, serious expression, clean shaven. All entirely new identities, no actors, no recognizable characters. Make this one high resolution photo atlas with precisely three heads horizontally, two vertically, no margins.
