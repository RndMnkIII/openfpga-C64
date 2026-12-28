//This module encapsulates all Analogizer adapter signals
// Original work by @RndMnkIII. With code modules from @MikeSimonson, @Mist-Project, @RandyS, @jotego, Scott Larson,  @tomasz and others.
// Releases:
// * 1.0 [01/01/2024] Initial RGBS output mode
// * 1.1              Added SOG modes: RGsB, YPbPt
// * 1.2              Added Mike Simon Y/C module, Scandoubler SVGA Mist module.
// * 1.3 [11/02/2025] Added Bridge interface to directly access to the Analogizer settings, now returns the settings. Added NES SNAC Zapper support.
// * 1.4 [20/08/2026] Added PS/2 Keyboard and Mouse support (hook) + NES/SNES/DB15 SNAC game adapter. Needs custom SNAC adapter. Analogizer global enable/disable is read from configuration file.

// *** Analogizer R.3 adapter ***
// * WHEN SOG SWITCH IS IN ON POSITION, OUTPUTS CSYNC ON G CHANNEL
// # WHEN YPbPr VIDEO OUTPUT IS SELECTED, Y->G, Pr->R, Pb->B
//Pin mappings:                                               VGA CONNECTOR                                                                                          USB3 TYPE A FEMALE CONNECTOR (SNAC)
//                        ______________________________________________________________________________________________________________________________________________________________________________________________________
//                       /                              VS  HS          R#  G*# B#                                                                  1      2       3       4      5       6       7       8       9              \
//                       |                              |   |           |   |   |                                                                 VBUS   D-      D+      GND     RX-     RX+     GND_D   TX-     TX+             |
//FUNCTION:              |                              |   |           |   |   |                                                                 +5V    OUT1    OUT2    GND     IO3     IN4     IO5     IO6     IN7             |
//                       |  A                           |   |           |   |   |                                                                          ^       ^              ^       |       ^       ^       |              |
//                       |  N             SOG           |   |           |   |   |                                                                          |       |              V       V       V       V       V              |
//                       |  A           -------         |   |           |   |   |                                                                                                                                                |
//                       |  O    OFF   |   S   |--GND   |   |         +------------+                                                                                                                                             |
//                       |  L          |   W   |        |   |   SYNC  |            |                                                                                                                                             |
//  PIN DIR:             |  G          |   I   +--------------------->|            |---------------------------------------------------------------------------------------------------------+                                   |
//  ^ OUTPUT             |  I          |   T   |        |   |         |  RGB DAC   |                                                                                                         |                                   |
//  V INPUT              |  Z          |   C   |        |   |         |            |===================================================================++                                    |                                   |
//                       |  E    ON ===|   H   |--------+   |         +------------+                                                                   ||                                    |                                   |
//                       |  R           -------         |   |            ||  |   | /BLANK                                                              ||                                    |                                   |
//                       |                              |   +--------+   ||  |   +------------------------------------------------------------------+  ||                                    |                                   |                                  |
//                       |  R                           +------+     |   ||  +===============================++                                     |  ||                                    |                                   |
//                       |  2                                  |     |   ||                                  ||                                     |  ||                                    |                                   |
//                       |     CONF.B        IO5V       ---    |     |   \\================================  \\================================     |  \\================================   VID               IO3^  IO6^         |
//                       |     CONF.A   IN4  ---  IN7   IO3V   VS    HS    R0    R1    R2    R3    R4    R5    G0    G1    G2    G3    G4    G5   /BLK   B0    B1    B2    B3    B4    B5   CLK  OUT1   OUT2  IO5^  IO6V         |
//                       |      __3.3V__ |___ | __ |_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____^__GND__    |
//POCKET                 |     /         V    V    V     V     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     ^     V       \   |
//CARTRIDGE PIN #:       \____|     1    2    3    4     5     6     7     8     9    10    11    12    13    14    15    16    17    18    19    20    21    22    23    24    25    26    27    28    29    30    31   32  |___/
//                             \_________|____|____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_____|_______/
//Pocket Pin Name:                       |    |    |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank0[7] --------------------+    |    |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank0[6] -------------------------+    |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank0[5] ------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank0[4] ------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[0] ------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[1] ------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[2] ------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[3] ------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[4] ------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[5] ------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[6] ------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank3[7] ------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//------------------                                                                                           |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[0] ------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[1] ------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[2] ------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[3] ------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[4] ------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[5] ------------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[6] ------------------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |     |
//cart_tran_bank2[7] ------------------------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |     |     |
//------------------                                                                                                                                           |     |     |     |     |     |     |     |     |     |
//cart_tran_bank1[0] ------------------------------------------------------------------------------------------------------------et_sw------------------------------+     |     |     |     |     |     |     |     |     |
//cart_tran_bank1[1] ------------------------------------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |     |
//cart_tran_bank1[2] ------------------------------------------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |     |
//cart_tran_bank1[3] ------------------------------------------------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |     |
//cart_tran_bank1[4] ------------------------------------------------------------------------------------------------------------------------------------------------------------------+     |     |     |     |     |
//cart_tran_bank1[5] ------------------------------------------------------------------------------------------------------------------------------------------------------------------------+     |     |     |     |
//cart_tran_bank1[6] ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+     |     |     |
//cart_tran_bank1[7] ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+     |     |
//cart_tran_pin30    ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+     |
//cart_tran_pin31    ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------+
`default_nettype none
`timescale 1ns / 1ps

