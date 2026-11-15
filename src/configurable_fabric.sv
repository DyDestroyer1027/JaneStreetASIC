module configurable_fabric (
    // current configuration
    input logic [4:0] stage0_mux_config [35:0],
    input logic [3:0] stage0_clb_config [11:0],
    
    input logic [3:0] stage1_mux_config [47:0],
    input logic [3:0] stage1_clb_config [15:0],

    input logic [3:0] stage2_mux_config [63:0],
    input logic [3:0] stage2_3clb_config [7:0],
    input logic [3:0] stage2_2clb_config [27:8],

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
    stage0_muxes stage0_mux_arr (
        .config_in(stage0_mux_config),
        .in({gpio_level, events, resource_status, state, flags}),
        .out(stage0_mux_out)
    );

    logic [11:0] stage1_mux_in;
    clb_3in stage0_clbs [11:0] (
        .config_in(stage0_clb_config),
        .in(stage0_mux_out),
        .out(stage1_mux_in)
    );

    logic [47:0] stage1_mux_out;
    stage1_muxes stage1_mux_arr (
        .config_in(stage1_mux_config),
        .in(stage1_mux_in),
        .out(stage1_mux_out)
    );

    logic [15:0] stage2_mux_in;
    clb_3in stage1_clbs [15:0] (
        .config_in(stage1_clb_config),
        .in(stage1_mux_out),
        .out(stage2_mux_in)
    );

    logic [63:0] stage2_mux_out;
    stage2_muxes stage2_mux_arr (
        .config_in(stage2_mux_config),
        .in(stage2_mux_in),
        .out(stage2_mux_out)
    );

    clb_3in stage2_3clbs [7:0] (
        .config_in(stage2_3clb_config),
        .in(stage2_mux_out[23:0]),
        .out({next_state, next_flags})
    );

    clb_2in stage2_2clbs [27:8] (
        .config_in(stage2_2clb_config),
        .in(stage2_mux_out[63:24]),
        .out({out_data, out_update, resource_cmd})
    );

endmodule