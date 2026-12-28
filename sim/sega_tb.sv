// Sega pad on SNAC: Mega Drive 3/6 button pad, Master System pad and joystick models
`timescale 1ns/1ps
module sega_tb;
    reg clk = 0; always #7.93 clk = ~clk;          // 63.05 MHz
    reg ena = 0, ce = 0, hs = 0, vs = 0, porch = 0;
    integer kind = 0;                              // 0 SMS/joystick, 3, 6
    reg up=0, down=0, left=0, right=0, a=0, b=0, c=0, start=0, x=0, y=0, z=0, mode=0;

    wire sel, b1dir;
    wire [15:0] keys;

    // Mega Drive 6 button counter: falling edges of SEL, cleared after 1.5 ms high
    integer falls = 0; time t_high = 0; reg sel_d = 1;
    always @(posedge clk) begin
        sel_d <= sel;
        if (sel_d & ~sel) falls <= falls + 1;
        if (~sel_d & sel) t_high <= $time;
        if (sel && sel_d && $time - t_high > 1500000) falls <= 0;
    end

    reg [5:0] pin;   // DB9 pins {9, 6, 4, 3, 2, 1}, low = pressed
    always @(*) begin
        pin = ~{c, b, right, left, down, up};
        if (kind != 0 && !sel) pin = {~start, ~a, 2'b00, ~down, ~up};
        if (kind == 6 && !sel && falls == 3) pin[3:0] = 4'b0000;
        if (kind == 6 &&  sel && falls == 3) pin[3:0] = ~{mode, x, y, z};
        if (kind == 6 && !sel && falls == 4) pin[3:0] = 4'b1111;
    end
    // the bank only shows the pad once it has been an input for 1 us
    time t_in = 0; reg dir_d = 1;
    always @(posedge clk) begin
        dir_d <= b1dir;
        if (dir_d & ~b1dir) t_in <= $time;
    end
    wire ok = !b1dir && $time - t_in > 1000;
    wire [7:6] bank1 = ok ? {pin[1], pin[0]} : 2'b11;

    sega_snac_pad #(.CLK_HZ(63_055_908)) dut (
        .clk(clk), .ena(ena), .ce_pix(ce), .hs(hs), .vs(vs), .out_hs(hs),
        .bank1_in(bank1), .pin30_in(pin[2]), .bank0_in({pin[4], pin[3], pin[5]}),
        .sel(sel), .bank1_dir(b1dir), .keys(keys));

    // PAL raster: 504 pixels of 8 clocks, 312 lines; picture ends at dot 491, sync at dot 10
    integer div = 0, dot = 0, line = 0, errors = 0, windows_bad = 0;
    always @(posedge clk) begin
        ce <= 0;
        if (div == 7) begin
            div <= 0; ce <= 1;
            if (dot == 503) begin dot <= 0; line <= line == 311 ? 0 : line + 1; end
            else dot <= dot + 1;
        end else div <= div + 1;
        hs <= dot >= 10 && dot < 48;
        vs <= line >= 307 && line < 311;
        porch <= dot >= 491 || dot < 10;
        if (!b1dir && !porch && $time > 200000) windows_bad <= windows_bad + 1;
    end

    task check(input [15:0] want, input [8*24-1:0] what);
        begin
            repeat (3 * 312 * 504 * 8) @(posedge clk);
            if (keys !== want) begin
                $display("FAIL kind %0d %0s: keys %h, want %h", kind, what, keys, want);
                errors = errors + 1;
            end
        end
    endtask
    task release_all; {up,down,left,right,a,b,c,start,x,y,z,mode} = 0; endtask

    integer i;
    initial begin
        ena = 1;
        for (i = 0; i < 3; i = i + 1) begin
            kind = i == 0 ? 0 : i == 1 ? 3 : 6;
            release_all; check(16'h0000, "idle");
            up = 1;    check(16'h0001, "up");    release_all;
            down = 1;  check(16'h0002, "down");  release_all;
            left = 1;  check(16'h0004, "left");  release_all;
            right = 1; check(16'h0008, "right"); release_all;
            b = 1;     check(16'h0010, "fire");  release_all;
            c = 1;     check(16'h0020, "fire 2"); release_all;
            if (kind == 0) begin
                b = 1; c = 1; check(16'h4000, "1+2 = select");
                c = 0;        check(16'h4000, "one released");
                release_all;  check(16'h0000, "both released");
            end else begin
                a = 1;     check(16'h0040, "A");     release_all;
                start = 1; check(16'h8000, "start"); release_all;
                start = 1; a = 1; check(16'h4000, "start+A = select");
                a = 0;            check(16'h4000, "one released");
                release_all;      check(16'h0000, "both released");
            end
            if (kind == 6) begin
                x = 1; check(16'h0080, "X");    release_all;
                y = 1; check(16'h0100, "Y");    release_all;
                z = 1; check(16'h0200, "Z");    release_all;
                mode = 1; check(16'h4000, "mode"); release_all;
            end
        end
        ena = 0; check(16'h0000, "disabled");
        if (windows_bad) begin $display("FAIL: bank 1 input outside the front porch (%0d clocks)", windows_bad); errors = errors + 1; end
        if (errors == 0) $display("PASS sega pad");
        else $display("%0d errors", errors);
        $finish;
    end
endmodule
