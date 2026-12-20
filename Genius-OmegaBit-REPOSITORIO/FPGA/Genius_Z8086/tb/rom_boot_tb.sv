
module rom_boot_tb;

    reg clk = 0;
    reg reset_n = 0;
    reg [19:0] addr = 20'hFFFF0;
    reg [15:0] dout = 16'h0000;
    reg rd = 0;
    reg wr = 0;
    reg io = 0;
    reg word = 0;

    wire [15:0] din;
    wire ready;

    memory_subsystem dut (
        .clk(clk),
        .reset_n(reset_n),
        .addr(addr),
        .dout(dout),
        .rd(rd),
        .wr(wr),
        .io(io),
        .word(word),
        .din(din),
        .ready(ready)
    );

    always #5 clk = ~clk;

    initial begin
        $display("INICIO DO TESTE DA ROM");

        repeat (2) @(negedge clk);
        reset_n = 1;

        @(negedge clk);
        rd = 1;

        @(negedge clk);
        rd = 0;

        wait (ready == 1);
        #1;

        if (din[7:0] == 8'hB8)
            $display("PASSOU: primeiro byte B8 no endereco FFFF0");
        else
            $display("FALHOU: esperado B8, recebido %02h", din[7:0]);

        $display("Dado lido: %04h", din);
        $display("FIM DO TESTE");
        $finish;
    end

endmodule
