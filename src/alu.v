`default_nettype none

module alu (
    input  wire [3:0] opcode,
    input  wire [7:0] a,
    input  wire [7:0] imm,
    output reg  [7:0] result,
    output reg        zero
);
    always @* begin
        result = a;
        case (opcode)
            4'h3: result = a + imm; // ADDI
            4'h4: result = a & imm; // ANDI
            4'h5: result = a ^ imm; // XORI
            4'h6: result = a | imm; // ORI
            4'h7: result = ~a;      // NOT
            4'hB: result = {a[6:0], 1'b0}; // SHL
            4'hC: result = {1'b0, a[7:1]}; // SHR
            default: result = a;
        endcase
        zero = (result == 8'h00);
    end
endmodule

`default_nettype wire
