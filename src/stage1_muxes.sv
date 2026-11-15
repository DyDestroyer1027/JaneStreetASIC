module stage1_muxes (
    input logic [3:0] config_in [47:0],
    input logic [11:0] in,
    output logic [47:0] out
);
    always_comb begin
        for (int i=0; i<48; i=i+1) begin
            if (config_in[i] < 12) begin
                out[i] = in[config_in[i]];
            end else begin
                out[i] = 0;
            end
        end
    end
endmodule