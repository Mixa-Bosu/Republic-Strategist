// The army blanket that Rook draws up over Fives-Two: cloth over a distance
// field of him as he lies there, moved by two hands on its top edge, and once
// more as it hangs over its peg. Started by bake_medic_blanket.py. FOLDER has
// him.bin (triangles) and ground.bin (heights); out come shapes.bin (all of
// them, the one on the peg last), grips.bin (where the hands are) and grid.txt.
// Every P("NAME", x) can be set from outside.
#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <random>
#include <string>
#include <vector>
using namespace std;
struct V {
	float x, y, z;
};
static V operator+(V a, V b) { return {a.x + b.x, a.y + b.y, a.z + b.z}; }
static V operator-(V a, V b) { return {a.x - b.x, a.y - b.y, a.z - b.z}; }
static V operator*(V a, float k) { return {a.x * k, a.y * k, a.z * k}; }
static float dot(V a, V b) { return a.x * b.x + a.y * b.y + a.z * b.z; }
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
template <class T> static vector<T> load(string n) {
	FILE *f = fopen(n.c_str(), "rb");
	if (!f) {
		fprintf(stderr, "no %s\n", n.c_str());
		exit(1);
	}
	fseek(f, 0, 2);
	size_t s = ftell(f);
	fseek(f, 0, 0);
	vector<T> r(s / sizeof(T));
	if (fread(r.data(), sizeof(T), r.size(), f) != r.size()) exit(1);
	fclose(f);
	return r;
}

// ---------------------------------------------------------------- how far it is to what's in there

