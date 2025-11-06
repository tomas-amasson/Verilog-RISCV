module mem(
    input logic clk,
    input [31:0] address,
    input we,
    input [31:0] writedata,

    output [31:0] readdata
);

logic [31:0] RAM [0:511];

always @(posedge clk) begin
    if (we) begin
        RAM[address[31:2]] <= writedata;
    end
end


initial begin
    $readmemh("../program.hex", RAM);
end

assign readdata = RAM[address[31:2]];

endmodule