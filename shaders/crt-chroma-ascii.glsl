// Vibrant Color CRT + Procedural Watercolor Wash Backdrop for Ghostty (Chroma-ASCII)
// Preserves all session ANSI / true-color palettes while boosting phosphor vibrancy.
// Background art ports the sondalab-ui procedural watercolor engine: domain-warped
// wet-on-wet pigment pools, hollowing centers, intermittent capillary drying tide-lines,
// and subtle paper-tooth grain — masked cleanly out around text and UI panels.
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

// Procedural sondalab-style washed watercolor backdrop
// WASH_SCENE:   -1 = rotate randomly through all 4 scenes with smooth crossfade
//                0 = bloom, 1 = canopy, 2 = tide, 3 = mist
// WASH_PALETTE:  0 = silver-mist (single cool white-ish shade family, subtle & neutral)
//                1 = solaris, 2 = botanical, 3 = mineral (sondalab-ui artist triads)
#define WASH_SCENE          -1
#define WASH_PALETTE        3
#define WASH_STRENGTH       0.24    // wash visibility over dark canvas (0 = off)
#define WASH_HOLD_SEC       45.0    // seconds each composition stays before crossfading
#define WASH_FADE_SEC       6.0     // seconds for smooth crossfade between compositions
#define WASH_SPEED          0.018   // slow wet-flow breathing speed (0 = still wash)
#define WASH_GRAIN          0.025   // whisper-subtle monochrome paper-tooth finish
#define WASH_BG_THRESHOLD   0.11    // max RGB channel below which a region counts as empty bg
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

// ── sondalab-ui procedural watercolor noise (art-core.js) ───────────────────

float vnoise(vec2 p, vec2 seed) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    vec2 u = f * f * (3.0 - 2.0 * f);
    float a = hash(i + seed);
    float b = hash(i + vec2(1.0, 0.0) + seed);
    float c = hash(i + vec2(0.0, 1.0) + seed);
    float d = hash(i + vec2(1.0, 1.0) + seed);
    return a + (b - a) * u.x + (c - a) * u.y + (a - b - c + d) * u.x * u.y;
}

float fbm2(vec2 p, vec2 seed) {
    vec2 r = vec2(p.x * 1.62 - p.y * 1.22 + 11.7, p.x * 1.22 + p.y * 1.62 - 7.3);
    return 0.64 * vnoise(p, seed) + 0.36 * vnoise(r, seed);
}

float fbm3(vec2 p, vec2 seed) {
    vec2 r1 = vec2(p.x * 1.62 - p.y * 1.22 + 11.7, p.x * 1.22 + p.y * 1.62 - 7.3);
    vec2 r2 = vec2(r1.x * 1.62 - r1.y * 1.22 - 5.1, r1.x * 1.22 + r1.y * 1.62 + 19.4);
    return 0.54 * vnoise(p, seed) + 0.30 * vnoise(r1, seed) + 0.16 * vnoise(r2, seed);
}

vec3 washColor(int idx) {
    if (WASH_PALETTE == 1) { // solaris
        if (idx == 0) return vec3(0.961, 0.620, 0.176); // #F59E2D
        if (idx == 1) return vec3(0.118, 0.612, 0.659); // #1E9CA8
        return vec3(0.851, 0.337, 0.259);               // #D95642
    }
    if (WASH_PALETTE == 2) { // botanical
        if (idx == 0) return vec3(0.184, 0.561, 0.420); // #2F8F6B
        if (idx == 1) return vec3(0.863, 0.627, 0.196); // #DCA032
        return vec3(0.278, 0.357, 0.659);               // #475BA8
    }
    if (WASH_PALETTE == 3) { // mineral
        if (idx == 0) return vec3(0.290, 0.400, 0.878); // #4A66E0
        if (idx == 1) return vec3(0.839, 0.306, 0.541); // #D64E8A
        return vec3(0.180, 0.659, 0.620);               // #2EA89E
    }
    // Default (0): subtle monochrome silver / cool white-ish tonal family
    if (idx == 0) return vec3(0.84, 0.89, 0.98);
    if (idx == 1) return vec3(0.72, 0.79, 0.92);
    return vec3(0.91, 0.94, 1.00);
}

