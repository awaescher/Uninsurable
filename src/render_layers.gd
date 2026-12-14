extends RefCounted
## Forward+ projects decals on transparent and even unshaded geometry.
## Keep moving volumes off the two receiving layers in both camera passes.
const SURFACES=1|2
const MIST=32
const REFLECTED_FX=64
const EYE=SURFACES|8|16|MIST|REFLECTED_FX
const MIRROR=1|4|16|REFLECTED_FX
