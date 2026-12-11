calc_gen
class calc_gen#(parameter DATA_WIDTH = 4 );
 mailbox #(calc_txn#(DATA_WIDTH)) gen2drv;
 int num_txns; // số lượng chu kỳ muốn sinh ra
 function new(mailbox #(calc_txn#(DATA_WIDTH)) gen2drv, int num_txns=100); // khởi tạo các giá trị ban đầu cho gen2drv và num_txns là các properties của class calc_gen
 this.gen2drv = gen2drv; // chỉ thuộc tính của class hiện tại khi mà tên đối số trùng với tên hàm 
 this.num_txns = num_txns; // chu kỳ dữ liệu mà mình muốn sinh ra là 100 
 endfunction
 task run();
 repeat(num_txns) begin
 calc_txn #(DATA_WIDTH)txn = new(); // khai báo tham số để nếu muốn scale up thì sẽ không bị mặc định là 4 và bị báo lỗi
 if(!txn.randomize()) $fatal("Randomized failed!"); // thay vì chữ $fatal tui dùng $display cũng được mà phải không
 gen2drv.put(txn);
 end
 endtask