module book (
    input  wire        clk, reset,
    input  wire        in_valid,
    output wire        in_ready,
    input  wire [31:0] in_data,
    output wire        out_valid,
    input  wire        out_ready,
    output wire [47:0] out_data
);
    reg [15:0] expected;
    reg seen;
    reg [14:0] notional [0:7];
    reg signed [18:0] imbalance;
    wire [15:0] sequence_id = in_data[15:0];
    wire [2:0] slot = in_data[18:16];
    wire [7:0] quantity = in_data[31:24];
    wire [6:0] price = 7'd100 + {4'b0, slot};
    wire [14:0] amount = quantity * price;
    wire signed [18:0] delta = $signed({4'b0, amount}) - $signed({4'b0, notional[slot]});
    wire signed [18:0] updated = slot[2] ? imbalance - delta : imbalance + delta;
    wire [1:0] status = |in_data[23:19] ? 2'd2 :
                        sequence_id == expected ? 2'd0 :
                        (seen && sequence_id == expected - 16'd1) ? 2'd3 : 2'd1;
    wire signed [23:0] response_value = status == 0 ? {{5{updated[18]}}, updated}
                                                 : {{5{imbalance[18]}}, imbalance};
    integer i;

    stream_fifo #(.WIDTH(48)) replies (
        .clk(clk), .reset(reset), .in_valid(in_valid), .in_ready(in_ready),
        .in_data({response_value, 6'b0, status, sequence_id}),
        .out_valid(out_valid), .out_ready(out_ready), .out_data(out_data)
    );

    always @(posedge clk) begin
        if (reset) begin
            seen <= 0;
            expected <= 0;
            imbalance <= 0;
            for (i = 0; i < 8; i = i + 1) notional[i] <= 0;
        end else if (in_valid && in_ready && status == 0) begin
            seen <= 1;
            expected <= expected + 1'b1;
            notional[slot] <= amount;
            imbalance <= updated;
        end
    end
endmodule
