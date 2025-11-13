module testbench();
  logic        clk;
  logic [ 9:0]  leds;

  top dut (
    .CLOCK_50 (clk),
    .LEDR     (leds)
  );
    
  // initialize test
  initial
    begin
      for (int i = 0; i < 32; i = i + 1)
        dut.cpu.Registers[i] = 0;

      $dumpfile("dump.vcd"); $dumpvars(0);
      // $monitor("%5t vaddr=%h vdata=%h vbyte=%b R=%b G=%b B=%b", $time, dut.vaddr, dut.vdata, dut.vbyte, dut.VGA_R, dut.VGA_G, dut.VGA_B);
      $monitor("%5t LEDR=%b PC=%h reset=%h instr=%h aluIn1=%h aluIn2=%h rd=%h addr=%h writedata=%h t0=%h readdata=%h writeBackData=%h, state=%h", $time, leds, dut.cpu.pc, dut.reset, dut.cpu.Instr_reg, dut.cpu.ULAa, dut.cpu.ULAb, dut.cpu.rd ,dut.cpu.address, dut.cpu.WriteBackEN, dut.cpu.Registers[10], dut.readdata, dut.cpu.WriteBackData, dut.cpu.state);
      #1500 $writememh("riscv.out", dut.ram.RAM);
      $writememh("cpu_regs.out", dut.cpu.Registers);
      $finish;
    end

  // generate clock to sequence tests
  always
    begin
      clk <= 1; # 5; clk <= 0; # 5;
    end
endmodule