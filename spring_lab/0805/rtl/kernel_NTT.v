module kernel_NTT 
#(  
    parameter pDATA_WIDTH = 128,
    parameter pDATA_WIDTH_2x = 256 
)
(
    input  wire                     clk,
    input  wire                     clk_2x,     // for dataRAM (double-speed)
    input  wire                     rstn,

    input  wire                     ld_vld,
    output wire                     ld_rdy,
    input  wire [(pDATA_WIDTH-1):0] ld_dat,

    output reg                      sw_vld,
    input  wire                     sw_rdy,
    output reg [(pDATA_WIDTH-1):0]  sw_dat,

    input  wire                     coef_vld,
    output wire                     coef_rdy,
    input  wire [(pDATA_WIDTH-1):0] coef_dat, 

    output reg               [4:0]  bpe_act,     // for bpe1 to bpe5 activate

    input  wire               [7:0] mode,
    input  wire                     decode,
    output wire                     sw_lst,       // set when handshake
    
    //============BPE1============//
    output reg  [(pDATA_WIDTH-1):0] BPE1_ain,
    output reg  [(pDATA_WIDTH-1):0] BPE1_bin,
    output reg  [(pDATA_WIDTH-1):0] BPE1_coef,
    input  wire [(pDATA_WIDTH-1):0] BPE1_aout,
    input  wire [(pDATA_WIDTH-1):0] BPE1_bout,
    output   reg BPE1_i_vld,
    input  wire BPE1_i_rdy,
    input  wire BPE1_o_vld,
    output   wire BPE1_o_rdy,

    //============BPE2============//
    output reg  [(pDATA_WIDTH-1):0] BPE2_ain,
    output reg  [(pDATA_WIDTH-1):0] BPE2_bin,
    output reg  [(pDATA_WIDTH-1):0] BPE2_coef,
    input  wire [(pDATA_WIDTH-1):0] BPE2_aout,
    input  wire [(pDATA_WIDTH-1):0] BPE2_bout,
    output reg  BPE2_i_vld,
    input  wire BPE2_i_rdy,
    input  wire BPE2_o_vld,
    output wire  BPE2_o_rdy,

    //============BPE3============//
    output reg  [(pDATA_WIDTH-1):0] BPE3_ain,
    output reg  [(pDATA_WIDTH-1):0] BPE3_bin,
    output reg  [(pDATA_WIDTH-1):0] BPE3_coef,
    input  wire [(pDATA_WIDTH-1):0] BPE3_aout,
    input  wire [(pDATA_WIDTH-1):0] BPE3_bout,
    output reg  BPE3_i_vld,
    input  wire BPE3_i_rdy,
    input  wire BPE3_o_vld,
    output wire  BPE3_o_rdy,

    //============BPE4============//
    output reg  [(pDATA_WIDTH-1):0] BPE4_ain,
    output reg  [(pDATA_WIDTH-1):0] BPE4_bin,
    output reg  [(pDATA_WIDTH-1):0] BPE4_coef,
    input  wire [(pDATA_WIDTH-1):0] BPE4_aout,
    input  wire [(pDATA_WIDTH-1):0] BPE4_bout,
    output reg  BPE4_i_vld,
    input  wire BPE4_i_rdy,
    input  wire BPE4_o_vld,
    output wire  BPE4_o_rdy,

    //============BPE5============//
    output reg  [(pDATA_WIDTH-1):0] BPE5_ain,
    output reg  [(pDATA_WIDTH-1):0] BPE5_bin,
    output reg  [(pDATA_WIDTH-1):0] BPE5_coef,
    input  wire [(pDATA_WIDTH-1):0] BPE5_aout,
    input  wire [(pDATA_WIDTH-1):0] BPE5_bout,
    output reg  BPE5_i_vld,
    input  wire BPE5_i_rdy,
    input  wire BPE5_o_vld,
    output wire  BPE5_o_rdy,


    //============SRAM1 512x128============//
    output reg [3:0]    WE_512,
    output         reg sram_en_512,
    output reg[(pDATA_WIDTH-1):0] sram_din_512,
    input wire [(pDATA_WIDTH-1):0] sram_dout_512,
    output reg[12:0]   sram_addr_512,


    //============SRAM2 128x128============//
    output reg [3:0]   WE_128,
    output    reg     sram_en_128,
    output reg [(pDATA_WIDTH-1):0] sram_din_128,
    input wire [(pDATA_WIDTH-1):0] sram_dout_128,
    output reg [12:0]   sram_addr_128,

    //============SRAM3 32x128============//
    output reg[3:0]   WE_32,
    output  reg       sram_en_32,
    output reg[(pDATA_WIDTH-1):0] sram_din_32,
    input wire [(pDATA_WIDTH-1):0] sram_dout_32,
    output  reg[12:0]   sram_addr_32

);
    localparam MODE_SWITCH = 4'b0000;
    localparam S1          = 4'b0001;
    localparam S2          = 4'b0010;
    localparam S3          = 4'b0011;
    localparam S4          = 4'b0100;
    localparam S5          = 4'b0101;
    localparam S6          = 4'b0110;
    localparam S7_to_10    = 4'b0111;
    localparam OUT         = 4'b1000;
    localparam IDLE        = 4'b1001;

    localparam NTT = 2'b10;
    localparam iNTT = 2'b11;

    reg [6:0] s1_o_cnt, s2_o_cnt, s3_o_cnt, s4_o_cnt, s5_o_cnt, s6_o_cnt, s7_o_cnt, s8_o_cnt, s9_o_cnt, s10_o_cnt; 
    wire [6:0] s7_o_cnt_o;
    reg [3:0] stage, next_stage;

//============shared resources mux signal============//

    // coef ram: sram 32 * 128 (ntt: coef 0~255, intt: coef 512~1024)
    reg coef_i_sram_en_32;
    reg [3:0] coef_i_WE_32;
    reg [12:0] coef_i_sram_addr_32; 
    reg [(pDATA_WIDTH-1):0] coef_i_sram_din_32;

    reg s1_coef_sram_en_32;
    reg [3:0] s1_coef_WE_32;
    reg [12:0] s1_coef_sram_addr_32;

    reg s2_coef_sram_en_32;
    reg [3:0] s2_coef_WE_32;
    reg [12:0] s2_coef_sram_addr_32;

    reg s3_coef_sram_en_32;
    reg [3:0] s3_coef_WE_32;
    reg [12:0] s3_coef_sram_addr_32;

    reg s4_coef_sram_en_32;
    reg [3:0] s4_coef_WE_32;
    reg [12:0] s4_coef_sram_addr_32;

    reg s5_coef_sram_en_32;
    reg [3:0] s5_coef_WE_32;
    reg [12:0] s5_coef_sram_addr_32;

    reg s6_coef_sram_en_32;
    reg [3:0] s6_coef_WE_32;
    reg [12:0] s6_coef_sram_addr_32;

    reg s7_coef_sram_en_32;
    reg [3:0] s7_coef_WE_32;
    reg [12:0] s7_coef_sram_addr_32;

    reg s8_coef_sram_en_32;
    reg [3:0] s8_coef_WE_32;
    reg [12:0] s8_coef_sram_addr_32;

    reg s9_coef_sram_en_128;
    reg [3:0] s9_coef_WE_128;
    reg [12:0] s9_coef_sram_addr_128;

    // coef ram: sram 128 * 128 (ntt: coef 256~511)
     reg coef_i_sram_en_128;
    reg [3:0] coef_i_WE_128;
    reg [12:0] coef_i_sram_addr_128; 
    reg [(pDATA_WIDTH-1):0] coef_i_sram_din_128;

    reg [(pDATA_WIDTH-1):0] sram_dout_128_buf, sram_dout_512_buf, sram_dout_32_buf;
    // s0 (ld dat) : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s0_i_sram_din_512_tmp;
    reg [25:0] s0_i_sram_addr_512_tmp;
    reg [3:0]s0_i_WE_512;
    reg s0_i_sram_en_512;
    reg [(pDATA_WIDTH-1):0] s0_i_sram_din_512;
    reg [12:0]  s0_i_sram_addr_512;

    // s1 input : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s1_i_sram_din_512_tmp;
    reg [25:0] s1_i_sram_addr_512_tmp;
    reg [3:0]s1_i_WE_512;
    reg s1_i_sram_en_512;
    wire [(pDATA_WIDTH-1):0] s1_i_sram_din_512;
    wire [12:0]  s1_i_sram_addr_512;

    // s1 output : sram 128
    reg [(pDATA_WIDTH_2x-1):0] s1_o_sram_din_128_tmp;
    reg [25:0] s1_o_sram_addr_128_tmp;
    reg [3:0]s1_o_WE_128;
    reg s1_o_sram_en_128;
    wire [(pDATA_WIDTH-1):0] s1_o_sram_din_128;
    wire [12:0]  s1_o_sram_addr_128;

    // s2 input : sram 128
    reg [(pDATA_WIDTH_2x-1):0] s2_i_sram_din_128_tmp;
    reg [25:0] s2_i_sram_addr_128_tmp;
    reg [3:0]s2_i_WE_128;
    reg s2_i_sram_en_128;
    wire [(pDATA_WIDTH-1):0] s2_i_sram_din_128;
    wire [12:0]  s2_i_sram_addr_128;

    // s2 output : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s2_o_sram_din_512_tmp;
    reg [25:0] s2_o_sram_addr_512_tmp;
    reg [3:0]s2_o_WE_512;
    reg s2_o_sram_en_512;
    wire [(pDATA_WIDTH-1):0] s2_o_sram_din_512;
    wire [12:0]  s2_o_sram_addr_512;

    // s3 input : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s3_i_sram_din_512_tmp;
    reg [25:0] s3_i_sram_addr_512_tmp;
    reg [3:0]s3_i_WE_512;
    reg s3_i_sram_en_512;
    wire [(pDATA_WIDTH-1):0] s3_i_sram_din_512;
    wire [12:0]  s3_i_sram_addr_512;

    // s3 output : sram 128
    reg [(pDATA_WIDTH_2x-1):0] s3_o_sram_din_128_tmp;
    reg [25:0] s3_o_sram_addr_128_tmp;
    reg [3:0]s3_o_WE_128;
    reg s3_o_sram_en_128;
    wire [(pDATA_WIDTH-1):0] s3_o_sram_din_128;
    wire [12:0]  s3_o_sram_addr_128;

    // s4 input : sram 128
    reg [(pDATA_WIDTH_2x-1):0] s4_i_sram_din_128_tmp;
    reg [25:0] s4_i_sram_addr_128_tmp;
    reg [3:0]s4_i_WE_128;
    reg s4_i_sram_en_128;
    wire [(pDATA_WIDTH-1):0] s4_i_sram_din_128;
    wire [12:0]  s4_i_sram_addr_128;

    // s4 output : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s4_o_sram_din_512_tmp;
    reg [25:0] s4_o_sram_addr_512_tmp;
    reg [3:0]s4_o_WE_512;
    reg s4_o_sram_en_512;
    wire [(pDATA_WIDTH-1):0] s4_o_sram_din_512;
    wire [12:0]  s4_o_sram_addr_512;

    // s5 input : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s5_i_sram_din_512_tmp;
    reg [25:0] s5_i_sram_addr_512_tmp;
    reg [3:0]s5_i_WE_512;
    reg s5_i_sram_en_512;
    wire [(pDATA_WIDTH-1):0] s5_i_sram_din_512;
    wire [12:0]  s5_i_sram_addr_512;

    // s5 output : sram 128
    reg [(pDATA_WIDTH_2x-1):0] s5_o_sram_din_128_tmp;
    reg [25:0] s5_o_sram_addr_128_tmp;
    reg [3:0]s5_o_WE_128;
    reg s5_o_sram_en_128;
    wire [(pDATA_WIDTH-1):0] s5_o_sram_din_128;
    wire [12:0]  s5_o_sram_addr_128; 

    // s6 input : sram 128
    reg [(pDATA_WIDTH_2x-1):0] s6_i_sram_din_128_tmp;
    reg [25:0] s6_i_sram_addr_128_tmp;
    reg [3:0]s6_i_WE_128;
    reg s6_i_sram_en_128;
    wire [(pDATA_WIDTH-1):0] s6_i_sram_din_128;
    wire [12:0]  s6_i_sram_addr_128;

    // s6 output : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s6_o_sram_din_512_tmp;
    reg [25:0] s6_o_sram_addr_512_tmp;
    reg [3:0]s6_o_WE_512;
    reg s6_o_sram_en_512;
    wire [(pDATA_WIDTH-1):0] s6_o_sram_din_512;
    wire [12:0]  s6_o_sram_addr_512;

    // s7 input : sram 512
    reg [(pDATA_WIDTH_2x-1):0] s7_i_sram_din_512_tmp;
    reg [25:0] s7_i_sram_addr_512_tmp;
    reg [3:0]s7_i_WE_512;
    reg s7_i_sram_en_512;
    wire [(pDATA_WIDTH-1):0] s7_i_sram_din_512;
    wire [12:0]  s7_i_sram_addr_512;

    // s7 output : buffer to BPE2
    reg [(pDATA_WIDTH_2x-1):0] s7_o_tmp;

    // s8 output : buffer to BPE3
    reg [(pDATA_WIDTH_2x-1):0] s8_o_tmp;

    // s9 output : buffer to BPE4
    reg [(pDATA_WIDTH_2x-1):0] s9_o_tmp;

    // s10 output : buffer to module
    reg [(pDATA_WIDTH-1):0] s10_o_tmp_a, s10_o_tmp_b; 

    // s10 output : sram 128
    reg [(pDATA_WIDTH_2x-1):0] s10_o_sram_din_128_tmp;
    wire [25:0] s10_o_sram_addr_128_tmp;
    reg [3:0]s10_o_WE_128;
    reg s10_o_sram_en_128;
    reg [(pDATA_WIDTH-1):0] s10_o_sram_din_128;
    wire [12:0]  s10_o_sram_addr_128; 

    // sm output : sram 128
    reg sm_o_sram_en_128;
    reg sm_o_WE_128;
    wire [12:0] sm_o_sram_addr_128;
    reg [(pDATA_WIDTH-1):0] sm_o_sram_din_128;

    // mode switch
    reg  [(pDATA_WIDTH-1):0]  ms_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE1_coef;
    reg ms_BPE1_i_vld, nxt_ms_BPE1_i_vld;

    reg  [(pDATA_WIDTH-1):0]  ms_BPE2_ain;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE2_bin;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE2_coef;
    reg ms_BPE2_i_vld, nxt_ms_BPE2_i_vld;

    reg  [(pDATA_WIDTH-1):0]  ms_BPE3_ain;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE3_bin;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE3_coef;
    reg ms_BPE3_i_vld, nxt_ms_BPE3_i_vld;

    reg  [(pDATA_WIDTH-1):0]  ms_BPE4_ain;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE4_bin;
    reg  [(pDATA_WIDTH-1):0]  ms_BPE4_coef;
    reg ms_BPE4_i_vld, nxt_ms_BPE4_i_vld;

    // s1 : BPE1
    reg  [(pDATA_WIDTH-1):0] s1_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0] s1_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0] s1_BPE1_coef;
    reg s1_BPE1_i_vld;

    // s2 : BPE1
    reg  [(pDATA_WIDTH-1):0] s2_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0] s2_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0] s2_BPE1_coef;
    reg s2_BPE1_i_vld;

     // s3 : BPE1
    reg  [(pDATA_WIDTH-1):0] s3_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0] s3_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0] s3_BPE1_coef;
    reg s3_BPE1_i_vld;

    // s4 : BPE1
    reg  [(pDATA_WIDTH-1):0] s4_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0] s4_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0] s4_BPE1_coef;
    reg s4_BPE1_i_vld;

    // s5 : BPE1
    reg  [(pDATA_WIDTH-1):0] s5_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0] s5_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0] s5_BPE1_coef;
    reg s5_BPE1_i_vld;

    // s6 : BPE1
    reg  [(pDATA_WIDTH-1):0] s6_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0] s6_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0] s6_BPE1_coef;
    reg s6_BPE1_i_vld;

     // s7 : BPE1
    reg  [(pDATA_WIDTH-1):0] s7_BPE1_ain;
    reg  [(pDATA_WIDTH-1):0] s7_BPE1_bin;
    reg  [(pDATA_WIDTH-1):0] s7_BPE1_coef;
    reg s7_BPE1_i_vld;

     // s8 : BPE2
    reg  [(pDATA_WIDTH-1):0] s8_BPE2_ain;
    reg  [(pDATA_WIDTH-1):0] s8_BPE2_bin;
    reg  [(pDATA_WIDTH-1):0] s8_BPE2_coef;
    reg s8_BPE2_i_vld;

     // s9 : BPE3
    reg  [(pDATA_WIDTH-1):0] s9_BPE3_ain;
    reg  [(pDATA_WIDTH-1):0] s9_BPE3_bin;
    reg  [(pDATA_WIDTH-1):0] s9_BPE3_coef;
    reg s9_BPE3_i_vld;

     // s10 : BPE4
    reg  [(pDATA_WIDTH-1):0] s10_BPE4_ain;
    reg  [(pDATA_WIDTH-1):0] s10_BPE4_bin;
    reg  [(pDATA_WIDTH-1):0] s10_BPE4_coef;
    reg s10_BPE4_i_vld;


    // divN module
    reg [(pDATA_WIDTH-1): 0] div_in_A_1, div_in_A_2;
    reg div_monty_1, div_monty_2;
    reg div_in_vld_1, div_in_vld_2;
    wire [(pDATA_WIDTH-1): 0] div_out_1, div_out_2;
    wire div_out_vld_1, div_out_vld_2;

// =============coef=================//
    reg act_high;
    wire [127:0] W0;
    reg [127:0] W1, W2, W3, W4, W5, W6, W7, W8, W9, W10, W11, W12, W13, W14, W15, W16, W17, W18, W19, W20, W21, W22, W23, W24, W25, W26, W27, W28, W29, W30, W31;
    reg [127:0] W32, W33, W34, W35, W36, W37, W38, W39, W40, W41, W42, W43, W44, W45, W46, W47, W48, W49, W50, W51, W52, W53, W54, W55, W56, W57, W58, W59, W60, W61, W62, W63;

//======================================== general declarations ======================================== // 
//============ kernel operation mode ============//
    // reg [7:0] mode_state;
    // always @(posedge clk or negedge rstn) begin
    //     if (!rstn) begin
    //         mode_state <= 0;
    //     end else begin
    //         mode_state <= (decode) ? mode : mode_state;
    //     end
    // end

//=============== kernel state ===============//
    localparam KER_IDLE = 1'b0;
    localparam KER_CAL  = 1'b1;
    reg kernel_state, nxt_kernel_state;

    always@* begin
        case(kernel_state)
            KER_IDLE: begin
                if(ld_vld) begin
                    nxt_kernel_state = KER_CAL;
                end else begin
                    nxt_kernel_state = KER_IDLE;
                end
            end
            KER_CAL: begin
                if(sw_lst) begin
                    nxt_kernel_state = KER_IDLE;
                end else begin
                    nxt_kernel_state = KER_CAL;
                end
            end
            default: begin     
                nxt_kernel_state = KER_IDLE;
            end
        endcase
    end

    always @(posedge clk or negedge rstn) begin
        if(!rstn) begin
            kernel_state <= KER_IDLE;
        end else begin
            kernel_state <= nxt_kernel_state;
        end
    end
//=========data, coefficient ready (IOP -> kernel)==========//
    assign ld_rdy = 1;
    assign coef_rdy = 1;
    assign BPE1_o_rdy = 1;
    assign BPE2_o_rdy = 1;
    assign BPE3_o_rdy = 1;
    assign BPE4_o_rdy = 1;
    
//==================clk_2x, two phase=======================//
    reg phase; 
    always @(posedge clk_2x or negedge rstn) begin
        if (!rstn) begin
          phase <= 0;
        end else begin
          phase <= ~phase;
        end
      end
