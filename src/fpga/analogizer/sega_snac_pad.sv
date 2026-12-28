// Sega pad on the SNAC port (analogizer.bin type 0x16): Mega Drive 3/6 buttons,
// Master System pad or Atari/C64 joystick, detected on the fly. DB9 wiring as in
// the openfpga-SMS core: see sega_snac_reader.sv.
//
// DB9 pins 1 and 2 arrive on cartridge bank 1, which also carries the DAC clock and
// blue bits, so the bank is turned to input only inside the horizontal front porch
// of the analog output: the DAC holds black there and sync and colour burst are
// still to come. The window is timed back from the next line sync, measured from
// the last line, so it does not depend on the picture window or on vertical
// blanking. The front porch is at least 2.4 us, half that at 31 kHz.
//
// Keys come out in Pocket order. Fire is B on a Mega Drive pad, button 1 on a
// Master System pad and the joystick button. Start+A (Mega Drive) or 1+2 (Master
// System) act as Select, as does Mode.
`default_nettype none

module sega_snac_pad #(
    parameter integer CLK_HZ   = 50_000_000,
    parameter integer LEAD_NS   = 2000, // window opens this long before line sync
    parameter integer SETTLE_NS = 1500  // bank 1 as input before sampling
) (
    input  wire        clk,
    input  wire        ena,
    input  wire        ce_pix,     // one clk pulse per pixel
    input  wire        hs,         // line and frame sync of the source, active high
    input  wire        vs,
    input  wire        out_hs,     // line sync of what the DAC is showing, active high

    input  wire  [7:6] bank1_in,
    input  wire        pin30_in,
    input  wire  [7:5] bank0_in,
    output wire        sel,        // DB9 pin 7, on pin31
    output wire        bank1_dir,  // 1: video output, 0: read window

    output reg  [15:0] keys
);
    localparam integer MHZ_X10 = CLK_HZ / 100_000;
    localparam [12:0] T_LEAD   = LEAD_NS * MHZ_X10 / 10_000;
    localparam [12:0] T_SETTLE = SETTLE_NS * MHZ_X10 / 10_000;

    reg [12:0] t = 13'd0, len = 13'h1FFF;
    reg [8:0]  w = 9'h1FF;          // clocks since the window opened
    reg        ohs_d = 1'b0, hs_d = 1'b0, vs_d = 1'b0;
    reg [8:0] vy = 9'd0;

    always @(posedge clk) begin
        ohs_d <= out_hs;
        if (out_hs & ~ohs_d) begin
            len <= t + 13'd1;
            t <= 13'd0;
        end else if (~&t) t <= t + 13'd1;

        if (t + T_LEAD == len) w <= 9'd0;
        else if (~&w)          w <= w + 9'd1;

        if (ce_pix) begin
            hs_d <= hs;
            vs_d <= vs;
            if (vs & ~vs_d)      vy <= 9'd0;
            else if (hs & ~hs_d) vy <= vy + 9'd1;
        end
    end

    wire up_n, down_n, left_n, right_n, a_n, b_n, c_n, start_n;
    wire x_n, y_n, z_n, mode_n, six_button, md_pad;

    sega_snac_reader reader (
        .clk(clk), .rst(1'b0), .ena(ena), .ce_pix(ce_pix), .HS(hs), .vy(vy),
        .snac_ch1(w == 9'd0), .snac_cap(w == T_SETTLE[8:0]), .snac_ch2(w == T_SETTLE[8:0] + 9'd2),
        .bank1_in({bank1_in, 6'd0}), .pin30_in(pin30_in),
        .bank0_7_in(bank0_in[7]), .bank0_6_in(bank0_in[6]), .bank0_5_in(bank0_in[5]),
        .sel(sel), .bank1_dir(bank1_dir),
        .up_n(up_n), .down_n(down_n), .left_n(left_n), .right_n(right_n),
        .a_n(a_n), .b_n(b_n), .c_n(c_n), .start_n(start_n),
        .x_n(x_n), .y_n(y_n), .z_n(z_n), .mode_n(mode_n),
        .six_button(six_button), .md_pad(md_pad)
    );

    // Select chord: once both are down it lasts until both are up, so that neither
    // button reaches the core on its own while they are being released
    wire chord_both = md_pad ? ~start_n & ~a_n   : ~b_n & ~c_n;
    wire chord_any  = md_pad ? ~start_n | ~a_n   : ~b_n | ~c_n;
    reg  chord = 1'b0;

    always @(posedge clk) begin
        if (!ena || !chord_any) chord <= 1'b0;
        else if (chord_both)    chord <= 1'b1;

        keys <= 16'd0;
        if (ena) begin
            keys[0]  <= ~up_n;
            keys[1]  <= ~down_n;
            keys[2]  <= ~left_n;
            keys[3]  <= ~right_n;
            keys[4]  <= ~b_n & ~(~md_pad & (chord | chord_both));
            keys[5]  <= ~c_n & ~(~md_pad & (chord | chord_both));
            keys[6]  <= ~a_n & ~(chord | chord_both);
            keys[7]  <= ~x_n;
            keys[8]  <= ~y_n;
            keys[9]  <= ~z_n;
            keys[14] <= chord | chord_both | ~mode_n;
            keys[15] <= ~start_n & ~(chord | chord_both);
        end
    end
endmodule
`default_nettype wire
