// The human body as a signed distance field: anatomical cross-sections along the limbs, muscles and bones blended in.
// Centimetres, Y up, faces +Z, the person's left is +X. Kinds: 0 man, 1 woman, 2 child.
#pragma once
#include <cmath>
#include <algorithm>
#include <vector>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <thread>
#include <atomic>
#include <functional>
using std::max; using std::min;
struct V { float x, y, z; };
static inline V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static inline V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static inline V operator*(V a, float s) { return {a.x * s, a.y * s, a.z * s}; }
static inline V operator*(V a, V b) { return {a.x * b.x, a.y * b.y, a.z * b.z}; }
static inline V operator/(V a, V b) { return {a.x / b.x, a.y / b.y, a.z / b.z}; }
static inline float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static inline V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static inline float len(V a) { return sqrtf(dot(a, a)); }
static inline V norm(V a) { float l = len(a); return l > 1e-9f ? a * (1.0f / l) : V{0, 1, 0}; }
static inline V mix(V a, V b, float t) { return a + (b - a) * t; }
static inline float mix(float a, float b, float t) { return a + (b - a) * t; }
static inline float clamp(float x, float a, float b) { return x < a ? a : x > b ? b : x; }
static inline float sstep(float a, float b, float x) { float t = clamp((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t); }
static inline float smin(float a, float b, float k) { float h = max(k - fabsf(a - b), 0.0f) / k; return min(a, b) - h * h * k * 0.25f; }
static inline float smax(float a, float b, float k) { return -smin(-a, -b, k); }
static inline float sabs(float x, float e) { x = fabsf(x); return x < e ? x * x / (2 * e) + e * 0.5f : x; }      // a soft mirror: no crease on the middle line
static inline float sph(V p, V c, float r) { return len(p - c) - r; }
static inline float ell(V p, V c, V r) { V q = p - c; float k0 = len(q / r), k1 = len(q / (r * r)); return k1 < 1e-6f ? -min(r.x, min(r.y, r.z)) : k0 * (k0 - 1.0f) / k1; }
// round cone from a to b
static inline float cone(V p, V a, V b, float r1, float r2) {
	V ba = b - a, pa = p - a; float l2 = dot(ba, ba), rr = r1 - r2, a2 = l2 - rr * rr, il2 = 1 / l2; if (a2 <= 0) return min(len(p - a) - r1, len(p - b) - r2);
	float y = dot(pa, ba), z = y - l2; V w = pa * l2 - ba * y; float x2 = dot(w, w), y2 = y * y * l2, z2 = z * z * l2, k = (rr > 0 ? 1.0f : rr < 0 ? -1.0f : 0.0f) * rr * rr * x2;
	if ((z > 0 ? 1 : -1) * a2 * z2 > k) return sqrtf(x2 + z2) * il2 - r2;
	if ((y > 0 ? 1 : -1) * a2 * y2 < k) return sqrtf(x2 + y2) * il2 - r1;
	return (sqrtf(x2 * a2 * il2) + y * rr) * il2 - r1; }
static inline V rotx(V p, float a) { float c = cosf(a), s = sinf(a); return {p.x, c * p.y - s * p.z, s * p.y + c * p.z}; }
static inline V roty(V p, float a) { float c = cosf(a), s = sinf(a); return {c * p.x + s * p.z, p.y, -s * p.x + c * p.z}; }
static inline V rotz(V p, float a) { float c = cosf(a), s = sinf(a); return {c * p.x - s * p.y, s * p.x + c * p.y, p.z}; }
static inline float ellr(V p, V c, V r, float ax, float ay, float az) { V q = p - c; q = rotz(roty(rotx(q, -ax), -ay), -az); return ell(q, {0, 0, 0}, r); }

// ---- a limb: stations along an axis, each with four radii (lateral, medial, front, back)
struct St { float t, l, m, f, b; };
struct Tube {
	V a, b, ex, ey, ez; float L; std::vector<St> s; std::vector<St> tan;
	void set(V A, V B, V front, std::vector<St> st, float girth = 1.0f) {
		a = A; b = B; L = len(B - A); ey = norm(B - A); ez = norm(front - ey * dot(front, ey)); ex = cross(ey, ez); if (ex.x < 0) ex = ex * -1.0f;
		s = st; for (auto &q : s) { q.l *= girth; q.m *= girth; q.f *= girth; q.b *= girth; }
		int n = s.size(); tan.resize(n);
		auto sl = [&](int i, float St::*q) { return (s[i + 1].*q - s[i].*q) / (s[i + 1].t - s[i].t); };
		for (float St::*q : {&St::l, &St::m, &St::f, &St::b}) for (int i = 0; i < n; i++) {
			float d; if (i == 0 || i == n - 1) d = 0; else { float u = sl(i - 1, q), v = sl(i, q); d = u * v <= 0 ? 0 : 0.5f * (u + v); float lim = 3 * min(fabsf(u), fabsf(v)); d = clamp(d, -lim, lim); }
			tan[i].*q = d; }
	}
	void at(float t, float *r) const {
		int n = s.size(), i = 0; t = clamp(t, s[0].t, s[n - 1].t); while (i < n - 2 && t > s[i + 1].t) i++;
		float h = s[i + 1].t - s[i].t, u = (t - s[i].t) / h, u2 = u * u, u3 = u2 * u, a0 = 2 * u3 - 3 * u2 + 1, a1 = u3 - 2 * u2 + u, a2 = -2 * u3 + 3 * u2, a3 = u3 - u2; int j = 0;
		for (float St::*q : {&St::l, &St::m, &St::f, &St::b}) r[j++] = a0 * (s[i].*q) + a1 * h * (tan[i].*q) + a2 * (s[i + 1].*q) + a3 * h * (tan[i + 1].*q);
	}
	float d(V p, float ex2 = 2.0f) const {
		V q = p - a; float y = dot(q, ey), t = y / L; float x = dot(q, ex), z = dot(q, ez); float lo = s[0].t * L, hi = s.back().t * L; float over = y < lo ? lo - y : y > hi ? y - hi : 0;
		float r[4]; at(t, r); float rx = x > 0 ? r[0] : r[1], rz = z > 0 ? r[2] : r[3]; float h = sqrtf(x * x + z * z);
		float R; if (h < 1e-4f) R = min(rx, rz); else { float cx = fabsf(x) / h / rx, cz = fabsf(z) / h / rz; R = ex2 == 2.0f ? 1.0f / sqrtf(cx * cx + cz * cz) : powf(powf(cx, ex2) + powf(cz, ex2), -1.0f / ex2); }
		if (over > 0) return sqrtf(over * over + h * h) - R;
		return h - R;
	}
};
enum { P_TORSO, P_NECK, P_HEAD, P_UARM, P_FARM, P_HAND, P_THUMB, P_INDEX, P_REST, P_THIGH, P_SHIN, P_FOOT, P_TOES, P_N };
struct Kind { int id; };
struct Body {
	int kind; float H;                       // height
	V S, E, W;                               // shoulder, elbow, wrist
	V hipj, K, A;                            // hip, knee, ankle
	V hc; float hs;                          // eye level between the ears, size of the head
	V hw, hu, hn; float hsz;                 // hand: along the fingers, towards the thumb, out of the palm
	V mcp[5], pip[5], dip[5], tip[5];
	Tube torso, neck, uarm, farm, thigh, shin; float g_arm, g_leg;
	float fem = 0, chi = 0;
	float ft;                                // foot scale
	V n0, n1;                                // neck base and top
	float nose_w = 1, nose_p = 0, bridge = 0, lip = 1, brow = 0, jaw = 1, cheek = 0, fat = 0, chin = 0;   // the face
	float lobe = 0;                          // stretched ear lobes 0..1
	float shy = 0, shx = 0;                  // shoulder girdle scale helpers
	float ts;                                // torso scale
	V sc(V p) const { return p; }
	void make(int k) {
		kind = k; fem = k == 1; chi = k == 2;
		std::vector<St> T;
		if (k == 0) {
			H = 180; hc = {0, 168.3f, 1.6f}; hs = 1.0f; S = {16.5f, 145.2f, -1.0f}; float ab = 0.42f; E = S + V{sinf(ab), -cosf(ab), -0.02f} * 30.5f; W = E + norm(V{sinf(ab - 0.06f), -cosf(ab - 0.06f), 0.16f}) * 26.5f;
			hipj = {9.0f, 94.0f, 0}; K = {9.3f, 50.0f, 0.6f}; A = {9.6f, 8.0f, -1.6f}; g_arm = 0.97f; g_leg = 0.95f; hsz = 1.0f; ft = 1.0f; ts = 1.0f;
			T = {{81, 9.0, 0, 5.0, 5.0}, {88, 13.8, 0, 8.0, 8.2}, {94, 15.4, 0, 9.2, 8.8}, {100, 14.8, 0, 9.3, 8.0}, {106, 13.9, 0, 9.2, 7.4}, {111, 13.3, 0, 9.0, 7.4}, {118, 13.9, 0, 9.8, 8.4}, {126, 15.0, 0, 11.0, 10.2}, {133, 15.6, 0, 11.2, 11.4}, {140, 15.0, 0, 9.8, 11.6}, {145, 12.6, 0, 7.6, 10.0}, {149, 8.6, 0, 5.2, 7.6}, {153, 5.6, 0, 3.4, 5.4}};
		} else if (k == 1) {
			H = 166; hc = {0, 155.0f, 1.2f}; hs = 0.945f; S = {15.4f, 133.6f, -1.0f}; float ab = 0.42f; E = S + V{sinf(ab), -cosf(ab), -0.02f} * 28.0f; W = E + norm(V{sinf(ab - 0.06f), -cosf(ab - 0.06f), 0.16f}) * 24.0f;
			hipj = {8.6f, 86.5f, 0}; K = {8.2f, 46.0f, 0.5f}; A = {8.4f, 7.4f, -1.5f}; g_arm = 0.84f; g_leg = 0.95f; hsz = 0.90f; ft = 0.91f; ts = 0.92f;
			T = {{74, 9.5, 0, 5.0, 5.0}, {80.5, 14.6, 0, 7.8, 8.2}, {86, 16.8, 0, 9.0, 9.0}, {92, 16.4, 0, 9.4, 8.2}, {98, 14.2, 0, 9.0, 7.0}, {103, 12.6, 0, 8.4, 6.8}, {109, 12.6, 0, 8.8, 7.6}, {116, 13.3, 0, 9.6, 9.2}, {122.5, 13.8, 0, 9.8, 10.2}, {129, 13.2, 0, 8.6, 10.4}, {133.5, 11.2, 0, 6.8, 9.0}, {137, 7.6, 0, 4.6, 6.8}, {141, 4.9, 0, 3.0, 4.8}};
		} else {
			H = 136; hc = {0, 125.4f, 1.2f}; hs = 0.905f; S = {12.4f, 106.6f, -0.8f}; float ab = 0.42f; E = S + V{sinf(ab), -cosf(ab), -0.02f} * 22.6f; W = E + norm(V{sinf(ab - 0.06f), -cosf(ab - 0.06f), 0.16f}) * 19.4f;
			hipj = {6.8f, 68.0f, 0}; K = {7.0f, 36.5f, 0.4f}; A = {7.2f, 6.2f, -1.2f}; g_arm = 0.64f; g_leg = 0.665f; hsz = 0.745f; ft = 0.755f; ts = 0.735f;
			T = {{58.5, 6.4, 0, 3.6, 3.6}, {63.5, 10.0, 0, 6.0, 5.9}, {68, 11.2, 0, 7.0, 6.4}, {72.5, 11.1, 0, 7.4, 5.9}, {77, 10.4, 0, 7.5, 5.4}, {81, 10.1, 0, 7.4, 5.4}, {86, 10.4, 0, 7.6, 6.1}, {92, 11.0, 0, 8.0, 7.2}, {97.5, 11.2, 0, 7.9, 7.9}, {102.5, 10.7, 0, 6.9, 8.0}, {106.5, 9.0, 0, 5.4, 6.9}, {109.5, 6.2, 0, 3.7, 5.3}, {112.5, 4.2, 0, 2.6, 3.8}};
		}
		for (auto &q : T) q.m = q.l;
		torso.set({0, 0, 0}, {0, 1, 0}, {0, 0, 1}, T); torso.L = 1;
		n0 = {0, S.y + 3.5f * ts, -2.9f * ts}; n1 = hc + V{0, -5.5f, -1.5f} * hs; float gn = fem ? 0.80f : chi ? 0.67f : 0.96f;
		neck.set(n0, n1, {0, 0.25f, 1}, {{-0.3, 7.6, 7.6, 4.6, 6.6}, {0.0, 6.4, 6.4, 5.0, 6.2}, {0.25, 5.8, 5.8, 5.3, 6.0}, {0.6, 5.55, 5.55, 5.9, 5.9}, {1.0, 5.7, 5.7, 6.4, 6.4}, {1.3, 5.7, 5.7, 6.0, 6.8}}, gn);
		uarm.set(S, E, {0, 0, 1}, {{-0.02, 4.9, 4.2, 4.5, 4.6}, {0.2, 4.7, 3.7, 4.4, 4.5}, {0.38, 4.05, 3.6, 4.35, 4.3}, {0.55, 3.65, 3.55, 4.3, 4.05}, {0.75, 3.35, 3.4, 3.75, 3.5}, {0.92, 3.45, 3.5, 3.15, 3.1}, {1.0, 3.45, 3.5, 3.1, 3.0}}, g_arm);
		farm.set(E, W, {0, 0, 1}, {{0.0, 3.4, 3.45, 3.1, 2.9}, {0.1, 3.7, 3.5, 3.6, 3.1}, {0.24, 3.85, 3.6, 4.0, 3.35}, {0.42, 3.35, 3.2, 3.7, 3.25}, {0.62, 2.6, 2.55, 3.1, 2.9}, {0.82, 2.05, 2.05, 2.75, 2.65}, {0.95, 1.92, 1.95, 2.75, 2.75}, {1.03, 1.9, 1.95, 2.7, 2.6}}, g_arm);
		float gl = g_leg;
		thigh.set(hipj, K, {0, 0, 1}, {{-0.05, 7.8, 6.6, 7.6, 7.6}, {0.1, 8.5, 7.4, 8.4, 8.2}, {0.25, 8.4, 7.7, 8.9, 8.1}, {0.45, 7.6, 7.0, 8.5, 7.3}, {0.65, 6.5, 6.1, 7.3, 6.2}, {0.82, 5.6, 5.7, 5.9, 5.3}, {0.93, 5.2, 5.5, 5.6, 4.9}, {1.0, 5.1, 5.35, 5.5, 4.7}}, gl);
		shin.set(K, A, {0, 0, 1}, {{0.0, 5.0, 5.2, 5.3, 4.7}, {0.08, 4.95, 5.05, 4.9, 4.9}, {0.18, 4.75, 4.8, 4.4, 5.6}, {0.32, 4.75, 4.85, 4.1, 6.6}, {0.45, 4.35, 4.4, 3.75, 6.0}, {0.6, 3.6, 3.7, 3.35, 4.6}, {0.75, 2.95, 3.05, 3.0, 3.6}, {0.88, 2.75, 2.85, 2.95, 3.5}, {1.0, 3.0, 3.1, 3.3, 4.2}}, gl);
		hand_frame();
	}
	void hand_frame() {
		// palm towards the thigh, thumb to the front, fingers a little bent
		hw = norm(norm(W - E) + V{-0.10f, 0, 0.02f}); hn = norm(V{-1, 0, 0} - hw * dot(V{-1, 0, 0}, hw)); hu = cross(hn, hw); if (hu.z < 0) hu = hu * -1.0f;
		float z = hsz; auto P = [&](float u, float w, float n) { return W + hu * (u * z) + hw * (w * z) + hn * (n * z); };
		// 0 thumb 1 index 2 middle 3 ring 4 little
		float mu[5] = {2.3f, 2.95f, 0.85f, -1.15f, -2.95f}, mw[5] = {2.6f, 9.0f, 9.35f, 8.9f, 8.0f}, sp[5] = {0, 0.075f, 0.01f, -0.055f, -0.13f}, l1[5] = {0, 4.4f, 4.9f, 4.6f, 3.6f}, l2[5] = {0, 2.7f, 3.1f, 2.9f, 2.1f}, l3[5] = {0, 2.2f, 2.4f, 2.4f, 2.0f}, b0[5] = {0, 0.20f, 0.26f, 0.32f, 0.36f};
		for (int i = 1; i < 5; i++) {
			mcp[i] = P(mu[i], mw[i], i == 4 ? 0.25f : 0.0f); float an = b0[i]; V side = hu * sp[i]; auto dir = [&](float a) { return norm(hw * cosf(a) + hn * sinf(a) + side); };
			pip[i] = mcp[i] + dir(an) * (l1[i] * z); an += 0.32f; dip[i] = pip[i] + dir(an) * (l2[i] * z); an += 0.20f; tip[i] = dip[i] + dir(an) * ((l3[i] - 0.65f) * z);
		}
		mcp[0] = P(1.7f, 1.8f, 0.5f); pip[0] = P(4.0f, 5.0f, 1.5f); dip[0] = P(4.9f, 8.0f, 2.1f); tip[0] = P(5.2f, 10.2f, 2.65f);
	}
	// ---- parts, all for the left side (x is |x|)
	float d_torso(V p, float sx) const {
		float ay = p.y, d = torso.d(p, 2.35f); float s = ts, o = S.y - 145.2f * s;       // o: from the man's drawing to this body, measured at the shoulder
		auto Y = [&](float y) { return S.y + (y - 145.2f) * s; }; (void)o; (void)ay;
		float xs = S.x / (16.9f * s);
		auto C = [&](float x, float y, float z) { return V{x * s * xs, Y(y), z * s}; };
		auto G = [&](float x, float y, float z) { return V{x * s, hipj.y + (y - 94.0f) * s, z * s}; };
		// shoulder girdle: trapezius, clavicle, shoulder blade, lats
		d = smin(d, cone(p, C(2.5f, 154.5f, -3.6f), C(15.8f, 147.3f, -2.6f), 2.7f * s, 2.3f * s), 4.5f * s);
		d = smin(d, ell(p, C(11.6f, 143.0f, 2.2f), V{5.4f, 4.6f, 3.6f} * s), 4.0f * s);        // below the collar bone, no pit
		d = smin(d, cone(p, C(1.9f, 146.7f, 5.5f), C(9.0f, 148.2f, 4.0f), 0.80f * s, 0.55f * s), 2.2f * s);
		d = smin(d, cone(p, C(9.0f, 148.2f, 4.0f), C(16.6f, 148.6f, -0.8f), 0.55f * s, 0.85f * s), 2.4f * s);
		d = smin(d, ell(p, C(12.6f, 130.0f, -3.0f), V{3.4f, 12.0f, 6.0f} * s), 6.5f * s);
		if (!chi) d = smin(d, cone(p, C(4.6f, 136.5f, 8.6f), C(14.6f, 141.2f, 4.0f), (fem ? 2.2f : 3.2f) * s, 2.4f * s), 3.0f * s);    // chest muscle to the arm pit
		if (!chi && !fem) {
			d = smin(d, ellr(p, C(7.6f, 134.0f, 8.0f), V{7.0f, 5.4f, 2.9f} * s, 0.0f, 0.22f, 0.15f), 3.0f * s);
			d = smin(d, ell(p, C(2.7f, 113.0f, 7.6f), V{2.6f, 17.0f, 1.7f} * s), 3.4f * s);         // rectus
			d = smax(d, -ell(p, C(0, 118.0f, 12.0f), V{0.7f, 13.0f, 1.2f} * s), 2.6f * s);
		}
		if (fem) { V n = C(8.4f, 129.0f, 12.0f), a = C(10.5f, 138.5f, 6.5f); d = smin(d, cone(p, a, C(8.2f, 130.2f, 8.0f), 2.2f * s, 5.2f * s), 3.0f * s); d = smin(d, sph(p, n, 1.5f * s), 3.2f * s); }
		// breastbone hollow, throat pit
		d = smax(d, -sph(p, C(0, 149.4f, 7.2f), 1.3f * s), 2.2f * s);
		// spine furrow between the long back muscles
		d = smin(d, cone(p, C(3.2f, 98.0f, -5.0f), C(3.4f, 134.0f, -7.6f), 2.5f * s, 2.6f * s), 4.0f * s);
		// pelvis and buttocks
		float gz = fem ? 1.08f : 1.0f; d = smin(d, ellr(p, G(7.0f * gz, 91.6f, -6.4f), V{7.0f * gz, 8.2f, 6.0f * gz} * s, 0.12f, 0, 0), 4.2f * s);
		d = smax(d, -cone(p, G(0, 98.0f, -12.6f), G(0, 85.0f, -12.0f), 0.5f * s, 1.2f * s), 2.4f * s);
		d = smin(d, cone(p, G(11.6f, 104.0f, 4.6f), G(13.0f, 104.0f, 0.5f), 1.2f * s, 1.2f * s), 4.5f * s);     // hip bone
		if (!chi && !fem) d = smin(d, ell(p, G(0, 87.5f, 4.6f), V{4.0f, 5.0f, 4.0f} * s), 4.0f * s);
		return d;
	}
	float d_neck(V p) const {
		float s = ts, d = neck.d(p); V top = hc + V{6.0f, -3.6f, -1.6f} * hs;
		float g = fem ? 0.55f : chi ? 0.4f : 1.0f;
		d = smin(d, cone(p, top, V{1.6f * s, S.y + 2.2f * s, 4.6f * s}, 1.15f * hs * mix(1, g, 0.4f), 0.75f * s), 2.6f * s);     // the muscle from behind the ear to the breastbone
		if (!chi) d = smin(d, ell(p, hc + V{0, -14.2f, 3.55f + (fem ? -0.5f : 0.0f)} * hs, V{1.2f, 1.7f, 1.2f} * (fem ? 0.7f : 1.0f)), 2.2f);      // larynx
		return d;
	}
	float d_uarm(V p) const {
		float g = g_arm, d = uarm.d(p); V ax = uarm.ey; auto Q = [&](float t, float l, float f) { return S + ax * (t * uarm.L) + uarm.ex * (l * g) + uarm.ez * (f * g); };
		d = smin(d, cone(p, Q(0.0f, 0.9f, 0.2f), Q(0.34f, 1.2f, 0.2f), 4.4f * g, 2.3f * g), 5.0f * g);          // deltoid
		d = smin(d, cone(p, Q(0.40f, 0.0f, 1.8f), Q(0.74f, -0.2f, 1.5f), 2.5f * g, 1.7f * g), 2.6f * g);        // biceps
		d = smin(d, cone(p, Q(0.32f, 0.8f, -1.8f), Q(0.66f, 0.6f, -1.5f), 2.4f * g, 1.6f * g), 2.6f * g);        // triceps
		d = smin(d, sph(p, Q(1.0f, 0.0f, -1.7f), 1.45f * g), 1.4f * g);                                          // elbow point
		d = smin(d, sph(p, Q(0.975f, -2.5f, -0.3f), 1.15f * g), 1.5f * g);
		return d;
	}
	float d_farm(V p) const {
		float g = g_arm, d = farm.d(p); V ax = farm.ey; auto Q = [&](float t, float l, float f) { return E + ax * (t * farm.L) + farm.ex * (l * g) + farm.ez * (f * g); };
		d = smin(d, cone(p, Q(-0.03f, 1.8f, 0.9f), Q(0.34f, 0.9f, 1.8f), 1.8f * g, 1.8f * g), 1.8f * g);         // brachioradialis
		d = smin(d, sph(p, Q(0.955f, 0.75f, -1.75f), 0.95f * g), 1.0f * g);                                      // ulna head
		return d;
	}
	float d_palm(V p) const {
		float z = hsz; auto P = [&](float u, float w, float n) { return W + hu * (u * z) + hw * (w * z) + hn * (n * z); };
		float d = 1e9f; float mr[5] = {0, 1.12f, 1.12f, 1.05f, 0.95f};
		float bu[5] = {0, 1.35f, 0.45f, -0.55f, -1.35f};
		for (int i = 1; i < 5; i++) d = smin(d, cone(p, P(bu[i], 1.0f, -0.1f), mcp[i] + hn * (-0.05f * z), 1.45f * z, mr[i] * z), 1.2f * z);
		d = smin(d, cone(p, P(1.2f, 1.8f, 0.8f), pip[0] - hw * (0.7f * z), 1.55f * z, 1.25f * z), 1.5f * z);       // ball of the thumb
		d = smin(d, cone(p, P(-1.7f, 1.8f, 0.7f), P(-2.2f, 6.2f, 0.65f), 1.2f * z, 1.0f * z), 1.4f * z);           // edge of the hand
		d = smin(d, cone(p, P(3.0f, 6.0f, 0.4f), P(3.0f, 5.0f, 1.0f), 0.9f * z, 0.8f * z), 1.8f * z);              // web
		d = smax(d, -ell(p, P(0.1f, 5.4f, 2.55f), V{1.9f, 2.6f, 1.3f} * z), 1.6f * z);
		for (int i = 1; i < 5; i++) { d = smin(d, sph(p, mcp[i] - hn * (0.34f * z) - hw * (0.1f * z), 0.76f * z), 1.0f * z); d = smin(d, cone(p, P(bu[i] * 1.2f, 2.2f, -1.05f), mcp[i] - hn * (0.62f * z), 0.18f * z, 0.26f * z), 0.7f * z); }
		return d;
	}
	float d_finger(V p, int i) const {
		float z = hsz; static const float r0[5] = {1.12f, 0.90f, 0.93f, 0.87f, 0.75f}, r1[5] = {1.02f, 0.80f, 0.83f, 0.78f, 0.67f}, r2[5] = {0.92f, 0.70f, 0.72f, 0.69f, 0.60f}, r3[5] = {0.76f, 0.60f, 0.61f, 0.59f, 0.52f};
		float d = cone(p, mcp[i], pip[i], r0[i] * z, r1[i] * z * 0.95f); d = smin(d, cone(p, pip[i], dip[i], r1[i] * 0.96f * z, r2[i] * 0.97f * z), 0.22f * z); d = smin(d, cone(p, dip[i], tip[i], r2[i] * z * 0.97f, r3[i] * z), 0.2f * z);
		V out = norm(cross(tip[i] - pip[i], i ? hu : hn)); if (i && dot(out, hn) > 0) out = out * -1.0f; if (!i) { out = norm(hu * 0.55f - hn * 0.83f); }
		d = smin(d, sph(p, pip[i] + out * (0.12f * z), r1[i] * 0.88f * z), 0.25f * z);
		V ax = norm(tip[i] - dip[i]); V c = tip[i] + out * (r3[i] * 0.84f * z) - ax * (0.02f * z), sd = cross(ax, out); V q = p - c; float n = ell({dot(q, sd), dot(q, ax), dot(q, out)}, {0, 0, 0}, V{r3[i] * 0.78f, 0.58f, 0.17f} * z);    // nail
		d = smin(d, n, 0.10f * z);
		return d;
	}
	float d_thigh(V p) const {
		float g = g_leg, d = thigh.d(p); auto Q = [&](float t, float l, float f) { return hipj + thigh.ey * (t * thigh.L) + thigh.ex * (l * g) + thigh.ez * (f * g); };
		d = smin(d, ell(p, Q(0.76f, -3.0f, 2.6f), V{2.5f, 5.6f, 2.8f} * g), 2.2f * g);       // teardrop inside above the knee
		d = smin(d, ell(p, Q(0.68f, 3.2f, 2.8f), V{2.4f, 6.6f, 2.8f} * g), 2.4f * g);
		d = smin(d, ell(p, Q(0.985f, 0.0f, 4.6f), V{2.3f, 2.7f, 1.35f} * g), 1.3f * g);      // kneecap
		d = smax(d, -cone(p, Q(0.90f, 0, -7.2f), Q(1.05f, 0, -7.4f), 1.4f * g, 1.4f * g), 3.0f * g);
		return d;
	}
	float d_shin(V p) const {
		float g = g_leg, d = shin.d(p); auto Q = [&](float t, float l, float f) { return K + shin.ey * (t * shin.L) + shin.ex * (l * g) + shin.ez * (f * g); };
		d = smin(d, ell(p, Q(0.27f, -1.9f, -3.1f), V{2.8f, 9.0f, 3.2f} * g), 3.0f * g);      // calf, inner head lower than the outer
		d = smin(d, ell(p, Q(0.24f, 2.0f, -3.0f), V{2.5f, 8.0f, 2.9f} * g), 3.0f * g);
		d = smin(d, sph(p, Q(0.09f, 0.0f, 4.0f), 1.2f * g), 1.8f * g);
		d = smin(d, cone(p, Q(0.14f, -0.6f, 3.1f), Q(0.85f, -0.5f, 2.0f), 0.9f * g, 0.8f * g), 1.6f * g);     // edge of the shin bone
		d = smin(d, sph(p, Q(0.985f, 2.6f, -0.9f), 1.15f * g), 1.3f * g); d = smin(d, sph(p, Q(0.965f, -2.7f, 0.2f), 1.2f * g), 1.3f * g);      // ankle bones
		d = smin(d, cone(p, Q(0.75f, 0, -3.0f), Q(1.03f, 0, -3.9f), 0.85f * g, 1.1f * g), 1.4f * g);
		return d;
	}
	V foot(V p) const { V q = p - V{A.x, 0, A.z}; float c = cosf(0.11f), s = sinf(0.11f); return V{(c * q.x - s * q.z) / ft, q.y / ft, (s * q.x + c * q.z) / ft}; }      // toes turned out a little; +x is the outer side
	float d_foot(V p0) const {
		V p = foot(p0); float d = ell(p, {0.0f, 3.2f, -3.0f}, {3.2f, 3.5f, 3.9f});                                 // heel
		d = smin(d, cone(p, {-0.3f, 6.6f, 0.4f}, {-1.3f, 3.0f, 11.0f}, 3.0f, 1.75f), 3.0f);                          // instep
		d = smin(d, cone(p, {1.3f, 3.6f, 1.0f}, {2.2f, 1.8f, 11.0f}, 2.6f, 1.6f), 2.5f);
		d = smin(d, cone(p, {-2.7f, 1.95f, 13.2f}, {2.7f, 1.45f, 10.8f}, 1.95f, 1.45f), 2.5f);                       // ball
		d = smin(d, cone(p, {2.6f, 1.5f, 1.0f}, {3.0f, 1.4f, 9.5f}, 1.6f, 1.4f), 1.6f);
		d = smax(d, -ell(p, {-3.7f, 0.2f, 5.6f}, {2.2f, 2.0f, 4.4f}), 2.2f);                                         // arch
		d = smax(d, 0.0f - p.y, 0.8f); return d * ft;
	}
	float d_toes(V p0) const {
		V p = foot(p0); float d = 1e9f; static const float bx[5] = {-2.75f, -0.95f, 0.45f, 1.75f, 2.95f}, bz[5] = {13.5f, 14.0f, 13.4f, 12.5f, 11.2f}, tx[5] = {-2.3f, -0.55f, 0.85f, 2.1f, 3.15f}, tz[5] = {18.0f, 18.3f, 17.4f, 16.2f, 14.6f}, r[5] = {1.22f, 0.80f, 0.74f, 0.70f, 0.72f};
		for (int i = 0; i < 5; i++) {
			V a = {bx[i], 1.55f, bz[i]}, b = {tx[i], r[i] * 0.92f, tz[i]}, m = mix(a, b, 0.55f) + V{0, i ? 0.42f : 0.12f, 0}; float q = cone(p, a, m, r[i] * 1.05f, r[i] * 0.95f); q = smin(q, cone(p, m, b, r[i] * 0.93f, r[i] * 1.02f), 0.4f);
			q = smin(q, ell(p, b + V{0, r[i] * 0.80f, 0.12f}, V{r[i] * 0.72f, 0.17f, r[i] * 0.66f}), 0.14f); d = smin(d, q, 0.18f); }
		d = smax(d, 0.0f - p.y, 0.5f); return d * ft;
	}
#include "head.h"
	// everything; out: distance to each part before blending (for the weights)
	float d(V p0, float *out = nullptr) const {
		V p = {fabsf(p0.x), p0.y, p0.z}, pt = {sabs(p0.x, 1.8f * ts), p0.y, p0.z}, ph = {sabs(p0.x, 0.7f * hs), p0.y, p0.z}; float q[P_N]; for (auto &v : q) v = 1e3f; float s = ts, g = g_arm;
		float bh = len(p - (hc + V{0, -1, 0})) ; if (bh < 24 || out) q[P_HEAD] = d_head(ph, p0.x < 0 ? -1.0f : 1.0f); else q[P_HEAD] = bh - 16;
		float yl = K.y - 4, yh = S.y - 14 * s;
		if (p.y > hipj.y - 40 * s) q[P_TORSO] = d_torso(pt, 1); else q[P_TORSO] = hipj.y - 22 * s - p.y;
		if (p.y > S.y - 16 * s || out) q[P_NECK] = d_neck(pt); else q[P_NECK] = S.y - 4 * s - p.y;
		(void)yl; (void)yh;
		float ba = cone(p, S, E, 8 * g, 6 * g); if (ba < 6 || out) q[P_UARM] = d_uarm(p); else q[P_UARM] = ba;
		ba = cone(p, E, W, 6 * g, 5 * g); if (ba < 6 || out) q[P_FARM] = d_farm(p); else q[P_FARM] = ba;
		float bw = len(p - (W + hw * (9 * hsz))) - 13.5f * hsz;
		if (bw < 3 || out) { q[P_HAND] = d_palm(p); q[P_THUMB] = d_finger(p, 0); q[P_INDEX] = d_finger(p, 1); q[P_REST] = smin(smin(d_finger(p, 2), d_finger(p, 3), 0.12f * hsz), d_finger(p, 4), 0.12f * hsz); }
		else q[P_HAND] = bw + 1;
		if (p.y < hipj.y + 22 || out) q[P_THIGH] = d_thigh(p); else q[P_THIGH] = p.y - hipj.y;
		if (p.y < K.y + 12 || out) q[P_SHIN] = d_shin(p); else q[P_SHIN] = p.y - K.y;
		if (p.y < 24 || out) { q[P_FOOT] = d_foot(p); q[P_TOES] = d_toes(p); } else q[P_FOOT] = p.y - 14;
		if (out) for (int i = 0; i < P_N; i++) out[i] = q[i];
		float t = smin(q[P_TORSO], q[P_NECK], 4.0f * s); t = smin(t, q[P_HEAD], 1.5f * hs);
		float a = smin(q[P_UARM], q[P_FARM], 1.6f * g); float h = smin(q[P_HAND], q[P_INDEX], 0.55f * hsz); h = smin(h, q[P_THUMB], 0.9f * hsz); h = smin(h, q[P_REST], 0.55f * hsz); a = smin(a, h, 1.5f * hsz);
		float l = smin(q[P_THIGH], q[P_SHIN], 3.2f * g_leg); float f = smin(q[P_FOOT], q[P_TOES], 0.7f * ft); l = smin(l, f, 4.0f * ft);
		t = smin(t, l, 7.0f * s);
		// legs do not melt into each other
		return smin(t, a, 4.2f * s);
	}
	V grad(V p, float e = 0.05f) const { float a = d({p.x + e, p.y - e, p.z - e}), b = d({p.x - e, p.y - e, p.z + e}), c = d({p.x - e, p.y + e, p.z - e}), f = d({p.x + e, p.y + e, p.z + e}); return norm(V{a - b - c + f, -a - b + c + f, -a + b - c + f}); }
};
template <class F> static void par(int n, F f) { std::atomic<int> i{0}; std::vector<std::thread> t; for (int k = 0; k < 9; k++) t.emplace_back([&] { int j; while ((j = i++) < n) f(j); }); for (auto &x : t) x.join(); }
