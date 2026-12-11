tb_top
module tb_top;
localparam DATA_WIDTH = 4;
localparam FIFO_DEPTH = 8;
logic clk;

initial begin
 clk=0;
 forever #5 clk=~clk;
 end

calc_if #(DATA_WIDTH) vif(clk);


calc_ip_core #(
    .DATA_WIDTH(DATA_WIDTH),
    .FIFO_DEPTH(FIFO_DEPTH)
) dut (
    // 1. System & Control Inputs
    .clk(clk),
    .rst_n(vif.rst_n),
    .next(vif.next),
    .save(vif.save),
    .read_en(vif.read_en),

    // 2. Data Inputs
    .a_in(vif.a_in),
    .b_in(vif.b_in),
    .op_in(vif.op_in),

    // 3. FSM & Register Outputs (để Wrapper hiển thị ra LED)
    .curr_state(vif.curr_state),
    .reg_a(vif.reg_a),
    .reg_b(vif.reg_b),
    .reg_op(vif.reg_op),
    .flag_ack(vif.flag_ack),

    // 4. ALU Outputs
    .result(vif.result),
    .flag_z(vif.flag_z),
    .flag_n(vif.flag_n),
    .flag_c(vif.flag_c),
    .flag_o(vif.flag_o),

    // 5. FIFO History Outputs
    .hist_data(vif.hist_data),
    .fifo_full(vif.fifo_full),
    .fifo_empty(vif.fifo_empty)
);


initial begin
  calc_env #(DATA_WIDTH, FIFO_DEPTH) env;
  env = new(vif,500);
  env.run();
 $finish;
 end

initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb_top);
end
endmodule
