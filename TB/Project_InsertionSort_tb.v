`timescale 1ns / 1ps

module Project_InsertionSort_tb;
    reg         clk;
    reg         rst;
    reg  [15:0] switches;
    reg         resetButton;

    wire [15:0] leds;
    wire [31:0] debugPC;
    wire [31:0] debugInstruction;
    wire [31:0] debugWriteData;
    wire        fault;

    // Hierarchical probes for Vivado waveform screenshots
    wire [31:0] sp_reg  = dut.rf.regs[2];
    wire [31:0] ra_reg  = dut.rf.regs[1];
    wire [31:0] arr0    = dut.memory_system.ram.memory[0];
    wire [31:0] arr1    = dut.memory_system.ram.memory[1];
    wire [31:0] arr2    = dut.memory_system.ram.memory[2];
    wire [31:0] arr3    = dut.memory_system.ram.memory[3];
    wire [31:0] arr4    = dut.memory_system.ram.memory[4];
    wire        is_LUI  = (debugInstruction[6:0] == 7'h37);
    wire        is_BLT  = (debugInstruction[6:0] == 7'h63) && (debugInstruction[14:12] == 3'h4);
    wire        is_ANDI = (debugInstruction[6:0] == 7'h13) && (debugInstruction[14:12] == 3'h7);

    TopLevelProcessor #(
        .MEMFILE("insertion_sort_sim.mem"),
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

    // 2 ns RTL sim clock so all ~425 cycles finish automatically within Vivado's default 1000 ns run
    always #1 clk = ~clk;

    reg [15:0] prev_leds;
    integer cyc;

    initial begin
        clk = 0;
        rst = 1;
        switches = 16'h00FE; // Upper switches ON, SW[0] OFF -> tests ANDI masking!
        resetButton = 0;
        prev_leds = 16'hFFFF;

        $display("=== Starting Task 2a/2b Verification (Insertion Sort + LUI, BLT, ANDI) ===");
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst = 0;

        // Phase 1: Unsorted display while SW[0] == 0 (even though SW[7:1] == 1)
        for (cyc = 0; cyc < 100; cyc = cyc + 1) begin
            @(posedge clk);
            if (fault) begin
                $display("FAIL: Processor fault at cycle %0d, PC=0x%08h, inst=0x%08h", cyc, debugPC, debugInstruction);
                $stop;
            end
            if (leds !== prev_leds) begin
                $display("[Cycle %0d] LEDs = 0x%04h (SortedFlag=%0b, Val=%0d) | SP=%0d",
                         cyc, leds, leds[15], leds[3:0], sp_reg);
                prev_leds = leds;
            end
        end

        // Phase 2 & 3: Flip SW[0] = 1 -> ANDI returns 1 -> Insertion Sort runs -> LED[15] turns ON
        $display("--- Flipping SW[0] = 1 (switches = 16'h00FF) to trigger Insertion Sort ---");
        switches = 16'h00FF;

        for (cyc = 100; cyc < 360; cyc = cyc + 1) begin
            @(posedge clk);
            if (fault) begin
                $display("FAIL: Processor fault at cycle %0d, PC=0x%08h, inst=0x%08h", cyc, debugPC, debugInstruction);
                $stop;
            end
            if (leds !== prev_leds) begin
                $display("[Cycle %0d] LEDs = 0x%04h (SortedFlag=%0b, Val=%0d) | SP=%0d",
                         cyc, leds, leds[15], leds[3:0], sp_reg);
                prev_leds = leds;
            end
        end

        $display("Final DataMemory[0..4] = [%0d, %0d, %0d, %0d, %0d] (Expected: [1, 3, 5, 7, 9])",
                 arr0, arr1, arr2, arr3, arr4);
        $display("Final Stack Pointer SP = %0d (Expected: 512)", sp_reg);

        if (arr0==1 && arr1==3 && arr2==5 && arr3==7 && arr4==9 && sp_reg==512 && !fault)
            $display("=== INSERTION SORT & NEW INSTRUCTIONS (LUI, BLT, ANDI) PASSED ===");
        else
            $display("=== VERIFICATION FAILED ===");

        // Verify btnC soft-reset reloads unsorted array
        switches = 16'h0000;
        resetButton = 1;
        repeat (25) @(posedge clk);
        resetButton = 0;
        repeat (40) @(posedge clk);
        $display("After btnC reload, DataMemory[0..4] = [%0d, %0d, %0d, %0d, %0d] (Expected: [9, 3, 7, 1, 5])",
                 arr0, arr1, arr2, arr3, arr4);

        $finish;
    end
endmodule