// ====================================== twiddle stream in ======================================// 
//============== coef =============== // 
// Read: coef_dat                     // 
// Write: sram 32 * 128               // 
//============== coef =============== // 

    reg [6:0] coef_idx;  // 32 storage
    wire [7:0] coef_addr;

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            coef_idx <= 0;
        end else begin
            coef_idx <= (act_high) ? 0 : (coef_vld && coef_rdy) ? ((coef_idx == 6'd31) ? 0 : coef_idx + 1) : coef_idx;
        end
    end

    assign coef_addr = 4* coef_idx;

    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            coef_i_sram_en_32 <= 0;
            coef_i_WE_32 <= 0;
            coef_i_sram_addr_32 <= 0;
            coef_i_sram_din_32 <= 0;

            coef_i_sram_en_128 <= 0;
            coef_i_WE_128 <= 0;
            coef_i_sram_addr_128 <= 0;
            coef_i_sram_din_128 <= 0;
        end else begin
            coef_i_sram_en_32 <= (coef_vld && coef_rdy);
            coef_i_WE_32 <= {4{(coef_vld && coef_rdy)}};
            coef_i_sram_addr_32 <= (coef_vld && coef_rdy) ? coef_addr : coef_i_sram_addr_32; 
            coef_i_sram_din_32 <= (coef_vld && coef_rdy) ? coef_dat : coef_i_sram_din_32;

            coef_i_sram_en_128 <= (coef_vld && coef_rdy);
            coef_i_WE_128 <= {4{(coef_vld && coef_rdy)}};
            coef_i_sram_addr_128 <= (coef_i_sram_addr_128 == 124) ? 0 : (coef_vld && coef_rdy) ? coef_addr : coef_i_sram_addr_128; 
            coef_i_sram_din_128 <= (coef_vld && coef_rdy) ? coef_dat : coef_i_sram_din_128;
        end
    end
                                        

//==================================== butterfly stage switch to NTT ===================================//
//============= stage 0 ============== // 
// Mode switch: BPE1、BPE2、BPE3、BPE4 // 
// Read: ld_dat                       // 
// Write: sram 512 * 128              // 
//============= stage 0 ==============// 

//============ switch mode for BPE ============ //
    localparam FIRST_VLD = 2'b00;
    localparam WAIT_22C = 2'b01;
    localparam DONE_MS = 2'b10;

    reg [1:0] state_vld, nxt_state_vld;
    reg [4:0] count_to_sec_vld, nxt_count_to_sec_vld; 

    always@* 
        case(state_vld)
            FIRST_VLD: begin
                if(decode) begin
                    nxt_ms_BPE1_i_vld = 1; 
                    nxt_ms_BPE2_i_vld = 1; 
                    nxt_ms_BPE3_i_vld = 1; 
                    nxt_ms_BPE4_i_vld = 1; 
                    nxt_count_to_sec_vld = count_to_sec_vld + 1;
                    nxt_state_vld = WAIT_22C;
                end else begin
                    nxt_ms_BPE1_i_vld = 0; 
                    nxt_ms_BPE2_i_vld = 0; 
                    nxt_ms_BPE3_i_vld = 0; 
                    nxt_ms_BPE4_i_vld = 0; 
                    nxt_count_to_sec_vld = count_to_sec_vld;
                    nxt_state_vld = FIRST_VLD;
                end
            end
            WAIT_22C: begin
                if(count_to_sec_vld == 28) begin  
                    nxt_ms_BPE1_i_vld = 1; 
                    nxt_ms_BPE2_i_vld = 1; 
                    nxt_ms_BPE3_i_vld = 1; 
                    nxt_ms_BPE4_i_vld = 1; 
                    nxt_count_to_sec_vld = 0;
                    nxt_state_vld = DONE_MS;
                end else begin
                    nxt_ms_BPE1_i_vld = 0; 
                    nxt_ms_BPE2_i_vld = 0; 
                    nxt_ms_BPE3_i_vld = 0; 
                    nxt_ms_BPE4_i_vld = 0; 
                    nxt_count_to_sec_vld = count_to_sec_vld + 1;
                    nxt_state_vld = WAIT_22C;
                end
            end
            DONE_MS: begin
                nxt_ms_BPE1_i_vld = 0; 
                nxt_ms_BPE2_i_vld = 0; 
                nxt_ms_BPE3_i_vld = 0; 
                nxt_ms_BPE4_i_vld = 0; 
                nxt_count_to_sec_vld = 0;
                nxt_state_vld = DONE_MS;
            end
            default: begin
                nxt_ms_BPE1_i_vld = 0; 
                nxt_ms_BPE2_i_vld = 0; 
                nxt_ms_BPE3_i_vld = 0; 
                nxt_ms_BPE4_i_vld = 0; 
                nxt_count_to_sec_vld = 0;
                nxt_state_vld = DONE_MS;
            end
        endcase

    // first vld, counter to second vld 
    always @(posedge clk or negedge rstn)
        if(!rstn) begin
            ms_BPE1_ain   <= 0;
            ms_BPE1_bin   <= 0;
            ms_BPE1_coef  <= 0;
            ms_BPE1_i_vld <= 0; 

            ms_BPE2_ain   <= 0;
            ms_BPE2_bin   <= 0;
            ms_BPE2_coef  <= 0;
            ms_BPE2_i_vld <= 0; 

            ms_BPE3_ain   <= 0;
            ms_BPE3_bin   <= 0;
            ms_BPE3_coef  <= 0;
            ms_BPE3_i_vld <= 0; 

            ms_BPE4_ain   <= 0;
            ms_BPE4_bin   <= 0;
            ms_BPE4_coef  <= 0;
            ms_BPE4_i_vld <= 0; 

            count_to_sec_vld <= 0;
            state_vld <= FIRST_VLD;
        end else begin
            ms_BPE1_ain   <= 0;
            ms_BPE1_bin   <= 0;
            ms_BPE1_coef  <= 0;
            ms_BPE1_i_vld <= nxt_ms_BPE1_i_vld; 

            ms_BPE2_ain   <= 0;
            ms_BPE2_bin   <= 0;
            ms_BPE2_coef  <= 0;
            ms_BPE2_i_vld <= nxt_ms_BPE2_i_vld; 

            ms_BPE3_ain   <= 0;
            ms_BPE3_bin   <= 0;
            ms_BPE3_coef  <= 0;
            ms_BPE3_i_vld <= nxt_ms_BPE3_i_vld; 

            ms_BPE4_ain   <= 0;
            ms_BPE4_bin   <= 0;
            ms_BPE4_coef  <= 0;
            ms_BPE4_i_vld <= nxt_ms_BPE4_i_vld; 

            count_to_sec_vld <= nxt_count_to_sec_vld;
            state_vld <= nxt_state_vld;
        end

//================= store s1 input data to sram==============//
    wire [12:0] s0_addr;

    reg [7:0] ss_i_cnt;             

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            ss_i_cnt <= 0;
        end else begin
            ss_i_cnt <= (ld_vld && ld_rdy) ? 
                        ((ss_i_cnt == 8'd128) ? ss_i_cnt : ss_i_cnt + 1) : ss_i_cnt;
        end 
    
    assign s0_addr = 4* ss_i_cnt;

    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            s0_i_sram_en_512 <= 0;
            s0_i_WE_512 <= 0;
            s0_i_sram_addr_512 <= 0;
            s0_i_sram_din_512 <= 0;
        end else begin
            s0_i_sram_en_512 <= (ld_vld && ld_rdy);
            s0_i_WE_512 <= {4{(ld_vld && ld_rdy)}};
            s0_i_sram_addr_512 <= (ld_vld && ld_rdy) ? s0_addr : s0_i_sram_addr_512; 
            s0_i_sram_din_512 <= (ld_vld && ld_rdy) ? ld_dat : s0_i_sram_din_512;
        end
    end

//====================================== butterfly stage 1 ======================================// 
//============= stage 1 =============// 
// Arithmetic unit: BPE1             // 
// Read: sram 512 * 128              // 
// Write: sram 128 * 128             // 
//============= stage 1 =============// 

//============= Get s1 input data ===========//
    reg [6:0] s0_i_cnt;          

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s0_i_cnt <= 0;
        end else begin
            s0_i_cnt <= (stage == S1) ? ((s0_i_cnt == 8'd65) ? s0_i_cnt : s0_i_cnt + 1) : s0_i_cnt;
        end 
    
//============= input to divN1, divN2 for montogomery transform ===========//
    wire [12:0] s1_i_addr_1, s1_i_addr_2;

    assign s1_i_addr_1 = 4 * (s0_i_cnt);
    assign s1_i_addr_2 = 4 * (s0_i_cnt + 7'd64);

    always@* begin
        s1_i_sram_addr_512_tmp [25:13] = (stage == S1 && s0_i_cnt <= 64) ? s1_i_addr_2 : s1_i_sram_addr_512_tmp;
        s1_i_sram_addr_512_tmp [12:0] = (stage == S1 && s0_i_cnt <= 64) ? s1_i_addr_1 : s1_i_sram_addr_512_tmp;
        s1_i_sram_en_512 = (stage == S1 && s0_i_cnt <= 64);
    end 

    assign s1_i_sram_addr_512 = (!phase) ? s1_i_sram_addr_512_tmp[25:13]: s1_i_sram_addr_512_tmp[12:0];

    reg [(pDATA_WIDTH-1): 0] in_A_1, in_A_2;
    reg in_vld_1, in_vld_2;
    wire [(pDATA_WIDTH-1): 0] out_1, out_2;
    wire out_vld_1, out_vld_2;

    always@* begin
        in_A_1 = (phase && s0_i_cnt >= 1 && s0_i_cnt <= 64) ? sram_dout_512_buf : in_A_1;
        in_A_2 = (!phase && s0_i_cnt >= 1 && s0_i_cnt <= 64) ? sram_dout_512_buf : in_A_2;
        in_vld_1 = (!phase && s0_i_cnt >= 1 && s0_i_cnt <= 64) ? 1 : 0;
        in_vld_2 = (!phase && s0_i_cnt >= 1 && s0_i_cnt <= 64) ? 1 : 0;
    end

//============= input to BPE1(data, coefficient) ===========//
    // ==========  data ========== //
    reg [6:0] s1_i_cnt;

    always@ (posedge clk or negedge rstn) begin
        if(!rstn) begin
            s1_i_cnt <= 0;
        end else begin
            s1_i_cnt <= (stage == S1 && div_out_vld_1) ? ((s1_i_cnt == 8'd64) ? s1_i_cnt : s1_i_cnt + 1) : s1_i_cnt;
        end
    end

    always@* begin
        s1_BPE1_ain = (div_out_vld_1) ? div_out_1 : s1_BPE1_ain;
        s1_BPE1_bin = (div_out_vld_1) ? div_out_2 : s1_BPE1_bin;
        s1_BPE1_i_vld = (div_out_vld_1) ? 1 : 0;
    end

    // ==========  coef ========== //
    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s1_coef_sram_en_32  <= 0;
            s1_coef_WE_32 <= 4'b0;
            s1_coef_sram_addr_32 <= 0;
        end else begin
            s1_coef_sram_en_32  <= 1;
            s1_coef_WE_32 <= 4'b0;
            s1_coef_sram_addr_32 <= 12'b0;
        end 

    always@* begin
        case(mode)
            NTT: begin
                s1_BPE1_coef = (div_out_vld_1) ? {8{sram_dout_32_buf[31:16]}} : s1_BPE1_coef;  
            end 
            iNTT: begin
                s1_BPE1_coef = (coef_vld && coef_rdy && s1_i_cnt <= 63) ? coef_dat : s1_BPE1_coef;
            end
        endcase
    end

//============= output to bram 128===========//
    reg [6:0] s1_addr; 
    wire [12:0] s1_current_addr_1, s1_current_addr_2;

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s1_o_cnt <= 0;
        end else begin
            s1_o_cnt <= (stage == S1 && BPE1_o_vld && BPE1_o_rdy) ? 
                        ((s1_o_cnt == 7'd64) ? 0 : s1_o_cnt + 1) : s1_o_cnt;
        end 
    
    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s1_o_sram_din_128_tmp <= 0;
            s1_o_sram_addr_128_tmp <= 0;
            s1_o_WE_128 <= 0;
            s1_o_sram_en_128 <= 0;
        end else begin
            s1_o_sram_din_128_tmp [255:128] <= (stage == S1 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout} : s1_o_sram_din_128_tmp;
            s1_o_sram_din_128_tmp [127:0] <= (stage == S1 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout} : s1_o_sram_din_128_tmp;
            s1_o_sram_addr_128_tmp [25:13] <= (stage == S1 && BPE1_o_vld && BPE1_o_rdy) ? s1_current_addr_2 : s1_o_sram_addr_128_tmp;
            s1_o_sram_addr_128_tmp [12:0] <= (stage == S1 && BPE1_o_vld && BPE1_o_rdy) ? s1_current_addr_1 : s1_o_sram_addr_128_tmp;
            s1_o_WE_128 <= {4{(stage == S1 && BPE1_o_vld && BPE1_o_rdy)}};
            s1_o_sram_en_128 <= (stage == S1 && BPE1_o_vld && BPE1_o_rdy);
        end 

    assign s1_o_sram_din_128 = (!phase) ? s1_o_sram_din_128_tmp[255:128]: s1_o_sram_din_128_tmp[127:0];
    assign s1_o_sram_addr_128 = (!phase) ? s1_o_sram_addr_128_tmp[25:13]: s1_o_sram_addr_128_tmp[12:0];

    

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            s1_addr <= 0;
        end else if (stage == S1 && BPE1_o_vld && BPE1_o_rdy) begin
            if (s1_addr == 31)
                s1_addr <= 64;       
            else if (s1_addr == 95)
                s1_addr <= 0;        
            else
                s1_addr <= s1_addr + 1; 
        end else begin
            s1_addr <= s1_addr;
        end
    end
    assign s1_current_addr_1 = 4* (s1_addr);  
    assign s1_current_addr_2 = 4* (s1_addr + 6'd32) ; 

//====================================== butterfly stage 2 ======================================// 
//============= stage 2 =============// 
// Arithmetic unit: BPE2             // 
// Read: sram 128 * 128              // 
// Write: sram 512 * 128             // 
//============= stage 2 =============//  

//============= Get s2 input data ===========//
reg [6:0] s2_i_cnt;

always@(posedge clk or negedge rstn) begin
    if(!rstn) begin
        s2_i_cnt <= 0;
    end else begin
        s2_i_cnt <= (stage == S2) ? ((s2_i_cnt == 7'd65) ? s2_i_cnt : s2_i_cnt + 1) : s2_i_cnt;
    end
end

//============= input to BPE1(data, coefficient) ===========//
    // ==========  data ========== //
    wire [12:0] s2_i_addr_1, s2_i_addr_2;

    assign s2_i_addr_1 = 4 * s2_i_cnt;
    assign s2_i_addr_2 = 4 * (7'd64 + s2_i_cnt);

    always@* begin
        s2_i_sram_addr_128_tmp [25:13] = (stage == S2 && s2_i_cnt <= 64) ? s2_i_addr_2 : s2_i_sram_addr_128_tmp;
        s2_i_sram_addr_128_tmp [12:0] = (stage == S2 && s2_i_cnt <= 64) ? s2_i_addr_1 : s2_i_sram_addr_128_tmp;
        s2_i_sram_en_128 = (stage == S2 && s2_i_cnt <= 64);
    end

    assign s2_i_sram_addr_128 = (!phase) ? s2_i_sram_addr_128_tmp[25:13]: s2_i_sram_addr_128_tmp[12:0];
     
    // always@(posedge clk_2x or negedge rstn) begin
    //     if(!rstn) begin
    //         s2_BPE1_ain <= 0;
    //         s2_BPE1_bin <= 0;
    //         s2_BPE1_i_vld <= 0;
    //     end else begin
    //         s2_BPE1_ain <= (phase && s2_i_cnt >= 1 && s2_i_cnt <= 64) ? sram_dout_128_buf : s2_BPE1_ain;
    //         s2_BPE1_bin <= (!phase && s2_i_cnt >= 1 && s2_i_cnt <= 64) ? sram_dout_128_buf : s2_BPE1_bin;
    //         s2_BPE1_i_vld <= (!phase && s2_i_cnt >= 1 && s2_i_cnt <= 64) ? 1 : 0;
    //     end 
    // end

    always@* begin
        s2_BPE1_ain = (phase && s2_i_cnt >= 1 && s2_i_cnt <= 64) ? sram_dout_128_buf : s2_BPE1_ain;
        s2_BPE1_bin = (!phase && s2_i_cnt >= 1 && s2_i_cnt <= 64) ? sram_dout_128_buf : s2_BPE1_bin;
        s2_BPE1_i_vld = (!phase && s2_i_cnt >= 1 && s2_i_cnt <= 64) ? 1 : 0;
    end

    // ==========  coef ========== //
    wire [7:0] s2_intt_addr;

    assign s2_intt_addr = 4 * (s2_i_cnt + 1);

    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s2_coef_sram_en_32  <= 0;
            s2_coef_WE_32 <= 4'b0;
            s2_coef_sram_addr_32 <= 0;
        end else begin
            s2_coef_sram_en_32  <= 1;
            s2_coef_WE_32 <= 4'b0;
            s2_coef_sram_addr_32 <= (mode == NTT) ? 12'b0 : s2_intt_addr;
        end 

    always @(posedge clk_2x or negedge rstn)
        if(!rstn) begin
            s2_BPE1_coef <= 0;
        end else begin
            if(!phase) begin
                case(mode)
                    NTT: begin
                        s2_BPE1_coef <= (s2_i_cnt <= 31) ? {8{sram_dout_32_buf[47:32]}} : {8{sram_dout_32_buf[63:48]}};
                    end
                    iNTT:begin
                        s2_BPE1_coef <= sram_dout_32_buf;
                        // if      (s2_i_cnt == 0 ) s2_BPE1_coef <= sram_dout_32_buf;
                        // else if (s2_i_cnt == 1 ) s2_BPE1_coef <= {W1[127:112]  ,W1[111:96]  ,W1[95:80]  ,W1[79:64]  ,W1[63:48]   ,W1[47:32]  ,W1[31:16]  ,W1[15:0] };
                        // else if (s2_i_cnt == 2 ) s2_BPE1_coef <= {W2[127:112]  ,W2[111:96]  ,W2[95:80]  ,W2[79:64]  ,W2[63:48]   ,W2[47:32]  ,W2[31:16]  ,W2[15:0] };
                        // else if (s2_i_cnt == 3 ) s2_BPE1_coef <= {W3[127:112]  ,W3[111:96]  ,W3[95:80]  ,W3[79:64]  ,W3[63:48]   ,W3[47:32]  ,W3[31:16]  ,W3[15:0] };
                        // else if (s2_i_cnt == 4 ) s2_BPE1_coef <= {W4[127:112]  ,W4[111:96]  ,W4[95:80]  ,W4[79:64]  ,W4[63:48]   ,W4[47:32]  ,W4[31:16]  ,W4[15:0] };
                        // else if (s2_i_cnt == 5 ) s2_BPE1_coef <= {W5[127:112]  ,W5[111:96]  ,W5[95:80]  ,W5[79:64]  ,W5[63:48]   ,W5[47:32]  ,W5[31:16]  ,W5[15:0] };
                        // else if (s2_i_cnt == 6 ) s2_BPE1_coef <= {W6[127:112]  ,W6[111:96]  ,W6[95:80]  ,W6[79:64]  ,W6[63:48]   ,W6[47:32]  ,W6[31:16]  ,W6[15:0] };
                        // else if (s2_i_cnt == 7 ) s2_BPE1_coef <= {W7[127:112]  ,W7[111:96]  ,W7[95:80]  ,W7[79:64]  ,W7[63:48]   ,W7[47:32]  ,W7[31:16]  ,W7[15:0] };
                        // else if (s2_i_cnt == 8 ) s2_BPE1_coef <= {W8[127:112]  ,W8[111:96]  ,W8[95:80]  ,W8[79:64]  ,W8[63:48]   ,W8[47:32]  ,W8[31:16]  ,W8[15:0] };
                        // else if (s2_i_cnt == 9 ) s2_BPE1_coef <= {W9[127:112]  ,W9[111:96]  ,W9[95:80]  ,W9[79:64]  ,W9[63:48]   ,W9[47:32]  ,W9[31:16]  ,W9[15:0] };
                        // else if (s2_i_cnt == 10) s2_BPE1_coef <= {W10[127:112] ,W10[111:96] ,W10[95:80] ,W10[79:64] ,W10[63:48]  ,W10[47:32] ,W10[31:16] ,W10[15:0]};
                        // else if (s2_i_cnt == 11) s2_BPE1_coef <= {W11[127:112] ,W11[111:96] ,W11[95:80] ,W11[79:64] ,W11[63:48]  ,W11[47:32] ,W11[31:16] ,W11[15:0]};
                        // else if (s2_i_cnt == 12) s2_BPE1_coef <= {W12[127:112] ,W12[111:96] ,W12[95:80] ,W12[79:64] ,W12[63:48]  ,W12[47:32] ,W12[31:16] ,W12[15:0]};
                        // else if (s2_i_cnt == 13) s2_BPE1_coef <= {W13[127:112] ,W13[111:96] ,W13[95:80] ,W13[79:64] ,W13[63:48]  ,W13[47:32] ,W13[31:16] ,W13[15:0]};
                        // else if (s2_i_cnt == 14) s2_BPE1_coef <= {W14[127:112] ,W14[111:96] ,W14[95:80] ,W14[79:64] ,W14[63:48]  ,W14[47:32] ,W14[31:16] ,W14[15:0]};
                        // else if (s2_i_cnt == 15) s2_BPE1_coef <= {W15[127:112] ,W15[111:96] ,W15[95:80] ,W15[79:64] ,W15[63:48]  ,W15[47:32] ,W15[31:16] ,W15[15:0]};
                        // else if (s2_i_cnt == 16) s2_BPE1_coef <= {W16[127:112] ,W16[111:96] ,W16[95:80] ,W16[79:64] ,W16[63:48]  ,W16[47:32] ,W16[31:16] ,W16[15:0]};
                        // else if (s2_i_cnt == 17) s2_BPE1_coef <= {W17[127:112] ,W17[111:96] ,W17[95:80] ,W17[79:64] ,W17[63:48]  ,W17[47:32] ,W17[31:16] ,W17[15:0]};
                        // else if (s2_i_cnt == 18) s2_BPE1_coef <= {W18[127:112] ,W18[111:96] ,W18[95:80] ,W18[79:64] ,W18[63:48]  ,W18[47:32] ,W18[31:16] ,W18[15:0]};
                        // else if (s2_i_cnt == 19) s2_BPE1_coef <= {W19[127:112] ,W19[111:96] ,W19[95:80] ,W19[79:64] ,W19[63:48]  ,W19[47:32] ,W19[31:16] ,W19[15:0]};
                        // else if (s2_i_cnt == 20) s2_BPE1_coef <= {W20[127:112] ,W20[111:96] ,W20[95:80] ,W20[79:64] ,W20[63:48]  ,W20[47:32] ,W20[31:16] ,W20[15:0]};
                        // else if (s2_i_cnt == 21) s2_BPE1_coef <= {W21[127:112] ,W21[111:96] ,W21[95:80] ,W21[79:64] ,W21[63:48]  ,W21[47:32] ,W21[31:16] ,W21[15:0]};
                        // else if (s2_i_cnt == 22) s2_BPE1_coef <= {W22[127:112] ,W22[111:96] ,W22[95:80] ,W22[79:64] ,W22[63:48]  ,W22[47:32] ,W22[31:16] ,W22[15:0]};
                        // else if (s2_i_cnt == 23) s2_BPE1_coef <= {W23[127:112] ,W23[111:96] ,W23[95:80] ,W23[79:64] ,W23[63:48]  ,W23[47:32] ,W23[31:16] ,W23[15:0]};
                        // else if (s2_i_cnt == 24) s2_BPE1_coef <= {W24[127:112] ,W24[111:96] ,W24[95:80] ,W24[79:64] ,W24[63:48]  ,W24[47:32] ,W24[31:16] ,W24[15:0]};
                        // else if (s2_i_cnt == 25) s2_BPE1_coef <= {W25[127:112] ,W25[111:96] ,W25[95:80] ,W25[79:64] ,W25[63:48]  ,W25[47:32] ,W25[31:16] ,W25[15:0]};
                        // else if (s2_i_cnt == 26) s2_BPE1_coef <= {W26[127:112] ,W26[111:96] ,W26[95:80] ,W26[79:64] ,W26[63:48]  ,W26[47:32] ,W26[31:16] ,W26[15:0]};
                        // else if (s2_i_cnt == 27) s2_BPE1_coef <= {W27[127:112] ,W27[111:96] ,W27[95:80] ,W27[79:64] ,W27[63:48]  ,W27[47:32] ,W27[31:16] ,W27[15:0]};
                        // else if (s2_i_cnt == 28) s2_BPE1_coef <= {W28[127:112] ,W28[111:96] ,W28[95:80] ,W28[79:64] ,W28[63:48]  ,W28[47:32] ,W28[31:16] ,W28[15:0]};
                        // else if (s2_i_cnt == 29) s2_BPE1_coef <= {W29[127:112] ,W29[111:96] ,W29[95:80] ,W29[79:64] ,W29[63:48]  ,W29[47:32] ,W29[31:16] ,W29[15:0]};
                        // else if (s2_i_cnt == 30) s2_BPE1_coef <= {W30[127:112] ,W30[111:96] ,W30[95:80] ,W30[79:64] ,W30[63:48]  ,W30[47:32] ,W30[31:16] ,W30[15:0]};
                        // else if (s2_i_cnt == 31) s2_BPE1_coef <= {W31[127:112] ,W31[111:96] ,W31[95:80] ,W31[79:64] ,W31[63:48]  ,W31[47:32] ,W31[31:16] ,W31[15:0]};
                        // else if (s2_i_cnt == 32) s2_BPE1_coef <= {W0[127:112]  ,W0[111:96]  ,W0[95:80]  ,W0[79:64]  ,W0[63:48]   ,W0[47:32]  ,W0[31:16]  ,W0[15:0] };
                        // else if (s2_i_cnt == 33) s2_BPE1_coef <= {W1[127:112]  ,W1[111:96]  ,W1[95:80]  ,W1[79:64]  ,W1[63:48]   ,W1[47:32]  ,W1[31:16]  ,W1[15:0] };
                        // else if (s2_i_cnt == 34) s2_BPE1_coef <= {W2[127:112]  ,W2[111:96]  ,W2[95:80]  ,W2[79:64]  ,W2[63:48]   ,W2[47:32]  ,W2[31:16]  ,W2[15:0] };
                        // else if (s2_i_cnt == 35) s2_BPE1_coef <= {W3[127:112]  ,W3[111:96]  ,W3[95:80]  ,W3[79:64]  ,W3[63:48]   ,W3[47:32]  ,W3[31:16]  ,W3[15:0] };
                        // else if (s2_i_cnt == 36) s2_BPE1_coef <= {W4[127:112]  ,W4[111:96]  ,W4[95:80]  ,W4[79:64]  ,W4[63:48]   ,W4[47:32]  ,W4[31:16]  ,W4[15:0] };
                        // else if (s2_i_cnt == 37) s2_BPE1_coef <= {W5[127:112]  ,W5[111:96]  ,W5[95:80]  ,W5[79:64]  ,W5[63:48]   ,W5[47:32]  ,W5[31:16]  ,W5[15:0] };
                        // else if (s2_i_cnt == 38) s2_BPE1_coef <= {W6[127:112]  ,W6[111:96]  ,W6[95:80]  ,W6[79:64]  ,W6[63:48]   ,W6[47:32]  ,W6[31:16]  ,W6[15:0] };
                        // else if (s2_i_cnt == 39) s2_BPE1_coef <= {W7[127:112]  ,W7[111:96]  ,W7[95:80]  ,W7[79:64]  ,W7[63:48]   ,W7[47:32]  ,W7[31:16]  ,W7[15:0] };
                        // else if (s2_i_cnt == 40) s2_BPE1_coef <= {W8[127:112]  ,W8[111:96]  ,W8[95:80]  ,W8[79:64]  ,W8[63:48]   ,W8[47:32]  ,W8[31:16]  ,W8[15:0] };
                        // else if (s2_i_cnt == 41) s2_BPE1_coef <= {W9[127:112]  ,W9[111:96]  ,W9[95:80]  ,W9[79:64]  ,W9[63:48]   ,W9[47:32]  ,W9[31:16]  ,W9[15:0] };
                        // else if (s2_i_cnt == 42) s2_BPE1_coef <= {W10[127:112] ,W10[111:96] ,W10[95:80] ,W10[79:64] ,W10[63:48]  ,W10[47:32] ,W10[31:16] ,W10[15:0]};
                        // else if (s2_i_cnt == 43) s2_BPE1_coef <= {W11[127:112] ,W11[111:96] ,W11[95:80] ,W11[79:64] ,W11[63:48]  ,W11[47:32] ,W11[31:16] ,W11[15:0]};
                        // else if (s2_i_cnt == 44) s2_BPE1_coef <= {W12[127:112] ,W12[111:96] ,W12[95:80] ,W12[79:64] ,W12[63:48]  ,W12[47:32] ,W12[31:16] ,W12[15:0]};
                        // else if (s2_i_cnt == 45) s2_BPE1_coef <= {W13[127:112] ,W13[111:96] ,W13[95:80] ,W13[79:64] ,W13[63:48]  ,W13[47:32] ,W13[31:16] ,W13[15:0]};
                        // else if (s2_i_cnt == 46) s2_BPE1_coef <= {W14[127:112] ,W14[111:96] ,W14[95:80] ,W14[79:64] ,W14[63:48]  ,W14[47:32] ,W14[31:16] ,W14[15:0]};
                        // else if (s2_i_cnt == 47) s2_BPE1_coef <= {W15[127:112] ,W15[111:96] ,W15[95:80] ,W15[79:64] ,W15[63:48]  ,W15[47:32] ,W15[31:16] ,W15[15:0]};
                        // else if (s2_i_cnt == 48) s2_BPE1_coef <= {W16[127:112] ,W16[111:96] ,W16[95:80] ,W16[79:64] ,W16[63:48]  ,W16[47:32] ,W16[31:16] ,W16[15:0]};
                        // else if (s2_i_cnt == 49) s2_BPE1_coef <= {W17[127:112] ,W17[111:96] ,W17[95:80] ,W17[79:64] ,W17[63:48]  ,W17[47:32] ,W17[31:16] ,W17[15:0]};
                        // else if (s2_i_cnt == 50) s2_BPE1_coef <= {W18[127:112] ,W18[111:96] ,W18[95:80] ,W18[79:64] ,W18[63:48]  ,W18[47:32] ,W18[31:16] ,W18[15:0]};
                        // else if (s2_i_cnt == 51) s2_BPE1_coef <= {W19[127:112] ,W19[111:96] ,W19[95:80] ,W19[79:64] ,W19[63:48]  ,W19[47:32] ,W19[31:16] ,W19[15:0]};
                        // else if (s2_i_cnt == 52) s2_BPE1_coef <= {W20[127:112] ,W20[111:96] ,W20[95:80] ,W20[79:64] ,W20[63:48]  ,W20[47:32] ,W20[31:16] ,W20[15:0]};
                        // else if (s2_i_cnt == 53) s2_BPE1_coef <= {W21[127:112] ,W21[111:96] ,W21[95:80] ,W21[79:64] ,W21[63:48]  ,W21[47:32] ,W21[31:16] ,W21[15:0]};
                        // else if (s2_i_cnt == 54) s2_BPE1_coef <= {W22[127:112] ,W22[111:96] ,W22[95:80] ,W22[79:64] ,W22[63:48]  ,W22[47:32] ,W22[31:16] ,W22[15:0]};
                        // else if (s2_i_cnt == 55) s2_BPE1_coef <= {W23[127:112] ,W23[111:96] ,W23[95:80] ,W23[79:64] ,W23[63:48]  ,W23[47:32] ,W23[31:16] ,W23[15:0]};
                        // else if (s2_i_cnt == 56) s2_BPE1_coef <= {W24[127:112] ,W24[111:96] ,W24[95:80] ,W24[79:64] ,W24[63:48]  ,W24[47:32] ,W24[31:16] ,W24[15:0]};
                        // else if (s2_i_cnt == 57) s2_BPE1_coef <= {W25[127:112] ,W25[111:96] ,W25[95:80] ,W25[79:64] ,W25[63:48]  ,W25[47:32] ,W25[31:16] ,W25[15:0]};
                        // else if (s2_i_cnt == 58) s2_BPE1_coef <= {W26[127:112] ,W26[111:96] ,W26[95:80] ,W26[79:64] ,W26[63:48]  ,W26[47:32] ,W26[31:16] ,W26[15:0]};
                        // else if (s2_i_cnt == 59) s2_BPE1_coef <= {W27[127:112] ,W27[111:96] ,W27[95:80] ,W27[79:64] ,W27[63:48]  ,W27[47:32] ,W27[31:16] ,W27[15:0]};
                        // else if (s2_i_cnt == 60) s2_BPE1_coef <= {W28[127:112] ,W28[111:96] ,W28[95:80] ,W28[79:64] ,W28[63:48]  ,W28[47:32] ,W28[31:16] ,W28[15:0]};
                        // else if (s2_i_cnt == 61) s2_BPE1_coef <= {W29[127:112] ,W29[111:96] ,W29[95:80] ,W29[79:64] ,W29[63:48]  ,W29[47:32] ,W29[31:16] ,W29[15:0]};
                        // else if (s2_i_cnt == 62) s2_BPE1_coef <= {W30[127:112] ,W30[111:96] ,W30[95:80] ,W30[79:64] ,W30[63:48]  ,W30[47:32] ,W30[31:16] ,W30[15:0]};
                        // else if (s2_i_cnt == 63) s2_BPE1_coef <= {W31[127:112] ,W31[111:96] ,W31[95:80] ,W31[79:64] ,W31[63:48]  ,W31[47:32] ,W31[31:16] ,W31[15:0]};
                        // else s2_BPE1_coef <= s2_BPE1_coef;
                    end
                endcase
            end else begin
                s2_BPE1_coef <= s2_BPE1_coef;
            end
        end

//============= output to bram 512===========//
    reg [6:0] s2_addr; 
    wire [12:0] s2_current_addr_1, s2_current_addr_2;

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s2_o_cnt <= 0;
        end else begin
            s2_o_cnt <= (stage ==S2 && BPE1_o_vld && BPE1_o_rdy) ? 
                        ((s2_o_cnt == 7'd64) ? 0 : s2_o_cnt + 1) : s2_o_cnt;
        end 

    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s2_o_sram_din_512_tmp <= 0;
            s2_o_sram_addr_512_tmp <= 0;
            s2_o_WE_512 <= 0;
            s2_o_sram_en_512 <= 0;
        end else begin
            s2_o_sram_din_512_tmp [255:128] <= (stage == S2 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout} : s2_o_sram_din_512_tmp[255:128];
            s2_o_sram_din_512_tmp [127:0] <= (stage == S2 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout} : s2_o_sram_din_512_tmp[127:0];
            s2_o_sram_addr_512_tmp [25:13] <= (stage == S2 && BPE1_o_vld && BPE1_o_rdy) ? s2_current_addr_2 : s2_o_sram_addr_512_tmp[25:13];
            s2_o_sram_addr_512_tmp [12:0] <= (stage == S2 && BPE1_o_vld && BPE1_o_rdy) ? s2_current_addr_1 : s2_o_sram_addr_512_tmp[12:0];
            s2_o_WE_512 <= {4{(stage == S2 && BPE1_o_vld && BPE1_o_rdy)}};
            s2_o_sram_en_512 <= (stage == S2 && BPE1_o_vld && BPE1_o_rdy);
        end 

    assign s2_o_sram_din_512 = (!phase) ? s2_o_sram_din_512_tmp[255:128]: s2_o_sram_din_512_tmp[127:0];
    assign s2_o_sram_addr_512 = (!phase) ? s2_o_sram_addr_512_tmp[25:13]: s2_o_sram_addr_512_tmp[12:0];

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            s2_addr <= 0;
        end else if (stage == S2 && BPE1_o_vld && BPE1_o_rdy) begin
            case (s2_addr)
                15:  s2_addr <= 64;
                47:  s2_addr <= 96;
                79:  s2_addr <= 32;
                111: s2_addr <= 0;
                default: s2_addr <= s2_addr + 1;
            endcase
        end else begin
            s2_addr <= s2_addr;
        end
    end

    assign s2_current_addr_1 = 4 * s2_addr;
    assign s2_current_addr_2 = 4 * (5'd16 + s2_addr);

//====================================== butterfly stage 3 ======================================// 
//============= stage 3 =============// 
// Arithmetic unit: BPE1             // 
// Read: sram 512 * 128              // 
// Write: sram 128 * 128             // 
//============= stage 3 =============//  

//============= Get s3 input data ===========//
reg [6:0] s3_i_cnt;

always@(posedge clk or negedge rstn) begin
    if(!rstn) begin
        s3_i_cnt <= 0;
    end else begin
        s3_i_cnt <= (stage == S3) ? ((s3_i_cnt == 7'd65) ? s3_i_cnt : s3_i_cnt + 1) : s3_i_cnt;
    end
end

//============= input to BPE1(data, coefficient) ===========//
    // ==========  data ========== //   
    wire [12:0] s3_i_addr_1, s3_i_addr_2;

    assign s3_i_addr_1 = 4 * s3_i_cnt;
    assign s3_i_addr_2 = 4 * (7'd64 + s3_i_cnt);

    always@* begin
        s3_i_sram_addr_512_tmp [25:13] = (stage == S3 && s3_i_cnt <= 64) ? s3_i_addr_2 : s3_i_sram_addr_512_tmp;
        s3_i_sram_addr_512_tmp [12:0] = (stage == S3 && s3_i_cnt <= 64) ? s3_i_addr_1 : s3_i_sram_addr_512_tmp;
        s3_i_sram_en_512 = (stage == S3 && s3_i_cnt <= 64);
    end

    assign s3_i_sram_addr_512 = (!phase) ? s3_i_sram_addr_512_tmp[25:13]: s3_i_sram_addr_512_tmp[12:0];
     
    // always@(posedge clk_2x or negedge rstn) begin
    //     if(!rstn) begin
    //         s3_BPE1_ain <= 0;
    //         s3_BPE1_bin <= 0;
    //         s3_BPE1_i_vld <= 0;
    //     end else begin
    //         s3_BPE1_ain <= (!phase && s3_i_cnt >= 1 && s3_i_cnt <= 65) ? sram_dout_512_buf : s3_BPE1_ain;
    //         s3_BPE1_bin <= (phase && s3_i_cnt >= 1 && s3_i_cnt <= 65) ? sram_dout_512_buf : s3_BPE1_bin;
    //         s3_BPE1_i_vld <= (phase && s3_i_cnt >= 1 && s3_i_cnt <= 65) ? 1 : 0;
    //     end 
    // end

    always@* begin
        s3_BPE1_ain = (phase && s3_i_cnt >= 1 && s3_i_cnt <= 64) ? sram_dout_512_buf : s3_BPE1_ain;
        s3_BPE1_bin = (!phase && s3_i_cnt >= 1 && s3_i_cnt <= 64) ? sram_dout_512_buf : s3_BPE1_bin;
        s3_BPE1_i_vld = (!phase && s3_i_cnt >= 1 && s3_i_cnt <= 64) ? 1 : 0;
    end

    // ==========  coef ========== //
    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s3_coef_sram_en_32  <= 0;
            s3_coef_WE_32 <= 4'b0;
            s3_coef_sram_addr_32 <= 0;
        end else begin
            s3_coef_sram_en_32  <= 1;
            s3_coef_WE_32 <= 4'b0;
            s3_coef_sram_addr_32 <= (s3_i_cnt == 65) ? 12'd4 : 12'd0;
        end 

    always @(posedge clk_2x or negedge rstn)
        if(!rstn) begin
            s3_BPE1_coef <= 0;
        end else begin
            if(!phase) begin
                case(mode) 
                    NTT: begin
                        if((s3_i_cnt >= 0 && s3_i_cnt <= 15)) s3_BPE1_coef <=        {8{sram_dout_32_buf[79:64]}};
                        else if((s3_i_cnt >= 16 && s3_i_cnt <= 31)) s3_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if((s3_i_cnt >= 32 && s3_i_cnt <= 47)) s3_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if((s3_i_cnt >= 48 && s3_i_cnt <= 63)) s3_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else s3_BPE1_coef <= s3_BPE1_coef;
                    end
                    iNTT: begin
                        if      (s3_i_cnt == 7'd0 ) s3_BPE1_coef <= {W32[127:112], W32[111:96], W32[95:80], W32[79:64], W32[63:48], W32[47:32], W32[31:16], W32[15:0]};
                        else if (s3_i_cnt == 7'd1 ) s3_BPE1_coef <= {W33[127:112], W33[111:96], W33[95:80], W33[79:64], W33[63:48], W33[47:32], W33[31:16], W33[15:0]};
                        else if (s3_i_cnt == 7'd2 ) s3_BPE1_coef <= {W34[127:112], W34[111:96], W34[95:80], W34[79:64], W34[63:48], W34[47:32], W34[31:16], W34[15:0]};
                        else if (s3_i_cnt == 7'd3 ) s3_BPE1_coef <= {W35[127:112], W35[111:96], W35[95:80], W35[79:64], W35[63:48], W35[47:32], W35[31:16], W35[15:0]};
                        else if (s3_i_cnt == 7'd4 ) s3_BPE1_coef <= {W36[127:112], W36[111:96], W36[95:80], W36[79:64], W36[63:48], W36[47:32], W36[31:16], W36[15:0]};
                        else if (s3_i_cnt == 7'd5 ) s3_BPE1_coef <= {W37[127:112], W37[111:96], W37[95:80], W37[79:64], W37[63:48], W37[47:32], W37[31:16], W37[15:0]};
                        else if (s3_i_cnt == 7'd6 ) s3_BPE1_coef <= {W38[127:112], W38[111:96], W38[95:80], W38[79:64], W38[63:48], W38[47:32], W38[31:16], W38[15:0]};
                        else if (s3_i_cnt == 7'd7 ) s3_BPE1_coef <= {W39[127:112], W39[111:96], W39[95:80], W39[79:64], W39[63:48], W39[47:32], W39[31:16], W39[15:0]};
                        else if (s3_i_cnt == 7'd8 ) s3_BPE1_coef <= {W40[127:112], W40[111:96], W40[95:80], W40[79:64], W40[63:48], W40[47:32], W40[31:16], W40[15:0]};
                        else if (s3_i_cnt == 7'd9 ) s3_BPE1_coef <= {W41[127:112], W41[111:96], W41[95:80], W41[79:64], W41[63:48], W41[47:32], W41[31:16], W41[15:0]};
                        else if (s3_i_cnt == 7'd10) s3_BPE1_coef <= {W42[127:112], W42[111:96], W42[95:80], W42[79:64], W42[63:48], W42[47:32], W42[31:16], W42[15:0]};
                        else if (s3_i_cnt == 7'd11) s3_BPE1_coef <= {W43[127:112], W43[111:96], W43[95:80], W43[79:64], W43[63:48], W43[47:32], W43[31:16], W43[15:0]};
                        else if (s3_i_cnt == 7'd12) s3_BPE1_coef <= {W44[127:112], W44[111:96], W44[95:80], W44[79:64], W44[63:48], W44[47:32], W44[31:16], W44[15:0]};
                        else if (s3_i_cnt == 7'd13) s3_BPE1_coef <= {W45[127:112], W45[111:96], W45[95:80], W45[79:64], W45[63:48], W45[47:32], W45[31:16], W45[15:0]};
                        else if (s3_i_cnt == 7'd14) s3_BPE1_coef <= {W46[127:112], W46[111:96], W46[95:80], W46[79:64], W46[63:48], W46[47:32], W46[31:16], W46[15:0]};
                        else if (s3_i_cnt == 7'd15) s3_BPE1_coef <= {W47[127:112], W47[111:96], W47[95:80], W47[79:64], W47[63:48], W47[47:32], W47[31:16], W47[15:0]};
                        else if (s3_i_cnt == 7'd16) s3_BPE1_coef <= {W32[127:112], W32[111:96], W32[95:80], W32[79:64], W32[63:48], W32[47:32], W32[31:16], W32[15:0]};
                        else if (s3_i_cnt == 7'd17) s3_BPE1_coef <= {W33[127:112], W33[111:96], W33[95:80], W33[79:64], W33[63:48], W33[47:32], W33[31:16], W33[15:0]};
                        else if (s3_i_cnt == 7'd18) s3_BPE1_coef <= {W34[127:112], W34[111:96], W34[95:80], W34[79:64], W34[63:48], W34[47:32], W34[31:16], W34[15:0]};
                        else if (s3_i_cnt == 7'd19) s3_BPE1_coef <= {W35[127:112], W35[111:96], W35[95:80], W35[79:64], W35[63:48], W35[47:32], W35[31:16], W35[15:0]};
                        else if (s3_i_cnt == 7'd20) s3_BPE1_coef <= {W36[127:112], W36[111:96], W36[95:80], W36[79:64], W36[63:48], W36[47:32], W36[31:16], W36[15:0]};
                        else if (s3_i_cnt == 7'd21) s3_BPE1_coef <= {W37[127:112], W37[111:96], W37[95:80], W37[79:64], W37[63:48], W37[47:32], W37[31:16], W37[15:0]};
                        else if (s3_i_cnt == 7'd22) s3_BPE1_coef <= {W38[127:112], W38[111:96], W38[95:80], W38[79:64], W38[63:48], W38[47:32], W38[31:16], W38[15:0]};
                        else if (s3_i_cnt == 7'd23) s3_BPE1_coef <= {W39[127:112], W39[111:96], W39[95:80], W39[79:64], W39[63:48], W39[47:32], W39[31:16], W39[15:0]};
                        else if (s3_i_cnt == 7'd24) s3_BPE1_coef <= {W40[127:112], W40[111:96], W40[95:80], W40[79:64], W40[63:48], W40[47:32], W40[31:16], W40[15:0]};
                        else if (s3_i_cnt == 7'd25) s3_BPE1_coef <= {W41[127:112], W41[111:96], W41[95:80], W41[79:64], W41[63:48], W41[47:32], W41[31:16], W41[15:0]};
                        else if (s3_i_cnt == 7'd26) s3_BPE1_coef <= {W42[127:112], W42[111:96], W42[95:80], W42[79:64], W42[63:48], W42[47:32], W42[31:16], W42[15:0]};
                        else if (s3_i_cnt == 7'd27) s3_BPE1_coef <= {W43[127:112], W43[111:96], W43[95:80], W43[79:64], W43[63:48], W43[47:32], W43[31:16], W43[15:0]};
                        else if (s3_i_cnt == 7'd28) s3_BPE1_coef <= {W44[127:112], W44[111:96], W44[95:80], W44[79:64], W44[63:48], W44[47:32], W44[31:16], W44[15:0]};
                        else if (s3_i_cnt == 7'd29) s3_BPE1_coef <= {W45[127:112], W45[111:96], W45[95:80], W45[79:64], W45[63:48], W45[47:32], W45[31:16], W45[15:0]};
                        else if (s3_i_cnt == 7'd30) s3_BPE1_coef <= {W46[127:112], W46[111:96], W46[95:80], W46[79:64], W46[63:48], W46[47:32], W46[31:16], W46[15:0]};
                        else if (s3_i_cnt == 7'd31) s3_BPE1_coef <= {W47[127:112], W47[111:96], W47[95:80], W47[79:64], W47[63:48], W47[47:32], W47[31:16], W47[15:0]};
                        else if (s3_i_cnt == 7'd32) s3_BPE1_coef <= {W32[127:112], W32[111:96], W32[95:80], W32[79:64], W32[63:48], W32[47:32], W32[31:16], W32[15:0]};
                        else if (s3_i_cnt == 7'd33) s3_BPE1_coef <= {W33[127:112], W33[111:96], W33[95:80], W33[79:64], W33[63:48], W33[47:32], W33[31:16], W33[15:0]};
                        else if (s3_i_cnt == 7'd34) s3_BPE1_coef <= {W34[127:112], W34[111:96], W34[95:80], W34[79:64], W34[63:48], W34[47:32], W34[31:16], W34[15:0]};
                        else if (s3_i_cnt == 7'd35) s3_BPE1_coef <= {W35[127:112], W35[111:96], W35[95:80], W35[79:64], W35[63:48], W35[47:32], W35[31:16], W35[15:0]};
                        else if (s3_i_cnt == 7'd36) s3_BPE1_coef <= {W36[127:112], W36[111:96], W36[95:80], W36[79:64], W36[63:48], W36[47:32], W36[31:16], W36[15:0]};
                        else if (s3_i_cnt == 7'd37) s3_BPE1_coef <= {W37[127:112], W37[111:96], W37[95:80], W37[79:64], W37[63:48], W37[47:32], W37[31:16], W37[15:0]};
                        else if (s3_i_cnt == 7'd38) s3_BPE1_coef <= {W38[127:112], W38[111:96], W38[95:80], W38[79:64], W38[63:48], W38[47:32], W38[31:16], W38[15:0]};
                        else if (s3_i_cnt == 7'd39) s3_BPE1_coef <= {W39[127:112], W39[111:96], W39[95:80], W39[79:64], W39[63:48], W39[47:32], W39[31:16], W39[15:0]};
                        else if (s3_i_cnt == 7'd40) s3_BPE1_coef <= {W40[127:112], W40[111:96], W40[95:80], W40[79:64], W40[63:48], W40[47:32], W40[31:16], W40[15:0]};
                        else if (s3_i_cnt == 7'd41) s3_BPE1_coef <= {W41[127:112], W41[111:96], W41[95:80], W41[79:64], W41[63:48], W41[47:32], W41[31:16], W41[15:0]};
                        else if (s3_i_cnt == 7'd42) s3_BPE1_coef <= {W42[127:112], W42[111:96], W42[95:80], W42[79:64], W42[63:48], W42[47:32], W42[31:16], W42[15:0]};
                        else if (s3_i_cnt == 7'd43) s3_BPE1_coef <= {W43[127:112], W43[111:96], W43[95:80], W43[79:64], W43[63:48], W43[47:32], W43[31:16], W43[15:0]};
                        else if (s3_i_cnt == 7'd44) s3_BPE1_coef <= {W44[127:112], W44[111:96], W44[95:80], W44[79:64], W44[63:48], W44[47:32], W44[31:16], W44[15:0]};
                        else if (s3_i_cnt == 7'd45) s3_BPE1_coef <= {W45[127:112], W45[111:96], W45[95:80], W45[79:64], W45[63:48], W45[47:32], W45[31:16], W45[15:0]};
                        else if (s3_i_cnt == 7'd46) s3_BPE1_coef <= {W46[127:112], W46[111:96], W46[95:80], W46[79:64], W46[63:48], W46[47:32], W46[31:16], W46[15:0]};
                        else if (s3_i_cnt == 7'd47) s3_BPE1_coef <= {W47[127:112], W47[111:96], W47[95:80], W47[79:64], W47[63:48], W47[47:32], W47[31:16], W47[15:0]};
                        else if (s3_i_cnt == 7'd48) s3_BPE1_coef <= {W32[127:112], W32[111:96], W32[95:80], W32[79:64], W32[63:48], W32[47:32], W32[31:16], W32[15:0]};
                        else if (s3_i_cnt == 7'd49) s3_BPE1_coef <= {W33[127:112], W33[111:96], W33[95:80], W33[79:64], W33[63:48], W33[47:32], W33[31:16], W33[15:0]};
                        else if (s3_i_cnt == 7'd50) s3_BPE1_coef <= {W34[127:112], W34[111:96], W34[95:80], W34[79:64], W34[63:48], W34[47:32], W34[31:16], W34[15:0]};
                        else if (s3_i_cnt == 7'd51) s3_BPE1_coef <= {W35[127:112], W35[111:96], W35[95:80], W35[79:64], W35[63:48], W35[47:32], W35[31:16], W35[15:0]};
                        else if (s3_i_cnt == 7'd52) s3_BPE1_coef <= {W36[127:112], W36[111:96], W36[95:80], W36[79:64], W36[63:48], W36[47:32], W36[31:16], W36[15:0]};
                        else if (s3_i_cnt == 7'd53) s3_BPE1_coef <= {W37[127:112], W37[111:96], W37[95:80], W37[79:64], W37[63:48], W37[47:32], W37[31:16], W37[15:0]};
                        else if (s3_i_cnt == 7'd54) s3_BPE1_coef <= {W38[127:112], W38[111:96], W38[95:80], W38[79:64], W38[63:48], W38[47:32], W38[31:16], W38[15:0]};
                        else if (s3_i_cnt == 7'd55) s3_BPE1_coef <= {W39[127:112], W39[111:96], W39[95:80], W39[79:64], W39[63:48], W39[47:32], W39[31:16], W39[15:0]};
                        else if (s3_i_cnt == 7'd56) s3_BPE1_coef <= {W40[127:112], W40[111:96], W40[95:80], W40[79:64], W40[63:48], W40[47:32], W40[31:16], W40[15:0]};
                        else if (s3_i_cnt == 7'd57) s3_BPE1_coef <= {W41[127:112], W41[111:96], W41[95:80], W41[79:64], W41[63:48], W41[47:32], W41[31:16], W41[15:0]};
                        else if (s3_i_cnt == 7'd58) s3_BPE1_coef <= {W42[127:112], W42[111:96], W42[95:80], W42[79:64], W42[63:48], W42[47:32], W42[31:16], W42[15:0]};
                        else if (s3_i_cnt == 7'd59) s3_BPE1_coef <= {W43[127:112], W43[111:96], W43[95:80], W43[79:64], W43[63:48], W43[47:32], W43[31:16], W43[15:0]};
                        else if (s3_i_cnt == 7'd60) s3_BPE1_coef <= {W44[127:112], W44[111:96], W44[95:80], W44[79:64], W44[63:48], W44[47:32], W44[31:16], W44[15:0]};
                        else if (s3_i_cnt == 7'd61) s3_BPE1_coef <= {W45[127:112], W45[111:96], W45[95:80], W45[79:64], W45[63:48], W45[47:32], W45[31:16], W45[15:0]};
                        else if (s3_i_cnt == 7'd62) s3_BPE1_coef <= {W46[127:112], W46[111:96], W46[95:80], W46[79:64], W46[63:48], W46[47:32], W46[31:16], W46[15:0]};
                        else if (s3_i_cnt == 7'd63) s3_BPE1_coef <= {W47[127:112], W47[111:96], W47[95:80], W47[79:64], W47[63:48], W47[47:32], W47[31:16], W47[15:0]};
                        else s3_BPE1_coef <= s3_BPE1_coef;
                    end
                endcase
            end else begin
                s3_BPE1_coef <= s3_BPE1_coef;
            end
        end

//============= output to bram 512===========//
    reg [6:0] s3_addr; 
    wire [12:0] s3_current_addr_1, s3_current_addr_2;

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s3_o_cnt <= 0;
        end else begin
            s3_o_cnt <= (stage == S3 && BPE1_o_vld && BPE1_o_rdy) ? 
                        ((s3_o_cnt == 7'd64) ? 0 : s3_o_cnt + 1) : s3_o_cnt;
        end 

    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s3_o_sram_din_128_tmp <= 0;
            s3_o_sram_addr_128_tmp <= 0;
            s3_o_WE_128 <= 0;
            s3_o_sram_en_128 <= 0;
        end else begin
            s3_o_sram_din_128_tmp [255:128] <= (stage == S3 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout} : s3_o_sram_din_128_tmp[255:128];
            s3_o_sram_din_128_tmp [127:0] <= (stage == S3 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout} : s3_o_sram_din_128_tmp[127:0];
            s3_o_sram_addr_128_tmp [25:13] <= (stage == S3 && BPE1_o_vld && BPE1_o_rdy) ? s3_current_addr_2 : s3_o_sram_addr_128_tmp[25:13];
            s3_o_sram_addr_128_tmp [12:0] <= (stage == S3 && BPE1_o_vld && BPE1_o_rdy) ? s3_current_addr_1 : s3_o_sram_addr_128_tmp[12:0];
            s3_o_WE_128 <= {4{(stage == S3 && BPE1_o_vld && BPE1_o_rdy)}};
            s3_o_sram_en_128 <= (stage == S3 && BPE1_o_vld && BPE1_o_rdy);
        end 

    assign s3_o_sram_din_128 = (!phase) ? s3_o_sram_din_128_tmp[255:128]: s3_o_sram_din_128_tmp[127:0];
    assign s3_o_sram_addr_128 = (!phase) ? s3_o_sram_addr_128_tmp[25:13]: s3_o_sram_addr_128_tmp[12:0];

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            s3_addr <= 0;
        end else if (stage == S3 && BPE1_o_vld && BPE1_o_rdy) begin
            case (s3_addr)
                7:  s3_addr <= 64;
                71:  s3_addr <= 16;
                23:  s3_addr <= 80;
                87:  s3_addr <= 32;
                39:  s3_addr <= 96;
                103: s3_addr <= 48;
                55: s3_addr <= 112;
                119: s3_addr <= 0;
                default: s3_addr <= s3_addr + 1;
            endcase
        end else begin
            s3_addr <= s3_addr;
        end
    end

    assign s3_current_addr_1 = 4 * s3_addr;
    assign s3_current_addr_2 = 4 * (5'd8 + s3_addr);

//====================================== butterfly stage 4 ======================================// 
//============= stage 4 =============// 
// Arithmetic unit: BPE1             // 
// Read: sram 128 * 128              // 
// Write: sram 512 * 128             // 
//============= stage 4 =============//  

//============= Get s3 input data ===========//
reg [6:0] s4_i_cnt;

always@(posedge clk or negedge rstn) begin
    if(!rstn) begin
        s4_i_cnt <= 0;
    end else begin
        s4_i_cnt <= (stage == S4) ? ((s4_i_cnt == 7'd65) ? s4_i_cnt : s4_i_cnt + 1) : s4_i_cnt;
    end
end

//============= input to BPE1(data, coefficient) ===========//
    // ==========  data ========== //
    wire [12:0] s4_i_addr_1, s4_i_addr_2;

    assign s4_i_addr_1 = 4 * s4_i_cnt;
    assign s4_i_addr_2 = 4 * (7'd64 + s4_i_cnt);

    always@* begin
        s4_i_sram_addr_128_tmp [25:13] = (stage == S4 && s4_i_cnt <= 64) ? s4_i_addr_2 : s4_i_sram_addr_128_tmp;
        s4_i_sram_addr_128_tmp [12:0] = (stage == S4 && s4_i_cnt <= 64) ? s4_i_addr_1 : s4_i_sram_addr_128_tmp;
        s4_i_sram_en_128 = (stage == S4 && s4_i_cnt <= 64);
    end

    assign s4_i_sram_addr_128 = (!phase) ? s4_i_sram_addr_128_tmp[25:13]: s4_i_sram_addr_128_tmp[12:0];
     
    // always@(posedge clk_2x or negedge rstn) begin
    //     if(!rstn) begin
    //         s4_BPE1_ain <= 0;
    //         s4_BPE1_bin <= 0;
    //         s4_BPE1_i_vld <= 0;
    //     end else begin
    //         s4_BPE1_ain <= (!phase && s4_i_cnt >= 1 && s4_i_cnt <= 65) ? sram_dout_128_buf : s4_BPE1_ain;
    //         s4_BPE1_bin <= (phase && s4_i_cnt >= 1 && s4_i_cnt <= 65) ? sram_dout_128_buf : s4_BPE1_bin;
    //         s4_BPE1_i_vld <= (phase && s4_i_cnt >= 1 && s4_i_cnt <= 65) ? 1 : 0;
    //     end 
    // end

    always@* begin
        s4_BPE1_ain = (phase && s4_i_cnt >= 1 && s4_i_cnt <= 64) ? sram_dout_128_buf : s4_BPE1_ain;
        s4_BPE1_bin = (!phase && s4_i_cnt >= 1 && s4_i_cnt <= 64) ? sram_dout_128_buf : s4_BPE1_bin;
        s4_BPE1_i_vld = (!phase && s4_i_cnt >= 1 && s4_i_cnt <= 64) ? 1 : 0;
    end

    // ==========  coef ========== //
    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s4_coef_sram_en_32  <= 0;
            s4_coef_WE_32 <= 4'b0;
            s4_coef_sram_addr_32 <= 0;
        end else begin
            s4_coef_sram_en_32  <= 1;
            s4_coef_WE_32 <= 4'b0;
            s4_coef_sram_addr_32 <= (s4_i_cnt == 7'd65) ? 12'd8 : 12'd4;
        end 

    always @(posedge clk_2x or negedge rstn)
        if(!rstn) begin
            s4_BPE1_coef <= 0;
        end else begin
            if(!phase) begin
                case(mode)
                    NTT: begin
                        if((s4_i_cnt >= 0 && s4_i_cnt <= 7)) s4_BPE1_coef        <=  {8{sram_dout_32_buf[15:0]}};
                        else if((s4_i_cnt >= 8 && s4_i_cnt <= 15)) s4_BPE1_coef  <=  {8{sram_dout_32_buf[31:16]}};
                        else if((s4_i_cnt >= 16 && s4_i_cnt <= 23)) s4_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if((s4_i_cnt >= 24 && s4_i_cnt <= 31)) s4_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if((s4_i_cnt >= 32 && s4_i_cnt <= 39)) s4_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if((s4_i_cnt >= 40 && s4_i_cnt <= 47)) s4_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if((s4_i_cnt >= 48 && s4_i_cnt <= 55)) s4_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if((s4_i_cnt >= 56 && s4_i_cnt <= 63)) s4_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else s4_BPE1_coef <= s4_BPE1_coef;
                    end
                    iNTT: begin
                        if     (s4_i_cnt == 0)   s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 1)   s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 2)   s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 3)   s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 4)   s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 5)   s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 6)   s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 7)   s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else if(s4_i_cnt == 8)   s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 9)   s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 10)  s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 11)  s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 12)  s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 13)  s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 14)  s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 15)  s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else if(s4_i_cnt == 16)  s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 17)  s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 18)  s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 19)  s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 20)  s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 21)  s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 22)  s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 23)  s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else if(s4_i_cnt == 24)  s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 25)  s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 26)  s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 27)  s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 28)  s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 29)  s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 30)  s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 31)  s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else if(s4_i_cnt == 32)  s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 33)  s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 34)  s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 35)  s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 36)  s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 37)  s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 38)  s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 39)  s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else if(s4_i_cnt == 40)  s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 41)  s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 42)  s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 43)  s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 44)  s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 45)  s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 46)  s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 47)  s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else if(s4_i_cnt == 48)  s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 49)  s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 50)  s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 51)  s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 52)  s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 53)  s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 54)  s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 55)  s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else if(s4_i_cnt == 56)  s4_BPE1_coef <=  {W48[127:112], W48[111:96], W48[95:80], W48[79:64], W48[63:48], W48[47:32], W48[31:16], W48[15:0]}; 
                        else if(s4_i_cnt == 57)  s4_BPE1_coef <=  {W49[127:112], W49[111:96], W49[95:80], W49[79:64], W49[63:48], W49[47:32], W49[31:16], W49[15:0]}; 
                        else if(s4_i_cnt == 58)  s4_BPE1_coef <=  {W50[127:112], W50[111:96], W50[95:80], W50[79:64], W50[63:48], W50[47:32], W50[31:16], W50[15:0]}; 
                        else if(s4_i_cnt == 59)  s4_BPE1_coef <=  {W51[127:112], W51[111:96], W51[95:80], W51[79:64], W51[63:48], W51[47:32], W51[31:16], W51[15:0]}; 
                        else if(s4_i_cnt == 60)  s4_BPE1_coef <=  {W52[127:112], W52[111:96], W52[95:80], W52[79:64], W52[63:48], W52[47:32], W52[31:16], W52[15:0]}; 
                        else if(s4_i_cnt == 61)  s4_BPE1_coef <=  {W53[127:112], W53[111:96], W53[95:80], W53[79:64], W53[63:48], W53[47:32], W53[31:16], W53[15:0]}; 
                        else if(s4_i_cnt == 62)  s4_BPE1_coef <=  {W54[127:112], W54[111:96], W54[95:80], W54[79:64], W54[63:48], W54[47:32], W54[31:16], W54[15:0]}; 
                        else if(s4_i_cnt == 63)  s4_BPE1_coef <=  {W55[127:112], W55[111:96], W55[95:80], W55[79:64], W55[63:48], W55[47:32], W55[31:16], W55[15:0]};
                        else s4_BPE1_coef <= s4_BPE1_coef;
                    end
                endcase
            end else begin
                s4_BPE1_coef <= s4_BPE1_coef;
            end
        end

//============= output to bram 512===========//
    reg [6:0] s4_addr; 
    wire [12:0] s4_current_addr_1, s4_current_addr_2;


    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s4_o_cnt <= 0;
        end else begin
            s4_o_cnt <= (stage == S4 && BPE1_o_vld && BPE1_o_rdy) ? 
                        ((s4_o_cnt == 7'd64) ? 0 : s4_o_cnt + 1) : s4_o_cnt;
        end 
    
    assign s4_current_addr_1 = 4 * s4_addr;
    assign s4_current_addr_2 = 4 * (5'd4 + s4_addr);

    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s4_o_sram_din_512_tmp <= 0;
            s4_o_sram_addr_512_tmp <= 0;
            s4_o_WE_512 <= 0;
            s4_o_sram_en_512 <= 0;
        end else begin
            s4_o_sram_din_512_tmp [255:128] <= (stage == S4 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout} : s4_o_sram_din_512_tmp[255:128];
            s4_o_sram_din_512_tmp [127:0] <= (stage == S4 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout} : s4_o_sram_din_512_tmp[127:0];
            s4_o_sram_addr_512_tmp [25:13] <= (stage == S4 && BPE1_o_vld && BPE1_o_rdy) ? s4_current_addr_2 : s4_o_sram_addr_512_tmp[25:13];
            s4_o_sram_addr_512_tmp [12:0] <= (stage == S4 && BPE1_o_vld && BPE1_o_rdy) ? s4_current_addr_1 : s4_o_sram_addr_512_tmp[12:0];
            s4_o_WE_512 <= {4{(stage == S4 && BPE1_o_vld && BPE1_o_rdy)}};
            s4_o_sram_en_512 <= (stage == S4 && BPE1_o_vld && BPE1_o_rdy);
        end 

    assign s4_o_sram_din_512 = (!phase) ? s4_o_sram_din_512_tmp[255:128]: s4_o_sram_din_512_tmp[127:0];
    assign s4_o_sram_addr_512 = (!phase) ? s4_o_sram_addr_512_tmp[25:13]: s4_o_sram_addr_512_tmp[12:0];

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            s4_addr <= 0;
        end else if (stage == S4 && BPE1_o_vld && BPE1_o_rdy) begin
            case (s4_addr)
                3:   s4_addr <= 64;
                67:  s4_addr <= 8;
                11:  s4_addr <= 72;
                75:  s4_addr <= 16;
                19:  s4_addr <= 80;
                83:  s4_addr <= 24;
                27:  s4_addr <= 88;
                91:  s4_addr <= 32;
                35:  s4_addr <= 96;
                99:  s4_addr <= 40;
                43:  s4_addr <= 104;
                107: s4_addr <= 48;
                51:  s4_addr <= 112;
                115: s4_addr <= 56;
                59:  s4_addr <= 120;
                123: s4_addr <= 0;
                default: s4_addr <= s4_addr + 1;
            endcase
        end else begin
            s4_addr <= s4_addr;
        end
    end


//====================================== butterfly stage 5 ======================================// 
//============= stage 5 =============// 
// Arithmetic unit: BPE1             // 
// Read: sram 512 * 128              // 
// Write: sram 128* 128             // 
//============= stage 5 =============//  

//============= Get s5 input data ===========//
reg [6:0] s5_i_cnt;

always@(posedge clk or negedge rstn) begin
    if(!rstn) begin
        s5_i_cnt <= 0;
    end else begin
        s5_i_cnt <= (stage == S5) ? ((s5_i_cnt == 7'd65) ? s5_i_cnt : s5_i_cnt + 1) : s5_i_cnt;
    end
end

//============= input to BPE1(data, coefficient) ===========//
    // ==========  data ========== //
    wire [12:0] s5_i_addr_1, s5_i_addr_2;

    assign s5_i_addr_1 = 4 * s5_i_cnt;
    assign s5_i_addr_2 = 4 * (7'd64 + s5_i_cnt);

    always@* begin
        s5_i_sram_addr_512_tmp [25:13] = (stage == S5 && s5_i_cnt <= 64) ? s5_i_addr_2 : s5_i_sram_addr_512_tmp;
        s5_i_sram_addr_512_tmp [12:0] = (stage == S5 && s5_i_cnt <= 64) ? s5_i_addr_1 : s5_i_sram_addr_512_tmp;
        s5_i_sram_en_512 = (stage == S5 && s5_i_cnt <= 64);
    end

    assign s5_i_sram_addr_512 = (!phase) ? s5_i_sram_addr_512_tmp[25:13]: s5_i_sram_addr_512_tmp[12:0];
     
    // always@(posedge clk_2x or negedge rstn) begin
    //     if(!rstn) begin
    //         s5_BPE1_ain <= 0;
    //         s5_BPE1_bin <= 0;
    //         s5_BPE1_i_vld <= 0;
    //     end else begin
    //         s5_BPE1_ain <= (!phase && s5_i_cnt >= 1 && s5_i_cnt <= 65) ? sram_dout_512_buf : s5_BPE1_ain;
    //         s5_BPE1_bin <= (phase && s5_i_cnt >= 1 && s5_i_cnt <= 65) ? sram_dout_512_buf : s5_BPE1_bin;
    //         s5_BPE1_i_vld <= (phase && s5_i_cnt >= 1 && s5_i_cnt <= 65) ? 1 : 0;
    //     end 
    // end

    always@* begin
        s5_BPE1_ain = (phase && s5_i_cnt >= 1 && s5_i_cnt <= 64) ? sram_dout_512_buf : s5_BPE1_ain;
        s5_BPE1_bin = (!phase && s5_i_cnt >= 1 && s5_i_cnt <= 64) ? sram_dout_512_buf : s5_BPE1_bin;
        s5_BPE1_i_vld = (!phase && s5_i_cnt >= 1 && s5_i_cnt <= 64) ? 1 : 0;
    end

    // ==========  coef ========== //
    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s5_coef_sram_en_32  <= 0;
            s5_coef_WE_32 <= 4'b0;
            s5_coef_sram_addr_32 <= 0;
        end else begin
            s5_coef_sram_en_32  <= 1;
            s5_coef_WE_32 <= 4'b0;
            s5_coef_sram_addr_32 <= (s5_i_cnt == 7'd65) ? 12'd16 : (s5_i_cnt <= 30) ? 12'd8 : 12'd12;
        end 

    always @(posedge clk_2x or negedge rstn)
        if(!rstn) begin
            s5_BPE1_coef <= 0;
        end else begin
            if(!phase) begin
                case(mode)
                    NTT: begin
                        if ((s5_i_cnt >= 0 && s5_i_cnt <= 3))        s5_BPE1_coef <= {8{sram_dout_32_buf[15:0]}};
                        else if ((s5_i_cnt >= 4 && s5_i_cnt <= 7))   s5_BPE1_coef <= {8{sram_dout_32_buf[31:16]}};
                        else if ((s5_i_cnt >= 8 && s5_i_cnt <= 11))  s5_BPE1_coef <= {8{sram_dout_32_buf[47:32]}};
                        else if ((s5_i_cnt >= 12 && s5_i_cnt <= 15)) s5_BPE1_coef <= {8{sram_dout_32_buf[63:48]}};
                        else if ((s5_i_cnt >= 16 && s5_i_cnt <= 19)) s5_BPE1_coef <= {8{sram_dout_32_buf[79:64]}};
                        else if ((s5_i_cnt >= 20 && s5_i_cnt <= 23)) s5_BPE1_coef <= {8{sram_dout_32_buf[95:80]}};
                        else if ((s5_i_cnt >= 24 && s5_i_cnt <= 27)) s5_BPE1_coef <= {8{sram_dout_32_buf[111:96]}};
                        else if ((s5_i_cnt >= 28 && s5_i_cnt <= 31)) s5_BPE1_coef <= {8{sram_dout_32_buf[127:112]}};
                        else if ((s5_i_cnt >= 32 && s5_i_cnt <= 35)) s5_BPE1_coef <= {8{sram_dout_32_buf[15:0]}};
                        else if ((s5_i_cnt >= 36 && s5_i_cnt <= 39)) s5_BPE1_coef <= {8{sram_dout_32_buf[31:16]}};
                        else if ((s5_i_cnt >= 40 && s5_i_cnt <= 43)) s5_BPE1_coef <= {8{sram_dout_32_buf[47:32]}};
                        else if ((s5_i_cnt >= 44 && s5_i_cnt <= 47)) s5_BPE1_coef <= {8{sram_dout_32_buf[63:48]}};
                        else if ((s5_i_cnt >= 48 && s5_i_cnt <= 51)) s5_BPE1_coef <= {8{sram_dout_32_buf[79:64]}};
                        else if ((s5_i_cnt >= 52 && s5_i_cnt <= 55)) s5_BPE1_coef <= {8{sram_dout_32_buf[95:80]}};
                        else if ((s5_i_cnt >= 56 && s5_i_cnt <= 59)) s5_BPE1_coef <= {8{sram_dout_32_buf[111:96]}};
                        else if ((s5_i_cnt >= 60 && s5_i_cnt <= 63)) s5_BPE1_coef <= {8{sram_dout_32_buf[127:112]}};
                        else s5_BPE1_coef <= s5_BPE1_coef;
                    end
                    iNTT: begin
                        if     (s5_i_cnt == 0)   s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 1)   s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 2)   s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 3)   s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 4)   s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 5)   s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 6)   s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 7)   s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 8)   s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 9)   s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 10)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 11)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 12)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 13)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 14)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 15)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 16)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 17)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 18)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 19)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 20)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 21)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 22)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 23)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 24)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 25)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 26)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 27)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 28)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 29)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 30)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 31)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 32)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 33)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 34)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 35)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 36)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 37)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 38)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 39)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 40)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 41)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 42)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 43)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 44)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 45)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 46)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 47)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 48)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 49)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 50)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 51)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 52)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 53)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 54)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 55)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 56)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 57)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 58)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 59)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else if(s5_i_cnt == 60)  s5_BPE1_coef <= {W56[127:112], W56[111:96], W56[95:80], W56[79:64], W56[63:48], W56[47:32], W56[31:16], W56[15:0]};
                        else if(s5_i_cnt == 61)  s5_BPE1_coef <= {W57[127:112], W57[111:96], W57[95:80], W57[79:64], W57[63:48], W57[47:32], W57[31:16], W57[15:0]};
                        else if(s5_i_cnt == 62)  s5_BPE1_coef <= {W58[127:112], W58[111:96], W58[95:80], W58[79:64], W58[63:48], W58[47:32], W58[31:16], W58[15:0]};
                        else if(s5_i_cnt == 63)  s5_BPE1_coef <= {W59[127:112], W59[111:96], W59[95:80], W59[79:64], W59[63:48], W59[47:32], W59[31:16], W59[15:0]};
                        else s5_BPE1_coef <= s5_BPE1_coef;
                    end
                endcase
                    
            end else begin
                s5_BPE1_coef <= s5_BPE1_coef;
            end
        end

