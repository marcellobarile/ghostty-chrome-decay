// Vibrant Color CRT + Ambient ASCII Art shader for Ghostty (Chroma-ASCII)
// Preserves all session ANSI / true-color palettes while boosting phosphor vibrancy.
// Effects: full-color phosphor bloom & ghost trail, aperture grille RGB triad,
//          subtle curvature, scanlines, flicker, vignette, and a procedural 5x5
//          ambient ASCII backdrop that yields automatically to terminal text.
// Tune constants in TUNING block to taste.

// ─── TUNING ──────────────────────────────────────────
// CRT geometry & texture
#define CURVATURE           0.0015  // subtle barrel distortion (kept gentle so 1px UI lines stay solid)
#define SCANLINE_STRENGTH   0.11    // 0..1 — subtle CRT texture without obscuring small text
#define SCANLINE_COUNT      1.0     // multiplier on res.y
#define APERTURE_STRENGTH   0.04    // Trinitron-style RGB phosphor triad (0 = off)
#define FLICKER_STRENGTH    0.012   // subtle AC-line hum
#define NOISE_STRENGTH      0.010   // fine chromatic grain
#define VIGNETTE_STRENGTH   0.08    // edge darkening

// Color & phosphor glow (session colors preserved)
#define VIBRANCY            0.35    // perceptual saturation boost (0 = untouched)
#define BLOOM_STRENGTH      0.26    // smooth per-color phosphor glow intensity
#define BLOOM_RADIUS        1.8     // glow spread in pixels
#define BLOOM_THRESHOLD     0.36    // high luminance floor so dark/gray UI panels never haze
#define BLOOM_SATURATION    1.25    // extra chroma punch in glow halos
#define GHOST_STRENGTH      0.08    // subtle horizontal phosphor persistence trail
#define GHOST_OFFSET        0.0010  // trail offset in UV space
#define TEXT_BRIGHTNESS     1.15    // extra lift for bright text glyphs only
#define RULE_BOOST          1.45    // solidifies dim 1px UI dividers & box-drawing borders
#define BRIGHTNESS          1.08    // overall output gain before soft rolloff

// Ambient procedural ASCII art backdrop
#define ASCII_TINT          vec3(0.84, 0.89, 0.98) // subtle silver/white-ish single shade
#define ASCII_OPACITY       0.14    // backdrop glyph intensity (0 = off)
#define ASCII_CELL_W        14.0    // glyph cell width in pixels
#define ASCII_CELL_H        22.0    // glyph cell height in pixels
#define ASCII_SPEED         0.26    // drift speed of the wave field
#define ASCII_DENSITY       0.34    // wave threshold (lower = more glyphs)
#define ASCII_CENTER_FADE   0.50    // 0 = uniform, 1 = stronger near edges, quieter center
#define ASCII_BG_THRESHOLD  0.11    // max RGB channel below which a region counts as empty bg
#define ASCII_FRAME_STRENGTH 0.18   // subtle box-drawing corner brackets (0 = off)
// ─────────────────────────────────────────────────────

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

vec2 curveUV(vec2 uv) {
    uv = uv * 2.0 - 1.0;
    vec2 offset = uv.yx * uv.yx * CURVATURE;
    uv += uv * offset;
    return uv * 0.5 + 0.5;
}

// 5x5 Gaussian blur used both for per-color phosphor bloom and text-presence masking
vec3 sampleBloom(vec2 uv, vec2 px) {
    vec3 sum = vec3(0.0);
    float total = 0.0;
    for (float x = -2.0; x <= 2.0; x += 1.0) {
        for (float y = -2.0; y <= 2.0; y += 1.0) {
            vec2 off = vec2(x, y) * px * BLOOM_RADIUS;
            float w = exp(-(x * x + y * y) * 0.25);
            sum += texture(iChannel0, uv + off).rgb * w;
            total += w;
        }
    }
    return sum / total;
}

// Pack a 5x5 monochrome bitmap glyph into two exact floats (15 bits + 10 bits).
// Rows r0..r4 go top-to-bottom; bits 1,2,4,8,16 go left-to-right.
vec2 packGlyph(float r0, float r1, float r2, float r3, float r4) {
    return vec2(r0 + r1 * 32.0 + r2 * 1024.0, r3 + r4 * 32.0);
}

