module uart_rx #(parameter BIT_CLKS = 104) (
    input wire clk, reset, rx,
    output reg [7:0] data,
    output reg valid, error
);
    localparam TIMER_BITS = $clog2(BIT_CLKS);
    reg rx_meta, rx_sync;
    reg [TIMER_BITS-1:0] timer;
    reg [3:0] phase;

    always @(posedge clk) begin
        rx_meta <= rx;
        rx_sync <= rx_meta;
        valid <= 0;
        error <= 0;
        if (reset) begin
            timer <= 0;
            phase <= 0;
        end else if (phase == 0) begin
            if (!rx_sync) begin
                timer <= TIMER_BITS'(BIT_CLKS/2 - 1);
                phase <= 1;
            end
        end else if (timer != 0) begin
            timer <= timer - 1'b1;
        end else begin
            timer <= TIMER_BITS'(BIT_CLKS - 1);
            if (phase == 1 && rx_sync) begin
                phase <= 0;
            end else if (phase == 10) begin
                valid <= rx_sync;
                error <= !rx_sync;
                phase <= 0;
            end else begin
                if (phase > 1) data <= {rx_sync, data[7:1]};
                phase <= phase + 1'b1;
            end
        end
    end
endmodule

module uart_tx #(parameter BIT_CLKS = 104) (
    input wire clk, reset,
    input wire [7:0] data,
    input wire valid,
    output wire ready, tx
);
    localparam TIMER_BITS = $clog2(BIT_CLKS);
    reg [TIMER_BITS-1:0] timer;
    reg [9:0] frame;
    reg [3:0] bits_left;

    assign ready = bits_left == 0;
    assign tx = ready || frame[0];

    always @(posedge clk) begin
        if (reset) begin
            timer <= 0;
            bits_left <= 0;
            frame <= '1;
        end else if (ready) begin
            if (valid) begin
                frame <= {1'b1, data, 1'b0};
                bits_left <= 10;
                timer <= TIMER_BITS'(BIT_CLKS - 1);
            end
        end else if (timer != 0) begin
            timer <= timer - 1'b1;
        end else begin
            frame <= {1'b1, frame[9:1]};
            bits_left <= bits_left - 1'b1;
            timer <= TIMER_BITS'(BIT_CLKS - 1);
        end
    end
endmodule
