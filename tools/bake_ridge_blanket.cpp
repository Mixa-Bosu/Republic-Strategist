// Puts a blanket round a man who sits: cloth over a distance field of his model.
// Started by bake_ridge_blanket.py. FOLDER has listen.bin and pull.bin (him in the
// two poses, as triangles), heads.bin (his head and neck as he looks about) and
// table.bin (what he sits at); out come a.bin (round his shoulders), m.bin (halfway),
// b.bin (up at his chin) and grid.txt. Every P("NAME", x) can be set from outside.
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <vector>
#include <string>
#include <algorithm>
#include <random>
using namespace std;
struct V {
	float x, y, z;
};
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator*(V a, float k) { return {a.x * k, a.y * k, a.z * k}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
static V cross(V a, V b) { return {a.y * b.z - a.z * b.y, a.z * b.x - a.x * b.z, a.x * b.y - a.y * b.x}; }
static float len(V a) { return sqrtf(dot(a, a)); }
static V norm(V a) {
	float l = len(a);
	return l > 1e-9f ? a * (1 / l) : V{0, 1, 0};
}
static V lerp(V a, V b, float k) { return a * (1 - k) + b * k; }
static float sst(float a, float b, float x) {
	float t = min(1.f, max(0.f, (x - a) / (b - a)));
	return t * t * (3 - 2 * t);
}
static float P(const char *k, float d) {
	const char *s = getenv(k);
	return s && *s ? atof(s) : d;
}

struct Field {
	static constexpr float H = 0.008f;
	V o{-0.76f, 0.30f, -0.70f};
	int nx = 190, ny = 200, nz = 190;
	vector<float> f;
	int id(int i, int j, int k) const { return (k * ny + j) * nx + i; }
	float at(V p) const {
		float x = (p.x - o.x) / H, y = (p.y - o.y) / H, z = (p.z - o.z) / H;
		x = min(max(x, 0.f), nx - 1.001f);
		y = min(max(y, 0.f), ny - 1.001f);
		z = min(max(z, 0.f), nz - 1.001f);
		int i = x, j = y, k = z;
		float a = x - i, b = y - j, c = z - k;
		float r = 0;
		for (int q = 0; q < 8; q++) {
			int di = q & 1, dj = q >> 1 & 1, dk = q >> 2;
			r += f[id(i + di, j + dj, k + dk)] * (di ? a : 1 - a) * (dj ? b : 1 - b) * (dk ? c : 1 - c);
		}
		return r;
	}
	V grad(V p) const {
		const float e = 0.006f;
		return norm(V{at(p + V{e, 0, 0}) - at(p - V{e, 0, 0}), at(p + V{0, e, 0}) - at(p - V{0, e, 0}), at(p + V{0, 0, e}) - at(p - V{0, 0, e})});
	}
};
static float ptri(V p, V a, V b, V c) { // distance point-triangle
	V ab = b - a, ac = c - a, ap = p - a;
	float d1 = dot(ab, ap), d2 = dot(ac, ap);
	if (d1 <= 0 && d2 <= 0) return len(ap);
	V bp = p - b;
	float d3 = dot(ab, bp), d4 = dot(ac, bp);
	if (d3 >= 0 && d4 <= d3) return len(bp);
	float vc = d1 * d4 - d3 * d2;
	if (vc <= 0 && d1 >= 0 && d3 <= 0) {
		float v = d1 / (d1 - d3);
		return len(p - (a + ab * v));
	}
	V cp = p - c;
	float d5 = dot(ab, cp), d6 = dot(ac, cp);
	if (d6 >= 0 && d5 <= d6) return len(cp);
	float vb = d5 * d2 - d1 * d6;
	if (vb <= 0 && d2 >= 0 && d6 <= 0) {
		float w = d2 / (d2 - d6);
		return len(p - (a + ac * w));
	}
	float va = d3 * d6 - d5 * d4;
	if (va <= 0 && (d4 - d3) >= 0 && (d5 - d6) >= 0) {
		float w = (d4 - d3) / ((d4 - d3) + (d5 - d6));
		return len(p - (b + (c - b) * w));
	}
	float dn = 1 / (va + vb + vc);
	float v = vb * dn, w = vc * dn;
	return len(p - (a + ab * v + ac * w));
}
static void edt1(float *f, int n, int st, vector<float> &d, vector<int> &v, vector<float> &z) { // squared distance, one line
	auto F = [&](int q) { return f[q * st]; };
	int k = 0;
	v[0] = 0;
	z[0] = -1e20f;
	z[1] = 1e20f;
	for (int q = 1; q < n; q++) {
		float s;
		do {
			int r = v[k];
			s = ((F(q) + (float)q * q) - (F(r) + (float)r * r)) / (2.f * q - 2.f * r);
		} while (s <= z[k] && --k >= 0);
		if (k < 0) {
			k = 0;
		} else
			k++;
		if (k == 0) {
			v[0] = q;
			z[0] = -1e20f;
			z[1] = 1e20f;
		} else {
			v[k] = q;
			z[k] = s;
			z[k + 1] = 1e20f;
		}
	}
	k = 0;
	for (int q = 0; q < n; q++) {
		while (z[k + 1] < q) k++;
		d[q] = (float)(q - v[k]) * (q - v[k]) + F(v[k]);
	}
	for (int q = 0; q < n; q++) f[q * st] = d[q];
}
static void edt(vector<float> &f, int nx, int ny, int nz) {
	int m = max(nx, max(ny, nz));
	vector<float> d(m), z(m + 1);
	vector<int> v(m);
	for (int k = 0; k < nz; k++)
		for (int j = 0; j < ny; j++) edt1(&f[(k * ny + j) * nx], nx, 1, d, v, z);
	for (int k = 0; k < nz; k++)
		for (int i = 0; i < nx; i++) edt1(&f[(size_t)k * ny * nx + i], ny, nx, d, v, z);
	for (int j = 0; j < ny; j++)
		for (int i = 0; i < nx; i++) edt1(&f[(size_t)j * nx + i], nz, nx * ny, d, v, z);
}
static Field build(const vector<V> &t, float close) {
	Field F;
	size_t N = (size_t)F.nx * F.ny * F.nz;
	vector<float> u(N, 1.f);
	const float H = F.H;
	int band = (int)ceil((close + 0.004f) / H) + 1;
	for (size_t q = 0; q + 2 < t.size(); q += 3) {
		V a = t[q], b = t[q + 1], c = t[q + 2];
		int i0 = max(0, (int)((min(a.x, min(b.x, c.x)) - F.o.x) / H) - band),
			i1 = min(F.nx - 1, (int)((max(a.x, max(b.x, c.x)) - F.o.x) / H) + band + 1);
		int j0 = max(0, (int)((min(a.y, min(b.y, c.y)) - F.o.y) / H) - band),
			j1 = min(F.ny - 1, (int)((max(a.y, max(b.y, c.y)) - F.o.y) / H) + band + 1);
		int k0 = max(0, (int)((min(a.z, min(b.z, c.z)) - F.o.z) / H) - band),
			k1 = min(F.nz - 1, (int)((max(a.z, max(b.z, c.z)) - F.o.z) / H) + band + 1);
		for (int k = k0; k <= k1; k++)
			for (int j = j0; j <= j1; j++)
				for (int i = i0; i <= i1; i++) {
					V p{F.o.x + i * H, F.o.y + j * H, F.o.z + k * H};
					float d = ptri(p, a, b, c);
					float &r = u[F.id(i, j, k)];
					if (d < r) r = d;
				}
	}
	// outside: what can be got to from the corner without coming nearer than `close`
	vector<char> o(N, 0);
	vector<int> st;
	st.push_back(F.id(0, F.ny - 1, 0));
	o[st[0]] = 1;
	while (!st.empty()) {
		int q = st.back();
		st.pop_back();
		int i = q % F.nx, j = q / F.nx % F.ny, k = q / F.nx / F.ny;
		int d[6][3] = {{1, 0, 0}, {-1, 0, 0}, {0, 1, 0}, {0, -1, 0}, {0, 0, 1}, {0, 0, -1}};
		for (auto &e : d) {
			int a = i + e[0], b = j + e[1], c = k + e[2];
			if (a < 0 || b < 0 || c < 0 || a >= F.nx || b >= F.ny || c >= F.nz) continue;
			int r = F.id(a, b, c);
			if (o[r] || u[r] <= close) continue;
			o[r] = 1;
			st.push_back(r);
		}
	}
	vector<float> in(N), out(N);
	for (size_t q = 0; q < N; q++) {
		in[q] = o[q] ? 0.f : 1e10f;
		out[q] = o[q] ? 1e10f : 0.f;
	}
	edt(in, F.nx, F.ny, F.nz);
	edt(out, F.nx, F.ny, F.nz);
	F.f.resize(N);
	for (size_t q = 0; q < N; q++) F.f[q] = (sqrtf(out[q]) - sqrtf(in[q])) * H + close - (o[q] ? 0.5f * H : -0.5f * H);
	// smooth a little: gradients off a grid are steps
	vector<float> g = F.f;
	for (int k = 1; k < F.nz - 1; k++)
		for (int j = 1; j < F.ny - 1; j++)
			for (int i = 1; i < F.nx - 1; i++) {
				int q = F.id(i, j, k);
				g[q] = (F.f[q] * 2 + F.f[q - 1] + F.f[q + 1] + F.f[q - F.nx] + F.f[q + F.nx] + F.f[q - F.nx * F.ny] + F.f[q + F.nx * F.ny]) / 8;
			}
	F.f = g;
	return F;
}
static vector<V> load(string n) {
	FILE *f = fopen(n.c_str(), "rb");
	if (!f) {
		fprintf(stderr, "no %s\n", n.c_str());
		exit(1);
	}
	fseek(f, 0, 2);
	size_t s = ftell(f);
	fseek(f, 0, 0);
	vector<V> r(s / 12);
	if (fread(r.data(), 12, r.size(), f) != r.size()) exit(1);
	fclose(f);
	return r;
}
static void uni(Field &a, const Field &b) {
	for (size_t i = 0; i < a.f.size(); i++) a.f[i] = min(a.f[i], b.f[i]);
}

int NU = 112, NV = 62;
float W = 1.90f, HT = 0.92f; // points along it and down, metres
vector<V> x, px, v;
vector<float> w;
struct C {
	int a, b;
	float L, k;
};
vector<C> cs;
int ID(int i, int j) { return j * (NU + 1) + i; }
mt19937 rng(5);
float rnd() { return uniform_real_distribution<float>(-1, 1)(rng); }

int main(int ac, char **av) {
	if (ac < 2) {
		fprintf(stderr, "drape FOLDER\n");
		return 1;
	}
	string D = string(av[1]) + "/";
	W = P("W", W);
	HT = P("HT", HT);
	float close = P("CLOSE", 0.016f);
	auto body = [&](vector<string> n) {
		vector<V> t;
		for (auto &s : n) {
			auto q = load(D + s + ".bin");
			t.insert(t.end(), q.begin(), q.end());
		}
		return build(t, close);
	};
	// (his head turns: the cloth keeps clear of all of that, HEADS holds only his head and his neck in those poses)
	Field A = body({"listen", "table"});
	{
		Field h = body({"heads"});
		uni(A, h);
	}
	Field B = body({"pull", "table"});
	{
		Field h = body({"heads"});
		uni(B, h);
	}
	fprintf(stderr, "fields\n");
	// seat: what he sits on keeps the hem up
	int n = (NU + 1) * (NV + 1);
	x.resize(n);
	v.assign(n, V{0, 0, 0});
	w.assign(n, 1.f);
	float ru = W / NU, rv = HT / NV;
	// how it starts: hung up behind his back, the middle of its top edge at his nape
	for (int j = 0; j <= NV; j++)
		for (int i = 0; i <= NU; i++) {
			float t = ((float)i / NU - 0.5f) * W, d = j * rv;
			float a = t / 0.62f;
			x[ID(i, j)] = V{sinf(a) * 0.62f + rnd() * 0.001f, 1.525f - d * 0.96f + rnd() * 0.001f,
							-0.17f - d * 0.12f + 0.62f * (1 - cosf(a)) * 0.55f + 0.012f * sinf(t * 23.f + 1.f) + rnd() * 0.001f};
		}
	auto add = [&](int a, int b, float L, float k) { cs.push_back({a, b, L, k}); };
	float KS = P("KS", 1e-7f), KH = P("KH", 4e-6f), KB = P("KB", 1.2e-5f);
	for (int j = 0; j <= NV; j++)
		for (int i = 0; i <= NU; i++) {
			int q = ID(i, j);
			if (i < NU) add(q, ID(i + 1, j), ru, KS);
			if (j < NV) add(q, ID(i, j + 1), rv, KS);
			float dg = sqrtf(ru * ru + rv * rv);
			if (i < NU && j < NV) {
				add(q, ID(i + 1, j + 1), dg, KH);
				add(ID(i + 1, j), ID(i, j + 1), dg, KH);
			}
			if (i + 2 <= NU) add(q, ID(i + 2, j), 2 * ru, KB);
			if (j + 2 <= NV) add(q, ID(i, j + 2), 2 * rv, KB);
			if (i + 4 <= NU) add(q, ID(i + 4, j), 4 * ru, KB * 3);
			if (j + 4 <= NV) add(q, ID(i, j + 4), 4 * rv, KB * 3);
		}
	// (in an order that isn't one: a sweep from one side pulls to that side)
	shuffle(cs.begin(), cs.end(), rng);
	// what has hold of it: his fist (a bit of its top edge, gathered), his nape, and for a while a hand on his other shoulder
	float FV = P("FV", 0.50f), FR = P("FR", 0.05f);
	V hold{P("HX", 0.160f), P("HY", 1.365f), P("HZ", 0.202f)}, chin{P("CX", 0.020f), P("CY", 1.448f), P("CZ", 0.192f)};
	vector<pair<int, V>> fist;
	for (int j = 0; j <= NV; j++)
		for (int i = 0; i <= NU; i++) {
			float along = ((float)i / NU - 0.5f) * W - FV, dv = j * rv;
			if (dv < FR * 0.9f && fabsf(along) < FR) fist.push_back({ID(i, j), V{dv, along, 0}});
		}
	vector<int> nape, other;
	for (int j = 0; j <= 2; j++)
		for (int i = 0; i <= NU; i++) {
			float t = ((float)i / NU - 0.5f) * W;
			if (fabsf(t) < 0.07f) nape.push_back(ID(i, j));
			if (fabsf(t + P("RT", 0.27f)) < 0.03f) other.push_back(ID(i, j));
		}
	V right{P("RX", -0.225f), P("RY", 1.485f), P("RZ", 0.05f)};
	vector<V> from(fist.size()), nf, of;
	for (size_t q = 0; q < fist.size(); q++) from[q] = x[fist[q].first];
	for (int q : nape) nf.push_back(x[q]);
	for (int q : other) of.push_back(x[q]);
	const float dt = 1 / 60.f;
	int sub = (int)P("SUB", 16);
	float hh = dt / sub;
	float thick = P("THICK", 0.011f), self = P("SELF", 0.0135f);
	int T1 = (int)P("T1", 260), T2 = (int)P("T2", 130), T3 = (int)P("T3", 140);
	float BL = P("BL", 16.f);
	float damp = P("DAMP", 1.6f), mu = P("MU", 0.65f);
	px = x;
	vector<V> shapeA, shapeM;
	V g{0, -9.8f, 0};
	{
		V u{0, 1, 0};
		if (FILE *f = fopen((D + "up.txt").c_str(), "r")) {
			if (fscanf(f, "%f %f %f", &u.x, &u.y, &u.z) != 3) return 1;
			fclose(f);
		}
		g = norm(u) * -9.8f;
	} // (he sits bent forward)
	const float cell = 0.02f;
	for (int f = 0; f < T1 + T2 + T3; f++) {
		float mv = f < T1 ? 0 : sst(0, 1, (f - T1) / (float)T2); // from A to B
		// hash once a frame
		static vector<pair<long long, int>> hs;
		hs.resize(n);
		auto key = [&](V p) {
			long long a = (long long)floorf(p.x / cell) + 512, b = (long long)floorf(p.y / cell) + 512, c = (long long)floorf(p.z / cell) + 512;
			return (a << 20) | (b << 10) | c;
		};
		for (int q = 0; q < n; q++) hs[q] = {key(x[q]), q};
		sort(hs.begin(), hs.end());
		static vector<pair<int, int>> prs;
		prs.clear();
		for (int q = 0; q < n; q++) {
			V p = x[q];
			for (int a = -1; a <= 1; a++)
				for (int b = -1; b <= 1; b++)
					for (int c = -1; c <= 1; c++) {
						long long k = key(p + V{a * cell, b * cell, c * cell});
						auto it = lower_bound(hs.begin(), hs.end(), make_pair(k, -1));
						for (; it != hs.end() && it->first == k; ++it) {
							int r = it->second;
							if (r <= q) continue;
							int di = abs(q % (NU + 1) - r % (NU + 1)), dj = abs(q / (NU + 1) - r / (NU + 1));
							if (di <= 1 && dj <= 1) continue;
							if (len(x[r] - p) < self * 2.0f) prs.push_back({q, r});
						}
					}
		}
		for (int s = 0; s < sub; s++) {
			for (int q = 0; q < n; q++) {
				if (w[q] == 0) {
					px[q] = x[q];
					continue;
				}
				v[q] = v[q] + g * hh;
				v[q] = v[q] * (1 - damp * hh);
				float sp = len(v[q]);
				if (sp > 4) v[q] = v[q] * (4 / sp);
				if (f >= T1 && f < T1 + T2 * 0.8f && x[q].x > 0.02f) {
					V o = norm(V{x[q].x - 0.05f, 0.25f, x[q].z - 0.02f});
					v[q] = v[q] + o * (BL * hh);
				}
				px[q] = x[q];
				x[q] = x[q] + v[q] * hh;
			}
			// the fist: over his shoulder from behind, down to where he holds it, and later up to his chin
			float in = sst(0, 1, f / 110.f);
			V way[4] = {V{0.42f, 1.56f, -0.10f}, V{0.44f, 1.60f, 0.10f}, V{0.30f, 1.52f, 0.30f}, hold};
			auto spline = [&](V p0) {
				float t = min(in, 0.9999f);
				V r = p0 * ((1 - t) * (1 - t) * (1 - t) * (1 - t)) + way[0] * (4 * t * (1 - t) * (1 - t) * (1 - t)) +
					  way[1] * (6 * t * t * (1 - t) * (1 - t)) + way[2] * (4 * t * t * t * (1 - t)) + way[3] * (t * t * t * t);
				return r;
			};
			V c = lerp(hold, chin, mv);
			c = c + V{0.012f, 0.015f, 0.045f} * sinf(M_PI * mv);
			// (as his glove lies: his fingers' way, and along the hole his fist makes)
			V e = norm(lerp(V{-0.80f, 0.42f, 0.42f}, V{-0.72f, 0.66f, 0.20f}, mv));
			V al2 = norm(lerp(V{-0.35f, -0.89f, 0.23f}, V{-0.51f, -0.69f, 0.45f}, mv));
			al2 = norm(al2 - e * dot(al2, e));
			V fr = cross(e, al2);
			for (size_t q = 0; q < fist.size(); q++) {
				int r = fist[q].first;
				V o = fist[q].second;
				V t = c + e * (0.030f - o.x * 0.85f) + al2 * (o.y * 0.70f) + fr * (0.007f * sinf(o.y / FR * 6.f) + 0.004f);
				V to = in < 1 ? spline(from[q]) + (t - hold) * in : t;
				x[r] = to;
				w[r] = 0;
			}
			{
				float k = sst(0, 1, f / 60.f);
				for (size_t q = 0; q < nape.size(); q++) {
					V t = nf[q];
					t.z = P("NZ", -0.075f) + 2.2f * t.x * t.x;
					t.y = P("NY", 1.505f) - (nape[q] / (NU + 1)) * rv;
					x[nape[q]] = lerp(nf[q], t, k);
					w[nape[q]] = 0;
				}
				float k2 = sst(0, 1, f / 90.f);
				for (size_t q = 0; q < other.size(); q++) {
					V o = of[q] - of[0];
					V t = right + V{o.y * 0.4f, o.y * 0.3f, -o.x * 0.8f};
					V up{0, 0.10f * sinf(M_PI * k2), 0};
					if (f < P("LETS", 9999)) {
						x[other[q]] = lerp(of[q], t, k2) + up;
						w[other[q]] = 0;
					} else
						w[other[q]] = 1;
				}
			}
			for (auto &k : cs) {
				V d = x[k.b] - x[k.a];
				float l = len(d);
				if (l < 1e-7f) continue;
				float ws = w[k.a] + w[k.b];
				if (ws == 0) continue;
				float al = k.k / (hh * hh);
				float c0 = l - k.L;
				float lam = -c0 / (ws + al);
				V m = d * (lam / l);
				x[k.a] = x[k.a] - m * w[k.a];
				x[k.b] = x[k.b] + m * w[k.b];
			}
			for (auto &k : prs) {
				V d = x[k.second] - x[k.first];
				float l = len(d);
				if (l >= self || l < 1e-7f) continue;
				float ws = w[k.first] + w[k.second];
				if (ws == 0) continue;
				V m = d * ((self - l) / l / ws * 0.6f);
				x[k.first] = x[k.first] - m * w[k.first];
				x[k.second] = x[k.second] + m * w[k.second];
			}
			for (int q = 0; q < n; q++) {
				if (w[q] == 0) continue;
				float d = mv <= 0 ? A.at(x[q]) : (mv >= 1 ? B.at(x[q]) : A.at(x[q]) * (1 - mv) + B.at(x[q]) * mv);
				if (d < thick) {
					V gr = mv < 0.5f ? A.grad(x[q]) : B.grad(x[q]);
					float push = min(thick - d, 0.01f);
					x[q] = x[q] + gr * push;
					V m = x[q] - px[q];
					V mt = m - gr * dot(m, gr);
					float ml = len(mt);
					float mx = mu * push + 0.00002f;
					x[q] = x[q] - mt * (ml <= mx ? 1.f : mx / ml);
				}
			}
			for (int q = 0; q < n; q++)
				if (w[q] > 0) v[q] = (x[q] - px[q]) * (1 / hh);
		}
		if (f == T1 - 1) shapeA = x;
		if (f == T1 + T2 / 2) shapeM = x;
		if (f % 40 == 0) {
			float e = 0;
			int c = 0;
			for (int q = 0; q < n; q++) {
				e += dot(v[q], v[q]);
				float d = (mv < 0.5f ? A : B).at(x[q]);
				if (d < 0.0f) c++;
			}
			fprintf(stderr, "f %d speed %.3f inside %d pairs %zu\n", f, sqrtf(e / n), c, prs.size());
		}
	}
	auto smooth = [&](vector<V> &s, int n_) { // the grid's own wrinkles out, the folds stay (out and back: it doesn't shrink)
		for (int it = 0; it < n_; it++)
			for (float lam : {0.5f, -0.52f}) {
				vector<V> r = s;
				for (int j = 0; j <= NV; j++)
					for (int i = 0; i <= NU; i++) {
						V m{0, 0, 0};
						int c = 0;
						auto ad = [&](int a, int b) {
							m = m + s[ID(a, b)];
							c++;
						};
						bool ei = i == 0 || i == NU, ej = j == 0 || j == NV;
						if (!ei) {
							ad(i - 1, j);
							ad(i + 1, j);
						}
						if (!ej) {
							ad(i, j - 1);
							ad(i, j + 1);
						}
						if (!c) continue;
						r[ID(i, j)] = s[ID(i, j)] + (m * (1.f / c) - s[ID(i, j)]) * lam;
					}
				s = r;
			}
	};
	int SM = (int)P("SM", 6);
	float gap = P("GAP", 0.010f);
	auto clear = [&](vector<V> &s, Field &F, float gap) {
		for (int it = 0; it < 14; it++) {
			for (auto &p : s) {
				float d = F.at(p);
				if (d < gap) p = p + F.grad(p) * min(gap - d, 0.006f);
			}
			if (it < 11 && it % 3 == 2) smooth(s, 1);
		}
	};
	// the folds a blanket keeps: out from his fist, and down from his shoulders
	float A1 = P("A1", 0.016f), A2 = P("A2", 0.016f);
	auto noise = [&](float a, float b) {
		return sinf(a * 3.1f + 1.3f * sinf(b * 2.3f + 0.7f)) * 0.5f + sinf(b * 4.7f + 1.1f * sinf(a * 3.7f + 2.f)) * 0.5f;
	};
	auto wave = [&](float a) { return (cosf(a) + 0.32f * cosf(2 * a + 0.6f)) / 1.2f; };
	auto folds = [&](vector<V> &s) {
		vector<V> n_(n, V{0, 0, 0});
		for (int j = 0; j < NV; j++)
			for (int i = 0; i < NU; i++) {
				int a = ID(i, j), b = ID(i + 1, j), c = ID(i, j + 1), d = ID(i + 1, j + 1);
				V q = cross(s[c] - s[a], s[b] - s[a]) + cross(s[c] - s[b], s[d] - s[b]);
				n_[a] = n_[a] + q;
				n_[b] = n_[b] + q;
				n_[c] = n_[c] + q;
				n_[d] = n_[d] + q;
			}
		for (int j = 0; j <= NV; j++)
			for (int i = 0; i <= NU; i++) {
				float t = ((float)i / NU - 0.5f) * W, d = j * rv;
				float dx = t - FV, r = sqrtf(dx * dx + d * d), th = atan2f(d, dx);
				float h = A1 * wave(th * P("N1", 8.f) + 1.2f * noise(t * 2, d * 2)) * sst(0.05f, 0.17f, r) * (1 - sst(0.26f, 0.62f, r));
				for (float sd : {1.f, -1.f}) {
					float qx = t - sd * 0.27f, qy = d + 0.10f;
					float R = sqrtf(qx * qx + qy * qy), ph = atan2f(qx, qy);
					float side = sd > 0 ? sst(-0.05f, 0.10f, t) : sst(0.05f, -0.10f, t);
					if (sd < 0) side = 1 - sst(-0.10f, 0.05f, t);
					h += side * A2 * wave(ph * P("N2", 11.f) + 1.6f * noise(t * 1.7f + 3 * sd, d * 1.3f)) * sst(0.12f, 0.42f, R) * (0.7f + 0.9f * d);
				}
				h *= 1 - 0.85f * (1 - sst(0.02f, 0.12f, d)) * (1 - sst(0.30f, 0.42f, fabsf(t))); // (its edge round his neck lies flat)
				s[ID(i, j)] = s[ID(i, j)] + norm(n_[ID(i, j)]) * h;
			}
	};
	folds(shapeA);
	folds(shapeM);
	folds(x);
	smooth(shapeA, SM);
	smooth(shapeM, SM);
	smooth(x, (int)P("SMB", SM));
	clear(shapeA, A, gap);
	clear(x, B, gap);
	{
		Field C = A;
		uni(C, B); // (halfway his arm is somewhere between the two: only what doesn't move counts)
		for (int k = 0; k < C.nz; k++)
			for (int j = 0; j < C.ny; j++)
				for (int i = 0; i < C.nx; i++) {
					int q = C.id(i, j, k);
					C.f[q] = max(A.f[q], B.f[q]);
				}
		clear(shapeM, C, P("GAPM", 0.020f));
	}
	auto save = [&](const char *nm, vector<V> &s) {
		FILE *f = fopen((D + nm).c_str(), "wb");
		fwrite(s.data(), 12, s.size(), f);
		fclose(f);
	};
	save("a.bin", shapeA);
	save("m.bin", shapeM);
	save("b.bin", x);
	FILE *f = fopen((D + "grid.txt").c_str(), "w");
	fprintf(f, "%d %d %f %f\n", NU, NV, W, HT);
	fclose(f);
}
