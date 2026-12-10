module stream_fifo #(parameter WIDTH = 8) (
    input  wire             clk, reset,
    input  wire             in_valid,
    output wire             in_ready,
    input  wire [WIDTH-1:0] in_data,
    output wire             out_valid,
    input  wire             out_ready,
    output wire [WIDTH-1:0] out_data
);
    reg [1:0] count;
    reg read_slot, write_slot;
    reg [WIDTH-1:0] storage [0:1];
    wire push = in_valid && in_ready;
    wire pop = out_valid && out_ready;

    assign in_ready = count != 2;
    assign out_valid = count != 0;
    assign out_data = storage[read_slot];

    always @(posedge clk) begin
        if (reset) begin
            count <= 0;
            read_slot <= 0;
            write_slot <= 0;
        end else begin
            if (push) begin
                storage[write_slot] <= in_data;
                write_slot <= !write_slot;
            end
            if (pop) read_slot <= !read_slot;
            case ({push, pop})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: ;
            endcase
        end
    end
endmodule
