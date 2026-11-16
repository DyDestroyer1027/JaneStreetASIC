module clb_2in (
    input logic clk,
    input logic rst_n,

    // current context
    input logic context_sel,

    // serial configuration
    input logic config_in,
    output logic config_out,

    // clb inputs
    input logic [1:0] in,

    // clb output
    output logic out
);
    logic [3:0] config_a;
    logic [3:0] config_b;
    logic [3:0] config_curr;
    
    always @(posedge clk) begin
        if (~rst_n) begin
            for (int i=2; i>=0; i--) begin
                config_a[i] <= config_a[i+1];
                config_b[i] <= config_b[i+1];
            end
            config_b[3] <= config_in;
            config_a[3] <= config_b[0];
        end
    end
    
    assign config_curr = context_sel ? config_b : config_a;
    assign config_out = config_a[0];

    assign out = config_curr[in];    
endmodule