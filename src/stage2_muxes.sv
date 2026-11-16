module stage2_muxes (
    input logic clk,
    input logic rst_n,

    // current context
    input logic context_sel,

    // serial configuration
    input logic config_in,
    output logic config_out,

    // mux io
    input logic [15:0] in,
    output logic [63:0] out
);

    logic [3:0] config_a [63:0];
    logic [3:0] config_b [63:0];
    logic [3:0] config_curr [63:0];

    always @(posedge clk) begin
        if (~rst_n) begin
            for (int i=63; i>=0; i--) begin
                for (int j=2; j>=0; j--) begin
                    config_a[i][j] <= config_a[i][j+1];
                    config_b[i][j] <= config_b[i][j+1];
                end

                if (i<63) begin
                    config_b[i][3] <= config_a[i+1][0];
                end
                config_a[i][3] <= config_b[i][0];
            end

            config_b[63][3] <= config_in;
        end
    end


    always_comb begin
        for (int i=0; i<64; i=i+1) begin
            out[i] = in[config_curr[i]];
        end
    end

    assign config_out = config_a[0][0];
    assign config_curr = context_sel ? config_b : config_a;
endmodule