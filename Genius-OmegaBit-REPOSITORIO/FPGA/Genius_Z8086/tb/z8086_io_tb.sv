
`timescale 1ns/1ps

module z8086_io_tb;

    reg clk = 1'b0;
    reg reset_n = 1'b0;

    wire [19:0] addr;
    wire [15:0] din;
    wire [15:0] dout;
    wire wr;
    wire rd;
    wire io;
    wire word;
    wire ready;
    wire inta;

    reg io_write_seen = 1'b0;
    reg [19:0] io_write_addr = 20'h00000;
    reg [15:0] io_write_data = 16'h0000;

    // Clock de 10 ns
    always #5 clk = ~clk;

    // Processador Z8086
    z8086 cpu (
        .clk(clk),
        .reset_n(reset_n),
        .addr(addr),
        .din(din),
        .dout(dout),
        .wr(wr),
        .rd(rd),
        .io(io),
        .word(word),
        .ready(ready),
        .intr(1'b0),
        .nmi(1'b0),
        .inta(inta)
    );

    // Memoria RAM/ROM
    memory_subsystem mem (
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

    // Observa escritas nas portas de E/S
    always @(negedge clk) begin
        if (reset_n && io && wr) begin
            io_write_seen = 1'b1;
            io_write_addr = addr;
            io_write_data = dout;

            $display(
                "ESCRITA E/S: endereco=%05h dado=%04h",
                addr, dout
            );
        end
    end

    initial begin
        $display("====================================");
        $display(" TESTE Z8086 - INSTRUCAO OUT DX,AL");
        $display("====================================");

        repeat (5) @(negedge clk);
        reset_n = 1'b1;

        // Tempo para executar o programa
        repeat (300) @(negedge clk);

        if (io_write_seen &&
            io_write_addr[7:0] == 8'h20 &&
            io_write_data[7:0] == 8'h55) begin

            $display("PASSOU: porta 20h recebeu 55h");
            $display("RESULTADO FINAL: PASSOU");

        end else begin

            $display("FALHOU: escrita esperada nao detectada");
            $display("io_write_seen = %b", io_write_seen);
            $display("ultimo endereco = %05h", io_write_addr);
            $display("ultimo dado = %04h", io_write_data);
            $display("RESULTADO FINAL: FALHOU");

        end

        $display("====================================");
        $finish;
    end

endmodule
