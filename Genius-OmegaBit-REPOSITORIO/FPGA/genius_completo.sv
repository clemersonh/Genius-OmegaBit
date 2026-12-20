module genius_completo (
    input  wire       clk,
    input  wire       reset_n,
    input  wire [7:0] buttons,
    output wire [7:0] ledg,
    output wire       buzzer,
    output wire       tone
);

    // Estados originais da maquina do jogo
    localparam [2:0] SHOW_ON    = 3'd0;
    localparam [2:0] SHOW_GAP   = 3'd1;
    localparam [2:0] WAIT_INPUT = 3'd2;
    localparam [2:0] GAME_OVER  = 3'd3;
    localparam [2:0] VICTORY    = 3'd4;
    localparam [2:0] STARTUP    = 3'd5;

    // Clock de 50 MHz
    localparam [24:0] ON_TIME = 25'd20000000;
    localparam [23:0] GAP_TIME = 24'd10000000;
    localparam [18:0] DEBOUNCE_TIME = 19'd500000;

    reg [2:0] state;

    // Sequencia de ate 32 elementos, com 8 simbolos
    reg [2:0] seq_mem [0:31];

    reg [5:0] level;
    reg [5:0] show_index;
    reg [5:0] input_index;

    // Gerador pseudoaleatorio original
    reg [15:0] lfsr;

    reg [24:0] timer;
    reg [7:0] led_select;

    // Sincronizacao e antirrepique dos oito botoes
    reg [7:0] btn_sync1;
    reg [7:0] btn_sync2;
    reg [7:0] btn_stable;
    reg [7:0] btn_press;
    reg [18:0] debounce_count [0:7];

    // BUZZER inicial: nivel alto durante 1 segundo
    reg [26:0] buzzer_count;
    reg buzzer_reg;

    // Controlador do beep duplo de erro
    reg [24:0] error_count;
    reg error_active;
    reg game_over_d;
    reg error_buzzer_reg;

    // TONE: gerador das oito notas musicais
    reg [16:0] tone_count;
    reg tone_reg;
    reg [2:0] tone_note;
    reg [2:0] tone_note_d;
    reg [16:0] tone_half_period;
    reg tone_enable;

    integer i;

    // Divisores para Do4, Re4, Mi4, Fa4, Sol4, La4, Si4 e Do5.
    function [16:0] get_half_period;
        input [2:0] note;
        begin
            case (note)
                3'd0: get_half_period = 17'd95420;
                3'd1: get_half_period = 17'd85034;
                3'd2: get_half_period = 17'd75758;
                3'd3: get_half_period = 17'd71633;
                3'd4: get_half_period = 17'd63776;
                3'd5: get_half_period = 17'd56818;
                3'd6: get_half_period = 17'd50607;
                3'd7: get_half_period = 17'd47801;
                default: get_half_period = 17'd95420;
            endcase
        end
    endfunction

    // Seleciona a nota conforme a etapa do jogo.
    // Durante STARTUP, TONE permanece desligado.
    always @(*) begin
        tone_enable = 1'b0;
        tone_note = 3'd0;

        if (state == SHOW_ON) begin
            tone_enable = 1'b1;
            tone_note = seq_mem[show_index];
        end
        else if (state == WAIT_INPUT) begin
            if (!btn_stable[0]) begin
                tone_enable = 1'b1;
                tone_note = 3'd0;
            end
            else if (!btn_stable[1]) begin
                tone_enable = 1'b1;
                tone_note = 3'd1;
            end
            else if (!btn_stable[2]) begin
                tone_enable = 1'b1;
                tone_note = 3'd2;
            end
            else if (!btn_stable[3]) begin
                tone_enable = 1'b1;
                tone_note = 3'd3;
            end
            else if (!btn_stable[4]) begin
                tone_enable = 1'b1;
                tone_note = 3'd4;
            end
            else if (!btn_stable[5]) begin
                tone_enable = 1'b1;
                tone_note = 3'd5;
            end
            else if (!btn_stable[6]) begin
                tone_enable = 1'b1;
                tone_note = 3'd6;
            end
            else if (!btn_stable[7]) begin
                tone_enable = 1'b1;
                tone_note = 3'd7;
            end
        end
    end

    always @(*) begin
        tone_half_period = get_half_period(tone_note);
    end

    // BUZZER inicial: 1 segundo a 50 MHz
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            buzzer_count <= 27'd0;
            buzzer_reg <= 1'b0;
        end
        else if (buzzer_count < 27'd50000000) begin
            buzzer_count <= buzzer_count + 1'b1;
            buzzer_reg <= 1'b1;
        end
        else begin
            buzzer_reg <= 1'b0;
        end
    end

    // Beep duplo ao entrar em GAME_OVER
    // Primeiro beep: 150 ms
    // Intervalo: 100 ms
    // Segundo beep: 150 ms
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            error_count <= 25'd0;
            error_active <= 1'b0;
            game_over_d <= 1'b0;
            error_buzzer_reg <= 1'b0;
        end
        else begin
            game_over_d <= (state == GAME_OVER);

            if ((state == GAME_OVER) && !game_over_d) begin
                error_count <= 25'd0;
                error_active <= 1'b1;
                error_buzzer_reg <= 1'b1;
            end
            else if (error_active) begin
                if (error_count < 25'd7500000) begin
                    error_count <= error_count + 1'b1;
                    error_buzzer_reg <= 1'b1;
                end
                else if (error_count < 25'd12500000) begin
                    error_count <= error_count + 1'b1;
                    error_buzzer_reg <= 1'b0;
                end
                else if (error_count < 25'd20000000) begin
                    error_count <= error_count + 1'b1;
                    error_buzzer_reg <= 1'b1;
                end
                else begin
                    error_count <= 25'd0;
                    error_active <= 1'b0;
                    error_buzzer_reg <= 1'b0;
                end
            end
            else begin
                error_buzzer_reg <= 1'b0;
            end
        end
    end

    // Saida BUZZER combina beep inicial e beep duplo
    assign buzzer = buzzer_reg | error_buzzer_reg;

    // TONE: onda quadrada na frequencia da nota selecionada.
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            tone_count <= 17'd0;
            tone_reg <= 1'b0;
            tone_note_d <= 3'd0;
        end
        else if (!tone_enable) begin
            tone_count <= 17'd0;
            tone_reg <= 1'b0;
            tone_note_d <= tone_note;
        end
        else if (tone_note != tone_note_d) begin
            tone_count <= 17'd0;
            tone_reg <= 1'b0;
            tone_note_d <= tone_note;
        end
        else if (tone_count >= tone_half_period - 1'b1) begin
            tone_count <= 17'd0;
            tone_reg <= ~tone_reg;
        end
        else begin
            tone_count <= tone_count + 1'b1;
        end
    end

    assign tone = tone_enable ? tone_reg : 1'b0;

    // Botoes BT1-BT8 ativos em nivel baixo.
    // Antirrepique de aproximadamente 10 ms.
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            btn_sync1 <= 8'hFF;
            btn_sync2 <= 8'hFF;
            btn_stable <= 8'hFF;
            btn_press <= 8'h00;

            for (i = 0; i < 8; i = i + 1)
                debounce_count[i] <= 19'd0;
        end
        else begin
            btn_sync1 <= buttons;
            btn_sync2 <= btn_sync1;
            btn_press <= 8'h00;

            for (i = 0; i < 8; i = i + 1) begin
                if (btn_sync2[i] != btn_stable[i]) begin
                    if (debounce_count[i] >= DEBOUNCE_TIME - 1'b1) begin
                        btn_stable[i] <= btn_sync2[i];
                        debounce_count[i] <= 19'd0;

                        if (btn_stable[i] && !btn_sync2[i])
                            btn_press[i] <= 1'b1;
                    end
                    else begin
                        debounce_count[i] <= debounce_count[i] + 1'b1;
                    end
                end
                else begin
                    debounce_count[i] <= 19'd0;
                end
            end
        end
    end

    // Controle principal: maquina de estados original
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= STARTUP;
            level <= 6'd1;
            show_index <= 6'd0;
            input_index <= 6'd0;
            timer <= 25'd0;
            led_select <= 8'h00;
            lfsr <= 16'hACE1;
            seq_mem[0] <= 3'd0;
        end
        else begin
            case (state)

                // Beep inicial: aguarda o termino do BUZZER.
                // LEDs apagados e TONE desligado durante STARTUP.
                STARTUP: begin
                    led_select <= 8'h00;
                    timer <= 25'd0;

                    if (buzzer_count >= 27'd50000000)
                        state <= SHOW_ON;
                end

                // Apresenta um LED da sequencia
                SHOW_ON: begin
                    led_select <= 8'b00000001 << seq_mem[show_index];

                    if (timer >= ON_TIME - 1'b1) begin
                        timer <= 25'd0;
                        led_select <= 8'h00;
                        state <= SHOW_GAP;
                    end
                    else begin
                        timer <= timer + 1'b1;
                    end
                end

                // Intervalo entre os LEDs
                SHOW_GAP: begin
                    led_select <= 8'h00;

                    if (timer >= GAP_TIME - 1'b1) begin
                        timer <= 25'd0;

                        if (show_index + 1'b1 < level) begin
                            show_index <= show_index + 1'b1;
                            state <= SHOW_ON;
                        end
                        else begin
                            input_index <= 6'd0;
                            state <= WAIT_INPUT;
                        end
                    end
                    else begin
                        timer <= timer + 1'b1;
                    end
                end

                // Aguarda a resposta do jogador
                WAIT_INPUT: begin
                    led_select <= 8'h00;
                    timer <= 25'd0;

                    if (|btn_press) begin
                        if (btn_press ==
                            (8'b00000001 << seq_mem[input_index])) begin

                            if (input_index + 1'b1 >= level) begin
                                if (level < 6'd32) begin
                                    seq_mem[level] <= lfsr[2:0];

                                    lfsr <= {
                                        lfsr[14:0],
                                        lfsr[15] ^ lfsr[13] ^
                                        lfsr[12] ^ lfsr[10]
                                    };

                                    level <= level + 1'b1;
                                    show_index <= 6'd0;
                                    timer <= 25'd0;
                                    state <= SHOW_ON;
                                end
                                else begin
                                    state <= VICTORY;
                                end
                            end
                            else begin
                                input_index <= input_index + 1'b1;
                            end
                        end
                        else begin
                            state <= GAME_OVER;
                            led_select <= 8'hFF;
                        end
                    end
                end

                // Erro: acende os oito LEDs
                GAME_OVER: begin
                    led_select <= 8'hFF;
                end

                // Vitoria: acende os oito LEDs
                VICTORY: begin
                    led_select <= 8'hFF;
                end

                default: begin
                    state <= STARTUP;
                    timer <= 25'd0;
                    led_select <= 8'h00;
                end

            endcase
        end
    end

    // LEDs LedG1-LedG8 ativos em nivel alto
    assign ledg = led_select;

endmodule