// Sample a packed 5x5 glyph at normalized cell coordinates cellUV (bottom-left origin)
float sampleGlyph(vec2 g, vec2 cellUV) {
    // Inner margin so glyphs breathe like crisp monospace characters
    if (cellUV.x < 0.15 || cellUV.x > 0.85 || cellUV.y < 0.18 || cellUV.y > 0.82) {
        return 0.0;
    }
    vec2 guv = vec2((cellUV.x - 0.15) / 0.70, (cellUV.y - 0.18) / 0.64);
    float cx = clamp(floor(guv.x * 5.0), 0.0, 4.0);
    float cy = clamp(floor((1.0 - guv.y) * 5.0), 0.0, 4.0);

    float rowVal;
    if (cy < 0.5)      rowVal = mod(g.x, 32.0);
    else if (cy < 1.5) rowVal = mod(floor((g.x + 0.5) / 32.0), 32.0);
    else if (cy < 2.5) rowVal = floor((g.x + 0.5) / 1024.0);
    else if (cy < 3.5) rowVal = mod(g.y, 32.0);
    else               rowVal = floor((g.y + 0.5) / 32.0);

    return mod(floor((rowVal + 0.5) / exp2(cx)), 2.0);
}

// Select an ASCII glyph along a density ramp inspired by chrome-decay (.:-~+/\x▒#)
vec2 rampGlyph(float density, float slopeSign) {
    if (density < 0.12) return packGlyph(0.0,  0.0,  4.0,  0.0,  0.0);  // .
    if (density < 0.24) return packGlyph(0.0,  4.0,  0.0,  4.0,  0.0);  // :
    if (density < 0.36) return packGlyph(0.0,  0.0, 14.0,  0.0,  0.0);  // -
    if (density < 0.48) return packGlyph(0.0,  2.0, 21.0,  8.0,  0.0);  // ~
    if (density < 0.60) return packGlyph(0.0,  4.0, 14.0,  4.0,  0.0);  // +
    if (density < 0.72) {
        return (slopeSign >= 0.0)
            ? packGlyph(16.0, 8.0, 4.0, 2.0, 1.0)                       // slash
            : packGlyph(1.0,  2.0, 4.0, 8.0, 16.0);                     // backslash
    }
    if (density < 0.82) return packGlyph(17.0, 10.0, 4.0, 10.0, 17.0);  // x
    if (density < 0.91) return packGlyph(21.0, 10.0, 21.0, 10.0, 21.0); // ▒
    return packGlyph(4.0, 10.0, 17.0, 10.0, 4.0);                       // ◇
}

