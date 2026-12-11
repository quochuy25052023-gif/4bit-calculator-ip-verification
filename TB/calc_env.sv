calc_env
class calc_env #(parameter DATA_WIDTH =4 , FIFO_DEPTH =8);
//khai báo 4 cái handle
calc_drv #(DATA_WIDTH) drv;
calc_gen #(DATA_WIDTH) gen;
calc_mon #(DATA_WIDTH) mon;
calc_scb #(DATA_WIDTH, FIFO_DEPTH) scb;

//khai báo 2 mailbox và virtual
mailbox #(calc_txn #(DATA_WIDTH)) gen2drv;
mailbox #(calc_txn #(DATA_WIDTH)) mon2scb;
virtual calc_if #(DATA_WIDTH) vif;

function new( virtual calc_if #(DATA_WIDTH) vif, int num_txns = 500 );
 this.vif = vif;
 gen2drv = new();
 mon2scb = new(); 
 drv = new(vif, gen2drv);
 gen = new(gen2drv,num_txns);
 mon = new(vif, mon2scb);
 scb = new(mon2scb);
 endfunction

task run();
 fork
  drv.run();
  mon.run();
  scb.run();
 join_none
  gen.run();
  wait(gen2drv.num() == 0);
  repeat(5) @(vif.mon_cb);
  scb.report();
 endtask
endclass