// LoDE wallpapers, drawn from code. Build: gcc -O3 -march=native -ffast-math -o wallpapers wallpapers.c -lm
// Run: ./wallpapers <aurora|peaks|tide|silk|forest|orbit> > out.ppm      (3840 x 2400)
#include <math.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#ifndef W
#define W 3840
#define H 2400
#endif
typedef struct { float r, g, b; } col;
static col img[H][W];

static float clampf(float x, float a, float b) { return x < a ? a : x > b ? b : x; }
static float smooth(float a, float b, float x) { float t = clampf((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
static float mixf(float a, float b, float t) { return a + (b - a) * t; }
static col mixc(col a, col b, float t) { return (col){mixf(a.r, b.r, t), mixf(a.g, b.g, t), mixf(a.b, b.b, t)}; }
static col addc(col a, col b, float k) { return (col){a.r + b.r * k, a.g + b.g * k, a.b + b.b * k}; }
static col hex(uint32_t h) { return (col){((h >> 16) & 255) / 255.f, ((h >> 8) & 255) / 255.f, (h & 255) / 255.f}; }

// ---------- noise
static uint32_t hash2(int x, int y, uint32_t s) {
    uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + s * 2246822519u;
    h = (h ^ (h >> 13)) * 1274126177u;
    return h ^ (h >> 16);
}
static float rnd2(int x, int y, uint32_t s) { return (hash2(x, y, s) & 0xffffff) / 16777215.f; }
static float grad(int ix, int iy, float fx, float fy, uint32_t s) {
    float a = rnd2(ix, iy, s) * 6.2831853f;
    return cosf(a) * fx + sinf(a) * fy;
}
static float noise(float x, float y, uint32_t s) {   // gradient noise, about -0.7..0.7
    int ix = (int)floorf(x), iy = (int)floorf(y);
    float fx = x - ix, fy = y - iy;
    float ux = fx * fx * fx * (fx * (fx * 6 - 15) + 10), uy = fy * fy * fy * (fy * (fy * 6 - 15) + 10);
    float a = grad(ix, iy, fx, fy, s), b = grad(ix + 1, iy, fx - 1, fy, s);
    float c = grad(ix, iy + 1, fx, fy - 1, s), d = grad(ix + 1, iy + 1, fx - 1, fy - 1, s);
    return mixf(mixf(a, b, ux), mixf(c, d, ux), uy);
}
static float fbm(float x, float y, int oct, uint32_t s) {
    float v = 0, a = 0.5f;
    for (int i = 0; i < oct; i++) { v += a * noise(x, y, s + i * 17); x = x * 2.03f + 1.7f; y = y * 2.03f - 3.1f; a *= 0.5f; }
    return v;
}
static float ridged(float x, float y, int oct, uint32_t s) {
    float v = 0, a = 0.5f, w = 1;
    for (int i = 0; i < oct; i++) {
        float n = 1 - fabsf(noise(x, y, s + i * 31) * 1.4f);
        n *= n * w; w = clampf(n * 1.6f, 0, 1);
        v += a * n; x = x * 2.1f + 5.3f; y = y * 2.1f; a *= 0.5f;
    }
    return v;
}

// a heightline across the screen, for mountains and hills: returns its y in pixels
static float ridge_y(float x, float base, float amp, float scale, uint32_t s, int sharp) {
    float u = x / W * scale;
    float h = sharp ? ridged(u, 0.37f * s, 6, s) : fbm(u, 0.53f * s, 6, s) + 0.5f;
    return base - h * amp;
}
// stars: small sharp points with a soft glow, more of them higher up
static float stars(int x, int y, uint32_t s, float density) {
    float v = 0;
    int cx = x / 24, cy = y / 24;
    for (int dy = -1; dy <= 1; dy++)
        for (int dx = -1; dx <= 1; dx++) {
            int gx = cx + dx, gy = cy + dy;
            if (rnd2(gx, gy, s) > density) continue;
            float sx = (gx + rnd2(gx, gy, s + 1)) * 24, sy = (gy + rnd2(gx, gy, s + 2)) * 24;
            float b = powf(rnd2(gx, gy, s + 3), 3.f) * 1.1f + 0.08f, r = 0.9f + b * 1.6f;
            float d2 = (x - sx) * (x - sx) + (y - sy) * (y - sy);
            v += b * (expf(-d2 / (r * r)) + 0.12f * expf(-d2 / (r * r * 16)));
        }
    return v;
}
static float grain(int x, int y) { return (rnd2(x, y, 999) - 0.5f) / 255.f * 3.f; }

// ---------- scenes
static void aurora(void) {
    for (int y = 0; y < H; y++)
        for (int x = 0; x < W; x++) {
            float horizon = H * 0.74f;
            int under = y > horizon;
            float yy = under ? 2 * horizon - y + 14 * noise(x * 0.004f, y * 0.06f, 5) : y;   // the lake mirrors the sky
            float t = clampf(yy / horizon, 0, 1);
            col c = mixc(hex(0x05070f), hex(0x0b1a2a), t);
            c = addc(c, (col){0.6f, 0.75f, 1}, stars(x, (int)yy, 7, 0.16f) * (1 - t * 0.6f) * (under ? 0.35f : 1));
            // two curtains of light
            for (int k = 0; k < 2; k++) {
                float base = H * (0.42f + 0.1f * k) + fbm(x * 0.00045f + k * 3, k, 4, 40 + k) * H * 0.32f;
                float d = base - yy;                 // above the curtain's foot
                float foot = d < 0 ? expf(-d * d / (2 * 18.f * 18.f)) : 1;
                float up = d > 0 ? expf(-d / (H * (0.10f + 0.05f * k))) : 1;
                float rays = 0.55f + 0.45f * (0.5f + fbm(x * 0.012f + k * 9, yy * 0.0006f, 4, 60 + k));
                float fade = smooth(0.05f, 0.35f, 0.5f + fbm(x * 0.0007f, k * 2.f, 3, 80 + k));
                float i = foot * up * rays * fade * (k ? 0.75f : 1);
                col green = hex(0x39f5a2), violet = hex(0x7b5cff);
                col a = mixc(green, violet, clampf(d / (H * 0.22f), 0, 1));
                c = addc(c, a, i * 0.85f);
            }
            if (under) c = mixc(c, hex(0x05080e), 0.45f);
            // mountains in front
            float m1 = ridge_y(x, H * 0.745f, H * 0.21f, 3.2f, 11, 1);
            float m2 = ridge_y(x, H * 0.75f, H * 0.08f, 6.f, 12, 1);
            float cov1 = clampf(y - m1 + 0.5f, 0, 1) * (y < horizon + 2 ? 1 : 0);
            float cov2 = clampf(y - m2 + 0.5f, 0, 1) * (y < horizon + 2 ? 1 : 0);
            c = mixc(c, mixc(hex(0x070c16), hex(0x04070c), smooth(m1, m1 + H * 0.1f, y)), cov1);
            c = mixc(c, hex(0x010204), cov2);
            // the mountains' reflection
            if (under) {
                float ry = 2 * horizon - y;
                float r1 = clampf(ry - m1 + 0.5f, 0, 1), r2 = clampf(ry - m2 + 0.5f, 0, 1);
                c = mixc(c, hex(0x070c14), r1 * 0.85f);
                c = mixc(c, hex(0x03050a), r2 * 0.9f);
            }
            img[y][x] = c;
        }
}

static void peaks(void) {
    col sky_top = hex(0x5d7fae), sky_low = hex(0xf0cfb4), sun = hex(0xfff1dc);
    float sx = W * 0.64f, sy = H * 0.36f;
    for (int y = 0; y < H; y++)
        for (int x = 0; x < W; x++) {
            float t = (float)y / (H * 0.62f);
            col c = mixc(sky_top, sky_low, smooth(0, 1, t));
            float d = hypotf(x - sx, y - sy);
            c = addc(c, sun, expf(-d / 380.f) * 0.55f + expf(-d * d / (2 * 95.f * 95.f)) * 0.9f);
            // six ridges, far to near, each a little darker, with mist between them
            col far = hex(0xb7c4d8), nearc = hex(0x1c2738);
            for (int k = 0; k < 6; k++) {
                float f = k / 5.f;
                float base = H * (0.50f + 0.085f * k), amp = H * (0.26f - 0.03f * k);
                float ry = ridge_y(x, base, amp, 1.6f + k * 0.9f, 100 + k, 1);
                float cov = clampf(y - ry + 0.5f, 0, 1);
                if (cov <= 0) continue;
                col lc = mixc(far, nearc, powf(f, 0.8f));
                // rock and snow texture that runs across the slope (not straight down), lighter near the top
                float tex = ridged(x * 0.0022f + y * 0.0011f, y * 0.0045f, 4, 150 + k);
                lc = addc(lc, sun, (tex - 0.45f) * 0.22f * (1 - f * 0.7f));
                if (k < 3) lc = mixc(lc, hex(0xf2f5fb), smooth(H * 0.05f, 0, y - ry) * smooth(0.35f, 0.75f, tex) * (0.75f - 0.2f * k));
                // mist rising from the valley below each ridge
                float mist = smooth(base - amp * 0.2f, base + H * 0.08f, y) * (0.55f - 0.07f * k);
                lc = mixc(lc, mixc(sky_low, far, 0.5f), mist * (0.6f + 0.4f * (0.5f + fbm(x * 0.0015f, y * 0.004f, 4, 200 + k))));
                c = mixc(c, lc, cov);
            }
            img[y][x] = c;
        }
}

static void tide(void) {
    float horizon = H * 0.58f, mx = W * 0.5f, my = H * 0.27f, mr = 120;
    for (int y = 0; y < H; y++)
        for (int x = 0; x < W; x++) {
            col c;
            if (y < horizon) {
                float t = y / horizon;
                c = mixc(hex(0x070a12), hex(0x24324a), powf(t, 1.6f));
                c = addc(c, (col){0.75f, 0.8f, 1}, stars(x, y, 21, 0.12f) * (1 - t));
                float d = hypotf(x - mx, y - my);
                float disc = clampf(mr - d + 0.5f, 0, 1);
                float crater = 0.88f + 0.12f * fbm(x * 0.02f, y * 0.02f, 4, 22);
                c = addc(c, hex(0xdfe6f2), expf(-d / 260.f) * 0.35f + expf(-d / 900.f) * 0.12f);
                c = mixc(c, (col){0.93f * crater, 0.94f * crater, 0.97f * crater}, disc);
                // a few soft clouds across the moon's light
                float cl = smooth(0.08f, 0.35f, fbm(x * 0.0006f, y * 0.0026f, 6, 23)) * smooth(horizon, horizon * 0.3f, y);
                c = mixc(c, mixc(hex(0x18202f), hex(0x8a97ad), expf(-d / 700.f)), cl * 0.7f);
            } else {
                float dz = (y - horizon) / (H - horizon);              // 0 at the horizon, 1 near us
                float wx = x * (0.0035f / (0.08f + dz)), wy = y * 0.045f / (0.05f + dz * 0.9f);
                float wave = fbm(wx * 0.25f, wy, 5, 30);
                c = mixc(hex(0x1a2538), hex(0x03060c), powf(dz, 0.5f));
                c = addc(c, hex(0x2c3b55), wave * 0.25f);
                // the moon's path: sparkles on the waves under the moon
                float spread = 70 + dz * 900, off = fabsf(x - mx + wave * 260 * dz);
                float path = expf(-off * off / (2 * spread * spread));
                float glint = powf(clampf(0.5f + fbm(wx, wy * 1.7f, 4, 31) * 1.6f, 0, 1), 6.f);
                c = addc(c, hex(0xe8eefb), path * (0.15f + glint * 1.6f) * (1 - dz * 0.35f));
                c = addc(c, hex(0x9fb0cc), expf(-(y - horizon) / 6.f) * 0.25f);  // haze on the horizon
            }
            img[y][x] = c;
        }
}

static float silk_h(float u, float v) {
    float qx = fbm(u * 0.7f, v * 0.7f, 3, 50), qy = fbm(u * 0.7f + 5.2f, v * 0.7f + 1.3f, 3, 51);
    return sinf((u * 1.25f + v * 0.55f + qx * 1.1f + qy * 0.6f) * 6.2831853f * 1.15f);
}
static void silk(void) {
    // folds of black satin: a gently warped wave, lit from the top left
    for (int y = 0; y < H; y++)
        for (int x = 0; x < W; x++) {
            float u = x / (float)H, v = y / (float)H, e = 1.5f / H;
            float h = silk_h(u, v), hx = silk_h(u + e, v), hy = silk_h(u, v + e);
            float k = 0.045f / (e * 60);
            float nx = (h - hx) * k * 60, ny = (h - hy) * k * 60, nz = 1;
            float len = sqrtf(nx * nx + ny * ny + nz * nz);
            nx /= len; ny /= len; nz /= len;
            float lx = -0.5f, ly = -0.55f, lz = 0.67f;
            float diff = clampf(nx * lx + ny * ly + nz * lz, 0, 1);
            // specular: half vector between light and viewer (straight on)
            float hxv = lx, hyv = ly, hzv = lz + 1; float hl = sqrtf(hxv * hxv + hyv * hyv + hzv * hzv);
            float spec = powf(clampf((nx * hxv + ny * hyv + nz * hzv) / hl, 0, 1), 40.f);
            float g = 0.02f + 0.30f * powf(diff, 3.f) + 0.75f * spec;
            float vig = 1 - 0.5f * powf(hypotf(u - W / (2.f * H), v - 0.5f) / 1.0f, 2.f);
            g *= clampf(vig, 0.2f, 1);
            img[y][x] = (col){g, g, g * 1.03f};
        }
}

static void forest(void) {
    col fog = hex(0xc9d3d2), top = hex(0x8fa3a6);
    for (int y = 0; y < H; y++)
        for (int x = 0; x < W; x++) {
            col c = mixc(top, fog, smooth(0, H * 0.6f, y));
            float sd = hypotf(x - W * 0.3f, y - H * 0.22f);
            c = addc(c, hex(0xfff6e0), expf(-sd / 600.f) * 0.25f);
            // five rows of pine trees, far ones pale in the fog
            for (int k = 0; k < 5; k++) {
                float f = k / 4.f;
                float ground = H * (0.5f + 0.11f * k) + fbm(x * 0.0006f, k * 1.3f, 4, 300 + k) * H * 0.12f;
                float spacing = 34 + 22 * k, cell = floorf(x / spacing);
                float best = 1e9;                     // how far below the nearest tree outline this pixel is (negative: inside)
                for (int j = -3; j <= 3; j++) {
                    float cx = (cell + j + 0.5f + (rnd2((int)(cell + j), k, 400) - 0.5f) * 0.8f) * spacing;
                    float th = (0.08f + 0.12f * rnd2((int)(cell + j), k, 401)) * H * (0.6f + 0.6f * f);
                    float gy = H * (0.5f + 0.11f * k) + fbm(cx * 0.0006f, k * 1.3f, 4, 300 + k) * H * 0.12f;
                    float tip = gy - th, hw = th * 0.2f;
                    float dx = fabsf(x - cx);
                    // the outline: a narrow cone with layered branches
                    float h = clampf((y - tip) / th, 0, 1);
                    float tiers = 0.6f + 0.4f * fabsf(sinf(h * 9.f * 3.14159f * 0.5f + rnd2((int)(cell + j), k, 402) * 3));
                    float half = hw * h * tiers + 1.5f;
                    float inside = (y >= tip && y <= gy + 400) ? dx - half : 1e9;
                    if (inside < best) best = inside;
                }
                float cov = clampf(0.5f - best, 0, 1);
                float gcov = clampf(y - ground + 0.5f, 0, 1);
                cov = fmaxf(cov, gcov);
                col tc = mixc(hex(0xa9b8b8), hex(0x14201f), powf(f, 0.9f));
                tc = mixc(tc, fog, smooth(ground - H * 0.1f, ground + H * 0.08f, y) * (0.5f - 0.1f * k));   // fog at their feet
                c = mixc(c, tc, cov);
            }
            img[y][x] = c;
        }
}

static void orbit(void) {
    float cx = W * 0.5f, cy = H * 2.15f, R = H * 1.6f;   // a huge planet, only its top showing
    for (int y = 0; y < H; y++)
        for (int x = 0; x < W; x++) {
            col c = mixc(hex(0x020308), hex(0x070b18), (float)y / H);
            c = addc(c, (col){0.8f, 0.85f, 1}, stars(x, y, 61, 0.14f));
            c = addc(c, hex(0x2a3a6a), smooth(0.25f, 0.9f, 0.5f + fbm(x * 0.0004f, y * 0.0007f, 5, 62)) * 0.12f);   // faint dust
            float d = hypotf(x - cx, y - cy) - R;
            // atmosphere glow along the edge, brighter on the lit side
            float lit = clampf(0.5f + (x - cx) / W * 0.9f, 0.15f, 1);
            c = addc(c, hex(0x6fa8ff), expf(-fabsf(d) / 60.f) * 0.9f * lit + (d > 0 ? expf(-d / 260.f) * 0.25f * lit : 0));
            if (d < 0) {
                float depth = -d;
                float ny = clampf(depth / 900.f, 0, 1);
                col ground = mixc(hex(0x1b2a44), hex(0x05070d), smooth(0, 1, ny));
                float bands = 0.5f + fbm(x * 0.0008f, depth * 0.004f, 6, 63);
                ground = addc(ground, hex(0x34507a), (bands - 0.5f) * 0.25f * (1 - ny));
                col rim = hex(0xbfdcff);
                ground = addc(ground, rim, expf(-depth / 10.f) * 0.9f * lit);
                c = mixc(c, ground, clampf(0.5f - d, 0, 1));
            }
            img[y][x] = c;
        }
}

int main(int argc, char** argv) {
    const char* s = argc > 1 ? argv[1] : "aurora";
    if (!strcmp(s, "aurora")) aurora();
    else if (!strcmp(s, "peaks")) peaks();
    else if (!strcmp(s, "tide")) tide();
    else if (!strcmp(s, "silk")) silk();
    else if (!strcmp(s, "forest")) forest();
    else if (!strcmp(s, "orbit")) orbit();
    else { fprintf(stderr, "unknown wallpaper\n"); return 1; }
    printf("P6\n%d %d\n255\n", W, H);
    static unsigned char row[W * 3];
    for (int y = 0; y < H; y++) {
        for (int x = 0; x < W; x++) {
            col c = img[y][x];
            float gr = grain(x, y);
            row[x * 3] = (unsigned char)(clampf(powf(clampf(c.r, 0, 1), 1.f) + gr, 0, 1) * 255 + 0.5f);
            row[x * 3 + 1] = (unsigned char)(clampf(c.g + gr, 0, 1) * 255 + 0.5f);
            row[x * 3 + 2] = (unsigned char)(clampf(c.b + gr, 0, 1) * 255 + 0.5f);
        }
        fwrite(row, 1, W * 3, stdout);
    }
    return 0;
}
