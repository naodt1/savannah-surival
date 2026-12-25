// Quick look: ./view out.raw W H kind lobe  tx ty tz  yaw pitch  height(cm of view) 
#include "sdf.h"
int main(int c, char **v) {
	int W = atoi(v[2]), H = atoi(v[3]); Body B; B.make(atoi(v[4])); B.lobe = atof(v[5]); V t = {(float)atof(v[6]), (float)atof(v[7]), (float)atof(v[8])}; float yaw = atof(v[9]) * M_PI / 180, pi = atof(v[10]) * M_PI / 180, vh = atof(v[11]);
	V f = {-sinf(yaw) * cosf(pi), -sinf(pi), -cosf(yaw) * cosf(pi)}, r = norm(cross(f, {0, 1, 0})), u = cross(r, f); std::vector<unsigned char> im(W * H * 3, 0); float fov = 0.18f, D = vh / fov; V o = t - f * D;
	V l1 = norm(r * -0.6f + u * 0.55f - f * 0.9f), l2 = norm(r * 0.9f + u * 0.2f - f * 0.1f);
	auto map = [&](V p, bool &eye) { float a = B.d(p), b = B.d_eye(p); eye = b < a; return min(a, b); };
	par(H, [&](int j) { for (int i = 0; i < W; i++) {
		V d = norm(f + r * ((i + 0.5f - W / 2.0f) / H * fov) + u * (-(j + 0.5f - H / 2.0f) / H * fov)); float s = D - 60; bool hit = false, eye = false; V p; for (int k = 0; k < 260 && s < D + 70; k++) { p = o + d * s; float q = map(p, eye); if (q < 0.004f) { hit = true; break; } s += q * 0.6f; }
		V col = {0.55f, 0.57f, 0.60f}; if (hit) { bool e; float h = 0.02f; auto m = [&](V x) { return map(x, e); }; float a = m({p.x + h, p.y - h, p.z - h}), b = m({p.x - h, p.y - h, p.z + h}), cc = m({p.x - h, p.y + h, p.z - h}), ff = m({p.x + h, p.y + h, p.z + h}); V n = norm(V{a - b - cc + ff, -a - b + cc + ff, -a + b - cc + ff});
			float ao = 0; for (float q : {0.3f, 0.8f, 2.0f, 4.0f}) ao += clamp(m(p + n * q) / q, 0, 1) * 0.25f; float df = max(dot(n, l1), 0.0f), sh = 1; for (float q = 0.15f; q < 25;) { float g = m(p + l1 * q); sh = min(sh, clamp(8 * g / q + 0.2f, 0, 1)); if (sh < 0.02f) break; q += clamp(g, 0.1f, 2); }
			V alb = eye ? V{0.85f, 0.82f, 0.78f} : V{0.42f, 0.27f, 0.19f}; if (eye) { V q = B.head_local({fabsf(p.x), p.y, p.z}) - B.eye_c(); float rr = sqrtf(q.x * q.x + q.y * q.y); if (q.z > 0 && rr < 0.58f) alb = rr < 0.24f ? V{0.02f, 0.02f, 0.02f} : V{0.12f, 0.06f, 0.03f}; }
			V hv = norm(l1 - d); float sp = powf(max(dot(n, hv), 0.0f), 40) * 0.22f * sh; col = alb * (df * sh * 1.9f) + alb * (max(dot(n, l2), 0.0f) * 0.45f * ao) + alb * V{0.45f, 0.5f, 0.6f} * (ao * 0.8f * (0.6f + 0.4f * n.y)) + V{sp, sp, sp}; }
		for (int k = 0; k < 3; k++) { float q = k == 0 ? col.x : k == 1 ? col.y : col.z; im[(j * W + i) * 3 + k] = (unsigned char)(255 * powf(clamp(q, 0, 1), 0.4545f)); } } });
	FILE *g = fopen(v[1], "wb"); fwrite(im.data(), 1, im.size(), g); fclose(g);
}
