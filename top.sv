module top(
    input clk
);


wire reset, we, memread;
wire [31:0] pc, address, instr, writedata, readdata;

//multiciclo cpu (clk, reset, readdata,  address, we, writedata);
multimenotti cpu

mem data (clk, address, we, writedata, readdata);


endmodule