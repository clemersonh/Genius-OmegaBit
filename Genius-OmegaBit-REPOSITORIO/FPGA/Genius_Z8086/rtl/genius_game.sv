module genius_game (
    input wire clk,
    input wire reset_n,
    input wire game_enable,
    input wire start_game,
    input wire [7:0] switches,
    output wire [7:0] leds,
    output reg [9:0] score,
    output reg [1:0] errors,
    output reg [1:0] sound_event,
    output reg game_active,
    output reg victory
);

localparam IDLE=0, SHOW_ON=1, SHOW_GAP=2,
           WAIT_INPUT=3, ERROR_PAUSE=4, VICTORY=5, SUCCESS_PAUSE=6;

reg [2:0] state;
reg [2:0] seq_mem [0:31];
reg [5:0] level, show_index, input_index;
reg [15:0] lfsr;
reg [23:0] timer;
reg [7:0] led_pattern;

reg [7:0] btn_sync1, btn_sync2, btn_stable, btn_press;
reg [17:0] debounce_count [0:7];

integer i;

assign leds = ~led_pattern;
localparam [17:0] DEBOUNCE_TIME = 18'd250000;

always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        btn_sync1 <= 8'hFF;
        btn_sync2 <= 8'hFF;
        btn_stable <= 8'hFF;
        btn_press <= 8'h00;

        for (i = 0; i < 8; i = i + 1)
            debounce_count[i] <= 18'd0;
    end
    else begin
        btn_sync1 <= switches;
        btn_sync2 <= btn_sync1;
        btn_press <= 8'h00;

        for (i = 0; i < 8; i = i + 1) begin
            if (btn_sync2[i] != btn_stable[i]) begin
                if (debounce_count[i] >= DEBOUNCE_TIME - 1'b1) begin
                    btn_stable[i] <= btn_sync2[i];
                    debounce_count[i] <= 18'd0;

                    if (btn_stable[i] && !btn_sync2[i])
                        btn_press[i] <= 1'b1;
                end
                else begin
                    debounce_count[i] <= debounce_count[i] + 1'b1;
                end
            end
            else begin
                debounce_count[i] <= 18'd0;
            end
        end
    end
end
localparam [23:0] ON_TIME = 24'd10000000;
localparam [22:0] GAP_TIME = 23'd5000000;
localparam [23:0] ERROR_TIME = 24'd12500000;

always @(posedge clk or negedge reset_n) begin
    if (!reset_n) begin
        state <= IDLE;
        level <= 6'd1;
        show_index <= 6'd0;
        input_index <= 6'd0;
        timer <= 24'd0;
        led_pattern <= 8'h00;
        lfsr <= 16'hACE1;
        score <= 10'd0;
        errors <= 2'd0;
        sound_event <= 2'd0;
        game_active <= 1'b0;
        victory <= 1'b0;
        seq_mem[0] <= 3'd0;
    end
    else begin
        sound_event <= 2'd0;

        if (!game_enable) begin
            state <= IDLE;
            level <= 6'd1;
            show_index <= 6'd0;
            input_index <= 6'd0;
            timer <= 24'd0;
            led_pattern <= 8'h00;
            score <= 10'd0;
            errors <= 2'd0;
            game_active <= 1'b0;
            victory <= 1'b0;
        end
        else begin
            case (state)
            IDLE: begin
                led_pattern <= 8'h00;
                timer <= 24'd0;
                game_active <= 1'b0;

                if (start_game) begin
                    level <= 6'd1;
                    show_index <= 6'd0;
                    input_index <= 6'd0;
                    score <= 10'd0;
                    errors <= 2'd0;
                    victory <= 1'b0;
                    game_active <= 1'b1;

                    seq_mem[0] <= lfsr[2:0];
                    state <= SHOW_ON;
                end
            end

            SHOW_ON: begin
                led_pattern <= 8'b00000001 << seq_mem[show_index];

                if (timer >= ON_TIME - 1'b1) begin
                    timer <= 24'd0;
                    led_pattern <= 8'h00;
                    state <= SHOW_GAP;
                end
                else begin
                    timer <= timer + 1'b1;
                end
            end

            SHOW_GAP: begin
                led_pattern <= 8'h00;

                if (timer >= GAP_TIME - 1'b1) begin
                    timer <= 24'd0;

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
            WAIT_INPUT: begin
                led_pattern <= 8'h00;
                timer <= 24'd0;

                if (|btn_press) begin
                    if (btn_press ==
                        (8'b00000001 << seq_mem[input_index])) begin

                        sound_event <= 2'd1;
                        timer <= 24'd0;
                        state <= SUCCESS_PAUSE;
                    end
                    else begin
                        if (errors < 2'd3)
                            errors <= errors + 1'b1;

                        sound_event <= 2'd2;
                        timer <= 24'd0;
                        led_pattern <= 8'hFF;
                        state <= ERROR_PAUSE;
                    end
                end
            end

            SUCCESS_PAUSE: begin
                led_pattern <= 8'h00;

                if (timer >= ERROR_TIME - 1'b1) begin
                    timer <= 24'd0;

                    if (input_index + 1'b1 >= level) begin
                        score <= score + level;

                        if (level < 6'd32) begin
                            seq_mem[level] <= lfsr[2:0];

                            lfsr <= {
                                lfsr[14:0],
                                lfsr[15] ^ lfsr[13] ^
                                lfsr[12] ^ lfsr[10]
                            };

                            level <= level + 1'b1;
                            show_index <= 6'd0;
                            input_index <= 6'd0;
                            state <= SHOW_ON;
                        end
                        else begin
                            victory <= 1'b1;
                            sound_event <= 2'd3;
                            state <= VICTORY;
                        end
                    end
                    else begin
                        input_index <= input_index + 1'b1;
                        state <= WAIT_INPUT;
                    end
                end
                else begin
                    timer <= timer + 1'b1;
                end
            end
            ERROR_PAUSE: begin
                led_pattern <= 8'hFF;

                if (timer >= ERROR_TIME - 1'b1) begin
                    timer <= 24'd0;
                    led_pattern <= 8'h00;

                    if (errors >= 2'd3) begin
                        level <= 6'd1;
                        show_index <= 6'd0;
                        input_index <= 6'd0;
                        score <= 10'd0;
                        errors <= 2'd0;

                        lfsr <= {
                            lfsr[14:0],
                            lfsr[15] ^ lfsr[13] ^
                            lfsr[12] ^ lfsr[10]
                        };

                        seq_mem[0] <= lfsr[2:0];
                    end
                    else begin
                        show_index <= 6'd0;
                    end

                    state <= SHOW_ON;
                end
                else begin
                    timer <= timer + 1'b1;
                end
            end

            VICTORY: begin
                led_pattern <= 8'hFF;
                game_active <= 1'b0;
                victory <= 1'b1;
            end

            default: begin
                state <= IDLE;
                timer <= 24'd0;
                led_pattern <= 8'h00;
            end

            endcase
        end
    end
end

endmodule
