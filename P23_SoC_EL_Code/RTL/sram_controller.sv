`timescale 1ns/1ps

module sram_controller #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 8
)(
    input logic clk,
    input logic rst_n,

    // Requester interface
    input logic req_valid,
    input logic req_write,
    input logic [ADDR_WIDTH-1:0] req_addr,
    input logic [DATA_WIDTH-1:0] req_wdata,

    output logic ready,
    output logic rsp_valid,
    output logic [DATA_WIDTH-1:0] rsp_rdata,

    // SRAM interface
    output logic mem_cs,
    output logic mem_we,
    output logic mem_oe,
    output logic [ADDR_WIDTH-1:0] mem_addr,
    output logic [DATA_WIDTH-1:0] mem_din,

    input logic [DATA_WIDTH-1:0] mem_dout,
    input logic mem_rd_valid
);

    // FSM state declaration
    typedef enum logic [2:0] {
        IDLE,
        WRITE,
        READ,
        WAIT,
        CAPTURE,
        DONE
    } state_t;

    state_t state, next_state;

    // Internal transaction registers
    logic [ADDR_WIDTH-1:0] addr_reg;
    logic [DATA_WIDTH-1:0] wdata_reg;
    logic write_reg;

    // State register
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Request capture
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            addr_reg  <= '0;
            wdata_reg <= '0;
            write_reg <= 1'b0;
        end
        else if (state == IDLE && req_valid) begin
            addr_reg  <= req_addr;
            wdata_reg <= req_wdata;
            write_reg <= req_write;
        end
    end

    // Next-state logic
    always_comb begin

        next_state = state;

        case (state)

            IDLE: begin
                if (req_valid) begin
                    if (req_write)
                        next_state = WRITE;
                    else
                        next_state = READ;
                end
            end

            WRITE: begin
                next_state = DONE;
            end

            READ: begin
                next_state = WAIT;
            end

            WAIT: begin
                if (mem_rd_valid)
                    next_state = CAPTURE;
            end

            CAPTURE: begin
                next_state = DONE;
            end

            DONE: begin
                next_state = IDLE;
            end

            default: next_state = IDLE;

        endcase
    end

    // Output logic
    always_comb begin

        ready     = (state == IDLE);
        rsp_valid = (state == DONE);

        mem_cs   = 1'b0;
        mem_we   = 1'b0;
        mem_oe   = 1'b0;
        mem_addr = addr_reg;
        mem_din  = wdata_reg;

        case (state)

            WRITE: begin
                mem_cs = 1'b1;
                mem_we = 1'b1;
            end

            READ: begin
                mem_cs = 1'b1;
                mem_oe = 1'b1;
            end

            default: begin
                // No SRAM operation
            end

        endcase
    end

    // Read data capture
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rsp_rdata <= '0;
        else if (state == CAPTURE)
            rsp_rdata <= mem_dout;
    end

endmodule