// Compute the ambient ASCII art layer (wave terrain + subtle corner frame)
vec3 renderAsciiBackdrop(vec2 cuv) {
    vec2 cellSize = vec2(ASCII_CELL_W, ASCII_CELL_H);
    vec2 pxPos = cuv * iResolution.xy;
    vec2 cellCoord = floor(pxPos / cellSize);
    vec2 cellUV = fract(pxPos / cellSize);
    vec2 gridDims = max(floor(iResolution.xy / cellSize), vec2(1.0));
    vec2 gridUV = (cellCoord + 0.5) / gridDims;

    float t = iTime * ASCII_SPEED;
    vec2 p = gridUV * 2.0 - 1.0;
    p.x *= iResolution.x / iResolution.y;

    // Multi-wave interference field with topographic contour ridges
    float w1 = sin(p.x * 2.3 + t * 0.85 + sin(p.y * 1.7 - t * 0.45) * 1.1);
    float w2 = cos(p.y * 2.8 - t * 0.65 + cos(p.x * 2.0 + t * 0.55) * 0.9);
    float w3 = sin((p.x * 1.4 - p.y * 1.6) + t * 0.40);
    float field = (w1 * 0.42 + w2 * 0.36 + w3 * 0.22) * 0.5 + 0.5;

    // Soft contour banding creates sweeping ASCII bands separated by calm space
    float contour = 1.0 - abs(fract(field * 2.8) - 0.5) * 2.0;
    float energy = mix(field, field * 0.65 + contour * 0.35, 0.55);

    // Subtle per-cell shimmer pulse (chrome-decay glint)
    float cellSeed = hash(cellCoord + floor(t * 2.0) * 0.13);
    float shimmer = smoothstep(0.96, 1.0, cellSeed) * 0.22;

    float glyphLevel = clamp((energy - ASCII_DENSITY) / max(1.0 - ASCII_DENSITY, 0.01) + shimmer, 0.0, 1.0);

    // Gently favor the outer margins so the typing center stays serene
    vec2 centered = gridUV * 2.0 - 1.0;
    float radial = clamp(length(centered) * 0.78, 0.0, 1.0);
    float edgeBias = mix(1.0 - ASCII_CENTER_FADE, 1.0, smoothstep(0.15, 0.95, radial));

    vec3 outColor = vec3(0.0);

    if (glyphLevel > 0.0 && ASCII_OPACITY > 0.0) {
        vec2 g = rampGlyph(glyphLevel, w1 - w2);
        float pxBit = sampleGlyph(g, cellUV);
        outColor += ASCII_TINT * pxBit * (0.45 + 0.55 * glyphLevel) * edgeBias * ASCII_OPACITY;
    }

    // Subtle ASCII box-drawing corner brackets near the CRT bezel (┌ ┐ └ ┘ ─ │)
    if (ASCII_FRAME_STRENGTH > 0.0) {
        float col = cellCoord.x;
        float row = cellCoord.y;
        float maxCol = gridDims.x - 1.0;
        float maxRow = gridDims.y - 1.0;

        float distL = col - 1.0;
        float distR = (maxCol - 1.0) - col;
        float distB = row - 1.0;
        float distT = (maxRow - 1.0) - row;

        float onLeft   = step(abs(distL), 0.1);
        float onRight  = step(abs(distR), 0.1);
        float onBottom = step(abs(distB), 0.1);
        float onTop    = step(abs(distT), 0.1);

        float armLen = 5.0;
        float nearH = step(min(abs(distL), abs(distR)), armLen) * step(0.0, distL) * step(0.0, distR);
        float nearV = step(min(abs(distB), abs(distT)), armLen - 1.0) * step(0.0, distB) * step(0.0, distT);

        vec2 fg = vec2(-1.0);
        if (onTop > 0.5 && onLeft > 0.5)        fg = packGlyph(0.0, 0.0, 28.0, 4.0, 4.0); // ┌
        else if (onTop > 0.5 && onRight > 0.5)  fg = packGlyph(0.0, 0.0,  7.0, 4.0, 4.0); // ┐
        else if (onBottom > 0.5 && onLeft > 0.5)  fg = packGlyph(4.0, 4.0, 28.0, 0.0, 0.0); // └
        else if (onBottom > 0.5 && onRight > 0.5) fg = packGlyph(4.0, 4.0,  7.0, 0.0, 0.0); // ┘
        else if ((onTop > 0.5 || onBottom > 0.5) && nearH > 0.5) {
            fg = packGlyph(0.0, 0.0, 31.0, 0.0, 0.0); // ─
        } else if ((onLeft > 0.5 || onRight > 0.5) && nearV > 0.5) {
            fg = packGlyph(4.0, 4.0, 4.0, 4.0, 4.0);  // │
        }

        if (fg.x >= 0.0) {
            float fBit = sampleGlyph(fg, cellUV);
            outColor = max(outColor, ASCII_TINT * fBit * ASCII_FRAME_STRENGTH);
        }
    }

    return outColor;
}

