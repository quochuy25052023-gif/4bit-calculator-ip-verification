calc_drv
class calc_drv#(parameter DATA_WIDTH = 4 );
 virtual calc_if #(DATA_WIDTH).DRV vif; // này là khai báo virtual cho driver
 mailbox #(calc_txn#(DATA_WIDTH)) gen2drv; // vẫn là tạo mailbox giao tiếp giữ generator và driver
 function new( virtual calc_if #(DATA_WIDTH).DRV vif,mailbox #(calc_txn#(DATA_WIDTH)) gen2drv );
 this.gen2drv = gen2drv;
 this.vif = vif;
 endfunction

 task run();
 vif.rst_n <= 1'b0; 
 vif.drv_cb.next <= 1'b0;
 vif.drv_cb.save <= 1'b0;
 vif.drv_cb.read_en <= 1'b0;	
 vif.drv_cb.a_in <= '0; // độ rộng bit của các thằng này có thể thay đổi tùy theo muốn scale up hay scale down dữ liệu nên là '0 thì nó sẽ tự lắp đầy 
 vif.drv_cb.b_in <= '0;
 vif.drv_cb.op_in <= '0;
 // khai báo trạng thái xác định ban đầu, để không bị trạng thái unknown trong 2 nhịp tiếp theo
 @(vif.drv_cb);
 @(vif.drv_cb);
 vif.rst_n <= 1'b1;
 forever begin
 calc_txn #(DATA_WIDTH)txn; // khai báo handle; không cần ( = new() ) tạo object
 gen2drv.get(txn); //vì trong generator tạo đối tượng rồi; nên giờ chỉ cần trỏ đúng đến đối tượng ( gói dữ liệu mà generator bỏ vào hộp thư)
 @(vif.drv_cb); // đợi tín hiệu lái từ driver; drv_cb là tín hiệu lái từ driver mà được được đồng bộ hóa thông qua khối clocking block
 vif.rst_n <= txn.rst_n; // do là reset là bất đồng bộ nên không cần thông qua clocking block để đồng bộ hóa như các tín hiệu khác
 vif.drv_cb.next <= txn.next; // dùng phép gán phi chặn; txn. cho biết là tín hiệu nằm trong góc transaction được tạo từ generator
 vif.drv_cb.save <= txn.save;
 vif.drv_cb.read_en <= txn.read_en;
 vif.drv_cb.a_in <= txn.a_in;
 vif.drv_cb.b_in <= txn.b_in;
 vif.drv_cb.op_in <= txn.op_in;
  endtask 
endclass
