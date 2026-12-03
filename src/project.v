// Copyright (c) 2026
// SPDX-License-Identifier: Apache-2.0

`default_nettype none

// Four-entry max-priority queue for the Tiny Tapeout digital interface.
// A larger priority value is served first. Equal priorities are served in
// slot order, so this implementation does not promise FIFO ordering for ties.
module tt_um_priority_queue (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,
    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n
);

    localparam DEPTH = 4;

    // Command format on ui_in:
    //   [7]    push
    //   [6]    pop
    //   [5:3]  3-bit priority
    //   [2:0]  3-bit payload
    wire push = ui_in[7];
    wire pop  = ui_in[6];
    wire [2:0] push_priority = ui_in[5:3];
    wire [2:0] push_data = ui_in[2:0];

    reg [3:0] valid;
    reg [2:0] priorities [0:DEPTH-1];
    reg [2:0] payloads [0:DEPTH-1];

    reg [2:0] count;
    reg [3:0] valid_next;
    reg [2:0] priorities_next [0:DEPTH-1];
    reg [2:0] payloads_next [0:DEPTH-1];
    reg [2:0] count_next;

    reg       head_valid;
    reg [1:0] head_index;
    reg [2:0] head_priority;
    reg [2:0] head_data;

    reg       free_found;
    reg       push_accepted;
    integer head_loop;
    integer next_loop;

    // Select the highest-priority valid entry. Strict comparison gives a
    // deterministic lowest-slot tie break.
    always @* begin
        head_valid = 1'b0;
        head_index = 2'd0;
        head_priority = 3'd0;
        head_data = 3'd0;

        for (head_loop = 0; head_loop < DEPTH; head_loop = head_loop + 1) begin
            if (valid[head_loop] &&
                (!head_valid || priorities[head_loop] > head_priority)) begin
                head_valid = 1'b1;
                head_index = head_loop[1:0];
                head_priority = priorities[head_loop];
                head_data = payloads[head_loop];
            end
        end
    end

    // Apply pop before push. This allows a push on the same cycle as a pop
    // to be accepted even when the queue was full.
    always @* begin
        valid_next = valid;
        count_next = count;
        free_found = 1'b0;
        push_accepted = 1'b0;

        for (next_loop = 0; next_loop < DEPTH; next_loop = next_loop + 1) begin
            priorities_next[next_loop] = priorities[next_loop];
            payloads_next[next_loop] = payloads[next_loop];
        end

        if (ena && pop && head_valid) begin
            valid_next[head_index] = 1'b0;
            count_next = count_next - 1'b1;
        end

        if (ena && push) begin
            for (next_loop = 0; next_loop < DEPTH; next_loop = next_loop + 1) begin
                if (!free_found && !valid_next[next_loop]) begin
                    valid_next[next_loop] = 1'b1;
                    priorities_next[next_loop] = push_priority;
                    payloads_next[next_loop] = push_data;
                    free_found = 1'b1;
                    push_accepted = 1'b1;
                end
            end

            if (push_accepted)
                count_next = count_next + 1'b1;
        end
    end

    integer slot;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid <= 4'b0000;
            count <= 3'd0;
            for (slot = 0; slot < DEPTH; slot = slot + 1) begin
                priorities[slot] <= 3'd0;
                payloads[slot] <= 3'd0;
            end
        end else begin
            valid <= valid_next;
            count <= count_next;
            for (slot = 0; slot < DEPTH; slot = slot + 1) begin
                priorities[slot] <= priorities_next[slot];
                payloads[slot] <= payloads_next[slot];
            end
        end
    end

    // Status and the current maximum-priority entry are visible continuously.
    // A push on a full queue or pop on an empty queue is ignored.
    assign uo_out[7] = (count == 3'd0); // empty
    assign uo_out[6] = (count == 3'd4); // full
    assign uo_out[5:3] = head_valid ? head_priority : 3'd0;
    assign uo_out[2:0] = head_valid ? head_data : 3'd0;

    // This project uses only the dedicated input and output pins.
    assign uio_out = 8'b00000000;
    assign uio_oe  = 8'b00000000;

    wire _unused = &{uio_in, 1'b0};

endmodule

`default_nettype wire
