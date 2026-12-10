module uart_tb;
    localparam BIT_CLKS = 16;
    reg CLK = 0, BTN_N = 0, RX = 1;
    wire TX;
    always #5 CLK = !CLK;
    icebreaker #(.BIT_CLKS(BIT_CLKS)) dut (.*);

    task send(input [7:0] byte_value);
        integer i;
        begin
            RX = 0;
            repeat (BIT_CLKS) @(negedge CLK);
            for (i = 0; i < 8; i = i + 1) begin
                RX = byte_value[i];
                repeat (BIT_CLKS) @(negedge CLK);
            end
            RX = 1;
            repeat (BIT_CLKS) @(negedge CLK);
        end
    endtask

    task check_reply(input [47:0] expected);
        integer b, i;
        reg [47:0] actual;
        begin
            for (b = 0; b < 6; b = b + 1) begin
                @(negedge TX);
                repeat (BIT_CLKS + BIT_CLKS/2) @(negedge CLK);
                for (i = 0; i < 8; i = i + 1) begin
                    actual[8*b+i] = TX;
                    repeat (BIT_CLKS) @(negedge CLK);
                end
                if (!TX) $fatal(1, "missing UART stop bit");
            end
            if (actual !== expected) $fatal(1, "UART reply %h expected %h", actual, expected);
        end
    endtask

    task exchange(input [31:0] request_value, input [47:0] expected);
        begin
            fork
                begin
                    send(request_value[7:0]); send(request_value[15:8]);
                    send(request_value[23:16]); send(request_value[31:24]);
                end
                check_reply(expected);
            join
        end
    endtask

    initial begin
        repeat (4) @(negedge CLK);
        BTN_N = 1;
        repeat (4) @(negedge CLK);
        exchange(32'h03000000, 48'h00012c_00_0000);
        exchange(32'h09040001, 48'hfffd84_00_0001);
        exchange(32'hff040001, 48'hfffd84_03_0001);
        BTN_N = 0;
        repeat (4) @(negedge CLK);
        BTN_N = 1;
        repeat (4) @(negedge CLK);
        exchange(32'h01070000, 48'hffff95_00_0000);
        $display("UART: four byte-exact replies, including retry and reset");
        $finish;
    end

    initial begin
        repeat (20000) @(posedge CLK);
        $fatal(1, "UART test timed out");
    end
endmodule