//============= output to bram 512===========//
    reg [6:0] s5_addr;
    wire [12:0] s5_current_addr_1, s5_current_addr_2;

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s5_o_cnt <= 0;
        end else begin
            s5_o_cnt <= (stage == S5 && BPE1_o_vld && BPE1_o_rdy) ? 
                        ((s5_o_cnt == 7'd64) ? 0 : s5_o_cnt + 1) : s5_o_cnt;
        end 
    
    assign s5_current_addr_1 = 4 * s5_addr;
    assign s5_current_addr_2 = 4 * (2'd2 + s5_addr);

    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s5_o_sram_din_128_tmp <= 0;
            s5_o_sram_addr_128_tmp <= 0;
            s5_o_WE_128 <= 0;
            s5_o_sram_en_128 <= 0;
        end else begin
            s5_o_sram_din_128_tmp [255:128] <= (stage == S5 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout} : s5_o_sram_din_128_tmp[255:128];
            s5_o_sram_din_128_tmp [127:0] <= (stage == S5 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout} : s5_o_sram_din_128_tmp[127:0];
            s5_o_sram_addr_128_tmp [25:13] <= (stage == S5 && BPE1_o_vld && BPE1_o_rdy) ? s5_current_addr_2 : s5_o_sram_addr_128_tmp[25:13];
            s5_o_sram_addr_128_tmp [12:0] <= (stage == S5 && BPE1_o_vld && BPE1_o_rdy) ? s5_current_addr_1 : s5_o_sram_addr_128_tmp[12:0];
            s5_o_WE_128 <= {4{(stage == S5 && BPE1_o_vld && BPE1_o_rdy)}};
            s5_o_sram_en_128 <= (stage == S5 && BPE1_o_vld && BPE1_o_rdy);
        end 

    assign s5_o_sram_din_128 = (!phase) ? s5_o_sram_din_128_tmp[255:128]: s5_o_sram_din_128_tmp[127:0];
    assign s5_o_sram_addr_128 = (!phase) ? s5_o_sram_addr_128_tmp[25:13]: s5_o_sram_addr_128_tmp[12:0];

    reg  [3:0] s5_group_idx;  // 0 ~ 15
    reg  [1:0] s5_inner_idx;  // 0 ~ 3

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            s5_group_idx <= 0;
            s5_inner_idx <= 0;
        end else if (stage == S5 && BPE1_o_vld && BPE1_o_rdy) begin
            if (s5_inner_idx == 3) begin
                s5_inner_idx <= 0;
                s5_group_idx <= (s5_group_idx == 15) ? 0 : s5_group_idx + 1;
            end else begin
                s5_inner_idx <= s5_inner_idx + 1;
            end
        end
    end

    always @(*) begin
        case (s5_inner_idx)
            2'd0: s5_addr = s5_group_idx * 4;
            2'd1: s5_addr = s5_group_idx * 4 + 1;
            2'd2: s5_addr = s5_group_idx * 4 + 64;
            2'd3: s5_addr = s5_group_idx * 4 + 65;
            default: s5_addr = 0;
        endcase
    end

//====================================== butterfly stage 6 ======================================// 
//============= stage 6 =============// 
// Arithmetic unit: BPE1             // 
// Read: sram 128 * 128              // 
// Write: sram 512* 128             // 
//============= stage 6 =============//  

//============= Get s6 input data ===========//
reg [6:0] s6_i_cnt;

always@(posedge clk or negedge rstn) begin
    if(!rstn) begin
        s6_i_cnt <= 0;
    end else begin
        s6_i_cnt <= (stage == S6) ? ((s6_i_cnt == 7'd65) ? s6_i_cnt : s6_i_cnt + 1) : s6_i_cnt;
    end
end

//============= input to BPE1(data, coefficient) ===========//
    // ==========  data ========== //
    wire [12:0]s6_i_addr_1, s6_i_addr_2;

    assign s6_i_addr_1 = 4 * s6_i_cnt;
    assign s6_i_addr_2 = 4 * (7'd64 + s6_i_cnt);

    always@* begin
        s6_i_sram_addr_128_tmp [25:13] <= (stage == S6 && s6_i_cnt <= 64) ? s6_i_addr_2 : s6_i_sram_addr_128_tmp;
        s6_i_sram_addr_128_tmp [12:0] <= (stage == S6 && s6_i_cnt <= 64) ? s6_i_addr_1 : s6_i_sram_addr_128_tmp;
        s6_i_sram_en_128 = (stage == S6 && s6_i_cnt <= 64);
    end

    assign s6_i_sram_addr_128 = (!phase) ? s6_i_sram_addr_128_tmp[25:13]: s6_i_sram_addr_128_tmp[12:0];
     
    // always@(posedge clk_2x or negedge rstn) begin
    //     if(!rstn) begin
    //         s6_BPE1_ain <= 0;
    //         s6_BPE1_bin <= 0;
    //         s6_BPE1_i_vld <= 0;
    //     end else begin
    //         s6_BPE1_ain <= (!phase && s6_i_cnt >= 1 && s6_i_cnt <= 65) ? sram_dout_128_buf : s6_BPE1_ain;
    //         s6_BPE1_bin <= (phase && s6_i_cnt >= 1 && s6_i_cnt <= 65) ? sram_dout_128_buf : s6_BPE1_bin;
    //         s6_BPE1_i_vld <= (phase && s6_i_cnt >= 1 && s6_i_cnt <= 65) ? 1 : 0;
    //     end 
    // end

    always@* begin
        s6_BPE1_ain = (phase && s6_i_cnt >= 1 && s6_i_cnt <= 64) ? sram_dout_128_buf : s6_BPE1_ain;
        s6_BPE1_bin = (!phase && s6_i_cnt >= 1 && s6_i_cnt <= 64) ? sram_dout_128_buf : s6_BPE1_bin;
        s6_BPE1_i_vld = (!phase && s6_i_cnt >= 1 && s6_i_cnt <= 64) ? 1 : 0;
    end

    // ==========  coef ========== //
    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s6_coef_sram_en_32  <= 0;
            s6_coef_WE_32 <= 4'b0;
            s6_coef_sram_addr_32 <= 0;
        end else begin
            s6_coef_sram_en_32  <= 1;
            s6_coef_WE_32 <= 4'b0;
            s6_coef_sram_addr_32 <= (s6_i_cnt == 7'd65) ? 12'd32 : (s6_i_cnt <= 14) ? 12'd16 : (s6_i_cnt <= 30) ? 12'd20 : (s6_i_cnt <= 46) ? 12'd24: 12'd28;
        end 


    always @(posedge clk_2x or negedge rstn)
        if(!rstn) begin
            s6_BPE1_coef <= 0;
        end else begin
            if(!phase) begin
                case(mode) 
                    NTT: begin
                        if ((s6_i_cnt >= 0  && s6_i_cnt <= 1))        s6_BPE1_coef <= {8{sram_dout_32    [15:0]}};
                        else if ((s6_i_cnt >= 2  && s6_i_cnt <= 3))   s6_BPE1_coef <= {8{sram_dout_32_buf[31:16]}};
                        else if ((s6_i_cnt >= 4  && s6_i_cnt <= 5))   s6_BPE1_coef <= {8{sram_dout_32_buf[47:32]}};
                        else if ((s6_i_cnt >= 6  && s6_i_cnt <= 7))   s6_BPE1_coef <= {8{sram_dout_32_buf[63:48]}};
                        else if ((s6_i_cnt >= 8  && s6_i_cnt <= 9))   s6_BPE1_coef <= {8{sram_dout_32_buf[79:64]}};
                        else if ((s6_i_cnt >= 10 && s6_i_cnt <= 11))  s6_BPE1_coef <= {8{sram_dout_32_buf[95:80]}};
                        else if ((s6_i_cnt >= 12 && s6_i_cnt <= 13))  s6_BPE1_coef <= {8{sram_dout_32_buf[111:96]}};
                        else if ((s6_i_cnt >= 14 && s6_i_cnt <= 15))  s6_BPE1_coef <= {8{sram_dout_32_buf[127:112]}};
                        else if ((s6_i_cnt >= 16 && s6_i_cnt <= 17))  s6_BPE1_coef <= {8{sram_dout_32_buf[15:0]}};
                        else if ((s6_i_cnt >= 18 && s6_i_cnt <= 19))  s6_BPE1_coef <= {8{sram_dout_32_buf[31:16]}};
                        else if ((s6_i_cnt >= 20 && s6_i_cnt <= 21))  s6_BPE1_coef <= {8{sram_dout_32_buf[47:32]}};
                        else if ((s6_i_cnt >= 22 && s6_i_cnt <= 23))  s6_BPE1_coef <= {8{sram_dout_32_buf[63:48]}};
                        else if ((s6_i_cnt >= 24 && s6_i_cnt <= 25))  s6_BPE1_coef <= {8{sram_dout_32_buf[79:64]}};
                        else if ((s6_i_cnt >= 26 && s6_i_cnt <= 27))  s6_BPE1_coef <= {8{sram_dout_32_buf[95:80]}};
                        else if ((s6_i_cnt >= 28 && s6_i_cnt <= 29))  s6_BPE1_coef <= {8{sram_dout_32_buf[111:96]}};
                        else if ((s6_i_cnt >= 30 && s6_i_cnt <= 31))  s6_BPE1_coef <= {8{sram_dout_32_buf[127:112]}};
                        else if ((s6_i_cnt >= 32 && s6_i_cnt <= 33))  s6_BPE1_coef <= {8{sram_dout_32_buf[15:0]}};
                        else if ((s6_i_cnt >= 34 && s6_i_cnt <= 35))  s6_BPE1_coef <= {8{sram_dout_32_buf[31:16]}};
                        else if ((s6_i_cnt >= 36 && s6_i_cnt <= 37))  s6_BPE1_coef <= {8{sram_dout_32_buf[47:32]}};
                        else if ((s6_i_cnt >= 38 && s6_i_cnt <= 39))  s6_BPE1_coef <= {8{sram_dout_32_buf[63:48]}};
                        else if ((s6_i_cnt >= 40 && s6_i_cnt <= 41))  s6_BPE1_coef <= {8{sram_dout_32_buf[79:64]}};
                        else if ((s6_i_cnt >= 42 && s6_i_cnt <= 43))  s6_BPE1_coef <= {8{sram_dout_32_buf[95:80]}};
                        else if ((s6_i_cnt >= 44 && s6_i_cnt <= 45))  s6_BPE1_coef <= {8{sram_dout_32_buf[111:96]}};
                        else if ((s6_i_cnt >= 46 && s6_i_cnt <= 47))  s6_BPE1_coef <= {8{sram_dout_32_buf[127:112]}};
                        else if ((s6_i_cnt >= 48 && s6_i_cnt <= 49))  s6_BPE1_coef <= {8{sram_dout_32_buf[15:0]}};
                        else if ((s6_i_cnt >= 50 && s6_i_cnt <= 51))  s6_BPE1_coef <= {8{sram_dout_32_buf[31:16]}};
                        else if ((s6_i_cnt >= 52 && s6_i_cnt <= 53))  s6_BPE1_coef <= {8{sram_dout_32_buf[47:32]}};
                        else if ((s6_i_cnt >= 54 && s6_i_cnt <= 55))  s6_BPE1_coef <= {8{sram_dout_32_buf[63:48]}};
                        else if ((s6_i_cnt >= 56 && s6_i_cnt <= 57))  s6_BPE1_coef <= {8{sram_dout_32_buf[79:64]}};
                        else if ((s6_i_cnt >= 58 && s6_i_cnt <= 59))  s6_BPE1_coef <= {8{sram_dout_32_buf[95:80]}};
                        else if ((s6_i_cnt >= 60 && s6_i_cnt <= 61))  s6_BPE1_coef <= {8{sram_dout_32_buf[111:96]}};
                        else if ((s6_i_cnt >= 62 && s6_i_cnt <= 63))  s6_BPE1_coef <= {8{sram_dout_32_buf[127:112]}};
                        else s6_BPE1_coef <= s6_BPE1_coef;
                    end
                    iNTT: begin 
                        if     (s6_i_cnt == 0)   s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 1)   s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 2)   s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 3)   s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 4)   s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 5)   s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 6)   s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 7)   s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 8)   s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 9)   s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 10)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 11)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 12)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 13)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 14)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 15)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 16)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 17)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 18)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 19)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 20)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 21)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 22)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 23)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 24)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 25)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 26)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 27)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 28)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 29)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 30)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 31)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 32)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 33)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 34)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 35)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 36)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 37)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 38)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 39)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 40)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 41)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 42)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 43)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 44)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 45)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 46)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 47)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 48)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 49)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 50)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 51)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 52)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 53)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 54)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 55)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 56)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 57)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 58)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 59)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 60)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 61)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else if(s6_i_cnt == 62)  s6_BPE1_coef <= {W60[127:112], W60[111:96], W60[95:80], W60[79:64], W60[63:48], W60[47:32], W60[31:16], W60[15:0]}; 
                        else if(s6_i_cnt == 63)  s6_BPE1_coef <= {W61[127:112], W61[111:96], W61[95:80], W61[79:64], W61[63:48], W61[47:32], W61[31:16], W61[15:0]};
                        else s6_BPE1_coef <= s6_BPE1_coef;
                    end
                endcase
            end else begin
                s6_BPE1_coef <= s6_BPE1_coef;
            end
        end


