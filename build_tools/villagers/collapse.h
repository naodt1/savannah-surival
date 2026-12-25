// Quadric edge collapse (Garland-Heckbert) with importance and kept borders.
#pragma once
#include "sdf.h"
#include <queue>
#include <set>
#include <map>
typedef double D;
struct Q { D a[10] = {0}; void add(const Q &o, D w = 1) { for (int i = 0; i < 10; i++) a[i] += o.a[i] * w; } void plane(D x, D y, D z, D d, D w) { D v[4] = {x, y, z, d}; int k = 0; for (int i = 0; i < 4; i++) for (int j = i; j < 4; j++) a[k++] += v[i] * v[j] * w; }
	D err(D x, D y, D z) const { return a[0]*x*x + 2*a[1]*x*y + 2*a[2]*x*z + 2*a[3]*x + a[4]*y*y + 2*a[5]*y*z + 2*a[6]*y + a[7]*z*z + 2*a[8]*z + a[9]; }
	bool best(D &x, D &y, D &z) const { D A = a[0], B = a[1], C = a[2], E = a[4], F = a[5], G = a[7], p = -a[3], q = -a[6], r = -a[8]; D det = A*(E*G - F*F) - B*(B*G - F*C) + C*(B*F - E*C); D tr = A + E + G; if (fabs(det) < 1e-5 * tr * tr * tr) return false; x = (p*(E*G - F*F) - B*(q*G - F*r) + C*(q*F - E*r)) / det; y = (A*(q*G - F*r) - p*(B*G - F*C) + C*(B*r - q*C)) / det; z = (A*(E*r - q*F) - B*(B*r - q*C) + p*(B*F - E*C)) / det; return true; } };
static void collapse(std::vector<V> &v, std::vector<int> &t, int target, std::function<float(V)> imp, float border = 6) {
	int n = v.size(), m = t.size() / 3; std::vector<Q> q(n); std::vector<std::vector<int>> adj(n); std::vector<char> dead(n, 0), td(m, 0); std::vector<int> stamp(n, 0);
	for (int i = 0; i < m; i++) { V a = v[t[i*3]], b = v[t[i*3+1]], c = v[t[i*3+2]], k = cross(b - a, c - a); float ar = len(k) * 0.5f; V nn = norm(k); float w = imp((a + b + c) * (1 / 3.0f)); Q pl; pl.plane(nn.x, nn.y, nn.z, -dot(nn, a), ar * w); V ce = (a + b + c) * (1 / 3.0f); D e = 0.0004 * ar * w; pl.a[0] += e; pl.a[4] += e; pl.a[7] += e; pl.a[3] -= e * ce.x; pl.a[6] -= e * ce.y; pl.a[8] -= e * ce.z; pl.a[9] += e * dot(ce, ce); for (int j = 0; j < 3; j++) { q[t[i*3+j]].add(pl); adj[t[i*3+j]].push_back(i); } }
	{ std::map<std::pair<int, int>, std::pair<int, int>> ed; for (int i = 0; i < m; i++) for (int j = 0; j < 3; j++) { int a = t[i*3+j], b = t[i*3+(j+1)%3]; auto &e = ed[{min(a, b), max(a, b)}]; e.first++; e.second = i; }
		for (auto &e : ed) if (e.second.first == 1) { int i = e.second.second; V a = v[e.first.first], b = v[e.first.second], nn = norm(cross(v[t[i*3+1]] - v[t[i*3]], v[t[i*3+2]] - v[t[i*3]])), d = norm(cross(b - a, nn)); Q pl; float l = len(b - a); pl.plane(d.x, d.y, d.z, -dot(d, a), l * l * border * imp((a + b) * 0.5f)); q[e.first.first].add(pl); q[e.first.second].add(pl); } }
	struct E { float c; int a, b, sa, sb; bool operator<(const E &o) const { return c > o.c; } }; std::priority_queue<E> pq;
	auto place = [&](int a, int b, V &o) { Q s = q[a]; s.add(q[b]); D x, y, z; V mid = (v[a] + v[b]) * 0.5f; float l = len(v[a] - v[b]); if (s.best(x, y, z) && len(V{(float)x, (float)y, (float)z} - mid) < l * 1.2f) o = {(float)x, (float)y, (float)z}; else { D ea = s.err(v[a].x, v[a].y, v[a].z), eb = s.err(v[b].x, v[b].y, v[b].z), em = s.err(mid.x, mid.y, mid.z); o = em <= ea && em <= eb ? mid : ea < eb ? v[a] : v[b]; } return (float)max(s.err(o.x, o.y, o.z), 0.0); };
	auto push = [&](int a, int b) { V o; float c = place(a, b, o); pq.push({c, a, b, stamp[a], stamp[b]}); };
	for (int i = 0; i < m; i++) for (int j = 0; j < 3; j++) { int a = t[i*3+j], b = t[i*3+(j+1)%3]; if (a < b) push(a, b); }
	int alive = m; while (alive > target && !pq.empty()) {
		E e = pq.top(); pq.pop(); if (dead[e.a] || dead[e.b] || stamp[e.a] != e.sa || stamp[e.b] != e.sb) continue; int a = e.a, b = e.b; V o; place(a, b, o);
		// keep it a proper surface: at most two shared neighbours, nothing may turn over
		std::set<int> na, nb; for (int i : adj[a]) if (!td[i]) for (int j = 0; j < 3; j++) na.insert(t[i*3+j]); for (int i : adj[b]) if (!td[i]) for (int j = 0; j < 3; j++) nb.insert(t[i*3+j]); int sh = 0; for (int x : na) if (x != a && x != b && nb.count(x)) sh++; if (sh > 2) continue;
		bool bad = false; for (int s = 0; s < 2 && !bad; s++) { int w = s ? b : a, ot = s ? a : b; for (int i : adj[w]) { if (td[i]) continue; int *k = &t[i*3]; if (k[0] == ot || k[1] == ot || k[2] == ot) continue; V p[3], r[3]; for (int j = 0; j < 3; j++) { p[j] = v[k[j]]; r[j] = k[j] == w ? o : p[j]; } V n0 = cross(p[1] - p[0], p[2] - p[0]), n1 = cross(r[1] - r[0], r[2] - r[0]); if (dot(norm(n0), norm(n1)) < 0.2f) { bad = true; break; } float l2 = max(dot(r[1]-r[0], r[1]-r[0]), max(dot(r[2]-r[0], r[2]-r[0]), dot(r[2]-r[1], r[2]-r[1]))); if (len(n1) < 0.06f * l2) { bad = true; break; } } }
		if (bad) continue;
		v[a] = o; q[a].add(q[b]); dead[b] = 1; stamp[a]++;
		for (int i : adj[b]) { if (td[i]) continue; int *k = &t[i*3]; bool has = k[0] == a || k[1] == a || k[2] == a; if (has) { td[i] = 1; alive--; } else { for (int j = 0; j < 3; j++) if (k[j] == b) k[j] = a; adj[a].push_back(i); } }
		std::vector<int> l; std::set<int> nn; for (int i : adj[a]) if (!td[i]) { l.push_back(i); for (int j = 0; j < 3; j++) if (t[i*3+j] != a) nn.insert(t[i*3+j]); } adj[a] = l; for (int x : nn) push(a, x);
	}
	std::vector<int> re(n, -1), nt; std::vector<V> nv; for (int i = 0; i < m; i++) if (!td[i]) for (int j = 0; j < 3; j++) { int &r = re[t[i*3+j]]; if (r < 0) { r = nv.size(); nv.push_back(v[t[i*3+j]]); } nt.push_back(r); } v = nv; t = nt;
}
