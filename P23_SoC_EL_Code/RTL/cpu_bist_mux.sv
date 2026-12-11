`timescale 1ns/1ps

module cpu_bist_mux #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 8
)(
    input logic bist_mode,

    // CPU request interface
    input logic cpu_req_valid,
    input logic cpu_req_write,
    input logic [ADDR_WIDTH-1:0] cpu_req_addr,
    input logic [DATA_WIDTH-1:0] cpu_req_wdata,

    output logic cpu_req_ready,
    output logic cpu_rsp_valid,
    output logic [DATA_WIDTH-1:0] cpu_rsp_rdata,

    // BIST request interface
    input logic bist_req_valid,
    input logic bist_req_write,
    input logic [ADDR_WIDTH-1:0] bist_req_addr,
    input logic [DATA_WIDTH-1:0] bist_req_wdata,

    output logic bist_req_ready,
    output logic bist_rsp_valid,
    output logic [DATA_WIDTH-1:0] bist_rsp_rdata,

    // SRAM Controller interface
    output logic mem_req_valid,
    output logic mem_req_write,
    output logic [ADDR_WIDTH-1:0] mem_req_addr,
    output logic [DATA_WIDTH-1:0] mem_req_wdata,

    input logic mem_req_ready,
    input logic mem_rsp_valid,
    input logic [DATA_WIDTH-1:0] mem_rsp_rdata
);

    // Select request path
    always_comb begin

        // Default values
        mem_req_valid = 1'b0;
        mem_req_write = 1'b0;
        mem_req_addr  = '0;
        mem_req_wdata = '0;

        cpu_req_ready  = 1'b0;
        bist_req_ready = 1'b0;

        cpu_rsp_valid  = 1'b0;
        bist_rsp_valid = 1'b0;

        cpu_rsp_rdata  = '0;
        bist_rsp_rdata = '0;

        if (bist_mode == 1'b1) begin

            // BIST owns the controller
            mem_req_valid = bist_req_valid;
            mem_req_write = bist_req_write;
            mem_req_addr  = bist_req_addr;
            mem_req_wdata = bist_req_wdata;

            bist_req_ready = mem_req_ready;
            bist_rsp_valid = mem_rsp_valid;
            bist_rsp_rdata = mem_rsp_rdata;

        end

        else begin

            // CPU owns the controller
            mem_req_valid = cpu_req_valid;
            mem_req_write = cpu_req_write;
            mem_req_addr  = cpu_req_addr;
            mem_req_wdata = cpu_req_wdata;

            cpu_req_ready = mem_req_ready;
            cpu_rsp_valid = mem_rsp_valid;
            cpu_rsp_rdata = mem_rsp_rdata;

        end

    end

endmodule