// Perceptual vibrance: enriches muted hues while protecting neutrals and bright peaks
vec3 applyVibrancy(vec3 col, float amount) {
    float lum = dot(col, vec3(0.2126, 0.7152, 0.0722));
    float hi = max(col.r, max(col.g, col.b));
    float lo = min(col.r, min(col.g, col.b));
    float sat = hi - lo;
    float boost = 1.0 + amount * (1.0 - sat * 0.5);
    return max(mix(vec3(lum), col, boost), 0.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec2 cuv = curveUV(uv);

    // Off-screen bezel mask after curvature
    if (cuv.x < 0.0 || cuv.x > 1.0 || cuv.y < 0.0 || cuv.y > 1.0) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }

    vec2 px = 1.0 / iResolution.xy;

    // Base terminal sample — full session RGB preserved
    vec3 base = texture(iChannel0, cuv).rgb;

    // Neighborhood bloom sample (reused for foreground text-presence mask)
    vec3 bloomRaw = sampleBloom(cuv, px);

    // Full-color phosphor ghost — horizontal persistence trail
    vec3 ghost = vec3(0.0);
    ghost += texture(iChannel0, cuv - vec2(GHOST_OFFSET * 1.0, 0.0)).rgb * 0.5;
    ghost += texture(iChannel0, cuv - vec2(GHOST_OFFSET * 2.0, 0.0)).rgb * 0.3;
    ghost += texture(iChannel0, cuv - vec2(GHOST_OFFSET * 3.0, 0.0)).rgb * 0.2;
    vec3 color = max(base, ghost * GHOST_STRENGTH);

    // Hue-preserving per-color phosphor bloom
    float bLum = dot(bloomRaw, vec3(0.2126, 0.7152, 0.0722));
    float bExcess = max(bLum - BLOOM_THRESHOLD, 0.0) / max(bLum, 0.0001);
    vec3 bloom = bloomRaw * bExcess;
    float bloomL = dot(bloom, vec3(0.2126, 0.7152, 0.0722));
    bloom = max(mix(vec3(bloomL), bloom, BLOOM_SATURATION), 0.0);
    color += bloom * BLOOM_STRENGTH;

    // Vibrancy boost (session hues preserved, made richer and more alive)
    color = applyVibrancy(color, VIBRANCY);

    // Detect thin high-contrast strokes (text & 1px UI divider/box rules) vs flat panels
    float basePeak = max(base.r, max(base.g, base.b));
    float nearPeak = max(bloomRaw.r, max(bloomRaw.g, bloomRaw.b));
    float strokeEdge = smoothstep(0.02, 0.10, basePeak - nearPeak);

    // Solidify dim UI divider / box-drawing rules without lifting flat panel backgrounds
    float dimRuleMask = strokeEdge * (1.0 - smoothstep(0.45, 0.72, basePeak));
    color *= mix(1.0, RULE_BOOST, dimRuleMask);

    // Lift bright text glyphs only (mid-dark UI modal backgrounds stay deep & clean)
    float glyphLift = smoothstep(0.28, 0.55, basePeak);
    color *= mix(1.0, TEXT_BRIGHTNESS, glyphLift);

    // Ambient ASCII backdrop — strictly masked to empty dark canvas (excludes UI panels & text)
    float textPresence = max(basePeak, nearPeak);
    float bgMask = 1.0 - smoothstep(ASCII_BG_THRESHOLD, ASCII_BG_THRESHOLD + 0.08, textPresence);

    if (bgMask > 0.001) {
        color += renderAsciiBackdrop(cuv) * bgMask;
    }

    // Horizontal scanlines — attenuated on thin strokes so 1px UI rules stay solid
    float scan = sin(cuv.y * iResolution.y * SCANLINE_COUNT * 3.14159) * 0.5 + 0.5;
    float scanDepth = SCANLINE_STRENGTH * (1.0 - strokeEdge * 0.75);
    color *= 1.0 - scanDepth * (1.0 - scan);

    // Aperture grille (Trinitron-style balanced RGB phosphor triad — zero hue bias)
    float vstripe = mod(fragCoord.x, 3.0);
    float s = APERTURE_STRENGTH;
    if (vstripe < 1.0)      color *= vec3(1.0 + s, 1.0 - s * 0.5, 1.0 - s * 0.5);
    else if (vstripe < 2.0) color *= vec3(1.0 - s * 0.5, 1.0 + s, 1.0 - s * 0.5);
    else                    color *= vec3(1.0 - s * 0.5, 1.0 - s * 0.5, 1.0 + s);

    // Subtle CRT mains hum flicker
    float fast = FLICKER_STRENGTH * (hash(vec2(iTime * 55.0, 1.0)) - 0.5);
    float hum  = (FLICKER_STRENGTH * 0.55) * sin(iTime * 60.0);
    color *= 1.0 + fast + hum;

    // Fine phosphor grain
    float n = hash(fragCoord.xy + iTime * 60.0) - 0.5;
    color += n * NOISE_STRENGTH;

    // Vignette
    vec2 vig = cuv * (1.0 - cuv.yx);
    float vmask = pow(max(vig.x * vig.y * 15.0, 0.0001), VIGNETTE_STRENGTH);
    color *= vmask;

    // Brightness + hue-preserving soft highlight rolloff
    color = max(color * BRIGHTNESS, 0.0);
    float peak = max(color.r, max(color.g, color.b));
    color *= 1.0 / (1.0 + peak * 0.08);

    fragColor = vec4(color, 1.0);
}