struct Field {
	static constexpr float H = 0.010f;
	V o{-0.95f, -0.20f, -1.40f};
	int nx = 190, ny = 90, nz = 225;
	vector<float> f;
	int id(int i, int j, int k) const { return (k * ny + j) * nx + i; }
	float at(V p) const {
		float x = min(max((p.x - o.x) / H, 0.f), nx - 1.001f), y = min(max((p.y - o.y) / H, 0.f), ny - 1.001f), z = min(max((p.z - o.z) / H, 0.f), nz - 1.001f);
		int i = x, j = y, k = z;
		float a = x - i, b = y - j, c = z - k, r = 0;
		for (int q = 0; q < 8; q++) r += f[id(i + (q & 1), j + (q >> 1 & 1), k + (q >> 2))] * (q & 1 ? a : 1 - a) * (q >> 1 & 1 ? b : 1 - b) * (q >> 2 ? c : 1 - c);
		return r;
	}
	V grad(V p) const {
		const float e = 0.008f;
		return norm(V{at(p + V{e, 0, 0}) - at(p - V{e, 0, 0}), at(p + V{0, e, 0}) - at(p - V{0, e, 0}), at(p + V{0, 0, e}) - at(p - V{0, 0, e})});
	}
};
// Marked cells to a distance, both ways (three sweeps of a chamfer would do; this is exact).
static void line(float *f, int n, int st, vector<float> &d, vector<int> &v, vector<float> &z) {
	int k = 0;
	v[0] = 0, z[0] = -1e20f, z[1] = 1e20f;
	for (int q = 1; q < n; q++) {
		float s;
		while (true) {
			int r = v[k];
			s = ((f[q * st] + (float)q * q) - (f[r * st] + (float)r * r)) / (2.f * q - 2.f * r);
			if (s > z[k] || k == 0) break;
			k--;
		}
		if (s <= z[k]) s = z[k];
		k++;
		v[k] = q, z[k] = s, z[k + 1] = 1e20f;
	}
	k = 0;
	for (int q = 0; q < n; q++) {
		while (z[k + 1] < q) k++;
		d[q] = (float)(q - v[k]) * (q - v[k]) + f[v[k] * st];
	}
	for (int q = 0; q < n; q++) f[q * st] = d[q];
}
static void distances(vector<float> &f, const Field &F) {
	int m = max(F.nx, max(F.ny, F.nz));
	vector<float> d(m), z(m + 1);
	vector<int> v(m + 1);
	for (int k = 0; k < F.nz; k++)
		for (int j = 0; j < F.ny; j++) line(&f[F.id(0, j, k)], F.nx, 1, d, v, z);
	for (int k = 0; k < F.nz; k++)
		for (int i = 0; i < F.nx; i++) line(&f[F.id(i, 0, k)], F.ny, F.nx, d, v, z);
	for (int j = 0; j < F.ny; j++)
		for (int i = 0; i < F.nx; i++) line(&f[F.id(i, j, 0)], F.nz, F.nx * F.ny, d, v, z);
}
// What a cloth from above can't get to is all one lump: him, and what's under him.
static Field lump(const vector<V> &t, const vector<float> &ground) {
	Field F;
	size_t N = (size_t)F.nx * F.ny * F.nz;
	vector<float> top(F.nx * F.nz, -9.f);
	for (int k = 0; k < F.nz; k++)
		for (int i = 0; i < F.nx; i++) {
			float x = (F.o.x + i * F.H - ground[0]) / ground[2], z = (F.o.z + k * F.H - ground[1]) / ground[2];
			int nx = ground[3], nz = ground[4];
			x = min(max(x, 0.f), nx - 1.001f), z = min(max(z, 0.f), nz - 1.001f);
			int a = x, b = z;
			auto g = [&](int p, int q) { return ground[5 + q * nx + p]; };
			top[k * F.nx + i] = (g(a, b) * (1 - x + a) + g(a + 1, b) * (x - a)) * (1 - z + b) + (g(a, b + 1) * (1 - x + a) + g(a + 1, b + 1) * (x - a)) * (z - b);
		}
	for (size_t q = 0; q + 2 < t.size(); q += 3) {
		V e = t[q + 1] - t[q], g = t[q + 2] - t[q];
		int n = 1 + (int)(max(len(e), len(g)) / (F.H * 0.6f));
		for (int a = 0; a <= n; a++)
			for (int b = 0; a + b <= n; b++) {
				V p = t[q] + e * ((float)a / n) + g * ((float)b / n);
				int i = lroundf((p.x - F.o.x) / F.H), k = lroundf((p.z - F.o.z) / F.H);
				if (i >= 0 && k >= 0 && i < F.nx && k < F.nz) top[k * F.nx + i] = max(top[k * F.nx + i], p.y);
			}
	}
	vector<float> in(N), out(N);
	for (int k = 0; k < F.nz; k++)
		for (int j = 0; j < F.ny; j++)
			for (int i = 0; i < F.nx; i++) {
				bool o = F.o.y + j * F.H > top[k * F.nx + i];
				in[F.id(i, j, k)] = o ? 0.f : 1e10f;
				out[F.id(i, j, k)] = o ? 1e10f : 0.f;
			}
	distances(in, F);
	distances(out, F);
	F.f.resize(N);
	for (size_t q = 0; q < N; q++) F.f[q] = (sqrtf(out[q]) - sqrtf(in[q])) * F.H;
	for (int turn = 0; turn < 2; turn++) {
		vector<float> g = F.f;
		for (int k = 1; k < F.nz - 1; k++)
			for (int j = 1; j < F.ny - 1; j++)
				for (int i = 1; i < F.nx - 1; i++) {
					int q = F.id(i, j, k);
					g[q] = (F.f[q] * 2 + F.f[q - 1] + F.f[q + 1] + F.f[q - F.nx] + F.f[q + F.nx] + F.f[q - F.nx * F.ny] + F.f[q + F.nx * F.ny]) / 8;
				}
		F.f = g;
	}
	return F;
}

// ---------------------------------------------------------------- the cloth

int NU = 60, NV = 78;             // across and along
float W = 1.22f, L = 1.62f;       // metres
const float OUT = 0.10f;          // further over on the side away from Rook, who kneels there
vector<V> x, px, v;
vector<float> w;
struct C {
	int a, b;
	float L, k;
};
vector<C> cs;
mt19937 rng(5);
static float rnd() { return uniform_real_distribution<float>(-1, 1)(rng); }
static int ID(int i, int j) { return j * (NU + 1) + i; }