module openFPGA_Pocket_Analogizer #(parameter MASTER_CLK_FREQ=50_000_000, parameter LINE_LENGTH, parameter ADDRESS_ANALOGIZER_CONFIG=8'hF7) (
	input  wire clk_74a,
	input  wire i_clk,
	input  wire i_rst_apf, //active High
    input  wire i_rst_core,//active High
	//Video interface
	input  wire video_clk,
	input  wire [7:0] R,
	input  wire [7:0] G,
	input  wire [7:0] B,
	input  wire Hblank,
	input  wire Vblank,
	input  wire Hsync,
	input  wire Vsync,
	// Analogizer Toolbox: sincronismo compuesto externo (activo bajo) para
	// los modos con temporizacion normalizada; a 0 = HS xnor VS, como siempre
	input  wire i_csync_ext_ena,
	input  wire i_csync_ext,

	//openFPGA Bridge interface
	input wire bridge_endian_little,
	input  wire [31:0] bridge_addr,
	input  wire        bridge_rd,
	output reg  [31:0] analogizer_bridge_rd_data,
	input  wire        bridge_wr,
	input  wire [31:0] bridge_wr_data,

	//Analogizer settings
	input  wire       i_ena,
	output wire       analogizer_ena_out,
	output wire [4:0] snac_game_cont_type_out,
	output wire [3:0] snac_cont_assignment_out,
	output wire [3:0] analogizer_video_type_out,
	output wire pocket_blank_screen_out,
	output wire analogizer_osd_out,

	//Video Y/C encoder params (driven always; only used by the VIDEO_YC_ONLY build)
	input  wire [39:0] CHROMA_PHASE_INC,
	input  wire [26:0] COLORBURST_RANGE,
	input  wire [4:0]  CHROMA_ADD,
	input  wire [4:0]  CHROMA_MUL,
	input  wire        PALFLAG,

	//Video pixel clock enable
	input  wire ce_pix,
	//SNAC interface
    output wire [15:0] p1_btn_state,
	output wire [31:0] p1_joy_state,
    output wire [15:0] p2_btn_state,
	output wire [31:0] p2_joy_state,
    output wire [15:0] p3_btn_state,
    output wire [15:0] p4_btn_state,
	//
	output wire busy,
	//Pocket Analogizer IO interface to the cartridge port
	inout   wire    [7:0]   cart_tran_bank2,
	output  wire            cart_tran_bank2_dir,
	inout   wire    [7:0]   cart_tran_bank3,
	output  wire            cart_tran_bank3_dir,
	inout   wire    [7:0]   cart_tran_bank1,
	output  wire            cart_tran_bank1_dir,
	inout   wire    [7:4]   cart_tran_bank0,
	output  wire            cart_tran_bank0_dir,
	inout   wire            cart_tran_pin30,
	output  wire            cart_tran_pin30_dir,
	output  wire            cart_pin30_pwroff_reset,
	inout   wire            cart_tran_pin31,
	output  wire            cart_tran_pin31_dir,
    output wire o_stb,
	//PS/2 Keyboard SNAC interface decoded
    output wire       o_ps2_code_new,
    output wire [7:0] o_ps2_code,
     //PS/2 Mouse SNAC interface decoded
    output wire              o_mouse_valid,
    output wire [2:0]        o_mouse_btn,
    output wire signed [8:0] o_mouse_dx,
    output wire signed [8:0] o_mouse_dy,
    output wire signed [4:0] o_mouse_dz,
    output wire              o_mouse_ready
);

	//Configuration file dat
	reg  [31:0] analogizer_config = 0;
	wire [31:0] analogizer_config_s;
	reg  [31:0] config_mem [16]; //configuration memory

	synch_3 #(.WIDTH(32)) analogizer_sync({i_busyr,analogizer_config[30:0]}, analogizer_config_s, i_clk);

	wire [31:0] memory_out;
	reg [3:0] word_cnt;
	reg i_busyr;

	// handle memory mapped I/O from pocket
	always @(posedge clk_74a) begin
		if(i_rst_apf) begin
			i_busyr <= 1'b1;
		end
		else begin
			i_busyr <= 1'b0;
		end
	end

	always @(posedge clk_74a) begin
		if(bridge_wr) begin
			case(bridge_addr[31:24])
			ADDRESS_ANALOGIZER_CONFIG: begin
				if (bridge_addr[3:0] == 4'h0) begin
					word_cnt <= 4'h1;
					analogizer_config <= bridge_endian_little ? bridge_wr_data  : {bridge_wr_data[7:0],bridge_wr_data[15:8],bridge_wr_data[23:16],bridge_wr_data[31:24]};
				end
				else begin
					word_cnt <= word_cnt + 4'h1;
					config_mem[bridge_addr[3:0]] <= bridge_endian_little ? bridge_wr_data  : {bridge_wr_data[7:0],bridge_wr_data[15:8],bridge_wr_data[23:16],bridge_wr_data[31:24]};
				end
			end
			endcase
		end
		if(bridge_rd) begin
			case(bridge_addr[31:24])
			ADDRESS_ANALOGIZER_CONFIG: begin
				if (bridge_addr[3:0] == 4'h0) analogizer_bridge_rd_data <= bridge_endian_little ?  analogizer_config_s : {analogizer_config_s[7:0],analogizer_config_s[15:8],analogizer_config_s[23:16],analogizer_config_s[31:24]}; //invert byte order to writeback to the Sav folders
				else analogizer_bridge_rd_data <= bridge_endian_little ? config_mem[bridge_addr[3:0]] : {memory_out[7:0],memory_out[15:8],memory_out[23:16],memory_out[31:24]};
			end
			endcase
		end
	end
	assign memory_out = config_mem[bridge_addr[3:0]];
	assign busy = i_busyrr;
	reg i_busyrr;

  always @(posedge i_clk) begin
	//analogizer_ena        <= analogizer_config_s[5] | i_ena;
	analogizer_ena        <= i_ena;
    snac_game_cont_type   <= analogizer_config_s[4:0];
    snac_cont_assignment  <= analogizer_config_s[9:6];
    analogizer_video_type <= analogizer_config_s[13:10];
	pocket_blank_screen   <= analogizer_config_s[14];
    analogizer_osd_out2	  <= analogizer_config_s[15];
	i_busyrr		      <= analogizer_config_s[31];
  end

  wire conf_AB = 1'b0; //conf. B was only used by the PSX pad (removed)

reg       analogizer_ena;
reg [3:0] analogizer_video_type;
reg [4:0] snac_game_cont_type;
reg [3:0] snac_cont_assignment;
reg       pocket_blank_screen;
reg       analogizer_osd_out2;

assign analogizer_ena_out        = analogizer_ena;
assign analogizer_video_type_out = analogizer_video_type;
assign snac_game_cont_type_out   = snac_game_cont_type;
assign snac_cont_assignment_out  = snac_cont_assignment;
assign pocket_blank_screen_out   = pocket_blank_screen;
assign analogizer_osd_out        = analogizer_osd_out2;
//------------------------------------------------------------------------

	wire [7:4] CART_BK0_OUT ;
    wire [7:4] CART_BK0_IN ;
    wire CART_BK0_DIR ;
    wire [7:6] CART_BK1_OUT_P76 ;
    wire CART_PIN30_OUT ;
    wire CART_PIN30_IN ;
    wire CART_PIN30_DIR ;
    wire CART_PIN31_OUT ;
    wire CART_PIN31_IN ;
    wire CART_PIN31_DIR ;

wire [15:0] snac_p1_keys;

`ifdef SNAC_PSX_N64
	// Pad group B: PSX (digital and analog, codes 0x10-0x13) and N64 (0x15).
	// SNAC hub of the Analogizer modular framework; nothing else is included.
	analogizer_snac #(.CLK_HZ(MASTER_CLK_FREQ), .EN_PSX(1'b1), .EN_N64(1'b1), .N64_PADS(2)) snac
	(
		.clk(i_clk), .rst(i_rst_apf), .ena(1'b1), .cont_type(snac_game_cont_type),
		.p1_key(snac_p1_keys), .p2_key(p2_btn_state), .p3_key(p3_btn_state), .p4_key(p4_btn_state), .p5_key(),
		.p1_joy(p1_joy_state), .p2_joy(p2_joy_state), .p3_joy(), .p4_joy(),
		.has_sticks(), .stick_is_n64(),
		.kbd_code_new(o_ps2_code_new), .kbd_code(o_ps2_code),
		.mouse_valid(o_mouse_valid), .mouse_btn(o_mouse_btn), .mouse_dx(o_mouse_dx),
		.mouse_dy(o_mouse_dy), .mouse_dz(o_mouse_dz), .mouse_ready(o_mouse_ready),
		.gun_ena(1'b0), .gun_poll_tgl(1'b0), .gun_seen(), .gun_done_tgl(), .gun_ok(), .gun_upd1(),
		.gun_upd2(), .gun_ok2(), .gun_btn(), .gun_x(), .gun_y(), .gun_btn2(), .gun_x2(), .gun_y2(),
		.clk_vo(video_clk), .dac_de(1'b0), .sms_release_bk1(), .sms_th(),
		.bk0_in(CART_BK0_IN), .bk1_in(2'b00), .pin30_in(CART_PIN30_IN), .pin31_in(CART_PIN31_IN),
		.bk0_dir(CART_BK0_DIR), .bk0_out(CART_BK0_OUT), .bk1_out(CART_BK1_OUT_P76),
		.pin30_dir(CART_PIN30_DIR), .pin30_out(CART_PIN30_OUT),
		.pin31_dir(CART_PIN31_DIR), .pin31_out(CART_PIN31_OUT)
	);
`else
	openFPGA_Pocket_Analogizer_SNAC #(.MASTER_CLK_FREQ(MASTER_CLK_FREQ)) snac
	(
		.i_clk(i_clk),
		.i_rst(i_rst_apf),
		.conf_AB(conf_AB),              //0 conf. A(default), 1 conf. B (see graph above)
		.game_cont_type(snac_game_cont_type), //0-15 Conf. A, 16-31 Conf. B
		.p1_btn_state(snac_p1_keys),
		.p1_joy_state(p1_joy_state),
		.p2_btn_state(p2_btn_state),
		.p2_joy_state(p2_joy_state),
		.p3_btn_state(p3_btn_state),
		.p4_btn_state(p4_btn_state),
		.busy(),
		//SNAC Pocket cartridge port interface (see graph above)
		.CART_BK0_OUT(CART_BK0_OUT),
		.CART_BK0_IN(CART_BK0_IN),
		.CART_BK0_DIR(CART_BK0_DIR),
		.CART_BK1_OUT_P76(CART_BK1_OUT_P76),
		.CART_PIN30_OUT(CART_PIN30_OUT),
		.CART_PIN30_IN(CART_PIN30_IN),
		.CART_PIN30_DIR(CART_PIN30_DIR),
		.CART_PIN31_OUT(CART_PIN31_OUT),
		.CART_PIN31_IN(CART_PIN31_IN),
		.CART_PIN31_DIR(CART_PIN31_DIR),
    	.o_stb(o_stb),

		//PS/2 Keyboard SNAC: scancodes
		.o_ps2_code_new(o_ps2_code_new),
		.o_ps2_code(o_ps2_code),

		//PS/2 Mouse SNAC: decoded mouse data
		.o_mouse_valid(o_mouse_valid),
		.o_mouse_btn  (o_mouse_btn),
		.o_mouse_dx   (o_mouse_dx),
		.o_mouse_dy   (o_mouse_dy),
		.o_mouse_dz   (o_mouse_dz),
		.o_mouse_ready(o_mouse_ready)
	);
`endif

//---------------------------------------------------------------------
// Fix video
//---------------------------------------------------------------------
wire  ANALOGIZER_DE = ~(HBL || VBL);
reg  CS;
wire ANALOGIZER_CSYNC = i_csync_ext_ena ? CS : ~^{HS, VS};

wire hs_fix,vs_fix;
sync_fix sync_h(i_clk, Hsync, hs_fix);
sync_fix sync_v(i_clk, Vsync, vs_fix);

reg [7:0] R_fix,G_fix,B_fix;

reg CE,HS,VS,HBL,VBL;
always @(posedge i_clk) begin
	reg old_ce;
	old_ce <= ce_pix;
	CE <= 0;
	if(~old_ce & ce_pix) begin
		CE <= 1;
		HS <= hs_fix;
		//FIX ONLY FOR XAIN'D SLEENA
		VS <= vs_fix;

		CS <= i_csync_ext;
		{R_fix,G_fix,B_fix} <= {R,G,B};
		HBL <= Hblank;
		//FIX ONLY FOR XAIN'D SLEENA
		VBL <= Vblank;
	end
end
//---------------------------------------------------------------------------

	//Choose type of analog video type of signal
	reg [5:0] Rout, Gout, Bout ;
	reg HsyncOut, VsyncOut, BLANKnOut ;
`ifdef VIDEO_VGA_ONLY
	wire [17:0] vga_rgb;
	wire        vga_hs, vga_vs;
`elsif VIDEO_YC_ONLY
`else
	wire [7:0] Yout, PrOut, PbOut ;
`endif

	always @(*) begin
		case(analogizer_video_type)
			4'h0: begin //RGBS
				Rout = R_fix[7:2]&{6{ANALOGIZER_DE}};
				Gout = G_fix[7:2]&{6{ANALOGIZER_DE}};
				Bout = B_fix[7:2]&{6{ANALOGIZER_DE}};
				HsyncOut = ANALOGIZER_CSYNC;
				VsyncOut = 1'b1;
				BLANKnOut = ANALOGIZER_DE;
			end
			4'h1: begin //RGsB
				Rout = R_fix[7:2]&{6{ANALOGIZER_DE}};
				Gout = G_fix[7:2]&{6{ANALOGIZER_DE}};
				Bout = B_fix[7:2]&{6{ANALOGIZER_DE}};
				HsyncOut = 1'b1;
				VsyncOut = ANALOGIZER_CSYNC; //to DAC SYNC pin, SWITCH SOG ON
				BLANKnOut = ANALOGIZER_DE;
			end
`ifdef VIDEO_YC_ONLY
			4'h3, 4'h4: begin // Y/C NTSC (3) / Y/C PAL (4) — Analogizer R1/R2 adapters
				Rout = yc_o[23:18];   // Chroma -> DAC R pin
				Gout = yc_o[15:10];   // Luma   -> DAC G pin
				Bout = yc_o[7:2];
				HsyncOut = yc_cs;
				VsyncOut = 1'b1;
				BLANKnOut = 1'b1;
			end
`elsif VIDEO_VGA_ONLY
			4'h5, 4'h6, 4'h7, 4'h8, 4'h9: begin // RGBHV 31 kHz: scanlines 0/25/50/75 %
				Rout = vga_rgb[17:12];
				Gout = vga_rgb[11:6];
				Bout = vga_rgb[5:0];
				HsyncOut = vga_hs;
				VsyncOut = vga_vs;
				BLANKnOut = 1'b1;
			end
`else
			4'h2: begin //YPbPr
				Rout = PrOut[7:2];
				Gout = Yout[7:2];
				Bout = PbOut[7:2];
				HsyncOut = 1'b1;
				VsyncOut = YPbPr_sync; //to DAC SYNC pin, SWITCH SOG ON
				BLANKnOut = 1'b1; //ADV7123 needs this
			end
`endif
			default: begin
				Rout = 6'h0;
				Gout = 6'h0;
				Bout = 6'h0;
				HsyncOut = HS;
				VsyncOut = 1'b1;
				BLANKnOut = ANALOGIZER_DE;
			end
		endcase
	end

`ifdef VIDEO_YC_ONLY
	//Y/C (S-Video / composite via the Analogizer Y/C adapter) luma+chroma encoder.
	//PAL vs NTSC is chosen at runtime by PALFLAG/CHROMA_PHASE_INC (video_type 3 or 4).
	wire [23:0] yc_o;
	wire        yc_cs;
	yc_out_legacy yc_out
	(
		.clk(i_clk),
		.PAL_EN(PALFLAG),
		.PHASE_INC(CHROMA_PHASE_INC),
		.COLORBURST_RANGE(COLORBURST_RANGE),
		.MULFLAG(CHROMA_MUL),
		.CHRADD(CHROMA_ADD),
		.CHRMUL(CHROMA_MUL),
		.hsync(HS),
		.vsync(VS),
		.csync(ANALOGIZER_CSYNC),
		.dout(yc_o),
		.din({R_fix, G_fix, B_fix}), //24 bits input
		.hsync_o(),
		.vsync_o(),
		.csync_o(yc_cs)
	);
`elsif VIDEO_VGA_ONLY
	// Scandoubler modes, numbered as in the other Analogizer cores: 5 none, 6 25 %,
	// 7 50 %, 8 75 % scanlines. 9 (HQ2x there) has no filter here and shows as 5.
	wire [3:0] sc_sel = analogizer_video_type - 4'd5;
	reg  [1:0] sc_fx;
	always @(posedge i_clk) sc_fx <= sc_sel[2] ? 2'd0 : sc_sel[1:0];

	scandoubler_basic #(.PIX_DIV(8)) sd
	(
		.clk(i_clk),
		.scanlines(sc_fx),
		.hs_in(Hsync),
		.vs_in(Vsync),
		.blank_in(Hblank | Vblank),
		.rgb_in({R[7:2], G[7:2], B[7:2]}),
		.hs_out(vga_hs),
		.vs_out(vga_vs),
		.rgb_out(vga_rgb)
	);
`else
	//YPbPr matrix (component video)
	wire YPbPr_sync, YPbPr_blank;
	vga_out ybpr_video
	(
		.clk(video_clk),
		.ypbpr_en(1'b1),
		.csync(ANALOGIZER_CSYNC),
		.de(ANALOGIZER_DE),
		.din({R_fix[7:0],G_fix[7:0],B_fix[7:0]}), //24 bits input
		.dout({PrOut,Yout,PbOut}), //24 bits output
		.csync_o(YPbPr_sync),
		.de_o(YPbPr_blank)
	);
`endif

	// Sega pad (type 0x16, pad group A): read here because it shares bank 1 with
	// the video DAC, so the read windows follow the analog output
	wire sega, sega_sel, sega_bank1_dir;
	wire [15:0] sega_keys;
`ifdef SNAC_PSX_N64
	assign sega = 1'b0, sega_sel = 1'b1, sega_bank1_dir = 1'b1, sega_keys = 16'd0;
`else
	reg sega_r = 1'b0;
	always @(posedge i_clk) sega_r <= snac_game_cont_type == 5'h16 && analogizer_ena;
	assign sega = sega_r;

	sega_snac_pad #(.CLK_HZ(MASTER_CLK_FREQ),
`ifdef VIDEO_VGA_ONLY
		.LEAD_NS(1100), .SETTLE_NS(900)
`else
		.LEAD_NS(2000), .SETTLE_NS(1500)
`endif
	) sega_pad (
		.clk(i_clk), .ena(sega), .ce_pix(CE), .hs(HS), .vs(VS),
`ifdef VIDEO_VGA_ONLY
		.out_hs(analogizer_video_type >= 4'h5 ? vga_hs : HS),
`else
		.out_hs(HS),
`endif
		.bank1_in(cart_tran_bank1[7:6]), .pin30_in(CART_PIN30_IN), .bank0_in(CART_BK0_IN[7:5]),
		.sel(sega_sel), .bank1_dir(sega_bank1_dir), .keys(sega_keys)
	);
`endif

	assign p1_btn_state = sega ? sega_keys : snac_p1_keys;

	//Pines de datos: los gobierna el modulo SNAC
	wire       bk0_dir = sega ? 1'b0 : CART_BK0_DIR;
	wire [7:4] bk0_out = CART_BK0_OUT;
	wire       p30_dir = sega ? 1'b0 : CART_PIN30_DIR;
	wire       p30_out = CART_PIN30_OUT;
	wire       p31_dir = sega ? 1'b1 : CART_PIN31_DIR;
	wire       p31_out = sega ? sega_sel : CART_PIN31_OUT;

	//infer tri-state buffers for cartridge data signals
	//BK0
	assign cart_tran_bank0         = i_rst_apf | ~analogizer_ena ? 4'hf : ((bk0_dir) ? bk0_out : 4'hZ);     //on reset state set ouput value to 4'hf
	assign cart_tran_bank0_dir     = i_rst_apf | ~analogizer_ena ? 1'b1 : bk0_dir;                          //on reset state set pin dir to output
	assign CART_BK0_IN             = cart_tran_bank0;
	//BK3
	assign cart_tran_bank3         = i_rst_apf | ~analogizer_ena ? 8'hzz : {Rout[5:0],HsyncOut,VsyncOut};                          //on reset state set ouput value to 8'hZ
	assign cart_tran_bank3_dir     = i_rst_apf | ~analogizer_ena ? 1'b0  : 1'b1;                                     //on reset state set pin dir to input
	//BK2
	assign cart_tran_bank2         = i_rst_apf | ~analogizer_ena ? 8'hzz : {Bout[0],BLANKnOut,Gout[5:0]};                          //on reset state set ouput value to 8'hZ
	assign cart_tran_bank2_dir     = i_rst_apf | ~analogizer_ena ? 1'b0  : 1'b1;                                     //on reset state set pin dir to input
	//BK1
	assign cart_tran_bank1         = i_rst_apf | ~analogizer_ena ? 8'hzz : !sega ? {CART_BK1_OUT_P76,video_clk,Bout[5:1]}
	                                 : sega_bank1_dir ? {2'b11,video_clk,Bout[5:1]} : 8'hzz;
	assign cart_tran_bank1_dir     = i_rst_apf | ~analogizer_ena ? 1'b0  : sega ? sega_bank1_dir : 1'b1;                                     //on reset state set pin dir to input
	//PIN30
	assign cart_tran_pin30         = i_rst_apf | ~analogizer_ena ? 1'bz : ((p30_dir) ? p30_out : 1'bZ); //on reset state set ouput value to 4'hf
	assign cart_tran_pin30_dir     = i_rst_apf | ~analogizer_ena ? 1'b0 : p30_dir;                              //on reset state set pin dir to output
	assign CART_PIN30_IN           = cart_tran_pin30;
	assign cart_pin30_pwroff_reset = i_rst_apf | ~analogizer_ena ? 1'b0 : 1'b1;                                      //1'b1 (GPIO USE)
	//PIN31
	assign cart_tran_pin31         = i_rst_apf | ~analogizer_ena ? 1'bz : ((p31_dir) ? p31_out : 1'bZ); //on reset state set ouput value to 4'hf
	assign cart_tran_pin31_dir     = i_rst_apf | ~analogizer_ena ? 1'b0 : p31_dir;                            //on reset state set pin dir to input
	assign CART_PIN31_IN           = cart_tran_pin31;
endmodule

module sync_fix
(
	input clk,

	input sync_in,
	output sync_out
);

assign sync_out = sync_in ^ pol;

reg pol;
always @(posedge clk) begin
	reg [31:0] cnt;
	reg s1,s2;

	s1 <= sync_in;
	s2 <= s1;
	cnt <= s2 ? (cnt - 1) : (cnt + 1);

	if(~s2 & s1) begin
		cnt <= 0;
		pol <= cnt[31];
	end
end
endmodule
