
`timescale 1ns/1ps

module testbench;

    parameter ADDR_WIDTH = 8;
    parameter DATA_WIDTH = 8;
    parameter DEPTH = 4;

    // Test configuration
    // 0 = Fault-free test
    // 1 = Fault-injection test
    parameter EXPECT_FAULT = 1;
    parameter EXPECT_FAIL_ADDR = 2;

    logic clk;
    logic rst_n;

    // CPU interface
    logic cpu_req_valid;
    logic cpu_req_write;
    logic [ADDR_WIDTH-1:0] cpu_req_addr;
    logic [DATA_WIDTH-1:0] cpu_req_wdata;

    logic cpu_ready;
    logic cpu_rsp_valid;
    logic [DATA_WIDTH-1:0] cpu_rsp_rdata;

    // BIST interface
    logic bist_start;
    logic bist_busy;
    logic bist_done;
    logic bist_fail;
    logic [ADDR_WIDTH-1:0] fail_addr;

    integer operation_count;
    integer pass_count;
    integer fail_count;

    // DUT
    sram_bist_top #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH),
        .DEPTH(DEPTH)
    ) DUT (
        .clk(clk),
        .rst_n(rst_n),

        .cpu_req_valid(cpu_req_valid),
        .cpu_req_write(cpu_req_write),
        .cpu_req_addr(cpu_req_addr),
        .cpu_req_wdata(cpu_req_wdata),

        .cpu_ready(cpu_ready),
        .cpu_rsp_valid(cpu_rsp_valid),
        .cpu_rsp_rdata(cpu_rsp_rdata),

        .bist_start(bist_start),
        .bist_busy(bist_busy),
        .bist_done(bist_done),
        .bist_fail(bist_fail),
        .fail_addr(fail_addr)
    );

    // Clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Count BIST transactions
    always @(posedge clk) begin
        if (rst_n && DUT.bist_req_valid &&
            DUT.bist_req_ready) begin
            operation_count = operation_count + 1;
        end
    end

    // Main test
    initial begin

        rst_n = 0;
        bist_start = 0;

        cpu_req_valid = 0;
        cpu_req_write = 0;
        cpu_req_addr = 0;
        cpu_req_wdata = 0;

        operation_count = 0;
        pass_count = 0;
        fail_count = 0;

        $dumpfile("dump.vcd");
        $dumpvars(0, testbench);

        // Reset
        repeat (3) @(negedge clk);
        rst_n = 1;

        // Start BIST
        @(negedge clk);
        bist_start = 1;

        @(negedge clk);
        bist_start = 0;

        $display("");
        $display("========== BIST STARTED ==========");
        $display("Expected fault: %0d", EXPECT_FAULT);

        // Wait for BIST completion
        wait (bist_done == 1'b1);
        #1;

        $display("");
        $display("========== FULL SYSTEM TEST ==========");

        // Check 1: Operation count
        if (operation_count == (10 * DEPTH)) begin
            pass_count = pass_count + 1;
            $display("PASS: All %0d operations completed",
                     operation_count);
        end
        else begin
            fail_count = fail_count + 1;
            $display("FAIL: Expected %0d operations, got %0d",
                     10 * DEPTH, operation_count);
        end

        // Check 2: Fault detection result
        if (EXPECT_FAULT == 0) begin

            if (bist_fail === 1'b0) begin
                pass_count = pass_count + 1;
                $display("PASS: No memory mismatch detected");
            end
            else begin
                fail_count = fail_count + 1;
                $display("FAIL: Unexpected fault at address %0d",
                         fail_addr);
            end

        end
        else begin

            if (bist_fail === 1'b1) begin
                if (fail_addr == EXPECT_FAIL_ADDR) begin
                    pass_count = pass_count + 1;
                    $display("PASS: Injected fault detected at address %0d",
                             fail_addr);
                end
                else begin
                    fail_count = fail_count + 1;
                    $display("FAIL: Fault detected at incorrect address %0d",
                             fail_addr);
                end
            end
            else begin
                fail_count = fail_count + 1;
                $display("FAIL: Injected fault was not detected");
            end

        end

        // Check 3: BIST completion
        if (bist_done === 1'b1) begin
            pass_count = pass_count + 1;
            $display("PASS: BIST completed");
        end
        else begin
            fail_count = fail_count + 1;
            $display("FAIL: BIST did not complete");
        end

        // Summary
        $display("");
        $display("========== TEST SUMMARY ==========");
        $display("PASS COUNT = %0d", pass_count);
        $display("FAIL COUNT = %0d", fail_count);

        if (fail_count == 0)
            $display("OVERALL RESULT: PASS");
        else
            $display("OVERALL RESULT: FAIL");

        $display("==================================");

        $finish;
    end

    // Timeout
    initial begin
        #1000000;
        $display("ERROR: BIST simulation timeout!");
        $finish;
    end

endmodule
