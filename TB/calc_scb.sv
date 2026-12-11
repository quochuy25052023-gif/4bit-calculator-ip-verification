calc_scb
class calc_scb#(parameter DATA_WIDTH = 4, parameter FIFO_DEPTH = 8);
 mailbox #(calc_txn#(DATA_WIDTH)) mon2scb;
 int pass_count, fail_count;
 // là ta sẽ khai báo tất cả các cái expected values của các cái outputs phải không?
    // 3. FSM & Register Outputs (để Wrapper hiển thị ra LED) >>> đưa về exp
    bit [1:0]            exp_curr_state; // Trạng thái hiện tại (ST1..ST4)
    bit [DATA_WIDTH-1:0] exp_reg_a;      // Toán hạng A đang lưu
    bit [DATA_WIDTH-1:0] exp_reg_b;      // Toán hạng B đang lưu
    bit [1:0]            exp_reg_op;     // Mã phép toán đang lưu
    bit                  exp_flag_ack;   // 1: đã xác nhận tính ở ST4, 0: chưa tính
    bit exp_fifo_wr_en; 
    // 4. ALU Outputs >>> đưa về exp
    bit [DATA_WIDTH-1:0] exp_result;
    bit                  exp_flag_z;     // Zero
    bit                  exp_flag_n;     // Negative
    bit                  exp_flag_c;     // Carry
    bit                  exp_flag_o;     // Overflow

    // 5. FIFO History Outputs >>> đưa về exp
    bit [DATA_WIDTH-1:0] exp_hist_data;  // Dữ liệu lịch sử đọc ra từ FIFO
    bit                  exp_fifo_full;  // 1: FIFO đã đầy
    bit                  exp_fifo_empty;  // 1: FIFO đang rỗng .....
 bit [DATA_WIDTH-1:0] ref_fifo[$];



calc_txn #(DATA_WIDTH) cov_txn; // biến trung gian giữ gói tin hiện tại để coverage đọc

