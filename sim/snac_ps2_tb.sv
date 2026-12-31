`timescale 1ns/1ps
// snac_ps2_c64: PS/2 bytes and packets merged with hid_c64 events
module snac_ps2_tb;
	reg clk = 0, clk_in = 0, reset = 1;
	always #15.86 clk = ~clk;
	always #10.4  clk_in = ~clk_in;

	reg [4:0] typ = 5'h0F;
	reg kbd_new = 0, mv = 0, rdy = 0, en = 1;
	reg [7:0] code = 0;
	reg [2:0] btn = 0;
	reg signed [8:0] dx = 0, dy = 0;
	reg [10:0] hid_key = 0;
	reg [24:0] hid_mouse = 0;
	wire [10:0] key;
	wire [24:0] mouse;
	wire on;

	snac_ps2_c64 #(.MOUSE_GAP(64)) dut (.clk(clk), .reset(reset), .clk_in(clk_in), .snac_type(typ),
		.kbd_new(kbd_new), .kbd_code(code), .mouse_valid(mv), .mouse_btn(btn), .mouse_dx(dx),
		.mouse_dy(dy), .mouse_ready(rdy), .mouse_en(en), .hid_key(hid_key), .hid_mouse(hid_mouse),
		.ps2_key(key), .ps2_mouse(mouse), .snac_mouse_on(on));

	integer errors = 0, nk = 0, sum_x = 0, sum_y = 0;
	reg [9:0] log[0:31];
	reg kt = 0, mt = 0;
	always @(posedge clk) begin
		if (key[10] != kt) begin log[nk] = key[9:0]; nk = nk + 1; kt = key[10]; end
		if (mouse[24] != mt) begin
			mt = mouse[24];
			sum_x = sum_x + $signed(mouse[15:8]);
			sum_y = sum_y + $signed(mouse[23:16]);
			if ($signed(mouse[15:8]) > 31 || $signed(mouse[15:8]) < -31) errors = errors + 1;
		end
	end

	task check(input ok, input [255:0] what);
		if (!ok) begin errors = errors + 1; $display("FAIL: %0s", what); end
	endtask
	task send(input [7:0] c);
		begin
			@(posedge clk_in); code <= c; kbd_new <= 1;
			@(posedge clk_in); kbd_new <= 0;
			repeat (60) @(posedge clk);
		end
	endtask
	task packet(input signed [8:0] x, input signed [8:0] y, input [2:0] b);
		begin
			@(posedge clk_in); dx <= x; dy <= y; btn <= b; mv <= 1;
			@(posedge clk_in); mv <= 0;
			repeat (1000) @(posedge clk);
		end
	endtask

	initial begin
		repeat (8) @(posedge clk); reset = 0; repeat (8) @(posedge clk);

		send(8'hAA);                                    // BAT: not a key
		send(8'h1C); send(8'hF0); send(8'h1C);          // A down, up
		send(8'hE0); send(8'h75); send(8'hE0); send(8'hF0); send(8'h75);   // cursor up
		send(8'hE1); send(8'h14); send(8'h77); send(8'hE1);               // Pause
		send(8'hF0); send(8'h14); send(8'hF0); send(8'h77);
		check(nk == 4, "4 key events");
		check(log[0] == 10'h21C && log[1] == 10'h01C, "A make and break");
		check(log[2] == 10'h375 && log[3] == 10'h175, "extended make and break");

		// hid and PS/2 events in the same clocks: both arrive
		nk = 0;
		fork
			send(8'h29);
			begin repeat (3) @(posedge clk); hid_key <= {~hid_key[10], 10'h25A}; end
		join
		check(nk == 2, "no event lost");

		check(!on, "no mouse yet");
		packet(9'sd5, 9'sd5, 3'b001);
		check(sum_x == 0 && sum_y == 0, "ignored while not ready");
		rdy = 1; repeat (8) @(posedge clk);
		check(on, "mouse on");
		packet(9'sd100, -9'sd70, 3'b010);
		check(sum_x == 100 && sum_y == -70 && mouse[1:0] == 2'b10, "motion, right button");
		hid_mouse <= {~hid_mouse[24], 8'sd3, -8'sd4, 6'd0, 2'b01};
		repeat (200) @(posedge clk);
		check(sum_x == 96 && sum_y == -67 && mouse[1:0] == 2'b11, "Dock mouse added");

		// "PS/2 Mouse: Unplugged": no 1351, motion or buttons; the keyboard stays
		en = 0; repeat (200) @(posedge clk);
		check(!on && mouse[1:0] == 2'b01, "unplugged: PS/2 buttons released");
		packet(9'sd20, 9'sd20, 3'b011);
		check(sum_x == 96 && sum_y == -67, "unplugged: motion ignored");
		nk = 0; send(8'h1C);
		check(nk == 1, "unplugged: keyboard works");
		en = 1; repeat (200) @(posedge clk);
		check(on, "plugged again");

		typ = 5'h03; repeat (200) @(posedge clk);
		check(!on && mouse[1:0] == 2'b01, "SNES type: PS/2 buttons released");
		nk = 0; send(8'h1C);
		check(nk == 0, "SNES type: keyboard ignored");

		if (errors == 0) $display("snac_ps2: PASS"); else $display("snac_ps2: %0d errors", errors);
		$finish;
	end
endmodule
