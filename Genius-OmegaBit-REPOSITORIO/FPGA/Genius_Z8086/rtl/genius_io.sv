
module genius_io (
    input  wire       clk,
    input  wire       reset_n,

    // Interface com o barramento da CPU
    input  wire [19:0] addr,
    input  wire [15:0] dout,
    input  wire        io,
    input  wire        rd,
    input  wire        wr,

    output reg  [15:0] din,

    // Interface fisica do GENIUS
    input  wire [7:0] switches,
    output reg  [7:0] leds,
    output reg  [7:0] tone_select,
    output reg  [7:0] control
);

    // Registradores do GENIUS
    always @(posedge clk) begin
        if (!reset_n) begin
            leds        <= 8'h00;
            tone_select <= 8'h00;
            control     <= 8'h00;
        end else if (io && wr) begin
            case (addr[7:0])
                8'h20: leds        <= dout[7:0];
                8'h22: tone_select <= dout[7:0];
                8'h23: control     <= dout[7:0];
                default: ;
            endcase
        end
    end

    // Leitura das portas de E/S
    always @(*) begin
        din = 16'h0000;

        if (io && rd) begin
            case (addr[7:0])
                8'h20: din = {8'h00, leds};
                8'h21: din = {8'h00, switches};
                8'h22: din = {8'h00, tone_select};
                8'h23: din = {8'h00, control};
                default: din = 16'h0000;
            endcase
        end
    end

endmodule
