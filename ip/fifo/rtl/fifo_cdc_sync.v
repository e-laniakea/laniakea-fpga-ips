`timescale 1ns/1ps
// =============================================================================
// Module : fifo_cdc_sync
// Purpose: Parameterizable multi-stage flip-flop synchronizer for Gray-coded
//          FIFO pointers crossing between asynchronous clock domains.
//          Annotated with ASYNC_REG and SHREG_EXTRACT="NO" so synthesis keeps
//          all stages as adjacent flip-flops (never inferred as SRLs).
//          SYNC_RESET=1 uses synchronous reset (FDRE) to eliminate RDC and
//          Vivado REQP-1839 when paired with synchronous-assert reset bridges.
// Compatible: Verilog-2001 / Vivado / ModelSim / Icarus Verilog
// =============================================================================
module fifo_cdc_sync #(
    parameter integer WIDTH      = 5,
    parameter integer STAGES     = 2,  // >= 2
    parameter integer SYNC_RESET = 0
) (
    input  wire             clk,
    input  wire             rst_n, // Active-low reset (sync when SYNC_RESET=1)
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout
);
    (* ASYNC_REG = "TRUE", SHREG_EXTRACT = "NO" *)
    reg [WIDTH-1:0] sync_pipe [0:STAGES-1];

    integer i;
    initial begin
        for (i = 0; i < STAGES; i = i + 1)
            sync_pipe[i] = {WIDTH{1'b0}};
    end

    generate
        if (SYNC_RESET != 0) begin : G_SRST
            always @(posedge clk) begin
                if (!rst_n) begin
                    for (i = 0; i < STAGES; i = i + 1)
                        sync_pipe[i] <= {WIDTH{1'b0}};
                end else begin
                    sync_pipe[0] <= din;
                    for (i = 1; i < STAGES; i = i + 1)
                        sync_pipe[i] <= sync_pipe[i-1];
                end
            end
        end else begin : G_ARST
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin
                    for (i = 0; i < STAGES; i = i + 1)
                        sync_pipe[i] <= {WIDTH{1'b0}};
                end else begin
                    sync_pipe[0] <= din;
                    for (i = 1; i < STAGES; i = i + 1)
                        sync_pipe[i] <= sync_pipe[i-1];
                end
            end
        end
    endgenerate

    assign dout = sync_pipe[STAGES-1];

endmodule
