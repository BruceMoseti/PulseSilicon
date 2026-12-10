module fifo_formal(input wire clk);
    (* anyseq *) reg reset, in_valid, out_ready;
    (* anyseq *) reg [7:0] in_data;
    wire in_ready, out_valid;
    wire [7:0] out_data;
    stream_fifo dut (.*);

    reg started = 0;
    reg [1:0] size;
    reg [7:0] first, second;
    wire push = in_ready && in_valid;
    wire pop = out_ready && out_valid;

    always @(posedge clk) begin
        started <= 1;
        if (!started) assume(reset);
        if (started) begin
            assert(size <= 2);
            assert(out_valid == (size != 0));
            assert(in_ready == (size < 2));
            if (out_valid) assert(out_data == first);
        end
        if (reset) size <= 0;
        else case ({push, pop})
            2'b10: begin
                if (size == 0) first <= in_data;
                else second <= in_data;
                size <= size + 1;
            end
            2'b01: begin
                first <= second;
                size <= size - 1;
            end
            2'b11: first <= in_data; // Simultaneous transfer is possible only at size 1.
            default: ;
        endcase
    end
endmodule
