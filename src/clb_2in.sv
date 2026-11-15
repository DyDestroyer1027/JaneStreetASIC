module clb_2in (
    // configuration
    input logic [3:0] config_in,

    // clb inputs
    input logic [1:0] in,

    // clb output
    output logic out
);
    assign out = config_in[in];    
endmodule