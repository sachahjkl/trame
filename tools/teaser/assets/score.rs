// Return key — Formula × Trame. rustc score.rs -o /tmp/score && /tmp/score
use std::{
    f64::consts::TAU,
    fs::File,
    io::{BufWriter, Write},
};
const SR: usize = 48000;
const N: usize = 40 * SR;
const STEP: f64 = 60.0 / 120.0 / 4.0;
type Bus = Vec<[f64; 2]>;
fn sin(x: f64) -> f64 {
    (TAU * x).sin()
}
fn hz(n: i32) -> f64 {
    440.0 * 2f64.powf((n - 69) as f64 / 12.0)
}
fn ramp(x: f64) -> f64 {
    x.clamp(0.0, 1.0)
}
fn noise(s: &mut u32) -> f64 {
    *s = s.wrapping_mul(1664525).wrapping_add(1013904223);
    *s as f64 / 2147483648.0 - 1.0
}
fn hit(bus: &mut Bus, start: f64, len: f64, pan: f64, gain: f64, mut wave: impl FnMut(f64) -> f64) {
    let a = (start * SR as f64).round() as usize;
    let l = gain * (1.0 - pan).sqrt();
    let r = gain * (1.0 + pan).sqrt();
    for (i, p) in bus[a..]
        .iter_mut()
        .take((len * SR as f64) as usize)
        .enumerate()
    {
        let t = i as f64 / SR as f64;
        let x = wave(t) * ramp((len - t) * 180.0);
        p[0] += l * x;
        p[1] += r * x;
    }
}
fn kick(b: &mut Bus, a: f64, v: f64) {
    hit(b, a, 0.44, 0.0, v, |t| {
        let phase = 49.0 * t + 1.65 * (1.0 - (-39.0 * t).exp()) + 0.57 * (1.0 - (-380.0 * t).exp());
        (1.55 * sin(phase) + 0.23 * sin(phase * 2.0) * (-24.0 * t).exp()).tanh()
            * (-8.6 * t).exp()
            * ramp(t * 2300.0)
    });
}
fn key(b: &mut Bus, a: f64, v: f64, p: f64, f: f64, s: &mut u32) {
    for (delay, g, k) in [(0.0, 1.0, 1.0), (0.039, 0.36, 1.52)] {
        let mut prev = 0.0;
        hit(b, a + delay, 0.105, p, v * g, |t| {
            let x = noise(s);
            let h = x - prev;
            prev = x;
            (h * 0.52 * (-420.0 * t).exp()
                + sin(f * k * t) * (-96.0 * t).exp()
                + 0.48 * sin(f * k * 3.13 * t) * (-165.0 * t).exp()
                + 0.33 * sin(192.0 * t) * (-62.0 * t).exp())
                * ramp(t * 5000.0)
        });
    }
}
fn clap(b: &mut Bus, a: f64, v: f64, s: &mut u32) {
    hit(b, a, 0.19, 0.0, v * 0.58, |t| {
        sin(182.0 * t + 0.52 * (1.0 - (-88.0 * t).exp())) * (-28.0 * t).exp()
    });
    for p in [-0.46, 0.46] {
        let (mut low, mut high) = (0.0, 0.0);
        hit(b, a, 0.34, p, v, |t| {
            low += 0.49 * (noise(s) - low);
            high += 0.13 * (low - high);
            let e = if t < 0.028 {
                (-255.0 * (t % 0.0094)).exp()
            } else {
                0.72 * (-19.0 * (t - 0.028)).exp()
            };
            (low - high) * e
        });
    }
}
fn air(b: &mut Bus, a: f64, d: f64, p: f64, v: f64, rise: bool, s: &mut u32) {
    let (mut lo, mut hi) = (0.0, 0.0);
    hit(b, a, d, p, v, |t| {
        let x = if rise { t / d } else { 1.0 - t / d };
        lo += (0.12 + 0.81 * x * x) * (noise(s) - lo);
        hi += 0.52 * (lo - hi);
        (lo - hi) * x.powi(3) * ramp(t * 2500.0)
    });
}
fn bass(b: &mut Bus, a: f64, n: i32, d: f64, v: f64) {
    let f = hz(n);
    hit(b, a, d + 0.045, 0.0, v, |t| {
        let x = f * t + 0.034 * (1.0 - (-190.0 * t).exp());
        let bite = 0.18 + 0.82 * (-14.0 * t).exp();
        let y = sin(x)
            + bite
                * (0.62 * sin(2.0 * x)
                    + 0.38 * sin(3.0 * x)
                    + 0.27 * sin(4.0 * x)
                    + 0.17 * sin(6.0 * x)
                    + 0.11 * sin(9.0 * x));
        (1.34 * y).tanh() * ramp(t * 240.0) * ramp((d + 0.045 - t) / 0.045) * (-1.6 * t).exp()
    });
}
fn chord(b: &mut Bus, a: f64, notes: [i32; 4], d: f64, v: f64, cut: f64) {
    for (i, n) in notes.into_iter().enumerate() {
        for side in [-1.0, 1.0] {
            let f = hz(n) * (1.0 + side * (0.002 + i as f64 * 0.0007));
            let (mut y, mut z) = (0.0, 0.0);
            hit(
                b,
                a + i as f64 * 0.003,
                d + 0.15,
                side * 0.73,
                v * 0.113,
                |t| {
                    let x = f * t + 0.19 * i as f64 + side * 0.047 + 0.08;
                    let saw = 2.0 * x.fract() - 1.0;
                    let c = 1.0
                        - (-TAU * (390.0 + cut * (0.16 + 0.84 * (-6.0 * t).exp())) / SR as f64)
                            .exp();
                    y += c * (saw - y);
                    z += c * (y - z);
                    (z + 0.29 * sin(x + 0.5))
                        * ramp(t * 155.0)
                        * (-1.8 * t - 21.0 * (t - d).max(0.0)).exp()
                },
            );
        }
    }
}
fn hook(b: &mut Bus, a: f64, n: i32, d: f64, v: f64) {
    let f = hz(n);
    hit(b, a, d + 0.24, 0.0, v, |t| {
        let x = f * t - 0.38 * (1.0 - (-90.0 * t).exp()) + 0.052 * sin(5.3 * t) * ramp(t * 4.0);
        let shape = 0.23 + 1.12 * (-16.0 * t).exp();
        let y = sin(x + shape * sin(x * 2.0) / TAU)
            + 0.38 * sin(x * 1.005 + 0.07)
            + 0.31 * sin(x * 2.0 + 0.12)
            + 0.16 * sin(x * 3.0);
        y.tanh() * ramp(t * 180.0) * (-2.3 * t - 19.0 * (t - d).max(0.0)).exp()
    });
}
fn main() -> std::io::Result<()> {
    let mut drums = vec![[0.0; 2]; N];
    let mut keys = drums.clone();
    let mut low = drums.clone();
    let mut lead = drums.clone();
    let mut seed = 43178;
    // F#m9, Dmaj9, Amaj9, C#7(b9), Bm9, E6/9.
    let harmony = [
        (42, [57, 61, 64, 68]),
        (38, [54, 57, 61, 64]),
        (33, [56, 59, 61, 64]),
        (37, [53, 59, 62, 68]),
        (35, [54, 57, 61, 62]),
        (40, [56, 59, 61, 66]),
    ];
    let chart = [0, 3, 0, 1, 2, 3, 0, 1, 2, 3, 0, 1, 4, 3, 1, 5, 0, 3, 1, 0];
    // Each tuple gives the sixteenth, pitch and gate in sixteenths.
    let phrases: [&[(i32, i32, f64)]; 20] = [
        &[(3, 73, 1.3), (6, 76, 1.0), (10, 80, 2.4)],
        &[(2, 77, 1.5), (6, 73, 2.0), (14, 68, 0.7)],
        &[
            (0, 73, 2.2),
            (3, 76, 1.0),
            (6, 80, 2.8),
            (10, 78, 1.4),
            (13, 76, 1.0),
        ],
        &[(1, 73, 1.5), (4, 69, 2.1), (10, 71, 1.0), (12, 73, 2.0)],
        &[
            (0, 76, 2.0),
            (3, 80, 1.0),
            (6, 83, 2.7),
            (10, 81, 1.0),
            (13, 80, 1.4),
        ],
        &[(2, 77, 2.0), (6, 73, 2.8), (11, 71, 0.7), (13, 68, 1.4)],
        &[
            (0, 73, 1.6),
            (3, 76, 0.8),
            (6, 80, 3.8),
            (12, 85, 1.0),
            (14, 83, 1.0),
        ],
        &[(1, 81, 2.0), (5, 76, 1.2), (8, 73, 3.0), (14, 69, 1.1)],
        &[
            (2, 71, 1.1),
            (5, 73, 1.1),
            (8, 76, 2.3),
            (11, 80, 1.1),
            (14, 83, 1.1),
        ],
        &[(0, 80, 3.0), (6, 77, 1.5), (9, 73, 1.0)],
        &[
            (0, 73, 2.2),
            (3, 76, 1.0),
            (6, 80, 2.8),
            (10, 78, 1.4),
            (13, 76, 1.0),
        ],
        &[(1, 73, 1.5), (4, 69, 2.1), (10, 73, 1.0), (12, 76, 2.0)],
        &[
            (0, 78, 2.0),
            (3, 81, 1.0),
            (6, 85, 2.6),
            (10, 83, 1.2),
            (13, 81, 1.1),
        ],
        &[(0, 80, 3.0), (5, 77, 2.0), (10, 73, 2.2), (14, 71, 1.0)],
        &[(0, 69, 4.0), (6, 73, 3.0), (12, 76, 2.0)],
        &[(0, 71, 3.5), (6, 76, 2.0), (10, 78, 1.0), (13, 80, 2.0)],
        &[
            (0, 73, 2.0),
            (3, 76, 1.0),
            (6, 80, 2.0),
            (10, 81, 1.0),
            (12, 83, 1.0),
            (14, 85, 1.0),
        ],
        &[
            (0, 80, 2.0),
            (3, 83, 1.0),
            (6, 85, 1.0),
            (8, 86, 1.0),
            (10, 85, 1.0),
            (12, 80, 1.0),
        ],
        &[
            (0, 73, 2.2),
            (3, 76, 1.0),
            (6, 81, 2.5),
            (10, 80, 1.2),
            (13, 76, 1.0),
        ],
        &[(0, 78, 5.0), (6, 85, 2.9)],
    ];
    for m in 0..20 {
        let a = m as f64 * 2.0;
        let at = |j: i32| a + j as f64 * STEP + if j % 2 == 1 { 0.013 } else { 0.0 };
        let (root, notes) = harmony[chart[m]];
        let groove = (2..14).contains(&m) || m == 18;
        let build = (14..18).contains(&m);
        let accent = match m {
            2 | 6 | 10 | 18 => 0.26,
            0 | 14 | 19 => 0.18,
            _ => 0.095,
        };
        for p in [-0.68, 0.68] {
            air(
                &mut drums,
                a,
                if accent > 0.15 { 1.35 } else { 0.34 },
                p,
                accent,
                false,
                &mut seed,
            );
        }
        key(
            &mut drums,
            a,
            if m < 2 { 0.43 } else { 0.18 },
            0.0,
            hz(notes[2] + 12),
            &mut seed,
        );
        for &(j, n, d) in phrases[m] {
            hook(
                &mut lead,
                at(j),
                n,
                d * STEP,
                if m < 2 { 0.19 } else { 0.235 },
            );
            if (10..14).contains(&m) || m == 18 {
                hook(&mut lead, at(j) + 0.009, n - 12, d * STEP, 0.098);
            }
        }
        if m < 2 {
            chord(&mut keys, a, notes, 1.6, 0.92, 550.0);
            bass(&mut low, a, root, 0.78, 0.24);
            for j in [3, 6, 10, 11, 13, 14, 15] {
                if m == 1 || j <= 10 {
                    key(
                        &mut drums,
                        at(j),
                        0.29,
                        sin(j as f64 * 0.3) * 0.46,
                        380.0 + j as f64 * 23.0,
                        &mut seed,
                    );
                }
            }
            if m == 1 {
                kick(&mut drums, a, 0.53);
                kick(&mut drums, a + 1.0, 0.57);
            }
        }
        if groove {
            for j in [0, 4, 8, 12] {
                if m == 9 && j == 12 {
                    continue;
                }
                kick(&mut drums, at(j), if j == 0 { 0.88 } else { 0.79 });
                if j % 8 == 4 {
                    clap(&mut drums, at(j) + 0.007, 0.47, &mut seed);
                }
                air(
                    &mut drums,
                    at(j + 2),
                    if j == 12 || m >= 6 { 0.23 } else { 0.16 },
                    0.32,
                    0.27,
                    false,
                    &mut seed,
                );
                if m >= 6 {
                    air(&mut drums, at(j + 1), 0.057, -0.43, 0.12, false, &mut seed);
                }
            }
            let pattern: &[(i32, i32, f64)] = match m % 3 {
                0 => &[
                    (0, 0, 2.4),
                    (3, 12, 0.66),
                    (6, 0, 1.5),
                    (9, 7, 0.8),
                    (11, 12, 1.5),
                    (14, 7, 1.1),
                ],
                1 => &[
                    (0, 0, 1.3),
                    (2, 0, 1.0),
                    (5, 7, 0.8),
                    (7, 12, 1.7),
                    (10, 0, 1.3),
                    (13, 12, 0.7),
                    (15, 7, 0.6),
                ],
                _ => &[
                    (0, 0, 2.0),
                    (3, 0, 1.4),
                    (6, 12, 0.8),
                    (8, 0, 1.4),
                    (10, 7, 0.8),
                    (11, 12, 1.2),
                    (14, 0, 1.2),
                ],
            };
            for &(j, k, d) in pattern {
                if m != 9 || j < 11 {
                    bass(
                        &mut low,
                        at(j),
                        root + k,
                        d * STEP,
                        if k == 0 { 0.5 } else { 0.38 },
                    );
                }
            }
            let stabs = if m % 2 == 0 {
                [0, 3, 6, 11, 14]
            } else {
                [0, 2, 7, 10, 13]
            };
            for j in stabs {
                if m != 9 || j < 11 {
                    chord(
                        &mut keys,
                        at(j),
                        notes,
                        if j == 0 || j == 6 { 0.24 } else { 0.089 },
                        1.04,
                        if m < 6 { 2600.0 } else { 5100.0 },
                    );
                }
            }
            for j in [3, 7, 11, 15] {
                if j != 7 || m % 2 == 0 {
                    key(
                        &mut drums,
                        at(j),
                        0.127,
                        sin(j as f64 * 0.18) * 0.58,
                        410.0 + 22.0 * j as f64,
                        &mut seed,
                    );
                }
            }
            if m % 4 == 1 {
                for j in [13, 14, 15] {
                    clap(&mut drums, at(j), 0.13 + (j - 13) as f64 * 0.065, &mut seed);
                }
            }
        }
        if build {
            let k = m - 14;
            chord(
                &mut keys,
                a,
                notes,
                if m == 17 { 1.48 } else { 1.78 },
                1.18,
                850.0 + 1450.0 * k as f64,
            );
            bass(&mut low, a, root, 1.38, 0.34);
            for j in 0..16 {
                if m == 17 && j >= 13 {
                    break;
                }
                if j % 4 == 0 && (j == 0 || k >= 2 || j == 8) {
                    kick(&mut drums, at(j), 0.67);
                }
                if j % [4, 2, 1, 1][k] == 0 {
                    let pitch = notes[(j as usize + k) % 4] + 12;
                    hook(&mut keys, at(j), pitch, 0.056, 0.118);
                    key(
                        &mut drums,
                        at(j),
                        0.13,
                        -0.5 + 0.33 * (j % 4) as f64,
                        500.0 + j as f64 * 38.0,
                        &mut seed,
                    );
                    if k >= 2 {
                        clap(&mut drums, at(j), 0.13 + 0.011 * j as f64, &mut seed);
                    }
                }
            }
        }
        if m == 19 {
            for (j, v) in [(0, 0.9), (6, 0.59)] {
                kick(&mut drums, at(j), v);
                bass(&mut low, at(j), root, 0.61, 0.44);
                chord(&mut keys, at(j), notes, 0.58, v * 1.44, 3700.0);
            }
            key(&mut drums, at(6), 0.34, 0.11, 554.0, &mut seed);
        }
    }
    for (end, d, v) in [
        (4.0, 1.45, 0.21),
        (12.0, 0.49, 0.15),
        (20.0, 0.62, 0.24),
        (28.0, 0.32, 0.16),
        (35.72, 3.64, 0.29),
        (38.0, 0.31, 0.15),
    ] {
        for p in [-0.8, 0.8] {
            air(&mut drums, end - d, d, p, v, true, &mut seed);
        }
    }
    // Dotted eighth ping-pong and a diffuse stereo return.
    let mut echo = vec![[0.0; 2]; N];
    let mut room = vec![[0.0; 2]; N];
    let mut tone = [0.0; 2];
    let mut out = BufWriter::new(File::create("score.wav")?);
    let bytes = (N * 6) as u32;
    out.write_all(b"RIFF")?;
    out.write_all(&(36 + bytes).to_le_bytes())?;
    out.write_all(b"WAVEfmt \x10\0\0\0\x01\0\x02\0")?;
    out.write_all(&(SR as u32).to_le_bytes())?;
    out.write_all(&(SR as u32 * 6).to_le_bytes())?;
    out.write_all(b"\x06\0\x18\0data")?;
    out.write_all(&bytes.to_le_bytes())?;
    for i in 0..N {
        let t = i as f64 / SR as f64;
        let pump = if (4.0..28.0).contains(&t) || (32.0..38.4).contains(&t) {
            1.0 - 0.78 * (-10.0 * (t % 0.5)).exp()
        } else {
            1.0
        };
        for c in 0..2 {
            if i >= 18000 {
                tone[c] += 0.31
                    * (lead[i - 18000][c] * [0.31, 0.09][c] + echo[i - 18000][1 - c] * 0.49
                        - tone[c]);
                echo[i][c] = tone[c];
            }
            let mut wet = 0.0;
            for delay in [1493, 2087, 3251, 4217, 5501] {
                let d = delay + 173 * c;
                if i >= d {
                    wet += room[i - d][1 - c] * 0.164;
                }
            }
            room[i][c] = wet + keys[i][c] * 0.44 + lead[i][c] * 0.52 + drums[i][c] * 0.095;
            let x = drums[i][c]
                + pump * (keys[i][c] + low[i][c] + wet)
                + pump.sqrt() * (lead[i][c] + echo[i][c]);
            let lift = if t < 4.0 {
                0.75 + 0.25 * ramp(t - 3.0)
            } else {
                1.0 - 0.30 * ramp((t - 27.9) * 10.0) * ramp((36.0 - t) / 5.0)
            };
            let master = 0.60 * lift * (1.26 * x).tanh() * ramp((39.99 - t) / 0.68).powi(2);
            let pcm = (master * 8388607.0).round() as i32;
            out.write_all(&pcm.to_le_bytes()[..3])?;
        }
    }
    out.flush()
}
