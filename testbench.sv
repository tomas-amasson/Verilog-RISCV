module testbench();

reg clk, reset;

initial begin
    reset = 1; clk = 0;
    
    #15 reset = 0;
    #1000 $finish;
end

initial
    forever 
        #5 clk = ~clk;

always @(posedge clk)
    //$monitor("clk=%b,  reset=%b,    pc= %h,    instr=%h,   output=%d,   state=%d", clk, reset, cpu.pc, cpu.Instruction_reg, cpu.Registers[3], cpu.state);
    $monitor("clk=%b,  reset=%b,    pc= %h,    instr=%h,   output=%d,   state=%d", clk, reset, cpu.PC, cpu.instr, cpu.RegisterBank[0], cpu.state);

wire we;
wire [31:0] address, writedata, readdata;

//multiciclo cpu (clk, reset, readdata, address, we, writedata);

multimenotti cpu (clk, reset, address, writedata, we, readdata);
mem data (clk, address, we, writedata, readdata);


endmodule