`timescale 1ns/1ps

`include "sram_system.sv"
`include "bist_controller.sv"
`include "cpu_bist_mux.sv"


module sram_bist_top  #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 256
)(
    input logic clk,
    input logic rst_n,

    // CPU interface
    input logic cpu_req_valid,
    input logic cpu_req_write,
    input logic [ADDR_WIDTH-1:0] cpu_req_addr,
    input logic [DATA_WIDTH-1:0] cpu_req_wdata,

    output logic cpu_ready,
    output logic cpu_rsp_valid,
    output logic [DATA_WIDTH-1:0] cpu_rsp_rdata,

    // BIST control
    input logic bist_start,
    output logic bist_busy,
    output logic bist_done,
    output logic bist_fail,
    output logic [ADDR_WIDTH-1:0] fail_addr
);

    // =================================================
    // 1. INTERNAL SIGNALS
    // =================================================

    // BIST request signals
    logic bist_req_valid;
    logic bist_req_write;
    logic [ADDR_WIDTH-1:0] bist_req_addr;
    logic [DATA_WIDTH-1:0] bist_req_wdata;

    logic bist_req_ready;
    logic bist_rsp_valid;
    logic [DATA_WIDTH-1:0] bist_rsp_rdata;

    // MUX to SRAM system signals
    logic mem_req_valid;
    logic mem_req_write;
    logic [ADDR_WIDTH-1:0] mem_req_addr;
    logic [DATA_WIDTH-1:0] mem_req_wdata;

    logic mem_ready;
    logic mem_rsp_valid;
    logic [DATA_WIDTH-1:0] mem_rsp_rdata;

    // BIST address generator
    logic addr_start;
    logic addr_up;
    logic addr_advance;
    logic addr_last;
    logic [ADDR_WIDTH-1:0] bist_addr;

    // BIST data generator
    logic pattern_sel;
    logic [DATA_WIDTH-1:0] bist_data;

    // BIST comparator
    logic compare_en;
    logic mismatch;

    // March FSM debug
    logic [2:0] march_element;

    // =================================================
    // 2. BIST CONTROLLER SUBMODULES
    // =================================================

    march_fsm #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) MARCH_FSM (
        .clk(clk),
        .rst_n(rst_n),

        .bist_start(bist_start),

        .req_ready(bist_req_ready),
        .rsp_valid(bist_rsp_valid),

        .addr_last(addr_last),
        .addr_start(addr_start),
        .addr_up(addr_up),
        .addr_advance(addr_advance),

        .req_valid(bist_req_valid),
        .req_write(bist_req_write),
        .pattern_sel(pattern_sel),

        .compare_en(compare_en),

        .busy(bist_busy),
        .bist_done(bist_done),
        .march_element(march_element)
    );

    address_generator #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DEPTH(DEPTH)
    ) ADDRESS_GEN (
        .clk(clk),
        .rst_n(rst_n),

        .start(addr_start),
        .up(addr_up),
        .advance(addr_advance),

        .addr(bist_addr),
        .last(addr_last)
    );

    data_generator #(
        .DATA_WIDTH(DATA_WIDTH)
    ) DATA_GEN (
        .pattern_sel(pattern_sel),
        .data_value(bist_data)
    );

    comparator #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) COMPARATOR (
        .clk(clk),
        .rst_n(rst_n),
        .clear(1'b0),

        .compare_en(compare_en),
        .expected_data(bist_data),
        .actual_data(bist_rsp_rdata),

        .current_addr(bist_addr),

        .mismatch(mismatch),
        .bist_fail(bist_fail),
        .fail_addr(fail_addr)
    );

    // =================================================
    // 3. BIST REQUEST CONNECTIONS
    // =================================================

    assign bist_req_addr  = bist_addr;
    assign bist_req_wdata = bist_data;

    // =================================================
    // 4. CPU / BIST MUX
    // =================================================

    // BIST owns SRAM during the BIST operation.
    // CPU owns SRAM otherwise.
    logic bist_mode;

    assign bist_mode = bist_busy || bist_start;

    cpu_bist_mux #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) CPU_BIST_MUX (
        .bist_mode(bist_mode),

        // CPU side
        .cpu_req_valid(cpu_req_valid),
        .cpu_req_write(cpu_req_write),
        .cpu_req_addr(cpu_req_addr),
        .cpu_req_wdata(cpu_req_wdata),

        .cpu_req_ready(cpu_ready),
        .cpu_rsp_valid(cpu_rsp_valid),
        .cpu_rsp_rdata(cpu_rsp_rdata),

        // BIST side
        .bist_req_valid(bist_req_valid),
        .bist_req_write(bist_req_write),
        .bist_req_addr(bist_req_addr),
        .bist_req_wdata(bist_req_wdata),

        .bist_req_ready(bist_req_ready),
        .bist_rsp_valid(bist_rsp_valid),
        .bist_rsp_rdata(bist_rsp_rdata),

        // SRAM system side
        .mem_req_valid(mem_req_valid),
        .mem_req_write(mem_req_write),
        .mem_req_addr(mem_req_addr),
        .mem_req_wdata(mem_req_wdata),

        .mem_req_ready(mem_ready),
        .mem_rsp_valid(mem_rsp_valid),
        .mem_rsp_rdata(mem_rsp_rdata)
    );

    // =================================================
    // 5. SRAM SYSTEM
    // =================================================

    sram_system #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) SRAM_SYSTEM (
        .clk(clk),
        .rst_n(rst_n),

        .req_valid(mem_req_valid),
        .req_write(mem_req_write),
        .req_addr(mem_req_addr),
        .req_wdata(mem_req_wdata),

        .ready(mem_ready),
        .rsp_valid(mem_rsp_valid),
        .rsp_rdata(mem_rsp_rdata)
    );

endmodule
