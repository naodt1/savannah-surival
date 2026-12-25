// Bones and how much each of them moves a point of the body.
#pragma once
#include "sdf.h"
enum { B_PELVIS, B_SPINE, B_CHEST, B_NECK, B_HEAD, B_JAW, B_EYE_L, B_EYE_R, B_HAIR1, B_HAIR2, B_ARM };       // then per side: clav uarm farm twist hand thumb1 thumb2 index1 index2 rest1 rest2 | thigh shin foot toe
enum { A_CLAV, A_UARM, A_FARM, A_TWIST, A_HAND, A_THUMB1, A_THUMB2, A_INDEX1, A_INDEX2, A_REST1, A_REST2, A_THIGH, A_SHIN, A_FOOT, A_TOE, A_N };
static const int NB = B_ARM + 2 * A_N;
static const char *BN[B_ARM] = {"pelvis", "spine", "chest", "neck", "head", "jaw", "eye_L", "eye_R", "hair1", "hair2"};
static const char *AN[A_N] = {"clav", "uarm", "farm", "twist", "hand", "thumb1", "thumb2", "index1", "index2", "rest1", "rest2", "thigh", "shin", "foot", "toe"};
static const int AP[A_N] = {B_CHEST, A_CLAV, A_UARM, A_FARM, A_FARM, A_HAND, A_THUMB1, A_HAND, A_INDEX1, A_HAND, A_REST1, B_PELVIS, A_THIGH, A_SHIN, A_FOOT};
struct Bone { char name[16]; int parent; V p; };
static std::vector<Bone> bones(const Body &B) {
	float s = B.ts, hs = B.hs; std::vector<Bone> o(NB); auto set = [&](int i, const char *n, int pa, V p) { snprintf(o[i].name, 16, "%s", n); o[i].parent = pa; o[i].p = p; };
	set(B_PELVIS, BN[0], -1, {0, B.hipj.y + 3 * s, -1 * s}); set(B_SPINE, BN[1], B_PELVIS, {0, B.hipj.y + 13 * s, -3.5f * s}); set(B_CHEST, BN[2], B_SPINE, {0, B.S.y - 24 * s, -4.5f * s}); set(B_NECK, BN[3], B_CHEST, {0, B.S.y + 4.5f * s, -3.4f * s});
	set(B_HEAD, BN[4], B_NECK, B.hc + V{0, -4.6f, -1.6f} * hs); set(B_JAW, BN[5], B_HEAD, B.hc + V{0, -1.8f, 0.8f} * hs); V e = B.eye_c() * hs; set(B_EYE_L, BN[6], B_HEAD, B.hc + e); set(B_EYE_R, BN[7], B_HEAD, B.hc + V{-e.x, e.y, e.z});
	set(B_HAIR1, BN[8], B_HEAD, B.hc + V{0, -3.5f, -9.5f} * hs); set(B_HAIR2, BN[9], B_HAIR1, B.hc + V{0, -19, -11.5f} * hs);
	for (int k = 0; k < 2; k++) { V m = {k ? -1.0f : 1.0f, 1, 1}; int b = B_ARM + k * A_N; V r1 = (B.mcp[2] + B.mcp[3] + B.mcp[4]) * (1 / 3.0f), r2 = (B.pip[2] + B.pip[3] + B.pip[4]) * (1 / 3.0f); float c = cosf(0.11f), sn = sinf(0.11f); V tq = V{0, 1.6f, 13.2f} * B.ft; V toe = {B.A.x + c * tq.x + sn * tq.z, tq.y, B.A.z - sn * tq.x + c * tq.z};
		V p[A_N] = {{1.8f * s, B.S.y + 1.6f * s, 3.0f * s}, B.S, B.E, mix(B.E, B.W, 0.5f), B.W, B.mcp[0], B.pip[0], B.mcp[1], B.pip[1], r1, r2, B.hipj, B.K, B.A, toe};
		for (int i = 0; i < A_N; i++) { char n[16]; snprintf(n, 16, "%s_%s", AN[i], k ? "R" : "L"); int pa = i == A_CLAV ? B_CHEST : i == A_THIGH ? B_PELVIS : b + AP[i]; set(b + i, n, pa, p[i] * m); } }
	return o;
}
// w[NB]: weights at a point on or near the skin
static void weigh(const Body &B, V p0, float *w) {
	for (int i = 0; i < NB; i++) w[i] = 0; float q[P_N]; B.d(p0, q); V p = {fabsf(p0.x), p0.y, p0.z}; float s = B.ts, hs = B.hs, z = B.hsz; int side = p0.x < 0; int b = B_ARM + side * A_N;
	float left = sstep(-3.0f * s, 3.0f * s, p.x);        // 0.5 on the middle line
	// how much arm, how much leg, how much head
	float da = min(q[P_UARM], min(q[P_FARM], min(q[P_HAND], min(q[P_THUMB], min(q[P_INDEX], q[P_REST]))))); V ax = B.uarm.ey; float ta = dot(p - B.S, ax);
	float arm = sstep(-2.4f * s, 2.4f * s, min(q[P_TORSO], q[P_NECK]) - da) * sstep(-4.5f * s, 6.0f * s, ta + 0.35f * (p.x - B.S.x)); if (ta > 14 * s && q[P_TORSO] > 2 * s) arm = 1; if (min(min(q[P_THIGH], q[P_SHIN]), min(q[P_FOOT], q[P_TOES])) < da) arm = 0;      // a leg is never part of an arm
	float hipl = B.hipj.y - 7.5f * s + 0.75f * (p.x - B.hipj.x) + (p.z < 0 ? 0.25f * p.z : 0.0f); float leg = sstep(7.5f * s, -7.5f * s, p.y - hipl); if (arm > 0.5f) leg = 0;
	float r = 1 - arm; r *= 1 - leg; float body = r;
	float dh = q[P_HEAD], dn = min(q[P_NECK], q[P_TORSO]); V nb = B.hc + V{0, -4.6f, -1.6f} * hs; float up = (p.y - nb.y) - 0.45f * (p.z - nb.z) * -1.0f * 0; (void)up; float head = sstep(-1.7f * hs, 1.7f * hs, dn - dh + 0.0f) ; { V hl = B.head_local(p); head = max(head, sstep(-5.5f, -1.0f, hl.y + (hl.z < 0 ? 0.0f : 0.9f * hl.z))) ; if (hl.y < -16) head = 0; }
	float ny = B.S.y + 4.5f * s, neck = sstep(-3.5f * s, 5.0f * s, p.y - ny - 0.25f * (p.z) + 0.3f * max(p.x - 6 * s, 0.0f) * -1.0f); head *= body; neck = neck * body * (1 - head / max(body, 1e-5f)); float tr = body - head - neck;
	float cy = B.S.y - 24 * s, sy = B.hipj.y + 13 * s; float ch = sstep(-7 * s, 7 * s, p.y - cy), sp = sstep(-6 * s, 6 * s, p.y - sy); w[B_CHEST] = tr * ch; w[B_SPINE] = tr * (1 - ch) * sp; w[B_PELVIS] = tr * (1 - ch) * (1 - sp);
	float cl = 0.75f * sstep(4 * s, 14 * s, p.x) * sstep(B.S.y - 14 * s, B.S.y - 1 * s, p.y); w[b + A_CLAV] += w[B_CHEST] * cl; w[B_CHEST] *= 1 - cl; w[B_NECK] = neck;
	{ V h = B.head_local(p); float my = B.mouth_y(h.x), mw = B.mouth_w(); float back = clamp((8.8f - h.z) / 6.5f, 0, 1), line = mix(my, -2.2f, back * back), soft = mix(0.05f, 2.4f, sstep(0.0f, 0.45f, back)); if (h.x > mw * 0.85f) soft = max(soft, 1.0f * sstep(mw * 0.85f, mw * 1.5f, h.x)); float j = sstep(soft, -soft, h.y - line) * sstep(-0.5f, 3.0f, h.z); if (h.z < 7.8f && h.x < 2.4f && h.y > -9.2f && h.z > 4.0f && h.y < my + 1.1f) j = h.y < my - 0.1f ? 1 : j * (h.y < my); j *= clamp(head * 1.2f, 0, 1); w[B_JAW] = head * j; w[B_HEAD] = head * (1 - j); }
	// arm
	float te = dot(p - B.E, norm(B.uarm.ey + B.farm.ey)), tw = dot(p - B.W, B.hw), g = B.g_arm; float fa = sstep(-3.6f * g, 3.6f * g, te), hn = sstep(-2.0f * z, 1.6f * z, tw); if (tw > 3 * z) fa = 1; w[b + A_UARM] = arm * (1 - fa); float tf = dot(p - B.E, B.farm.ey) / B.farm.L, tk = sstep(0.12f, 0.80f, tf); float fo = arm * fa * (1 - hn); w[b + A_FARM] = fo * (1 - tk); w[b + A_TWIST] = fo * tk;
	float ha = arm * fa * hn; if (ha > 0) { float df[5]; for (int i = 0; i < 5; i++) df[i] = B.d_finger(p, i); int k = 0; for (int i = 1; i < 5; i++) if (df[i] < df[k]) k = i; const V *J1 = B.mcp, *J2 = B.pip; V d1 = norm(J2[k] - J1[k]), d0 = k ? norm(norm(J1[k] - B.W) + d1) : d1, d2 = norm(norm(B.dip[k] - J2[k]) + d1);
		float t1 = dot(p - J1[k], d0), t2 = dot(p - J2[k], d2); float f1 = k ? sstep(-1.1f * z, 0.9f * z, t1) : sstep(-0.5f * z, 3.2f * z, t1) * sstep(1.2f * z, 0.1f * z, df[0]), f2 = sstep(-0.7f * z, 0.7f * z, t2) * f1; int o = b + (k == 0 ? A_THUMB1 : k == 1 ? A_INDEX1 : A_REST1); w[o] += ha * (f1 - f2); w[o + 1] += ha * f2; w[b + A_HAND] += ha * (1 - f1); }
	// leg
	if (leg > 0) { float gl = B.g_leg; float kn = sstep(5.0f * gl, -5.0f * gl, p.y - B.K.y), an = sstep(3.6f * B.ft, -2.6f * B.ft, p.y - B.A.y - 0.35f * (p.z - B.A.z)); V f = B.foot(p); float toe = sstep(11.6f, 14.6f, f.z); float rest = leg * (1 - arm); w[b + A_THIGH] = rest * (1 - kn); w[b + A_SHIN] = rest * kn * (1 - an); w[b + A_FOOT] = rest * kn * an * (1 - toe); w[b + A_TOE] = rest * kn * an * toe;
		if (kn < 0.01f && left < 1) { int ob = B_ARM + (1 - side) * A_N; float x = w[b + A_THIGH]; w[b + A_THIGH] = x * left; w[ob + A_THIGH] = x * (1 - left); } }
	float t = 0; for (int i = 0; i < NB; i++) t += w[i]; for (int i = 0; i < NB; i++) w[i] /= max(t, 1e-6f);
}
static void top4(const float *w, int *id, float *o) { std::vector<int> k(NB); for (int i = 0; i < NB; i++) k[i] = i; std::partial_sort(k.begin(), k.begin() + 4, k.end(), [&](int a, int b) { return w[a] > w[b]; }); float t = 0; for (int i = 0; i < 4; i++) { id[i] = k[i]; o[i] = w[k[i]] > 0.004f ? w[k[i]] : 0; t += o[i]; } for (int i = 0; i < 4; i++) o[i] /= t; }