//============= output to bram 512===========//
    reg [6:0] s6_addr; 
    wire [6:0] s6_current_addr; 
    wire [12:0] s6_current_addr_1, s6_current_addr_2;

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s6_o_cnt <= 0;
        end else begin
            s6_o_cnt <= (stage == S6 && BPE1_o_vld && BPE1_o_rdy) ? 
                        ((s6_o_cnt == 7'd64) ? 0 : s6_o_cnt + 1) : s6_o_cnt;
        end 
    
    assign s6_current_addr_1 = 4 * s6_current_addr;
    assign s6_current_addr_2 = 4 * (1'd1 + s6_current_addr);

    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s6_o_sram_din_512_tmp <= 0;
            s6_o_sram_addr_512_tmp <= 0;
            s6_o_WE_512 <= 0;
            s6_o_sram_en_512 <= 0;
        end else begin
            s6_o_sram_din_512_tmp [255:128] <= (stage == S6 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout} : s6_o_sram_din_512_tmp[255:128];
            s6_o_sram_din_512_tmp [127:0] <= (stage == S6 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout} : s6_o_sram_din_512_tmp[127:0];
            s6_o_sram_addr_512_tmp [25:13] <= (stage == S6 && BPE1_o_vld && BPE1_o_rdy) ? {s6_current_addr_2} : s6_o_sram_addr_512_tmp[25:13];
            s6_o_sram_addr_512_tmp [12:0] <= (stage == S6 && BPE1_o_vld && BPE1_o_rdy) ? {s6_current_addr_1} : s6_o_sram_addr_512_tmp[12:0];
            s6_o_WE_512 <= {4{(stage == S6 && BPE1_o_vld && BPE1_o_rdy)}};
            s6_o_sram_en_512 <= (stage == S6 && BPE1_o_vld && BPE1_o_rdy);
        end 

    assign s6_o_sram_din_512 = (!phase) ? s6_o_sram_din_512_tmp[255:128]: s6_o_sram_din_512_tmp[127:0];
    assign s6_o_sram_addr_512 = (!phase) ? s6_o_sram_addr_512_tmp[25:13]: s6_o_sram_addr_512_tmp[12:0];

    reg  [5:0] s6_group_idx;  // 0 ~ 31
    reg  [1:0] s6_inner_idx;  // 0 ~ 1  

    always @(posedge clk or negedge rstn) begin
        if (!rstn) begin
            s6_group_idx <= 0;
            s6_inner_idx <= 0;
        end else if (stage == S6 && BPE1_o_vld && BPE1_o_rdy) begin
            if (s6_inner_idx == 1) begin
                s6_inner_idx <= 0;
                s6_group_idx <= (s6_group_idx == 31) ? 0 : s6_group_idx + 1;
            end else begin
                s6_inner_idx <= s6_inner_idx + 1;
            end
        end
    end

    always @(*) begin
        s6_addr = (s6_group_idx << 1) + (s6_inner_idx ? 64 : 0);
    end

    assign s6_current_addr = s6_addr;


//====================================== butterfly stage 7 ======================================// 
//============= stage 7 =============// 
// Arithmetic unit: BPE1             // 
// Read: sram 512 * 128              // 
// Write: sram 128* 128             // 
//============= stage 7 =============//  

//============= Get s7 input data ===========//
reg [6:0] s7_i_cnt;

always@(posedge clk or negedge rstn) begin
    if(!rstn) begin
        s7_i_cnt <= 0;
    end else begin
        s7_i_cnt <= (stage == S7_to_10) ? ((s7_i_cnt == 7'd66) ? s7_i_cnt : s7_i_cnt + 1) : s7_i_cnt;
    end
end

//============= input to BPE1(data, coefficient) ===========//
    // ==========  data ========== //
    wire [12:0]s7_i_addr_1, s7_i_addr_2;

    assign s7_i_addr_1 = 4 * s7_i_cnt;
    assign s7_i_addr_2 = 4 * (7'd64 + s7_i_cnt);

    always@* begin
        s7_i_sram_addr_512_tmp [25:13] = (stage == S7_to_10 && s7_i_cnt <= 64) ? s7_i_addr_2 : s7_i_sram_addr_512_tmp;
        s7_i_sram_addr_512_tmp [12:0] = (stage == S7_to_10 && s7_i_cnt <= 64) ? s7_i_addr_1 : s7_i_sram_addr_512_tmp;
        s7_i_sram_en_512 = (stage == S7_to_10 && s7_i_cnt <= 64);
    end

    assign s7_i_sram_addr_512 = (!phase) ? s7_i_sram_addr_512_tmp[25:13]: s7_i_sram_addr_512_tmp[12:0];
     
    // always@(posedge clk_2x or negedge rstn) begin
    //     if(!rstn) begin
    //         s7_BPE1_ain <= 0;
    //         s7_BPE1_bin <= 0;
    //         s7_BPE1_i_vld <= 0;
    //     end else begin
    //         s7_BPE1_ain <= (!phase && s7_i_cnt >= 1 && s7_i_cnt <= 65) ? sram_dout_512_buf : s7_BPE1_ain;
    //         s7_BPE1_bin <= (phase && s7_i_cnt >= 1 && s7_i_cnt <= 65) ? sram_dout_512_buf : s7_BPE1_bin;
    //         s7_BPE1_i_vld <= (phase && s7_i_cnt >= 1 && s7_i_cnt <= 65) ? 1 : 0;
    //     end 
    // end

    always@* begin
        s7_BPE1_ain = (phase && s7_i_cnt >= 1 && s7_i_cnt <= 64) ? sram_dout_512_buf : s7_BPE1_ain;
        s7_BPE1_bin = (!phase && s7_i_cnt >= 1 && s7_i_cnt <= 64) ? sram_dout_512_buf : s7_BPE1_bin;
        s7_BPE1_i_vld = (!phase && s7_i_cnt >= 1 && s7_i_cnt <= 64) ? 1 : 0;
    end

    // ==========  coef ========== //
    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s7_coef_sram_en_32  <= 0;
            s7_coef_WE_32 <= 4'b0;
            s7_coef_sram_addr_32 <= 0;
        end else begin
            s7_coef_sram_en_32  <= 1;
            s7_coef_WE_32 <= 4'b0;
            s7_coef_sram_addr_32 <= (s7_i_cnt == 7'd66) ? 12'd64 : 
                                    (s7_i_cnt <= 6)     ? 12'd32 : 
                                    (s7_i_cnt <= 14)    ? 12'd36 : 
                                    (s7_i_cnt <= 22)    ? 12'd40 : 
                                    (s7_i_cnt <= 30)    ? 12'd44 :
                                    (s7_i_cnt <= 38)    ? 12'd48 : 
                                    (s7_i_cnt <= 46)    ? 12'd52 : 
                                    (s7_i_cnt <= 54)    ? 12'd56 : 
                                                         12'd60;

        end 


    always @(posedge clk_2x or negedge rstn)
        if(!rstn) begin
            s7_BPE1_coef <= 0;
        end else begin
            if(!phase) begin
                case(mode)
                    NTT: begin
                        if(s7_i_cnt == 0)        s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 1)   s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 2)   s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 3)   s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 4)   s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 5)   s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 6)   s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 7)   s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else if(s7_i_cnt == 8)   s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 9)   s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 10)  s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 11)  s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 12)  s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 13)  s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 14)  s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 15)  s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else if(s7_i_cnt == 16)  s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 17)  s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 18)  s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 19)  s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 20)  s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 21)  s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 22)  s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 23)  s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else if(s7_i_cnt == 24)  s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 25)  s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 26)  s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 27)  s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 28)  s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 29)  s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 30)  s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 31)  s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else if(s7_i_cnt == 32)  s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 33)  s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 34)  s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 35)  s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 36)  s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 37)  s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 38)  s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 39)  s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else if(s7_i_cnt == 40)  s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 41)  s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 42)  s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 43)  s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 44)  s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 45)  s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 46)  s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 47)  s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else if(s7_i_cnt == 48)  s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 49)  s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 50)  s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 51)  s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 52)  s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 53)  s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 54)  s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 55)  s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else if(s7_i_cnt == 56)  s7_BPE1_coef <=  {8{sram_dout_32_buf[15:0]}};
                        else if(s7_i_cnt == 57)  s7_BPE1_coef <=  {8{sram_dout_32_buf[31:16]}};
                        else if(s7_i_cnt == 58)  s7_BPE1_coef <=  {8{sram_dout_32_buf[47:32]}};
                        else if(s7_i_cnt == 59)  s7_BPE1_coef <=  {8{sram_dout_32_buf[63:48]}};
                        else if(s7_i_cnt == 60)  s7_BPE1_coef <=  {8{sram_dout_32_buf[79:64]}};
                        else if(s7_i_cnt == 61)  s7_BPE1_coef <=  {8{sram_dout_32_buf[95:80]}};
                        else if(s7_i_cnt == 62)  s7_BPE1_coef <=  {8{sram_dout_32_buf[111:96]}};
                        else if(s7_i_cnt == 63)  s7_BPE1_coef <=  {8{sram_dout_32_buf[127:112]}};
                        else s7_BPE1_coef <= s7_BPE1_coef;
                    end
                    iNTT: begin
                        if(s7_i_cnt == 0)        s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 1)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 2)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 3)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 4)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 5)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 6)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 7)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 8)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 9)   s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 10)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 11)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 12)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 13)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 14)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 15)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 16)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 17)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 18)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 19)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 20)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 21)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 22)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 23)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 24)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 25)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 26)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 27)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 28)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 29)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 30)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 31)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 32)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 33)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 34)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 35)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 36)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 37)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 38)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 39)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 40)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 41)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 42)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 43)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 44)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 45)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 46)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 47)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 48)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 49)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 50)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 51)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 52)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 53)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 54)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 55)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 56)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 57)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 58)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 59)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 60)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 61)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 62)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else if(s7_i_cnt == 63)  s7_BPE1_coef <=  {W62[127:112], W62[111:96], W62[95:80], W62[79:64], W62[63:48], W62[47:32], W62[31:16], W62[15:0]};
                        else s7_BPE1_coef <= s7_BPE1_coef;
                    end
                endcase
            end else begin
                s7_BPE1_coef <= s7_BPE1_coef;
            end
        end

