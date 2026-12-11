calc_txn
class calc_txn #(parameter DATA_WIDTH = 4);
rand bit rst_n, next, save, read_en;
rand bit [DATA_WIDTH-1:0] a_in, b_in;
rand bit [1:0] op_in;
bit [1:0] curr_state;
bit [DATA_WIDTH-1:0] reg_a, reg_b;
bit [1:0] reg_op;
bit flag_ack;
bit [DATA_WIDTH-1:0] result;
bit flag_z, flag_o, flag_n, flag_c;
bit fifo_empty, fifo_full;
bit [DATA_WIDTH-1:0] hist_data;

function void display(string tag = "TXN" );
  $display("%s",tag);
  $display("reset=%b | next=%b | save=%b | read_en=%b",rst_n, next, save, read_en);
  $display("OPERATION=%0b | A=%0d | B=%0d",op_in, a_in, b_in);
  $display("current state = %0b | result=%0d | hist_data=%0d", curr_state,result,hist_data);
endfunction

  constraint ctrl_rst { rst_n dist {1 := 99, 0 := 1};}// xác xuất rst được tích cực mức thấp là 5%

constraint ctrl { next dist {1 := 70, 0 := 30};
  save dist {1 := 70, 0 := 30};
  read_en dist {1 := 30, 0 := 70};
  a_in dist { 0:=15, 7:=15, 8:=15, 15:=15, [1:6]:/20, [9:14]:/20}; // tổng xác xuất vẫn phải là 100% phải không?
  b_in dist { 0:=15, 7:=15, 8:=15, 15:=15, [1:6]:/20, [9:14]:/20};}  
endclass