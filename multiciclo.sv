module multiciclo (
    input clk,
    input reset,
    input [31:0] readdata,

    output [31:0] address,
    output we,
    output [31:0] writedata
);

// fetch/wait , load, store
assign address = (state == FETCH_INSTR || state == WAIT_INSTR) ? pc : (state == LOAD || WAIT_DATA)? ULAout: ULAout;
assign we = (isS & state == STORE);
assign writedata = BValue;

logic [31:0] pc = 0;
wire [31:0] pc_branch = pc + immB;
wire [31:0] pc_jump   = pc + immJ;
wire [31:0] pc_next   = (isB && takebranch) ? pc_branch : (isJ) ? pc_jump : pc + 4;

reg isR, isI, isB, isJ, isS, isL, isU;
reg takebranch;
reg [31:0] ULAresult;


wire WriteBackEN = (state == EXECUTE & (isR || isJ || isI || isU || isL)) | (state == WAIT_DATA);
wire [31:0] WriteBackData = (isR | isI | isU) ? ULAresult : isJ ? pc + 4 : readata_f;
reg [31:0] readata_f;
reg [31:0] Registers [0:31];
reg [31:0] Instruction_reg;
reg [31:0] AValue;
reg [31:0] BValue;
reg [31:0] BValue_f;
reg [31:0] ULAout;

wire [6:0] opcode = Instruction_reg[6:0];
wire [2:0] f3  = Instruction_reg[14:12];
wire [6:0] f7  = Instruction_reg[31:25];
wire [4:0] rd  = Instruction_reg[11:7];
wire [4:0] rs1 = Instruction_reg[19:15];
wire [4:0] rs2 = Instruction_reg[24:20];

wire [31:0] immI = {{20{Instruction_reg[31]}}, Instruction_reg[31:20]}; 
wire [31:0] immS = {{20{Instruction_reg[31]}}, Instruction_reg[31:25], Instruction_reg[11:7]};
wire [31:0] immB = {{20{Instruction_reg[31]}}, Instruction_reg[7], Instruction_reg[30:25], Instruction_reg[11:8], 1'b0};
wire [31:0] immU = {Instruction_reg[31:12], 12'b0};
wire [31:0] immJ = {{11{Instruction_reg[31]}}, Instruction_reg[31], Instruction_reg[19:12], Instruction_reg[20], Instruction_reg[30:21], 1'b0};
wire [31:0] Uimm = {Instruction_reg[31], Instruction_reg[30:12], {12{1'b0}}};

always @(*) begin

    ULAresult = 32'b0;
    isR = 0;
    isI = 0;
    isB = 0;
    isJ = 0;
    isS = 0;
    isL = 0;
    isU = 0;
    takebranch  = 0;

    case(opcode) 
    7'b0110011: isR = 1;
    7'b0010011: isI = 1;
    7'b0100011: isS = 1;
    7'b1100011: isB = 1;
    7'b1101111: isJ = 1;
    7'b0000011: isL = 1;
    7'b0110111: isU = 1;
    endcase

    case(f3) 
    3'b000 : takebranch = AValue == BValue;
    3'b001 : takebranch = AValue != BValue;
    3'b100 : takebranch = $signed(AValue) < $signed(BValue);
    3'b101 : takebranch = $signed(AValue) >= $signed(BValue);
    3'b110 : takebranch = AValue < BValue;    
    3'b111 : takebranch = AValue >= BValue;
    endcase

    if (isR) begin 
        if (f7 == 7'b0)
            case(f3) 
            3'b000: ULAresult = AValue + BValue;
            3'b001: ULAresult = AValue << BValue[4:0];
            3'b010: ULAresult = $signed(AValue) < $signed(BValue)? 1: 0;
            3'b011: ULAresult = AValue < BValue? 1: 0;
            3'b100: ULAresult = AValue ^ BValue;
            3'b101: ULAresult = AValue >> BValue[4:0];
            3'b110: ULAresult = AValue | BValue;
            3'b111: ULAresult = AValue & BValue;  
            endcase
        else begin
            case(f3)
            3'b000: ULAresult = AValue - BValue;
            3'b101: ULAresult = $signed(AValue) >> $signed(BValue); 
            endcase
        end
    end

    else if (isI) begin
        case(f3)
        3'b000: ULAresult = AValue + immI;
        3'b001: ULAresult = AValue << immI[4:0];
        3'b010: ULAresult = $signed(AValue) < $signed(immI)? 1: 0;
        3'b011: ULAresult = AValue < immI? 1: 0;
        3'b100: ULAresult = AValue ^ immI;
        3'b110: ULAresult = AValue | immI;
        3'b111: ULAresult = AValue & immI; 
        endcase
    end

    else if (isL) begin
        ULAresult = AValue + immI;

        case(f3)
        3'b000: readata_f = {{24{readdata[7]}}, readdata[7:0]};
        3'b001: readata_f = {{16{readata[15]}}, readata[15:0]};
        3'b010: readata_f = readdata;
        3'b100: readata_f = {24'b0, readdata[7:0]};
        3'b101: readata_f = {16'b0, readdata[15:0]};        
        endcase
    end

    else if (isS) begin
        ULAresult = AValue + immS;

        case(f3)
        3'b000: BValue_f = {24'b0, BValue[7:0]};    
        3'b000: BValue_f = {16'b0, BValue[15:0]};            
        3'b000: BValue_f = BValue;            
        endcase
    end

    else if (isU) begin
        ULAresult = ImmU;
    end

end


localparam FETCH_INSTR = 0;
localparam WAIT_INSTR = 1;
localparam FETCH_REG = 2;
localparam EXECUTE = 3;
localparam LOAD = 4;
localparam WAIT_DATA = 5;
localparam STORE = 6;

reg [2:0] state = FETCH_INSTR;

always @(posedge clk) begin
    if (reset) begin
        pc <= 0;
        state <= 0;

        for (int i = 0; i < 32; i= i + 1)  begin
            Registers[i] <= 0;
        end
        
        Instruction_reg <= 0;
        AValue <= 0;
        BValue <= 0;
        ULAout <= 0;
    end
    else begin


    case (state)
    FETCH_INSTR: begin
        state <= WAIT_INSTR;
    end

    WAIT_INSTR: begin
        Instruction_reg <= readdata;
        state <= FETCH_REG;
    end

    FETCH_REG: begin
        AValue <= Registers[rs1];
        BValue <= Registers[rs2];
        

        state <= EXECUTE;
    end

    EXECUTE: begin
        pc <= pc_next;

        ULAout <= ULAresult;
        if (isL) begin
            state <= LOAD;
        end

        else if (isS) begin
            state <= STORE;
        end

        else begin
            state <= FETCH_INSTR;
        end
    end

    LOAD: begin
        state <= WAIT_DATA;
    end

    WAIT_DATA: begin
        state <= FETCH_INSTR;
    end

    STORE: begin
        state <= FETCH_INSTR;
    end

    endcase


    if (WriteBackEN && rd != 0) begin
        Registers[rd] <= WriteBackData;
    end

    Registers[0] <= 0;
end
end




endmodule
