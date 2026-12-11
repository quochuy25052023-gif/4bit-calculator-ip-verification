fsm_ctrl
module fsm_ctrl #(parameter DATA_WIDTH = 4)(

 input clk, rst_n, save, next, read_en,
 input [DATA_WIDTH-1:0] a_in, b_in,
 input [1:0] op_in,
 input [DATA_WIDTH-1:0] alu_res,
 input alu_z, alu_n, alu_c, alu_o,

 output reg [1:0]            curr_state, // Trạng thái hiện tại (ST1..ST4)
 output reg [DATA_WIDTH-1:0] reg_a,      // Toán hạng A đang lưu
 output reg [DATA_WIDTH-1:0] reg_b,      // Toán hạng B đang lưu
 output reg [1:0]            reg_op,     // Mã phép toán đang lưu
 output reg                  flag_ack,   // 1: đã xác nhận tính ở ST4, 0: chưa tính
 output reg flag_z, flag_n, flag_c, flag_o,
 output reg [DATA_WIDTH-1:0] result,
 output reg fifo_wr_en, // chọn cách B; chịu 1 nhịp delay 
 output wire fifo_rd_en) ; 

parameter [1:0] ST1=2'b00, ST2=2'b01, ST3=2'b10, ST4=2'b11;
reg [1:0] next_state;
assign fifo_rd_en = ( (curr_state==ST1) && read_en );

always @(posedge clk or negedge rst_n)
 begin
  if(!rst_n)
   begin
    curr_state <= ST1;
    reg_a <= {DATA_WIDTH{1'b0}};
    reg_b <= {DATA_WIDTH{1'b0}};
    reg_op <= 2'b0; 
    flag_ack <= 1'b0;
    flag_z <= 1'b0;
    flag_n <= 1'b0;
    flag_c <= 1'b0;
    flag_o <= 1'b0;
    result <= {DATA_WIDTH{1'b0}};
    fifo_wr_en <= 1'b0; 
  end
  else 
   begin
    fifo_wr_en <= 1'b0;
    curr_state <= next_state; 
    case(curr_state)
    ST2: begin
       flag_ack <= 1'b0;
     if(save)
      begin
       reg_a <= a_in;
       reg_b <= b_in;
      end end
    ST3: begin
     if(save) reg_op <= op_in;
      end
    ST4: begin
     if(save && !flag_ack) // nếu chọn lưu và cờ ack chưa được tích cực thì: 
      begin
        fifo_wr_en <= 1'b1;
	result <= alu_res;
        flag_ack <= 1'b1;
        flag_z <= alu_z;
        flag_n <= alu_n;
        flag_c <= alu_c;
        flag_o <= alu_o;
      end end
      endcase  end end


always @(*)
 begin
  case(curr_state)
   ST1: begin if(next) next_state = ST2;
		else next_state = curr_state; end

   ST2: begin if(next) next_state = ST3;
		else next_state = curr_state; end

   ST3: begin if(next) next_state = ST4;
		else next_state = curr_state; end

   ST4: begin if(next) next_state = ST1;
		else next_state = curr_state; end
   default: next_state = ST1;
   endcase
 end
endmodule