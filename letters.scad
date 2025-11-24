//
// Marquee letter with:
// - Solid back
// - Screw holes in back
// - Snap-fit/diffuser tabs near front
// - Wiring channel between letters
//
// Requires: OpenSCAD with text(), text_metrics(), offset()
//

// ------- MAIN PARAMETERS -------

// Letter & font
letter       = "a";      // force uppercase
font_name    = "Broadway";        // change as needed
font_size    = 120;             // text() size

// Body geometry
depth        = 25;              // total Z thickness
wall         = 3;               // wall thickness around LED cavity
back_thick   = 2;               // solid back plate thickness

// Screw holes (in back plate)
use_screws       = false;
screw_hole_d     = 4;           // through-hole diameter
screw_head_d     = 8;           // countersink/head recess diameter
screw_head_depth = 2;           // recess depth
screw_inset      = 10;          // inset from bounding box edges

// Diffuser / snap tabs (near front opening)
use_diffuser_tabs = true;
tab_height        = 3;          // Z height of tabs
tab_thickness     = 2;          // radial thickness of tab
tab_z_pos         = depth - tab_height;  // where tabs start (near front)

// Wiring channel between letters
use_wiring_channel = false;
wire_channel_d     = 8;         // diameter of wiring tunnel
wire_channel_z     = 8;         // center height of wiring tunnel from back


// ------- TOP-LEVEL CALL -------

marquee_letter(letter, font_name, font_size,
               depth, wall, back_thick);


// ------- MODULES -------

module marquee_letter(ch, font, size, depth, wall, back_t) {

    // Metrics for the glyph (bounding box)
    metrics   = text_metrics(ch, size=size, font=font, halign="center", valign="baseline");
    letter_w  = metrics.width;
    letter_h  = metrics.height;
    offset_x  = metrics.xoffset;
    offset_y  = metrics.yoffset;

    difference() {
        //
        // SOLID BODY: outer letter + back + added features
        //
        union() {
            // 1. Outer letter shell
            outer_letter(ch, font, size, depth);

            // 2. Solid back plate (flat, rectangular)
            back_plate(letter_w, letter_h, offset_x, offset_y, back_t);

            // 3. Diffuser / snap tabs near front
            if (use_diffuser_tabs)
                diffuser_tabs(ch, font, size, depth,
                              wall, tab_thickness, tab_height, tab_z_pos);
        }

        //
        // SUBTRACTIONS: LED cavity + screw holes + wiring channel
        //

        // 4. LED cavity (hollow interior)
        led_cavity(ch, font, size, depth, wall, back_t);

        // 5. Screw holes in the back
        if (use_screws)
            screw_holes(letter_w, letter_h, offset_x, offset_y,
                        back_t, screw_hole_d, screw_head_d,
                        screw_head_depth, screw_inset);

        // 6. Wiring channel through the side
        if (use_wiring_channel)
            wiring_channel(letter_w, letter_h, offset_x, offset_y,
                           wire_channel_d, wire_channel_z);
    }
}


// Outer 3D letter
module outer_letter(ch, font, size, depth) {
    linear_extrude(height = depth)
        text(ch,
             size   = size,
             font   = font,
             halign = "center",
             valign = "baseline");
}


// Flat solid back plate under the letter
module back_plate(w, h, ox, oy, back_t) {
    translate([ox, oy, 0])
        cube([w, h, back_t], center = false);
}


// LED cavity: shrunk 2D outline, starts above back_t
module led_cavity(ch, font, size, depth, wall, back_t) {
    translate([0, 0, back_t])
        linear_extrude(height = depth - back_t)
            offset(delta = -wall)
                text(ch,
                     size   = size,
                     font   = font,
                     halign = "center",
                     valign = "baseline");
}


// Screw holes: 4 holes near backplate corners
module screw_holes(w, h, ox, oy,
                   back_t, hole_d, head_d,
                   head_depth, inset) {

    // Through holes
    for (p = screw_positions(w, h, ox, oy, inset)) {
        translate([p[0], p[1], -0.1])  // go slightly below for clean cut
            cylinder(h = back_t + 5,
                     r = hole_d / 2,
                     $fn = 32);
    }

    // Head recess (countersink-ish cylinder)
    for (p = screw_positions(w, h, ox, oy, inset)) {
        translate([p[0], p[1], 0])
            cylinder(h = head_depth,
                     r = head_d / 2,
                     $fn = 32);
    }
}

// Helper: four positions for screws
function screw_positions(w, h, ox, oy, inset) = [
    [ox + inset,       oy + inset      ],
    [ox + w - inset,   oy + inset      ],
    [ox + inset,       oy + h - inset  ],
    [ox + w - inset,   oy + h - inset  ]
];


// Diffuser / snap tabs around cavity near the front
// Idea: make a shrunken version of the text outline and create
// a small inward "ring" at the top that the diffuser/snap-on front can catch.
module diffuser_tabs(ch, font, size, depth,
                     wall, tab_thickness, tab_height, tab_z_pos) {

    // Inner shape = cavity shape outline (offset -wall)
    // Outer shape = cavity + tab_thickness
    // Tabs = outer - inner, extruded only over small Z slice (tab_height)

    translate([0, 0, tab_z_pos])
        linear_extrude(height = tab_height) {
            difference() {
                offset(delta = -(wall - tab_thickness))
                    text(ch,
                         size   = size,
                         font   = font,
                         halign = "center",
                         valign = "baseline");

                offset(delta = -wall)
                    text(ch,
                         size   = size,
                         font   = font,
                         halign = "center",
                         valign = "baseline");
            }
        }
}


// Wiring channel through one side — simple cylindrical tunnel
// from outside into the interior, along X direction.
module wiring_channel(w, h, ox, oy,
                      chan_d, chan_z) {

    // We'll place the channel at mid-height on Y,
    // starting outside the left side, going across into the letter.
    y_mid = oy + h / 2;

    translate([ox - chan_d, y_mid, chan_z])
        rotate([0, 90, 0])  // lay cylinder along X axis
            cylinder(h = w + 2 * chan_d,
                     r = chan_d / 2,
                     $fn = 40);
}