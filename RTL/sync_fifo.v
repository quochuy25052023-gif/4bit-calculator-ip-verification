sync_fifo
module sync_fifo #(parameter DATA_WIDTH = 4, parameter FIFO_DEPTH = 8)(
   input clk, rst_n, wr_en, rd_en,
   input [DATA_WIDTH-1:0] wr_data,
   output reg [DATA_WIDTH-1:0] rd_data, 
   output wire fifo_full, fifo_empty ) ;

reg [DATA_WIDTH-1:0] mem [0:FIFO_DEPTH-1];
localparam ADDR_WIDTH = $clog2(FIFO_DEPTH);
reg [ADDR_WIDTH-1:0] wr_ptr, rd_ptr; // khai báo con trỏ ghi và đọc
reg [ADDR_WIDTH:0] count; // biến đếm số phần tử trong FIFO để phân biệt full và empty

wire wr_valid;
wire rd_valid;

assign wr_valid = wr_en && !fifo_full;
assign rd_valid = rd_en && !fifo_empty;

always @(posedge clk or negedge rst_n)
 begin
  if(!rst_n)
   begin
    rd_data <= {DATA_WIDTH{1'b0}};
    wr_ptr <= {ADDR_WIDTH{1'b0}};
    rd_ptr <= {ADDR_WIDTH{1'b0}};
    count <=  {(ADDR_WIDTH+1){1'b0}};
   end
 else
  begin
    case({wr_valid,rd_valid})
     2'b01: begin // chỉ đọc ra
         rd_data <= mem[rd_ptr];
         count <= count - 1'b1;
	 rd_ptr <= rd_ptr + 1'b1;   end

     2'b10: begin // chỉ ghi vào
	 mem[wr_ptr] <= wr_data;
         count <= count + 1'b1;
	 wr_ptr <= wr_ptr + 1'b1;   end 

     2'b11: begin // vừa đọc vừa ghi
	 mem[wr_ptr] <= wr_data;
	 rd_data <= mem[rd_ptr];
	 count <= count;
	 wr_ptr <= wr_ptr + 1'b1;
	 rd_ptr <= rd_ptr + 1'b1;   end 

     default: count <= count; // không đọc không ghi 
    endcase
   end
end

assign fifo_empty = (count == 0)? 1'b1: 1'b0; // nếu biến count = 0 thì empty=1; ngược lại = 0
assign fifo_full = (count == FIFO_DEPTH)? 1'b1: 1'b0; // nếu đầy thì cờ full bật lên 1; ngược lại ở mức thấp
	
endmodule