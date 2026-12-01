module FIFO_syn #(parameter WIDTH=16, parameter WORDS=64) (
    wclk,
    rclk,
    rst_n,
    winc,
    wdata,
    wfull,
    rinc,
    rdata,
    rempty,

    flag_fifo_to_clk2,
    flag_clk2_to_fifo,

    flag_fifo_to_clk3,
    flag_clk3_to_fifo
);

input wclk, rclk;
input rst_n;
input winc;
input [WIDTH-1:0] wdata;
output reg wfull;
input rinc;
output reg [WIDTH-1:0] rdata;
output reg rempty;

// You can change the input / output of the custom flag ports
output flag_fifo_to_clk2;
input  flag_clk2_to_fifo;

output flag_fifo_to_clk3;
input  flag_clk3_to_fifo;

// Remember: 
//   wptr and rptr should be gray coded
//   Don't modify the signal name
reg [$clog2(WORDS):0] wptr;
reg [$clog2(WORDS):0] rptr;

//------------------------------------------------------//
//                   REGISTER & WIRE                    //
//------------------------------------------------------//
wire [WIDTH-1:0] rdata_d;
wire [$clog2(WORDS):0] wptr_q;
wire [$clog2(WORDS):0] rptr_q;

reg [5:0] raddr;
reg [6:0] rptr_d; //grey code
reg [6:0] r_binary_d;
reg [6:0] r_binary_q;

reg rinc_q, rinc_qq;

reg [5:0] waddr;
reg [$clog2(WORDS):0] wptr_d; //grey code
reg [6:0] w_binary_d;
reg [6:0] w_binary_q;

wire w_en_n = ~winc;

//------------------------------------------------------//
//                        DESIGN                        //
//------------------------------------------------------//
//rinc_q
always @(posedge rclk, negedge rst_n) rinc_q <= (!rst_n)? (1'b0) : (rinc);
//rinc_qq
always @(posedge rclk, negedge rst_n) rinc_qq <= (!rst_n)? (1'b0) : (rinc_q);

// rdata
always @(posedge rclk, negedge rst_n) begin
    if(!rst_n)          rdata <= 'd0;
    else if (rinc_q || rinc_qq)    rdata <= rdata_d;
end

//r_binary_d
always @(*) r_binary_d = r_binary_q + (rinc & !rempty);

//r_ptr_d
always @(*) rptr_d = (r_binary_d >> 1) ^ r_binary_d;

//r_binary_q
always @(posedge rclk, negedge rst_n) r_binary_q <= (!rst_n)? (0) : (r_binary_d);

//rptr
always @(posedge rclk, negedge rst_n) rptr <= (!rst_n)? (0) : (rptr_d);

//raddr
always @(*) raddr = r_binary_q[5:0];

//rempty
always @(posedge rclk, negedge rst_n) begin
    if(!rst_n)  rempty <= 1'b1;
    else        rempty <= (rptr_d == wptr_q) ? 1'b1 : 1'b0;
end

//w_binary_d
always @(*) w_binary_d = w_binary_q + (winc & !wfull);

//wptr_d
always @(*) wptr_d = (w_binary_d >> 1) ^ w_binary_d;

//w_binary_q
always @(posedge wclk, negedge rst_n) w_binary_q <= (!rst_n)? (0) : (w_binary_d);

//wptr
always @(posedge wclk, negedge rst_n) wptr <= (!rst_n)? (0) : (wptr_d);

//waddr
always @(*) waddr = w_binary_q[5:0];

//wfull
always @(posedge wclk, negedge rst_n) begin
    if(!rst_n)  wfull <= 1'b0;
    else        wfull <= ({~wptr_d[6:5],wptr_d[4:0]} == rptr_q) ? 1'b1 : 1'b0;
end

// NDFF
NDFF_BUS_syn #(.WIDTH(7)) NDFF_BUS_rptr(.D(rptr), .Q(rptr_q), .clk(wclk), .rst_n(rst_n));
NDFF_BUS_syn #(.WIDTH(7)) NDFF_BUS_wptr(.D(wptr), .Q(wptr_q), .clk(rclk), .rst_n(rst_n));

// Dual Port SRAM
DUAL_64X16X1BM1 u_dual_sram (
    .CKA(wclk),       .CKB(rclk),
    .WEAN(w_en_n),    .WEBN(1'b1),
    .CSA(1'b1),       .CSB(1'b1),
    .OEA(1'b1),       .OEB(1'b1),
    .A0(waddr[0]),    .A1(waddr[1]),    .A2(waddr[2]),    .A3(waddr[3]),    .A4(waddr[4]),    .A5(waddr[5]),
    .B0(raddr[0]),    .B1(raddr[1]),    .B2(raddr[2]),    .B3(raddr[3]),    .B4(raddr[4]),    .B5(raddr[5]),
    .DIA0(wdata[0]),    .DIA1(wdata[1]),    .DIA2(wdata[2]),    .DIA3(wdata[3]),    
    .DIA4(wdata[4]),    .DIA5(wdata[5]),    .DIA6(wdata[6]),    .DIA7(wdata[7]),    
    .DIA8(wdata[8]),    .DIA9(wdata[9]),    .DIA10(wdata[10]),  .DIA11(wdata[11]),  
    .DIA12(wdata[12]),  .DIA13(wdata[13]),  .DIA14(wdata[14]),  .DIA15(wdata[15]),
    .DIB0(1'b0),        .DIB1(1'b0),        .DIB2(1'b0),        .DIB3(1'b0),
    .DIB4(1'b0),        .DIB5(1'b0),        .DIB6(1'b0),        .DIB7(1'b0),
    .DIB8(1'b0),        .DIB9(1'b0),        .DIB10(1'b0),       .DIB11(1'b0),
    .DIB12(1'b0),       .DIB13(1'b0),       .DIB14(1'b0),       .DIB15(1'b0),
    .DOB0(rdata_d[0]),  .DOB1(rdata_d[1]),  .DOB2(rdata_d[2]),  .DOB3(rdata_d[3]),
    .DOB4(rdata_d[4]),  .DOB5(rdata_d[5]),  .DOB6(rdata_d[6]),  .DOB7(rdata_d[7]),
    .DOB8(rdata_d[8]),  .DOB9(rdata_d[9]),  .DOB10(rdata_d[10]),.DOB11(rdata_d[11]),
    .DOB12(rdata_d[12]),.DOB13(rdata_d[13]),.DOB14(rdata_d[14]),.DOB15(rdata_d[15])
);

endmodule
