module Handshake_syn #(parameter WIDTH=32) (
    sclk,
    dclk,
    rst_n,
    sready,
    din,
    dbusy,
    sidle,
    dvalid,
    dout,

    flag_handshake_to_clk1,
    flag_clk1_to_handshake,

    flag_handshake_to_clk2,
    flag_clk2_to_handshake
);

input sclk, dclk;
input rst_n;
input sready;
input [WIDTH-1:0] din;
input dbusy;
output sidle;
output reg dvalid;
output reg [WIDTH-1:0] dout;

// You can change the input / output of the custom flag ports
output flag_handshake_to_clk1;
input  flag_clk1_to_handshake;

output flag_handshake_to_clk2;
input  flag_clk2_to_handshake;

// Remember:
//   Don't modify the signal name
reg sreq;
wire dreq;
reg dack;
wire sack;

reg [WIDTH-1:0] trans_data;
//------------------------------------------------------//
//                        DESIGN                        //
//------------------------------------------------------//
//---trans_data---//
always @(posedge sclk, negedge rst_n) begin
    if(!rst_n) trans_data <= 'd0;
    else begin
        if(sready) trans_data <= din;
        else trans_data <= trans_data;
    end
end
//---sidle---//
assign sidle = (sreq || sack) ? 1'b0 : 1'b1 ;
//---sreq---//
always @(posedge sclk, negedge rst_n) begin
    if(!rst_n)        sreq <= 1'b0;
    else if(sack)     sreq <= 1'b0; //get ack from
    else if(sready)   sreq <= 1'b1; //src data is ready
    else              sreq <= sreq; //hold
end
//---dack---//
always @(posedge dclk, negedge rst_n) begin
    if(!rst_n)  dack <= 1'b0;
    else        dack <= (dreq)? 1'b1 : 1'b0;
end
//---dvalid dout---//
always @ (posedge dclk, negedge rst_n) begin  
	if (!rst_n) begin 
		dout <= 0 ;
		dvalid <= 0 ;
	end
	else begin 
		if (dreq && !dbusy) begin 
			dout <= trans_data ;
			dvalid <= 1 ;
		end
		else begin 
			dout <= dout ;
			dvalid <= 0 ;
		end
	end
end

/*
//---sidle---//
always @(posedge sclk, negedge rst_n)begin
    if(!rst_n)                          sidle <= 1;
    else if (sready || sreq || sack)    sidle <= 0;
    else                                sidle <= 1;
end
//---sreq---//
always @(posedge sclk, negedge rst_n) begin
    if(!rst_n)        sreq <= 0;
    else if(sack)     sreq <= 1'b0; //get ack from dest, reset
    else if(sready)   sreq <= 1'b1; //src data is ready
    else              sreq <= sreq; //hold
end
//---dack---//
always @(posedge dclk, negedge rst_n) begin
    if(!rst_n)  dack <= 0;
    else        dack <= (dreq && !dbusy) ? (1) : (0); //@ if data is accepted
end
//---dvalid---//
always @(posedge dclk, negedge rst_n)begin
    if(!rst_n) dvalid <= 0;
    else dvalid <= (dreq && !dbusy && dack) ? 1 : 0 ;
end
//---dout---//
always @(posedge dclk, negedge rst_n) begin
    if(!rst_n)                dout <= 0;
    else if(dreq && !dbusy)   dout <= din ; //same if w/ dack, data is accepted
    else                      dout <= dout;
end
*/

NDFF_syn NDFF_req(.D(sreq), .Q(dreq), .clk(dclk), .rst_n(rst_n));
NDFF_syn NDFF_ack(.D(dack), .Q(sack), .clk(sclk), .rst_n(rst_n));

endmodule