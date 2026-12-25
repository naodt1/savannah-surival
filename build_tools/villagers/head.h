	// ---- the head. Own frame: eye level y = 0, ear canals z = 0, centimetres of a grown man.
	V eye_c() const { return chi ? V{3.0f, -0.35f, 7.05f} : V{3.15f, 0.0f, 7.25f}; }
	static constexpr float EYE_R = 1.20f;
	V head_local(V p) const { V q = (p - hc) * (1.0f / hs); return q; }
	float mouth_y(float x) const { float a = fabsf(x); return (chi ? -6.35f : -6.95f) - 0.05f * cosf(a * 2.6f) + 0.035f * a * a * 0.6f; }
	float mouth_z(float x) const { float a = fabsf(x); return (chi ? 9.20f : fem ? 9.65f : 9.75f) - 0.155f * a * a - 0.012f * a * a * a * a * 0.6f; }
	float mouth_w() const { return fem ? 2.35f : chi ? 2.05f : 2.55f; }
	// eyelids: angles over the eyeball
	static float lid_up(float a) { float u = (a + 0.02f) / 0.98f; return 0.41f * powf(max(1 - u * u, 0.0f), 0.55f) * (1 - 0.12f * u) + 0.085f * a - 0.15f * sstep(0.97f, 1.1f, fabsf(u)); }
	static float lid_lo(float a) { float u = (a + 0.03f) / 0.98f; return -0.40f * powf(max(1 - u * u, 0.0f), 0.72f) + 0.085f * a + 0.15f * sstep(0.97f, 1.1f, fabsf(u)); }
	float d_ear(V p) const {
		// p with |x|; the ear is a leaned dish with a rolled rim
		V c = {6.85f, -1.7f, -1.5f}; V q = p - c; q = roty(q, 0.30f); q = rotx(q, -0.17f);      // local: x out of the head, y up, z forward
		float b = len(q); if (b > 7) return b - 4.5f;
		float y = q.y, z = q.z, w = 1.62f + 0.16f * y; float th = sqrtf(z * z / (w * w) + y * y / (2.95f * 2.95f));
		float rim_x = 0.62f + 0.10f * z * -1.0f;                                                // the rim stands off the head
		float plate = max(fabsf(q.x - rim_x * sstep(0.0f, 1.0f, th) * 0.75f) - 0.20f, (th - 0.97f) * 1.6f);
		// helix
		float ang = atan2f(y / 2.95f, z / w); float cz = cosf(ang) * w, cy = sinf(ang) * 2.95f; float tube = sqrtf((z - cz) * (z - cz) + (y - cy) * (y - cy) + (q.x - rim_x) * (q.x - rim_x)) - (0.25f + 0.10f * sstep(-0.6f, 0.8f, y / 2.95f)); float cut = sstep(-1.15f, -0.35f, ang) * 0 ; (void)cut;
		float d = smin(plate, tube, 0.35f);
		// antihelix and concha
		float an = 0; { V a = {0.62f, -1.3f, -0.75f}, m = {0.72f, 0.35f, -0.70f}, t = {0.55f, 1.55f, 0.15f}; an = min(cone(q, a, m, 0.24f, 0.26f), cone(q, m, t, 0.26f, 0.18f)); } d = smin(d, an, 0.6f);
		d = smax(d, -ell(q, {0.75f, -0.45f, 0.42f}, {0.75f, 0.95f, 0.72f}), 0.30f);
		d = smin(d, cone(q, {0.35f, -0.75f, 1.45f}, {0.55f, -0.35f, 1.30f}, 0.34f, 0.26f), 0.35f);     // tragus
		d = smin(d, cone(q, {0.55f, -1.45f, 0.55f}, {0.45f, -1.5f, -0.2f}, 0.26f, 0.26f), 0.4f);
		// lobe: hanging long and open when stretched
		if (lobe > 0) { float L = 3.6f * lobe, r = 0.98f; V k = q - V{0.35f, -3.0f, 0.35f}; float yy = clamp(k.y, -L + r, 0.2f); V m = {k.x + 0.03f * k.y, k.y - yy, k.z}; float ring = sqrtf(m.y * m.y + m.z * m.z) - r * 0.80f; float tt = sqrtf(ring * ring * 1.0f + m.x * m.x * 0.6f) - (0.24f + 0.10f * sstep(-1, -L, k.y)); d = smin(d, tt, 0.45f); }
		else d = smin(d, ell(q, {0.38f, -2.75f, 0.45f}, {0.32f, 0.85f, 0.75f}), 0.4f);
		return d;
	}
	float d_head(V p0, float side) const {
		V p = head_local(p0); (void)side; float d;
		// skull
		if (chi) { d = ell(p, {0, 4.0f, -0.3f}, {7.35f, 8.35f, 9.5f}); d = smin(d, ell(p, {0, 3.9f, 3.0f}, {6.3f, 5.6f, 6.35f}), 2.0f); }
		else { d = ell(p, {0, 3.6f, -0.5f}, {7.05f, 8.2f, 9.6f}); d = smin(d, ell(p, {0, 3.6f, 3.0f}, {6.1f, 5.8f, 6.45f}), 2.0f); }
		d = smin(d, ell(p, {0, -0.5f, -3.6f}, {5.6f, 4.8f, 5.6f}), 3.0f);                          // nape side of the skull
		// middle face, jaw
		float jw = (fem ? 0.81f : chi ? 0.86f : 0.93f) * jaw, jy = chi ? 1.35f : fem ? 0.35f : 0.0f, chz = (chi ? -0.75f : fem ? -0.25f : 0.0f) + chin;
		d = smin(d, ell(p, {0, -2.6f, 3.6f}, {5.55f + 0.5f * fat, 5.8f, 5.2f}), 2.4f);
		d = smin(d, ell(p, {0, -5.9f + jy * 0.4f, 5.2f}, {3.7f * jw, 3.0f, chi ? 3.75f : 4.1f}), 1.8f);          // around the teeth
		V go = {4.75f * jw, -6.3f + jy * 0.7f, 0.9f}, ch = {1.15f * jw, -10.15f + jy, 7.75f + chz};
		d = smin(d, cone(p, {5.75f, -1.2f, 0.4f}, go, 1.15f, 1.25f), 1.8f);
		d = smin(d, cone(p, go, ch, 1.35f, 1.45f), 2.0f);
		d = smin(d, ell(p, {0, -10.0f + jy, 7.75f + chz}, {(fem ? 1.75f : 2.0f) * jw, 1.45f, 1.75f}), 1.6f);         // chin
		d = smin(d, ell(p, {0, -7.6f + jy * 0.8f, 3.2f}, {4.1f * jw, 2.7f, 5.0f}), 2.4f);            // floor of the mouth
		float ck = chi ? 0.55f : fem ? 0.25f : 0.0f; d = smin(d, ell(p, {3.7f, -4.9f + jy * 0.3f, 4.6f}, V{2.3f + ck + 0.6f * fat, 3.4f, 3.5f + ck * 0.5f + 0.4f * fat}), 2.8f);
		d = smin(d, cone(p, {0, -9.4f + jy, 6.4f + chz}, {0, -11.6f + jy * 0.8f, 2.2f}, 1.5f, 1.9f), 2.6f);              // under the chin to the throat
		// cheek bone
		d = smin(d, ellr(p, {4.55f + 0.2f * cheek, -2.3f, 5.95f + 0.25f * cheek}, {1.75f, 1.10f, 1.75f}, 0, 0.6f, 0.12f), 2.4f);
		d = smin(d, cone(p, {5.35f, -2.0f, 5.0f}, {6.30f, -1.4f, 0.6f}, 0.75f, 0.6f), 2.6f);
		// brow
		float br = (chi ? 0.02f : fem ? 0.10f : 0.30f) + 0.2f * brow;
		d = smin(d, cone(p, {1.0f, 1.75f, 8.55f}, {3.4f, 2.05f, 7.95f}, br, br * 0.95f), 3.0f); d = smin(d, cone(p, {3.4f, 2.05f, 7.95f}, {5.05f, 0.9f, 6.1f}, br * 0.95f, br * 0.9f), 3.0f);
		// eye sockets
		V e = eye_c(); d = smax(d, -ellr(p, e + V{0.10f, 0.05f, 2.35f}, {2.2f, 1.15f, 1.20f}, 0, 0.25f, 0), 1.3f);
		d = smax(d, -ell(p, e + V{-1.7f, 0.0f, 2.05f}, {0.6f, 0.8f, 0.75f}), 1.2f);
		// nose
		float nz = (chi ? -1.05f : fem ? -0.25f : 0.0f) + nose_p, ny = chi ? 0.75f : fem ? 0.15f : 0.0f, nw = (chi ? 0.90f : fem ? 0.88f : 1.0f) * nose_w, nr = chi || fem ? 0.90f : 1.0f, bz = -0.28f + bridge;
		d = smin(d, cone(p, {0, 1.5f, 7.85f + bz * 0.8f + nz * 0.2f}, {0, -2.4f + ny * 0.5f, 9.30f + bz * 0.8f + nz * 0.8f}, 0.72f * nr, 0.78f * nr), 1.4f);
		d = smin(d, cone(p, {0, -2.2f + ny * 0.5f, 9.20f + bz * 0.8f + nz * 0.8f}, {0, -3.70f + ny, 10.20f + nz}, 0.76f * nr, 0.98f * nr), 0.9f);
		d = smin(d, ell(p, {0.30f, -3.85f + ny, 10.35f + nz}, {0.86f * nw, 0.72f, 0.78f}), 0.6f);                    // tip
		d = smin(d, ellr(p, {1.36f * nw, -4.12f + ny, 9.45f + nz * 0.8f}, {0.74f, 0.74f, 1.05f}, 0.15f, -0.50f, 0.10f), 0.75f);     // wings
		d = smin(d, cone(p, {0, -4.35f + ny, 10.25f + nz}, {0, -4.95f + ny, 9.4f + nz * 0.8f}, 0.34f, 0.45f), 0.45f);
		d = smax(d, -ellr(p, {0.80f * nw, -4.86f + ny, 9.75f + nz * 0.9f}, {0.46f * nw, 0.62f, 0.60f}, 0.35f, 0.25f, 0.45f), 0.25f);      // nostrils
		// lips
		float a = p.x, mw = mouth_w(), my = mouth_y(a), mz = mouth_z(a), u = clamp(a / mw, 0, 1), full = (chi ? 0.88f : 1.08f) * lip; float tp = sqrtf(max(1 - u * u * 0.96f, 0.02f));
		{ float bow = 0.13f * sstep(0.95f, 0.45f, a) * sstep(0.0f, 0.42f, a) - 0.05f * sstep(0.35f, 0, a); float yc = my + 0.44f * tp * full + bow * 0.6f, zc = mz - 0.14f, ry = 0.56f * tp * full + bow * 0.5f + 0.03f, rz = 0.66f * tp + 0.06f; float dy = (p.y - yc) / ry, dz = (p.z - zc) / rz; float over = max(a - mw, 0.0f); float q = (sqrtf(dy * dy + dz * dz) - 1) * min(ry, rz); q = sqrtf(max(q, 0.0f) * max(q, 0.0f) + over * over) + min(q, 0.0f); d = smin(d, q, 0.34f); }
		{ float yc = my - 0.50f * tp * full, zc = mz - 0.32f, ry = 0.60f * tp * full + 0.03f, rz = 0.72f * tp + 0.06f; float dy = (p.y - yc) / ry, dz = (p.z - zc) / rz; float over = max(a - mw, 0.0f); float q = (sqrtf(dy * dy + dz * dz) - 1) * min(ry, rz); q = sqrtf(max(q, 0.0f) * max(q, 0.0f) + over * over) + min(q, 0.0f); d = smin(d, q, 0.36f); }
		d = smax(d, -cone(p, {0, -5.35f + ny * 0.8f, 10.35f + nz * 0.6f}, {0, -6.0f + ny * 0.3f, 10.55f + nz * 0.4f}, 0.22f, 0.26f), 0.45f);      // philtrum
		d = smax(d, -ell(p, {0, -8.72f + jy * 0.75f, 10.15f + chz}, {1.7f, 0.42f, 0.75f}), 1.1f);                    // under the lower lip
		if (!chi) d = smax(d, -ellr(p, {2.95f, -5.75f, 9.62f}, {0.25f, 1.6f, (chi || fem) ? 0.25f : 0.42f}, 0.10f, 0.45f, 0.36f), 1.5f);   // fold beside the nose
		// mouth slit and the space behind it (the jaw closes it)
		float slit = max(fabsf(p.y - my) - 0.10f * sqrtf(max(1 - u * u, 0.0f)), a - mw * 0.97f); slit = max(slit, 6.0f - p.z); d = smax(d, -slit, 0.10f);
		d = smax(d, -ell(p, {0, my - 0.1f, 6.9f}, {2.35f, 1.0f, 2.05f}), 0.2f);
		// lids: a skin over the eyeball with an almond opening
		{ V q = p - e; q = roty(q, -0.16f); float r = len(q); if (r < 3.2f) {
			float az = atan2f(q.x, q.z), el = asinf(clamp(q.y / max(r, 0.01f), -1, 1)); float up = lid_up(az), lo = lid_lo(az);
			float shell = r - (EYE_R + 0.17f + 0.10f * sstep(0.5f, 0.05f, fabsf(el - 0.55f)) * (chi ? 0.6f : 1.0f)); shell = max(shell, -(q.z + 0.35f));
			d = smin(d, shell, 0.42f);
			float cr = up + 0.30f, ck2 = r - EYE_R - 0.36f; float crease = sqrtf((el - cr) * (el - cr) * r * r + ck2 * ck2) - 0.07f + 0.5f * sstep(0.45f, 1.0f, fabsf(az)); if (fabsf(az) < 1.0f && q.z > 0) d = smax(d, -crease, 0.22f);
			float op = min(up - el, el - lo) * EYE_R; float in = max(-op, (fabsf(az) - 0.99f) * EYE_R); in = max(in, 0.3f - q.z); in = max(in, r - (EYE_R + 1.4f)); d = smax(d, -in, 0.09f);
			d = max(d, -(r - EYE_R * 0.985f));                                                  // room for the eyeball
		} }
		d = smin(d, d_ear(p), 0.55f);
		return d * hs;
	}
	float d_eye(V p) const { V q = head_local({fabsf(p.x), p.y, p.z}) - eye_c(); float r = len(q) - EYE_R; V c = roty(q, -0.05f) - V{0, 0, 0.52f}; return smin(r, len(c) - 0.76f, 0.05f) * hs; }
