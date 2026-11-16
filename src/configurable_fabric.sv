module configurable_fabric (
    input logic clk,
    input logic rst_n,

    // current context
    input logic context_sel,

    // serial configuration
    input logic config_in,
    output logic config_out,

    // 24 FSM inputs
    input  logic [3:0]  gpio_level,
    input  logic [3:0]  events,
    input  logic [7:0]  resource_status,
    input  logic [3:0]  state,
    input  logic [3:0]  flags,

    // 28 FSM outputs
    output logic [3:0]  next_state,
    output logic [3:0]  next_flags,
    output logic [7:0]  out_data,
    output logic [7:0]  out_update,
    output logic [3:0]  resource_cmd
);
    logic [35:0] stage0_mux_out;
    logic stage0_serial_config_wire [12:0];
    stage0_muxes stage0_mux_arr (
        .clk(clk),
        .rst_n(rst_n),
        .context_sel(context_sel),
        .config_in(config_in),
        .config_out(stage0_serial_config_wire[12]),
        .in({gpio_level, events, resource_status, state, flags}),
        .out(stage0_mux_out)
    );

    logic [11:0] stage1_mux_in;
    clb_3in stage0_clbs [11:0] (
        .clk(clk),
        .rst_n(rst_n),
        .context_sel(context_sel),
        .config_in(stage0_serial_config_wire[12:1]),
        .config_out(stage0_serial_config_wire[11:0]),
        .in(stage0_mux_out),
        .out(stage1_mux_in)
    );

    logic [47:0] stage1_mux_out;
    logic stage1_serial_config_wire [16:0];
    stage1_muxes stage1_mux_arr (
        .clk(clk),
        .rst_n(rst_n),
        .context_sel(context_sel),
        .config_in(stage0_serial_config_wire[0]),
        .config_out(stage1_serial_config_wire[16]),
        .in(stage1_mux_in),
        .out(stage1_mux_out)
    );

    logic [15:0] stage2_mux_in;
    clb_3in stage1_clbs [15:0] (
        .clk(clk),
        .rst_n(rst_n),
        .context_sel(context_sel),
        .config_in(stage1_serial_config_wire[16:1]),
        .config_out(stage1_serial_config_wire[15:0]),
        .in(stage1_mux_out),
        .out(stage2_mux_in)
    );

    logic [63:0] stage2_mux_out;
    logic stage2_serial_config_wire [28:0];
    stage2_muxes stage2_mux_arr (
        .clk(clk),
        .rst_n(rst_n),
        .context_sel(context_sel),
        .config_in(stage1_serial_config_wire[0]),
        .config_out(stage2_serial_config_wire[28]),
        .in(stage2_mux_in),
        .out(stage2_mux_out)
    );
    
    clb_2in stage2_2clbs [27:8] (
        .clk(clk),
        .rst_n(rst_n),
        .context_sel(context_sel),
        .config_in(stage2_serial_config_wire[28:9]),
        .config_out(stage2_serial_config_wire[27:8]),
        .in(stage2_mux_out[63:24]),
        .out({out_data, out_update, resource_cmd})
    );

    clb_3in stage2_3clbs [7:0] (
        .clk(clk),
        .rst_n(rst_n),
        .context_sel(context_sel),
        .config_in(stage2_serial_config_wire[8:1]),
        .config_out(stage2_serial_config_wire[7:0]),
        .in(stage2_mux_out[23:0]),
        .out({next_state, next_flags})
    );

    assign config_out = stage2_serial_config_wire[0];

endmodule