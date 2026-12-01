`timescale 1ns/1ps
module ALUControl(
    input  [1:0] ALUOp,
    input  [2:0] funct3,
    input  [6:0] funct7,
    output reg [2:0] control,
    output reg valid
);
    always @* begin
        control=0; valid=1;
        case(ALUOp)
            2'd0: control=3'd0; // Loads / Stores / JALR address calculation (ADD)
            2'd1: begin         // Branches: BEQ (0), BNE (1), [NEW INST 2] BLT (4)
                control=3'd1;
                valid=(funct3==3'h0 || funct3==3'h1 || funct3==3'h4);
            end
            2'd3: begin         // I-type ALU: ADDI (0), [NEW INST 3] ANDI (7)
                case(funct3)
                    3'h0: control=3'd0; // ADDI -> ADD
                    3'h7: control=3'd4; // [NEW INST 3] ANDI -> AND
                    default: valid=0;
                endcase
            end
            2'd2: case({funct7,funct3}) // R-type
                {7'h00,3'h0}: control=3'd0; // ADD
                {7'h20,3'h0}: control=3'd1; // SUB
                {7'h00,3'h1}: control=3'd2; // SLL
                {7'h00,3'h5}: control=3'd3; // SRL
                {7'h00,3'h7}: control=3'd4; // AND
                {7'h00,3'h6}: control=3'd5; // OR
                {7'h00,3'h4}: control=3'd6; // XOR
                default: valid=0;
            endcase
            default: valid=0;
        endcase
    end
endmodule
