`timescale 1ns / 1ps

module Task1_FSM_tb;
    reg         clk;
    reg         rst;
    reg  [15:0] switches;
    reg         resetButton;

    wire [15:0] leds;
    wire [31:0] debugPC;
    wire [31:0] debugInstruction;
    wire [31:0] debugWriteData;
    wire        fault;
    wire [31:0] sp_reg = dut.rf.regs[2];

    TopLevelProcessor #(
        .MEMFILE("countdownn.mem"),
        .IMEM_BYTES(512)
    ) dut (
        .clk(clk),
        .rst(rst),
        .switches(switches),
        .resetButton(resetButton),
        .leds(leds),
        .debugPC(debugPC),
        .debugInstruction(debugInstruction),
        .debugWriteData(debugWriteData),
        .fault(fault)
    );

    // 2 ns RTL sim clock so full test finishes automatically within Vivado's default 1000 ns run
    always #1 clk = ~clk;

    initial begin
        clk = 0;
        rst = 1;
        switches = 16'h0000;
        resetButton = 0;

        $display("=== Starting Task 1 Lab 10 FSM Verification ===");
        repeat (3) @(posedge clk);
         @(negedge clk);
        rst = 0;

        // Wait in IDLE with switches = 0
        repeat (20) @(posedge clk);
        $display("[IDLE] LEDs=%0d (exp 0) | SP=%0d | fault=%0b", leds, sp_reg, fault);

        // Apply non-zero switch input (5) -> enters countdown subroutine (JAL + stack)
        switches = 16'h0005;
        repeat (25) @(posedge clk);
        switches = 16'h0000;
        $display("[COUNTDOWN START] LEDs=%0d (exp 5) | SP=%0d (exp 496) | fault=%0b", leds, sp_reg, fault);

        // Press btnC soft reset -> immediately clears LEDs and restores SP to 512
        resetButton = 1;
        repeat (40) @(posedge clk);
        resetButton = 0;
        repeat (20) @(posedge clk);
        $display("[AFTER btnC RESET] LEDs=%0d (exp 0) | SP=%0d (exp 512) | fault=%0b", leds, sp_reg, fault);

        if (leds == 16'h0000 && sp_reg == 512 && !fault)
            $display("=== TASK 1 FSM VERIFICATION PASSED ===");
        else
            $display("=== TASK 1 FSM VERIFICATION FAILED ===");
        $finish;
    end
endmodule
