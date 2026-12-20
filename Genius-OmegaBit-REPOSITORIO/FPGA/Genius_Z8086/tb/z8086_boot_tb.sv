
`timescale 1ns/1ps

module z8086_boot_tb;

    reg clk = 0;
    reg reset_n = 0;

    reg [7:0] switches = 8'hA5;
    wire [7:0] leds;

    wire [19:0] addr;
    wire [15:0] dout;
    wire [15:0] din;
    wire rd, wr, io, word, inta;
    wire ready;

    wire [15:0] mem_din;
    wire mem_ready;
    wire [15:0] io_din;
    wire [7:0] tone_select;
    wire [7:0] control;

    // Processador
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

    // Memoria RAM e ROM
    memory_subsystem mem (
        .clk(clk),
        .reset_n(reset_n),
        .addr(addr),
        .dout(dout),
        .rd(rd),
        .wr(wr),
        .io(io),
        .word(word),
        .din(mem_din),
        .ready(mem_ready)
    );

    // Periferico GENIUS
    genius_io io_peripheral (
        .clk(clk),
        .reset_n(reset_n),
        .addr(addr),
        .dout(dout),
        .io(io),
        .rd(rd),
        .wr(wr),
        .din(io_din),
        .switches(switches),
        .leds(leds),
        .tone_select(tone_select),
        .control(control)
    );

    // Selecao das respostas
    assign ready = io ? 1'b1 : mem_ready;
    assign din = io ? io_din : mem_din;

    always #5 clk = ~clk;

    // Monitor de diagnostico
    always @(posedge clk) begin
        if (reset_n) begin
            if (rd || wr || ready || cpu.FC || cpu.SC) begin
                $display(
                    "T=%0t ADDR=%05h IO=%b RD=%b WR=%b READY=%b DIN=%04h DOUT=%04h IP=%04h IR=%02h LEDS=%02h",
                    $time, addr, io, rd, wr, ready,
                    din, dout, cpu.IP, cpu.IR, leds
                );
            end
        end
    end

    initial begin
        $display("========================================");
        $display(" TESTE INTEGRADO: Z8086 + MEMORIA + IO");
        $display("========================================");

        repeat (4) @(negedge clk);
        reset_n = 1;

        // Aguarda a execucao do programa de ROM
        repeat (100) @(negedge clk);

        $display("----------------------------------------");
        $display("AX          = %04h", cpu.AX);
        $display("IP          = %04h", cpu.IP);
        $display("LEDs        = %02h", leds);
        $display("Switches    = %02h", switches);
        $display("not_halted  = %b", cpu.not_halted);

        if (leds === 8'hA5)
            $display("PASSOU: LEITURA E ESCRITA DE I/O");
        else
            $display("FALHOU: LEDs diferentes de A5h");

        if (cpu.not_halted === 1'b0)
            $display("PASSOU: HLT reconhecido");
        else
            $display("FALHOU: HLT ainda nao reconhecido");

        if ((leds === 8'hA5) &&
            (cpu.not_halted === 1'b0))
            $display("RESULTADO FINAL: PASSOU");
        else
            $display("RESULTADO FINAL: FALHOU");

        $display("========================================");
        $finish;
    end

endmodule
