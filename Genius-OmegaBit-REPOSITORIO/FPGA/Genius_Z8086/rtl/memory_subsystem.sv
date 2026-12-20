module memory_subsystem (
    input  wire        clk,
    input  wire        reset_n,

    input  wire [19:0] addr,
    input  wire [15:0] dout,
    input  wire        rd,
    input  wire        wr,
    input  wire        io,
    input  wire        word,

    output reg  [15:0] din,
    output reg         ready,
    output wire        mem_busy
);

    // 8 KiB RAM: 00000h to 01FFFh
    (* ramstyle = "M9K" *)
    reg [7:0] ram [0:8191];

    // 8 KiB ROM: FE000h to FFFFFh
    (* ramstyle = "M9K" *)
    reg [15:0] rom [0:4095];

    reg [7:0]  ram_q;
    reg [7:0]  ram_low;
    reg [15:0] rom_q;

    localparam [3:0]
        IDLE               = 4'd0,
        DECODE             = 4'd1,
        RAM_FIRST          = 4'd2,
        RAM_WRITE_SECOND   = 4'd3,
        RAM_READ_SECOND    = 4'd4,
        RAM_READ_BYTE_DONE = 4'd5,
        RAM_READ_WORD_DONE = 4'd6,
        ROM_ACCESS         = 4'd7,
        ROM_RETURN         = 4'd8;

    reg [3:0] state;

    // Diagnostic output for onboard FPGA LED
    assign mem_busy = (state != IDLE);

    reg [19:0] req_addr;
    reg [15:0] req_dout;
    reg        req_rd;
    reg        req_wr;
    reg        req_io;
    reg        req_word;

    wire ram_selected =
        (req_addr[19:13] == 7'b0000000);

    wire rom_selected =
        (req_addr[19:13] == 7'b1111111);

    // RAM physical address
    wire ram_second_byte =
        (state == RAM_WRITE_SECOND) ||
        (state == RAM_READ_SECOND);

    wire [12:0] ram_addr =
        ram_second_byte
        ? (req_addr[12:0] + 13'd1)
        : req_addr[12:0];

    // RAM write port
    wire ram_write_enable =
        ((state == RAM_FIRST) && req_wr) ||
        (state == RAM_WRITE_SECOND);

    wire [7:0] ram_write_data =
        (state == RAM_WRITE_SECOND)
        ? req_dout[15:8]
        : req_dout[7:0];

    // RAM synchronous read port
    wire ram_read_enable =
        ((state == RAM_FIRST) && req_rd) ||
        (state == RAM_READ_SECOND);

    always @(posedge clk) begin
        if (ram_write_enable)
            ram[ram_addr] <= ram_write_data;

        if (ram_read_enable)
            ram_q <= ram[ram_addr];
    end

    // ROM initialization
    initial begin
        $readmemh("rom/rom_init_16.hex", rom);
    end

    // ROM dedicated synchronous read port
    wire rom_read_enable = (state == ROM_ACCESS) && req_rd;
    wire [11:0] rom_addr = req_addr[12:1];

    always @(posedge clk) begin
        if (rom_read_enable)
            rom_q <= rom[rom_addr];
    end

    // Main memory controller
    always @(posedge clk) begin
        if (!reset_n) begin
            state    <= IDLE;
            req_addr <= 20'h00000;
            req_dout <= 16'h0000;
            req_rd   <= 1'b0;
            req_wr   <= 1'b0;
            req_io   <= 1'b0;
            req_word <= 1'b0;
            ram_low  <= 8'h00;
            din      <= 16'h0000;
            ready    <= 1'b0;
        end else begin
            ready <= 1'b0;

            case (state)

                IDLE: begin
                    if (!io && (rd || wr)) begin
                        req_addr <= addr;
                        req_dout <= dout;
                        req_rd   <= rd;
                        req_wr   <= wr;
                        req_io   <= io;
                        req_word <= word;
                        state    <= DECODE;
                    end
                end

                DECODE: begin
                    if (!req_io && ram_selected) begin
                        state <= RAM_FIRST;
                    end else if (!req_io && rom_selected) begin
                        state <= ROM_ACCESS;
                    end else begin
                        if (req_rd)
                            din <= 16'h0000;

                        ready <= 1'b1;
                        state <= IDLE;
                    end
                end

                RAM_FIRST: begin
                    if (req_wr) begin
                        if (req_word &&
                            (req_addr[12:0] != 13'h1FFF)) begin
                            state <= RAM_WRITE_SECOND;
                        end else begin
                            ready <= 1'b1;
                            state <= IDLE;
                        end
                    end else if (req_rd) begin
                        if (req_word &&
                            (req_addr[12:0] != 13'h1FFF)) begin
                            state <= RAM_READ_SECOND;
                        end else begin
                            state <= RAM_READ_BYTE_DONE;
                        end
                    end else begin
                        ready <= 1'b1;
                        state <= IDLE;
                    end
                end

                RAM_WRITE_SECOND: begin
                    ready <= 1'b1;
                    state <= IDLE;
                end

                RAM_READ_SECOND: begin
                    ram_low <= ram_q;
                    state <= RAM_READ_WORD_DONE;
                end

                RAM_READ_BYTE_DONE: begin
                    din <= {8'h00, ram_q};
                    ready <= 1'b1;
                    state <= IDLE;
                end

                RAM_READ_WORD_DONE: begin
                    din <= {ram_q, ram_low};
                    ready <= 1'b1;
                    state <= IDLE;
                end

                ROM_ACCESS: begin
                    if (req_rd) begin
                        state <= ROM_RETURN;
                    end else begin
                        din <= 16'h0000;
                        ready <= 1'b1;
                        state <= IDLE;
                    end
                end

                ROM_RETURN: begin
                    if (req_word) begin
                        if (req_addr[12:0] == 13'h1FFF)
                            din <= {8'h00, rom_q[7:0]};
                        else
                            din <= rom_q;
                    end else begin
                        if (req_addr[0])
                            din <= {8'h00, rom_q[15:8]};
                        else
                            din <= {8'h00, rom_q[7:0]};
                    end

                    ready <= 1'b1;
                    state <= IDLE;
                end

                default: begin
                    state <= IDLE;
                end

            endcase
        end
    end

endmodule
