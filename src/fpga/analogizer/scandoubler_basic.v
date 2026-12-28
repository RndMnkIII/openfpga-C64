// SPDX-License-Identifier: GPL-3.0-or-later
// Basic scandoubler: stores one line and shows it twice at twice the rate, with
// optional scanlines on the second copy. No filtering.
// clk must be exactly PIX_DIV times the pixel rate and phase-locked to it.
`default_nettype none
module scandoubler_basic #(
    parameter PIX_DIV = 8               // clk cycles per source pixel (even)
)(
    input  wire        clk,
    input  wire [1:0]  scanlines,       // 0 none, 1 25 %, 2 50 %, 3 75 %
    input  wire        hs_in,           // positive pulses
    input  wire        vs_in,
    input  wire        blank_in,
    input  wire [17:0] rgb_in,          // 6:6:6, what the DAC takes
    output reg         hs_out,
    output reg         vs_out,
    output reg  [17:0] rgb_out
);
    localparam PW = $clog2(PIX_DIV);

    reg [18:0] line [0:2047];           // two lines of up to 1024 pixels, {blank, rgb}
    reg        bank = 1'b0;
    reg        hs_d = 1'b0;
    reg [13:0] ic = 14'd0, len = 14'h3FFF, hsw = 14'd0;   // input line, in clk
    reg [13:0] oc = 14'd0;              // output line, in clk
    reg        second = 1'b0, vs_line = 1'b0;

    wire hs_rise = hs_in & ~hs_d;
    wire oc_end  = !second && (oc + 1'd1 >= {1'b0, len[13:1]});

    always @(posedge clk) begin
        hs_d <= hs_in;
        if (hs_rise) begin
            len <= ic + 1'd1;
            ic <= 14'd0;
            oc <= 14'd0;
            second <= 1'b0;
            bank <= ~bank;
            vs_line <= vs_in;
        end else begin
            if (~&ic) ic <= ic + 1'd1;
            if (oc_end) begin
                oc <= 14'd0;
                second <= 1'b1;
                vs_line <= vs_in;
            end else if (~&oc) oc <= oc + 1'd1;
        end
        if (hs_d & ~hs_in) hsw <= ic;
    end

    // one sample per pixel, in the middle of it
    always @(posedge clk)
        if (ic[PW-1:0] == PIX_DIV/2)
            line[{bank, ic[PW+9:PW]}] <= {blank_in, rgb_in};

    reg [18:0] q;
    always @(posedge clk) q <= line[{~bank, oc[PW+8:PW-1]}];

    reg        second_q, hs_q, vs_q;
    always @(posedge clk) begin
        second_q <= second;
        hs_q <= oc < {1'b0, hsw[13:1]};
        vs_q <= vs_line;
    end

    function [5:0] dim(input [5:0] c, input [1:0] mode);
        case (mode)
            2'd1: dim = {1'b0, c[5:1]} + {2'b00, c[5:2]};
            2'd2: dim = {1'b0, c[5:1]};
            2'd3: dim = {2'b00, c[5:2]};
            default: dim = c;
        endcase
    endfunction

    wire [1:0] sl = second_q ? scanlines : 2'd0;
    always @(posedge clk) begin
        hs_out <= hs_q;
        vs_out <= vs_q;
        rgb_out <= q[18] ? 18'd0 : {dim(q[17:12], sl), dim(q[11:6], sl), dim(q[5:0], sl)};
    end
endmodule
`default_nettype wire
