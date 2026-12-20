module genius_pll (
    input  wire clk_50,
    input  wire reset,
    output wire clk_25,
    output wire locked
);

    wire [5:0] pll_clocks;

    altpll #(
        .intended_device_family("Cyclone IV E"),
        .operation_mode("NORMAL"),
        .inclk0_input_frequency(20000),
        .clk0_multiply_by(1),
        .clk0_divide_by(2),
        .clk0_duty_cycle(50),
        .port_inclk0("PORT_USED"),
        .port_areset("PORT_USED"),
        .port_clk0("PORT_USED"),
        .port_locked("PORT_USED")
    ) pll_inst (
        .inclk({1'b0, clk_50}),
        .areset(reset),
        .clk(pll_clocks),
        .locked(locked)
    );

    assign clk_25 = pll_clocks[0];

endmodule
