// C64_MiSTer's rtl/iec_drive/iec_drive.sv with the 6502 and one VIA moved out, shared by the 1541
// and the 1581: docs/architecture.md, "Shared drive CPU". Keep in step with the original.
//-------------------------------------------------------------------------------
//
// C1541/C1581 selector
// (C) 2021 Alexey Melnikov
//
//-------------------------------------------------------------------------------

module iec_drive #(parameter PARPORT=1,DUALROM=1,DRIVES=2)
(
	//clk ports
	input         clk,
	input   [N:0] reset,
	input         ce,

	input         pause,

	input   [N:0] img_mounted,
	input         img_readonly,
	input  [31:0] img_size,
	
	// 01 - 1541 real GCR mode (G64,D64)
	// 10 - 1581 (D81)
	// 00 - Unused (formerly 1541 emulated GCR D64)
	input   [1:0] img_type,
	input   [2:0] drive_rpm,
	input         drive_wobble,

	output  [N:0] led,
	output wire [7:0] out_track[NDR],
	output wire [N:0] out_we,
	output        disk_ready,

	input         iec_atn_i,
	input         iec_data_i,
	input         iec_clk_i,
	output        iec_data_o,
	output        iec_clk_o,

	// parallel bus
	input         par_force,
	input   [7:0] par_data_i,
	input         par_stb_i,
	output  [7:0] par_data_o,
	output        par_stb_o,

	//clk_sys ports
	input         clk_sys,

	output [31:0] sd_lba[NDR],
	output  [5:0] sd_blk_cnt[NDR],
	output  [N:0] sd_rd,
	output  [N:0] sd_wr,
	input   [N:0] sd_ack,
	input  [13:0] sd_buff_addr,
	input   [7:0] sd_buff_dout,
	output  [7:0] sd_buff_din[NDR],
	input         sd_buff_wr,

	input  [15:0] rom_addr,
	input   [7:0] rom_data,
	input         rom_wr,
	input         rom_std,

	input         DDRAM_BUSY,
	output  [7:0] DDRAM_BURSTCNT,
	output [28:0] DDRAM_ADDR,
	input  [63:0] DDRAM_DOUT,
	input         DDRAM_DOUT_READY,
	output        DDRAM_RD,
	output        DDRAM_WE,
	output [63:0] DDRAM_DIN,
	output  [7:0] DDRAM_BE
	);

localparam NDR = (DRIVES < 1) ? 1 : (DRIVES > 4) ? 4 : DRIVES;
localparam N   = NDR - 1;

reg [N:0] dtype[2];
always @(posedge clk_sys) for(int i=0; i<NDR; i=i+1) if(img_mounted[i] && img_size) {dtype[1][i],dtype[0][i]} <= img_type;

assign led          = c1581_led       | c1541_led;
assign iec_data_o   = c1581_iec_data  & c1541_iec_data;
assign iec_clk_o    = c1581_iec_clk   & c1541_iec_clk;
assign par_stb_o    = c1581_stb_o     & c1541_stb_o;
assign par_data_o   = c1581_par_o     & c1541_par_o;

