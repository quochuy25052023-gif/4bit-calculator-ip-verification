calc_if
`timescale 1ns/1ps
interface calc_if #(parameter DATA_WIDTH = 4) (input logic clk); 
   // 1. System & Control Inputs
    logic                  rst_n;      // Reset tích cực mức thấp (0)
    logic                  next;      // Chuyển trạng thái FSM (mức cao, xung 1 chu kỳ)
    logic                  save;       // Chốt dữ liệu / Xác nhận tính (mức cao, xung 1 chu kỳ)
    logic                  read_en;    // Cho phép Pop 1 kết quả lịch sử từ FIFO (mức cao)

    // 2. Data Inputs
    logic [DATA_WIDTH-1:0] a_in;
    logic [DATA_WIDTH-1:0] b_in;
    logic [1:0]            op_in;      // 00: ADD, 01: SUB (B-A), 10: AND, 11: OR

    // 3. FSM & Register Outputs (để Wrapper hiển thị ra LED)
    logic [1:0]            curr_state; // Trạng thái hiện tại (ST1..ST4)
    logic [DATA_WIDTH-1:0] reg_a;      // Toán hạng A đang lưu
    logic [DATA_WIDTH-1:0] reg_b;      // Toán hạng B đang lưu
    logic [1:0]            reg_op;     // Mã phép toán đang lưu
    logic                  flag_ack;   // 1: đã xác nhận tính ở ST4, 0: chưa tính

    // 4. ALU Outputs
    logic [DATA_WIDTH-1:0] result;
    logic                  flag_z;     // Zero
    logic                  flag_n;     // Negative
    logic                  flag_c;     // Carry
    logic                  flag_o;     // Overflow

    // 5. FIFO History Outputs
    logic [DATA_WIDTH-1:0] hist_data;  // Dữ liệu lịch sử đọc ra từ FIFO
    logic                  fifo_full;  // 1: FIFO đã đầy
    logic                  fifo_empty;  // 1: FIFO đang rỗng

clocking drv_cb@(posedge clk);
  default input #1step output #1;
  output next, save, read_en, a_in, b_in, op_in;
endclocking

clocking mon_cb@(posedge clk);
  default input #1step;
  input curr_state, reg_a, reg_b, reg_op, flag_ack, flag_z, flag_o, flag_n, flag_c, hist_data, fifo_full, fifo_empty, next, save, read_en, a_in, b_in, op_in, result;
endclocking

modport DRV(clocking drv_cb, output rst_n);
modport MON(clocking mon_cb, input rst_n);

  
  //Luật 1: không thể vừa đầy(FULL) mà vừa rỗng(EMPTY)
property p_fifo_mutex;
  @(posedge clk) disable iff(!rst_n) // theo nhịp xung clock đồng bộ để tránh race condition và khi reset được tích cực thì sẽ vô hiệu hóa để tránh báo lỗi không cần thiết
    !(fifo_full && fifo_empty); //fifo_full và fifo_empty không thể được tích cực cùng 1 lúc
endproperty 
 a_fifo_mutex : assert property (p_fifo_mutex) // nếu p_fifo_mutex = 1 : tức đúng là nó khác ( fifo_full && fifo_empty )
 else $error("[SVA fail] fifo vừa empty vừa full at the same time"); // nếu 2 thằng đó cùng tích cực thì báo lỗi
//$error thì nó đâu có dừng luồng chương trình giống $fatal nếu sai phải không
//tui nhớ là bạn để nó sẽ giúp tăng cái fail_count

// ta có là |=> thì nếu vế trái đúng thì vế phải phải đúng ở cạnh lên tiếp theo
// $past(sig) : trạng thái của tín hiệu ở quá khứ, cụ thể là chu kỳ trước đó
//Luật 2: luật tiến trạng thái
property p_fsm_next;
 @(posedge clk) disable iff(!rst_n)
  (next) |=> (curr_state == ($past(curr_state) + 2'b01) ); //+1 nhưng mà state có 2 bit nên là ghi 2'b01 cho nó giống; ghi 1 thì vẫn ok
   //curr_state = giá trị ở chu kỳ trước đó cộng thêm 1 để nhảy sang trạng thái tiếp theo nếu next được tích cực
endproperty
 a_fsm_next : assert property (p_fsm_next)
 else $error("[SVA fail] không chuyển sang trạng thái kế tiếp khi bấm next");

//$stable(sig): trả về 1 nếu giá trị ở trạng thái hiện tại bằng giá trị ở trạng thái trước đó
//Luật 3: luật lưu giữ trạng thái: nếu không bấm next thì phải giữ nguyên trạng thái
property p_fsm_hold;
  @(posedge clk) disable iff(!rst_n)
  (!next) |=> $stable(curr_state); // nếu next không được tích cực thì ở trạng thái kế tiếp phải giữ nguyên trạng thái hiện tại
  // nếu đúng là giữ nguyên thì $stable trả về 1 , ngược lại nếu không giữ nguyên thì trả về 0
endproperty
a_fsm_hold: assert property(p_fsm_hold)
else $error("[SVA fail] không giữ nguyên trạng thái hiện tại khi không bấm next");

//Luật 4: luật cờ ALU phép logic: lúc mà code RTL thì cũng đã quy định là nếu rơi vào phép logic thì cờ carry và cờ overflow phải mặc định là 0
property p_logic_no_ovf_c;
  @(posedge clk) disable iff(!rst_n)
  ( (curr_state == 2'b11) && (save) && (!flag_ack) && ( (reg_op == 2'b10) || (reg_op == 2'b11) ) ) |=> ( !flag_c && !flag_o );
  //nếu trạng thái đang là ST4 và save được tích cực cũng như flag_ack chưa được tích tực >>> tức là thỏa mản các điều kiện để thực hiện phép toán 
  //và phép tính được chọn thực thi là and hoặc là or thì cờ carry và cờ overflow phải là 0 thì  ( !flag_c && !flag_o ) mới trả về 1, ngược lại là 0