// Accumulate one domain-warped wet-on-wet pigment pool with capillary tide-line rim
void addWash(
    inout vec3 accCol, inout float accA,
    vec2 p, vec2 wp, float wetFlow,
    vec2 center, vec2 radii, float rot,
    vec3 rgb, float alpha, float edge,
    float wIdx, vec2 wSeed
) {
    vec2 dxy = wp - center;
    float cs = cos(rot), sn = sin(rot);
    vec2 local = vec2(dxy.x * cs + dxy.y * sn, -dxy.x * sn + dxy.y * cs) / radii;
    float dist2 = dot(local, local);
    if (dist2 > 1.85) return;
    float dist = sqrt(dist2);

    // Smooth organic scalloped contour (fluid brush bloom)
    float edgeN = (fbm2(p * 4.6 + vec2(wIdx * 2.3, -wIdx * 1.9), wSeed) - 0.5) * 0.50;
    float d = dist + edgeN;
    if (d > 1.04) return;

    // Translucent watercolor body: hollowing center + smooth wet pooling
    float body = smoothstep(1.02, 0.16, d);
    float hollow = 0.76 + 0.24 * smoothstep(0.08, 0.74, d);
    float pool = 0.72 + 0.42 * vnoise(p * 4.8 + vec2(-wIdx * 1.3, wIdx * 2.7), wSeed + vec2(5.0, 11.0));

    // Delicate intermittent capillary drying tide-line along outer edge
    float rimDelta = (d - 0.84) / 0.10;
    float rimMask = smoothstep(0.26, 0.80, vnoise(p * 2.4 + vec2(wIdx * 1.7, -wIdx * 1.1), wSeed + vec2(23.0, 41.0)));
    float rim = exp(-(rimDelta * rimDelta)) * edge * 0.72 * rimMask * (0.75 + 0.40 * wetFlow);

    float localA = min(1.0, (body * hollow * pool * 0.82 + rim) * alpha * WASH_STRENGTH);
    if (localA <= 0.002) return;

    // Subtle dark-mode edge richness along the drying capillary rim
    vec3 col = clamp(rgb * (1.0 + rim * 0.24), 0.0, 1.0);

    float outA = localA + accA * (1.0 - localA);
    accCol = (col * localA + accCol * accA * (1.0 - localA)) / max(outA, 0.0001);
    accA = outA;
}

// Seeded jitter helper matching sondalab-ui's vary(seed).pick(lo, hi, canon)
float pickSeed(float lo, float hi, float seed, float tag) {
    return mix(lo, hi, hash(vec2(seed, tag)));
}

