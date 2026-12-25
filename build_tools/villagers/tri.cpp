// Draws .bin meshes (nv ni v n t) for a quick look: ./tri out.raw W H tx ty tz yaw pitch height wire file [file ...]
#include "sdf.h"
int main(int c, char **v) {
	int W = atoi(v[2]), H = atoi(v[3]); V t = {(float)atof(v[4]), (float)atof(v[5]), (float)atof(v[6])}; float yaw = atof(v[7]) * M_PI / 180, pi = atof(v[8]) * M_PI / 180, vh = atof(v[9]); int wire = atoi(v[10]);
	V f = {-sinf(yaw) * cosf(pi), -sinf(pi), -cosf(yaw) * cosf(pi)}, r = norm(cross(f, {0, 1, 0})), u = cross(r, f); std::vector<float> zb(W * H, 1e9f); std::vector<unsigned char> im(W * H * 3, 150); V l1 = norm(r * -0.6f + u * 0.55f - f * 0.9f), l2 = norm(r * 0.9f + u * 0.2f - f * 0.1f);
	V al[4] = {{0.42f, 0.27f, 0.19f}, {0.6f, 0.12f, 0.1f}, {0.2f, 0.3f, 0.6f}, {0.6f, 0.5f, 0.2f}};
	for (int a = 11; a < c; a++) { FILE *g = fopen(v[a], "rb"); int nv, ni; fread(&nv, 4, 1, g); fread(&ni, 4, 1, g); std::vector<V> p(nv), n(nv); std::vector<int> x(ni); fread(p.data(), 12, nv, g); fread(n.data(), 12, nv, g); fread(x.data(), 4, ni, g); fclose(g); V alb = al[(a - 11) % 4];
		for (int i = 0; i < ni; i += 3) { V s[3]; for (int j = 0; j < 3; j++) { V q = p[x[i+j]] - t; s[j] = {W / 2.0f + dot(q, r) / vh * H, H / 2.0f - dot(q, u) / vh * H, dot(q, f)}; } float ar = (s[1].x-s[0].x)*(s[2].y-s[0].y) - (s[2].x-s[0].x)*(s[1].y-s[0].y); bool back = ar > 0; if (fabsf(ar) < 1e-6f) continue;
			int x0 = max(0.0f, min(s[0].x, min(s[1].x, s[2].x))), x1 = min(W - 1.0f, max(s[0].x, max(s[1].x, s[2].x)) + 1), y0 = max(0.0f, min(s[0].y, min(s[1].y, s[2].y))), y1 = min(H - 1.0f, max(s[0].y, max(s[1].y, s[2].y)) + 1);
			for (int y = y0; y <= y1; y++) for (int xx = x0; xx <= x1; xx++) { float px = xx + 0.5f, py = y + 0.5f; float b0 = ((s[1].x-px)*(s[2].y-py) - (s[2].x-px)*(s[1].y-py)) / ar, b1 = ((s[2].x-px)*(s[0].y-py) - (s[0].x-px)*(s[2].y-py)) / ar, b2 = 1 - b0 - b1; if (b0 < 0 || b1 < 0 || b2 < 0) continue; float z = b0*s[0].z + b1*s[1].z + b2*s[2].z; float &zz = zb[y*W+xx]; if (z >= zz) continue; zz = z;
				V nn = norm(n[x[i]] * b0 + n[x[i+1]] * b1 + n[x[i+2]] * b2); if (back) nn = nn * (a > 11 ? -1.0f : 1.0f); V hv = norm(l1 - f); float sp = powf(max(dot(nn, hv), 0.0f), 40) * 0.2f; V A = back && a == 11 ? V{0.9f, 0, 0.9f} : alb; V col = A * (max(dot(nn, l1), 0.0f) * 1.9f + max(dot(nn, l2), 0.0f) * 0.45f + 0.35f + 0.15f * nn.y) + V{sp, sp, sp};
				if (wire) { float e0 = b0 * fabsf(ar) / len(V{s[1].x-s[2].x, s[1].y-s[2].y, 0}), e1 = b1 * fabsf(ar) / len(V{s[0].x-s[2].x, s[0].y-s[2].y, 0}), e2 = b2 * fabsf(ar) / len(V{s[1].x-s[0].x, s[1].y-s[0].y, 0}); if (min(e0, min(e1, e2)) < 0.7f) col = col * 0.35f; }
				for (int k = 0; k < 3; k++) im[(y*W+xx)*3+k] = 255 * powf(clamp(k == 0 ? col.x : k == 1 ? col.y : col.z, 0, 1), 0.4545f); } } }
	FILE *g = fopen(v[1], "wb"); fwrite(im.data(), 1, im.size(), g); fclose(g);
}
