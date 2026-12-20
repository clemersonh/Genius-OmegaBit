
`timescale 1ns/1ps

module memory_subsystem_tb;

    reg clk;
    reg reset_n;

    reg  [19:0] addr;
    reg  [15:0] dout;
    reg         rd;
    reg         wr;
    reg         io;
    reg         word;

    wire [15:0] din;
    wire        ready;

    integer tests_passed;

    memory_subsystem dut (
        .clk     (clk),
        .reset_n (reset_n),
        .addr    (addr),
        .dout    (dout),
        .rd      (rd),
        .wr      (wr),
        .io      (io),
        .word    (word),
        .din     (din),
        .ready   (ready)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task write_byte;
        input [19:0] a;
        input [7:0] data;
        begin
            @(negedge clk);
            addr = a;
            dout = {8'h00, data};
            io = 1'b0;
            word = 1'b0;
            wr = 1'b1;
            rd = 1'b0;

            @(negedge clk);
            wr = 1'b0;

            wait (ready === 1'b1);
            @(negedge clk);
        end
    endtask

    task read_byte;
        input [19:0] a;
        input [7:0] expected;
        begin
            @(negedge clk);
            addr = a;
            io = 1'b0;
            word = 1'b0;
            rd = 1'b1;
            wr = 1'b0;

            @(negedge clk);
            rd = 1'b0;

            wait (ready === 1'b1);
            #1;

            if (din[7:0] !== expected)
                $fatal(1,
                    "FALHA: endereco %05h, esperado %02h, recebido %02h",
                    a, expected, din[7:0]);

            tests_passed = tests_passed + 1;
            $display("PASSOU: endereco %05h, dado %02h",
                     a, din[7:0]);

            @(negedge clk);
        end
    endtask

    task write_word;
        input [19:0] a;
        input [15:0] data;
        begin
            @(negedge clk);
            addr = a;
            dout = data;
            io = 1'b0;
            word = 1'b1;
            wr = 1'b1;
            rd = 1'b0;

            @(negedge clk);
            wr = 1'b0;

            wait (ready === 1'b1);
            @(negedge clk);
        end
    endtask

    task read_word;
        input [19:0] a;
        input [15:0] expected;
        begin
            @(negedge clk);
            addr = a;
            io = 1'b0;
            word = 1'b1;
            rd = 1'b1;
            wr = 1'b0;

            @(negedge clk);
            rd = 1'b0;

            wait (ready === 1'b1);
            #1;

            if (din !== expected)
                $fatal(1,
                    "FALHA: palavra em %05h, esperado %04h, recebido %04h",
                    a, expected, din);

            tests_passed = tests_passed + 1;
            $display("PASSOU: palavra em %05h, dado %04h",
                     a, din);

            @(negedge clk);
        end
    endtask

    initial begin
        tests_passed = 0;

        reset_n = 1'b0;
        addr = 20'h00000;
        dout = 16'h0000;
        rd = 1'b0;
        wr = 1'b0;
        io = 1'b0;
        word = 1'b0;

        repeat (3) @(negedge clk);
        reset_n = 1'b1;

        $display("INICIO DOS TESTES DA RAM");

        write_byte(20'h00100, 8'hA5);
        read_byte (20'h00100, 8'hA5);

        write_byte(20'h00101, 8'h5A);
        read_byte (20'h00101, 8'h5A);

        write_word(20'h00110, 16'h1234);
        read_word (20'h00110, 16'h1234);

        // Testes adicionais: limites e isolamento da RAM
        write_byte(20'h00000, 8'h3C);
        write_byte(20'h01FFF, 8'hC7);

        read_byte(20'h00000, 8'h3C);
        read_byte(20'h01FFF, 8'hC7);

        // Confirmar que os dados anteriores continuam intactos
        read_byte(20'h00100, 8'hA5);
        read_byte(20'h00101, 8'h5A);

        // Testes da ROM de 8 KiB
        $display("INICIO DOS TESTES DA ROM");

        // Primeiro endereco da ROM
        read_byte(20'hFE000, 8'hFF);

        // Endereco do vetor de reset do processador
        read_byte(20'hFFFF0, 8'hBA);

        // Tentar escrever na ROM: o conteudo deve permanecer FF
        write_byte(20'hFFFF0, 8'h00);
        read_byte(20'hFFFF0, 8'hBA);

        // Verificar tambem o ultimo endereco da ROM
        read_byte(20'hFFFFF, 8'hFF);

        $display("RESULTADO: %0d testes aprovados", tests_passed);
        $display("SIMULACAO CONCLUIDA");
        $finish;
    end

    initial begin
        #1000;
        $fatal(1, "FALHA: tempo limite excedido");
    end

endmodule
