module clb_3in (
    input logic clk,
    input logic rst_n,

    // current context
    input logic context_sel,

    // serial configuration
    input logic config_in,
    output logic config_out,
    
    // clb inputs
    input logic [2:0] in,

    // clb output
    output logic out
);
    // internal inputs/outputs    
    logic y;
    logic a;
    logic b;
    logic c;

    // stored configuration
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


    always_comb begin
        y = 0;
        case (config_curr[2:0])
            3'b000:
                y = a;
            3'b001:
                y = a&b&c;
            3'b010:
                y = a|b|c;
            3'b011:
                y = a^b^c;
            3'b100:
                y = a?b:c;
            3'b101:
                y = (a&b)|c;
            3'b110:
                y = (a|b)&c;
            3'b111:
                y = a & ~b;
        endcase
    end
    
    assign a = in[0];
    assign b = in[1];
    assign c = in[2];
    assign out = config_curr[3] ? ~y : y;
    
    assign config_curr = context_sel ? config_b : config_a;
    assign config_out = config_a[0];
endmodule