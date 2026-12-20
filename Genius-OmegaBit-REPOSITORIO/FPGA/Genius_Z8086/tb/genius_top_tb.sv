
`timescale 1ns/1ps

module genius_top_tb;

    reg clk = 1'b0;
    reg reset_n = 1'b0;
    reg [7:0] switches = 8'hA5;

    wire [7:0] leds;

    always #5 clk = ~clk;

    genius_top dut (
        .clk(clk),
        .reset_n(reset_n),
        .switches(switches),
        .leds(leds)
    );

    initial begin
        $display("====================================");
        $display(" TESTE INTEGRADO: CPU + GENIUS");
        $display("====================================");

        // Mantem o processador em reset por alguns ciclos
        repeat (5) @(negedge clk);
        reset_n = 1'b1;

        // Aguarda a execucao do programa de boot
        repeat (400) @(negedge clk);

        $display("LEDs = %02h", leds);

        if (leds === 8'hA5) begin
            $display("PASSOU: CPU leu os interruptores e atualizou os LEDs");
            $display("RESULTADO FINAL: PASSOU");
        end else begin
            $display("FALHOU: LEDs esperados = A5h");
            $display("RESULTADO FINAL: FALHOU");
end

        $display("====================================");
        $finish;
    end

endmodule
