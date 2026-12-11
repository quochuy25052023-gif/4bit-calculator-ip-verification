alu_unit
module alu_unit #(parameter DATA_WIDTH = 4)(
 input [DATA_WIDTH-1:0] a,b,
 input [1:0] op,
 output reg [DATA_WIDTH-1:0] result,
 output reg flag_z, flag_n, flag_c, flag_o ) ;

always @(*)
 begin
  result = {DATA_WIDTH{1'b0}};
  flag_c = 1'b0;
  flag_o = 1'b0;
  case(op)
   2'b00: begin // ADD
     {flag_c, result} = a+b;
 // 2 thằng cùng dấu cộng lại mà ra khác dấu thì tràn; khác dấu thì không bị tràn
     if( (a[DATA_WIDTH-1] == b[DATA_WIDTH-1]) && (a[DATA_WIDTH-1] != result[DATA_WIDTH-1]) ) flag_o = 1'b1; //nếu a cùng dấu b, mà a khác dấu kết quả thì tràn
     else flag_o = 1'b0;
     end
   2'b01: begin // SUB
     {flag_c, result} = b + {1'b0,(~a)} + 1'b1; // số âm(bù 2) thì đảo bit rồi cộng 1
// nếu 2 thằng khác dấu mà trừ nhau thì có thể bị tràn ( khác dấu trừ nhau = cùng dấu cộng nhau)
     if( (a[DATA_WIDTH-1] != b[DATA_WIDTH-1]) && (b[DATA_WIDTH-1] != result[DATA_WIDTH-1]) ) flag_o = 1'b1; //nếu b khác dấu a, và b khác dấu kết quả thì tràn
     else flag_o = 1'b0;
     end
   2'b10: begin // AND
     result = a&b;
     flag_o = 1'b0;
     flag_c = 1'b0;
     end
   2'b11: begin // OR
     result = a|b;
     flag_o = 1'b0;
     flag_c = 1'b0;
     end
   default: ;
  endcase
     flag_n = result[DATA_WIDTH-1]; //MSB=1 >>> cờ n =1 :âm ; ngược lại MSB=cờ n = 0 >>> dương

     if( result == {DATA_WIDTH{1'b0}} )  flag_z = 1'b1; // cờ zero được bật nếu kết quả bằng 0
     else flag_z = 1'b0; 

 end endmodule