//============= output to buffer before BPE2===========//
    reg [6:0] s7_addr; 
    wire [6:0] s7_current_addr;

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s7_o_cnt <= 0;
        end else begin
            s7_o_cnt <= (s7_o_cnt == 7'd64) ? 0 : (stage == S7_to_10 && BPE1_o_vld && BPE1_o_rdy) ? s7_o_cnt + 1 : s7_o_cnt;
        end 
    
    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s7_o_tmp <= 0;
        end else begin
            s7_o_tmp [255:192] <= (stage == S7_to_10 && s7_o_cnt <= 7'd64 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout[127:64]} : s7_o_tmp [255:192];
            s7_o_tmp [191:128] <= (stage == S7_to_10 && s7_o_cnt <= 7'd64 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout[127:64]} : s7_o_tmp [191:128];
            s7_o_tmp [127:64]  <= (stage == S7_to_10 && s7_o_cnt <= 7'd64 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_bout[63:0]}   : s7_o_tmp [127:64];
            s7_o_tmp [63:0]    <= (stage == S7_to_10 && s7_o_cnt <= 7'd64 && BPE1_o_vld && BPE1_o_rdy) ? {BPE1_aout[63:0]}   : s7_o_tmp [63:0];
        end 


//====================================== butterfly stage 8 ======================================// 
//============= stage 8 =============// 
// Arithmetic unit: BPE2             // 
// Read: s7_o_tmp                    // 
// Write: s8_o_tmp                   // 
//============= stage 8 =============//  

//============= input to BPE2(data, coefficient) ===========//
    

    assign s7_o_cnt_o = s7_o_cnt;
    always@(posedge clk_2x or negedge rstn) begin
        if(!rstn) begin
            s8_BPE2_ain <= 0;
            s8_BPE2_bin <= 0;
            s8_BPE2_i_vld <= 0;
        end else begin
            s8_BPE2_ain <= (s7_o_cnt >= 1'd1 && s7_o_cnt <= 7'd64) ? s7_o_tmp[127:0] : s8_BPE2_ain;
            s8_BPE2_bin <= (s7_o_cnt >= 1'd1 && s7_o_cnt <= 7'd64) ? s7_o_tmp[255:128] : s8_BPE2_bin;
            s8_BPE2_i_vld <= (s7_o_cnt >= 1'd1 && s7_o_cnt <= 7'd64 && phase) ? 1 : 0;
        end 
    end

    // ==========  coef ========== //
    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s8_coef_sram_en_32  <= 0;
            s8_coef_WE_32 <= 4'b0;
            s8_coef_sram_addr_32 <= 0;
        end else begin
            s8_coef_sram_en_32  <= 1;
            s8_coef_WE_32 <= 4'b0;
            s8_coef_sram_addr_32 <= (s7_o_cnt <= 2)  ? 12'd64 :
                                    (s7_o_cnt <= 6)  ? 12'd68 :
                                    (s7_o_cnt <= 10) ? 12'd72 :
                                    (s7_o_cnt <= 14) ? 12'd76 :
                                    (s7_o_cnt <= 18) ? 12'd80 :
                                    (s7_o_cnt <= 22) ? 12'd84 :
                                    (s7_o_cnt <= 26) ? 12'd88 :
                                    (s7_o_cnt <= 30) ? 12'd92 :
                                    (s7_o_cnt <= 34) ? 12'd96 :
                                    (s7_o_cnt <= 38) ? 12'd100 :
                                    (s7_o_cnt <= 42) ? 12'd104 :
                                    (s7_o_cnt <= 46) ? 12'd108 :
                                    (s7_o_cnt <= 50) ? 12'd112 :
                                    (s7_o_cnt <= 54) ? 12'd116 :
                                    (s7_o_cnt <= 58) ? 12'd120 :
                                                    12'd124;

        end 

    always @(posedge clk_2x or negedge rstn)
        if(!rstn) begin
            s8_BPE2_coef <= 0;
        end else if (phase) begin
            case(mode)
                NTT: begin
                    if      (s7_o_cnt[1:0] == 2'b01 ) s8_BPE2_coef <= {{4{sram_dout_32_buf[31:16] }},{4{sram_dout_32_buf[15:0]  }}};
                    else if (s7_o_cnt[1:0] == 2'b10 ) s8_BPE2_coef <= {{4{sram_dout_32_buf[63:48] }},{4{sram_dout_32_buf[47:32]  }}};
                    else if (s7_o_cnt[1:0] == 2'b11 ) s8_BPE2_coef <= {{4{sram_dout_32_buf[95:80] }},{4{sram_dout_32_buf[79:64]  }}};
                    else if (s7_o_cnt[1:0] == 2'b00 ) s8_BPE2_coef <= {{4{sram_dout_32_buf[127:112]}},{4{sram_dout_32_buf[111:96]  }}};
                    else s8_BPE2_coef <= s8_BPE2_coef;
                end
                iNTT: begin
                    if      (s7_o_cnt == 7'd1 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd2 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd3 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd4 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd5 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd6 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd7 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd8 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd9 ) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd10) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd11) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd12) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd13) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd14) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd15) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd16) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd17) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd18) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd19) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd20) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd21) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd22) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd23) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd24) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd25) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd26) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd27) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd28) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd29) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd30) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd31) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd32) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd33) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd34) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd35) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd36) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd37) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd38) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd39) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd40) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd41) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd42) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd43) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd44) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd45) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd46) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd47) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd48) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd49) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd50) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd51) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd52) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd53) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd54) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd55) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd56) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd57) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd58) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd59) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd60) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd61) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd62) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd63) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else if (s7_o_cnt == 7'd64) s8_BPE2_coef <= {W63[63:48], W63[47:32], W63[31:16], W63[15:0], W63[63:48], W63[47:32], W63[31:16], W63[15:0]};
                    else s8_BPE2_coef <= s8_BPE2_coef;
                end
            endcase
        end else begin
            s8_BPE2_coef <= s8_BPE2_coef;
        end
    


//============= output to buffer before BPE3===========//
    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s8_o_cnt <= 0;
        end else begin
            s8_o_cnt <= (s8_o_cnt == 7'd64) ? 0 : (stage == S7_to_10 && BPE2_o_vld && BPE2_o_rdy) ? s8_o_cnt + 1 :  s8_o_cnt;
        end 
    
    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s8_o_tmp <= 0;
        end else begin
            s8_o_tmp [255:224] <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_bout[127:96]} : s8_o_tmp [255:224];
            s8_o_tmp [223:192] <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_aout[127:96]} : s8_o_tmp [223:192];
            s8_o_tmp [191:160] <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_bout[63:32]}  : s8_o_tmp [191:160];
            s8_o_tmp [159:128] <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_aout[63:32]}  : s8_o_tmp [159:128];
            s8_o_tmp [127:96]  <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_bout[95:64]}  : s8_o_tmp [127:96];
            s8_o_tmp [95:64]   <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_aout[95:64]}  : s8_o_tmp [95:64];
            s8_o_tmp [63:32]   <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_bout[31:0]}   : s8_o_tmp [63:32];
            s8_o_tmp [31:0]    <= (stage == S7_to_10 && s8_o_cnt <= 7'd64 && BPE2_o_vld && BPE2_o_rdy) ? {BPE2_aout[31:0]}   : s8_o_tmp [31:0];
        end 

//====================================== butterfly stage 9 ======================================// 
//============= stage 9 =============// 
// Arithmetic unit: BPE3             // 
// Read: s8_o_tmp                    // 
// Write: s9_o_tmp                   // 
//============= stage 9 =============//  

//============= input to BPE3(data, coefficient) ===========//
    // ==========  data ========== //
    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            s9_BPE3_ain <= 0;
            s9_BPE3_bin <= 0;
            s9_BPE3_i_vld <= 0;
        end else begin
            s9_BPE3_ain <= (s8_o_cnt >= 1'd1 && s8_o_cnt <= 7'd64) ? s8_o_tmp[127:0] : s9_BPE3_ain;
            s9_BPE3_bin <= (s8_o_cnt >= 1'd1 && s8_o_cnt <= 7'd64) ? s8_o_tmp[255:128] : s9_BPE3_bin;
            s9_BPE3_i_vld <= (s8_o_cnt >= 1'd1 && s8_o_cnt <= 7'd64) ? 1 : 0;
        end 
    end

    // ==========  coef ========== //
    always@ (posedge clk_2x or negedge rstn) 
        if(!rstn) begin
            s9_coef_sram_en_128  <= 0;
            s9_coef_WE_128 <= 4'b0;
            s9_coef_sram_addr_128 <= 0;
        end else begin
            s9_coef_sram_en_128  <= 1;
            s9_coef_WE_128 <= 4'b0;
            s9_coef_sram_addr_128 <= (s8_o_cnt <= 1)  ? 12'd0   :
                                    (s8_o_cnt <= 3)  ? 12'd4   :
                                    (s8_o_cnt <= 5)  ? 12'd8   :
                                    (s8_o_cnt <= 7)  ? 12'd12  :
                                    (s8_o_cnt <= 9)  ? 12'd16  :
                                    (s8_o_cnt <= 11) ? 12'd20  :
                                    (s8_o_cnt <= 13) ? 12'd24  :
                                    (s8_o_cnt <= 15) ? 12'd28  :
                                    (s8_o_cnt <= 17) ? 12'd32  :
                                    (s8_o_cnt <= 19) ? 12'd36  :
                                    (s8_o_cnt <= 21) ? 12'd40  :
                                    (s8_o_cnt <= 23) ? 12'd44  :
                                    (s8_o_cnt <= 25) ? 12'd48  :
                                    (s8_o_cnt <= 27) ? 12'd52  :
                                    (s8_o_cnt <= 29) ? 12'd56  :
                                    (s8_o_cnt <= 31) ? 12'd60  :
                                    (s8_o_cnt <= 33) ? 12'd64  :
                                    (s8_o_cnt <= 35) ? 12'd68  :
                                    (s8_o_cnt <= 37) ? 12'd72  :
                                    (s8_o_cnt <= 39) ? 12'd76  :
                                    (s8_o_cnt <= 41) ? 12'd80  :
                                    (s8_o_cnt <= 43) ? 12'd84  :
                                    (s8_o_cnt <= 45) ? 12'd88  :
                                    (s8_o_cnt <= 47) ? 12'd92  :
                                    (s8_o_cnt <= 49) ? 12'd96  :
                                    (s8_o_cnt <= 51) ? 12'd100 :
                                    (s8_o_cnt <= 53) ? 12'd104 :
                                    (s8_o_cnt <= 55) ? 12'd108 :
                                    (s8_o_cnt <= 57) ? 12'd112 :
                                    (s8_o_cnt <= 59) ? 12'd116 :
                                    (s8_o_cnt <= 61) ? 12'd120 :
                                    (s8_o_cnt <= 63) ? 12'd124 : 12'd0;  // default case
        end 

    always @(posedge clk or negedge rstn)
        if(!rstn) begin
            s9_BPE3_coef <= 0;
        end else begin
            case(mode)
                NTT: begin
                    if      (s8_o_cnt[0] == 1 ) s9_BPE3_coef <=  {{2{sram_dout_128_buf[63:48]  }},{2{sram_dout_128_buf[47:32]  }}, {2{sram_dout_128_buf[31:16] }}, {2{sram_dout_128_buf[15:0] }}};
                    else if (s8_o_cnt[0] == 0 ) s9_BPE3_coef <=  {{2{sram_dout_128_buf[127:112]  }},{2{sram_dout_128_buf[111:96]  }}, {2{sram_dout_128_buf[95:80] }}, {2{sram_dout_128_buf[79:64] }}};
                    else s9_BPE3_coef <= s9_BPE3_coef;
                end
                iNTT: begin
                    if      (s8_o_cnt == 1 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 2 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 3 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 4 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 5 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 6 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 7 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 8 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 9 ) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 10) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 11) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 12) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 13) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 14) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 15) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 16) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 17) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 18) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 19) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 20) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 21) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 22) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 23) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 24) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 25) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 26) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 27) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 28) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 29) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 30) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 31) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 32) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 33) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 34) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 35) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 36) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 37) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 38) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 39) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 40) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 41) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 42) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 43) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 44) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 45) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 46) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 47) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 48) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 49) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 50) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 51) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 52) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 53) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 54) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 55) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 56) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 57) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 58) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 59) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 60) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 61) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 62) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 63) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else if (s8_o_cnt == 64) s9_BPE3_coef <= {W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64], W63[95:80], W63[79:64]};
                    else s9_BPE3_coef <= s9_BPE3_coef;
                end
            endcase
        end 