covergroup cg_calc with function sample(
        bit [1:0] st,
        bit [1:0] op,
        bit       f_o, f_n, f_z, f_c,
        bit       f_empty, f_full,
        bit       sv, nx,
        bit       wr_en
    );
        option.per_instance = 1;

        cp_state : coverpoint st {
            bins st1 = {2'b00};
            bins st2 = {2'b01};
            bins st3 = {2'b10};
            bins st4 = {2'b11};
        }

        // Đo ở chu kỳ kế tiếp sau khi chốt phép tính ở ST4 (lúc wr_en == 1, kết quả & 4 cờ đã ổn định trên bus)
        cp_op : coverpoint op iff (wr_en) {
            bins add_op = {2'b00};
            bins sub_op = {2'b01};
            bins and_op = {2'b10};
            bins or_op  = {2'b11};
        }

        cp_flag_o : coverpoint f_o iff (wr_en) { bins zero = {1'b0}; bins one = {1'b1}; }
        cp_flag_n : coverpoint f_n iff (wr_en) { bins zero = {1'b0}; bins one = {1'b1}; }
        cp_flag_z : coverpoint f_z iff (wr_en) { bins zero = {1'b0}; bins one = {1'b1}; }
        cp_flag_c : coverpoint f_c iff (wr_en) { bins zero = {1'b0}; bins one = {1'b1}; }

        cp_fifo_empty : coverpoint f_empty { bins zero = {1'b0}; bins one = {1'b1}; }
        cp_fifo_full  : coverpoint f_full  { bins zero = {1'b0}; bins one = {1'b1}; }

        cp_corner_save_next : coverpoint {sv, nx} {
            bins oo = {2'b00};
            bins om = {2'b01};
            bins mo = {2'b10};
            bins mm = {2'b11};
        }

        cx_op_ovf : cross cp_op, cp_flag_o {
            ignore_bins logic_no_ovf = binsof(cp_op) intersect {2'b10, 2'b11} && binsof(cp_flag_o) intersect {1'b1};
        }
    endgroup

 function new(mailbox #(calc_txn#(DATA_WIDTH)) mon2scb);
   this.mon2scb = mon2scb;
   pass_count=0;
   fail_count=0;
   cg_calc = new(); 
   reset_ref();
  endfunction


 function void reset_ref();
    exp_curr_state = 2'b0;
    exp_reg_a = '0;     
    exp_reg_b = '0;      
    exp_reg_op = '0;     
    exp_flag_ack = 1'b0;  
    exp_result = '0;
    exp_flag_z = 1'b0;
    exp_flag_n = 1'b0;     
    exp_flag_c = 1'b0;   
    exp_flag_o = 1'b0;     
    exp_hist_data = '0;  
    exp_fifo_full = 1'b0;  
    exp_fifo_wr_en = 1'b0;
    exp_fifo_empty = 1'b1; 
    ref_fifo.delete(); 
  endfunction

 function void check_dut(calc_txn #(DATA_WIDTH) txn);

  exp_fifo_full = (ref_fifo.size() == FIFO_DEPTH);
  exp_fifo_empty = (ref_fifo.size() == 0);
  
 
if((txn.curr_state == exp_curr_state) &&
   (txn.reg_a == exp_reg_a) &&
   (txn.reg_b == exp_reg_b) &&
   (txn.reg_op == exp_reg_op) &&
   (txn.flag_ack == exp_flag_ack) &&
   (txn.result == exp_result) &&
   (txn.flag_z == exp_flag_z) &&
   (txn.flag_n == exp_flag_n) &&
   (txn.flag_c == exp_flag_c) &&
   (txn.flag_o == exp_flag_o) &&
   (txn.hist_data == exp_hist_data) &&
   (txn.fifo_full == exp_fifo_full) &&
   (txn.fifo_empty == exp_fifo_empty)) pass_count = pass_count + 1;
else 
   begin
    fail_count = fail_count + 1;
    $error("Dữ liệu đầu ra thực tế:%0d;\n Dữ liệu đầu ra kỳ vọng:%0d",txn.result,exp_result);
    txn.display("SCB FAIL");
    $display("exp_curr_state=%b ;exp_reg_a=%0d; exp_reg_b =%0d; exp_reg_op =%b; exp_flag_ack = %b; exp_result =%0d ;exp_flag_z =%b\n",exp_curr_state,exp_reg_a,exp_reg_b, exp_reg_op,exp_flag_ack,exp_result,exp_flag_z);
    $display("exp_flag_n =%b; exp_flag_c =%b; exp_flag_o = %b; exp_hist_data =%0d; exp_fifo_full =%b; exp_fifo_wr_en =%b; exp_fifo_empty =%b",exp_flag_n,exp_flag_c,exp_flag_o, exp_hist_data,exp_fifo_full,exp_fifo_wr_en,exp_fifo_empty);
   end
endfunction


function void predict_next(calc_txn #(DATA_WIDTH) txn);
 // Xử lý FIFO trước
 bit wr_valid = exp_fifo_wr_en && (ref_fifo.size() < FIFO_DEPTH);
 bit rd_valid = (exp_curr_state == 2'b00) && txn.read_en && ( ref_fifo.size() > 0);	
 if(wr_valid) ref_fifo.push_back(exp_result);
 if(rd_valid) exp_hist_data = ref_fifo.pop_front();

 // Xử lý FSM + ALU sau:
exp_fifo_wr_en = 1'b0;
case (exp_curr_state)
 2'b00:;
 2'b01: begin
   exp_flag_ack = 1'b0; 
  if(txn.save) begin
    exp_reg_a = txn.a_in ;
    exp_reg_b = txn.b_in ;
   end end
 2'b10: begin
  if(txn.save) exp_reg_op = txn.op_in ;  end
 2'b11:
  if(txn.save && !exp_flag_ack)
    begin
     exp_fifo_wr_en = 1'b1;
     exp_flag_ack = 1'b1;
  case(exp_reg_op)
   2'b00: begin // ADD
     {exp_flag_c, exp_result} = exp_reg_a + exp_reg_b ;
 // 2 thằng cùng dấu cộng lại mà ra khác dấu thì tràn; khác dấu thì không bị tràn
     if( (exp_reg_a[DATA_WIDTH-1] == exp_reg_b[DATA_WIDTH-1]) && (exp_reg_a[DATA_WIDTH-1] != exp_result[DATA_WIDTH-1]) ) exp_flag_o = 1'b1; //nếu a cùng dấu b, mà a khác dấu kết quả thì tràn
     else exp_flag_o = 1'b0;
     end
   2'b01: begin // SUB
     {exp_flag_c, exp_result} = exp_reg_b + {1'b0,(~exp_reg_a)} + 1'b1; // số âm(bù 2) thì đảo bit rồi cộng 1
// nếu 2 thằng khác dấu mà trừ nhau thì có thể bị tràn ( khác dấu trừ nhau = cùng dấu cộng nhau)
     if((exp_reg_a[DATA_WIDTH-1] != exp_reg_b[DATA_WIDTH-1])&& (exp_reg_b[DATA_WIDTH-1] != exp_result[DATA_WIDTH-1]) ) exp_flag_o = 1'b1; //nếu b khác dấu a, và b khác dấu kết quả thì tràn
     else exp_flag_o = 1'b0;
     end
   2'b10: begin // AND
     exp_result = exp_reg_a&exp_reg_b;
     exp_flag_o = 1'b0;
     exp_flag_c = 1'b0;
     end
   2'b11: begin // OR
     exp_result = exp_reg_a|exp_reg_b;
     exp_flag_o = 1'b0;
     exp_flag_c = 1'b0;
     end
   default: ;
  endcase
     exp_flag_n = exp_result[DATA_WIDTH-1]; //MSB=1 >>> cờ n =1 :âm ; ngược lại MSB=cờ n = 0 >>> dương
    
     if( exp_result == {DATA_WIDTH{1'b0}} )  exp_flag_z = 1'b1; // cờ zero được bật nếu kết quả bằng 0
     else exp_flag_z = 1'b0;  end
 endcase 

  case(exp_curr_state)
   2'b00: if(txn.next) exp_curr_state = 2'b01;
	  else exp_curr_state = 2'b00;
   2'b01: if(txn.next) exp_curr_state = 2'b10;
	  else exp_curr_state = 2'b01;
   2'b10: if(txn.next) exp_curr_state = 2'b11;
	  else exp_curr_state = 2'b10;
   2'b11: if(txn.next) exp_curr_state = 2'b00;
	  else exp_curr_state = 2'b11;
   default: exp_curr_state = 2'b00 ; 
   endcase
endfunction  

function void report();
 $display("Pass = %0d ; Fail = %0d",pass_count,fail_count);
 $display("Functional Coverage = %0.2f%%", cg_calc.get_inst_coverage());
 $display("  - State      : %0.2f%%", cg_calc.cp_state.get_inst_coverage());
 $display("  - Op x Ovf   : %0.2f%%", cg_calc.cx_op_ovf.get_inst_coverage());
 $display("  - FIFO Full  : %0.2f%%", cg_calc.cp_fifo_full.get_inst_coverage());
 $display("  - Save & Next: %0.2f%%", cg_calc.cp_corner_save_next.get_inst_coverage());
endfunction 

task run();
        calc_txn #(DATA_WIDTH) txn;
        forever begin
            mon2scb.get(txn);
            if (!txn.rst_n) begin
                reset_ref();
                check_dut(txn);
            end
            else begin
                check_dut(txn);
                cg_calc.sample(
                    txn.curr_state, txn.reg_op,
                    txn.flag_o, txn.flag_n, txn.flag_z, txn.flag_c,
                    txn.fifo_empty, txn.fifo_full,
                    txn.save, txn.next,
                    exp_fifo_wr_en
                );
                predict_next(txn);
            end
        end
    endtask
endclass