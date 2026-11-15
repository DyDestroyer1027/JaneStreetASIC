module stage0_muxes (
    input logic [4:0] config_in [35:0],
    input logic [23:0] in,
    output logic [35:0] out
);
    always_comb begin
        for (int i=0; i<36; i=i+1) begin
            if (config_in[i] < 24) begin
                out[i] = in[config_in[i]];
            end else begin
                out[i] = 0;
            end
        end
    end
endmodule