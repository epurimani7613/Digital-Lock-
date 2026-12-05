`timescale 1ns/1ps

module tb_digital_lock_fsm;

    reg        clk;
    reg        rst_n;
    reg        enter_pulse;
    reg  [3:0] digit_in;
    wire       unlocked;
    wire       locked_out;
    wire [1:0] fail_count;
    wire [2:0] digits_entered;

    digital_lock_fsm #(
        .STORED_PASSCODE(16'h1234),
        .MAX_FAILS(3),
        .UNLOCK_CYCLES(4),
        .LOCKOUT_CYCLES(10)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .enter_pulse(enter_pulse),
        .digit_in(digit_in),
        .unlocked(unlocked),
        .locked_out(locked_out),
        .fail_count(fail_count),
        .digits_entered(digits_entered)
    );

    always #5 clk = ~clk; // 10 ns clock

    task press_digit(input [3:0] d);
        begin
            @(negedge clk);
            digit_in    = d;
            enter_pulse = 1'b1;
            @(negedge clk);
            enter_pulse = 1'b0;
            digit_in    = 4'd0;
        end
    endtask

    task enter_code(input [3:0] d0, input [3:0] d1, input [3:0] d2, input [3:0] d3);
        begin
            press_digit(d0);
            press_digit(d1);
            press_digit(d2);
            press_digit(d3);
            @(posedge clk); // Allow S_CHECK to evaluate
            @(posedge clk); // Allow transition to S_UNLOCKED / S_LOCKOUT / S_IDLE
        end
    endtask

    initial begin
        clk = 0;
        rst_n = 0;
        enter_pulse = 0;
        digit_in = 0;

        $monitor("t=%0t | unlocked=%b locked_out=%b fails=%0d digits=%0d",
                 $time, unlocked, locked_out, fail_count, digits_entered);

        // Reset
        repeat (2) @(posedge clk);
        @(negedge clk) rst_n = 1;

        // Attempt 1 (wrong: 9-9-9-9)
        enter_code(4'h9, 4'h9, 4'h9, 4'h9);

        // Attempt 2 (wrong: 0-0-0-0)
        enter_code(4'h0, 4'h0, 4'h0, 4'h0);

        // Attempt 3 (wrong: 1-1-1-1 -> triggers lockout)
        enter_code(4'h1, 4'h1, 4'h1, 4'h1);

        // Wait through LOCKOUT_CYCLES (10 cycles) + margin
        repeat (12) @(posedge clk);

        // Attempt 4 (correct: 1-2-3-4 -> unlocks)
        enter_code(4'h1, 4'h2, 4'h3, 4'h4);

        // Wait through UNLOCK_CYCLES
        repeat (6) @(posedge clk);

        $finish;
    end

endmodule
