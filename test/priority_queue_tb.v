`timescale 1ns/1ps

module priority_queue_tb;
    reg [7:0] ui_in;
    wire [7:0] uo_out;
    reg [7:0] uio_in;
    wire [7:0] uio_out;
    wire [7:0] uio_oe;
    reg ena;
    reg clk;
    reg rst_n;

    tt_um_priority_queue dut (
        .ui_in(ui_in),
        .uo_out(uo_out),
        .uio_in(uio_in),
        .uio_out(uio_out),
        .uio_oe(uio_oe),
        .ena(ena),
        .clk(clk),
        .rst_n(rst_n)
    );

    always #5 clk = ~clk;

    task issue;
        input [7:0] command;
        begin
            @(negedge clk);
            ui_in = command;
            @(posedge clk);
            #1;
            ui_in = 8'd0;
        end
    endtask

    task expect_output;
        input [7:0] expected;
        input [255:0] message;
        begin
            if (uo_out !== expected) begin
                $display("FAIL: %0s expected=%b got=%b", message, expected, uo_out);
                $fatal(1);
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        ui_in = 8'd0;
        uio_in = 8'd0;
        ena = 1'b1;
        rst_n = 1'b0;
        #2;
        rst_n = 1'b1;
        #1;
        expect_output(8'b10000000, "reset should produce empty queue");

        // Insert priorities 2, 4, and 6. Priority 6 must be at the head.
        issue(8'b10010001); // push priority 2, data 1
        issue(8'b10100010); // push priority 4, data 2
        issue(8'b10110011); // push priority 6, data 3
        expect_output(8'b00110011, "highest priority entry should be visible");

        issue(8'b01000000); // pop priority 6
        expect_output(8'b00100010, "next highest priority should become head");

        issue(8'b01000000); // pop priority 4
        expect_output(8'b00010001, "remaining entry should become head");

        issue(8'b01000000); // pop last entry
        expect_output(8'b10000000, "queue should be empty after final pop");

        // Empty pop is ignored.
        issue(8'b01000000);
        expect_output(8'b10000000, "pop on empty queue should be ignored");

        // Fill all four slots, then pop and push in one cycle while full.
        issue(8'b10000001);
        issue(8'b10001010);
        issue(8'b10010100);
        issue(8'b10100111);
        expect_output(8'b01100111, "queue should report full and show max");

        issue(8'b10111000); // push priority 7 while full
        expect_output(8'b01100111, "push on full queue should be ignored");

        issue(8'b11111000); // simultaneous pop and push priority 7, data 0
        expect_output(8'b01111000, "full simultaneous pop and push should accept new max");

        // Disabled design must retain its state despite command pins changing.
        ena = 1'b0;
        issue(8'b01000000);
        expect_output(8'b01111000, "disabled design should hold queue state");

        $display("PASS: priority queue tests completed");
        $finish;
    end
endmodule
