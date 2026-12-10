module book_tb;
    localparam COUNT = 70000;
    reg clk = 0, reset = 1;
    always #5 clk = !clk;

    reg in_valid = 0, out_ready = 0;
    reg [31:0] in_data;
    wire in_ready, out_valid;
    wire [47:0] out_data;
    book dut (.*);

    reg [31:0] requests [0:COUNT-1];
    reg [47:0] expected [0:COUNT-1];
    reg hold = 0, sent = 0, stalled = 0;
    reg [47:0] held_data;
    reg [31:0] rng = 32'hafc81485;
    integer fd, i, accepted = 0, received = 0, cycles = 0, stalls = 0;

    initial begin
        fd = $fopen("build/vectors.txt", "r");
        if (!fd) $fatal(1, "cannot open fixture");
        for (i = 0; i < COUNT; i = i + 1)
            if ($fscanf(fd, "%h %h\n", requests[i], expected[i]) != 2)
                $fatal(1, "fixture ended at %0d", i);
        $fclose(fd);

        repeat (2) @(negedge clk);
        reset = 0;
        while (received < COUNT && cycles < COUNT * 12) begin
            rng = {rng[30:0], rng[31] ^ rng[21] ^ rng[1] ^ rng[0]};
            out_ready = rng[3:2] != 0;
            in_valid = accepted < COUNT && (hold || rng[1:0] != 0);
            if (in_valid) in_data = requests[accepted];

            @(posedge clk);
            if (stalled && (!out_valid || out_data !== held_data))
                $fatal(1, "response changed while stalled");
            stalled = out_valid && !out_ready;
            if (stalled) begin
                held_data = out_data;
                stalls = stalls + 1;
            end
            sent = in_valid && in_ready;
            hold = in_valid && !sent;
            if (out_valid && out_ready) begin
                if (received >= accepted || out_data !== expected[received])
                    $fatal(1, "response %0d: got %h want %h", received, out_data, expected[received]);
                received = received + 1;
            end
            if (sent) accepted = accepted + 1;
            cycles = cycles + 1;
            @(negedge clk);
        end
        out_ready = 1;
        in_valid = 0;
        if (received != COUNT || stalls == 0) $fatal(1, "incomplete test");
        repeat (3) begin
            @(posedge clk);
            if (out_valid) $fatal(1, "extra response");
        end
        $display("matched %0d requests, %0d stalled response cycles, %0d total cycles", received, stalls, cycles);
        $finish;
    end
endmodule
