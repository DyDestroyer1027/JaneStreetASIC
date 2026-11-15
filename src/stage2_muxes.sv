module stage2_muxes (
    input logic [3:0] config_in [63:0],
    input logic [15:0] in,
    output logic [63:0] out
);
    always_comb begin
        for (int i=0; i<64; i=i+1) begin
            out[i] = in[config_in[i]];
        end
    end
endmodule