// Evaluate one of the 4 sondalab-ui watercolor compositions (returns premultiplied vec4)
vec4 evalWatercolorScene(int scene, vec2 p, float slotSeed, float t) {
    vec2 gs = vec2(slotSeed * 19.3 + 13.0, slotSeed * 29.7 + 54.0);
    vec2 drift = vec2(sin(t * 0.7), cos(t * 0.55)) * 0.18;

    float wetFlow = fbm2(p * 4.2 + drift * 0.4, gs);
    float wx = (fbm3(p * 3.2 + drift, gs + vec2(7.0, 13.0)) - 0.5) * 0.28;
    float wy = (fbm3(p * 3.2 + vec2(4.7, -2.9) - drift * 0.8, gs + vec2(19.0, 31.0)) - 0.5) * 0.28;
    vec2 wp = p + vec2(wx, wy);

    vec3 accCol = vec3(0.0);
    float accA = 0.0;
    vec2 baseSeed = vec2(slotSeed * 37.0 + 17.0, slotSeed * 53.0 + 29.0);

    if (scene == 0) { // bloom
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.06, 0.22, slotSeed, 1.1), pickSeed(0.08, 0.28, slotSeed, 1.2)),
            vec2(pickSeed(0.34, 0.48, slotSeed, 1.3), pickSeed(0.38, 0.54, slotSeed, 1.4)),
            pickSeed(-0.45, 0.35, slotSeed, 1.5), washColor(0), 0.78, 0.58, 0.0, baseSeed);
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.76, 0.94, slotSeed, 2.1), pickSeed(0.68, 0.92, slotSeed, 2.2)),
            vec2(pickSeed(0.38, 0.52, slotSeed, 2.3), pickSeed(0.40, 0.54, slotSeed, 2.4)),
            pickSeed(-0.35, 0.45, slotSeed, 2.5), washColor(1), 0.76, 0.60, 1.0, baseSeed + vec2(101.0, 149.0));
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.36, 0.56, slotSeed, 3.1), pickSeed(0.24, 0.48, slotSeed, 3.2)),
            vec2(pickSeed(0.24, 0.36, slotSeed, 3.3), pickSeed(0.26, 0.38, slotSeed, 3.4)),
            pickSeed(-0.60, 0.60, slotSeed, 3.5), washColor(2), 0.54, 0.52, 2.0, baseSeed + vec2(202.0, 298.0));
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.66, 0.88, slotSeed, 4.1), pickSeed(0.06, 0.24, slotSeed, 4.2)),
            vec2(pickSeed(0.22, 0.34, slotSeed, 4.3), pickSeed(0.24, 0.36, slotSeed, 4.4)),
            pickSeed(-0.50, 0.50, slotSeed, 4.5), washColor(0), 0.46, 0.48, 3.0, baseSeed + vec2(303.0, 447.0));
    } else if (scene == 1) { // canopy
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.14, 0.30, slotSeed, 1.1), pickSeed(-0.04, 0.10, slotSeed, 1.2)),
            vec2(pickSeed(0.40, 0.54, slotSeed, 1.3), pickSeed(0.32, 0.46, slotSeed, 1.4)),
            pickSeed(-0.22, 0.18, slotSeed, 1.5), washColor(0), 0.80, 0.58, 0.0, baseSeed);
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.70, 0.88, slotSeed, 2.1), pickSeed(-0.02, 0.12, slotSeed, 2.2)),
            vec2(pickSeed(0.38, 0.52, slotSeed, 2.3), pickSeed(0.32, 0.44, slotSeed, 2.4)),
            pickSeed(-0.18, 0.22, slotSeed, 2.5), washColor(1), 0.78, 0.56, 1.0, baseSeed + vec2(101.0, 149.0));
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.42, 0.58, slotSeed, 3.1), pickSeed(0.08, 0.22, slotSeed, 3.2)),
            vec2(pickSeed(0.28, 0.42, slotSeed, 3.3), pickSeed(0.24, 0.36, slotSeed, 3.4)),
            pickSeed(-0.30, 0.30, slotSeed, 3.5), washColor(2), 0.54, 0.50, 2.0, baseSeed + vec2(202.0, 298.0));
    } else if (scene == 2) { // tide
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.20, 0.38, slotSeed, 1.1), pickSeed(0.80, 0.96, slotSeed, 1.2)),
            vec2(pickSeed(0.50, 0.68, slotSeed, 1.3), pickSeed(0.24, 0.36, slotSeed, 1.4)),
            pickSeed(-0.12, 0.12, slotSeed, 1.5), washColor(1), 0.80, 0.64, 0.0, baseSeed);
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.62, 0.82, slotSeed, 2.1), pickSeed(0.82, 0.98, slotSeed, 2.2)),
            vec2(pickSeed(0.48, 0.66, slotSeed, 2.3), pickSeed(0.22, 0.34, slotSeed, 2.4)),
            pickSeed(-0.12, 0.12, slotSeed, 2.5), washColor(0), 0.76, 0.62, 1.0, baseSeed + vec2(101.0, 149.0));
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.42, 0.58, slotSeed, 3.1), pickSeed(0.64, 0.78, slotSeed, 3.2)),
            vec2(pickSeed(0.38, 0.54, slotSeed, 3.3), pickSeed(0.18, 0.28, slotSeed, 3.4)),
            pickSeed(-0.10, 0.10, slotSeed, 3.5), washColor(2), 0.52, 0.54, 2.0, baseSeed + vec2(202.0, 298.0));
    } else { // mist
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.12, 0.32, slotSeed, 1.1), pickSeed(0.20, 0.46, slotSeed, 1.2)),
            vec2(pickSeed(0.44, 0.62, slotSeed, 1.3), pickSeed(0.42, 0.60, slotSeed, 1.4)),
            pickSeed(-0.40, 0.40, slotSeed, 1.5), washColor(0), 0.56, 0.40, 0.0, baseSeed);
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.68, 0.88, slotSeed, 2.1), pickSeed(0.48, 0.74, slotSeed, 2.2)),
            vec2(pickSeed(0.46, 0.64, slotSeed, 2.3), pickSeed(0.44, 0.62, slotSeed, 2.4)),
            pickSeed(-0.40, 0.40, slotSeed, 2.5), washColor(1), 0.54, 0.40, 1.0, baseSeed + vec2(101.0, 149.0));
        addWash(accCol, accA, p, wp, wetFlow,
            vec2(pickSeed(0.40, 0.60, slotSeed, 3.1), pickSeed(0.56, 0.80, slotSeed, 3.2)),
            vec2(pickSeed(0.36, 0.52, slotSeed, 3.3), pickSeed(0.34, 0.50, slotSeed, 3.4)),
            pickSeed(-0.50, 0.50, slotSeed, 3.5), washColor(2), 0.44, 0.36, 2.0, baseSeed + vec2(202.0, 298.0));
    }

    return vec4(accCol * accA, accA);
}

