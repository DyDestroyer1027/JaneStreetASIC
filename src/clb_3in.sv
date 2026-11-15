module clb_3in (
    // configuration
    input logic [3:0] config_in,

    // clb inputs
    input logic [2:0] in,

    // clb output
    output logic out
);
    logic y;
    logic a;
    logic b;
    logic c;

    always_comb begin
        y = 0;
        case (config_in[2:0])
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
    assign out = config_in[3] ? ~y : y;
endmodule