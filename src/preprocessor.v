`default_nettype none

module preprocessor (
    input  wire [7:0] gpio_in,      // Input from GPIO (maps to ui_in[7:0])
    input  wire [7:0] router_in,    // Input from router (maps to uio_sense[7:0])
    output wire [7:0] level_out,    // Level output to state machines
    output wire [3:0] event_out,    // Event output to state machines

    input  wire       clk,          // clock
    input  wire       rst_n         // reset_n - low to reset
);

    // Combine all 16 physical inputs: [7:0] = gpio_in, [15:8] = router_in
    wire [15:0] phys_raw = {router_in, gpio_in};

    reg [15:0] sync_ff1;
    reg [15:0] sync_ff2;   // Current sampled level (X)
    reg [15:0] prev_sample; // Previous sampled level (X_prev)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            sync_ff1    <= 16'h0000;
            sync_ff2    <= 16'h0000;
            prev_sample <= 16'h0000;
        end else begin
            sync_ff1    <= phys_raw;
            sync_ff2    <= sync_ff1;
            prev_sample <= sync_ff2;
        end
    end

    // Edge detector outputs for all 16 physical pins (synchronous to clk)
    wire [15:0] phys_level   = sync_ff2;
    wire [15:0] phys_rising  = (~prev_sample) & sync_ff2;
    wire [15:0] phys_falling = prev_sample & (~sync_ff2);
    wire [15:0] phys_change  = prev_sample ^ sync_ff2;

    reg [99:0] cfg_ctx_a;
    reg [99:0] cfg_ctx_b;
    reg        context_sel; // 0 = Context A, 1 = Context B

    localparam [99:0] DEFAULT_CFG = {
        16'h0000,                             
        40'h00_0000_0000,                   
        {3'd3, 3'd2, 3'd1, 3'd0},               
        {4'd7, 4'd6, 4'd5, 4'd4, 4'd3, 4'd2, 4'd1, 4'd0} 
    };

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cfg_ctx_a   <= DEFAULT_CFG;
            cfg_ctx_b   <= DEFAULT_CFG;
            context_sel <= 1'b0;
        end
    end

    // Active context configuration mux
    wire [99:0] active_cfg = context_sel ? cfg_ctx_b : cfg_ctx_a;

    // Unpack active context configuration fields
    wire [31:0] cfg_in_sel   = active_cfg[31:0];
    wire [11:0] cfg_lvl_sel  = active_cfg[43:32];
    wire [39:0] cfg_evt_op   = active_cfg[83:44];
    wire [15:0] cfg_evt_lut  = active_cfg[99:84];

    wire [7:0] ch_level;
    wire [7:0] ch_rising;
    wire [7:0] ch_falling;
    wire [7:0] ch_change;

    genvar c;
    generate
        for (c = 0; c < 8; c = c + 1) begin : gen_logical_channels
            wire [3:0] phys_idx = cfg_in_sel[c*4 +: 4];

            assign ch_level[c]   = phys_level[phys_idx];
            assign ch_rising[c]  = phys_rising[phys_idx];
            assign ch_falling[c] = phys_falling[phys_idx];
            assign ch_change[c]  = phys_change[phys_idx];
        end
    endgenerate

    wire [3:0] gpio_level_4b;

    genvar l;
    generate
        for (l = 0; l < 4; l = l + 1) begin : gen_level_mux
            wire [2:0] ch_idx = cfg_lvl_sel[l*3 +: 3];
            assign gpio_level_4b[l] = ch_level[ch_idx];
        end
    endgenerate

    assign level_out = {ch_level[7:4], gpio_level_4b};

    // Helper function for 32:1 operand selection (8 channels x 4 signal types)
    function automatic select_operand;
        input [4:0] op_cfg;
        input [7:0] lvl;
        input [7:0] ris;
        input [7:0] fal;
        input [7:0] chg;
        reg   [2:0] src_ch;
        reg   [1:0] src_type;
        begin
            src_ch   = op_cfg[2:0];
            src_type = op_cfg[4:3];
            case (src_type)
                2'b00:   select_operand = lvl[src_ch]; // LEVEL
                2'b01:   select_operand = ris[src_ch]; // RISING
                2'b10:   select_operand = fal[src_ch]; // FALLING
                2'b11:   select_operand = chg[src_ch]; // CHANGE
                default: select_operand = 1'b0;
            endcase
        end
    endfunction

    // Pending event latch registers per context
    reg [3:0] pending_evt_a;
    reg [3:0] pending_evt_b;

    wire [3:0] raw_evt_a;
    wire [3:0] raw_evt_b;

    genvar e;
    generate
        for (e = 0; e < 4; e = e + 1) begin : gen_event_units
            // --- Context A ---
            wire [31:0] a_in_sel  = cfg_ctx_a[31:0];
            wire [4:0]  a_op_a_cfg = cfg_ctx_a[44 + (e*10) +: 5];
            wire [4:0]  a_op_b_cfg = cfg_ctx_a[44 + (e*10) + 5 +: 5];
            wire [3:0]  a_lut      = cfg_ctx_a[84 + (e*4) +: 4];

            wire [7:0] a_ch_lvl = {phys_level[a_in_sel[31:28]], phys_level[a_in_sel[27:24]],
                                   phys_level[a_in_sel[23:20]], phys_level[a_in_sel[19:16]],
                                   phys_level[a_in_sel[15:12]], phys_level[a_in_sel[11:8]],
                                   phys_level[a_in_sel[7:4]],   phys_level[a_in_sel[3:0]]};
            wire [7:0] a_ch_ris = {phys_rising[a_in_sel[31:28]], phys_rising[a_in_sel[27:24]],
                                   phys_rising[a_in_sel[23:20]], phys_rising[a_in_sel[19:16]],
                                   phys_rising[a_in_sel[15:12]], phys_rising[a_in_sel[11:8]],
                                   phys_rising[a_in_sel[7:4]],   phys_rising[a_in_sel[3:0]]};
            wire [7:0] a_ch_fal = {phys_falling[a_in_sel[31:28]], phys_falling[a_in_sel[27:24]],
                                   phys_falling[a_in_sel[23:20]], phys_falling[a_in_sel[19:16]],
                                   phys_falling[a_in_sel[15:12]], phys_falling[a_in_sel[11:8]],
                                   phys_falling[a_in_sel[7:4]],   phys_falling[a_in_sel[3:0]]};
            wire [7:0] a_ch_chg = {phys_change[a_in_sel[31:28]], phys_change[a_in_sel[27:24]],
                                   phys_change[a_in_sel[23:20]], phys_change[a_in_sel[19:16]],
                                   phys_change[a_in_sel[15:12]], phys_change[a_in_sel[11:8]],
                                   phys_change[a_in_sel[7:4]],   phys_change[a_in_sel[3:0]]};

            wire a_op_a = select_operand(a_op_a_cfg, a_ch_lvl, a_ch_ris, a_ch_fal, a_ch_chg);
            wire a_op_b = select_operand(a_op_b_cfg, a_ch_lvl, a_ch_ris, a_ch_fal, a_ch_chg);
            assign raw_evt_a[e] = a_lut[{a_op_b, a_op_a}];

            // --- Context B ---
            wire [31:0] b_in_sel  = cfg_ctx_b[31:0];
            wire [4:0]  b_op_a_cfg = cfg_ctx_b[44 + (e*10) +: 5];
            wire [4:0]  b_op_b_cfg = cfg_ctx_b[44 + (e*10) + 5 +: 5];
            wire [3:0]  b_lut      = cfg_ctx_b[84 + (e*4) +: 4];

            wire [7:0] b_ch_lvl = {phys_level[b_in_sel[31:28]], phys_level[b_in_sel[27:24]],
                                   phys_level[b_in_sel[23:20]], phys_level[b_in_sel[19:16]],
                                   phys_level[b_in_sel[15:12]], phys_level[b_in_sel[11:8]],
                                   phys_level[b_in_sel[7:4]],   phys_level[b_in_sel[3:0]]};
            wire [7:0] b_ch_ris = {phys_rising[b_in_sel[31:28]], phys_rising[b_in_sel[27:24]],
                                   phys_rising[b_in_sel[23:20]], phys_rising[b_in_sel[19:16]],
                                   phys_rising[b_in_sel[15:12]], phys_rising[b_in_sel[11:8]],
                                   phys_rising[b_in_sel[7:4]],   phys_rising[b_in_sel[3:0]]};
            wire [7:0] b_ch_fal = {phys_falling[b_in_sel[31:28]], phys_falling[b_in_sel[27:24]],
                                   phys_falling[b_in_sel[23:20]], phys_falling[b_in_sel[19:16]],
                                   phys_falling[b_in_sel[15:12]], phys_falling[b_in_sel[11:8]],
                                   phys_falling[b_in_sel[7:4]],   phys_falling[b_in_sel[3:0]]};
            wire [7:0] b_ch_chg = {phys_change[b_in_sel[31:28]], phys_change[b_in_sel[27:24]],
                                   phys_change[b_in_sel[23:20]], phys_change[b_in_sel[19:16]],
                                   phys_change[b_in_sel[15:12]], phys_change[b_in_sel[11:8]],
                                   phys_change[b_in_sel[7:4]],   phys_change[b_in_sel[3:0]]};

            wire b_op_a = select_operand(b_op_a_cfg, b_ch_lvl, b_ch_ris, b_ch_fal, b_ch_chg);
            wire b_op_b = select_operand(b_op_b_cfg, b_ch_lvl, b_ch_ris, b_ch_fal, b_ch_chg);
            assign raw_evt_b[e] = b_lut[{b_op_b, b_op_a}];
        end
    endgenerate

    // Coalesce/hold pending edge events while a context is inactive, and clear
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pending_evt_a <= 4'b0000;
            pending_evt_b <= 4'b0000;
        end else begin
            // Context A pending tracking
            if (context_sel == 1'b0)
                pending_evt_a <= 4'b0000; // Consumed while Context A is active
            else
                pending_evt_a <= pending_evt_a | raw_evt_a;

            // Context B pending tracking
            if (context_sel == 1'b1)
                pending_evt_b <= 4'b0000; // Consumed while Context B is active
            else
                pending_evt_b <= pending_evt_b | raw_evt_b;
        end
    end

    wire [3:0] active_evt_a = raw_evt_a | pending_evt_a;
    wire [3:0] active_evt_b = raw_evt_b | pending_evt_b;

    assign event_out = context_sel ? active_evt_b : active_evt_a;

endmodule