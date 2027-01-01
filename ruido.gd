extends RefCounted
# Ruido procedural que se repite sin costuras. Se calcula una vez y lo comparten
# los materiales, el agua, el follaje, la niebla, las calcomanías y los monstruos.

static var grain: ImageTexture
static var bumps := {}

static func image(type: int, frequency: float, octaves: int, width: int) -> Image:
	var source := FastNoiseLite.new()
	source.seed = 77
	source.noise_type = type
	source.frequency = frequency
	source.fractal_octaves = octaves
	return source.get_seamless_image(width,width)

static func texture() -> ImageTexture:
	if not grain:
		var picture := image(FastNoiseLite.TYPE_SIMPLEX_SMOOTH,0.018,4,256)
		picture.generate_mipmaps()
		grain = ImageTexture.create_from_image(picture)
	return grain

# Mapa de normales: "pelo", "escamas" o "roca".
static func relief(style: String) -> ImageTexture:
	if not bumps.has(style):
		var picture: Image
		if style=="pelo":
			picture = image(FastNoiseLite.TYPE_VALUE_CUBIC,0.09,2,128)
		elif style=="escamas":
			picture = image(FastNoiseLite.TYPE_CELLULAR,0.07,1,128)
		else:
			picture = image(FastNoiseLite.TYPE_SIMPLEX,0.04,4,128)
		picture.convert(Image.FORMAT_RGBA8)
		picture.bump_map_to_normal_map(5.0)
		picture.generate_mipmaps()
		bumps[style] = ImageTexture.create_from_image(picture)
	return bumps[style]
