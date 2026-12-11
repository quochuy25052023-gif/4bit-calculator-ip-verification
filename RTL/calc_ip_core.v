calc_ip_core
module calc_ip_core #(
    parameter DATA_WIDTH = 4,
    parameter FIFO_DEPTH = 8
)(
    // 1. System & Control Inputs
    input  wire                  clk,
    input  wire                  rst_n,      // Reset tích cực mức thấp (0)
    input  wire                  next,       // Chuyển trạng thái FSM (mức cao, xung 1 chu kỳ)
    input  wire                  save,       // Chốt dữ liệu / Xác nhận tính (mức cao, xung 1 chu kỳ)
    input  wire                  read_en,    // Cho phép Pop 1 kết quả lịch sử từ FIFO (mức cao)

    // 2. Data Inputs
    input  wire [DATA_WIDTH-1:0] a_in,
    input  wire [DATA_WIDTH-1:0] b_in,
    input  wire [1:0]            op_in,      // 00: ADD, 01: SUB (B-A), 10: AND, 11: OR

    // 3. FSM & Register Outputs (để Wrapper hiển thị ra LED)
    output wire [1:0]            curr_state, // Trạng thái hiện tại (ST1..ST4)
    output wire [DATA_WIDTH-1:0] reg_a,      // Toán hạng A đang lưu
    output wire [DATA_WIDTH-1:0] reg_b,      // Toán hạng B đang lưu
    output wire [1:0]            reg_op,     // Mã phép toán đang lưu
    output wire                  flag_ack,   // 1: đã xác nhận tính ở ST4, 0: chưa tính

    // 4. ALU Outputs
    output wire [DATA_WIDTH-1:0] result,
    output wire                  flag_z,     // Zero
    output wire                  flag_n,     // Negative
    output wire                  flag_c,     // Carry
    output wire                  flag_o,     // Overflow

    // 5. FIFO History Outputs
    output wire [DATA_WIDTH-1:0] hist_data,  // Dữ liệu lịch sử đọc ra từ FIFO
    output wire                  fifo_full,  // 1: FIFO đã đầy
    output wire                  fifo_empty  // 1: FIFO đang rỗng
);
    // Tầng này sẽ chỉ dùng để nối dây (wire) giữa 3 module con:
    wire [DATA_WIDTH-1:0] alu_fsm;
    wire f2s_rd, f2s_wr;
    wire alu_c,alu_n,alu_o,alu_z;
    // fsm_ctrl, alu_unit và sync_fifo ở Chặng 4.
    alu_unit #(.DATA_WIDTH(DATA_WIDTH)) 
    C2( .a(reg_a), .b(reg_b), .op(reg_op), .result(alu_fsm), .flag_z(alu_z), .flag_o(alu_o), .flag_n(alu_n), .flag_c(alu_c) );// chặng 2

    sync_fifo #(.DATA_WIDTH(DATA_WIDTH), .FIFO_DEPTH(FIFO_DEPTH) ) 
    C3 (.clk(clk), .rst_n(rst_n), .wr_en(f2s_wr), .rd_en(f2s_rd), .wr_data(result), .rd_data(hist_data), .fifo_full(fifo_full), .fifo_empty(fifo_empty) ); // chặng 3
    
    fsm_ctrl #(.DATA_WIDTH(DATA_WIDTH)) C4(.clk(clk), .rst_n(rst_n), .save(save), .next(next), .read_en(read_en), .a_in(a_in), .b_in(b_in), .op_in(op_in), .alu_res(alu_fsm) ,
    .alu_z(alu_z), .alu_n(alu_n), .alu_c(alu_c), .alu_o(alu_o), .curr_state(curr_state), .reg_a(reg_a), .reg_b(reg_b), .reg_op(reg_op), .flag_ack(flag_ack), 
    .flag_z(flag_z), .flag_n(flag_n), .flag_c(flag_c), .flag_o(flag_o), .result(result), .fifo_wr_en(f2s_wr), .fifo_rd_en(f2s_rd) ); // chặng 4
    
endmodule
