`timescale 1ns/1ps
// =============================================================================
// Module : fifo_rst_sync
// Purpose: Reset synchronizer supporting two modes:
//            SYNC_ASSERT=1 (default, RDC-safe & Vivado BRAM REQP-1839 clean):
//              1) Async-assert pulse catcher (rst_pipe[CATCH_STAGES-1:0]) captures
//                 even sub-cycle active-low pulses on async_rst_n and holds its
//                 output low across >= CATCH_STAGES rising clock edges.
//              2) Pure synchronous-only ASYNC_REG synchronizer (sync_pipe, no
//                 async CLR/PRE) synchronizes BOTH assertion and deassertion of
//                 sync_rst_n / rst_busy strictly to posedge clk.
//            SYNC_ASSERT=0 (legacy):
//              Async-assert, sync-deassert reset synchronizer (SNUG 2002).
// Compatible: Verilog-2001 / Vivado / ModelSim / Icarus Verilog
// =============================================================================
module fifo_rst_sync #(
    parameter integer STAGES       = 2,   // >= 2
    parameter integer SYNC_ASSERT  = 1,   // 1: sync assert+deassert, 0: async assert
    parameter integer CATCH_STAGES = 2    // >= 2 (async pulse-stretch length)
) (
    input  wire clk,
    input  wire async_rst_n,       // Active-low asynchronous reset input
    output wire sync_rst_n,        // Active-low synchronized reset
    output wire rst_busy,          // Active-high reset-in-progress indicator
    output wire catch_rst_n        // Stretched pulse-catcher tail (for async peer align)
);
    localparam integer RST_PIPE_W = (SYNC_ASSERT != 0) ? CATCH_STAGES : STAGES;

    (* ASYNC_REG = "TRUE", SHREG_EXTRACT = "NO" *)
    reg [RST_PIPE_W-1:0] rst_pipe = {RST_PIPE_W{1'b0}};

    always @(posedge clk or negedge async_rst_n) begin
        if (!async_rst_n)
            rst_pipe <= {RST_PIPE_W{1'b0}};
        else
            rst_pipe <= {rst_pipe[RST_PIPE_W-2:0], 1'b1};
    end

    assign catch_rst_n = rst_pipe[RST_PIPE_W-1];

    generate
        if (SYNC_ASSERT != 0) begin : G_SYNC_ASSERT
            (* ASYNC_REG = "TRUE", SHREG_EXTRACT = "NO" *)
            reg [STAGES-1:0] sync_pipe = {STAGES{1'b0}};

            always @(posedge clk) begin
                sync_pipe <= {sync_pipe[STAGES-2:0], rst_pipe[1]};
            end

            assign sync_rst_n = sync_pipe[STAGES-1];
            assign rst_busy   = ~sync_pipe[STAGES-1];
        end else begin : G_ASYNC_ASSERT
            assign sync_rst_n = rst_pipe[RST_PIPE_W-1];
            assign rst_busy   = ~rst_pipe[RST_PIPE_W-1];
        end
    endgenerate

endmodule
