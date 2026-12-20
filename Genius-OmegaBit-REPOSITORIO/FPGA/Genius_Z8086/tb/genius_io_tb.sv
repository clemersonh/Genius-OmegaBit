
`timescale 1ns/1ps

module genius_io_tb;

    reg clk = 1'b0;
    reg reset_n = 1'b0;

    reg [19:0] addr = 20'h00000;
    reg [15:0] dout = 16'h0000;
    reg io = 1'b0;
    reg rd = 1'b0;
    reg wr = 1'b0;
    reg [7:0] switches = 8'hA5;

    wire [15:0] din;
    wire [7:0] leds;
    wire [7:0] tone_select;
    wire [7:0] control;

    always #5 clk = ~clk;

    genius_io dut (
        .clk(clk),
        .reset_n(reset_n),
        .addr(addr),
        .dout(dout),
        .io(io),
        .rd(rd),
        .wr(wr),
        .din(din),
        .switches(switches),
        .leds(leds),
        .tone_select(tone_select),
        .control(control)
    );

    initial begin
        $display("==================================");
        $display(" TESTE DO PERIFERICO GENIUS");
        $display("==================================");

        // Reset
        repeat (2) @(negedge clk);
        reset_n = 1'b1;
        @(negedge clk);

        if (leds !== 8'h00) begin
            $display("FALHOU: LEDs nao iniciaram em 00h");
            $finish;
        end

        // Escreve 55h na porta 20h
        addr = 20'h00020;
        dout = 16'h0055;
        io = 1'b1;
        wr = 1'b1;
        @(negedge clk);

        wr = 1'b0;
        io = 1'b0;

        if (leds !== 8'h55) begin
            $display("FALHOU: leds=%02h, esperado=55", leds);
            $finish;
        end

        $display("PASSOU: escrita 55h na porta 20h");

        // Leitura da porta 21h: interruptores
        addr = 20'h00021;
        io = 1'b1;
        rd = 1'b1;
        #1;

        if (din !== 16'h00A5) begin
            $display("FALHOU: switches lidos=%04h", din);
            $finish;
        end

        $display("PASSOU: leitura dos interruptores = A5h");

        rd = 1'b0;
        io = 1'b0;

        $display("RESULTADO FINAL: PASSOU");
        $display("==================================");
        $finish;
    end

endmodule
