calc_mon
  class calc_mon #(parameter DATA_WIDTH = 4);
 mailbox #(calc_txn#(DATA_WIDTH)) mon2scb;
 virtual calc_if#(DATA_WIDTH).MON vif;
 function new(virtual calc_if#(DATA_WIDTH).MON vif, mailbox #(calc_txn#(DATA_WIDTH)) mon2scb);
  this.mon2scb = mon2scb;
  this.vif = vif;
 endfunction
 task run();
   calc_txn #(DATA_WIDTH) txn;
  forever begin
   @(vif.mon_cb);
   txn = new();
   txn.rst_n = vif.rst_n;

   txn.next = vif.mon_cb.next;
   txn.save = vif.mon_cb.save;
   txn.read_en = vif.mon_cb.read_en;
   txn.a_in = vif.mon_cb.a_in;
   txn.b_in = vif.mon_cb.b_in;
   txn.op_in = vif.mon_cb.op_in;
   
   txn.curr_state = vif.mon_cb.curr_state;
   txn.reg_a = vif.mon_cb.reg_a;
   txn.reg_b = vif.mon_cb.reg_b;
   txn.reg_op = vif.mon_cb.reg_op;
   txn.flag_ack = vif.mon_cb.flag_ack;
   txn.result = vif.mon_cb.result;
   txn.flag_z = vif.mon_cb.flag_z;
   txn.flag_n = vif.mon_cb.flag_n;
   txn.flag_c = vif.mon_cb.flag_c;
   txn.flag_o = vif.mon_cb.flag_o;
   txn.hist_data = vif.mon_cb.hist_data;
   txn.fifo_full = vif.mon_cb.fifo_full;
   txn.fifo_empty = vif.mon_cb.fifo_empty;
 
   mon2scb.put(txn);
   end
 endtask
endclass
  