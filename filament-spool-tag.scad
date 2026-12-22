// ============================================
// Filament Spool Tag v2
// Clip-on label for Bambu Lab refills (or any spool)
// so you know what's on a spool after the box is gone.
//
// - Tag with raised text. Print the tag body in the actual
//   filament (doubles as a colour swatch) and the text in a
//   contrasting colour with the AMS - see "part" below.
// - Attach with:
//     "clip" - (default) U-clip that pushes onto the edge of the
//              spool side: the outer rim, or the edge of one of
//              the side windows. No tools, re-usable when you swap
//              a refill. Prints standing on the clip spine, so NO
//              overhangs/supports.
//     "hole" - zip tie / string / key ring through a hole. Prints flat.
//
// flange_t default 3.5mm = Bambu Lab reusable spool side wall
// (two MakerWorld clip designers list 3.50 and 3.54mm). Print
// one tag and test the fit before printing a batch.
// AMS NOTE: the AMS rollers ride on the spool's outer rim, so a clip
// on the rim edge may bump/jam. For spools that go in the AMS, push
// the clip onto the edge of one of the side windows instead.
//
// Two-colour text (AMS): export part="body" and part="text"
// as two STLs, import both into Bambu Studio, answer "Yes"
// to "load as a single object with multiple parts", then set
// a filament per part. part="all" is for a quick preview or
// single-colour print.
//
// Printer: Bambu Lab P2S. No supports.
// Repo: github.com/johntondreau-png/opengrid-desk-mounts
// ============================================

/* [Label Text] */
// Big line: material / product
line1 = "PETG Basic";
// Second line (optional): colour name, "" to hide
line2 = "";
// Third line (optional): Bambu colour code for reordering, "" to hide
line3 = "";
// Font (Liberation Sans is available on MakerWorld)
font = "Liberation Sans:style=Bold";

/* [Tag Size] */
// Tag length (mm)
tag_l = 70;
// Tag height (mm)
tag_w = 28;
// Base plate thickness (mm)
base_t = 1.6;
// Raised text height (mm)
text_h = 0.8;
// Min space between text and tag edge (mm)
margin = 3;
// Corner radius (mm)
corner_r = 3;
// Text size line 1 (mm) - auto-shrinks if the text is too long
size1 = 9;
// Text size line 2 (mm)
size2 = 5;
// Text size line 3 (mm)
size3 = 3.5;

/* [Attachment] */
attach = "clip"; // [clip, hole, none]
// Spool flange thickness at the rim - MEASURE IT (mm)
flange_t = 3.5;
// Extra clearance on the clip gap (mm, negative = tighter grip)
clip_clear = 0.1;
// How far the clip grips onto the flange (mm)
clip_depth = 8;
// Clip length along the edge (mm). Short = fits a curved rim
// (200mm spool) and the side-window edges.
clip_len = 25;
// Clip arm wall thickness (mm)
clip_wall = 1.6;
// Hole diameter for zip tie / string (mm)
hole_d = 4.5;

/* [Part] */
part = "all"; // [all, body, text]

/* [Hidden] */
$fn = 48;
gap = flange_t + clip_clear;

// ---------- helpers ----------
module rounded_plate(l, w, t, r) {
    linear_extrude(height = t)
        offset(r = r) offset(delta = -r) square([l, w]);
}

// ---------- text ----------
module label_text() {
    text_x0 = (attach == "hole") ? hole_d + 4 : 0;
    // shrink any line that would not fit (bold Liberation Sans is
    // ~0.76 x size wide per character, measured)
    max_w = tag_l - text_x0 - 2 * margin;
    fit = function(str, sz) min(sz, max_w / (len(str) * 0.76));
    lines = [ for (s = [[line1, size1], [line2, size2], [line3, size3]])
                if (len(s[0]) > 0) [s[0], fit(s[0], s[1])] ];
    n = len(lines);
    spacing = 1.6;                      // gap between lines (mm)
    total = sum_sizes(lines) + spacing * (n - 1);
    cx = text_x0 + (tag_l - text_x0) / 2;
    top = tag_w / 2 + total / 2;
    for (i = [0 : n - 1]) {
        y = top - sum_sizes(lines, i) - spacing * i - lines[i][1];
        translate([cx, y, base_t])
            linear_extrude(height = text_h)
                text(lines[i][0], size = lines[i][1], font = font,
                     halign = "center", valign = "baseline");
    }
}

// sum of text sizes of the first k lines (all if k undefined)
function sum_sizes(lines, k) =
    let(m = is_undef(k) ? len(lines) : k)
    m == 0 ? 0 : lines[m - 1][1] + sum_sizes(lines, m - 1);

// ---------- clip ----------
// U-clip on the top long edge, modelled with the tag lying flat (Z up):
// a spine along the top edge plus a back arm parallel to the tag on the
// side AWAY from the text,
// leaving a slot of width `gap` for the flange. The whole part is then
// rotated onto the spine for printing (see bottom of file).
module clip() {
    x0 = (tag_l - clip_len) / 2;           // centred on the tag
    // spine along the top edge, running from the tag down past its back
    translate([x0, tag_w, -(gap + clip_wall)])
        cube([clip_len, clip_wall, base_t + gap + clip_wall]);
    // back arm, behind the tag (text is on the front), reaching down clip_depth
    translate([x0, tag_w + clip_wall - clip_depth, -(gap + clip_wall)])
        cube([clip_len, clip_depth, clip_wall]);
}

// ---------- tag ----------
module body() {
    difference() {
        union() {
            rounded_plate(tag_l, tag_w, base_t, corner_r);
            if (attach == "clip") {
                clip();
                // square off the bottom (printing) edge and run it down to
                // the bed for the full length, so nothing beside the short
                // clip starts printing in mid-air
                translate([0, tag_w - corner_r, 0])
                    cube([tag_l, corner_r + clip_wall, base_t]);
            }
        }
        if (attach == "hole")
            translate([hole_d / 2 + 2.5, tag_w / 2, -1])
                cylinder(d = hole_d, h = base_t + 2);
    }
}

module tag_parts() {
    if (part != "text") body();
    if (part != "body") label_text();
}

// ---------- print orientation ----------
if (attach == "clip")
    // stand on the outer face of the spine: slot opens upward, no overhangs
    translate([0, 0, tag_w + clip_wall]) rotate([-90, 0, 0]) tag_parts();
else
    tag_parts();
