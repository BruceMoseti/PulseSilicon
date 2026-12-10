module icebreaker #(parameter BIT_CLKS = 104) (
    input wire CLK, BTN_N, RX,
    output wire TX
);
    reg [1:0] release_reset = 0;
    always @(posedge CLK) release_reset <= {release_reset[0], BTN_N};
    wire reset = !release_reset[1];

    wire [7:0] rx_data;
    wire rx_valid, rx_error, in_ready, out_valid, tx_ready;
    reg [31:0] request;
    reg [1:0] rx_count;
    reg pending;
    wire [47:0] reply;
    reg [47:0] sending;
    reg [2:0] remaining;

    uart_rx #(.BIT_CLKS(BIT_CLKS)) rx (.clk(CLK), .reset(reset), .rx(RX),
        .data(rx_data), .valid(rx_valid), .error(rx_error));
    book engine (.clk(CLK), .reset(reset), .in_valid(pending), .in_ready(in_ready),
        .in_data(request), .out_valid(out_valid), .out_ready(remaining == 0), .out_data(reply));
    uart_tx #(.BIT_CLKS(BIT_CLKS)) tx (.clk(CLK), .reset(reset), .tx(TX),
        .data(sending[7:0]), .valid(remaining != 0), .ready(tx_ready));

    always @(posedge CLK) begin
        if (reset) begin
            rx_count <= 0;
            pending <= 0;
            remaining <= 0;
        end else begin
            if (pending && in_ready) pending <= 0;
            if (rx_error) rx_count <= 0;
            else if (rx_valid && !pending) begin
                request <= {rx_data, request[31:8]};
                rx_count <= rx_count + 1'b1;
                if (rx_count == 3) pending <= 1;
            end
            if (remaining == 0 && out_valid) begin
                sending <= reply;
                remaining <= 6;
            end else if (remaining != 0 && tx_ready) begin
                sending <= {8'b0, sending[47:8]};
                remaining <= remaining - 1'b1;
            end
        end
    end
endmodule
