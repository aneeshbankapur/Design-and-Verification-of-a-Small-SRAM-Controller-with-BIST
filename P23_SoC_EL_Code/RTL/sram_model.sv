
`timescale 1ns/1ps

module sram_model #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 8,
    parameter DEPTH      = 256,

    // Fault injection controls
    parameter FAULT_ENABLE = 1,
    parameter FAULT_ADDR   = 2,
    parameter FAULT_BIT    = 3,
    parameter FAULT_VALUE  = 0,
  
    parameter TRANSITION_FAULT_ENABLE = 0,
    parameter TRANSITION_FAULT_TYPE   = 1,
  
    parameter ADDRESS_FAULT_ENABLE = 0,
	parameter ALIAS_ADDR = 3,
  
    parameter ADDR_STUCK_FAULT_ENABLE = 0,
    parameter ADDR_STUCK_BIT = 0,
    parameter ADDR_STUCK_VALUE = 1,
  
  	parameter COUPLING_FAULT_ENABLE = 0,
    parameter AGGRESSOR_ADDR = 1,
    parameter VICTIM_ADDR = 2
  
)(
    input  logic                  clk,
    input  logic                  rst_n,

    input  logic                  cs,
    input  logic                  we,
    input  logic                  oe,

    input  logic [ADDR_WIDTH-1:0] addr,
    input  logic [DATA_WIDTH-1:0] din,

    output logic [DATA_WIDTH-1:0] dout,
    output logic                  rd_valid
);

    // Memory array
    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];

    // Data actually written into memory
    logic [DATA_WIDTH-1:0] write_data;
  
  	logic [ADDR_WIDTH-1:0] effective_addr;

  
    always_comb begin

        write_data = din;
        effective_addr = addr;

        // Existing stuck-at fault
        if (FAULT_ENABLE && (addr == FAULT_ADDR)) begin
            write_data[FAULT_BIT] = FAULT_VALUE;
        end

        // Transition fault
        if (TRANSITION_FAULT_ENABLE &&
            (addr == FAULT_ADDR)) begin

            if (TRANSITION_FAULT_TYPE == 0) begin
                // Slow-to-rise: block 0 -> 1
                if (mem[addr][FAULT_BIT] == 1'b0 &&
                    din[FAULT_BIT] == 1'b1)
                    write_data[FAULT_BIT] = 1'b0;
            end

            else begin
                // Slow-to-fall: block 1 -> 0
                if (mem[addr][FAULT_BIT] == 1'b1 &&
                    din[FAULT_BIT] == 1'b0)
                    write_data[FAULT_BIT] = 1'b1;
            end

        end
        
            // Address aliasing fault
        if (ADDRESS_FAULT_ENABLE && (addr == FAULT_ADDR))
            effective_addr = ALIAS_ADDR;

        // Address line stuck-at fault
        if (ADDR_STUCK_FAULT_ENABLE)
            effective_addr[ADDR_STUCK_BIT] = ADDR_STUCK_VALUE;

    end

  
  
    // Synchronous memory read/write
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            dout     <= '0;
            rd_valid <= 1'b0;
        end

        else begin

            rd_valid <= 1'b0;

            if (cs) begin

                // Write operation
                if (we) begin
                    mem[effective_addr] <= write_data;

                    // Coupling fault: aggressor operation corrupts victim
                    if (COUPLING_FAULT_ENABLE &&
                        (effective_addr == AGGRESSOR_ADDR) &&
                      (write_data == {DATA_WIDTH{1'b1}})) begin
//                       $display("COUPLING FAULT TRIGGERED: time=%0t,                                                aggressor=%0d, victim=%0d", $time,                                                     AGGRESSOR_ADDR, VICTIM_ADDR);

//                       $display("Victim BEFORE corruption = %h",                                                           mem[VICTIM_ADDR]);

                      mem[VICTIM_ADDR] <= '1;
                    end
                end

                // Read operation
                else if (oe) begin
                    dout     <= mem[effective_addr];
                    rd_valid <= 1'b1;
                end

            end
        end
    end

endmodule
