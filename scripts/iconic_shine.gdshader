shader_type canvas_item;
// Brillo de las icónicas (01/12/2026): una franja de luz diagonal cruza la medalla cada tanto, en píxeles enteros
// del arte (no suaviza el pixel art). Solo aclara lo que ya está dibujado; lo transparente sigue transparente.

// Rectángulo donde se dibuja la medalla, en coordenadas locales del nodo, y su tamaño en píxeles del arte.
uniform vec4 art_rect = vec4(0.0, 0.0, 96.0, 108.0);
uniform vec2 art_pixels = vec2(32.0, 36.0);
// Una pasada cada `period` segundos; la franja tarda `sweep` en cruzar y el resto del tiempo descansa.
uniform float period = 3.2;
uniform float sweep = 0.9;
uniform float strength = 0.38;
uniform float band = 0.16;
// Corrimiento para que dos icónicas en pantalla no brillen a la vez.
uniform float phase = 0.0;

varying vec2 local;

void vertex() {
	local = (VERTEX - art_rect.xy) / art_rect.zw;
}

void fragment() {
	vec4 color = texture(TEXTURE, UV) * COLOR;
	vec2 cell = floor(clamp(local, 0.0, 0.999) * art_pixels) / art_pixels;
	float t = mod(TIME + phase, period) / sweep;
	float position = mix(-0.4, 1.6, t);
	float d = abs(cell.x + cell.y * 0.55 - position);
	float glow = t <= 1.0 ? step(d, band) * (d < band * 0.45 ? 1.0 : 0.55) : 0.0;
	color.rgb = mix(color.rgb, vec3(1.0, 0.98, 0.9), glow * strength * color.a);
	COLOR = color;
}