static void weave() {
	int n = (NU + 1) * (NV + 1);
	x.resize(n);
	v.assign(n, V{0, 0, 0});
	w.assign(n, 1.f);
	cs.clear();
	float ru = W / NU, rv = L / NV;
	float KS = P("KS", 1e-7f), KH = P("KH", 4e-6f), KB = P("KB", 1.4e-5f);
	auto add = [&](int a, int b, float l, float k) { cs.push_back({a, b, l, k}); };
	for (int j = 0; j <= NV; j++)
		for (int i = 0; i <= NU; i++) {
			int q = ID(i, j);
			if (i < NU) add(q, ID(i + 1, j), ru, KS);
			if (j < NV) add(q, ID(i, j + 1), rv, KS);
			if (i < NU && j < NV) {
				add(q, ID(i + 1, j + 1), hypotf(ru, rv), KH);
				add(ID(i + 1, j), ID(i, j + 1), hypotf(ru, rv), KH);
			}
			for (int s : {2, 4}) {
				if (i + s <= NU) add(q, ID(i + s, j), s * ru, KB * (s - 1));
				if (j + s <= NV) add(q, ID(i, j + s), s * rv, KB * (s - 1));
			}
		}
	shuffle(cs.begin(), cs.end(), rng);
}

// A sixtieth of a second. far(p) how far a point is from what it lies on, away(p)
// the way out of it, holds() puts what somebody has hold of where he has it.
template <class A, class B, class D> static void step(A far, B away, D holds, float damp) {
	const float dt = 1 / 60.f;
	static int sub = (int)P("SUB", 16);
	static float thick = P("THICK", 0.010f), self = P("SELF", 0.0145f), mu = P("MU", 0.55f);
	float hh = dt / sub;
	int n = x.size();
	const float cell = 0.03f;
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
	for (int q = 0; q < n; q++)
		for (int a = -1; a <= 1; a++)
			for (int b = -1; b <= 1; b++)
				for (int c = -1; c <= 1; c++) {
					long long k = key(x[q] + V{a * cell, b * cell, c * cell});
					for (auto it = lower_bound(hs.begin(), hs.end(), make_pair(k, -1)); it != hs.end() && it->first == k; ++it) {
						int r = it->second;
						if (r <= q) continue;
						int di = abs(q % (NU + 1) - r % (NU + 1)), dj = abs(q / (NU + 1) - r / (NU + 1));
						if (di <= 1 && dj <= 1) continue;
						if (len(x[r] - x[q]) < self * 2.0f) prs.push_back({q, r});
					}
				}
	for (int s = 0; s < sub; s++) {
		for (int q = 0; q < n; q++) {
			px[q] = x[q];
			if (w[q] == 0) continue;
			v[q] = (v[q] + V{0, -9.8f * hh, 0}) * (1 - damp * hh);
			float sp = len(v[q]);
			if (sp > 4) v[q] = v[q] * (4 / sp);
			x[q] = x[q] + v[q] * hh;
		}
		holds((s + 1.f) / sub);
		for (auto &k : cs) {
			V d = x[k.b] - x[k.a];
			float l = len(d), ws = w[k.a] + w[k.b];
			if (l < 1e-7f || ws == 0) continue;
			V m = d * (-(l - k.L) / (ws + k.k / (hh * hh)) / l);
			x[k.a] = x[k.a] - m * w[k.a];
			x[k.b] = x[k.b] + m * w[k.b];
		}
		for (auto &k : prs) {
			V d = x[k.second] - x[k.first];
			float l = len(d), ws = w[k.first] + w[k.second];
			if (l >= self || l < 1e-7f || ws == 0) continue;
			V m = d * ((self - l) / l / ws * 0.6f);
			x[k.first] = x[k.first] - m * w[k.first];
			x[k.second] = x[k.second] + m * w[k.second];
		}
		for (int q = 0; q < n; q++) {
			if (w[q] == 0) continue;
			float d = far(x[q]);
			if (d >= thick) continue;
			V gr = away(x[q]);
			float push = min(thick - d, 0.01f);
			x[q] = x[q] + gr * push;
			V m = x[q] - px[q], mt = m - gr * dot(m, gr);
			float ml = len(mt), mx = mu * push + 0.00002f;
			x[q] = x[q] - mt * (ml <= mx ? 1.f : mx / ml);
		}
		for (int q = 0; q < n; q++)
			if (w[q] > 0) v[q] = (x[q] - px[q]) * (1 / hh);
	}
}