//============= output to buffer before BPE3===========//
    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s9_o_cnt <= 0;
        end else begin
            s9_o_cnt <= (s9_o_cnt == 7'd64) ? 0 : (stage == S7_to_10 && BPE3_o_vld && BPE3_o_rdy) ? s9_o_cnt + 1 :  s9_o_cnt;
        end 
    
    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s9_o_tmp <= 0;
        end else begin
            s9_o_tmp [255:240] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[127:112]}: s9_o_tmp [255:240];
            s9_o_tmp [239:224] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[127:112]}: s9_o_tmp [239:224];
            s9_o_tmp [223:208] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[95:80]} : s9_o_tmp [223:208];
            s9_o_tmp [207:192] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[95:80]} : s9_o_tmp [207:192];
            s9_o_tmp [191:176] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[63:48]}  : s9_o_tmp [191:176];
            s9_o_tmp [175:160] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[63:48]}  : s9_o_tmp [175:160];
            s9_o_tmp [159:144] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[31:16]}  : s9_o_tmp [159:144];
            s9_o_tmp [143:128] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[31:16]}  : s9_o_tmp [143:128];
            s9_o_tmp [127:112] <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[111:96]}  : s9_o_tmp [127:112];
            s9_o_tmp [111:96]  <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[111:96]}  : s9_o_tmp [111:96] ;
            s9_o_tmp [95:80]   <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[79:64]}  : s9_o_tmp [95:80]  ;
            s9_o_tmp [79:64]   <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[79:64]}  : s9_o_tmp [79:64]  ;
            s9_o_tmp [63:48]   <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[47:32]}  : s9_o_tmp [63:48]  ;
            s9_o_tmp [47:32]   <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[47:32]}  : s9_o_tmp [47:32]  ;
            s9_o_tmp [31:16]   <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_bout[15:0]}   : s9_o_tmp [31:16]  ;
            s9_o_tmp [15:0]    <= (stage == S7_to_10 && s9_o_cnt <= 7'd64 && BPE3_o_vld && BPE3_o_rdy) ? {BPE3_aout[15:0]}   : s9_o_tmp [15:0]   ;
        
        end 

//====================================== butterfly stage 10======================================// 
//=================== stage 10 ===================// 
// Arithmetic unit: BPE4                          // 
// Read: s9_o_tmp                                 // 
// Write: sram 128*128 (NTT)、divN (iNTT)  // 
//=================== stage 10 ===================// 

//============= input to BPE4(data, coefficient) ===========//
    always@(posedge clk or negedge rstn) begin
        if(!rstn) begin
            s10_BPE4_ain <= 0;
            s10_BPE4_bin <= 0;
            s10_BPE4_i_vld <= 0;
        end else begin
            s10_BPE4_ain <= (s9_o_cnt >= 1'd1 && s9_o_cnt <= 7'd64) ? s9_o_tmp[127:0] : s10_BPE4_ain;
            s10_BPE4_bin <= (s9_o_cnt >= 1'd1 && s9_o_cnt <= 7'd64) ? s9_o_tmp[255:128] : s10_BPE4_bin;
            s10_BPE4_i_vld <= (s9_o_cnt >= 1'd1 && s9_o_cnt <= 7'd64) ? 1 : 0;
        end 
    end

    always @(posedge clk or negedge rstn)
        if(!rstn) begin
            s10_BPE4_coef <= 0;
        end else begin
            case(mode)
                NTT: begin
                    s10_BPE4_coef <= (coef_vld && coef_rdy) ? coef_dat : s10_BPE4_coef;
                end
                iNTT: begin
                    s10_BPE4_coef <= (s9_o_cnt >= 1 && s9_o_cnt <= 64) ? {8{W63[111:96]}} : s10_BPE4_coef;
                end
            endcase
        end 

    
//============= output to buffer before module or output ram===========//
    reg [6:0] s10_div_o_cnt;

    always@(posedge clk or negedge rstn) 
        if(!rstn) begin
            s10_o_cnt <= 0;
        end else begin
            s10_o_cnt <= (s10_o_cnt == 7'd64) ? 0 : (stage == S7_to_10 && BPE4_o_vld && BPE4_o_rdy) ? s10_o_cnt + 1 :  s10_o_cnt;   
        end 


    // NTT output to buffer before ram
    always@ (posedge clk or negedge rstn) 
        if(!rstn) begin
            s10_o_tmp_a <= 0;
            s10_o_tmp_b <= 0;
        end else begin
            s10_o_tmp_a <= (stage == S7_to_10 && div_out_vld_1 && div_out_vld_2) ?
                        {div_out_2[63:48], div_out_1[63:48], div_out_2[47:32], div_out_1[47:32], div_out_2[31:16], div_out_1[31:16], div_out_2[15:0], div_out_1[15:0]}: s10_o_tmp_a;
            s10_o_tmp_b <= (stage == S7_to_10 && div_out_vld_1 && div_out_vld_2) ?
                        {div_out_2[127:112], div_out_1[127:112], div_out_2[111:96], div_out_1[111:96], div_out_2[95:80], div_out_1[95:80], div_out_2[79:64], div_out_1[79:64]}: s10_o_tmp_b;
        end

    always@(posedge clk or negedge rstn)
        if(!rstn) begin
            s10_div_o_cnt <= 0;
        end else begin
            s10_div_o_cnt <= (s10_div_o_cnt == 7'd64) ? 0 : (stage == S7_to_10 && div_out_vld_1) ? s10_div_o_cnt + 1: s10_div_o_cnt;
        end

//====================================== divN controller ======================================//     
    

    divN divN1(
        .in_A(div_in_A_1),
        .clk(clk),
        .rst_n(rstn),
        .mode(mode[1:0]),
        .to_monty(div_monty_1),
        .in_valid(div_in_vld_1),
        .result_int(div_out_1),
        .out_valid(div_out_vld_1)
    );

    // iNTT output to divN
    divN divN2(
        .in_A(div_in_A_2),
        .clk(clk),
        .rst_n(rstn),
        .mode(mode[1:0]),
        .to_monty(div_monty_2),
        .in_valid(div_in_vld_2),
        .result_int(div_out_2),
        .out_valid(div_out_vld_2)
    );

    always @* begin
        case(stage) 
            S1: begin
                div_in_A_1 = in_A_1;
                div_in_A_2 = in_A_2;
                div_monty_1 = 1'b1;
                div_monty_2 = 1'b1;
                div_in_vld_1 = in_vld_1;
                div_in_vld_2 = in_vld_2;
            end
            S7_to_10:begin
                div_in_A_1 = BPE4_aout;
                div_in_A_2 = BPE4_bout;
                div_monty_1 = 1'b0;
                div_monty_2 = 1'b0;
                div_in_vld_1 = BPE4_o_vld;
                div_in_vld_2 = BPE4_o_vld;
            end
            default: begin
                div_in_A_1 = 0;
                div_in_A_2 = 0;
                div_monty_1 = 1'b0;
                div_monty_2 = 1'b0;
                div_in_vld_1 = 0;
                div_in_vld_2 = 0;
            end
        endcase
    end
//============= output ram ===========//
    reg [6:0] s10_addr; 
    reg [6:0] s10_current_addr;

    assign s10_o_sram_addr_128_tmp [25:13]  = 4 * (1'd1 + s10_current_addr);
    assign s10_o_sram_addr_128_tmp [12:0] =  4 * s10_current_addr;

    assign s10_o_sram_addr_128 = (!phase) ? s10_o_sram_addr_128_tmp[25:13]: s10_o_sram_addr_128_tmp[12:0];

    wire [6:0]temp;
    assign temp = (s10_o_cnt-1) << 1;
    always@* begin
            s10_o_sram_din_128_tmp [255:128] = (stage == S7_to_10 && s10_div_o_cnt >= 1'd1 && s10_div_o_cnt <= 7'd64) ? {s10_o_tmp_b[127:0]} : s10_o_sram_din_128_tmp[255:128];
            s10_o_sram_din_128_tmp [127:0] = (stage == S7_to_10  && s10_div_o_cnt >= 1'd1 && s10_div_o_cnt <= 7'd64) ? {s10_o_tmp_a[127:0]} : s10_o_sram_din_128_tmp[127:0];
            s10_o_sram_din_128 = (!phase) ? s10_o_sram_din_128_tmp[255:128]: s10_o_sram_din_128_tmp[127:0];

            s10_o_WE_128 = {4{(stage == S7_to_10 && s10_div_o_cnt >= 1'd1 && s10_div_o_cnt <= 7'd64)}};
            s10_o_sram_en_128 = (stage == S7_to_10 && s10_div_o_cnt >= 1'd1 && s10_div_o_cnt <= 7'd64);
    
            s10_current_addr = (stage == S7_to_10 && s10_div_o_cnt >= 1'd1 && s10_div_o_cnt <= 7'd64) ? ((s10_div_o_cnt-1) << 1): s10_current_addr;
    end


//====================================== stream out======================================// 
//=================== stream out ===================// 
// Arithmetic unit:                                 // 
// Read: sram 128*128 (NTT)                         // 
// Write:                                           // 
//=================== stream out ===================// 
    localparam FETCH = 2'b00;
    localparam WAIT_OUT = 2'b01;
    localparam WAIT_LAST = 2'b10;
    localparam DONE = 2'b11;
    reg [1:0] sm_state, next_sm_state;
    reg next_sm_o_en, next_sw_vld;
    reg [6:0] sm_o_sram_addr_128_tmp;
    reg [6:0] next_sm_o_sram_addr_128_tmp;

    always@* begin
        case(sm_state)
            FETCH: begin
                next_sm_o_en = 0;
                next_sm_state = (sw_lst) ? WAIT_LAST :WAIT_OUT ;
                next_sw_vld = 1;
                next_sm_o_sram_addr_128_tmp = sm_o_sram_addr_128_tmp;
            end
            WAIT_OUT: begin
                if(sw_rdy) begin
                    next_sm_o_en = 1;
                    next_sm_state = FETCH;
                    next_sw_vld = 0;
                    next_sm_o_sram_addr_128_tmp = sm_o_sram_addr_128_tmp + 1;
                end else begin
                    next_sm_o_en = 0;
                    next_sm_state = WAIT_OUT;
                    next_sw_vld = 1;
                    next_sm_o_sram_addr_128_tmp = sm_o_sram_addr_128_tmp;
                end
            end
            WAIT_LAST: begin
                if(sw_rdy) begin
                    next_sm_o_en = 0;
                    next_sm_state = DONE;
                    next_sw_vld = 0;
                    next_sm_o_sram_addr_128_tmp = 0;
                end else begin
                    next_sm_o_en = 0;
                    next_sm_state = WAIT_LAST;
                    next_sw_vld = 1;
                    next_sm_o_sram_addr_128_tmp = sm_o_sram_addr_128_tmp;
                end
            end
            DONE: begin
                next_sm_o_en = 0;
                next_sm_state = DONE;
                next_sw_vld = 0;
                next_sm_o_sram_addr_128_tmp = 0;
            end
            default: begin
                next_sm_o_en = 0;
                next_sm_state = FETCH;
                next_sw_vld = 0;
                next_sm_o_sram_addr_128_tmp = 0;
            end
        endcase
    end

    always@ (posedge clk or negedge rstn) begin
        if(!rstn) begin
            sm_o_sram_en_128 <= 1;
            sm_state <= FETCH;
            sw_vld <= 0;
            sm_o_sram_addr_128_tmp <= 0;
            sw_dat <= 0;
        end else begin
            sm_o_sram_en_128 <= (stage == OUT || stage == IDLE) ? next_sm_o_en : sm_o_sram_en_128;
            sm_state <= (stage == OUT || stage == IDLE) ? next_sm_state : sm_state;
            sw_vld <= (stage == OUT || stage == IDLE) ? next_sw_vld : sw_vld;
            sm_o_sram_addr_128_tmp <= (stage == OUT || stage == IDLE) ? next_sm_o_sram_addr_128_tmp : sm_o_sram_addr_128_tmp;
            sw_dat <= ((stage == OUT || stage == IDLE) && sm_o_sram_en_128) ? sram_dout_128 : sw_dat;
        end
    end 

    assign sm_o_sram_addr_128 = sm_o_sram_addr_128_tmp * 4;
    assign sw_lst = (sm_o_sram_addr_128_tmp == 127);



//====================================== sram signal controller ======================================//     
    always @(posedge clk_2x or negedge rstn) begin
        if(!rstn) begin
            sram_dout_32_buf  <= 0;
            sram_dout_128_buf <= 0;
            sram_dout_512_buf <= 0;
        end else begin
            sram_dout_32_buf  <= sram_dout_32;
            sram_dout_128_buf <= sram_dout_128;
            sram_dout_512_buf <= sram_dout_512;
        end
    end

    // data flow
    always @(*) begin
        case (stage)
            // notification for mode switch and store s1 data in sram 512
            MODE_SWITCH: begin
                // BPE1 (mode switch)
                BPE1_ain   = ms_BPE1_ain;
                BPE1_bin   = ms_BPE1_bin;
                BPE1_coef  = ms_BPE1_coef;
                BPE1_i_vld = ms_BPE1_i_vld;
                
                // BPE2 (mode switch)
                BPE2_ain   = ms_BPE2_ain;
                BPE2_bin   = ms_BPE2_bin;
                BPE2_coef  = ms_BPE2_coef;
                BPE2_i_vld = ms_BPE2_i_vld;

                // BPE3 (mode switch)
                BPE3_ain   = ms_BPE3_ain;
                BPE3_bin   = ms_BPE3_bin;
                BPE3_coef  = ms_BPE3_coef;
                BPE3_i_vld = ms_BPE3_i_vld;

                // BPE4 (mode switch)
                BPE4_ain   = ms_BPE4_ain;
                BPE4_bin   = ms_BPE4_bin;
                BPE4_coef  = ms_BPE4_coef;
                BPE4_i_vld = ms_BPE4_i_vld;

                // sram 512*128 (write)
                sram_en_512   = s0_i_sram_en_512;
                WE_512        = s0_i_WE_512;
                sram_addr_512 = s0_i_sram_addr_512;
                sram_din_512  = s0_i_sram_din_512;

                // sram 128*128
                sram_en_128   = 0;
                WE_128        = 0;
                sram_addr_128 = 0;
                sram_din_128  = 0;
                
                // sram 32*128
                sram_en_32    = coef_i_sram_en_32;
                WE_32         = coef_i_WE_32;
                sram_addr_32  = coef_i_sram_addr_32; 
                sram_din_32   = coef_i_sram_din_32;

                next_stage = (ss_i_cnt == 8'd128 && s0_i_sram_en_512) ? S1 : MODE_SWITCH;
            end
            S1: begin
                // sram 512*512 (read)
                sram_en_512   = s1_i_sram_en_512;
                WE_512        = s1_i_WE_512;
                sram_addr_512 = s1_i_sram_addr_512;
                sram_din_512  = s1_i_sram_din_512;
                
                // sram 128*128 (write)
                sram_en_128   = s1_o_sram_en_128;
                WE_128        = s1_o_WE_128;
                sram_addr_128 = s1_o_sram_addr_128;
                sram_din_128  = s1_o_sram_din_128;
                next_stage = (s1_o_cnt == 7'd64 && s1_o_sram_en_128) ? S2 : S1;

                // sram 32*128
                sram_en_32    = (s1_i_cnt == 64 && mode == iNTT) ? coef_i_sram_en_32   : s1_coef_sram_en_32;
                WE_32         = (s1_i_cnt == 64 && mode == iNTT) ? coef_i_WE_32        : s1_coef_WE_32;
                sram_addr_32  = (s1_i_cnt == 64 && mode == iNTT) ? coef_i_sram_addr_32 : s1_coef_sram_addr_32; 
                sram_din_32   = (s1_i_cnt == 64 && mode == iNTT) ? coef_i_sram_din_32  : 0; 

                // BPE1
                BPE1_ain   = s1_BPE1_ain;
                BPE1_bin   = s1_BPE1_bin;
                BPE1_coef  = s1_BPE1_coef;
                BPE1_i_vld = s1_BPE1_i_vld;

                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;
            end
            S2: begin
                // sram 128*128 (read)
                sram_en_128   = s2_i_sram_en_128;
                WE_128        = s2_i_WE_128;
                sram_addr_128 = s2_i_sram_addr_128;
                sram_din_128  = s2_i_sram_din_128;


                // sram 512*128 (write)
                sram_en_512   = s2_o_sram_en_512;
                WE_512        = s2_o_WE_512;
                sram_addr_512 = s2_o_sram_addr_512;
                sram_din_512  = s2_o_sram_din_512;
                next_stage = (s2_o_cnt == 7'd64 && s2_o_sram_en_512) ? S3 : S2;

                // sram 32*128
                sram_en_32    = (phase && mode == iNTT) ? coef_i_sram_en_32   : s2_coef_sram_en_32;
                WE_32         = (phase && mode == iNTT) ? coef_i_WE_32        : s2_coef_WE_32;
                sram_addr_32  = (phase && mode == iNTT) ? coef_i_sram_addr_32 : s2_coef_sram_addr_32; 
                sram_din_32   = (phase && mode == iNTT) ? coef_i_sram_din_32  :  0;

                // BPE1
                BPE1_ain   = s2_BPE1_ain;
                BPE1_bin   = s2_BPE1_bin;
                BPE1_coef  = s2_BPE1_coef;
                BPE1_i_vld = s2_BPE1_i_vld;

                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;
            end
            S3: begin
                // sram 512*128 (read)
                sram_en_512   = s3_i_sram_en_512;
                WE_512        = s3_i_WE_512;
                sram_addr_512 = s3_i_sram_addr_512;
                sram_din_512  = s3_i_sram_din_512;

                // sram 128*128 (write)
                sram_en_128   = s3_o_sram_en_128;
                WE_128        = s3_o_WE_128;
                sram_addr_128 = s3_o_sram_addr_128;
                sram_din_128  = s3_o_sram_din_128;
                next_stage = (s3_o_cnt == 7'd64 && s3_o_sram_en_128) ? S4 : S3;

                // sram 32*128
                sram_en_32    = s3_coef_sram_en_32;
                WE_32         = s3_coef_WE_32;
                sram_addr_32  = s3_coef_sram_addr_32; 

                // BPE1
                BPE1_ain   = s3_BPE1_ain;
                BPE1_bin   = s3_BPE1_bin;
                BPE1_coef  = s3_BPE1_coef;
                BPE1_i_vld = s3_BPE1_i_vld;

                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;
            end
            S4: begin
                // sram 128*128 (read)
                sram_en_128   = s4_i_sram_en_128;
                WE_128        = s4_i_WE_128;
                sram_addr_128 = s4_i_sram_addr_128;
                sram_din_128  = s4_i_sram_din_128;
                // sram 512*128 (write)
                sram_en_512   = s4_o_sram_en_512;
                WE_512        = s4_o_WE_512;
                sram_addr_512 = s4_o_sram_addr_512;
                sram_din_512  = s4_o_sram_din_512;
                next_stage = (s4_o_cnt == 7'd64 && s4_o_sram_en_512) ? S5 : S4;

                // sram 32*128
                sram_en_32    = s4_coef_sram_en_32;
                WE_32         = s4_coef_WE_32;
                sram_addr_32  = s4_coef_sram_addr_32; 

                // BPE1
                BPE1_ain   = s4_BPE1_ain;
                BPE1_bin   = s4_BPE1_bin;
                BPE1_coef  = s4_BPE1_coef;
                BPE1_i_vld = s4_BPE1_i_vld;

                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;
            end
            S5: begin
                // sram 512*128 (read)
                sram_en_512   = s5_i_sram_en_512;
                WE_512        = s5_i_WE_512;
                sram_addr_512 = s5_i_sram_addr_512;
                sram_din_512  = s5_i_sram_din_512;

                // sram 128*128 (write)
                sram_en_128   = s5_o_sram_en_128;
                WE_128        = s5_o_WE_128;
                sram_addr_128 = s5_o_sram_addr_128;
                sram_din_128  = s5_o_sram_din_128;
                next_stage = (s5_o_cnt == 7'd64 && s5_o_sram_en_128) ? S6 : S5;

                // sram 32*128
                sram_en_32    = s5_coef_sram_en_32;
                WE_32         = s5_coef_WE_32;
                sram_addr_32  = s5_coef_sram_addr_32;

                // BPE1
                BPE1_ain   = s5_BPE1_ain;
                BPE1_bin   = s5_BPE1_bin;
                BPE1_coef  = s5_BPE1_coef;
                BPE1_i_vld = s5_BPE1_i_vld;

                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;
            end
            S6: begin
                // sram 128*128 (read)
                sram_en_128   = s6_i_sram_en_128;
                WE_128        = s6_i_WE_128;
                sram_addr_128 = s6_i_sram_addr_128;
                sram_din_128  = s6_i_sram_din_128;
                // sram 512*128 (write)
                sram_en_512   = s6_o_sram_en_512;
                WE_512        = s6_o_WE_512;
                sram_addr_512 = s6_o_sram_addr_512;
                sram_din_512  = s6_o_sram_din_512;
                next_stage = (s6_o_cnt == 7'd64  && s6_o_sram_en_512) ? S7_to_10 : S6;

                // sram 32*128
                sram_en_32    = s6_coef_sram_en_32;
                WE_32         = s6_coef_WE_32;
                sram_addr_32  = s6_coef_sram_addr_32;
                // BPE1
                BPE1_ain   = s6_BPE1_ain;
                BPE1_bin   = s6_BPE1_bin;
                BPE1_coef  = s6_BPE1_coef;
                BPE1_i_vld = s6_BPE1_i_vld;

                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;
            end
            S7_to_10: begin
                // sram 512*128 (read)
                sram_en_512   = s7_i_sram_en_512;
                WE_512        = s7_i_WE_512;
                sram_addr_512 = s7_i_sram_addr_512;
                sram_din_512  = s7_i_sram_din_512;

                // sram 128*128 (write)
                sram_en_128   = (s7_i_cnt <= 48) ? coef_i_sram_en_128 : (s8_o_cnt == 0) ? s10_o_sram_en_128 : s9_coef_sram_en_128;
                WE_128        = (s7_i_cnt <= 48) ? coef_i_WE_128 : (s8_o_cnt == 0) ? s10_o_WE_128 : s9_coef_WE_128;
                sram_addr_128 = (s7_i_cnt <= 48) ? coef_i_sram_addr_128 : (s8_o_cnt == 0) ? s10_o_sram_addr_128 : s9_coef_sram_addr_128;
                sram_din_128  = (s7_i_cnt <= 48) ? coef_i_sram_din_128 : (s8_o_cnt == 0) ? s10_o_sram_din_128 : 0;

                // sram 32*128
                sram_en_32    = (!phase) ? s7_coef_sram_en_32 : s8_coef_sram_en_32;
                WE_32         = (!phase) ? s7_coef_WE_32 : s8_coef_WE_32;
                sram_addr_32  = (!phase) ? s7_coef_sram_addr_32 : s8_coef_sram_addr_32;
                
                // BPE1
                BPE1_ain   = s7_BPE1_ain;
                BPE1_bin   = s7_BPE1_bin;
                BPE1_coef  = s7_BPE1_coef;
                BPE1_i_vld = s7_BPE1_i_vld;
                // BPE2
                BPE2_ain   = s8_BPE2_ain;
                BPE2_bin   = s8_BPE2_bin;
                BPE2_coef  = s8_BPE2_coef;
                BPE2_i_vld = s8_BPE2_i_vld;
                // BPE3
                BPE3_ain   = s9_BPE3_ain;
                BPE3_bin   = s9_BPE3_bin;
                BPE3_coef  = s9_BPE3_coef;
                BPE3_i_vld = s9_BPE3_i_vld;

                // BPE4
                BPE4_ain   = s10_BPE4_ain;
                BPE4_bin   = s10_BPE4_bin;
                BPE4_coef  = s10_BPE4_coef;
                BPE4_i_vld = s10_BPE4_i_vld;

                next_stage = (s10_div_o_cnt == 7'd64) ? OUT : S7_to_10;
            end
            OUT: begin
                // sram 128*128 (read)
                sram_en_128   = sm_o_sram_en_128;
                WE_128        = sm_o_WE_128;
                sram_addr_128 = sm_o_sram_addr_128;
                sram_din_128  = sm_o_sram_din_128;
                next_stage = (sw_lst) ? IDLE : OUT;

                // sram 512*128 
                sram_en_512   = 0;
                WE_512        = 4'b0000;
                sram_addr_512 = 0;
                sram_din_512  = 0;

                // BPE1
                BPE1_ain   = 0; 
                BPE1_bin   = 0; 
                BPE1_coef  = 0; 
                BPE1_i_vld = 0; 

                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;
            end
            IDLE:
                next_stage = IDLE;

            default: begin
                // sram 512*128 
                sram_en_512   = 0;
                WE_512        = 4'b0000;
                sram_addr_512 = 0;
                sram_din_512  = 0;
                // sram 128*128
                sram_en_128   = 0;
                WE_128        = 4'b0000;
                sram_addr_128 = 0;
                sram_din_128  = 0;
                // sram 32*128
                sram_en_32    = 0;
                WE_32         = 0;
                sram_addr_32  = 0;
                sram_din_32   = 0;
                
                // BPE1
                BPE1_ain   = 0; 
                BPE1_bin   = 0; 
                BPE1_coef  = 0; 
                BPE1_i_vld = 0; 
                // BPE2 
                BPE2_ain   = 0;
                BPE2_bin   = 0;
                BPE2_coef  = 0;
                BPE2_i_vld = 0;
                 // BPE3
                BPE3_ain   = 0;
                BPE3_bin   = 0;
                BPE3_coef  = 0;
                BPE3_i_vld = 0;

                // BPE4
                BPE4_ain   = 0;
                BPE4_bin   = 0;
                BPE4_coef  = 0;
                BPE4_i_vld = 0;

                next_stage = S1;
            end 
        endcase
    end

    always @ (posedge clk or negedge rstn) begin
        if(!rstn) begin
            stage <= MODE_SWITCH;
        end else begin
            stage <= next_stage;
        end
    end

    always @*
        case(mode)
            NTT: begin
                act_high = (count_to_sec_vld == 1 ||
                       s7_i_cnt == 1 ||
                       s8_o_cnt == 23);
            end
            iNTT: begin
                act_high = (s0_i_cnt == 15 ||
                       s1_i_cnt == 63 ||
                       s2_i_cnt == 64);
            end
            default: begin
                act_high = 0;
            end
        endcase

    always @(posedge clk or negedge rstn) begin
        if(!rstn) begin
            bpe_act <= 5'b00000;
        end else if(act_high) begin
            bpe_act <= 5'b00001;
        end else begin
            bpe_act <= 5'b00000;
        end
    end

endmodule
