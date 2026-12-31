// SPDX-License-Identifier: GPL-2.0-or-later
//
// snac_ps2_c64.sv - PS/2 keyboard and mouse on the Analogizer SNAC port, merged
// with hid_c64 (Dock, pad and on-screen keyboard) into the MiSTer-style ps2_key
// and ps2_mouse words that fpga64_keyboard and c1351 decode.
//
//  * PS/2 keyboards already send set 2 codes: E0/F0 prefixes are decoded and the
//    code is passed on, no translation table.
//  * Mouse motion of both sources is added up and reported at most once per
//    MOUSE_GAP, +-31 counts per report (c1351 adds 6 bits). PS/2 +Y is up, as in
//    ps2_mouse: no inversion.
//  * snac_mouse_on must select the 1351 on the pot lines (status[27:26]).
//  * mouse_en low unplugs the PS/2 mouse from the C64: no 1351, motion or buttons.
//
// Inputs from the Analogizer wrapper are in clk_in; everything else in clk.

`default_nettype none

module snac_ps2_c64 #(
	parameter KEY_GAP   = 16,       // clocks between key events
	parameter MOUSE_GAP = 32768     // clocks between mouse reports (~1 ms)
) (
	input  wire              clk,
	input  wire              reset,

	// Analogizer wrapper, clk_in domain
	input  wire              clk_in,
	input  wire        [4:0] snac_type,      // quasi-static
	input  wire              kbd_new,        // one-clk pulse
	input  wire        [7:0] kbd_code,
	input  wire              mouse_valid,    // one-clk pulse
	input  wire        [2:0] mouse_btn,      // {middle, right, left}
	input  wire signed [8:0] mouse_dx,       // + right
	input  wire signed [8:0] mouse_dy,       // + up
	input  wire              mouse_ready,    // level
	input  wire              mouse_en,       // "PS/2 Mouse" setting, clk domain

	// from hid_c64, clk domain
	input  wire       [10:0] hid_key,
	input  wire       [24:0] hid_mouse,

	// to c64_top
	output reg        [10:0] ps2_key,
	output reg        [24:0] ps2_mouse,
	output wire              snac_mouse_on
);

/* ---------------------------------- CDC ----------------------------------- */

reg        k_tgl = 1'b0, m_tgl = 1'b0;
reg  [7:0] k_code;
reg  [2:0] m_btn;
reg signed [8:0] m_dx, m_dy;

always @(posedge clk_in) begin
	if (kbd_new) begin
		k_code <= kbd_code;
		k_tgl  <= ~k_tgl;
	end
	if (mouse_valid) begin
		m_btn <= mouse_btn;
		m_dx  <= mouse_dx;
		m_dy  <= mouse_dy;
		m_tgl <= ~m_tgl;
	end
end

reg [2:0] k_s = 3'd0, m_s = 3'd0;
reg [1:0] rdy_s = 2'd0;
reg [4:0] type_s0 = 5'd0, type_s1 = 5'd0;

always @(posedge clk) begin
	k_s     <= {k_s[1:0], k_tgl};
	m_s     <= {m_s[1:0], m_tgl};
	rdy_s   <= {rdy_s[0], mouse_ready};
	type_s0 <= snac_type;
	type_s1 <= type_s0;
end

wire k_pulse = k_s[2] ^ k_s[1];
wire m_pulse = m_s[2] ^ m_s[1];
wire ps2_en  = type_s1 >= 5'h0C && type_s1 <= 5'h0F;   // PS/2 K&M types

assign snac_mouse_on = ps2_en && rdy_s[1] && mouse_en;

/* -------------------------------- Keyboard -------------------------------- */

reg       ext, brk;
reg [2:0] skip;                  // bytes left of the E1 (Pause) sequence
reg       sn_pend, hid_pend, hid_t;
reg [9:0] sn_ev, hid_ev;         // {pressed, E0, code}
reg [7:0] kgap;

// keyboard replies (BAT, ACK, resend, errors) are not keys
wire reply = k_code == 8'h00 || k_code == 8'hAA || k_code == 8'hFA ||
             k_code == 8'hFC || k_code == 8'hFE || k_code == 8'hFF;

initial ps2_key = 11'd0;

always @(posedge clk) begin
	if (reset) begin
		ext <= 1'b0; brk <= 1'b0; skip <= 3'd0;
		sn_pend <= 1'b0; hid_pend <= 1'b0; kgap <= 8'd0;
		hid_t <= hid_key[10];
	end else begin
		if (kgap != 8'd0) kgap <= kgap - 8'd1;
		else if (sn_pend) begin
			ps2_key <= {~ps2_key[10], sn_ev};
			sn_pend <= 1'b0;
			kgap <= 8'(KEY_GAP - 1);
		end else if (hid_pend) begin
			ps2_key <= {~ps2_key[10], hid_ev};
			hid_pend <= 1'b0;
			kgap <= 8'(KEY_GAP - 1);
		end

		// new events are latched after the send, so none is lost on a collision
		hid_t <= hid_key[10];
		if (hid_key[10] != hid_t) begin
			hid_ev <= hid_key[9:0];
			hid_pend <= 1'b1;
		end

		if (!ps2_en) begin
			ext <= 1'b0; brk <= 1'b0; skip <= 3'd0;
		end else if (k_pulse) begin
			if (skip != 3'd0)         skip <= skip - 3'd1;
			else if (k_code == 8'hE1) skip <= 3'd7;
			else if (k_code == 8'hE0) ext <= 1'b1;
			else if (k_code == 8'hF0) brk <= 1'b1;
			else begin
				ext <= 1'b0;
				brk <= 1'b0;
				if (!reply) begin
					sn_ev <= {~brk, ext, k_code};
					sn_pend <= 1'b1;
				end
			end
		end
	end
end

/* ---------------------------------- Mouse --------------------------------- */

reg signed [11:0] acc_x, acc_y;
reg         [1:0] sn_btn, hid_btn, btn_sent;
reg               hid_mt;
reg        [15:0] mgap;

function signed [11:0] clamp(input signed [11:0] v, input signed [11:0] lim);
	clamp = (v > lim) ? lim : (v < -lim) ? -lim : v;
endfunction

initial ps2_mouse = 25'd0;

always @(posedge clk) begin
	reg signed [11:0] nx, ny, sx, sy;
	reg         [1:0] btn;
	if (reset) begin
		acc_x <= 0; acc_y <= 0;
		sn_btn <= 2'd0; hid_btn <= 2'd0; btn_sent <= 2'd0;
		mgap <= 16'd0;
		hid_mt <= hid_mouse[24];
	end else begin
		nx = acc_x;
		ny = acc_y;
		btn = hid_btn | (snac_mouse_on ? sn_btn : 2'd0);

		if (mgap != 16'd0) mgap <= mgap - 16'd1;
		else if (nx != 0 || ny != 0 || btn != btn_sent) begin
			sx = clamp(nx, 12'sd31);
			sy = clamp(ny, 12'sd31);
			nx = nx - sx;
			ny = ny - sy;
			ps2_mouse <= {~ps2_mouse[24], sy[7:0], sx[7:0], 6'd0, btn};
			btn_sent <= btn;
			mgap <= 16'(MOUSE_GAP - 1);
		end

		hid_mt <= hid_mouse[24];
		if (hid_mouse[24] != hid_mt) begin
			nx = nx + $signed(hid_mouse[15:8]);
			ny = ny + $signed(hid_mouse[23:16]);
			hid_btn <= hid_mouse[1:0];
		end
		if (m_pulse && snac_mouse_on) begin
			nx = nx + m_dx;
			ny = ny + m_dy;
			sn_btn <= m_btn[1:0];
		end
		acc_x <= clamp(nx, 12'sd1023);
		acc_y <= clamp(ny, 12'sd1023);
	end
end

endmodule

`default_nettype wire
