`timescale 1ns/1ps
module ALU(
    input  [31:0] a, b,
    input  [2:0]  ALUControl,
    output reg [31:0] result,
    output zero,
    output less
);
    // 0 ADD, 1 SUB, 2 SLL, 3 SRL, 4 AND, 5 OR, 6 XOR
    always @* case(ALUControl)
        3'd0: result = a + b;
        3'd1: result = a - b;
        3'd2: result = a << b[4:0];
        3'd3: result = a >> b[4:0];
        3'd4: result = a & b;
        3'd5: result = a | b;
        3'd6: result = a ^ b;
        default: result = 32'd0;
    endcase
    assign zero = (result == 32'd0);
    assign less = ($signed(a) < $signed(b)); // [NEW INST 2] Signed comparison for BLT
endmodule
