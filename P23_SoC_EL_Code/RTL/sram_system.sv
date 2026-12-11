`timescale 1ns/1ps

`include "sram_controller.sv"
`include "sram_model.sv"

module sram_system #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 8,
    parameter DEPTH = 256
)(
    input logic clk,
    input logic rst_n,

    input logic req_valid,
    input logic req_write,
    input logic [ADDR_WIDTH-1:0] req_addr,
    input logic [DATA_WIDTH-1:0] req_wdata,

    output logic ready,
    output logic rsp_valid,
    output logic [DATA_WIDTH-1:0] rsp_rdata
);

    logic mem_cs, mem_we, mem_oe;
    logic [ADDR_WIDTH-1:0] mem_addr;
    logic [DATA_WIDTH-1:0] mem_din, mem_dout;
    logic mem_rd_valid;

    sram_controller #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) CTRL (
        .clk(clk),
        .rst_n(rst_n),

        .req_valid(req_valid),
        .req_write(req_write),
        .req_addr(req_addr),
        .req_wdata(req_wdata),

        .ready(ready),
        .rsp_valid(rsp_valid),
        .rsp_rdata(rsp_rdata),

        .mem_cs(mem_cs),
        .mem_we(mem_we),
        .mem_oe(mem_oe),
        .mem_addr(mem_addr),
        .mem_din(mem_din),

        .mem_dout(mem_dout),
        .mem_rd_valid(mem_rd_valid)
    );

    sram_model #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) SRAM (
        .clk(clk),
        .rst_n(rst_n),

        .cs(mem_cs),
        .we(mem_we),
        .oe(mem_oe),

        .addr(mem_addr),
        .din(mem_din),

        .dout(mem_dout),
        .rd_valid(mem_rd_valid)
    );

endmodule