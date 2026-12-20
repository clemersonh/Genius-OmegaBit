module genius_top (
    input  wire       clk,
    input  wire       reset_n,
    input  wire [3:0] buttons,
    input  wire [7:0] switches,
    output wire [7:0] leds,
    output wire [4:0] status_leds
);

    // PLL: entrada de 50 MHz e saida de 25 MHz
    wire clk_25;
    wire pll_locked;

    genius_pll pll (
        .clk_50(clk),
        .reset(~reset_n),
        .clk_25(clk_25),
        .locked(pll_locked)
    );

    // Reset assincrono e liberacao sincronizada
    wire reset_async_n = reset_n & pll_locked;
    reg [1:0] reset_sync;

    always @(posedge clk_25 or negedge reset_async_n) begin
        if (!reset_async_n)
            reset_sync <= 2'b00;
        else
            reset_sync <= {reset_sync[0], 1'b1};
    end

    wire core_reset_n = reset_sync[1];

    // Barramento da CPU
    wire [19:0] cpu_addr;
    wire [15:0] cpu_din;
    wire [15:0] cpu_dout;
    wire cpu_rd, cpu_wr, cpu_io, cpu_word;
    wire cpu_ready, cpu_inta;

    // Sinais de diagnostico
    wire cpu_running;
    wire cpu_bus_busy;
    wire mem_busy;

    // Respostas dos subsistemas
    wire [15:0] mem_din;
    wire mem_ready;
    wire [15:0] io_din;

    // CPU Z8086
    z8086 cpu (
        .clk(clk_25),
        .reset_n(core_reset_n),
        .addr(cpu_addr),
        .din(cpu_din),
        .dout(cpu_dout),
        .rd(cpu_rd),
        .wr(cpu_wr),
        .io(cpu_io),
        .word(cpu_word),
        .ready(cpu_ready),
        .intr(1'b0),
        .nmi(1'b0),
        .inta(cpu_inta),
        .cpu_running(cpu_running),
        .cpu_bus_busy(cpu_bus_busy)
    );

    // Memoria RAM e ROM
    memory_subsystem mem (
        .clk(clk_25),
        .reset_n(core_reset_n),
        .addr(cpu_addr),
        .dout(cpu_dout),
        .rd(cpu_rd),
        .wr(cpu_wr),
        .io(cpu_io),
        .word(cpu_word),
        .din(mem_din),
        .ready(mem_ready),
        .mem_busy(mem_busy)
    );

    // Periferico GENIUS
    wire [7:0] tone_select;
    wire [7:0] cpu_leds;
    wire [7:0] control;
    // Controle e estado do jogo Genius
    wire game_enable;
    reg  start_game;
    wire [7:0] game_leds;
    wire [9:0] game_score;
    wire [1:0] game_errors;
    wire [1:0] sound_event;
    wire game_active;
    wire game_victory;
    // Sincronizacao dos botoes de controle
    reg [3:0] buttons_sync1;
    reg [3:0] buttons_sync2;
    reg [3:0] buttons_previous;

    wire [3:0] button_press;

    assign button_press = buttons_previous & ~buttons_sync2;

    always @(posedge clk_25 or negedge core_reset_n) begin
        if (!core_reset_n) begin
            buttons_sync1 <= 4'b1111;
            buttons_sync2 <= 4'b1111;
            buttons_previous <= 4'b1111;
        end else begin
            buttons_sync1 <= buttons;
            buttons_sync2 <= buttons_sync1;
            buttons_previous <= buttons_sync2;
        end
    end
    // Seletor central dos programas
    localparam [1:0] MENU       = 2'd0;
    localparam [1:0] GENIUS     = 2'd1;
    localparam [1:0] AUTOGENIUS = 2'd2;
    localparam [1:0] TECLADO    = 2'd3;

    reg [1:0] program_mode;
    reg start_pending;

    assign game_enable = (program_mode == GENIUS);

    // Controle dos programas pelos botoes
    always @(posedge clk_25 or negedge core_reset_n) begin
        if (!core_reset_n) begin
            program_mode <= MENU;
            start_game <= 1'b0;
            start_pending <= 1'b0;
        end else begin
            start_game <= start_pending;
            start_pending <= 1'b0;

            if (button_press[3]) begin
                program_mode <= MENU;
                start_pending <= 1'b0;
            end
            else if (program_mode == MENU) begin
                if (button_press[0]) begin
                    program_mode <= GENIUS;
                    start_pending <= 1'b1;
                end
                else if (button_press[1]) begin
                    program_mode <= AUTOGENIUS;
                end
                else if (button_press[2]) begin
                    program_mode <= TECLADO;
                end
            end
        end
    end
    genius_io io_peripheral (
        .clk(clk_25),
        .reset_n(core_reset_n),
        .addr(cpu_addr),
        .dout(cpu_dout),
        .io(cpu_io),
        .rd(cpu_rd),
        .wr(cpu_wr),
        .din(io_din),
        .switches(switches),
        .leds(cpu_leds),
        .tone_select(tone_select),
        .control(control)
    );
    // Jogo Genius
    genius_game game (
        .clk(clk_25),
        .reset_n(core_reset_n),
        .game_enable(game_enable),
        .start_game(start_game),
        .switches(switches),
        .leds(game_leds),
        .score(game_score),
        .errors(game_errors),
        .sound_event(sound_event),
        .game_active(game_active),
        .victory(game_victory)
    );
    // Selecao dos LEDs conforme o programa ativo
    assign leds =
        (program_mode == GENIUS) ? game_leds :
        (program_mode == MENU)   ? 8'h00 :
                                   cpu_leds;
    // Selecao das respostas de memoria e E/S
    assign cpu_ready = cpu_io ? 1'b1 : mem_ready;
    assign cpu_din = cpu_io ? io_din : mem_din;

    // READY: 100 ms com clock de 25 MHz
    localparam [22:0] READY_DELAY_CYCLES = 23'd2_500_000;

    reg [22:0] ready_counter;
    reg fpga_ready;

    always @(posedge clk_25 or negedge core_reset_n) begin
        if (!core_reset_n) begin
            ready_counter <= 23'd0;
            fpga_ready <= 1'b0;
        end else if (!fpga_ready) begin
            if (ready_counter == READY_DELAY_CYCLES - 1'b1)
                fpga_ready <= 1'b1;
            else
                ready_counter <= ready_counter + 1'b1;
        end
    end

    // Indicadores logicos dos cinco LEDs
    assign status_leds[0] = ~fpga_ready;
    assign status_leds[1] = reset_n;
    assign status_leds[2] = ~mem_busy;
    assign status_leds[3] = ~cpu_running;
    assign status_leds[4] = ~cpu_bus_busy;

endmodule