// The grid's own wrinkles out, the folds stay (out and back: it doesn't shrink).
static void smooth(vector<V> &s, int turns) {
	for (int it = 0; it < turns; it++)
		for (float lam : {0.5f, -0.52f}) {
			vector<V> r = s;
			for (int j = 0; j <= NV; j++)
				for (int i = 0; i <= NU; i++) {
					V m{0, 0, 0};
					int c = 0;
					auto ad = [&](int a, int b) { m = m + s[ID(a, b)], c++; };
					if (i > 0 && i < NU) ad(i - 1, j), ad(i + 1, j);
					if (j > 0 && j < NV) ad(i, j - 1), ad(i, j + 1);
					if (c) r[ID(i, j)] = s[ID(i, j)] + (m * (1.f / c) - s[ID(i, j)]) * lam;
				}
			s = r;
		}
}

// ... and nothing of him comes through it.
static void clear(vector<V> &s, const Field &F, float gap) {
	for (int it = 0; it < 6; it++)
		for (auto &p : s) {
			float d = F.at(p);
			if (d < gap) p = p + F.grad(p) * min(gap - d, 0.006f);
		}
}

int main(int ac, char **av) {
	if (ac < 2) return fprintf(stderr, "cloth FOLDER\n"), 1;
	string D = string(av[1]) + "/";
	vector<V> all;
	vector<V> grips;
	int SM = (int)P("SM", 3);
	{
		Field F = lump(load<V>(D + "him.bin"), load<float>(D + "ground.bin"));
		fprintf(stderr, "field\n");
		weave();
		float TOP = P("TOP", 0.44f);              // how far up on him it ends up
		for (int j = 0; j <= NV; j++)
			for (int i = 0; i <= NU; i++) x[ID(i, j)] = V{((float)i / NU - 0.5f) * W + OUT + rnd() * 0.001f, 0.47f + 0.03f * sinf(i * 0.31f) * sinf(j * 0.23f) + rnd() * 0.001f, TOP - (float)j / NV * L + rnd() * 0.001f};
		px = x;
		// two hands on its top edge, and nobody on the far corner: that one only comes along
		float AT[3] = {P("G1", -0.34f), P("G2", -0.10f), P("G3", 0.36f)};
		struct H {
			vector<pair<int, V>> has;
			V at, was;
		} h[3];
		for (int g = 0; g < 3; g++)
			for (int j = 0; j <= 1; j++)
				for (int i = 0; i <= NU; i++) {
					float along = ((float)i / NU - 0.5f) * W + OUT - AT[g];
					if (fabsf(along) < (g < 2 ? 0.045f : 0.02f)) h[g].has.push_back({ID(i, j), V{along, 0, j * L / NV}});
				}
		// where they are: z along him, y over the boards, at so many seconds
		float DOWN0 = P("DOWN0", 1.3f), FOLD = P("FOLD", 1.7f), REST = P("REST", 0.9f), PULL = P("PULL", 1.45f), LAY = P("LAY", 0.55f), AFTER = P("AFTER", 1.0f);
		float Z0 = P("Z0", -0.03f), Y0 = P("Y0", 0.43f), YT = P("YT", 0.47f);
		float from = DOWN0 + FOLD + REST, ends = from + PULL + LAY + AFTER;
		auto place = [&](int g, float t) {
			float back = sst(DOWN0, DOWN0 + FOLD, t), on = sst(from, from + PULL, t - (g == 2 ? 0.16f : 0.f)), lay = sst(from + PULL - 0.10f, from + PULL + LAY, t);
			V top{AT[g], g == 2 ? 0.20f : YT, TOP}, low{AT[g] + (g == 2 ? -0.03f : 0.f), g == 2 ? 0.17f : Y0 - (g == 0 ? 0.03f : 0.f), Z0 - (g == 2 ? 0.05f : 0.f)};
			V p = t < from ? lerp(top, low, back) + V{0, 0.12f * sinf(M_PI * back), 0} : lerp(low, top, on) + V{0, 0.05f * sinf(M_PI * on), 0};
			V rests{AT[g], 0, TOP + (g == 1 ? 0.015f : 0.f)};
			rests.y = 0.6f;
			while (rests.y > -0.1f && F.at(rests) > 0.024f) rests.y -= 0.002f;
			return lerp(p, rests, lay);
		};
		for (int g = 0; g < 3; g++) h[g].at = place(g, 0), h[g].was = h[g].at;
		int every = 5, nth = 0, frames = (int)(ends * 60);
		for (int f = 0; f <= frames; f++) {
			float t = f / 60.f;
			bool holds_ = t < from + PULL + LAY + 0.05f;
			for (int g = 0; g < 3; g++) {
				h[g].was = h[g].at;
				h[g].at = place(g, t);
			}
			if (!holds_) fill(w.begin(), w.end(), 1.f);
			if (f >= (int)(from * 60) && (nth++ % every) == 0) {
				vector<V> s = x;
				smooth(s, SM);
				clear(s, F, P("GAP", 0.021f));
				all.insert(all.end(), s.begin(), s.end());
				grips.push_back(h[0].at);
				grips.push_back(h[1].at);
			}
			step([&](V p) { return F.at(p); }, [&](V p) { return F.grad(p); },
				[&](float k) {
					if (!holds_) return;
					for (int g = 0; g < 3; g++) {
						V c = lerp(h[g].was, h[g].at, k);
						float lay = sst(from + PULL - 0.10f, from + PULL + LAY, t);
						for (auto &e : h[g].has) {
							// (in a fist: a little gathered, what's left of it hanging out of the back of that)
							V o = V{e.second.x * (g < 2 ? 0.86f : 1.f), -e.second.z * 0.6f * (1 - lay), -e.second.z * lerp(V{0.75f, 0, 0}, V{1, 0, 0}, lay).x};
							x[e.first] = c + o;
							w[e.first] = 0;
						}
					}
				}, t < from ? 2.5f : 1.8f);
			if (f % 60 == 0) {
				float e = 0;
				for (auto &q : v) e += dot(q, q);
				fprintf(stderr, "%.1f s speed %.3f\n", t, sqrtf(e / v.size()));
			}
		}
	}
	int shapes = all.size() / x.size();
	fprintf(stderr, "%d shapes on him\n", shapes);
	{
		// Over its peg: the wall is z = 0, the peg sticks out of it at (0, 0) and up a little.
		weave();
		float U = P("PU", 0.08f), VV = P("PV", 0.10f);
		int n = x.size();
		vector<int> peg;
		for (int j = 0; j <= NV; j++)
			for (int i = 0; i <= NU; i++) {
				float a = ((float)i / NU - 0.5f) * W - U, b = ((float)j / NV - 0.5f) * L - VV, r = hypotf(a, b), th = atan2f(b, a);
				float open = 0.10f + 0.16f * r;
				x[ID(i, j)] = V{cosf(th) * open * (r > 0 ? min(1.f, r * 9) : 0) + rnd() * 0.002f, -r * 0.93f + rnd() * 0.002f, 0.09f + open * 0.62f * (1 + 0.8f * sinf(th)) * min(1.f, r * 6) + 0.018f * sinf(th * 7) * min(1.f, r * 3) + rnd() * 0.002f};
				if (r < 0.024f) peg.push_back(ID(i, j));
			}
		px = x;
		vector<V> at;
		for (int q : peg) at.push_back(V{x[q].x * 0.3f, 0.0f, 0.075f + (x[q].z - 0.09f) * 0.3f});
		for (int f = 0; f < (int)P("HANG", 420); f++)
			step([&](V p) { return min(p.z, 9.f); }, [&](V) { return V{0, 0, 1}; },
				[&](float) {
					for (size_t q = 0; q < peg.size(); q++) x[peg[q]] = at[q], w[peg[q]] = 0;
				}, 2.2f);
		vector<V> s = x;
		smooth(s, SM);
		for (auto &p : s) p.x = -p.x;             // (so that the same side of it shows as on him)
		all.insert(all.end(), s.begin(), s.end());
		fprintf(stderr, "and on its peg\n");
	}
	auto save = [&](const char *nm, vector<V> &s) {
		FILE *f = fopen((D + nm).c_str(), "wb");
		fwrite(s.data(), sizeof(V), s.size(), f);
		fclose(f);
	};
	save("shapes.bin", all);
	save("grips.bin", grips);
	FILE *f = fopen((D + "grid.txt").c_str(), "w");
	fprintf(f, "%d %d %d\n", NU, NV, shapes + 1);
	fclose(f);
}