// Shuffled 4-scene deck per cycle: visits all 4 watercolor scenes in randomized
// order with even starts {0, 2} and odd ends {1, 3} (zero back-to-back repeats).
int sceneForSlot(float slot) {
    float cycle = floor(slot / 4.0);
    float pos = floor(mod(slot, 4.0));
    float start = (hash(vec2(cycle, 13.7)) > 0.5) ? 2.0 : 0.0;
    float dir = (hash(vec2(cycle, 41.3)) > 0.5) ? 1.0 : 3.0;
    float swapMid = step(0.5, hash(vec2(cycle, 83.9)));
    float p = pos;
    if (swapMid > 0.5) {
        if (pos > 0.5 && pos < 1.5) p = 2.0;
        else if (pos > 1.5 && pos < 2.5) p = 1.0;
    }
    return int(mod(start + p * dir, 4.0));
}

// Render the subtle washed watercolor backdrop + whisper paper-tooth grain
vec3 renderWatercolorBackdrop(vec2 cuv, vec2 fragCoord) {
    if (WASH_STRENGTH <= 0.0) return vec3(0.0);

    // Top-down normalized coords matching sondalab-ui (y=0 at top, y=1 at bottom)
    vec2 p = vec2(cuv.x, 1.0 - cuv.y);
    float t = iTime * WASH_SPEED;

    vec4 wash;
    if (WASH_SCENE >= 0) {
        wash = evalWatercolorScene(WASH_SCENE, p, 0.0, t);
    } else {
        float period = max(WASH_HOLD_SEC, 6.0);
        float slot = floor(iTime / period);
        float phase = mod(iTime, period);
        float fadeStart = max(period - WASH_FADE_SEC, 0.0);
        float fade = smoothstep(fadeStart, period, phase);

        vec4 curr = evalWatercolorScene(sceneForSlot(slot), p, slot, t);
        if (fade > 0.001) {
            vec4 nextW = evalWatercolorScene(sceneForSlot(slot + 1.0), p, slot + 1.0, t);
            wash = mix(curr, nextW, fade);
        } else {
            wash = curr;
        }
    }

    // Whisper-subtle monochrome cold-press paper-tooth grain over the wash (renderGrain)
    float grain = (hash(floor(fragCoord * 0.5)) - 0.5) * 2.0;
    vec3 outCol = wash.rgb + vec3(grain * WASH_GRAIN * wash.a);
    return max(outCol, 0.0);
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

    // Washed watercolor backdrop — strictly masked to empty dark canvas (excludes UI panels & text)
    float textPresence = max(basePeak, nearPeak);
    float bgMask = 1.0 - smoothstep(WASH_BG_THRESHOLD, WASH_BG_THRESHOLD + 0.08, textPresence);

    if (bgMask > 0.001) {
        color += renderWatercolorBackdrop(cuv, fragCoord) * bgMask;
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
