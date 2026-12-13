use fframes::{
    AudioMap, AudioTimestamp::*, AudioTrack, Duration, EncoderOptions, FFramesContext, Frame,
    MediaDirectory, RenderOptions, Svgr, Video, YuvMatrix, cli, svgr,
};
const INK: &str = "#101116";
const PAPER: &str = "#FAF7ED";
const RGB: [&str; 3] = ["#FF685F", "#47EDAE", "#68AAFF"];
const APPS: [(&str, &str, &str, f32); 12] = [
    ("Plume", "plume.png", "Write code", 1.60),
    ("Ardoise", "ardoise.png", "Open a terminal", 1.68421),
    ("Tower", "tower.png", "Run coding agents", 1.60),
    ("Classeur", "classeur.png", "Organize files", 1.77778),
    ("Papier", "papier.png", "Search your clipboard", 1.61765),
    ("Feuille", "feuille.png", "Sign a PDF", 1.34146),
    ("Galerie", "galerie.png", "Fine-tune colors", 1.60),
    ("Cliché", "cliche.png", "Mark up screenshots", 1.51282),
    ("Wren", "wren.png", "Browse the web", 1.60),
    ("Inspecteur", "inspecteur.png", "Track CPU usage", 1.59459),
    ("Socle", "socle.png", "Configure your system", 1.77778),
    ("Atelier", "atelier.png", "Install your apps", 1.40625),
];
fn ease(t: f32) -> f32 {
    1. - (1. - t.clamp(0., 1.)).powi(4)
}
fn label(x: f32, y: f32, size: f32, s: &str, color: &'static str) -> Svgr<'static> {
    let text = s.to_owned();
    svgr!(<text x={x} y={y} font-family="TeX Gyre Heros" font-weight="700" font-size={size} fill={color}>{text}</text>)
}
fn mono(x: f32, y: f32, size: f32, s: &str, color: &'static str) -> Svgr<'static> {
    let text = s.to_owned();
    svgr!(<text x={x} y={y} font-family="DejaVu Sans Mono" font-size={size} fill={color}>{text}</text>)
}
fn rect(x: f32, y: f32, w: f32, h: f32, c: &'static str) -> Svgr<'static> {
    if w <= 0. || h <= 0. {
        return Svgr::empty();
    }
    svgr!(<rect x={x} y={y} width={w} height={h} fill={c}/>)
}
fn panes(x: f32, y: f32, k: f32, p: f32) -> Vec<Svgr<'static>> {
    (0..3).map(|i|{
 let a=i as f32;
 let dx=x+k*33.*a;
 let dy=y+k*21.*a+700.*(1.-ease(p-0.18*a));
 let matrix=format!("matrix({} {} 0 {} {} {})",0.84*k,-0.36*k,k,dx,dy);
 svgr!(<g transform={matrix}><rect width="110" height="102" rx="18" stroke={RGB[i]} stroke-width="6" fill={RGB[i]} fill-opacity="0.32"/></g>)
 }).collect()
}
fn picture<'a>(
    ctx: &FFramesContext<'a, '_>,
    name: &str,
    x: f32,
    y: f32,
    w: f32,
    h: f32,
) -> Svgr<'a> {
    let img = ctx.get_image(name).unwrap();
    svgr!(<image href={img.href()} x={x} y={y} width={w} height={h}/>)
}
struct Reel;
impl Video for Reel {
    const WIDTH: usize = 1920;
    const HEIGHT: usize = 1080;
    const FPS: usize = 30;
    fn duration(&self) -> Duration<'_> {
        Duration::Seconds(40.)
    }
    fn audio(&self) -> AudioMap<'_> {
        if std::path::Path::new("assets/score.wav").exists() {
            AudioMap::from([AudioTrack::new("score.wav", Second(0.)..Eof)])
        } else {
            AudioMap::none()
        }
    }
    fn render_frame<'a>(&'a self, frame: Frame, ctx: &FFramesContext<'a, '_>) -> Svgr<'a> {
        let t = frame.index as f32 / 30.;
        let mut v = vec![rect(0., 0., 1920., 1080., INK)];
        if t < 4. {
            let q = ease((t - 1.42) * 2.);
            let z = ease((t - 2.85) * 2.);
            let a = 1. - 0.40 * q;
            let x = 135. - 30. * q;
            let y = 378. - 200. * q;
            v.push(picture(ctx, "formula.png", x, y, 290. * a, 290. * a));
            v.push(label(
                x + 350. * a,
                y + 232. * a,
                299. * a,
                "Formula",
                PAPER,
            ));
            v.push(mono(x + 8., y + 375. * a, 46. * a, "THE LANGUAGE", RGB[1]));
            v.extend(panes(106., 650., 1.35, (t - 1.35) * 2.5));
            v.push(label(357., 790. + 720. * (1. - q), 200., "Trame", PAPER));
            v.push(mono(
                115.,
                892. + 720. * (1. - q),
                32.,
                "THE UI TOOLKIT",
                RGB[2],
            ));
            for i in 0..3 {
                let h = 1080. * ease((t - 0.25 - i as f32 * 0.28) * 1.6);
                v.push(rect(
                    1780. + i as f32 * 46. - 700. * z,
                    1080. - h,
                    46.,
                    h,
                    RGB[i],
                ));
            }
            v.push(rect(1918. - 700. * z, 0., 704., 1080., PAPER));
            v.push(label(1980. - 700. * z, 622., 410., "12", INK));
            v.push(label(1980. - 700. * z, 750., 84., "applications", INK));
        } else if t < 28. {
            let i = ((t - 4.) / 2.) as usize;
            let u = t - 4. - i as f32 * 2.;
            let (name, file, description, ratio) = APPS[i];
            let accent = RGB[i / 4];
            let enter = 1. - ease(u * 2.9);
            let exit = ease(((u - 1.72) / 0.28).clamp(0., 1.).powi(5));
            let sign = if i % 2 == 0 { 1. } else { -1. };
            let base = if i % 2 == 0 { 648. } else { 46. };
            let width = 1230. + 38. * u;
            let height = width / ratio;
            let px = base - 19. * u + sign * (500. * enter + 90. * exit);
            let py = 540. - height / 2. + (if i % 3 == 0 { 170. * enter } else { 0. });
            let lx = if i % 2 == 0 { 0. } else { 1310. };
            let cx = lx + 305.;
            let lift = (u * 2.).fract();
            let beat = (1. - lift).powi(3);
            let size = 338. - 80. * enter + 10. * beat;
            let cy = 435. + 120. * enter - 8. * beat;
            let icon = picture(
                ctx,
                &format!("icon-{file}"),
                cx - size / 2.,
                cy - size / 2.,
                size,
                size,
            );
            let tilt = format!("rotate({} {cx} {cy})", sign * (enter * 19. - 2. * beat));
            let text_size = if name.len() > 8 { 90. } else { 112. };
            let baseline = 748. + 105. * (1. - ease((u - 0.045) * 3.2));
            let caption = ease((u - 0.11) * 3.4);
            v.push(rect(lx, 0., 610., 1080., accent));
            v.push(svgr!(<g>
                <defs>
                  <radialGradient id="light">
                    <stop offset="0%" stop-color="#ffffff" stop-opacity="0.56"/>
                    <stop offset="100%" stop-color="#ffffff" stop-opacity="0"/>
                  </radialGradient>
                  <radialGradient id="shade">
                    <stop offset="0%" stop-color="#091730" stop-opacity="0.28"/>
                    <stop offset="100%" stop-color="#091730" stop-opacity="0"/>
                  </radialGradient>
                </defs>
                <ellipse cx={cx} cy={cy} rx="304" ry="420" fill="url(#light)"/>
                <ellipse cx={cx} cy="623" rx={136.-14.*beat} ry="17" fill="url(#shade)"/>
                <g transform={tilt}>{icon}</g>
                <text x={cx} y={baseline} text-anchor="middle" font-family="TeX Gyre Heros" font-weight="700" font-size={text_size} fill={INK}>{name}</text>
                <text x={cx} y={823. + 42.*(1.-caption)} opacity={caption} text-anchor="middle" font-family="DejaVu Sans Mono" font-size="35" fill={INK}>{description}</text>
            </g>));
            for n in 0..12 {
                let h = if n == i {
                    34. + beat * 10.
                } else if n < i {
                    18.
                } else {
                    6.
                };
                v.push(rect(cx - 140. + n as f32 * 24., 982. - h / 2., 16., h, INK));
            }
            for n in (1..=3).rev() {
                let d = n as f32 * (6. + 40. * enter);
                v.push(rect(px - sign * d, py + d, width, height, RGB[n - 1]));
            }
            let first = match i {
                0 => "from-plume.png",
                2 => "from-tower.png",
                3 => "from-classeur.png",
                5 => "from-feuille.png",
                6 => "from-galerie.png",
                11 => "from-atelier.png",
                _ => file,
            };
            if first != file && u < 1.2 {
                v.push(picture(ctx, first, px, py, width, height));
                if u >= 0.9 {
                    let cut = width * ease((u - 0.9) / 0.3);
                    let next = picture(ctx, file, px, py, width, height);
                    v.push(svgr!(<g>
                        <defs><clipPath id="reveal"><rect x={px} y={py} width={cut} height={height}/></clipPath></defs>
                        <g clip-path="url(#reveal)">{next}</g>
                    </g>));
                    v.push(rect(px + cut - 4., py, 8., height, accent));
                }
            } else {
                v.push(picture(ctx, file, px, py, width, height));
            }
            if u > 1.82 {
                v.push(rect(
                    if i % 2 == 0 { 1920. - 1310. * exit } else { 0. },
                    0.,
                    1310. * exit,
                    1080.,
                    accent,
                ));
            }
        } else if t < 32. {
            let u = t - 28.;
            let fix = u >= 2.95;
            v.push(mono(100., 120., 40., "COMING SOON   /   FORMULA", RGB[1]));
            v.push(label(92., 314., 126., "Pinpoint the error.", PAPER));
            v.push(mono(
                104.,
                493.,
                53.,
                "4    @(ui.Toggle{label = \"Count\"})",
                PAPER,
            ));
            v.push(mono(
                104.,
                593.,
                53.,
                if fix {
                    "5    count: bool,"
                } else {
                    "5    count: int,"
                },
                PAPER,
            ));
            let c = if fix { RGB[1] } else { RGB[0] };
            v.push(rect(
                264.,
                620.,
                (if fix { 350. } else { 318. }) * ease((u - 0.42) * 2.5),
                9.,
                c,
            ));
            if u > 0.95 && !fix {
                v.push(mono(
                    103.,
                    763. + (1. - ease((u - 0.95) * 4.)) * 90.,
                    43.,
                    "5:2  error: ui.Toggle requires a bool field",
                    c,
                ));
            }
            v.extend(panes(1430., 560., 1.9, u * 2.));
        } else if t < 36. {
            let u = t - 32.;
            v.push(mono(100., 120., 40., "COMING SOON   /   TRAME", RGB[2]));
            v.push(label(92., 314., 126., "Compare line by line.", PAPER));
            let w = 1620. + u * 30.;
            let x = 960. - w / 2.;
            v.push(picture(ctx, "diff.png", x, 483., w, w / 5.));
            let edge = x + w * ease(u * 0.64);
            v.push(rect(edge, 450., 1920. - edge, 440., INK));
            v.push(rect(edge - 5., 441., 10., 464., RGB[2]));
            v.push(mono(x, 416., 33., "BEFORE", RGB[0]));
            if u > 0.4 {
                v.push(mono(970., 416., 33., "AFTER", RGB[1]));
            }
        } else {
            let u = t - 36.;
            for i in 0..12 {
                let x = (i % 4) as f32 * 484.;
                let y = (i / 4) as f32 * 365.;
                let k = ease((u - 0.55 - i as f32 * 0.045) * 1.85);
                v.push(picture(ctx, APPS[i].1, x, y - 1260. * k, 474., 350.));
            }
            let k = ease((u - 1.04) * 1.9);
            let y = 470. + 950. * (1. - k);
            v.push(picture(ctx, "formula.png", 168., y - 146., 164., 164.));
            v.push(label(368., y, 152., "Formula", PAPER));
            v.push(mono(998., y, 120., "×", PAPER));
            v.extend(panes(1157., y - 100., 1.04, (u - 0.92) * 5.));
            v.push(label(1364., y, 152., "Trame", PAPER));
            let reveal = ease((u - 1.42) * 2.1);
            let byline = 700. + 54. * (1. - reveal);
            let logo = picture(ctx, "froment.png", 689., byline - 61., 78., 78.);
            v.push(svgr!(<g opacity={reveal}>
                <text x="588" y={byline} font-family="Fira Sans" font-size="66" fill="#c6c5cd">"By"</text>
                <rect x="686" y={byline-64.} width="84" height="84" fill="#159447"/>
                {logo}
                <text x="796" y={byline} font-family="Fira Sans" font-size="68" letter-spacing="-2.38" font-weight="700" fill="#f2f0f7">"Froment Software"</text>
            </g>));
            for i in 0..3 {
                v.push(rect(
                    0.,
                    1050. + i as f32 * 10.,
                    1920. * ease((u - 1.2 - i as f32 * 0.15) * 0.78),
                    10.,
                    RGB[i],
                ));
            }
        }
        svgr!(<svg width="1920" height="1080" viewBox="0 0 1920 1080" xmlns="http://www.w3.org/2000/svg">{v}</svg>)
    }
}
fn main() -> std::process::ExitCode {
    let dir = MediaDirectory::read_folder("assets").unwrap();
    let media = dir.process_media_source().unwrap();
    cli::new(
        &Reel,
        RenderOptions {
            media: Some(&media),
            load_system_fonts: false,
            default_font: "TeX Gyre Heros",
            video_encoder_options: EncoderOptions {
                preferred_encoder: Some("libx264"),
                codec_params: Some(&[("crf", "16"), ("preset", "fast")]),
                color_matrix: YuvMatrix::Bt709,
                ..Default::default()
            },
            ..Default::default()
        },
    )
    .default_output("Formula-Trame.mp4")
    .run()
}