always_comb for(int i=0; i<NDR; i=i+1) begin
	sd_buff_din[i] = (dtype[1][i] ? c1581_sd_buff_dout[i] : c1541_sd_buff_dout[i] );
	sd_lba[i]      = (dtype[1][i] ? c1581_sd_lba[i] << 1  : c1541_sd_lba[i]       );
	sd_rd[i]       = (dtype[1][i] ? c1581_sd_rd[i]        : c1541_sd_rd[i]        );
	sd_wr[i]       = (dtype[1][i] ? c1581_sd_wr[i]        : c1541_sd_wr[i]        );
	sd_blk_cnt[i]  = (dtype[1][i] ? 6'd1                  : c1541_sd_blk_cnt[i]   );
end

wire        c1541_iec_data, c1541_iec_clk, c1541_stb_o;
wire  [7:0] c1541_par_o;
wire  [N:0] c1541_led;
wire  [6:0] c1541_out_track[NDR];
wire  [N:0] c1541_out_we;
wire  [7:0] c1541_sd_buff_dout[NDR];
wire [31:0] c1541_sd_lba[NDR];
wire  [N:0] c1541_sd_rd, c1541_sd_wr;
wire  [5:0] c1541_sd_blk_cnt[NDR];

wire  [7:0] c1581_out_track[NDR];
wire  [N:0] c1581_out_we;

always_comb for(int i=0; i<NDR; i=i+1) begin
	out_track[i] = dtype[1][i] ? c1581_out_track[i] : {1'b0, c1541_out_track[i]};
	out_we[i]    = dtype[1][i] ? c1581_out_we[i]    : c1541_out_we[i];
end

// One 6502 and one VIA serve whichever drive the mounted image asks for: the two never
// run together. Only valid with one drive.
initial if (NDR != 1) $error("iec_drive: the shared drive CPU supports one drive only");

reg [1:0] m81_s;
reg [9:0] swap_rst = 0;   // holds the CPU and VIA in reset after a change of drive
always @(posedge clk) begin
	m81_s <= {m81_s[0], dtype[1][0]};
	if(m81_s[1] != m81_s[0]) swap_rst <= '1;
	else if(swap_rst != 0)   swap_rst <= swap_rst - 1'd1;
end
wire m81 = m81_s[1];

wire [30:0] shr41, shr81;
wire        rise41, fall41, rise81, fall81;

wire  [7:0] cpu_di, via_pa_i, via_pb_i;
wire        cpu_irq_n, cpu_so_n, via_cs, via_ca1_i, via_ca2_i, via_cb1_i, via_cb2_i;
assign {cpu_di, cpu_irq_n, cpu_so_n, via_cs, via_pa_i, via_pb_i, via_ca1_i, via_ca2_i, via_cb1_i, via_cb2_i} =
	m81 ? shr81 : shr41;

wire [23:0] cpu_a;
wire  [7:0] cpu_do;
wire        cpu_rw;

wire        via_rise  = m81 ? rise81 : rise41;
wire        via_fall  = m81 ? fall81 : fall41;
wire        c1541_reset_s, c1581_reset_s;
wire        shr_reset = |swap_rst | (m81 ? c1581_reset_s : c1541_reset_s);
iecdrv_sync r41_sync(clk, reset[0] |  dtype[1][0], c1541_reset_s);
iecdrv_sync r81_sync(clk, reset[0] | ~dtype[1][0], c1581_reset_s);

T65 cpu
(
	.mode(2'b00),
	.res_n(~shr_reset),
	.enable(via_fall),
	.clk(clk),
	.rdy(1'b1),
	.abort_n(1'b1),
	.irq_n(cpu_irq_n),
	.nmi_n(1'b1),
	.so_n(cpu_so_n),
	.r_w_n(cpu_rw),
	.A(cpu_a),
	.DI(cpu_di),
	.DO(cpu_do)
);

wire [7:0] via_do, via_pa_o, via_pa_t, via_pb_o, via_pb_t;
wire       via_ca2_o, via_ca2_t, via_cb1_o, via_cb1_t, via_cb2_o, via_cb2_t, via_irq;

iecdrv_via6522 via
(
	.clock(clk),
	.rising(via_rise),
	.falling(via_fall),
	.reset(shr_reset),

	.addr(cpu_a[3:0]),
	.wen(~cpu_rw & via_cs),
	.ren(cpu_rw & via_cs),
	.data_in(cpu_do),
	.data_out(via_do),

	.port_a_o(via_pa_o),
	.port_a_t(via_pa_t),
	.port_a_i(via_pa_i),

	.port_b_o(via_pb_o),
	.port_b_t(via_pb_t),
	.port_b_i(via_pb_i),

	.ca1_i(via_ca1_i),

	.ca2_o(via_ca2_o),
	.ca2_t(via_ca2_t),
	.ca2_i(via_ca2_i),

	.cb1_o(via_cb1_o),
	.cb1_t(via_cb1_t),
	.cb1_i(via_cb1_i),

	.cb2_o(via_cb2_o),
	.cb2_t(via_cb2_t),
	.cb2_i(via_cb2_i),

	.irq(via_irq)
);

// the drive that is off sees reads only
wire [71:0] shr_bus41 = {cpu_a[15:0], cpu_do, cpu_rw |  m81, via_do, via_pa_o, via_pa_t, via_pb_o, via_pb_t,
                         via_ca2_o, via_ca2_t, via_cb1_o, via_cb1_t, via_cb2_o, via_cb2_t, via_irq};
wire [71:0] shr_bus81 = {cpu_a[15:0], cpu_do, cpu_rw | ~m81, via_do, via_pa_o, via_pa_t, via_pb_o, via_pb_t,
                         via_ca2_o, via_ca2_t, via_cb1_o, via_cb1_t, via_cb2_o, via_cb2_t, via_irq};

c1541_multi #(.PARPORT(PARPORT), .DUALROM(DUALROM), .DRIVES(DRIVES)) c1541
(
	.shr_i(shr_bus41),
	.shr_o(shr41),
	.via_rise(rise41),
	.via_fall(fall41),

	.clk(clk),
	.reset(reset | dtype[1]),
	.ce(ce),

	.gcr_mode(dtype[0]),

	.iec_atn_i (iec_atn_i),
	.iec_data_i(iec_data_i & c1581_iec_data),
	.iec_clk_i (iec_clk_i  & c1581_iec_clk),
	.iec_data_o(c1541_iec_data),
	.iec_clk_o (c1541_iec_clk),

	.led(c1541_led),
	.out_track(c1541_out_track),
	.out_we(c1541_out_we),
	.disk_ready(disk_ready),

	.par_force(par_force),
	.par_data_i(par_data_i),
	.par_stb_i(par_stb_i),
	.par_data_o(c1541_par_o),
	.par_stb_o(c1541_stb_o),

	.clk_sys(clk_sys),
	.pause(pause),

	.rom_addr(rom_addr[14:0]),
	.rom_data(rom_data),
	.rom_wr(~rom_addr[15] & rom_wr),
	.rom_std(rom_std),

	.img_mounted(img_mounted),
	.img_size(img_size),
	.img_readonly(img_readonly),
	.drive_rpm(drive_rpm),
	.drive_wobble(drive_wobble),

	.sd_lba(c1541_sd_lba),
	.sd_blk_cnt(c1541_sd_blk_cnt),
	.sd_rd(c1541_sd_rd),
	.sd_wr(c1541_sd_wr),
	.sd_ack(sd_ack),
	.sd_buff_addr(sd_buff_addr),
	.sd_buff_dout(sd_buff_dout),
	.sd_buff_din(c1541_sd_buff_dout),
	.sd_buff_wr(sd_buff_wr),

	.DDRAM_BUSY(DDRAM_BUSY),
	.DDRAM_BURSTCNT(DDRAM_BURSTCNT),
	.DDRAM_ADDR(DDRAM_ADDR),
	.DDRAM_DOUT(DDRAM_DOUT),
	.DDRAM_DOUT_READY(DDRAM_DOUT_READY),
	.DDRAM_RD(DDRAM_RD),
	.DDRAM_WE(DDRAM_WE),
	.DDRAM_DIN(DDRAM_DIN),
	.DDRAM_BE(DDRAM_BE)
	);


wire        c1581_iec_data, c1581_iec_clk, c1581_stb_o;
wire  [7:0] c1581_par_o;
wire  [N:0] c1581_led;
wire  [7:0] c1581_sd_buff_dout[NDR];
wire [31:0] c1581_sd_lba[NDR];
wire  [N:0] c1581_sd_rd, c1581_sd_wr;

c1581_multi #(.PARPORT(PARPORT), .DUALROM(DUALROM), .DRIVES(DRIVES)) c1581
(
	.shr_i(shr_bus81),
	.shr_o(shr81),
	.via_rise(rise81),
	.via_fall(fall81),

	.clk(clk),
	.reset(reset | ~dtype[1]),
	.ce(ce),

	.iec_atn_i (iec_atn_i),
	.iec_data_i(iec_data_i & c1541_iec_data),
	.iec_clk_i (iec_clk_i  & c1541_iec_clk),
	.iec_fclk_i (1),
	.iec_data_o(c1581_iec_data),
	.iec_clk_o (c1581_iec_clk),

	.act_led(c1581_led),
	.out_track(c1581_out_track),
	.out_we(c1581_out_we),

	.par_data_i(par_data_i),
	.par_stb_i(par_stb_i),
	.par_data_o(c1581_par_o),
	.par_stb_o(c1581_stb_o),

	.clk_sys(clk_sys),
	.pause(pause),

	.rom_addr(rom_addr[14:0]),
	.rom_data(rom_data),
	.rom_wr(rom_addr[15] & rom_wr),
	.rom_std(rom_std),

	.img_mounted(img_mounted),
	.img_size(img_size),
	.img_readonly(img_readonly),

	.sd_lba(c1581_sd_lba),
	.sd_rd(c1581_sd_rd),
	.sd_wr(c1581_sd_wr),
	.sd_ack(sd_ack),
	.sd_buff_addr(sd_buff_addr[8:0]),
	.sd_buff_dout(sd_buff_dout),
	.sd_buff_din(c1581_sd_buff_dout),
	.sd_buff_wr(sd_buff_wr)
);

endmodule
