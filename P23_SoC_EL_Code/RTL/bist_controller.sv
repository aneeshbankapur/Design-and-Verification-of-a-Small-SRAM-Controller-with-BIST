
`timescale 1ns/1ps

module march_fsm #(
    parameter ADDR_WIDTH = 8,
    parameter DATA_WIDTH = 8
)(
    input  logic clk,
    input  logic rst_n,

    // BIST control
    input  logic bist_start,

    // SRAM controller handshake
    input  logic req_ready,
    input  logic rsp_valid,

    // Address generator interface
    input  logic addr_last,
    output logic addr_start,
    output logic addr_up,
    output logic addr_advance,

    // SRAM request interface
    output logic req_valid,
    output logic req_write,
    output logic pattern_sel,

    // Comparator interface
    output logic compare_en,

    // Status
    output logic busy,
    output logic bist_done,

    // Debug: current March element (M0 to M5)
    output logic [2:0] march_element
);

    // --------------------------------
    // FSM states
    // --------------------------------

    typedef enum logic [3:0] {
        IDLE,
        INIT_ELEMENT,
        ISSUE_REQUEST,
        WAIT_RESPONSE,
        CHECK_RESULT,
        NEXT_OPERATION,
        ADVANCE_ADDRESS,
        DONE
    } state_t;

    state_t state, next_state;

    // Current operation within an element:
    // 0 = first operation
    // 1 = second operation

    logic op_index;

    // --------------------------------
    // Determine operations per element
    // --------------------------------

    function automatic logic has_second_operation(
        input logic [2:0] element
    );
        case (element)
            3'd0: has_second_operation = 1'b0; // M0: W0
            3'd1: has_second_operation = 1'b1; // M1: R0,W1
            3'd2: has_second_operation = 1'b1; // M2: R1,W0
            3'd3: has_second_operation = 1'b1; // M3: R0,W1
            3'd4: has_second_operation = 1'b1; // M4: R1,W0
            3'd5: has_second_operation = 1'b0; // M5: R0
            default: has_second_operation = 1'b0;
        endcase
    endfunction

    // --------------------------------
    // Operation decoding
    // --------------------------------

    always_comb begin

        req_write  = 1'b0;
        pattern_sel = 1'b0;
        addr_up    = 1'b1;

        case (march_element)

            // M0: ascending W0
            3'd0: begin
                req_write   = 1'b1;
                pattern_sel = 1'b0;
                addr_up     = 1'b1;
            end

            // M1: ascending R0, W1
            3'd1: begin
                req_write   = op_index;
                pattern_sel = op_index;
                addr_up     = 1'b1;
            end

            // M2: ascending R1, W0
            3'd2: begin
                req_write   = op_index;
                pattern_sel = ~op_index;
                addr_up     = 1'b1;
            end

            // M3: descending R0, W1
            3'd3: begin
                req_write   = op_index;
                pattern_sel = op_index;
                addr_up     = 1'b0;
            end

            // M4: descending R1, W0
            3'd4: begin
                req_write   = op_index;
                pattern_sel = ~op_index;
                addr_up     = 1'b0;
            end

            // M5: ascending R0
            3'd5: begin
                req_write   = 1'b0;
                pattern_sel = 1'b0;
                addr_up     = 1'b1;
            end

            default: begin
                req_write   = 1'b0;
                pattern_sel = 1'b0;
                addr_up     = 1'b1;
            end

        endcase
    end

    // --------------------------------
    // Output decoding
    // --------------------------------

    always_comb begin

        addr_start   = (state == INIT_ELEMENT);
        addr_advance = (state == ADVANCE_ADDRESS);

        req_valid = (state == ISSUE_REQUEST);

        compare_en = (state == CHECK_RESULT) &&
                     (req_write == 1'b0);

        busy = (state != IDLE) && (state != DONE);
        bist_done = (state == DONE);

    end

    // --------------------------------
    // Sequential FSM
    // --------------------------------

    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            state         <= IDLE;
            march_element <= 3'd0;
            op_index      <= 1'b0;
        end

        else begin

            case (state)

                IDLE: begin
                    if (bist_start) begin
                        march_element <= 3'd0;
                        op_index      <= 1'b0;
                        state         <= INIT_ELEMENT;
                    end
                end

                INIT_ELEMENT: begin
                    op_index <= 1'b0;
                    state    <= ISSUE_REQUEST;
                end

                ISSUE_REQUEST: begin
                    // Request is accepted only when
                    // the controller is ready.
                    if (req_ready)
                        state <= WAIT_RESPONSE;
                end

                WAIT_RESPONSE: begin
                    if (rsp_valid) begin
                        if (!req_write)
                            state <= CHECK_RESULT;
                        else
                            state <= NEXT_OPERATION;
                    end
                end

                CHECK_RESULT: begin
                    // Comparator checks during this state.
                    state <= NEXT_OPERATION;
                end

                NEXT_OPERATION: begin

                    // Does this element have a second
                    // operation at the same address?
                    if (has_second_operation(march_element)
                        && (op_index == 1'b0)) begin

                        op_index <= 1'b1;
                        state    <= ISSUE_REQUEST;

                    end

                    // All operations at this address
                    // have finished.
                    else if (addr_last) begin

                        op_index <= 1'b0;

                        if (march_element == 3'd5)
                            state <= DONE;
                        else begin
                            march_element <= march_element + 1'b1;
                            state <= INIT_ELEMENT;
                        end

                    end

                    else begin
                        state <= ADVANCE_ADDRESS;
                    end

                end

                ADVANCE_ADDRESS: begin
                    op_index <= 1'b0;
                    state    <= ISSUE_REQUEST;
                end
              
                DONE: begin
                    // Return to idle after completion.
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule



module address_generator #(
    parameter ADDR_WIDTH = 8,
    parameter DEPTH = 256
)(
    input logic clk,
    input logic rst_n,

    input logic start,
    input logic up,
    input logic advance,

    output logic [ADDR_WIDTH-1:0] addr,
    output logic last
);

    // Remember the selected direction
    logic direction_up;

    // Address generation
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin
            addr         <= '0;
            direction_up <= 1'b1;
        end

        else if (start) begin

            direction_up <= up;

            if (up)
                addr <= '0;
            else
                addr <= DEPTH - 1;

        end

        else if (advance && !last) begin

            if (direction_up)
                addr <= addr + 1'b1;
            else
                addr <= addr - 1'b1;

        end

    end

    // Detect final address
    always_comb begin

        if (direction_up)
            last = (addr == DEPTH - 1);
        else
            last = (addr == 0);

    end

endmodule

module data_generator #(
    parameter DATA_WIDTH = 8
)(
    input  logic pattern_sel,

    output logic [DATA_WIDTH-1:0] data_value
);

    always_comb begin

        if (pattern_sel == 1'b0)
            data_value = {DATA_WIDTH{1'b0}};

        else
            data_value = {DATA_WIDTH{1'b1}};

    end

endmodule


module comparator #(
    parameter DATA_WIDTH = 8,
    parameter ADDR_WIDTH = 8
)(
    input logic clk,
    input logic rst_n,
    input logic clear,

    input logic compare_en,

    input logic [DATA_WIDTH-1:0] expected_data,
    input logic [DATA_WIDTH-1:0] actual_data,

    input logic [ADDR_WIDTH-1:0] current_addr,

    output logic mismatch,
    output logic bist_fail,

    output logic [ADDR_WIDTH-1:0] fail_addr
);

    // Combinational mismatch detection
    always_comb begin

        mismatch = compare_en &&
                   (expected_data != actual_data);

    end

    // Sticky failure recording
    always_ff @(posedge clk or negedge rst_n) begin

        if (!rst_n) begin

            bist_fail <= 1'b0;
            fail_addr <= '0;

        end

        else if (clear) begin

            bist_fail <= 1'b0;
            fail_addr <= '0;

        end

        else if (mismatch && !bist_fail) begin

            bist_fail <= 1'b1;
            fail_addr <= current_addr;
            
//           $display("MISMATCH: time=%0t, address=%0d, expected=%h,                                              actual=%h",
//          $time, current_addr, expected_data, actual_data);

        end

    end

endmodule
